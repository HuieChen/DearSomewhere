extends Control
## Anne's quick visual comparison. These are associations, never an address key.
## Each motif occurs in several places. Every building is still a legal guess.
const Map = preload("res://scripts/rebuild/final_paper_map.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
const TRACE := {
    "mayor:1":"paw", "offer:1":"pen", "returned_mayor:1":"paw",
    "cat_letter:1":"paw", "food_application:1":"meal", "war_letter:2":"clock",
    "cici_forward:2":"paw", "blank:1":"clock", "anonymous:1":"cloud",
    "anonymous:2":"meal", "anonymous:3":"cards", "old_quarrel:1":"clock",
    "visible:1":"note", "solmere:1":"crowd", "rae:1":"note", "music_home:2":"bread"
}
const PLACES := {
    "post_office":["pen","clock"],
    "chess_stall":["clock","cards","bread","cup"],
    "bookstore":["pen","cup","clock"],
    "tarot_shop":["cards","cup"],
    "record_store":["note","clock"],
    "statue":["crowd","cloud"],
    "community_center":["crowd","note","paw","cards"],
    "residential":["paw","pen"],
    "grocery":["meal","bread"],
    "market":["crowd","meal","paw"],
    "food_truck":["meal","cup","bread","pen"],
    "lookout":["cloud","note"],
    "bus_stop":["clock","cloud"]
}
const SOUNDS := {
    "post_office":"stamp","chess_stall":"chess_stone","bookstore":"sheet_turn",
    "tarot_shop":"tarot_shuffle","record_store":"snap","statue":"water",
    "community_center":"dog","residential":"cat","grocery":"bell","market":"birds",
    "food_truck":"tool","lookout":"birds","bus_stop":"tram"
}
const RED := Color("ad5137")
const INK := Color("445558")
var map:Map
var host
var letter:Control
var token:String
var home:Vector2
var tilt:float
var motif:String
var place:=""
var caption:Label
var lift:Button
var held:=false
var moving:=false
var origin:Vector2
var aim:Vector2
var tween:Tween
# One local voice for either map layout. A fast pass over a roof is silent,
# and a gap between its drawing and name cannot retrigger the same sound.
class LandmarkVoice extends AudioStreamPlayer:
    var dwell:=0.0
    var place:=""
    var played:=""
    var fade:Tween

    func sample(sound,key:String,delta:float)->void:
        if key!=place:
            _quiet()
            place=key
            dwell=0.0
            return
        if place.is_empty() or place==played:return
        dwell+=delta
        if dwell<.18:return
        played=place
        if sound.muted or sound.get_volumes().effects<=0 or not SOUNDS.has(place):return
        var cue:String=SOUNDS[place]
        var file:String=sound.POOLS[cue][0]
        if fade:fade.kill()
        stream=sound._stream(file)
        if stream==null:return
        volume_db=-23.0
        play()
        sound.cue_played.emit(cue,file)

    func finish()->void:
        place=""
        played=""
        dwell=0.0
        _quiet()

    func _quiet()->void:
        if not playing:return
        if fade:fade.kill()
        fade=create_tween()
        fade.tween_property(self,"volume_db",-65.0,.06)
        fade.tween_callback(stop)

var voice:LandmarkVoice
var latched:=false
var strip:Control

func install(owner_map:Map,mail:Control)->void:
    map=owner_map
    host=map._host()
    letter=mail
    token=host.campaign.journey.token()
    motif=TRACE.get(token,"")
    # Old saves may lack the inspection even though the letter is in the bag.
    if token in ["mayor:1","offer:1","cat_letter:1","returned_mayor:1"]:
        var choices:Dictionary=host.campaign.journey.state.events[token.get_slice(":",0)].choices
        if 0 not in choices.get("0",{}).get("seen",[]):motif=""
    if motif.is_empty():
        queue_free()
        return
    name="LetterTrail"
    voice=LandmarkVoice.new()
    add_child(voice)
    voice.bus=host.sound.SFX_BUS
    mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(self,map.get_parent(),Rect2(0,0,1600,900))
    home=letter.position
    tilt=letter.rotation
    letter.pivot_offset=letter.size*.5
    lift=Button.new()
    lift.name="TraceLetter"
    lift.flat=true
    lift.mouse_default_cursor_shape=CURSOR_DRAG
    for state in ["normal","pressed","hover","focus"]:
        lift.add_theme_stylebox_override(state,StyleBoxEmpty.new())
    UI.place(lift,self,Rect2(home,letter.size))
    lift.gui_input.connect(_start)
    lift.focus_mode=FOCUS_NONE
    var top:=clampf(home.y-142,8,44)
    var stock:=UI.paper_leaf(self,Rect2(45,top,388,132))
    strip=UI.place(Control.new(),stock,Rect2(Vector2.ZERO,stock.size))
    strip.mouse_filter=MOUSE_FILTER_IGNORE
    # The pencil marks sit on the same stock as the evidence below.
    strip.draw.connect(_print_signs)
    caption=UI.label(strip,"",Rect2(4,78,380,44),23,INK)
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    caption.mouse_filter=MOUSE_FILTER_IGNORE
    _caption()

func _caption()->void:
    var hint:String=host._tr("拖信到地图上，比比图案","Drag mail to compare marks")
    if held:hint=host._tr("选个地方","Choose a stop")
    if not place.is_empty():
        var names:Array=Map.DESTINATION_NAMES[place]
        hint=host._tr(names[0],names[1])
        if held:hint+=host._tr(" · 点按出发"," · Click") if latched else host._tr(" · 松手出发"," · Let go")
    caption.text=hint
    lift.accessibility_name=hint
    strip.queue_redraw()

func _start(event:InputEvent)->void:
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
        if host.busy or held:return
        held=true
        origin=lift.position+event.position
        aim=origin
        if tween:tween.kill()
        letter.z_index=4
        host.sound.play("letter_lift")
        _caption()
        lift.accept_event()

func _input(event:InputEvent)->void:
    if not held:return
    if event is InputEventKey and event.pressed and not event.is_action_pressed("ui_cancel"):
        _return_home()
        return
    if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT):
        get_viewport().set_input_as_handled()
        _return_home()
    elif event is InputEventMouseMotion:
        _move(event.position)
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        get_viewport().set_input_as_handled()
        if event.pressed:return
        _move(event.position)
        if not moving and not latched:
            latched=true
            letter.position.y=home.y-5
            _caption()
            return
        var chosen:=place
        var depart:bool=moving and not chosen.is_empty() and not host.busy and token==host.campaign.journey.token()
        _return_home(depart)
        if depart:
            if not host.campaign.remember_map_guess(chosen):return
            map.mark_letter_destination(chosen)
            get_parent().set_meta("pinning_hunch",false)
            host._visit_map_destination(chosen)

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and held:_return_home()

