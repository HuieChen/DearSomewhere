extends Control
## One layer on the existing counter. Parcel changes stay local until a successful
## save, and the chapter shelf never gets a reference to a live manifest.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Wood=preload("res://scripts/campaign/daily_mail_desk.gd")
const Week=preload("res://scripts/sharing/week.gd")
const Art=preload("res://scripts/sharing/art.gd")
const Dispatch=preload("res://scripts/sharing/dispatch_plan.gd")
const Carton=preload("res://scripts/campaign/gift_parcel.gd")
const Library=preload("res://scripts/sharing/library.gd")
const Cartons=preload("res://scripts/sharing/parcel_table.gd")
const Paper=preload("res://scripts/sharing/paper_table.gd")
const Titles={
	"P01":["阅读室和活动室","Books and art supplies","reading_book"],
	"P02":["Mossner 的模型","Mossner’s model","sheathed"],
	"P03":["共享柜的日用品","Toiletries","towel"],
	"P04":["cici 的开窗信封","cici’s window envelope","window_envelope"],
	"P05":["Xanni 的唱片","Xanni’s records","sleeve_wave"],
	"P06":["散了纸带的邮件","Loose paper bands","folded_chart"],
	"P06b":["谁帮忙带来的？","Who brought it in?","wrapped_book"],
	"P07":["别针和彩带","Pins and ribbon","rosette_nao"],
	"P08":["唱片和桌游","Record and games","sleeve_lamp"]}
const Books={"G04":"fashion","G06":"records","G07":"food","G13":"fables"}
const Ink=Color("4a342d")
const Teal=Color("20544f")
const Mist=Color("fff0ce")
var host
var journey
var english:=false
var day:=0
var w:Dictionary
var mode:=""
var view:=""
var page:=0
var key:=""
var source:=""
var inspected:=""
var row:Control
var message:Label
var table
var reader
var undo:Array[Dictionary]=[]
var marked:Dictionary
var queued:=false
var sealing:=false
var error:Control
var _after_save:Callable
var typing:TextEdit
var _dispatch_page:=Vector2i.ZERO
# Only the open state of these objects is a second view. Inspection never
# changes packing, the delivery manifest or the recipient’s copy of a note.
const REVERSE={
	"board_game":"open_game","gomoku":"open_board",
	"pencils":"open_pencils","planner":"open_planner","rosette_rae":"rosette_rae_back",
	"rosette_nao":"rosette_nao_back","hat":"folded_hat","towel":"towel_folded",
	"sword":"sheathed","disc_wave":"sleeve_wave","disc_lamp":"sleeve_lamp",
	"disc_orange":"sleeve_orange","disc_night":"sleeve_night"}
# Centre, longest edge and tilt in the 1600 × 900 desk. Each group shares
# one scale. Different drawings of the same kind are laid out separately.
const DEPOSITS={
	"G01":{"sword":Vector4(504,239,448,-2),"sheath":Vector4(497,412,382,2),"sword_base":Vector4(520,564,365,0)},
	"G02":{"reading_book":Vector4(291,333,166,-5),"mountain":Vector4(516,313,142,4),
		"fish_book":Vector4(706,341,119,-3),"bookmark":Vector4(391,523,103,6),"tassel":Vector4(582,513,103,-5)},
	"G03":{"corn":Vector4(295,404,169,0),"beans":Vector4(491,395,188,0),"tomatoes":Vector4(706,385,207,0)},
	"G04":{"rosette_rae":Vector4(306,307,115,-5),"badge2":Vector4(465,323,90,5),
		"phone":Vector4(318,492,41,6),"star":Vector4(463,482,41,-6),
		"fashion":Vector4(681,310,164,-4),"tampons":Vector4(663,511,82,3)},
	"G05":{"rosette_nao":Vector4(604,287,115,-5),"purple_star":Vector4(758,300,41,6),
		"gomoku":Vector4(362,412,280,-3),"cups":Vector4(666,489,82,4)},
	"G06":{"disc_wave":Vector4(274,391,191,-3),"disc_orange":Vector4(505,424,191,2),
		"disc_night":Vector4(736,386,191,-3),"disc_lamp":Vector4(507,414,191,3)},
	"G07":{"treat_a":Vector4(283,322,122,-4),"treat_b":Vector4(457,315,122,4),
		"treat_c":Vector4(294,496,122,5),"treat_d":Vector4(467,491,122,-3),"food":Vector4(692,407,205,4)},
	"G08":{"board_game":Vector4(507,412,280,-3)},
	"G09":{"towel":Vector4(317,279,229,-4),"toothbrush":Vector4(553,267,175,4),
		"memo":Vector4(728,285,132,-5),"pencil_case":Vector4(385,535,170,5),"portrait":Vector4(615,522,115,-5)},
	"G10":{"fries":Vector4(507,411,184,-4)},
	"G11":{"bread":Vector4(507,411,217,4)},
	"G12":{"sketchbook":Vector4(359,410,227,-5),"stickers":Vector4(641,391,138,5)},
	"G13":{"fables":Vector4(507,411,223,-4)},
	"G14":{"folded_chart":Vector4(353,402,259,-3),"star_card":Vector4(665,389,139,5)},
	"G15":{"sketchbook":Vector4(295,406,206,-4),"pencils":Vector4(537,397,177,4),"toy":Vector4(739,424,114,-6)},
	"G16":{"planner":Vector4(321,407,190,-5),"stickers":Vector4(555,378,144,5),"tape":Vector4(732,445,63,-3)},
	"G17":{"novel":Vector4(387,408,197,-5),"puzzle":Vector4(625,421,108,5)},
	"G18":{"clip":Vector4(272,311,38,-6),"clip_blue":Vector4(409,300,38,5),
		"hat":Vector4(638,298,161,-4),"socks":Vector4(355,510,142,-5),"winter_socks":Vector4(609,516,142,4)},
	"G19":{"pads":Vector4(507,392,181,-3)},
	"G21":{"memo":Vector4(507,408,196,-4)}}
const SEPARATE_PIECES=["G02","G07","G18"]

static func picture(parent:Node,art:Texture2D,box:Rect2,angle:=0.0)->TextureRect:
	var pic:=Art.picture(parent,art,box)
	pic.pivot_offset=box.size*.5
	pic.rotation_degrees=angle
	return pic

