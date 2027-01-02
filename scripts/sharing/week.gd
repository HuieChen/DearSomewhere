extends RefCounted
## Only the five-day state owns a manifest. Town visits and the chapter shelf
## may borrow the controls, never the inventory or the recipient's signature.
const Prints = preload("res://scripts/sharing/atelier.gd")
const Gifts = preload("res://data/sharing/gifts.json")
const Letters = preload("res://data/sharing/letters.json")
const Boxes = preload("res://scripts/sharing/parcel_rules.gd")
const Papers = preload("res://scripts/sharing/paper_rules.gd")
const TASKS := [[],["P01","P02"],["P03","P04"],["P05","P06"],["P07","P08"],[]]
const PLACES := {
	"reading_room":["reading_book","bookmark","fables","novel","food"],
	"supply":["pads","cups","tampons","socks","hat","towel","toothbrush","tissues"],
	"pantry":["food_pack","corn","beans","tomatoes"],
	"kitchen":["fries","bread"],
	"workshop":["stickers","memo","sketchbook","pencils","pencil_case","tape","planner"],
	"music":["disc_wave","disc_orange","disc_night","disc_lamp"]
}
const ROOM_LABELS:={
	"reading_room":["阅读室","Reading room"], "activity":["活动室","Activity hall"],
	"music":["唱片箱","Records"], "pantry":["食品箱","Pantry"],
	"workshop":["手工材料箱","Craft supplies"], "supply":["共享柜","Supplies"],
	"kitchen":["厨房","Kitchen"]}

const TRAY := {
	"post_office_room":["G01","C04"],"bookstore":["G02","C08","G12"],
	"market":["G03"],"community_center":["G09","G18","G16","C09","C14","C11"],
	"food_truck":["G10","G11","G07","G19"],"record_store":["G06","G12","G21"],
	"tarot_shop":["G13"],"lookout":["G04","G05","G14","C12"],
	"chess_stall":["G08"],"bus_stop":["G17"],"residential":["G15"],
	"shore":["C01","C02","C03"],"workbench":["C05","C07","C13"]
}
const TALKS := {
	"post_office_room":["N01","N02","N03"],"bookstore":["N35","N04","N05","N06","N18"],
	"market":["N07"],"food_truck":["N31","N32","N38","N08"],"community_center":["N28","N30","N09","N24","N25","N29","N36"],
	"lookout":["N10","N11","N12","N13","N14","N22","N23","N37"],
	"record_store":["N15","N16","N17","N18","N19"],"tarot_shop":["N20","N21"],
	"bus_stop":["N27"],"residential":["N26"],"chess_stall":["N33","N34"]
}

static func fresh() -> Dictionary:
	return {"version":1,"offered":{},"bag":{},"packed":[],"drafts":{},"done":{},"ledger":{},
		"books":{},"seen":{},"edits":{},"note":"","post_note":false,"reply":{},"copies":{}}

static func active(s:Dictionary) -> bool:
	var w:Variant=s.get("sharing_week")
	return not s.get("town_visit",false) and w is Dictionary and w.get("version")==1

static func unlocked(s:Dictionary) -> bool:
	return active(s) and s.get("briefings",{}).get(str(int(s.day)),false) and not s.get("finished",false)

static func pending(s:Dictionary) -> bool:
	return active(s) and s.sharing_week.get("ledger") is Dictionary and int(s.day) in range(1,5) and not s.sharing_week.ledger.has(str(int(s.day)))

static func valid_pose(p:String,pose:Dictionary,final:bool=false) -> bool:
	if p in Boxes.BOXES:
		return Boxes.can_seal(p,pose) if final else Boxes.valid(p,pose)
	return Papers.can_seal(p,pose) if final else Papers.valid(p,pose)

static func all_done(w:Dictionary,day:int) -> bool:
	if day<1 or day>4:return false
	for p:String in TASKS[day]:
		if not w.done.has(p) or not valid_pose(p,w.drafts.get(p,{}),true):return false
	return true

static func groups(day:int) -> Array[String]:
	var result:Array[String]=[]
	for k:String in Gifts.data:
		if not k.begins_with("G"):continue
		for item:String in Gifts.data[k].items:
			if batch_day(k,item)==day:
				result.append(k)
				break
	return result

