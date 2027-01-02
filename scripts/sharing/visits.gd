extends RefCounted
## Location-specific invitations never call open_current or advance the clock.
const Portrait = preload("res://scripts/rebuild/authored_dialogue_art.gd")
const Week = preload("res://scripts/sharing/week.gd")
const Art = preload("res://scripts/sharing/art.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
const Talk = preload("res://scripts/rebuild/scene_dialogue.gd")
const Faces = preload("res://scripts/campaign/campaign_art.gd")
const STOPS := ["statue", "market", "community_center", "food_truck", "lookout",
	"residential", "chess_stall", "bus_stop", "bookstore", "tarot_shop", "record_store"]
const INDOORS := ["bookstore", "tarot_shop", "record_store"]
const LABELS := {
	"shore": ["潮线旁", "Tide line"], "market": ["罐头摊", "Market stall"],
	"community_center": ["值班台", "Front desk"], "food_truck": ["餐车旁", "At the truck"],
	"lookout": ["栏杆边", "By the rail"], "residential": ["海阶楼下", "Sea Steps"],
	"chess_stall": ["棋桌旁", "Chess table"], "bus_stop": ["候车长椅", "Bus stop bench"],
	"bookstore": ["书店留物", "Bookshop"], "tarot_shop": ["桌边小册", "At the table"],
	"record_store": ["唱片柜", "Record rack"]
}
const BOOKS := {
	"records": ["唱片目录", "Record catalogue", "records"],
	"food": ["美食大全", "Cookbook", "food"],
	"fashion": ["穿搭画册", "Fashion zine", "fashion"],
	"fables": ["预言与梦", "Prophecies & Dreams", "fables"]
}
# Use the parcel in front of Anne as the invitation. This is the only
# visible caption on the street; keep the full inventory on the signed slip.
const SHORT_LABELS:={
	"G02":["书和书签","Books"], "G03":["六罐罐头","Six tins"],
	"G04":["粉徽章","Pink pin"], "G05":["紫徽章","Purple pin"],
	"G06":["四张唱片","Records"], "G07":["点心","Snacks"],
	"G08":["盒装桌游","Game box"], "G09":["毛巾","Towels"],
	"G10":["薯条","Fries"], "G11":["面包","Bread"],
	"G12":["创作小册","Art book"], "G13":["寓言集","Fables"],
	"G14":["星图","Star chart"], "G15":["素描本","Sketch pad"],
	"G16":["手账","Planner"], "G17":["小说","Novel"],
	"G18":["猫发卡","Cat clips"], "G19":["卫生巾","Pads"],
	"G21":["空白谱本","Staff paper"]}
static func _address(code:String,locale:int)->String:
	var room:=Week.common_room(code)
	if room.is_empty():return ["寄往邻镇","For the next town"][locale]
	return ("" if locale==1 else "邻镇 · ")+Week.ROOM_LABELS[room][locale]

const HANDOFF := {
	"N04":"G02","N07":"G03","N12":"G04","N13":"G05","N18":"G12","N20":"G13",
	"N22":"G14","N24":"G16","N26":"G15","N27":"G17","N28":"G18","N30":"G09",
	"N33":"G08","N38":"G19"
}
const NAMES := {"南星":"Star South","小浣熊":"Siri","老先生":"Arthur","海鸥":"Yolk"}
const ART := {
	"N05":"reading_book","N06":"bookmark","N08":"corn","N09":"phone",
	"N10":"rosette_rae","N11":"purple_star","N14":"ribbon","N15":"disc_wave",
	"N16":"disc_night","N17":"sleeve_wave","N19":"bread","N21":"fables",
	"N23":"folded_chart","N25":"pencils","N29":"portrait","N31":"fries",
	"N32":"bread","N34":"fries","N35":"reading_book","N36":"pads","N37":"cups"
}

static func _site(c: Node) -> String:
	var h: Control = c.host
	if not c.active() or not Week.unlocked(c.journey.state):
		return ""
	if h.view in INDOORS:
		return str(h.view)
	if h.view != "world" or not is_instance_valid(h.walker):
		return ""
	if h.walker.walking or h.walker.velocity.length_squared() > 1.0:
		return ""
	for place: String in STOPS:
		if c.at(place):
			return "shore" if place == "statue" else place
	return ""

# A shelf profile outlives the story. Require an actual visible page in THIS
# shift and never import remembered titles from a different game.
static func _remember_shelf(c: Node) -> void:
	var host: Control = c.host
	var state: Dictionary = c.journey.state
	if host.view != "bookstore" or not c.active() or not Week.unlocked(state) or int(state.day) >= 4:
		return
	if state.sharing_week.seen.has("shelf") or not is_instance_valid(host.modal):
		return
	var desk: Control = host.modal
	if desk.name != &"SolmereBooks" or not desk.is_visible_in_tree():
		return
	if desk.route.get("screen") != "reader" or not is_instance_valid(desk.canvas):
		return
	var page := desk.canvas.find_child("ReadPageNumber", true, false) as Control
	if not is_instance_valid(page) or not page.is_visible_in_tree():
		return
	var book := str(desk.route.get("id",""))
	if book.is_empty() or desk.lib.data.get("last","") != book:
		return
	# A rejected save must not be retried every sixth frame. A different
	# visible page (or a reopened desk) is a fresh opportunity.
	if desk.get_meta("sharing_page_attempt",0) == page.get_instance_id():
		return
	var retry := desk.has_meta("sharing_page_attempt")
	desk.set_meta("sharing_page_attempt",page.get_instance_id())
	var draft: Dictionary = state.sharing_week.duplicate(true)
	draft.seen.shelf = {"book":book, "day":int(state.day)}
	if not c.journey.commit_sharing(draft):
		_save_error(host)
	elif retry:
		host._clear_save_problem()

static func _save_error(host: Control) -> void:
	host._show_save_problem(host._tr("这次没存上，再试一次", "That didn’t save. You can try again."))

static func _displaced(c: Node, person: String, site: String) -> bool:
	var step: Dictionary = c.journey.current_step()
	var who := "Arthur" if person == "老先生" else person
	if step.get("speaker","") == who and step.get("place",site) != site:
		return true
	if person == "Theo":
		if c.theo_at_counter():
			return true
		# At dusk his ordinary walk takes him to the statue, not the shop.
		if site == "record_store" and absf(c.resident_foot("guitarist").x - c._anchor("record_store")) > 420.0:
			return true
	if person in ["闹闹","南星","咸鱼","cici"] and site != "chess_stall":
		if c.chess_guest() == {"闹闹":"Naonao","南星":"南星","咸鱼":"chef","cici":"community"}[person]:
			return true
	return false

static func _here(c: Node, actor: String) -> bool:
	var host: Control = c.host
	if host.view in INDOORS:
		return host.stage.get_meta("shop_actor","") == actor and host.stage.get_meta("keeper_location","") == "inside"
	if not c.resident_present(actor):
		return false
	var key := "NanxingWorld" if actor == "南星" else actor
	var sprite := host.resident_portrait(str(c.ACTORS.get(actor,actor)), key) as Control
	if not is_instance_valid(sprite) or not sprite.is_visible_in_tree():
		return false
	var where: Vector2 = sprite.get_global_transform_with_canvas() * (sprite.size * 0.5)
	var local: Vector2 = host.get_global_transform_with_canvas().affine_inverse() * where
	return Rect2(0,0,1600,900).has_point(local)

# The brief's short visits happen in their own portrait scenes. Existing
# appointments and chess shifts win, and the base schedule is never rewritten.
static func _nearby(c: Node, site: String, id: String) -> bool:
	var w: Dictionary = c.journey.state.sharing_week
	var minute := int(c.journey.state.get("minute", 540))
	var day := int(c.journey.state.day)
	if not Week.can_talk(w, id, day) or Week.on_counter(w,HANDOFF.get(id, "")):
		return false
	if Week.counter_opened(w, day) and (id in HANDOFF or id in ["N31", "N37"]):
		return false
	for line: Dictionary in Week.Letters.data.chat[id].turns:
		if _displaced(c, line.speaker, site):
			return false
	match id:
		"N04","N06","N35": return site == "bookstore" and _here(c,"bookseller")
		"N05":
			# Tuesday is Maya's day off. Take returns at the door before lunch.
			return c.host.view == "world" and minute < 720 and not c.theo_at_counter()
		"N07": return _here(c,"BEETMAN")
		"N08": return _here(c,"chef") and minute < 900
		"N09": return not c.shop_open("food_truck") and not c.shop_open("tarot_shop") and minute < 720
		"N10","N11": return minute >= 1095 and not c.resident_present("Naonao")
		"N12": return _here(c,"lookout")
		"N13","N14","N37":
			if id == "N37" and (w.offered.has("G04") or w.offered.has("G05")):
				return false
			return _here(c,"lookout") and minute >= 1095
		"N15","N17": return _here(c,"record_clerk")
		"N16": return _here(c,"record_clerk") and minute >= 900
		"N18","N19": return _here(c,"guitarist") or (site == "record_store" and _here(c,"record_clerk") and minute >= 900)
		"N20","N21": return _here(c,"TarotGuest") or (site == "community_center" and c._wednesday_stall())
		"N22": return minute >= 990
		"N23": return minute >= 1110
		"N24","N25": return minute >= 1110 and not c.resident_present("grocer")
		"N26": return not c._artist_unknown() and (minute < 1110 or w.seen.has("N25"))
		"N27": return minute >= 870 and not c.resident_present("FoodTruckGuest")
		"N28","N36": return _here(c,"community")
		"N29","N30": return _here(c,"community") and _here(c,"南星")
		"N31","N32":
			return _here(c,"chef") and not Week.on_counter(w,"G10") and not Week.on_counter(w,"G11") and int(c.journey.state.events.food_application.step) >= 2
		"N33": return c.chess_guest() == "resident"
		"N34": return c.chess_guest() == "resident" and (w.offered.has("G10") or w.ledger.get("2",{}).get("via",{}).has("G10"))
		"N38": return _here(c,"chef")
	return false

static func _book(site: String, day: int) -> String:
	match site:
		"food_truck": return "food" if day >= 2 else ""
		"record_store": return "records" if day >= 3 else ""
		"lookout": return "fashion" if day >= 4 else ""
		"bookstore","tarot_shop": return "fables" if day >= 3 else ""
	return ""

static func _choices(c: Node, site: String) -> Array:
	var state: Dictionary = c.journey.state
	var w: Dictionary = state.sharing_week
	var day := int(state.day)
	var options := Week.local_choices(w, site, day)
	if site == "community_center" and day == 3 and c._wednesday_stall():
		for extra: String in Week.local_choices(w,"tarot_shop",day):
			if extra in ["N20","G13"]:
				options.append(extra)
	var result := []
	var doorstep: bool = c.host.view == "world" and site in INDOORS
	for item: String in options:
		if doorstep and item != "N05":
			continue
		if item == "G15" and c._artist_unknown():
			continue
		if item.begins_with("N") and not _nearby(c,site,item):
			continue
		if item in ["G10","G11"] and (int(state.events.food_application.step)<2 or not c.shop_open("food_truck") or (w.seen.has("N31") and not w.seen.has("N32"))):
			continue
		result.append(item)
	var shelf := _book(site,day)
	if not shelf.is_empty() and not doorstep and (site != "food_truck" or c.shop_open("food_truck")):
		result.append(shelf)
	return result


# A signed object is still collectable without its sender. Highlight it only
# after the corresponding real errand or after hearing the offer. Never start
# a conversation, place an object in the bag, or consume the next mail action.
static func _along_route(s: Dictionary, site: String, options: Array) -> String:
	var w: Dictionary = s.sharing_week
	for chat: String in HANDOFF:
		var id: String = HANDOFF[chat]
		if w.seen.has(chat) and id in options and not w.seen.has("later_"+id):
			return id
	var events: Dictionary = s.events
	var preferred: Array = []
	match int(s.day):
		1:
			if events.get("mayor",{}).get("done",false) or events.get("offer",{}).get("done",false):
				preferred = ["G02","G03"]
		2:
			if site=="community_center" and int(events.get("returned_mayor",{}).get("step",0))>=3:
				preferred = ["G18","G09"]
			elif site=="food_truck" and (events.get("food_application",{}).get("done",false) or w.seen.has("N32")):
				preferred = ["G07","G10","G11","G19"]
		3:
			# Anonymous enquiries can be completed in either order.
			var answers: Dictionary = events.get("anonymous",{}).get("choices",{})
			if site=="lookout" and answers.has("1"):preferred=["G14"]
			if site=="community_center" and (events.get("cici_forward",{}).get("done",false) or answers.has("3")):preferred=["G13"]
			if site=="record_store" and w.seen.has("N15"):preferred=["G06"]
		4:
			if site=="lookout" and events.get("rae",{}).get("done",false):preferred=["G04"]
			if site=="chess_stall" and events.get("radio",{}).get("done",false):preferred=["G08"]
	for code: String in preferred:
		if w.seen.has("later_"+code) or Week.on_counter(w,code):return ""
		if code in options:return code
	return ""

# A Label with text and autowrap can keep its initial one-glyph width's
# minimum height. Lay out the blank label before assigning the actual line.
static func _caption(parent:Control, text:String, area:Rect2, points:int, lines:int, ink:=Color("493c30"))->Label:
	var label:=UI.label(parent,"",area,points,ink)
	UI.contain_caption(label,lines)
	label.text=text
	label.size=area.size
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return label

static func _prompt(tab: Button, site: String, lang: int, code: String) -> void:
	var previous:=tab.get_node_or_null("HandoffItem")
	if previous:
		tab.remove_child(previous)
		previous.queue_free()
	tab.set_meta("offering",code)
	if code.is_empty():
		tab.text=LABELS[site][lang]
		tab.accessibility_name=tab.text
		tab.tooltip_text=["看看这里有什么","Look around"][lang]
	else:
		var g: Dictionary=Week.Gifts.data[code]
		var icon:=Control.new()
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		UI.place(icon,tab,Rect2(0,0,218,62))
		Art.picture(icon,Art.texture(g.items.keys().front()),Rect2(14,8,50,46))
		icon.name="HandoffItem"
		# Leave the surrounding HUD tools and the current delivery target alone.
		tab.text=""
		var caption:=_caption(icon,SHORT_LABELS[code][lang],Rect2(66,4,140,54),23,1,Color("305e53"))
		caption.name="OutgoingCaption"
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		tab.accessibility_name=_address(code,lang)+" · "+g.name[lang]+" · "+g.label[lang]
		tab.tooltip_text=tab.accessibility_name
	UI.fit_action(tab,23)

static func refresh(c: Node) -> void:
	var host: Control = c.host
	if not is_instance_valid(host) or not is_instance_valid(host.stage):
		return
	var stage: Control = host.stage
	var tab := stage.get_node_or_null("SharingVisit") as Button
	if host.busy or is_instance_valid(host.modal):
		if tab:
			tab.hide()
		if not host.busy and host.view == "bookstore":
			_remember_shelf(c)
		return
	var site := _site(c)
	if site.is_empty():
		if tab:
			tab.hide()
		return
	var english := int(host.preferences.values.language == "en")
	var state: Dictionary = c.journey.state
	var week: Dictionary = state.sharing_week
	var stamp := [site, english, int(state.day), int(state.get("minute", 540)), c.journey.token(),
		week.seen.size(), week.offered.size(), week.bag.size(), week.ledger.size(), week.reply.size(),
		state.events.get("anonymous",{}).get("choices",{}).size()]
	if tab and tab.visible and tab.get_meta("shown",[]) == stamp:
		return
	var options := _choices(c,site)
	if options.is_empty():
		if tab:
			tab.hide()
		return
	if not tab:
		# The five original tools stop at x=484, the word strip begins at
		# x=768. Neither the carried letter nor the left-hand task is covered.
		tab = UI.paper_action(stage,"",Rect2(518,37,218,62),_open.bind(c,stage))
		tab.name = "SharingVisit"
		tab.z_index = 3
		tab.focus_mode = Control.FOCUS_ALL
	tab.set_meta("shown",stamp)
	tab.set_meta("site",site)
	_prompt(tab,site,english,_along_route(state,site,options))
	tab.show()

static func _open(c: Node, stage: Control) -> void:
	var h: Control = c.host
	if h.busy or is_instance_valid(h.modal) or stage != h.stage:
		return
	var tab := stage.get_node_or_null("SharingVisit") as Button
	if not tab or not tab.is_visible_in_tree():
		return
	var site := _site(c)
	if site.is_empty() or site != tab.get_meta("site",""):
		return
	var options := _choices(c,site)
	if options.is_empty():
		return
	var priority:=_along_route(c.journey.state,site,options)
	if priority!=tab.get_meta("offering",""):
		tab.hide()
		return
	if not priority.is_empty():
		options.erase(priority)
		options.push_front(priority)
	tab.hide()
	var page: Control = h._overlay(true,0.16,true)
	page.name = "SharingAtStop"
	page.set_meta("site",site)
	page.set_meta("offering",priority)
	_fill(c,page,site,options if priority.is_empty() else [priority])
	if not priority.is_empty() and options.size()>1:
		var slip:=page.get_node("VisitSlip") as Control
		var more:=UI.paper_action(slip,LABELS[site][int(h.preferences.values.language=="en")],Rect2(291,22,162,53),_browse.bind(c,page,site))
		more.name="OtherAtStop"
		UI.fit_action(more,21)

static func _browse(c: Node,page: Control,site: String)->void:
	var h: Control=c.host
	if h.modal!=page or h.busy or h._modal_dismissing_id!=0 or _site(c)!=site:return
	var options:=_choices(c,site)
	if options.is_empty():return
	var strip:=page.get_node("VisitSlip")
	page.remove_child(strip)
	strip.queue_free()
	page.set_meta("offering","")
	_fill(c,page,site,options)

static func _name(c: Node, speaker: String) -> String:
	if c.host.preferences.values.language != "en":
		return "咸蛋黄" if speaker == "海鸥" else speaker
	return str(NAMES.get(speaker,c.EN_SPEAKERS.get(speaker,speaker)))

static func _byline(c: Node, id: String) -> String:
	var names := PackedStringArray()
	for turn: Dictionary in Week.Letters.data.chat[id].turns:
		var who := _name(c,turn.speaker)
		if who not in names:
			names.append(who)
	return " · ".join(names)

static func _ticket(c: Node, id: String) -> Array:
	var h: Control = c.host
	var lang := int(h.preferences.values.language == "en")
	if id in BOOKS:
		return [h._tr("翻一翻","Browse"), BOOKS[id][lang], BOOKS[id][2]]
	if id.begins_with("N"):
		var name_text := _byline(c,id)
		var line: String = h._tr("聊聊","Chat") if not name_text.contains(" · ") else h._tr("听听他们在聊什么","Listen in")
		var image: String = ART.get(id,"")
		if HANDOFF.has(id):
			image = Week.Gifts.data[HANDOFF[id]].items.keys().front()
		if id == "N23":
			line = h._tr("一起坐会儿","Sit together")
		return [name_text, line, image]
	var gift: Dictionary = Week.Gifts.data[id]
	var action: String = h._tr("放进背包","Add to bag")
	if id.begins_with("G"):
		# A signed parcel can be waiting for collection without its donor.
		# No visit or spoken line is inferred from collecting one.
		action = str(gift.name[lang]) + h._tr(" · 代交", " · Collect")
		if id in ["G10","G11"]:
			action = str(gift.name[lang]) + h._tr(" · 餐车换新", " · Fresh batch")
	return [action, gift.label[lang], gift.items.keys().front()]

static func _picture(parent: Control, item: String) -> void:
	if item.is_empty():
		return
	var picture := Art.picture(parent,Art.texture(item),Rect2(18,13,78,86))
	picture.pivot_offset = picture.size * 0.5
	picture.rotation = -0.055

static func _fill(c: Node, page: Control, site: String, options: Array) -> void:
	var h: Control = c.host
	var locale := int(h.preferences.values.language == "en")
	var cols := 1 if options.size() <= 4 else 2
	var rows := ceili(options.size() / float(cols))
	var priority: String=page.get_meta("offering","")
	# A long inventory can use the full width of the single handover.
	var extra:=36 if locale==1 and not priority.is_empty() and str(Week.Gifts.data[priority].label[1]).length()>48 else 0
	var span := Vector2(510 * cols + 48, 129 * rows + 149 + extra)
	var sheet := UI.stationery(page, Rect2((Vector2(1600,900) - span) * 0.5, span))
	sheet.name = "VisitSlip"
	var heading: String=LABELS[site][locale] if priority.is_empty() else _address(priority,locale)
	# Leave the right side of a handover for the ordinary shop tab.
	var title := UI.paper_heading(sheet,heading,Rect2(41,20,238 if not priority.is_empty() else span.x-144,53),24 if not priority.is_empty() else 30)
	title.name="ParcelAddress"
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var close := UI.paper_close(sheet,Rect2(span.x - 85,24,53,47),h._dismiss_modal.bind(true))
	close.name = "CloseVisit"
	close.accessibility_name = h._tr("收起","Close")
	var status := UI.label(sheet,"",Rect2(34,span.y-65,span.x-68,46),22,Color("28584f"))
	status.name = "VisitReceipt"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI.contain_caption(status)
	if not priority.is_empty():
		var later:=UI.paper_action(sheet,h._tr("先放这儿","Not now"),Rect2(span.x-220,span.y-68,177,53),_later.bind(c,page,site,priority))
		later.name="LeaveForLater"
		UI.fit_action(later,22)
		status.size=Vector2(290,60)
		status.position.y=span.y-72
		status.text=h._tr("邮局柜台也收","The post office takes these too")
		UI.contain_caption(status,2)
	var first: Button
	for i in options.size():
		var id: String = options[i]
		var row := _ticket(c,id)
		if id==priority:
			row[0]=h._tr("替 %s 捎上","Collect from %s") % Week.Gifts.data[id].name[locale]
		var bounds := Rect2(33 + 510 * (i % cols), 84 + 129 * floori(i / float(cols)), 492, 115 + extra)
		var take := UI.paper_action(sheet,"",bounds,_use.bind(c,page,site,id))
		take.name = "Visit_" + id
		take.accessibility_name = "%s · %s" % [row[0],row[1]]
		_picture(take,row[2])
		var who := _caption(take,row[0],Rect2(111,9,359,33),21,1,Color("8b523a"))
		who.name="Sender"
		var what := _caption(take,row[1],Rect2(111,39,359,68+extra),21,3 if extra else 2)
		what.name = "Caption"
		if not first:
			first = take
	if first:
		first.grab_focus()

static func _later(c: Node, page: Control, site: String, id: String) -> void:
	var h: Control=c.host
	if h.busy or h.modal!=page or h._modal_dismissing_id!=0 or _site(c)!=site:return
	if page.get_meta("offering","")!=id or id not in _choices(c,site):return
	var next: Dictionary=c.journey.state.sharing_week.duplicate(true)
	next.seen["later_"+id]=true
	if not c.journey.commit_sharing(next):
		_save_error(h)
		return
	h._clear_save_problem()
	h._dismiss_modal(true)

static func _use(c: Node, page: Control, site: String, id: String) -> void:
	var h: Control = c.host
	if h.busy or h.modal != page or h._modal_dismissing_id != 0 or _site(c) != site:
		return
	var strip := page.get_node("VisitSlip") as Control
	var take := strip.get_node("Visit_" + id) as Button
	if take.disabled or id not in _choices(c,site):
		return
	var state: Dictionary = c.journey.state
	if id in BOOKS:
		c.open_sharing_book(id)
		return
	if id.begins_with("N"):
		_talk(c,id,site)
		return
	var status := strip.get_node("VisitReceipt") as Label
	var draft: Dictionary = state.sharing_week.duplicate(true)
	# Xia brings her own things to Wednesday's existing community stall.
	var source := "tarot_shop" if id == "G13" else site
	if not Week.pick(draft,id,source,int(state.day)):
		return
	if not c.journey.commit_sharing(draft):
		status.text = h._tr("没存上，再点一次","Not saved. Try again.")
		return
	h._clear_save_problem()
	if strip.has_node("LeaveForLater"):
		var later:=strip.get_node("LeaveForLater") as Button
		later.disabled=true
		later.hide()
		status.size.x=strip.size.x-68
		status.position.y=strip.size.y-72
		page.set_meta("offering","")
	status.text = h._tr("已收件","Collected") if id.begins_with("G") else h._tr("已放进背包","Added to bag")
	if id in ["G10","G11"]:
		status.text = h._tr("今天送厨房","For the kitchen today")
	if h.sound.has_method("play"):h.sound.play("paper")
	_receipt(page,id,status.text,int(h.preferences.values.language == "en"))
	var next := _choices(c,site)
	var destination: Button
	for child: Node in strip.get_children():
		if not child is Button or not str(child.name).begins_with("Visit_"):
			continue
		if str(child.name).trim_prefix("Visit_") not in next:
			child.disabled = true
			child.modulate.a = 0.52
		elif not destination:
			destination = child
	if destination:
		destination.grab_focus()
	else:
		strip.get_node("CloseVisit").grab_focus()

static func _receipt(page: Control, id: String, heading: String, lang: int) -> void:
	# Leave the permanent acknowledgement under the list. These two little
	# slips share neither inventory nor quantities, even on a mixed desk.
	var donated := id.begins_with("G")
	var key := "TrayReceipt" if donated else "BagReceipt"
	var old := page.get_node_or_null(key) as Control
	var entries := [id]
	if old:
		for previous: String in old.get_meta("entries",[]):
			if previous != id:
				entries.append(previous)
		page.remove_child(old)
		old.queue_free()
	_receipt_face(page,key,entries,heading,lang,-1)

static func _receipt_face(page: Control, key: String, entries: Array, heading: String, lang: int, index: int) -> void:
	var icons := []
	var titles := []
	var quantity := 0
	for id: String in entries:
		var gift: Dictionary = Week.Gifts.data[id]
		for item: String in gift.items:
			quantity += int(gift.items[item])
			icons.append(item)
			titles.append(gift.name[lang] if key=="TrayReceipt" else gift.label[lang])
	if icons.is_empty():
		return
	var zoom := index >= 0
	var top := 135 if key == "BagReceipt" else 465
	var span := Vector2(234,309 if zoom else 238)
	var button := UI.ink_action(page,"",Rect2(Vector2(17,top),span),
			_preview_receipt.bind(page,key,heading,lang))
	button.name = key
	button.set_meta("entries",entries)
	button.set_meta("preview",index)
	button.set_meta("total",quantity)
	button.focus_mode = Control.FOCUS_NONE
	var sheet := UI.stationery(button,Rect2(Vector2.ZERO,span))
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink := Color("305e53") if key == "BagReceipt" else Color("87532f")
	var title:String=["已收件","Collected"][lang] if key=="TrayReceipt" else ["随身物品","In your bag"][lang]
	var caption := _caption(sheet,title,Rect2(13,13,208,51),18,1,ink)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.name="Heading"
	var count := 1 if zoom else mini(icons.size(),3)
	for i in count:
		var area := Rect2(117 - 34 * count + i * 68,69,68,64)
		if zoom:
			area = Rect2(23,68,188,138)
		var item := Art.picture(sheet,Art.texture(icons[index if zoom else i]),area)
		item.name = "Item%d" % i
		item.pivot_offset = item.size * 0.5
		item.rotation = -0.07 if i % 2 == 0 else 0.09
	var summary: String = titles[index if zoom else 0]
	if not zoom and entries.size()>1:
		summary=["%d 份寄件","%d parcels"][lang] % entries.size() if key=="TrayReceipt" else ["%d 件物品","%d items"][lang] % entries.size()
	var body := _caption(sheet,summary,Rect2(13,span.y-103,208,73),18,3)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.name="Contents"
	var number := "%d / %d" % [index+1,icons.size()] if zoom else "× %d" % quantity
	var total := _caption(sheet,number,Rect2(12,span.y-34,210,25),17,1,ink)
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.accessibility_name = "%s · %s · %s" % [heading,summary,number]
	if zoom:
		return
	button.modulate.a = 0
	button.position.y -= 8
	var motion := button.create_tween().set_trans(Tween.TRANS_SINE)
	motion.tween_property(button,"modulate:a",1.0,0.16)
	motion.parallel().tween_property(button,"position:y",float(top),0.16)
	motion.tween_interval(1.82)
	motion.tween_property(button,"modulate:a",0.0,0.30)
	motion.tween_callback(button.queue_free)

static func _preview_receipt(page: Control, key: String, heading: String, lang: int) -> void:
	var receipt := page.get_node_or_null(key) as Control
	if not receipt:
		return
	var entries: Array = receipt.get_meta("entries")
	var count := 0
	for id: String in entries:
		count += Week.Gifts.data[id].items.size()
	var next := int(receipt.get_meta("preview")) + 1
	page.remove_child(receipt)
	receipt.queue_free()
	if next < count:
		_receipt_face(page,key,entries,heading,lang,next)

static func _lines(id: String, w: Dictionary) -> Array:
	var turns: Array = Week.Letters.data.chat[id].turns
	if id == "N36" and w.ledger.has("2"):
		# The pads already left in the day-two box. The destination is shared.
		return [{"speaker":"cici", "zh":"棉条和卫生巾的标签别贴反了。到了那边，归到同一个生活用品柜就行。", "en":"Keep the tampon and pad labels straight. They can go in the same supply cupboard when they get there."}]
	if id == "N06":
		var last: Variant = w.seen.get("shelf")
		var read_before := false
		if last is Dictionary:
			read_before = not str(last.get("book","")).is_empty() and int(last.get("day",0)) in [1,2,3]
		return [turns[0] if read_before else turns[1]]
	return turns

static func _faces(c: Node) -> Dictionary:
	var portraits: Dictionary = Faces.get_binding("portraits",{}).duplicate()
	portraits["老先生"] = portraits.Arthur
	portraits["小浣熊"] = "team_siri"
	portraits["Siri"] = "team_siri"
	portraits["海鸥"] = "team_gull"
	portraits["咸蛋黄"] = "team_gull"
	portraits["Yolk"] = "team_gull"
	for speaker: String in portraits.keys():
		portraits[c.EN_SPEAKERS.get(speaker,speaker)] = portraits[speaker]
	return portraits

static func _talk(c: Node, id: String, site: String) -> void:
	var h: Control = c.host
	var state: Dictionary = c.journey.state
	var lang := str(h.preferences.values.language)
	var turns := _lines(id,state.sharing_week).duplicate(true)
	for turn: Dictionary in turns:
		if NAMES.has(turn.speaker):
			turn.speaker_en = NAMES[turn.speaker]
		if turn.speaker == "海鸥":
			turn.speaker = "咸蛋黄"
	var pages: Array = c._dialogue_pages(turns,lang)
	if pages.is_empty():
		return
	var first: Dictionary = pages[0]
	h._close()
	h._hide_courier_for_closeup()
	var scene := Talk.new()
	scene.name = "SharingConversation"
	scene.authored_text_enabled = true
	scene.locale = lang
	scene.light_source = h.walker
	scene.speaker_portraits = _faces(c)
	h.modal = scene
	UI.place(scene,h,Rect2(0,0,1600,900))
	scene.set_meta("visit",id)
	scene.set_meta("site",site)
	scene.set_meta("visit_page",0)
	scene.configure(first.speaker,first.text,[],"courier_source.jpg")
	scene.set_text_rate(h.preferences.text_rate())
	scene.cue.connect(h.sound.dialogue_feedback)
	scene.direct_page(first,h.sound)
	scene.advanced.connect(_next.bind(c,scene,id,pages))
	scene.closed.connect(_leave.bind(c,scene))
	if id in ["N10","N11","N14"]:
		_keepsake(h,scene,id)
	if id == "N29":
		_star_south(scene)

static func _keepsake(h: Control, scene: Control, id: String) -> void:
	# The actual pin or child's returned drawing can be handled while listening.
	# Inspecting it never accepts a donation or sets an evidence flag.
	var tile := TextureRect.new()
	tile.texture = Art.texture(ART[id])
	tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tile.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var extent := 242 if id == "N14" else 158
	var square := Vector2(extent,extent)
	var button := UI.ink_action(scene,"",Rect2(Vector2(800,334) - square * 0.5, square),func():
		var key := "inspecting"
		var zoom := not bool(tile.get_meta(key,false))
		tile.set_meta(key,zoom)
		var scale_to := Vector2.ONE * (420.0 / float(extent)) if zoom else Vector2.ONE
		var motion: Tween
		if tile.has_meta("zoom_tween"):
			motion = tile.get_meta("zoom_tween") as Tween
		if motion and motion.is_valid():
			motion.kill()
		motion = tile.create_tween().set_trans(Tween.TRANS_SINE)
		motion.tween_property(tile,"scale",scale_to,0.19)
		tile.set_meta("zoom_tween",motion)
	)
	button.name = "Keepsake"
	button.accessibility_name = h._tr("拿近看看","Take a closer look")
	button.tooltip_text = button.accessibility_name
	UI.place(tile,button,Rect2(Vector2.ZERO,square))
	tile.pivot_offset = square * 0.5
	tile.rotation = -0.07

static func _star_south(scene: Control) -> void:
	# Use the same dog, pose pair and crops as the bone handoff.
	var dog := Portrait.portrait("supplied/nanxing_neutral")
	dog.name = "StarSouth"
	dog.material = null
	UI.place(dog,scene,Rect2(803,304,338,402))
	scene.move_child(dog,scene.get_node("DialogueLeaf").get_index())
	var dash := dog.create_tween()
	dash.tween_interval(0.95)
	dash.tween_callback(func(): dog.texture = Portrait.texture("supplied/nanxing_happy"))
	dash.tween_property(dog,"position",Vector2(756,285),0.21).set_trans(Tween.TRANS_SINE)
	dash.tween_property(dog,"position:y",304.0,0.17).set_trans(Tween.TRANS_SINE)

static func _sit(h: Control, scene: Control) -> void:
	# Keep the lookout, its live ambience and the two portraits. No automatic
	# exit or time advance. Escape uses the dialogue's ordinary close path.
	for piece: Node in scene.get_children():
		if piece is Control and piece != scene._left_portrait and piece != scene._right_portrait and piece.name != &"ConversationShade":
			piece.hide()
	var pause := scene.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for portrait in [scene._left_portrait,scene._right_portrait]:
		if is_instance_valid(portrait):
			pause.tween_property(portrait,"position:y",portrait.position.y + 49.0,0.46)
	var leave := UI.paper_action(scene,h._tr("起身","Get up"),Rect2(709,784,182,62),scene.request_close)
	leave.name = "LeaveLookout"
	leave.grab_focus()

static func _next(c: Node, scene: Control, id: String, pages: Array) -> void:
	var h: Control = c.host
	if h.modal != scene:
		return
	var index := int(scene.get_meta("visit_page")) + 1
	if index < pages.size():
		var line: Dictionary = pages[index]
		scene.set_meta("visit_page",index)
		scene.set_line(line.speaker,line.text)
		scene.direct_page(line,h.sound)
		return
	# Nothing is remembered on cancellation. Even a completed visit never
	# files mail, changes the appointed character, or accepts a gift for Anne.
	var state: Dictionary = c.journey.state
	if Week.unlocked(state) and Week.can_talk(state.sharing_week,id,int(state.day)):
		var draft: Dictionary = state.sharing_week.duplicate(true)
		draft.seen[id] = true
		if not c.journey.commit_sharing(draft):
			_save_error(h)
			scene.set_line_immediately(pages.back().speaker,pages.back().text)
			return
		h._clear_save_problem()
	if id == "N23":
		_sit(h,scene)
		return
	scene.finish()

static func _leave(c: Node, scene: Control) -> void:
	if c.host.modal == scene:
		c.host._close()