static func mount(controller,index:int)->void:
	var game=controller.host
	var previous=game.stage.get_node_or_null("SharingTray")
	if previous!=null:
		game.stage.remove_child(previous)
		previous.queue_free()
	var s:Dictionary=controller.journey.state
	if not Week.unlocked(s) or game.view!="post_office_room":return
	var open:bool=not s.sharing_week.ledger.has(str(int(s.day)))
	var tab:=Wood.bare(Button.new())
	tab.name="SharingTray"
	tab.set_meta("owns_interaction_feedback",true)
	tab.z_index=3
	tab.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	tab.accessibility_name=game._tr("分享周托盘","Sharing tray") if open else game._tr("寄件底单","Postal receipt")
	if not Week.accepting_parcels(s):tab.accessibility_name=game._tr("分享周告示","Sharing notice")
	if int(s.day)==5 and open:tab.accessibility_name=game._tr("下次寄送","Next post")
	# In the workroom, use the gap on the table between the parcel
	# and Maya's envelope, below the sorting slots and clear of the chair.
	var corner:=Vector2(232,592) if index==0 else Vector2(847,645)
	UI.place(tab,game.stage,Rect2(corner,Vector2(223,160)))
	picture(tab,Art.texture("tray" if open else "sent_tray"),Rect2(4,0,214,136))
	var strip:=UI.paper_leaf(tab,Rect2(13,108,198,46))
	# Set a single line before the first measurement. A wrapped caption
	# measured at zero width can otherwise grow past the painted tag.
	var tag:=UI.label(strip,"",Rect2(3,3,192,40),22,Teal)
	UI.contain_caption(tag)
	tag.text=tab.accessibility_name
	tag.size=Vector2(192,40)
	tag.mouse_filter=MOUSE_FILTER_IGNORE
	tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	tab.pressed.connect(present.bind(game,"office",""))

static func keep_print(id:String,packet:String,state)->bool:
	if not Week.unlocked(state.state):return false
	var draft:Dictionary=state.state.sharing_week.duplicate(true)
	if not Week.pick(draft,id,"atelier",int(state.state.day),packet):return false
	return state.commit_sharing(draft)

static func append_bag(entries:Array[Dictionary],state:Dictionary,en:bool)->void:
	var week:Dictionary=state.sharing_week
	for code:String in week.bag:
		var active:bool=code in week.packed
		entries.append({"kind":"sharing","code":code,"id":"sharing/"+code,
			"label":Week.Gifts.data[code].label[int(en)],
			"description":("Set aside for today’s post" if en else "放在今天的寄件里") if active else Week.gift_origin(code,en)})

static func entry_texture(week:Dictionary,code:String)->Texture2D:
	if week.copies.has(code):return Week.Prints.texture(code,week.copies[code])
	return Art.texture(Week.Gifts.data[code].items.keys()[0])

static func present(game,kind:="office",id:="")->void:
	var campaign=game.campaign
	if game.busy or not campaign.active():return
	if kind!="replay" and not Week.unlocked(campaign.journey.state):return
	var desk=load("res://scripts/sharing/desk.gd").new()
	game._close()
	game.modal=desk
	UI.place(desk,game,Rect2(0,0,1600,900))
	desk.setup(game,kind,id)

func setup(game,kind:String,id:String)->void:
	host=game
	journey=host.campaign.journey
	mode=kind
	source=id
	day=int(journey.state.day)
	english=host.preferences.values.language=="en"
	w=Week.fresh() if mode=="replay" else journey.state.sharing_week.duplicate(true)
	name="SharingCounter"
	mouse_filter=MOUSE_FILTER_STOP
	set_meta("owns_interaction_feedback",true)
	Wood.counter(self,720 if mode=="replay" else int(host.core.state.minute))
	_cue("paper")
	match kind:
		"book":_book(id)
		"bag":_gift(id)
		"replay":_shelf()
		"recover":_receipts()
		_:_home()

func _tr(cn:String,en:String)->String:
	return en if english else cn

func _cue(kind:String)->void:
	var sounds:={"paper_fold":"letter_fold","pin_clasp":"journal_clasp","page":"book_flip"}
	host.sound.play(sounds.get(kind,kind))

func _write()->bool:
	if mode=="replay":return true
	if day!=int(journey.state.day) or not journey.commit_sharing(w.duplicate(true)):return false
	queued=false
	return true

func _store(next:Callable=Callable())->void:
	if _write():
		if next.is_valid():next.call()
		return
	_save_problem(next)

func _save_problem(next:Callable)->void:
	_after_save=next
	if is_instance_valid(error):return
	error=Control.new()
	error.name="SharingSaveProblem"
	UI.place(error,self,Rect2(0,0,1600,900))
	UI.paper_leaf(error,Rect2(422,286,757,299))
	UI.label(error,_tr("这次没存上，可以重试或回到上次保存的位置","That didn’t save. Try again, or return to the last saved arrangement."),Rect2(485,345,634,112),27,Ink)
	UI.paper_action(error,_tr("上次存档","Last save"),Rect2(490,468,235,62),_revert)
	var retry:=UI.paper_action(error,_tr("再试一下","Try again"),Rect2(845,468,235,62),_retry,true)
	retry.name="SharingRetry"
	retry.grab_focus()

func _retry()->void:
	if not _write():return
	var go:=_after_save
	_after_save=Callable()
	remove_child(error)
	error.queue_free()
	if go.is_valid():go.call()

func _revert()->void:
	remove_child(error)
	error.queue_free()
	_after_save=Callable()
	w=journey.state.sharing_week.duplicate(true)
	queued=false
	_exit()

func _surface(id:String,title:String)->void:
	if is_instance_valid(row):
		remove_child(row)
		row.queue_free()
	view=id
	row=Control.new()
	UI.place(row,self,Rect2(0,0,1600,900))
	var strip:=UI.paper_leaf(row,Rect2(463,19,674,75))
	var heading:=UI.label(strip,title,Rect2(14,5,646,65),30,Teal)
	UI.contain_caption(heading)
	heading.size=Vector2(646,65)
	heading.name="PackingHeading"
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var back:=UI.paper_close(row,Rect2(1478,32,66,56),request_close)
	back.name="CloseSharing"
	# The rotary phone beneath the close tab can be as dark as the printed cross.
	back.add_theme_stylebox_override("normal",UI.label_stock(UI.STOCK_TINT,Vector2(9,4)))
	message=UI.label(row,"",Rect2(54,802,718,90),22,Mist)
	message.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	UI.contain_caption(message,2)
	table=null
	reader=null
	typing=null

func _btn(id:String,caption:String,box:Rect2,fn:Callable,primary:=false)->Button:
	var b:=UI.paper_action(row,caption,box,fn,primary)
	b.name=id
	UI.fit_action(b,24,17)
	return b

func _tip(cn:String,en:String)->void:
	if is_instance_valid(message):
		message.text=_tr(cn,en)
		message.size=Vector2(706,83)

func _gift_line(id:String)->String:
	if id=="G06":
		return _tr("昨天留下的暖灯唱片","The last record in the lamplight sleeve") if day==4 else _tr("三张唱片，暖灯那张明天寄","Three records today. The lamplight sleeve goes tomorrow.")
	var gift:Dictionary=Week.Gifts.data[id]
	return gift.label[int(english)]

func _handle_tray(codes:Array)->void:
	if mode=="office" and Week.register_tray(w,day,codes):
		queued=true
		_delay()

func _note_title()->String:
	if w.post_note:return _tr("随箱纸条","Note in parcel")
	if not w.note.is_empty():return _tr("纸条草稿","Note draft")
	return _tr("留张纸条","Leave a note")