static func batch_day(group:String,item:String)->int:
	# Xanni hands over all four records at once. Only the three P05 records
	# leave that night. The lamp sleeve travels in the padded P08 box.
	if not group.begins_with("G") or not Gifts.data.has(group) or not Gifts.data[group].items.has(item):return 0
	return 4 if group=="G06" and item=="disc_lamp" else int(Gifts.data[group].day)

# Each task handles only the consignments actually on its surface.
# Other residents can still hand over their parcels before final review.
const ON_TABLE := {
	"P01":["G02"], "P02":["G01"], "P03":["G09","G19"], "P04":["G18"],
	"P05":["G06"], "P06":["G12","G13","G14"], "P07":["G04","G05"],
	"P08":["G04","G05","G08","G17"]
}

static func accepting_parcels(s:Dictionary)->bool:
	if not unlocked(s):return false
	var w:Dictionary=s.sharing_week
	if int(s.day)!=1 or counter_opened(w,1):return true
	# Do not move a returning player's partially handled contents back to town.
	if not w.drafts.is_empty() or w.seen.has("tray_G01"):return true
	for id:String in ["mayor","offer"]:
		if s.events.get(id,{}).get("done",false):return true
	return false

static func on_counter(w:Dictionary,code:String)->bool:
	return w.seen.has("tray_"+code) or w.offered.has(code)

static func register_tray(w:Dictionary,day:int,codes:Array)->bool:
	if day<1 or day>4 or counter_opened(w,day):return false
	var changed:=false
	for code:String in codes:
		# The fourth sleeve is already in the post office from yesterday.
		if not code in Gifts.data or int(Gifts.data[code].day)!=day:continue
		var mark:="tray_"+code
		if not w.seen.has(mark):
			w.seen[mark]=true
			changed=true
	return changed

static func counter_opened(w:Dictionary,day:int)->bool:
	if day<1 or day>5:return false
	if w.seen.has("counter_"+str(day)) or w.ledger.has(str(day)):return true
	# Old saves only knew about a complete intake. New saves reserve individual
	# groups even when the player leaves a puzzle half finished.
	for key:String in w.seen:
		if key.begins_with("tray_") and int(Gifts.data.get(key.substr(5),{}).get("day",0))==day:return false
	# A saved placement is also proof the tray was unpacked, including a
	# checkpoint written before the counter flag was introduced.
	for puzzle:String in TASKS[day]:
		if w.drafts.has(puzzle) or w.done.has(puzzle):return true
	return day==4 and (w.drafts.has("P06b") or w.done.has("P06b"))

# Source is the giver or the place that supplied the spare. Anne is the
# sender once she accepts it. These are separate from the entrusted parcels.
const ORIGINS := {
	"C01":["海边捡的空贝壳，洗干净了能做手工","An empty shell from the shore, washed and ready for the craft table."],
	"C02":["海边捡的小圆石，摸着很滑","A smooth pebble from the shore. Someone could use it for decoration."],
	"C03":["仿海玻璃，边角磨圆了，给大孩子做手工","Rounded acrylic sea glass from the shore, for older children’s crafts."],
	"C04":["邮局托盘里的空白明信片，谁都能拿","A blank postcard from the post office tray, free to take or pass on."],
	"C05":["工作台的备用信纸，寄复印件","Spare stationery from the workbench. The original stays here."],
	"C06":["书信事务所的拼贴，原作留在桌上，只寄选好的副本","A collage from the Letter Office. Send the approved copy and keep the original."],
	"C07":["手工书签，能夹进寄给阅读室的书里","A handmade bookmark from the workbench, ready to slip inside a book."],
	"C08":["Maya 说这本可以送人，不用还","Maya set this book aside to give away. It doesn’t have to go back to the shop."],
	"C09":["原照在 cici 那儿，她说这张翻印的可以送人","cici said this animal photo could be shared. She keeps the original."],
	"C10":["在书信事务所画的卡片，只寄选好的副本","A card drawn at the Letter Office. Send the approved copy and keep the drawing."],
	"C11":["冥冥留在社区中心的贴纸小样，她说可以送人","Mingming left this sticker sample for me at the community centre. She said I could pass it on."],
	"C12":["Rae 多给的徽章，留给活动室的大孩子","An extra pin Rae gave me to share with the older children in the activity room."],
	"C13":["备用纸胶带，桌上还留着一卷","A spare roll of paper tape from the workbench. The working roll stays put."],
	"C14":["社区中心的小玩偶，自己留着或送人都行","A toy from the community centre’s free shelf. Keep it or give it away."],
	"C15":["书信事务所的纸卷，只寄选好的副本，原稿留下","A rolled note from the Letter Office. Send the approved copy and keep the original."]
}

