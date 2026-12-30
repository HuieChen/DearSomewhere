extends Control
const UI:=preload("res://scripts/ui/paper_ui.gd")
const Cast:=preload("res://scripts/rebuild/authored_cast.gd")
const Art:=preload("res://scripts/rebuild/authored_dialogue_art.gd")
const Table:=preload("res://scripts/chess_corner/table.gd")
const Words:=preload("res://scripts/chess_corner/words.gd")
const Dialogue:=preload("res://scripts/rebuild/scene_dialogue.gd")
const Stories=preload("res://scripts/campaign/naonao_stories.gd")
const FOOT:=Vector2(814,832)
const PROFILES:={
	"resident":["Arthur","Arthur",2,"cast/resident_portrait.png"],
	"Naonao":["闹闹","Naonao",1,preload("res://scripts/rebuild/supplied_character_art.gd").NAONAO_PORTRAIT],
	"南星":["南星","Star South",0,"supplied/nanxing_smile"],
	"chef":["咸鱼","Xianyu",0,"chef_source.jpg"],
	"community":["cici","cici",0,"cast/community_portrait.png"]
}
var host
var guest:=""
var figure:TextureRect
var bubble:TextureButton

# The painted tabletop runs from x523 to x674 at y485 in all four panoramas.
# Leave the cup on the left and keep the set behind anyone crossing the street.
class TableRadio extends TextureRect:
	const Tuner:=preload("res://scripts/campaign/arthur_radio_tuner.gd")
	const PIXEL:=.08
	const BASE:=Vector2(946,728)
	var source:Dictionary={}
	var light:=0

	func _process(_delta:float)->void:
		# Read the existing positional mix. Approaching the table or pointing
		# the recorder at it brings up the dial without starting another track.
		if source.is_empty() or not is_visible_in_tree():return
		var gain:=float(source.gain)/db_to_linear(float(source.base))
		var level:=roundi(24.0*clampf(gain/.48,0.0,1.0))
		if light!=level:
			light=level
			queue_redraw()

	func _draw()->void:
		if texture==null:return
		draw_line(Vector2(3,64),Vector2(size.x-3,64),Color(.12,.07,.035,.32),2.6,true)
		# Same scale and starting frequency as the close view.
		var scale_start:=(Tuner.SCALE.position-Tuner.ORIGIN)*(PIXEL/Tuner.ZOOM)
		var width:=Tuner.SCALE.size.x*PIXEL/Tuner.ZOOM
		var line:=scale_start+Vector2(0,2.6)
		var end:=line+Vector2(width,0)
		draw_line(line,end,Color(1,.76,.30,.18+.027*light),8.0,true)
		draw_line(line,end,Color(1,.96,.66,.040*light),4.5,true)
		draw_line(line,end,Color("815738"),.9,true)
		for i in 7:
			var tick:=line.lerp(end,i/6.0)
			draw_line(tick,tick-Vector2(0,2),Color("815738"),.9,true)
		var needle:=line.lerp(end,Tuner.STATIONS[Tuner.SONG])
		draw_line(needle-Vector2(0,4),needle+Vector2(0,4),Color("9b3b31"),1.8,true)

