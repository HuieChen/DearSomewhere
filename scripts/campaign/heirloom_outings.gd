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

static func mount_street(game,road)->void:
    var node=load("res://scripts/campaign/heirloom_outings.gd").new()
    node.name="TownKeepsakeWalk"
    node.host=game
    node.mouse_filter=MOUSE_FILTER_IGNORE
    game.stage.add_child(node)
    node.last_foot=game.walker.foot
    game.walker.foot_position_changed.connect(node.on_step)
    var day:int=game.campaign.journey.state.day
    var words:Array=Words.read(game.campaign.journey).words
    if road.family=="community" and "Eat" not in words:
        node.sign_at(road,"BuySandwich",game._tr("今日三明治","Today’s sandwich"),12100,node.order_sandwich)
    elif road.family=="residential" and day>=4 and "Sit" not in words:
        node.sign_at(road,"LookoutSeat",game._tr("在观景台坐坐","Sit at the lookout"),6525,node.pause_at.bind("Sit"))
    elif road.family=="coastal" and day>=5 and "Exhale" not in words:
        node.sign_at(road,"ShoreBreath",game._tr("听潮","Listen to the tide"),6270,node.pause_at.bind("Exhale"))

func on_step(foot:Vector2)->void:
    var distance:=absf(foot.x-last_foot.x)
    last_foot=foot
    if distance>65 or host.busy or is_instance_valid(host.modal) or not host.campaign.journey.state.evidence.has("notebook"):return
    walked+=distance
    if walked>=200 and Words.earn(host.campaign,"Wander"):
        host.walker.foot_position_changed.disconnect(on_step)

func sign_at(road,id:String,caption:String,x:float,use:Callable)->void:
    var tag:=UI.paper_action(road.world,caption,Rect2(x-264,752,217,47),func():
        if not road.can_walk.call():return
        host.walker.walk_to(Vector2(x-71,872),use))
    tag.name=id
    tag.z_index=2
    tag.rotation=-.025

func order_sandwich()->void:
    if "Eat" in Words.read(host.campaign.journey).words:return
    var root:Control=host._overlay(true,.19,true)
    var slip:=UI.paper_leaf(root,Rect2(564,470,474,266))
    UI.paper_close(slip,Rect2(399,13,49,46),host._dismiss_modal.bind(true))
    UI.label(slip,host._tr("午餐券 · 一份三明治","Lunch ticket · one sandwich"),Rect2(38,64,397,64),28,Box.INK)
    var buy:=UI.paper_action(slip,host._tr("用餐券买一份","Buy with lunch ticket"),Rect2(69,161,320,53),func():
        host.campaign._talk({"speaker":"咸鱼","ambient":true,"turns":[{"speaker":"咸鱼","zh":"刚出锅的。纸角折起来，拿着就不烫了。","en":"Fresh off the grill. Fold the corner of the wrapper so you can hold it."},{"speaker":"Anne","zh":"谢谢。我坐这儿吃完再走。","en":"Thanks. I’ll eat it here before my round."}]},func():
            if Words.earn(host.campaign,"Eat"):
                var sign_node:Node=host.stage.find_child("BuySandwich",true,false)
                if sign_node:sign_node.hide(),true))
    buy.name="RedeemLunchTicket"
    buy.grab_focus()

func pause_at(kind:String)->void:
    var root:Control=host._overlay(false,.04,kind!="Sit")
    if kind=="Sit" and is_instance_valid(host._street_road):
        var scenery:Control=host._street_road.world
        var start_y:=scenery.position.y
        scenery.create_tween().set_trans(Tween.TRANS_SINE).tween_property(scenery,"position:y",start_y-24.0,.6)
        root.tree_exiting.connect(func():
            if is_instance_valid(scenery) and scenery.is_inside_tree():
                scenery.create_tween().set_trans(Tween.TRANS_SINE).tween_property(scenery,"position:y",start_y,.35))
    root.name="LookoutPause" if kind=="Sit" else "ShorePause"
    var view=load("res://scripts/campaign/heirloom_outings.gd").new()
    view.host=host
    UI.place(view,root,Rect2(0,0,1600,900))
    view.activity=kind
    var caption:String=host._tr("起身","Stand up") if kind=="Sit" else host._tr("离开海边","Leave the shore")
    UI.paper_close(view,Rect2(1470,53,60,56),host._dismiss_modal.bind(true)).accessibility_name=caption
    view.ring=Control.new()
    UI.place(view.ring,view,Rect2(703,576,194,112))
    view.ring.mouse_filter=MOUSE_FILTER_IGNORE
    view.ring.draw.connect(view.draw_water)
    view.hint=UI.label(view,host._tr("坐一会儿","Sit for a while") if kind=="Sit" else host._tr("按住吸气，圈满后松开","Hold to breathe in, release when the ring fills"),Rect2(472,705,656,49),29,Color("fff5d9"))
    view.hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    view.hint.add_theme_constant_override("outline_size",5)
    view.hint.add_theme_color_override("font_outline_color",Color("4d5953"))
    if kind=="Exhale":
        var breath:=UI.paper_action(view,host._tr("深呼吸","Breathe"),Rect2(689,778,222,49),func():pass)
        breath.name="BreatheWithTide"
        breath.button_down.connect(func():view.holding=true)
        breath.button_up.connect(view.breathe_out)
        breath.grab_focus()