static func gift_origin(code:String,english:bool)->String:
	return ORIGINS[code][int(english)] if ORIGINS.has(code) else ""

static func owner_item(id:String) -> Dictionary:
	if not id.begins_with("C") or not Gifts.data.has(id):return {}
	var g:Dictionary=Gifts.data[id]
	return {"instance_id":"anne/"+id,"item_id":id,"owner":"Anne","source":g.source,
		"donation_policy":"copy" if g.copy else "give","is_story_locked":false,"container_parent_id":""}

static func allowed(w:Dictionary,id:String) -> bool:
	# Match the entire issued ticket, including an empty parent. A nested item,
	# a forged owner, or an extra field carrying a letter never passes.
	var issued:=owner_item(id)
	if issued.is_empty() or not w.get("bag") is Dictionary or w.bag.get(id)!=issued:return false
	if not w.get("copies") is Dictionary or not w.get("ledger") is Dictionary:return false
	if issued.source=="atelier":
		if not w.copies.get(id) is String or not Prints.valid(id,w.copies[id]):return false
	elif w.copies.has(id):return false
	for batch in w.ledger.values():
		if not batch is Dictionary or not batch.get("extra") is Array or id in batch.extra:return false
	return true

static func pick(w:Dictionary,id:String,site:String,day:int,print_copy:String="") -> bool:
	if day<1 or day>5 or w.ledger.has(str(day)):return false
	if site=="atelier":
		if id not in ["C06","C10","C15"] or not Prints.valid(id,print_copy):return false
	elif not print_copy.is_empty() or id not in TRAY.get(site,[]):return false
	if id.begins_with("G"):
		if Gifts.data[id].day!=day or on_counter(w,id) or counter_opened(w,day):return false
		w.seen.erase("later_"+id)
		w.offered[id]=site
		return true
	if w.bag.has(id) or owner_item(id).is_empty():return false
	for batch:Dictionary in w.ledger.values():
		if id in batch.extra:return false
	if site=="atelier":w.copies[id]=print_copy
	w.bag[id]=owner_item(id)
	return true

static func toggle(w:Dictionary,id:String) -> bool:
	if id in w.packed:
		w.packed.erase(id)
		return true
	if not allowed(w,id):return false
	w.packed.append(id)
	return true

static func recipient(item:String) -> String:
	for room:String in PLACES:
		if item in PLACES[room]:return room
	return "activity"

# Do not assign a single address to a mixed deposit. The handover and
# the tray need the same destination as the individual shipping labels.
static func common_room(code:String)->String:
	var room:=""
	for item:String in Gifts.data[code].items:
		var dest:=recipient(item)
		if not room.is_empty() and room!=dest:return ""
		room=dest
	return room

static func items(id:String,day:int) -> Array:
	if not Gifts.data.has(id):return []
	var group:Dictionary=Gifts.data[id]
	var result:=[]
	for obj:String in group.items:
		if id.begins_with("G") and batch_day(id,obj)!=day:continue
		for i in int(group.items[obj]):
			var shelf:=recipient(obj)
			var pose:String={"sword":"sheathed","disc_wave":"sleeved","disc_night":"sleeved","disc_orange":"sleeved","disc_lamp":"sleeved","badge":"cased","badge2":"cased","rosette_rae":"pinned","rosette_nao":"pinned","towel":"folded"}.get(obj,"whole")
			var shape:String={"towel":"towel_folded","badge":"badge_case","badge2":"badge_case","novel":"reading_book","disc_lamp":"record"}.get(obj,obj)
			var dim:Array=Boxes.SHAPES.get(shape,[1,1,1]).slice(0,3)
			result.append({"item_id":obj,"group":id,"instance_id":"%s/%s/%d"%[id,obj,i],
				"donor_id":group.donor,"recipient_id":shelf,"batch_id":str(day),
				"gift_policy":("copy" if group.get("copy",false) else "give") if id.begins_with("C") else "in_trust",
				"shape_state":pose,"container_parent_id":id+"/sheath/0" if obj=="sword" else str(day)+"/"+shelf,
				"protection_state":"replaced_by_chef" if shelf=="kitchen" else "wrapped",
				"dimensions":dim.slice(0,2),"physical_height":dim[2],"rights_id":"local/"+obj,
				"note_id":("G10" if id=="G11" else id) if Letters.data.notes.has(id) else "",
				"sent_at":day,"delivered_at":0})
	return result