func _sync_radio()->void:
	var road:Control=host._street_road
	if not is_instance_valid(road) or get_parent()!=road.world:return
	var radio:=get_node_or_null("ArthurKeepsake") as TableRadio
	if host.campaign.journey.delivery_record("radio:3").is_empty():
		if radio:
			road.ambient_figures.erase(radio)
			remove_child(radio)
			radio.queue_free()
		return
	if radio:return
	radio=TableRadio.new()
	radio.name="ArthurKeepsake"
	radio.z_as_relative=false
	radio.z_index=0
	radio.mouse_filter=MOUSE_FILTER_IGNORE
	radio.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	radio.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	const Props:=preload("res://scripts/campaign/desk_props.gd")
	var dims:=Vector2(Props.RADIO_CUT.size)*TableRadio.PIXEL
	UI.place(radio,self,Rect2(TableRadio.BASE-dims*Vector2(.5,1),dims))
	radio.modulate=road.courier.modulate
	road.ambient_figures.append(radio)
	# mount() adds the emitter immediately after the visitor refresh. A cold
	# return from a save may still need the original parcel sheet decoded.
	await get_tree().process_frame
	if not is_inside_tree() or not is_instance_valid(radio) or not radio.is_inside_tree():return
	for voice:Dictionary in road.field_sound.sources:
		if voice.id=="arthur_radio":
			radio.source=voice
			break
	while not Props.prepare_one(4,0):
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(radio) or not radio.is_inside_tree():return
	radio.texture=Props.radio()
	var listen:=Button.new()
	listen.name="ListenToArthurRadio"
	listen.flat=true
	listen.accessibility_name=host._tr("听收音机","Listen to the radio")
	listen.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state:String in ["normal","pressed","hover","hover_pressed","disabled"]:
		listen.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	listen.add_theme_stylebox_override("focus",UI.ink_focus(Color("f2c888")))
	listen.set_meta("owns_interaction_feedback",true)
	listen.set_meta("silent_control",true)
	UI.place(listen,radio,Rect2(Vector2.ZERO,dims))
	listen.pressed.connect(host.campaign.listen_at_table)

static func visitor_for(day:int,minute:int,appointment:bool) -> String:
	if appointment:return "resident"
	# Twenty visiting periods repeat across the five-day week. A fixed permutation
	# keeps returning to the same street or reloading from rerolling its guest.
	var period:=clampi((minute-540)/140,0,3)
	var slot:=posmod(((day-1)*4+period)*7,20)
	if slot<9:return "resident"
	if slot<14:return "Naonao"
	if slot<16:return "南星"
	if slot<18:return "chef"
	return "community"

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	# A street invitation borrows the speaker. Only the stall mounts a guest.
	if not is_instance_valid(figure):refresh()

func invite_neighbour(game,actor:TextureRect) -> void:
	host=game
	guest=str(actor.get_meta("scene_cast_id"))
	figure=actor
	if not is_inside_tree():actor.add_child(self)
	_dialogue(false)

func appointment() -> bool:
	var task:Dictionary=host.campaign.journey.current_step() if host.campaign.active() else {}
	return task.get("speaker","")=="Arthur" and task.get("place","")=="chess_stall"

func refresh() -> void:
	if is_instance_valid(host.modal):return
	_sync_radio()
	var next:String=host.campaign.chess_guest()
	if next==guest:
		_update_caption()
		_sync_bubble()
		return
	guest=next
	if is_instance_valid(figure):remove_child(figure);figure.queue_free()
	figure=Cast.scene_figure(guest)
	figure.name="ChessResident"
	figure.add_to_group("street_arrival_figure")
	# The guest stands uphill of Anne's walking line. Only the bubble is a
	# foreground control when the two silhouettes overlap.
	figure.z_as_relative=false
	figure.z_index=1
	var height:=Cast.street_height(guest)
	var dims:=Vector2.ZERO
	if figure.texture!=null and figure.texture.get_height()>0:
		dims=figure.texture.get_size()*height/figure.texture.get_height()
	UI.place(figure,self,Rect2(FOOT-Vector2(dims.x*.5,height),dims))
	if not is_instance_valid(bubble):
		bubble=host._new_dialogue_bubble("")
		bubble.name="ChessConversation"
		UI.place(bubble,self,Rect2(0,0,104,69))
		bubble.pressed.connect(approach)
	move_child(bubble,-1)
	_update_caption()
	_sync_bubble()

func _sync_bubble()->void:
	if host.busy or host.view!="world" or is_instance_valid(host.modal) or not Art.painted(figure):
		bubble.hide()
		return
	var local:=get_global_transform_with_canvas().affine_inverse()
	var frame:Rect2=local*host.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,host.size)
	var body:=figure.get_transform()*Rect2(Vector2.ZERO,figure.size)
	if not body.has_area() or not frame.has_point(body.position+body.size*Vector2(.5,.15)):
		bubble.hide()
		return
	# The street places the cue alongside the other residents after the pan.
	bubble.show()