# Only the art moves. A pointer resting at the edge must not lose its target.
class ParcelPick extends Button:
	var face:=Control.new()
	var motion:Tween
	func _ready()->void:
		face.mouse_filter=Control.MOUSE_FILTER_IGNORE
		add_child(face)
		mouse_entered.connect(_lift.bind(-9.0))
		mouse_exited.connect(_lift.bind(0.0))
		button_down.connect(_lift.bind(2.0))
		button_up.connect(_release)
	func _release()->void:
		_lift(-9.0 if is_hovered() else 0.0)
	func _lift(y:float)->void:
		if motion and motion.is_valid():motion.kill()
		motion=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		motion.tween_property(face,"position:y",y,.095)

# The counter only recognises a parcel once Anne herself has accepted it.
# Previewing this slip never calls _handle_tray or takes anything from a resident.
func _brought_today()->Array[String]:
	var brought:Array[String]=[]
	for id:String in Week.groups(day):
		if w.offered.has(id) and int(Week.Gifts.data[id].day)==day:brought.append(id)
	return brought

func _on_the_round(stock:Control,code:String)->void:
	var gift:Dictionary=Week.Gifts.data[code]
	var object:String=DEPOSITS[code].keys().front()
	var description:String=gift.label[int(english)]
	var byline:String=gift.name[int(english)]
	var room:=Week.common_room(code)
	if not room.is_empty():byline+="  ·  "+Week.ROOM_LABELS[room][int(english)]
	# Preserve the sender's wording. Never show an unposted draft.
	var ink:Array=Week.Letters.data.notes.get(code,[])
	if not ink.is_empty() and code not in ["G10","G11"]:
		var sentence:String=ink[int(english)]
		# Keep the part of the sender's note that goes with the pictured
		# tin, rather than dropping it after the first full stop.
		if code=="G03":
			sentence=sentence.split(". " if english else "。",false,1)[-1]
		elif sentence.length()>(47 if english else 26):
			sentence=sentence.get_slice(". " if english else "。",0)
			if english and not sentence.ends_with("."):sentence+="."
		description=sentence
	var sheet:=ParcelPick.new()
	Wood.bare(sheet)
	sheet.name="OnTheRound"
	sheet.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	sheet.accessibility_name=byline+" · "+gift.label[int(english)]
	sheet.set_meta("parcel",code)
	UI.place(sheet,stock,Rect2(34,307,424,280))
	picture(sheet.face,Art.texture("sheathed" if object=="sword" else object),Rect2(122,4,177,133),-6)
	var donor:=UI.label(sheet.face,byline,Rect2(0,142,424,40),25,Teal)
	var goods:=UI.label(sheet.face,"",Rect2(0,182,424,98),22,Ink)
	for label:Label in [donor,goods]:
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter=MOUSE_FILTER_IGNORE
	UI.contain_caption(goods,3)
	goods.text=description
	goods.size=Vector2(424,98)
	sheet.pressed.connect(_cue.bind("paper"))
	sheet.pressed.connect(_deposits.bind(0))

func _home()->void:
	if mode=="replay":
		_shelf()
		return
	if mode in ["book","bag"]:
		_exit()
		return
	if day==5 and journey.sharing_waiting():
		_receipts()
		return
	var sent:bool=w.ledger.has(str(day))
	_surface("home",_tr("分享周","Sharing Week"))
	var stock:=UI.paper_leaf(row,Rect2(105,136,492,615))
	UI.label(stock,_tr("寄件底单","Postal receipt") if sent else _tr("寄往邻镇","For the next town"),Rect2(39,45,422,72),31,Teal)
	if sent:
		var receipt:Dictionary=w.ledger[str(day)]
		var lines:PackedStringArray=[]
		for id:String in receipt.via:
			var gift:Dictionary=Week.Gifts.data[id]
			var route: String=receipt.via[id]
			var origin: String=_tr("顺路收件","On the round") if route not in ["office","Anne","post_office_room"] else _tr("柜台","Counter")
			if route=="Anne":origin=_tr("随寄","Enclosed")
			lines.append(gift.name[int(english)]+"   ·   "+origin+"\n"+_gift_line(id))
		if not str(receipt.note).is_empty():lines.append(receipt.note)
		var record:=UI.body(stock,"\n\n".join(lines),Rect2(42,125,402,401),23)
		record.name="PostalManifest"
		UI.page_edges(stock,record,Rect2(295,536,135,58),english)
		picture(row,Art.texture("sent_tray"),Rect2(697,199,692,453))
		_btn("PutAwayReceipt",_tr("收好","Put away"),Rect2(1092,676,282,62),_exit).grab_focus()
		_tip("邮车已收件","Collected by the mail van")
		if day==5:_tip("等下一班邮车","For the next collection")
		if day in [2,4]:
			var aside:="N02" if day==2 else "N03"
			if Week.can_talk(w,aside,day):
				_btn("OfficeAside","Mossner",Rect2(697,676,290,62),_talk.bind(aside))
		return
	if day==5:
		UI.body(stock,_tr("这周的箱子都寄走了\n还有要捎的，留给下一班邮车","This week’s boxes have gone.\nAnything else goes with the next post."),Rect2(42,118,404,209),25)
		var manifest:PackedStringArray=[]
		for id:String in w.packed:manifest.append(Week.Gifts.data[id].label[int(english)])
		if w.post_note:manifest.append(w.note)
		UI.body(stock,"\n".join(manifest),Rect2(42,340,404,215),23)
		picture(row,Art.texture("tray"),Rect2(735,128,608,406))
		_btn("SharingExtras",_tr("添一件东西","Add something"),Rect2(687,586,327,63),_extras.bind(0)).grab_focus()
		_btn("SharingWrite",_note_title(),Rect2(1052,586,335,63),_write_note.bind("Anne"))
		if not manifest.is_empty():
			_btn("SharingDispatch",_tr("留给下一班邮车","Leave for next post"),Rect2(951,682,436,63),_confirm,true).grab_focus()
		return
	var accepting:=Week.accepting_parcels(journey.state)
	var brought:=_brought_today()
	var held:bool=accepting and not brought.is_empty()
	if day==1 and not held:
		var text:String=Week.Letters.data.notice[int(english)]
		var notice:=UI.body(stock,text.get_slice(" / ",1) if " / " in text else text,Rect2(38,111,416,375 if english else 314),23)
		notice.name="CollectionNotice"
		if english:notice.add_theme_constant_override("line_separation",3)
		picture(stock,Art.texture("reading_book"),Rect2(60,491 if english else 445,146,104 if english else 121),-6)
		var marker:=picture(stock,Art.texture("bookmark"),Rect2(192,502 if english else 456,46,86),8)
		# Slip the bookmark above the cover, not underneath the entire book.
		if not w.seen.has("bookmark_demo"):
			marker.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD).tween_property(marker,"position",Vector2(135,484 if english else 435),.28)
			w.seen.bookmark_demo=true
			queued=true
			_delay()
		else:marker.position=Vector2(135,484 if english else 435)
	else:
		var tag:Array=[[],
			["书寄阅读室，画具寄活动室","Books for the reading room\nArt supplies for the hall"],
			["给社区中心的共享柜\n南星的毛巾和牙刷，cici 的信","For the shared cupboard\nStar South’s towels and toothbrushes, and a letter from cici"],
			["今天寄三张唱片去活动室\n暖灯那张等明天的护垫","Three records for the hall\nLamplight goes with the padding tomorrow"],
			["昨天那张暖灯有护垫了\n徽章上的彩带怕压","Padding for Lamplight is here\nThe ribbons crease easily"]]
		var instruction:String=tag[day][int(english)]
		if day==4 and "P07" in w.done:
			instruction=instruction.get_slice("\n",0)
		var line:=UI.body(stock,instruction,Rect2(40,124,412,166),25)
		line.name="RoutingNote"
		if held:
			_on_the_round(stock,brought[0])
		else:
			picture(stock,Art.texture(["","","towel_folded","sleeve_lamp","rosette_rae"][day]),Rect2(123,296,212,255),-7)
	# A notice can be read from the start. Do not present a packing checklist
	# before Anne has had a chance to deliver her first letter.
	if day==1 and not accepting:
		picture(row,Art.texture("tray"),Rect2(698,173,672,402))
		_btn("BackToMail",_tr("收起告示","Put away"),Rect2(876,630,317,62),_exit).grab_focus()
		return
	var first:Button
	var resume:=false
	for i in 2:
		var p:String=Week.TASKS[day][i]
		var x:=666+429*i
		var label:String=Titles[p][int(english)]
		var obj:=_btn("Pack"+p,label,Rect2(x,469,399,66),_start.bind(p))
		if p not in w.done and (first==null or (not resume and w.drafts.has(p))):
			first=obj
			resume=w.drafts.has(p)
		var lift:=ParcelPick.new()
		Wood.bare(lift)
		lift.name="Pick"+p
		lift.accessibility_name=label
		lift.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		UI.place(lift,row,Rect2(x,146,391,300))
		var closed:bool=p in w.done
		picture(lift.face,Art.texture("tied" if closed else "carton"),Rect2(4,60,382,242))
		if not closed:
			picture(lift.face,Art.texture(Titles[p][2]),Rect2(63,4,251,156),-6 if i==0 else 7)
		lift.pressed.connect(_cue.bind("paper"))
		lift.pressed.connect(_start.bind(p))
	# Untied parcels already open at the touch of a hand. Keep one focus
	# target for a keyboard player and show a manifest only when it exists.
	_btn("SharingDeposits",_tr("随箱的便条","Parcel notes"),Rect2(667,593,258,63),_deposits.bind(0))
	_btn("SharingExtras",_tr("捎点东西","Enclose a gift"),Rect2(949,593,258,63),_extras.bind(0))
	_btn("SharingWrite",_note_title(),Rect2(1231,593,258,63),_write_note.bind("Anne"))
	if first!=null:
		first.grab_focus()
	else:
		_btn("SharingDispatch",_tr("寄件清单","Packing list"),Rect2(1090,698,399,66),_confirm,true).grab_focus()
	if day==4:_btn("PackP06b",_tr("旧底单","Old slips"),Rect2(116,761,258,58),_start.bind("P06b"))
	if day==1 and not w.seen.has("intro"):
		_btn("SharingIntro","Mossner",Rect2(115,761,261,56),_talk.bind("intro"))
	if day in [2,3,4]:
		_btn("OpenLocalBook",["","","Recipes","Listen","Zine"][day] if english else ["","","翻翻食谱","听一张","翻画册"][day],Rect2(382,761,222,58),_book.bind(["","","food","records","fashion"][day]))