# Rebuild the same manifest on load, including the physical location of each
# spare. Order on the receipt is immaterial, but item IDs may not be reused.
static func _contents(w:Dictionary,day:int,extra:Array)->Array:
	var result:=[]
	var gap:Dictionary=Boxes.gift_gap(w.drafts.P01) if day==1 and not extra.is_empty() else {}
	for code:String in groups(day)+extra:
		for obj:Dictionary in items(code,day):
			if code in extra:
				obj.container_parent_id=str(day)+"/spare/"+obj.recipient_id
				if code==extra[0] and not gap.is_empty() and code in ["C04","C05","C07"]:
					obj.container_parent_id="1/reading_room/outer_pocket"
					obj["slot"]=gap
			result.append(obj)
	return result

static func _via(w:Dictionary,code:String)->String:
	return w.offered.get(code,"office") if code.begins_with("G") else "Anne"

static func seal(w:Dictionary,day:int) -> bool:
	var key:=str(day)
	if not valid(w,day) or w.ledger.has(key):return false
	if day==5:
		# The four receipts already belong to the letter on the public board.
		# A new personal packet waits at the post office for the next run.
		if not w.ledger.has("4") or (w.packed.is_empty() and not (w.post_note and not w.note.strip_edges().is_empty())):return false
	elif not all_done(w,day):return false
	var extra:Array=[]
	for id:String in w.packed:
		if id in extra or not allowed(w,id):return false
		extra.append(id)
	var bag_note:=str(w.note).strip_edges() if w.post_note else ""
	var receipt:={"delivery_id":"sharing/"+key,"sent_at":day,"delivered_at":0,"items":_contents(w,day,extra),
		"extra":extra,"note":bag_note,"edits":{},"art":{},"via":{}}
	for code:String in groups(day)+extra:
		receipt.via[code]=_via(w,code)
		if w.edits.has(code) and code=="G10" and permitted_edit(w,code):receipt.edits[code]=w.edits[code]
		if w.copies.has(code):receipt.art[code]=w.copies[code]
	for code:String in extra:
		w.bag.erase(code)
		w.copies.erase(code)
	w.ledger[key]=receipt
	w.packed=[]
	if day==2:w.erase("joint_draft")
	if w.post_note:w.note=""
	w.post_note=false
	return true

static func receive(w:Dictionary,day:int) -> bool:
	var batch:Dictionary=w.ledger.get(str(day),{})
	if batch.is_empty() or batch.delivery_id!="sharing/"+str(day) or int(batch.delivered_at)!=0:return false
	if not all_done(w,day) or batch.get("returned",false):return false
	for item:Dictionary in batch.items:
		if not item.get("returned",false):item.delivered_at=day
	batch.delivered_at=day
	return true