func _update_caption() -> void:
	var title:String=host._tr("和 %s 交谈","Talk to %s")%guest_name()
	bubble.accessibility_name=title
	bubble.tooltip_text=title

func guest_name() -> String:
	return host._tr(PROFILES[guest][0],PROFILES[guest][1])

func approach() -> void:
	if host.busy or is_instance_valid(host.modal) or not bubble.is_visible_in_tree():return
	_sync_bubble()
	if not bubble.is_visible_in_tree():return
	host.walker.walk_to(Vector2(FOOT.x-265,872),invite.bind(guest))

func invite(expected:String="") -> void:
	if host.busy or host.view!="world" or is_instance_valid(host.modal):return
	if not is_inside_tree() or not host.stage.is_ancestor_of(self) or not Art.painted(figure):return
	if not expected.is_empty() and (expected!=guest or not bubble.is_visible_in_tree()):return
	refresh()
	host.campaign._sync_chess_siri()
	if not bubble.is_visible_in_tree() or (not expected.is_empty() and expected!=guest):return
	host.get_node("ModalFocus").remember_opener(bubble)
	if host.campaign.resume_visit(guest):return
	_dialogue(false)

func _dialogue(choosing:bool,page:=0) -> void:
	var options:Array=[]
	var ids:Array=["chess","go","gomoku"] if choosing else ["yes","no"]
	var likes_gomoku:=guest in ["Naonao","chef"]
	if choosing and likes_gomoku:ids=["gomoku","chess","go"]
	# The mail handoff takes priority. No table activity follows it until
	# the player initiates a separate conversation at the stall.
	var offer_cards:bool=not choosing and guest=="resident" and host.campaign.at("chess_stall") and can_play_squares(host)
	var saved:Dictionary=host.campaign.journey.state.get("stamp_run",{}) if offer_cards else {}
	if not choosing and guest=="resident":
		ids.insert(1,"cups")
		if offer_cards:ids.insert(1,"squares")
	var dog_story:=guest=="南星" and not choosing
	var d:=new_dialogue(host,"ChessInvitation")
	if dog_story:
		page=maxi(page,host.campaign.track_exchange(d,"chess_dog","dog_page",3))
		d.set_meta("dog_page",page)
	if not dog_story or page==2:
		for id:String in ids:
			if id=="yes" and offer_cards:
				options.append({"id":id,"text":host._tr("下盘棋吧。","Let’s play a board game.")})
				continue
			if id=="squares":
				var resume:bool=not saved.is_empty() and saved.get("phase","") not in ["won","lost"]
				var label:String=host._tr("接着玩《方寸之间》","Resume Between the Squares") if resume else host._tr("玩《方寸之间》","Between the Squares")
				options.append({"id":id,"text":label})
				continue
			var words:=_words("favorite" if likes_gomoku and id=="gomoku" else id)
			if choosing:
				var previous:=_saved_game(id)
				if not previous.get("moves",[]).is_empty() and not previous.get("finished",false):
					var title:Array=Table.NAMES[Table.GAMES.find(id)]
					var label:String=host._tr(title[0],title[1])
					# Older records store moves but no outcome. They can also be finished games.
					words=host._tr("接着下%s","Continue %s")%label if previous.has("finished") else host._tr("上次的%s","Last game of %s")%label
			options.append({"id":id,"text":words})
	d.track_scene_actors(host.walker, figure)
	var who:="Anne" if choosing or (dog_story and page==1) else guest_name()
	var line:=_words("choose") if choosing else _words(guest)
	if not choosing and not appointment() and guest=="resident" and not host.campaign.journey.delivery_record("radio:3").is_empty():
		line=host._tr("收音机一报时就得落子。刚才那声？那是试播。来一盘？","You have to move when the radio chimes. That last one? Sound check. Fancy a game?")
	if offer_cards:
		match saved.get("phase",""):
			"lost":line=host._tr("上回那副牌，要不要再试试？","Fancy another go at that last deal?")
			"won":line=host._tr("五轮打完，茶都凉了。换你洗牌？","Five rounds and the tea’s gone cold. Your shuffle?")
			"":line=host._tr("今天下棋，还是来把牌？我刚洗好。","A board game or cards? I’ve just shuffled.")
			"upgrade":line=host._tr("上回那三枚邮票，你挑好哪一枚了？","Have you decided which of those three stamps you want?")
			"edit":line=host._tr("趁我还没洗牌，要换一张吗？","Want to change your deck before I shuffle?")
			"lock":line=host._tr("九张都齐了。数数咱们得了几分？","All nine are down. Shall we count them up?")
			_:line=host._tr("牌还照你走的时候摆着。接着来？","I left the cards just as they were. Shall we carry on?")
	if not choosing and guest=="community" and not host.campaign.journey.delivery_record("music_home:2").is_empty():
		line=host._tr("刚才那两声，第一声是贺卡，第二声是我！小浣熊笑得棋子都掉了。换你来一盘？","First roar was the card. Second one was me! Raccoon laughed so hard he dropped a stone. Your turn?")
	if guest=="Naonao" and get_parent()==figure:
		line=host._tr("棋摊那把椅子老是晃。我拿了张旧唱片套，垫好了。你路过，替我试试。","The chair at the stall kept wobbling. I folded up a record sleeve to prop it up. Try it next time you’re there.")
		options=[{"id":"no","text":host._tr("回头见","See you there")}]
	if guest=="Naonao" and not choosing and host.campaign.active():
		var j=host.campaign.journey
		var lang:String=host.preferences.values.language
		if Stories.has_next(j,lang,_where_talking(),false):
			options.insert(0,{"id":"ask_story","text":host._tr("最近有新笑话吗？","Any new jokes?")})
		elif Stories.has_next(j,lang,_where_talking(),true):
			options.insert(0,{"id":"old_story","text":host._tr("讲个以前的？","An old favourite?")})
	if offer_cards and saved.get("phase")=="play":line=host._tr("牌还给你扣着呢，接着来？","I kept your hand face down. Shall we carry on?")
	if dog_story:line=_words(["南星","bone_reply","bone_invite"][page])
	d.configure(who,line,options,"courier_source.jpg",PROFILES[guest][3])
	if dog_story and page<2:
		d.advanced.connect(_dialogue.bind(false,page+1))
	d.chosen.connect(_answer.bind(d))

