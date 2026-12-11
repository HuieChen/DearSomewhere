extends Control
const UI=preload("res://scripts/ui/paper_ui.gd")
const Words=preload("res://scripts/campaign/heirloom_words.gd")
const Box=preload("res://scripts/campaign/heirloom_box.gd")
const Recording=preload("res://scripts/campaign/story_recording.gd")
var host
var last_foot:Vector2
var walked:=0.0
var activity:=""
var elapsed:=0.0
var holding:=false
var ring:Control
var disc:Button
var audio:Control
var hint:Label
var retry_listening:=false

static func mount_street(game,road)->void:
    var node=load("res://scripts/campaign/heirloom_outings.gd").new()
    node.name="TownKeepsakeWalk"
    node.set_process(false)
    node.host=game
    node.mouse_filter=MOUSE_FILTER_IGNORE
    game.stage.add_child(node)
    node.last_foot=game.walker.foot
    var state:Dictionary=game.campaign.journey.state
    var words:Array=Words.read(game.campaign.journey).words
    if "Wander" not in words and state.events.grandmother.done:
        game.walker.foot_position_changed.connect(node.on_step)
    if road.family=="community" and "Eat" not in words:
        # The sandwich menu is painted on the A-board beside the service hatch.
        node.spot(road,"BuySandwich",game._tr("餐车的三明治餐牌","Sandwich menu"),Rect2(11958,632,82,104),12100,node.order_sandwich)
    elif road.family=="residential" and int(state.day)>=4 and "Sit" not in words:
        node.spot(road,"LookoutSeat",game._tr("在长椅上坐一会儿","Sit on the bench"),Rect2(6404,590,191,89),6495,node.pause_at.bind("Sit"))
    elif road.family=="coastal" and int(state.day)>=5 and "Exhale" not in words:
        node.spot(road,"ShoreBreath",game._tr("在海边听潮","Listen to the tide"),Rect2(6755,707,151,68),6830,node.pause_at.bind("Exhale"))

func on_step(foot:Vector2)->void:
    var distance:=absf(foot.x-last_foot.x)
    last_foot=foot
    if distance>65 or host.busy or is_instance_valid(host.modal):return
    walked+=distance
    if walked>=200:
        walked=0
        if Words.earn(host.campaign,"Wander","walk"):
            host.walker.foot_position_changed.disconnect(on_step)

func spot(road,id:String,caption:String,bounds:Rect2,x:float,use:Callable)->void:
    var hit:=Button.new()
    hit.name=id
    hit.accessibility_name=caption
    hit.tooltip_text=caption
    hit.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    preload("res://scripts/campaign/daily_mail_desk.gd").bare(hit)
    hit.add_theme_stylebox_override("focus",UI.ink_focus(Color("8d684155")))
    hit.set_meta("owns_interaction_feedback",true)
    UI.place(hit,road.world,bounds)
    hit.pressed.connect(func():
        if road.can_walk.call():host.walker.walk_to(Vector2(x,872),use))

func order_sandwich()->void:
    var order:=Words.read(host.campaign.journey)
    if "Eat" in order.words:return
    if order.get("lunch_waiting",false):
        show_lunch_word()
        return
    lunch_ticket(false)