static func credited(w:Dictionary) -> Dictionary:
	var counts:={}
	if not w.get("ledger") is Dictionary:return counts
	var identities:={}
	for day in range(1,5):
		var key:=str(day)
		var batch:Variant=w.ledger.get(key)
		if not batch is Dictionary or batch.get("delivery_id")!="sharing/"+key or batch.get("sent_at")!=day:continue
		if not _whole(batch.get("delivered_at"),day,4) or batch.get("returned",false):continue
		if batch.get("note") is String and not batch.note.strip_edges().is_empty():counts["Anne"]=1
		if not batch.get("items") is Array:continue
		for obj in batch.items:
			if not obj is Dictionary or not _whole(obj.get("delivered_at"),day,4) or obj.get("returned",false):continue
			if obj.get("sent_at")!=day or obj.get("batch_id")!=key:continue
			if not obj.get("item_id") is String or obj.get("recipient_id")!=recipient(obj.item_id):continue
			if not obj.get("group") is String or not Gifts.data.has(obj.group):continue
			var gift:Dictionary=Gifts.data[obj.group]
			if obj.get("donor_id")!=gift.donor or not gift.items.has(obj.item_id):continue
			var identity:Variant=obj.get("instance_id")
			if not identity is String or identities.has(identity):continue
			var prefix:String=obj.group+"/"+obj.item_id+"/"
			var index:String=identity.trim_prefix(prefix)
			if not index.is_valid_int() or identity!=prefix+str(int(index)) or int(index) not in range(int(gift.items[obj.item_id])):continue
			if obj.group.begins_with("C"):
				counts[obj.group]=1
			else:
				if batch_day(obj.group,obj.item_id)!=day:continue
				var code:String=obj.group+"/"+obj.item_id
				counts[code]=int(counts.get(code,0))+1
			identities[identity]=true
	return counts


static func accessible(p:String,day:int)->bool:
	if p=="P06b":return day>=4
	for d in range(1,mini(4,day)+1):
		if p in TASKS[d]:return true
	return false

static func _delivery_stamp(value:Variant,day:int)->bool:
	# A JSON number may be returned as float. Array.has compares the Variant
	# type as well as the value, so never use [0, day].has(value) for stamps.
	return (value is int or value is float) and (value==0 or value==day)

static func permitted_edit(w:Dictionary,id:String)->bool:
	return id=="G10" and w.seen.get("N31")==true and w.seen.get("N32")==true

static func _whole(value:Variant,low:int,high:int)->bool:
	return (value is int or value is float) and value>=low and value<=high and value==int(value)

static func _reading(saved:Dictionary,day:int)->bool:
	if not saved.get("large",false) is bool or not saved.get("played_ids",[]) is Array:return false
	if not _whole(saved.get("played_day",0),0,day):return false
	for number:String in ["page","mark","record_id"]:
		if not _whole(saved.get(number,0),-1 if number=="mark" else 0,2147483647):return false
	for record in saved.get("played_ids",[]):
		if not _whole(record,0,2147483647):return false
	return true

static func _memories(w:Dictionary,day:int)->bool:
	for key:String in w.seen:
		var value:Variant=w.seen[key]
		if key=="shelf":
			if not value is Dictionary or not value.get("book") is String or value.book.is_empty():return false
			if not _whole(value.get("day"),1,mini(day,3)):return false
		elif key=="reply_read":
			if not value is bool or (value and w.reply.is_empty()):return false
		elif not value is bool or not value:return false
		elif key=="ribbon":
			if not w.reply.get("attachments") is Array or "ribbon" not in w.reply.attachments:return false
		elif key=="played3":
			if day<3:return false
		elif key.begins_with("tray_") or key.begins_with("later_"):
			var code:=key.get_slice("_",1)
			if not code.begins_with("G") or not Gifts.data.has(code) or key.count("_")!=1 or Gifts.data[code].day>day:return false
		elif key.begins_with("counter_"):
			if key not in ["counter_1","counter_2","counter_3","counter_4","counter_5"] or int(key.right(1))>day:return false
		elif key not in ["intro","bookmark_demo"]:
			if not Letters.data.chat.has(key) or Letters.data.chat[key].day>day:return false
	return true

static func _same_field(value:Variant,expected:Variant)->bool:
	# JSON decodes integral measurements as floats. Reject unrelated variants
	# before comparing, so a corrupt receipt cannot interrupt slot recovery.
	if expected is int or expected is float:
		return (value is int or value is float) and value==expected
	return typeof(value)==typeof(expected) and value==expected