static func can_play_squares(game)->bool:
	return game.campaign.active() and (game.campaign.in_town_visit() or game.campaign.journey.state.events.radio.done)

func _where_talking()->String:
	return "street" if get_parent()==figure else "chess_stall"

func _short_story(d:Control,repeat:bool)->void:
	var j=host.campaign.journey
	var lang:String=host.preferences.values.language
	var spot:=_where_talking()
	if guest!="Naonao" or not Stories.has_next(j,lang,spot,repeat):
		d.finish()
		return
	var rng:=RandomNumberGenerator.new()
	rng.randomize()
	var row:=Stories.draw(j.state,Stories.RELEASED,lang,spot,repeat,rng)
	if row.is_empty():
		d.finish()
		return
	if not Stories.claim(j,row,lang):
		d.finish()
		host._show_save_problem(host.campaign.localized_error(j.last_error))
		return
	var options:=[{"id":"no","text":host._tr("回头见","See you")}]
	if Stories.has_next(j,lang,spot,false):
		options.push_front({"id":"ask_story","text":host._tr("再讲一个？","One more?")})
	elif Stories.has_next(j,lang,spot,true):
		options.push_front({"id":"old_story","text":host._tr("再听个以前的？","An old favourite?")})
	d.configure(guest_name(),row.text,options,"courier_source.jpg",PROFILES[guest][3])