func _shelf()->void:
	_surface("shelf",_tr("重摆包裹","Repack parcels"))
	var i:=0
	for id:String in Titles:
		var x:=158+433*(i%3)
		var y:=128+211*int(i/3.0)
		picture(row,Art.texture(Titles[id][2]),Rect2(x+115,y,162,111),-4)
		var pick:=_btn("Pack"+id,Titles[id][int(english)],Rect2(x,y+119,390,58),_start.bind(id))
		if i==0:pick.grab_focus()
		i+=1
	_tip("原底单留着，只重摆这箱","The original receipt stays on file")

func _start(id:String)->void:
	if mode=="office" and not Week.accepting_parcels(journey.state):return
	_handle_tray(Week.ON_TABLE.get(id,[]))
	key=id
	undo.clear()
	_build_table()

func _build_table()->void:
	_surface("packing",Titles[key][int(english)])
	table=Cartons.new() if key in Week.Boxes.BOXES else Paper.new()
	if key in Week.Boxes.BOXES:
		var title_strip:=row.find_child("PackingHeading",true,false).get_parent()
		row.remove_child(title_strip)
		title_strip.queue_free()
		UI.place(table,row,Rect2(50,0,1500,780))
		table.accessibility_description=Titles[key][int(english)]
		row.move_child(row.get_node("CloseSharing"),-1)
	else:
		UI.place(table,row,Rect2(50,100,1500,680))
	table.hint.connect(_tip)
	table.cue.connect(_cue)
	table.changed.connect(_placement)
	table.setup(key,english,w.drafts.get(key,{}))
	marked=table.snapshot()
	_btn("SharingUndo",_tr("撤销","Undo"),Rect2(769,804,132,59),_undo)
	_btn("SharingReset",_tr("重摆","Reset"),Rect2(914,804,138,59),_reset)
	_btn("SharingHelp",_tr("请 Mossner 帮忙","Ask Mossner"),Rect2(1065,804,252,59),table.assist)
	_btn("SharingReady",_tr("收好","Finish"),Rect2(1332,804,212,59),_finish,true)
	if key=="P05":_btn("PlaySelection",_tr("试听","Listen"),Rect2(144,26,223,55),_book.bind("records"))

func _placement(data:Dictionary)->void:
	if marked==data or not Week.valid_pose(key,data):return
	_push_undo()
	marked=data.duplicate(true)
	w.drafts[key]=marked
	w.done.erase(key)
	queued=true
	_delay()

func _delay()->void:
	# Coalesce a run of moves. A single plain-data snapshot is taken only when
	# the hand comes to rest, never inside the motion or drawing code.
	if not has_node("Settle"):return
	get_node("Settle").start(.52)

func _ready()->void:
	var timer:=Timer.new()
	timer.name="Settle"
	timer.one_shot=true
	add_child(timer)
	timer.timeout.connect(_settled)

func _settled()->void:
	if sealing or not queued or is_instance_valid(error):return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_delay()
		return
	_store()

func _push_undo()->void:
	undo.append({"draft":marked.duplicate(true),"finished":w.done.has(key)})
	if undo.size()>60:undo.pop_front()

func _undo()->void:
	if table.cancel_drag() or undo.is_empty():return
	var previous:Dictionary=undo.pop_back()
	w.drafts[key]=previous.draft
	if previous.finished and Week.valid_pose(key,previous.draft,true):w.done[key]=true
	else:w.done.erase(key)
	queued=true
	_build_table()
	_delay()