static func _matches(parcel:Dictionary,target:Dictionary,day:int)->bool:
	# Keep receipt and item stamps independent. A returned parcel may still
	# carry its original stamp, and not every item has necessarily arrived.
	if not parcel.get("returned",false) is bool or not _delivery_stamp(parcel.get("delivered_at"),day):return false
	if day==5 and parcel.delivered_at!=0:return false
	if parcel.size()!=target.size()+int(parcel.has("returned")) or not parcel.has_all(target.keys()):return false
	for field:String in target:
		if field=="delivered_at":continue
		if field=="dimensions":
			if not parcel.dimensions is Array or parcel.dimensions.size()!=2:return false
			for axis in 2:
				if not _same_field(parcel.dimensions[axis],target.dimensions[axis]):return false
		elif field=="slot":
			if not parcel.slot is Dictionary or parcel.slot.size()!=target.slot.size():return false
			for part:String in target.slot:
				if not _same_field(parcel.slot.get(part),target.slot[part]):return false
		elif not _same_field(parcel[field],target[field]):return false
	return true

# Only old saves can contain this second piece from Arthur. Check the
# original item, then validate the entire remaining shipment before accepting
# the change. Never allow a new dispatch to include the retired piece.
static func restore_receipt(saved:Variant)->void:
	if not saved is Dictionary or not _whole(saved.get("day"),4,5):return
	var w:Variant=saved.get("sharing_week")
	if not w is Dictionary or not w.get("ledger") is Dictionary:return
	var lot:Variant=w.ledger.get("4")
	if not lot is Dictionary or not lot.get("items") is Array:return
	for i in lot.items.size():
		var parcel:Variant=lot.items[i]
		if not parcel is Dictionary or not _same_field(parcel.get("instance_id"),"G08/cards/0"):continue
		var retired:Dictionary=items("G08",4)[0]
		retired.merge({"item_id":"cards","instance_id":"G08/cards/0","rights_id":"local/cards",
			"dimensions":[1,1],"physical_height":1},true)
		if not _matches(parcel,retired,4):return
		lot.items.remove_at(i)
		if not valid(w,int(saved.day)):lot.items.insert(i,parcel)
		return

static func _manifest(w:Dictionary,lot:Dictionary,day:int,seen:Dictionary)->bool:
	if not lot.get("returned",false) is bool or lot.size()!=9+int(lot.has("returned")):return false
	var assigned:=groups(day)
	if lot.via.size()!=assigned.size()+lot.extra.size():return false
	var signed:={}
	for code:String in assigned:
		if not _same_field(lot.via.get(code),_via(w,code)):return false
		if w.edits.has(code):signed[code]=w.edits[code]
	if lot.edits!=signed:return false
	var print_count:=0
	for id in lot.extra:
		if not id is String or id in seen or owner_item(id).is_empty():return false
		if not _same_field(lot.via.get(id),"Anne"):return false
		seen[id]=true
		if Gifts.data[id].source=="atelier":
			if not lot.art.get(id) is String or not Prints.valid(id,lot.art[id]):return false
			print_count+=1
	if lot.art.size()!=print_count:return false
	var expected:={}
	for line:Dictionary in _contents(w,day,lot.extra):expected[line.instance_id]=line
	if lot.items.size()!=expected.size():return false
	for parcel in lot.items:
		if not parcel is Dictionary or not parcel.get("instance_id") is String:return false
		if not expected.has(parcel.instance_id) or not _matches(parcel,expected[parcel.instance_id],day):return false
		expected.erase(parcel.instance_id)
	return expected.is_empty()