func draw_water()->void:
    var f:=clampf(elapsed/2.3,0,1)
    ring.draw_arc(Vector2(97,55),24+f*16,0,TAU,56,Color("39555e"),5,true)
    ring.draw_arc(Vector2(97,55),24+f*16,-PI/2,-PI/2+TAU*maxf(.01,f),56,Color("fff0c9"),4,true)

func breathe_out()->void:
    holding=false
    if elapsed>=2.3 and activity=="Exhale":finish_pause()
    else:elapsed=0.0

func finish_pause()->void:
    if not Words.earn(host.campaign,activity):return
    var sign_node:=host.stage.find_child("LookoutSeat" if activity=="Sit" else "ShoreBreath",true,false) as Control
    if sign_node:sign_node.hide()
    activity=""
    host._dismiss_modal(true)

static func record_sleeves(game)->void:
    if not game.campaign.active() or int(game.campaign.journey.state.day)<2:return
    var data:=Words.read(game.campaign.journey)
    for personal in ([false,true] if data.disc else [false]):
        var label:String=game._tr("外婆的唱片","Grandma’s record") if personal else game._tr("听旧录音","Old recording")
        var sleeve:=UI.paper_action(game.stage,label,Rect2(329+int(personal)*270,773,252,53),play_record.bind(game,personal))
        sleeve.name="PlayKeepsakeRecord" if personal else "PlayOldRecording"

static func play_record(game,personal:bool)->void:
    if personal and not Words.read(game.campaign.journey).disc:return
    var root:Control=game._overlay(true,.40)
    root.name="RecordListeningTable"
    var view=load("res://scripts/campaign/heirloom_outings.gd").new()
    view.host=game
    UI.place(view,root,Rect2(0,0,1600,900))
    var paper:=UI.paper_leaf(view,Rect2(383,191,834,542))
    UI.paper_close(paper,Rect2(756,26,50,50),game._dismiss_modal.bind(true))
    UI.label(paper,game._tr("外婆的唱片","Grandma’s record") if personal else game._tr("唱片店的旧录音","The shop’s old recording"),Rect2(57,38,640,53),34,Box.INK)
    view.disc=Box.Disc.new()
    view.disc.flat=true
    view.disc.name="PutRecordOnPlatter"
    view.disc.accessibility_name=game._tr("把唱片放上转盘","Place record on platter")
    UI.place(view.disc,paper,Rect2(68,126,273,273))
    var groove:=Control.new()
    UI.place(groove,paper,Rect2(406,117,285,285))
    groove.mouse_filter=MOUSE_FILTER_IGNORE
    groove.draw.connect(func():
        groove.draw_circle(groove.size*.5,130,Color("a88c72"),true,-1,true)
        groove.draw_circle(groove.size*.5,4,Box.INK,true,-1,true))
    paper.move_child(groove,0)
    view.hint=UI.label(paper,view.disc.accessibility_name,Rect2(91,432,650,53),26,Box.INK)
    view.disc.pressed.connect(func():
        view.disc.position=Vector2(412,123)
        view.disc.disabled=true
        view.hint.hide()
        view.audio=Recording.new()
        UI.place(view.audio,paper,Rect2(108,420,635,63))
        view.audio.configure(game.sound,game.preferences.values.language)
        if personal:
            view.audio.player.stream=preload("res://assets/audio/user_guitar_loop.wav")
            view.audio.progress.max_value=view.audio.player.stream.get_length()
        view.audio.button.text=game._tr("落下唱针","Lower needle")
        view.audio.button.grab_focus()
        view.activity="PersonalRecord" if personal else "Hear")
    view.disc.grab_focus()

func _process(delta:float)->void:
    if activity in ["Hear","PersonalRecord"]:
        disc.spinning=audio.wants_playback
        if audio.wants_playback and audio.player.playing:elapsed+=delta
        if activity=="Hear" and (audio.at_end or elapsed>=2.0):
            if Words.earn(host.campaign,"Hear"):activity="PersonalRecord"
    elif activity=="Sit" or activity=="Exhale":
        if activity=="Sit" or holding:elapsed+=delta
        if activity=="Sit" and elapsed>=2.3:finish_pause()
        if is_instance_valid(ring):ring.queue_redraw()