func _reset()->void:
	_push_undo()
	w.drafts.erase(key)
	w.done.erase(key)
	queued=true
	_build_table()
	_delay()

func _finish()->void:
	if view!="packing" or sealing or is_instance_valid(error):return
	if not table.ready_to_seal():
		table.explain()
		return
	w.drafts[key]=table.snapshot()
	w.done[key]=true
	_cue("parcel_lid_close" if key in Week.Boxes.BOXES else "paper_stop")
	if mode=="replay":
		_home()
		return
	# Keep the actual table in view during the verified write. Nothing in
	# the next tray can be selected before its receipt is on disk.
	get_node("Settle").stop()
	sealing=true
	row.process_mode=Node.PROCESS_MODE_DISABLED
	row.mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_DISABLED
	var ok:bool=await journey.file_packing(get_tree(),day,w)
	sealing=false
	if not is_inside_tree():return
	if ok:
		queued=false
		_home()
	else:
		_save_problem(_home)

func _book(id:String)->void:
	var return_to_table:=view=="packing"
	var return_to_deposits:=view=="deposits"
	_surface("read","")
	for control in row.get_children():
		control.hide()
	reader=Library.new()
	UI.place(reader,row,Rect2(0,0,1600,900))
	reader.cue.connect(_cue)
	reader.changed.connect(_reading.bind(id))
	var after:Callable=_build_table if return_to_table else (_deposits.bind(page) if return_to_deposits else _home)
	reader.closed.connect(_store.bind(after))
	var settings:Dictionary=w.books.get(id,{}).duplicate()
	settings.day=day
	settings.theo_seen="N16" in w.seen
	settings.sorted="P05" in w.done
	settings.remaining=w.drafts.get("P05",{}).get("sleeve",[-1,-1,-1]).count(-1)
	reader.setup(host,english,id,settings)

func _reading(data:Dictionary,id:String)->void:
	w.books[id]=data.duplicate(true)
	if id=="records" and int(data.get("played_day",0))==3 and not data.get("played_ids",[]).is_empty():
		w.seen.played3=true
	queued=true
	_delay()

func _deposits(index:int)->void:
	var groups:=Week.groups(day)
	# Bring the parcels Anne took in on her round to the front. Browsing one
	# person's note must never collect every remaining parcel in town.
	var brought:=_brought_today()
	for id:String in brought:groups.erase(id)
	groups=brought+groups
	page=posmod(index,groups.size())
	key=groups[page]
	_handle_tray([key])
	var g:Dictionary=Week.Gifts.data[key]
	_surface("deposits",_tr("托盘与寄语","Items & notes"))
	var stock:=UI.paper_leaf(row,Rect2(903,159,537,533))
	UI.label(stock,g.name[int(english)],Rect2(49,51,440,67),34,Teal)
	UI.body(stock,_gift_line(key),Rect2(49,120,435,114),23)
	var note_id:="G10" if key=="G11" else key
	var note:String=w.edits.get(note_id,Week.Letters.data.notes.get(note_id,["",""])[int(english)])
	UI.body(stock,note,Rect2(49,241,436,237),25)
	var things:Array=DEPOSITS[key].keys()
	if key=="G06":things=["disc_lamp"] if day==4 else ["disc_wave","disc_orange","disc_night"]
	for i in things.size():
		var obj:String=things[i]
		var pose:Vector4=DEPOSITS[key][obj]
		var folded:=obj=="hat"
		var art:=Art.texture(REVERSE[obj] if folded else obj)
		var span:=Art.extent(art)
		span*=pose.z/maxf(span.x,span.y)
		# Enclose the tilted drawing and keep a generous target for small
		# pins, clips and charms without enlarging the art itself.
		var angle:=deg_to_rad(pose.w)
		var bounds:=Vector2(span.x,0).rotated(angle).abs()+Vector2(0,span.y).rotated(angle).abs()
		var target:=(bounds+Vector2(22,22)).max(Vector2(100,100)).ceil()
		var hold:=Wood.bare(Button.new())
		hold.name="Inspect_"+obj
		hold.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		hold.accessibility_name=_tr("细看","Inspect")+"  "+g.label[int(english)]+"  "+str(i+1)
		UI.place(hold,row,Rect2(Vector2(pose.x,pose.y)-target*.5,target))
		picture(hold,art,Rect2((target-span)*.5,span),pose.w)
		hold.pressed.connect(_look.bind(obj,folded))
		if key not in SEPARATE_PIECES and g.items[obj]>1:
			var count:=UI.label(row,"× %d"%int(g.items[obj]),Rect2(pose.x-39,pose.y+target.y*.5,78,37),22,Mist)
			count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_btn("PreviousDonation","◀",Rect2(58,345,78,77),_deposits.bind(page-1))
	_btn("NextDonation","▶",Rect2(1466,345,78,77),_deposits.bind(page+1)).grab_focus()
	if key in Books and not (key=="G06" and day==4):_btn("ReadDonation",_tr("试听","Listen") if key=="G06" else _tr("翻开看看","Open book"),Rect2(902,706,265,59),_book.bind(Books[key]))
	if Week.permitted_edit(w,note_id):_btn("EditDonation",_tr("商量措辞","Review wording"),Rect2(902,706,265,59),_write_note.bind(note_id))
	_btn("BackToTray",_tr("放回托盘","Back to tray"),Rect2(1193,706,245,59),_home)
	_tip("顺路收件" if key in w.offered else "柜台收件","Collected on the round" if key in w.offered else "Left at the counter")
	if key in ["G10","G11"]:_tip("当天送厨房，不跟点心装在一起","For the kitchen today, separate from the boxed snacks.")
	elif key=="G06" and day==4:_tip("昨天留下的那张唱片，旁边要垫好","The record we held back yesterday goes with the pad today.")
	var local:=Week.local_choices(w,"post_office_room",day)
	for id:String in local:
		if (id=="N01" and key=="G01") or (id in ["N02","N03"] and page==0):
			_btn("OfficeAside",_tr("问问 Mossner","Ask Mossner"),Rect2(232,689,352,60),_talk.bind(id))
			break