static func valid(value:Variant,day:int)->bool:
	if not value is Dictionary or not _same_field(value.get("version"),1) or day not in range(1,6):return false
	var w:Dictionary=value
	var fields:=fresh()
	if w.size()!=fields.size()+int(w.has("joint_draft")):return false
	for field:String in fields:
		if field!="version" and typeof(w.get(field))!=typeof(fields[field]):return false
		if fields[field] is Dictionary:
			for name in w[field]:
				# Dot assignment produces StringName keys in a live game. JSON returns String.
				if not (name is String or name is StringName):return false
	if not _memories(w,day):return false
	if w.has("joint_draft"):
		if day!=2 or w.ledger.has("2") or not permitted_edit(w,"G10"):return false
		if not w.joint_draft is String or w.joint_draft.length()>420:return false
	if w.note.length()>420 or (w.post_note and w.note.strip_edges().is_empty()):return false
	for id:String in w.offered:
		if not w.offered[id] is String:return false
		if not id.begins_with("G") or not Gifts.data.has(id) or Gifts.data[id].day>day or id not in TRAY.get(w.offered[id],[]):return false
	for id:String in w.edits:
		if not permitted_edit(w,id) or not w.edits[id] is String or w.edits[id].length()>420 or w.edits[id].strip_edges().is_empty():return false
	for id:String in w.books:
		if id not in ["food","records","fashion","fables"] or not w.books[id] is Dictionary:return false
		if not _reading(w.books[id],day):return false
	for id:String in w.copies:
		if not w.copies[id] is String or not Prints.valid(id,w.copies[id]) or not w.bag.has(id):return false
	for p:String in w.drafts:
		if not accessible(p,day):return false
		if not w.drafts[p] is Dictionary or not valid_pose(p,w.drafts[p]):return false
	for p:String in w.done:
		if not w.drafts.has(p) or not _same_field(w.done[p],true) or not valid_pose(p,w.drafts.get(p,{}),true):return false
	var seen:={}
	for d in range(1,day):
		if not w.ledger.has(str(d)):return false
	for k:String in w.ledger:
		var lot:Variant=w.ledger[k]
		if k not in ["1","2","3","4","5"] or int(k)>day:return false
		if k!="5" and not all_done(w,int(k)):return false
		if not lot is Dictionary or not _same_field(lot.get("delivery_id"),"sharing/"+k) or not _same_field(lot.get("sent_at"),int(k)):return false
		if not _delivery_stamp(lot.get("delivered_at"),int(k)) or not lot.get("items") is Array or not lot.get("extra") is Array:return false
		if not lot.get("via") is Dictionary or not lot.get("edits") is Dictionary or not lot.get("art") is Dictionary or not lot.get("note") is String:return false
		if k=="5" and (lot.delivered_at!=0 or (lot.extra.is_empty() and lot.note.strip_edges().is_empty())):return false
		if lot.note.length()>420 or not _manifest(w,lot,int(k),seen):return false
	for id:String in w.bag:
		if not allowed(w,id):return false
	var staged:={}
	for id in w.packed:
		if not id is String or not allowed(w,id) or staged.has(id):return false
		staged[id]=true
	if not w.reply.is_empty():
		if day!=5:return false
		for k:String in ["zh","en","parts","attachments"]:
			if not w.reply.get(k) is Array:return false
			for line in w.reply[k]:
				if not line is String:return false
		if w.reply.zh.is_empty() or w.reply.zh.size()!=w.reply.en.size():return false
		for id:String in w.reply.parts:
			if not Letters.data.parts.has(id) and not Letters.data.extras.has(id):return false
		for id:String in w.reply.attachments:
			if id not in ["castle","ribbon","outfit","gomoku_drawing","sky_drawing","return_card"]:return false
	return true

static func can_talk(w:Dictionary,id:String,day:int)->bool:
	var chat:Dictionary=Letters.data.chat.get(id,{})
	if chat.is_empty() or int(chat.day)!=day or id in w.seen:return false
	var previous:String={"N02":"N01","N05":"N04","N08":"N07","N11":"N10","N32":"N31","N34":"N31"}.get(id,"")
	if previous!="" and not w.seen.has(previous):return false
	match id:
		"N14":return "R04" in w.reply.get("parts",[]) and w.seen.has("ribbon")
		"N17":return w.seen.has("played3")
		"N35":return w.seen.get("reply_read",false) and "R02" in w.reply.get("parts",[])
		"N36":return w.seen.has("N37")
	return true

static func local_choices(w:Dictionary,site:String,day:int)->Array:
	var list:=[]
	if day<=5 and not w.ledger.has(str(day)):
		for id:String in TRAY.get(site,[]):
			if id.begins_with("G"):
				if int(Gifts.data[id].day)==day and not on_counter(w,id) and not counter_opened(w,day):list.append(id)
			elif not w.bag.has(id):
				var taken:=false
				for lot:Dictionary in w.ledger.values():
					if id in lot.extra:taken=true
				if not taken:list.append(id)
	for id:String in TALKS.get(site,[]):
		if can_talk(w,id,day) and (not w.ledger.has(str(day)) or id in ["N02","N03","N05","N06","N09","N10","N11","N14","N16","N17","N19","N21","N23","N25","N29","N34","N35"]):list.append(id)
	return list