func _move(viewport_point:Vector2)->void:
    aim=get_global_transform_with_canvas().affine_inverse()*viewport_point
    if not moving and aim.distance_to(origin)<7.0:return
    moving=true
    # A floating name can cover a neighbouring roof. Dragging always aims at the ink beneath it.
    map._name_hit.hide()
    var hit:=map._hotspot_at(viewport_point)
    map._sync_pointer_hover(viewport_point)
    _preview(hit)
    letter.scale=Vector2.ONE*.34
    letter.rotation=-.13
    var center:Vector2=aim+Vector2(54,43)
    letter.position=center.clamp(Vector2(60,40),size-Vector2(60,40))-letter.size*.5
    queue_redraw()

func _return_home(depart:=false)->void:
    voice.finish()
    held=false
    moving=false
    latched=false
    if not depart:host.sound.play("letter_return",-4.0)
    tween=create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    tween.tween_property(letter,"position",home,.19)
    tween.tween_property(letter,"rotation",tilt,.19)
    tween.tween_property(letter,"scale",Vector2.ONE,.19)
    tween.chain().tween_callback(func():letter.z_index=0)
    _caption()
    queue_redraw()

func _preview(target:Button)->void:
    var key:=str(target.name).trim_prefix("Map_") if is_instance_valid(target) else ""
    if key==place:return
    place=key if PLACES.has(key) else ""
    _caption()
    queue_redraw()

func _process(delta:float)->void:
    if not is_visible_in_tree():return
    if not held:
        _preview(map._focused_destination if map._keyboard_navigation else map._hovered_destination)
        return
    if moving:voice.sample(host.sound,place,delta)

func _draw()->void:
    if not moving:
        return
    var start:Control=map.get_node_or_null("Map_"+map.current_destination)
    var a:=start.get_global_rect().get_center() if start else home+letter.size*.5
    var b:=aim
    var n:=maxi(1,int(a.distance_to(b)/16))
    var mid:=(a+b)*.5-Vector2(0,minf(100,a.distance_to(b)*.2))
    for i in n:
        var t:=float(i)/n
        var dot:=a.lerp(mid,t).lerp(mid.lerp(b,t),t)
        draw_circle(dot,4.0,Color("f8e5bd"),true,-1,true)
        draw_circle(dot,2.6,RED,true,-1,true)
    draw_circle(b,10.0,Color("fff5da"),true,-1,true)
    draw_circle(b,7.0,RED,true,-1,true)