func lunch_ticket(turned:bool)->void:
    var root:Control=host._overlay(true,.12,true)
    root.name="LunchTicketWithStrip" if turned else "LunchTicket"
    var ticket:=Button.new()
    ticket.name="TakeLunchWord" if turned else "RedeemLunchTicket"
    var action:String=host._tr("收起 Eat 字条","Keep the Eat slip") if turned else host._tr("递给咸鱼","Hand to Xianyu")
    ticket.accessibility_name=action
    preload("res://scripts/campaign/daily_mail_desk.gd").bare(ticket)
    ticket.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    ticket.set_meta("owns_interaction_feedback",true)
    UI.place(ticket,root,Rect2(566,570,466,90))
    ticket.pivot_offset=ticket.size*.5
    ticket.rotation=-.045 if turned else .025
    var stock:=preload("res://scripts/campaign/task_slip.gd").texture("rows")
    var handwriting:=preload("res://scripts/rebuild/character_handwriting.gd").font_for("咸鱼",turned or host.preferences.values.language=="en")
    var title:String="Eat" if turned else host._tr("三明治 · 午餐券","Sandwich · Lunch ticket")
    ticket.draw.connect(func():
        ticket.draw_texture_rect(stock,Rect2(Vector2.ZERO,ticket.size),false)
        if turned:
            ticket.draw_string(handwriting,Vector2(12,57),title,HORIZONTAL_ALIGNMENT_CENTER,ticket.size.x-24,32,Box.INK)
        else:
            ticket.draw_string(handwriting,Vector2(24,40),title,HORIZONTAL_ALIGNMENT_LEFT,ticket.size.x-66,30,Box.INK)
            ticket.draw_string(UI.ACTION_FONT,Vector2(24,72),action,HORIZONTAL_ALIGNMENT_LEFT,ticket.size.x-66,18,Box.INK))
    UI.paper_close(root,Rect2(1050,554,48,48),host._dismiss_modal.bind(true))
    ticket.pressed.connect(take_lunch_word if turned else redeem_ticket)
    ticket.grab_focus()

func redeem_ticket()->void:
    host.campaign._talk({"speaker":"咸鱼","ambient":true,"turns":[
        {"speaker":"咸鱼","zh":"刚出锅的。纸角折起来，拿着就不烫了。","en":"Fresh off the grill. Fold the corner of the wrapper so you can hold it."},
        {"speaker":"Anne","zh":"谢谢。我坐这儿吃完再走。","en":"Thanks. I’ll eat it here before my round."}
    ]},leave_lunch_ticket,true)

func leave_lunch_ticket()->bool:
    var order:=Words.read(host.campaign.journey)
    order.lunch_waiting=true
    if not Words.write(host.campaign.journey,order):return false
    host._clear_save_problem()
    host._after_shop_conversation(host.modal,show_lunch_word)
    return true

func show_lunch_word()->void:
    lunch_ticket(true)

func take_lunch_word()->void:
    if not Words.earn(host.campaign,"Eat","ticket"):return
    var board:=host.stage.find_child("BuySandwich",true,false) as Control
    if board:board.hide()
    host._dismiss_modal()

func pause_at(kind:String)->void:
    var root:Control=host._overlay(false,.04,kind!="Sit")
    if kind=="Sit" and is_instance_valid(host._street_road):
        var scenery:Control=host._street_road.world
        var start_y:=scenery.position.y
        var settle:=scenery.create_tween().set_trans(Tween.TRANS_SINE)
        settle.tween_property(scenery,"position:y",start_y-24.0,.6)
        root.tree_exiting.connect(func():
            settle.kill()
            if is_instance_valid(scenery) and scenery.is_inside_tree():
                scenery.create_tween().set_trans(Tween.TRANS_SINE).tween_property(scenery,"position:y",start_y,.35))
    root.name="LookoutPause" if kind=="Sit" else "ShorePause"
    var view=load("res://scripts/campaign/heirloom_outings.gd").new()
    view.host=host
    UI.place(view,root,Rect2(0,0,1600,900))
    view.activity=kind
    var caption:String=host._tr("起身","Stand up") if kind=="Sit" else host._tr("离开海边","Leave the shore")
    UI.paper_close(view,Rect2(1470,53,60,56),host._dismiss_modal.bind(true)).accessibility_name=caption
    if kind=="Sit":return
    view.ring=Control.new()
    UI.place(view.ring,view,Rect2(703,576,194,112))
    view.ring.mouse_filter=MOUSE_FILTER_IGNORE
    view.ring.draw.connect(view.draw_water)
    view.hint=UI.label(view,host._tr("按住吸气，圈满后松开","Hold to breathe in, release when the ring fills"),Rect2(472,705,656,49),29,Color("fff5d9"))
    view.hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    view.hint.add_theme_constant_override("outline_size",5)
    view.hint.add_theme_color_override("font_outline_color",Color("4d5953"))
    var breath:=UI.paper_action(view,host._tr("深呼吸","Breathe"),Rect2(689,778,222,49),func():pass)
    breath.name="BreatheWithTide"
    breath.button_down.connect(func():view.holding=true)
    breath.button_up.connect(view.breathe_out)
    breath.focus_exited.connect(view.cancel_breath)
    view.get_window().focus_exited.connect(view.cancel_breath)
    breath.grab_focus()