func _look(obj:String,turned:bool)->void:
	var g:Dictionary=Week.Gifts.data[key]
	inspected=obj
	_surface("inspect",g.name[int(english)])
	_cue("pin_clasp" if obj.begins_with("rosette") else "paper_touch")
	var shown:String=REVERSE[obj] if turned else obj
	# Inspect small keepsakes at five times their tabletop size. A large
	# book or game is already readable before reaching that magnification.
	var pose:Vector4=DEPOSITS[key][obj]
	var art:=Art.texture(shown)
	var extent:=Art.extent(art)
	extent*=minf(pose.z*5.0/maxf(extent.x,extent.y),minf(760.0/extent.x,551.0/extent.y))
	var target:=(extent+Vector2(20,20)).max(Vector2(200,200)).ceil()
	var item:=Wood.bare(Button.new())
	item.name="Closeup"
	item.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	if shown=="open_board":
		UI.place(item,row,Rect2(276,174,1044,500))
		picture(item,art,Rect2(0,0,685,500))
		picture(item,Art.texture("stones"),Rect2(701,88,327,266),5)
	else:
		UI.place(item,row,Rect2(Vector2(800,405)-target*.5,target))
		picture(item,art,Rect2((target-extent)*.5,extent))
	var back:=_btn("ReturnToNote",_tr("放回去","Put it back"),Rect2(854 if obj in REVERSE else 643,715,314,67),_return_item.bind(obj))
	if obj in REVERSE:
		var caption:=_tr("翻过来","Turn over")
		if obj.begins_with("disc_"):caption=_tr("看唱片","See the record") if turned else _tr("看封套","See the sleeve")
		elif obj.begins_with("rosette"):caption=_tr("看正面","See the front") if turned else _tr("看背扣","See the pin")
		elif obj=="sword":caption=_tr("取下剑鞘","Remove sheath") if turned else _tr("合上剑鞘","Fit sheath")
		elif obj in ["towel","hat"]:caption=_tr("展开","Unfold") if turned else _tr("折好","Fold")
		else:caption=_tr("收好","Close") if turned else _tr("打开看看","Open it")
		var flip:=_look.bind(obj,not turned)
		item.accessibility_name=caption
		item.pressed.connect(flip)
		_btn("FlipItem",caption,Rect2(428,715,314,67),flip).grab_focus()
	else:
		back.grab_focus()
		item.accessibility_name=back.text
		item.pressed.connect(_return_item.bind(obj))

func _return_item(obj:String)->void:
	_deposits(page)
	row.get_node("Inspect_"+obj).grab_focus()

func _write_note(id:String)->void:
	if id!="Anne" and not Week.permitted_edit(w,id):return
	key=id
	var own:=id=="Anne"
	_surface("note",_tr("留张纸条","Leave a note") if own else _tr("商量措辞","Review the wording"))
	UI.paper_leaf(row,Rect2(275,165,1050,512))
	var old:String=w.note if own else w.get("joint_draft",w.edits.get(id,Week.Letters.data.notes[id][int(english)]))
	UI.label(row,"Anne" if own else Week.Gifts.data[id].name[int(english)],Rect2(360,231,875,55),31,Teal)
	typing=TextEdit.new()
	typing.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	typing.add_theme_font_size_override("font_size",28)
	typing.add_theme_color_override("font_color",Ink)
	for state in ["normal","focus"]:typing.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	UI.place(typing,row,Rect2(360,311,871,273))
	typing.text=old
	typing.grab_focus()
	var size_hint:=UI.label(row,"",Rect2(1012,600,193,50),20,Teal)
	size_hint.name="NoteCount"
	size_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	typing.text_changed.connect(_count_note.bind(size_hint))
	_count_note(size_hint)
	_btn("DiscardChanges",_tr("放弃改动","Discard edits"),Rect2(199,33,245,56),_discard_note)
	if own:
		_btn("SimpleNote",_tr("用一张普通卡片","Use a simple card"),Rect2(275,708,303,64),_sample)
		_btn("KeepDraft",_tr("只存草稿","Keep as draft"),Rect2(602,708,282,64),_save_note.bind(false))
	else:
		_btn("KeepDraft",_tr("只存草稿","Keep as draft"),Rect2(275,708,303,64),_save_note.bind(false))
	_btn("EncloseNote",_tr("随箱捎上","Send with parcel") if own else _tr("用这一版","Use this version"),Rect2(986,708,339,64),_save_note.bind(true),true)

func _discard_note()->void:
	if key=="Anne":_home()
	else:_deposits(page)

func _count_note(show:Label)->void:
	var count:=typing.text.strip_edges().length()
	show.text=str(count)+" / 420"
	show.add_theme_color_override("font_color",Color("923f34") if count>420 else Teal)

func _sample()->void:
	if not typing.text.strip_edges().is_empty():
		_tip("纸条上已经有字了","There’s already a note here.")
		return
	typing.select_all()
	typing.insert_text_at_caret(Week.Letters.data.samples[1 if w.packed.is_empty() else 0][int(english)])
	typing.grab_focus()

func _save_note(include:bool)->void:
	var text:=typing.text.strip_edges()
	if text.length()>420 or (include and text.is_empty()):
		_tip("纸条限 1 至 420 字","The note has room for 1–420 characters.")
		return
	if key=="Anne":
		w.note=text
		w.post_note=include
		_store(_home)
	else:
		if include:
			w.edits[key]=text
			w.erase("joint_draft")
		else:w.joint_draft=text
		_store(_deposits.bind(page))

func checkpoint_for_quit()->bool:
	if mode=="replay":return true
	if sealing:return journey.finish_packing()
	if is_instance_valid(error):return false
	if view=="note" and key=="G10" and is_instance_valid(typing) and typing.text.strip_edges()!=w.get("joint_draft",w.edits.get(key,Week.Letters.data.notes[key][int(english)])):
		if typing.text.strip_edges().length()>420:
			_tip("纸条最多 420 字","The note has room for 420 characters.")
			return false
		w.joint_draft=typing.text.strip_edges()
		queued=true
	if view=="note" and key=="Anne" and is_instance_valid(typing) and typing.text.strip_edges()!=w.note:
		var draft:=typing.text.strip_edges()
		if draft.length()>420:
			_tip("纸条限 1 至 420 字","The note has room for 1–420 characters.")
			return false
		w.note=draft
		w.post_note=false
		queued=true
	return not queued or _write()

func _extras(index:int)->void:
	var list:Array=w.bag.keys()
	for site:String in ["post_office_room","workbench"]:
		for id:String in Week.local_choices(w,site,day):
			if id.begins_with("C"):list.append(id)
	if list.is_empty():
		_tip("邮袋里没有可随寄的东西","Nothing in the bag to enclose")
		return
	list.sort()
	page=posmod(index,list.size())
	_gift(list[page],list.size())

func _gift(code:String,count:=1)->void:
	key=code
	var g:Dictionary=Week.Gifts.data[key]
	_surface("gift",g.label[int(english)])
	var packed:bool=key in w.packed
	var mine:bool=key in w.bag
	picture(row,entry_texture(w,key),Rect2(444,120,712,376),-4)
	var origin:=UI.paper_leaf(row,Rect2(325,514,950,130))
	UI.body(origin,Week.gift_origin(code,english),Rect2(47,22,854,88),23)
	if count>1:
		_btn("PreviousGift","◀",Rect2(265,327,88,78),_extras.bind(page-1))
		_btn("NextGift","▶",Rect2(1245,327,88,78),_extras.bind(page+1))
	var text:=_tr("取回","Take back") if packed else _tr("放进包裹","Add to parcel")
	if not mine:text=_tr("放进邮袋","Keep in bag")
	if not w.ledger.has(str(day)):
		_btn("KeepOrSendGift",text,Rect2(822,667,350,67),_choose.bind(count),true).grab_focus()
	_btn("KeepGift",_tr("返回","Back"),Rect2(420,667,342,67),_home)
	if mine and g.copy:_tip("寄副本，原件留下","Only the copy will travel.")
	if not mine and key!="C04":_tip("工作台备用","A spare from the workroom.")