func _answer(id:String,dialogue:Control) -> void:
	if dialogue!=host.modal:return
	match id:
		"ask_story","old_story":_short_story(dialogue,id=="old_story")
		"no":dialogue.finish()
		"yes":
			if guest=="南星" and not host.campaign.paused_exchange("chess_dog").is_empty():
				if not host.campaign.journey.save_conversation_stop("exchange/chess_dog",{}):
					host._show_save_problem(host.campaign.localized_error(host.campaign.journey.last_error))
					return
			_dialogue(true)
		"squares":
			if guest=="resident" and can_play_squares(host):
				preload("res://scripts/chess_corner/hand_table.gd").open(host)
		"cups":
			var root:Control=host._overlay(true,.39,false)
			root.name="ChessCups"
			var cups:=preload("res://scripts/chess_corner/cup_game.gd").new()
			cups.name="ArthurCups"
			cups.english=host.preferences.values.language=="en"
			cups.cue.connect(host.sound.play)
			cups.leave.connect(host._dismiss_modal.bind(true))
			UI.place(cups,root,Rect2(0,0,1600,900))
		_:_sit(id)

static func new_dialogue(game,id:String) -> Control:
	game._close()
	game._hide_courier_for_closeup(true)
	var d:=Dialogue.new()
	d.name=id
	d.authored_text_enabled=true
	d.locale=game.preferences.values.language
	d.set_text_rate(game.preferences.text_rate())
	game.modal=d
	UI.place(d,game,Rect2(0,0,1600,900))
	d.cue.connect(game.sound.play)
	d.closed.connect(game._close)
	return d

func _words(key:String) -> String:
	var pair:Array=Words.LINES[key]
	return host._tr(pair[0],pair[1])

func _saved_game(mode:String) -> Dictionary:
	var key:=guest+"/"+mode
	var records:Dictionary=host.campaign.journey.state.get("chess_corner",{}) if host.campaign.active() else host.corner_practice
	var stored:Dictionary=records.get(key,{})
	if not records.has(key) and key=="resident/gomoku" and host.campaign.active():
		var old:Array=host.campaign.journey.state.get("chess",[])
		if not old.is_empty():
			var chain:Array=[]
			for row:Array in old:chain.append(int(row[1])*9+int(row[0]))
			stored={"size":9,"moves":chain}
	return stored

func _sit(mode:String) -> void:
	if not host.campaign.at("chess_stall") or get_parent()==figure:return
	var key:=guest+"/"+mode
	var stored:=_saved_game(mode)
	var root:Control=host._overlay(true,.39,false)
	root.name="ChessTable"
	var table:=Table.new()
	table.english=host.preferences.values.language=="en"
	table.opponent=guest_name()
	table.skill=PROFILES[guest][2]
	table.mode=mode
	table.saved=stored
	table.persist=func(next:Dictionary):return _save_game(key,next)
	table.cue.connect(host.sound.play)
	table.leave.connect(host._dismiss_modal.bind(true))
	UI.place(table,root,Rect2(0,0,1600,900))
	host.sound.play("wood",-3)

func _save_game(key:String,next:Dictionary) -> bool:
	if not host.campaign.active():
		host.corner_practice[key]=next
		return true
	var state:Dictionary=host.campaign.journey.state
	var before:Dictionary=state.get("chess_corner",{})
	var after:=before.duplicate()
	after[key]=next
	state.chess_corner=after
	if host.campaign.journey.save():return true
	state.chess_corner=before
	return false

static func tarot_invite(game) -> void:
	var d:=new_dialogue(game,"TarotInvitation")
	game._hide_shop_speaker(d)
	var response:Array=[]
	var continuing:bool=game._tarot_session.get("phase", "ready") in ["drawing", "turning", "result"]
	for id:String in ["yes","later"]:
		var pair:Array=Words.LINES.tarot_resume if id=="yes" and continuing else Words.LINES["tarot_"+id]
		response.append({"id":id,"text":game._tr(pair[0],pair[1])})
	response.insert(1,{"id":"book","text":game._tr("旁边那本书呢？","What about that book beside you?")})
	var greeting:Array=Words.LINES.tarot_return if continuing else Words.LINES.tarot
	d.configure(game._tr("夏透明","Xia Touming"),game._tr(greeting[0],greeting[1]),response,"courier_source.jpg")
	d.chosen.connect(func(id:String):
		if id=="book":game._ask_about_answer_book();return
		if id=="later":d.finish();return
		game._after_shop_conversation(d, game._open_tarot_table))