func cancel_breath()->void:
    if holding:
        holding=false
        elapsed=0.0
        ring.queue_redraw()

func draw_water()->void:
    var f:=clampf(elapsed/2.3,0,1)
    ring.draw_arc(Vector2(97,55),24+f*16,0,TAU,56,Color("39555e"),5,true)
    ring.draw_arc(Vector2(97,55),24+f*16,-PI/2,-PI/2+TAU*maxf(.01,f),56,Color("fff0c9"),4,true)

func breathe_out()->void:
    if not holding:return
    holding=false
    ring.queue_redraw()
    if elapsed>=2.3 and activity=="Exhale":finish_pause()
    else:elapsed=0.0

func finish_pause()->void:
    var seated:=activity=="Sit"
    if not Words.earn(host.campaign,activity,"bench" if seated else "tide"):
        if seated:activity=""
        else:elapsed=0.0
        return
    var sign_node:=host.stage.find_child("LookoutSeat" if activity=="Sit" else "ShoreBreath",true,false) as Control
    if sign_node:sign_node.hide()
    activity=""
    if not seated:host._dismiss_modal()

static func record_sleeves(game)->void:
    if not game.campaign.active() or int(game.campaign.journey.state.day)<2:return
    var data:=Words.read(game.campaign.journey)
    for personal in ([false,true] if data.disc else [false]):
        var label:String=game._tr("外婆的唱片","Grandma’s record") if personal else game._tr("听旧录音","Old recording")
        var bounds:=Rect2(457,565,97,137) if personal else Rect2(429,337,58,136)
        var sleeve:=Button.new()
        sleeve.name="PlayKeepsakeRecord" if personal else "PlayOldRecording"
        sleeve.accessibility_name=label
        sleeve.tooltip_text=label
        sleeve.mouse_default_cursor_shape=CURSOR_POINTING_HAND
        sleeve.set_meta("owns_interaction_feedback",true)
        preload("res://scripts/campaign/daily_mail_desk.gd").bare(sleeve)
        sleeve.add_theme_stylebox_override("focus",UI.ink_focus(Color("8d684155")))
        UI.place(sleeve,game.stage,bounds)
        sleeve.pressed.connect(play_record.bind(game,personal))

static func play_record(game,personal:bool)->void:
    if personal and not Words.read(game.campaign.journey).disc:return
    var root:Control=game._overlay(true,.12)
    root.name="RecordListeningTable"
    var view=load("res://scripts/campaign/heirloom_outings.gd").new()
    view.host=game
    UI.place(view,root,Rect2(0,0,1600,900))
    # A 1:1 crop of the 3200x1800 supplied shop, including its painted spindle and arm.
    var closeup:=AtlasTexture.new()
    closeup.atlas=game.stage.get_node("AuthoredShopInterior").texture
    closeup.region=Rect2(0,900,1600,900)
    var counter:=TextureRect.new()
    counter.texture=closeup
    counter.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(counter,view,Rect2(0,0,1600,900))
    UI.paper_close(view,Rect2(1472,50,55,51),game._dismiss_modal.bind(true))
    var platter:=Control.new()
    platter.name="RecordPlatter"
    platter.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(platter,view,Rect2(168,627,420,152))
    var record:=ListeningRecord.new()
    record.name="PutRecordOnPlatter"
    record.accessibility_name=game._tr("把唱片放上转盘","Place record on platter")
    record.platter=platter
    record.mouse_default_cursor_shape=CURSOR_DRAG
    record.focus_mode=Control.FOCUS_ALL
    UI.place(record,view,Rect2(621,641,340,150))
    record.home=record.position
    var vinyl:=Box.Disc.new()
    vinyl.flat=true
    vinyl.mouse_filter=MOUSE_FILTER_IGNORE
    vinyl.focus_mode=Control.FOCUS_NONE
    UI.place(vinyl,record,Rect2(0,0,340,340))
    vinyl.scale=Vector2(1,.44)
    vinyl.rotation=-.105
    view.disc=vinyl
    record.placed.connect(func():
        view.audio=Recording.new()
        UI.place(view.audio,view,Rect2(130,798,520,64))
        view.audio.configure(game.sound,game.preferences.values.language)
        if personal:
            view.audio.player.stream=preload("res://assets/audio/user_guitar_loop.wav")
            view.audio.progress.max_value=view.audio.player.stream.get_length()
        view.audio.button.text=game._tr("落下唱针","Lower needle")
        view.audio.button.grab_focus()
        view.activity="PersonalRecord" if personal else "Hear")
    record.grab_focus()