func _choose(count:int)->void:
	if key in w.bag:
		if not Week.toggle(w,key):return
		if w.packed.is_empty():
			# Never rewrite a personal message. Only adjust an untouched
			# sample that explicitly describes an enclosed gift.
			for locale in 2:
				if w.note==Week.Letters.data.samples[0][locale]:
					w.note=Week.Letters.data.samples[1][locale]
	else:
		if not Week.pick(w,key,"post_office_room" if key=="C04" else "workbench",day):return
	_cue("paper_touch")
	_store(_gift.bind(key,count))


func _talk(id:String)->void:
	_surface("talk","Mossner")
	var turns:Array=Week.Letters.data.intro if id=="intro" else Week.Letters.data.chat[id].turns
	var text:PackedStringArray=[]
	for line:Dictionary in turns:
		text.append(line.speaker+("   " if english else "　")+_tr(line.zh,line.en))
	var stock:=UI.paper_leaf(row,Rect2(683,160,735,518))
	UI.body(stock,"\n\n".join(text),Rect2(65,74,610,369),27)
	picture(row,Art.texture("sheathed" if id in ["N01","N02"] else "tray"),Rect2(113,261,521,348))
	_btn("HeardMossner",_tr("收好","Back to the tray"),Rect2(1011,708,315,60),_heard.bind(id)).grab_focus()

func _heard(id:String)->void:
	w.seen[id]=true
	_store(_home)

func _receipt_state(lot:Dictionary)->String:
	if lot.get("returned",false):return _tr("退回邮局","Returned")
	var everything_returned:bool=not lot.items.is_empty() and lot.items.all(func(item:Dictionary)->bool:return item.get("returned",false))
	if everything_returned and (not lot.get("delivered_at",0) or str(lot.get("note","")).is_empty()):
		return _tr("退回邮局","Returned")
	return _tr("等候签收","Unconfirmed")

func _receipts()->void:
	_surface("receipts",_tr("寄件底单","Postal receipts"))
	var slip:=UI.paper_leaf(row,Rect2(446,124,704,566))
	UI.body(slip,_tr("还有回执没收到","Still waiting for a signature"),Rect2(69,70,567,152),27)
	var entries:PackedStringArray=[]
	for i in range(1,5):
		var lot:Dictionary=w.ledger.get(str(i),{})
		if lot.is_empty():continue
		var status:=_receipt_state(lot)
		entries.append(_tr(["周一","周二","周三","周四"][i-1],["Mon","Tue","Wed","Thu"][i-1])+"     ·     "+status)
	UI.body(slip,"\n".join(entries),Rect2(71,238,565,242),25)
	_btn("PutBackSlips",_tr("放回去","Put away"),Rect2(453,713,281,61),request_close).grab_focus()
	_btn("RetryDelivery",_tr("凭底单补寄","Send again"),Rect2(780,713,361,61),_retry_delivery,true)

func _retry_delivery()->void:
	if not journey.retry_sharing_delivery():
		_tip("没寄成，底单还在","Couldn’t hand these over. Your receipts are safe. Try again.")
		return
	_cue("stamp")
	w=journey.state.sharing_week.duplicate(true)
	_surface("receipts",_tr("寄件底单","Postal receipts"))
	picture(row,Art.texture("sent_tray"),Rect2(454,165,682,398))
	_btn("PutBackSlips",_tr("收好底单","Put away receipts"),Rect2(634,697,332,68),request_close).grab_focus()
	_tip("回执都收齐了","The signed receipts are back.")

const BOX_LABELS={
	"reading_room":["阅读室书箱","Reading room"],"workshop":["手工材料箱","Craft supplies"],
	"activity":["活动室用箱","Activity room"],"pantry":["食品箱","Pantry"],
	"supply":["生活用品箱","Shared supplies"],"music":["唱片箱","Records"],
	"kitchen":["当日鲜食","Fresh food"]}

# Only the packed objects on the receipt count as gifts. A sheathed model
# and a filled pouch also carry the original tickets for their contents.
static func _box_count(box:Dictionary)->int:
	var count:=0
	for layer:Array in box.layers:
		for piece:Dictionary in layer:
			count+=int(not piece.instance.is_empty())+piece.inside.size()
	return count

func _dispatch_preview(boxes:Array[Dictionary])->void:
	if boxes.is_empty():
		picture(row,Art.texture("sent_tray"),Rect2(86,180,740,470)).name="DispatchTray"
		return
	# One ruler for the whole day. The floor excludes the walls and front lip.
	var largest:=Vector2.ZERO
	for box:Dictionary in boxes:
		largest=largest.max(Vector2(box.width,box.depth))
	var cm:=minf(800.0/largest.x,544.0/largest.y)
	_dispatch_page=Vector2i.ZERO
	var many:=boxes.size()>1
	UI.paper_leaf(row,Rect2(56 if many else 134,728,800 if many else 644,65))
	var slip:=UI.paper_heading(row,"",Rect2(133,731,646,59),23)
	slip.name="BoxLabel"
	slip.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	UI.contain_caption(slip)
	if many:
		for direction in [-1,1]:
			var arrow:="◀" if direction<0 else "▶"
			var bounds:=Rect2(60 if direction<0 else 780,730,72,61)
			var move:=UI.ink_action(row,arrow,bounds,_show_box.bind(boxes,cm,direction))
			move.name="PreviousBox" if direction<0 else "NextBox"
			move.accessibility_name=_tr("上一箱","Previous box") if direction<0 else _tr("下一箱","Next box")
	_show_box(boxes,cm,0)