func _print_signs()->void:
    var symbols:Array=PLACES.get(place,[])
    strip.draw_line(Vector2(91,15),Vector2(91,75),Color("ad936b"),2)
    _stamp(Vector2(47,45),motif,RED)
    if symbols.is_empty():
        for i in 3:
            strip.draw_arc(Vector2(157+i*80,45),25,0,TAU,40,Color("b39e7f"),2.0,true)
        return
    var step:=minf(78,280.0/symbols.size())
    for i in symbols.size():
        var center:=Vector2(239+step*(i-(symbols.size()-1)*.5),45)
        var same:bool=symbols[i]==motif
        if same:strip.draw_arc(center,32,-.6,TAU-.35,50,RED,2.5,true)
        _stamp(center,symbols[i],RED if same else INK)

func _stroke(points:Array,c:Color)->void:
    strip.draw_polyline(PackedVector2Array(points),c,3.5,true)

func _disc(x:float,y:float,r:float,c:Color)->void:
    strip.draw_circle(Vector2(x,y),r,c,true,-1,true)

func _stamp(center:Vector2,symbol:String,c:Color)->void:
    strip.draw_set_transform(center)
    strip.draw_arc(Vector2.ZERO,27,0,TAU,52,c,2.0,true)
    match symbol:
        "paw":
            _disc(0,6,9,c)
            for x in [-12,-4,4,12]:_disc(x,-12 if abs(x)==4 else -6,3.6,c)
            for x in [-6,6]:_disc(x,9,5,c)
        "pen":
            _stroke([Vector2(-13,14),Vector2(-10,4),Vector2(8,-14),Vector2(14,-8),Vector2(-4,10),Vector2(-13,14)],c)
            _stroke([Vector2(3,-9),Vector2(9,-3)],c)
            _stroke([Vector2(-1,14),Vector2(14,14)],c)
        "note":
            for p in [Vector2(-9,11),Vector2(9,6)]:
                _disc(p.x-3,p.y,5,c)
            _stroke([Vector2(-8,11),Vector2(-8,-10),Vector2(10,-15),Vector2(10,6)],c)
            _stroke([Vector2(-8,-5),Vector2(10,-10)],c)
        "clock":
            strip.draw_arc(Vector2.ZERO,16,0,TAU,44,c,3,true)
            _stroke([Vector2(0,-10),Vector2.ZERO,Vector2(8,5)],c)
        "bread":
            _stroke([Vector2(-12,-1),Vector2(-12,13),Vector2(12,13),Vector2(12,-1)],c)
            strip.draw_arc(Vector2(0,1),15,PI,TAU,30,c,3,true)
            for x in [-5,3]:_stroke([Vector2(x,-9),Vector2(x+3,-4)],c)
        "cup":
            strip.draw_arc(Vector2(10,2),6,-PI*.5,PI*.5,16,c,3,true)
            _stroke([Vector2(-13,-4),Vector2(9,-4),Vector2(6,10),Vector2(-10,10),Vector2(-13,-4)],c)
            _stroke([Vector2(-14,15),Vector2(12,15)],c)
            for x in [-6,2]:_stroke([Vector2(x,-9),Vector2(x+2,-15)],c)
        "cloud":
            _disc(-10,3,8,c)
            _disc(0,-2,12,c)
            _disc(11,4,7,c)
            strip.draw_rect(Rect2(-10,2,22,9),c)
        "meal":
            strip.draw_arc(Vector2(0,2),15,0,PI,30,c,4,true)
            _stroke([Vector2(-17,1),Vector2(17,1)],c)
            for x in [0,7]:_stroke([Vector2(x,-3),Vector2(x+8,-16)],c)
        "crowd":
            for x in [-11,11,0]:
                var y:=0 if x==0 else 5
                _disc(x,y-10,4.5,c)
                strip.draw_arc(Vector2(x,y+9),7,PI,TAU,16,c,4,true)
        "cards":
            strip.draw_rect(Rect2(-13,-15,18,25),c,false,3,true)
            strip.draw_rect(Rect2(-5,-9,18,25),Color("f7eac9"))
            strip.draw_rect(Rect2(-5,-9,18,25),c,false,3,true)
            _disc(4,4,3,c)
    strip.draw_set_transform(Vector2.ZERO)