class ListeningRecord extends Control:
    signal placed
    var platter:Control
    var home:Vector2
    var held:=false
    var moved:=false
    var disabled:=false
    var grip:Vector2
    var start:Vector2
    var motion:Tween

    func _ready()->void:
        get_window().focus_exited.connect(return_to_sleeve)
        focus_entered.connect(queue_redraw)
        focus_exited.connect(queue_redraw)

    func _draw()->void:
        if has_focus() and not disabled and not held:
            draw_set_transform(size*.5,-.105,Vector2(1,.44))
            draw_arc(Vector2.ZERO,size.x*.46,0,TAU,72,Color("efddb7"),2,true)

    func _gui_input(event:InputEvent)->void:
        if disabled:return
        if event.is_action_pressed("ui_accept") and not held:
            accept_event()
            seat()
        elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
            accept_event()
            if motion:motion.kill()
            grab_focus()
            held=true
            moved=false
            grip=event.position
            start=position
            queue_redraw()

    func _input(event:InputEvent)->void:
        if not held:return
        if event.is_action_pressed("ui_cancel"):
            get_viewport().set_input_as_handled()
            return_to_sleeve()
        elif event is InputEventMouseMotion:
            var point:Vector2=get_parent().get_global_transform_with_canvas().affine_inverse()*event.position
            position=point-grip
            moved=moved or position.distance_to(start)>8
            get_viewport().set_input_as_handled()
        elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
            get_viewport().set_input_as_handled()
            var point:Vector2=platter.get_global_transform_with_canvas().affine_inverse()*event.position
            var radius:Vector2=platter.size*.5
            var on_platter:=((point-radius)/radius).length()<=1.0
            if not event.canceled and (on_platter or (not moved and Rect2(Vector2.ZERO,size).has_point(get_global_transform_with_canvas().affine_inverse()*event.position))):
                seat()
            else:return_to_sleeve()

    func return_to_sleeve()->void:
        if not held:return
        held=false
        if motion:motion.kill()
        motion=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        motion.tween_property(self,"position",home,.16)
        queue_redraw()

    func seat()->void:
        held=false
        disabled=true
        mouse_filter=MOUSE_FILTER_IGNORE
        focus_mode=Control.FOCUS_NONE
        if motion:motion.kill()
        motion=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        motion.tween_property(self,"position",platter.position+platter.size*.5-size*.5+Vector2(-8,16),.18)
        motion.tween_callback(func():placed.emit())
        queue_redraw()

func _process(delta:float)->void:
    if activity in ["Hear","PersonalRecord"]:
        disc.spinning=audio.wants_playback
        if audio.wants_playback and audio.player.playing:elapsed+=delta
        if not audio.wants_playback and not audio.at_end:retry_listening=false
        if activity=="Hear" and not retry_listening and (audio.at_end or (audio.wants_playback and elapsed>=2.0)):
            retry_listening=true
            if Words.earn(host.campaign,"Hear","old_disc"):activity="PersonalRecord"
    elif activity=="Sit" or activity=="Exhale":
        if activity=="Sit" or holding:elapsed+=delta
        if activity=="Sit" and elapsed>=2.3:finish_pause()
        if holding and elapsed<=2.4:ring.queue_redraw()