func _show_box(boxes:Array[Dictionary],cm:float,step:int)->void:
	var old:=row.get_node_or_null("DispatchBox")
	if old:
		row.remove_child(old)
		old.queue_free()
		_cue("paper_touch")
	_dispatch_page.x=posmod(_dispatch_page.x+step,boxes.size())
	var box:Dictionary=boxes[_dispatch_page.x]
	var layers:Array=box.layers
	var count:=_box_count(box)
	var purpose:String=BOX_LABELS[box.shelf][int(english)]
	if box.get("kind")=="P01" and box.shelf=="activity":purpose=_tr("画具箱","Art supplies")
	if box.get("kind")=="P02":purpose=_tr("模型展示箱","Display model")
	var text:="%s   ·   %d × %d × %d cm"%[purpose,box.width,box.depth,box.height]
	if boxes.size()>1:
		text="%d / %d      "%[_dispatch_page.x+1,boxes.size()]+text
		if count>0:text+="   ·   "+(_tr("1 件","1 item") if count==1 else _tr("%d 件","%d items")%count)
	row.get_node("BoxLabel").text=text
	var span:=Vector2(box.width,box.depth)*cm
	var tray:=Control.new()
	tray.name="DispatchBox"
	tray.mouse_filter=MOUSE_FILTER_IGNORE
	UI.place(tray,row,Rect2(Vector2(456,424)-span*.5,span).grow(8))
	UI.paper_shadow(tray,tray.size,.7)
	Carton.packing_tray(tray,true)
	Carton.gift_lining(tray)
	Carton.packing_front(tray)
	# Only a stacked box needs a bookmark. Keep the tabs in place when
	# changing layers so that both keyboard focus and the pointer stay put.
	if layers.size()>1:
		var top:=(tray.size.y-70*layers.size())*.5
		for n in layers.size():
			var number:String=str(n+1) if english else ["一","二","三"][n]
			var bounds:=Rect2(tray.size.x-2,top+70*n+4,68,62)
			var tab:=UI.ink_action(tray,number,bounds,_show_layer.bind(tray,layers,cm,n))
			tab.name="LayerTab%d"%(n+1)
			tab.accessibility_name=_tr("第 %s 层","Layer %s")%number
			tab.toggle_mode=true
			tab.add_theme_font_size_override("font_size",25)
			for state:String in ["normal","hover","pressed","hover_pressed"]:
				var tint:=Color("efd9b5") if state=="normal" else Color("fff0ce")
				tab.add_theme_stylebox_override(state,UI.label_stock(tint,Vector2(2,2)))
			var mark:=ColorRect.new()
			mark.name="Mark"
			mark.color=Teal
			mark.mouse_filter=MOUSE_FILTER_IGNORE
			UI.place(mark,tab,Rect2(9,20,4,22))
	# A player can pack the upper tray first and leave the floor empty.
	var first:=0
	while first+1<layers.size() and layers[first].is_empty():first+=1
	_show_layer(tray,layers,cm,first)

func _show_layer(tray:Control,layers:Array,cm:float,index:int)->void:
	if layers.size()>1:
		for n in layers.size():
			var tab:=tray.get_node("LayerTab%d"%(n+1)) as Button
			tab.set_pressed_no_signal(index==n)
			tab.get_node("Mark").visible=index==n
	var old:=tray.get_node_or_null("Contents")
	if old:
		if index==_dispatch_page.y:return
		tray.remove_child(old)
		old.queue_free()
		_cue("paper_touch")
	_dispatch_page.y=index
	var layer:Array=layers[index]
	var span:=tray.size-Vector2(16,16)
	var contents:=UI.place(Control.new(),tray,Rect2(Vector2(8,8),span))
	contents.name="Contents"
	contents.mouse_filter=MOUSE_FILTER_IGNORE
	if layer.is_empty():
		var empty:=UI.label(contents,_tr("这一层是空的","Empty layer"),Rect2(0,span.y*.5-23,span.x,46),22)
		empty.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	for i in layer.size():
		var piece:Dictionary=layer[i]
		var area:Rect2=piece.rect
		var size_px:=area.size*cm
		# The plan stores the footprint AFTER turning. Give the texture its
		# original axes, then rotate around the exact centre of that footprint.
		if piece.turn==1:size_px=Vector2(size_px.y,size_px.x)
		var bounds:=Rect2(area.get_center()*cm-size_px*.5,size_px)
		var code:=str(piece.instance).get_slice("/",0)
		var art:=entry_texture(w,code) if code in w.copies and piece.id!="scroll" else Art.texture(piece.id)
		var printout:=picture(contents,art,bounds,piece.angle)
		printout.name="Packed%d_%s"%[i,piece.id]

func _confirm()->void:
	if day!=5 and not Week.all_done(w,day):return
	# The remaining signed deposits reach the counter by this collection.
	# Reviewing them does not send anything or claim a conversation.
	if day!=5:_handle_tray(Week.groups(day))
	_surface("confirm",_tr("留给下一班邮车？","Leave these for the next post?") if day==5 else _tr("寄件清单","Packing list"))
	var boxes:=Dispatch.plan(w,day)
	_dispatch_preview(boxes)
	var stock:=UI.paper_leaf(row,Rect2(946,118,548,590))
	stock.name="DispatchList"
	var total:=0
	for box:Dictionary in boxes:total+=_box_count(box)
	var heading:=_tr("共 %d 件","%d items")%total
	if total==1:heading=_tr("共 1 件","1 item")
	if total==0:heading=_tr("随寄纸条","Your note")
	UI.paper_heading(stock,heading,Rect2(44,31,320,56),25)
	var content:PackedStringArray=[]
	for id:String in Week.groups(day)+w.packed:
		var g:Dictionary=Week.Gifts.data[id]
		var place:=_tr("    ·    今天送厨房","    ·    Kitchen today") if id in ["G10","G11"] else ""
		content.append(g.name[int(english)]+"    "+_gift_line(id)+place)
	if w.post_note:content.append("Anne    "+w.note)
	var manifest:=UI.body(stock,"\n\n".join(content),Rect2(44,102,460,442),23)
	manifest.name="Manifest"
	UI.page_edges(stock,manifest,Rect2(374,31,129,56),english)
	_btn("ReviewDispatch",_tr("再看看","Keep packing"),Rect2(946,728,260,65),_home).grab_focus()
	_btn("SealSharingParcel",_tr("留下","Leave here") if day==5 else _tr("寄出","Send"),Rect2(1226,728,268,65),_seal,true)
	if not w.note.is_empty() and not w.post_note:
		_tip("草稿留在这里，不随箱寄","Draft note stays here")
	elif w.bag.size()>w.packed.size():
		_tip("没装箱的还在邮袋里","Unpacked items stay in your bag")

func _seal()->void:
	var copy:=w.duplicate(true)
	if not Week.seal(copy,day):return
	w=copy
	_store(_sent)

func _sent()->void:
	_cue("stamp")
	_home()
	var paper:=row.get_node_or_null("PutAwayReceipt")
	if paper:paper.grab_focus()

func request_close()->void:
	if sealing or is_instance_valid(error):return
	if is_instance_valid(reader):
		reader.request_close()
		return
	if is_instance_valid(table) and table.cancel_drag():return
	if view=="inspect":
		_return_item(inspected)
		return
	if view=="note" and key=="G10":
		if typing.text.strip_edges()!=w.get("joint_draft",w.edits.get(key,Week.Letters.data.notes[key][int(english)])):_save_note(false)
		else:_deposits(page)
		return
	if view=="note" and key=="Anne" and typing.text.strip_edges()!=w.note:
		_save_note(false)
		return
	if view in ["shelf","home","receipts"] or mode=="bag":
		if queued:_store(_exit)
		else:_exit()
	elif view=="packing":_store(_home)
	else:_home()

func _exit()->void:
	var game=host
	var origin:=mode
	var id:=source
	game._close(true)
	if origin=="replay":game._chapter_select()
	elif origin=="bag":game._bag("sharing/"+id,false,true)
	elif game.view=="post_office_room":
		game.campaign._refresh_task_caption()
		mount(game.campaign,game.post_office_room_index)

