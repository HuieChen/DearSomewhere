extends Control
## A held letter previews a place and can take Anne there.
const Map = preload("res://scripts/rebuild/final_paper_map.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")

static func carrying_town_letter(journey)->bool:
    return journey.token() in ["solmere:2","solmere:3","solmere:4","solmere:5","solmere:6"]

static func town_sheet(game:Control,parent:Control)->Control:
    var original:Dictionary=game.campaign.journey.event("solmere").steps[0]
    var pages:Array=original.letter_pages_en if game.preferences.values.language=="en" else original.letter_pages
    var leaf:=Mail.place(parent,"thanks_sheet",Rect2(85,199,292,374))
    var box:=Mail.stock_bounds(leaf)
    leaf.name="CarriedTownLetter"
    leaf.pivot_offset=leaf.size*.5
    leaf.rotation=-.048
    var paragraphs:=str(pages.back()).split("\n\n",false)
    var words:="\n\n".join(paragraphs.slice(maxi(0,paragraphs.size()-2)))
    var closing:=UI.label(leaf,words,Rect2(box.position+box.size*Vector2(.12,.17),box.size*Vector2(.76,.63)),21,UI.INK)
    closing.name="TownLetterClosing"
    closing.mouse_filter=Control.MOUSE_FILTER_IGNORE
    closing.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    preload("res://scripts/campaign/letter_ink.gd").margin_art(leaf,box,"solmere",0)
    return leaf
const SOUNDS := {
    "post_office":"stamp","chess_stall":"chess_stone","bookstore":"sheet_turn",
    "tarot_shop":"tarot_shuffle","record_store":"snap","statue":"water",
    "community_center":"dog","residential":"cat","grocery":"bell","market":"birds",
    "food_truck":"tool","lookout":"birds","bus_stop":"tram"
}
var map:Map
var host
var letter:Control
var token:String
var home:Vector2
var tilt:float
var place:=""
var lift:Button
var held:=false
var moving:=false
var origin:Vector2
const CARRY_SCALE:=.34
const CARRY_ANGLE:=-.13
var carry_half:Vector2
var carry_ratio:=0.0
var start_position:Vector2
var resting_z:int
var hover_motion:Tween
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

func install(owner_map:Map,mail:Control)->void:
    map=owner_map
    host=map._host()
    letter=mail
    token=host.campaign.journey.token()
    if token not in host.campaign.ROUND_LEADS and not carrying_town_letter(host.campaign.journey):
        queue_free()
        return
    # Old saves may lack the inspection even though the letter is in the bag.
    if token in ["mayor:1","offer:1","cat_letter:1","returned_mayor:1"]:
        var choices:Dictionary=host.campaign.journey.state.events[token.get_slice(":",0)].choices
        if 0 not in choices.get("0",{}).get("seen",[]):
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
    resting_z=letter.z_index
    letter.pivot_offset=letter.size*.5
    var rotated:=Transform2D(CARRY_ANGLE,Vector2.ZERO)*Rect2(-letter.pivot_offset,letter.size)
    carry_half=rotated.size*(CARRY_SCALE*.5)
    lift=Button.new()
    lift.name="TraceLetter"
    lift.flat=true
    lift.mouse_default_cursor_shape=CURSOR_DRAG
    for state in ["normal","pressed","hover","focus"]:
        lift.add_theme_stylebox_override(state,StyleBoxEmpty.new())
    UI.place(lift,self,Rect2(home,letter.size))
    lift.set_meta("owns_interaction_feedback",true)
    lift.gui_input.connect(_start)
    lift.mouse_entered.connect(_hover.bind(true))
    lift.mouse_exited.connect(_hover.bind(false))
    lift.focus_mode=FOCUS_NONE
    _update_accessibility()

func _update_accessibility()->void:
    var hint:String=host._tr("拖信到想去的地方","Drag the letter to travel")
    if held:hint=host._tr("选个地方","Choose a stop")
    if not place.is_empty():
        var names:Array=Map.DESTINATION_NAMES[place]
        hint=host._tr(names[0],names[1])
        if held:hint+=host._tr(" · 点按出发"," · Click") if latched else host._tr(" · 松手出发"," · Let go")
    lift.accessibility_name=hint

func _hover(near:bool)->void:
    if held or (tween and tween.is_valid()):return
    if hover_motion:hover_motion.kill()
    hover_motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    hover_motion.tween_property(letter,"position:y",home.y-(6.0 if near else 0.0),.10)

func _start(event:InputEvent)->void:
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
        if event.canceled or host.busy or held:return
        held=true
        origin=lift.position+event.position
        if hover_motion:hover_motion.kill()
        carry_ratio=0.0
        if tween and tween.is_valid():
            tween.kill()
            letter.scale=Vector2.ONE
            letter.rotation=tilt
            letter.position=home
        start_position=letter.position
        letter.z_index=4
        host.sound.play("letter_lift")
        _update_accessibility()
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
        # Returning from outside the window with no button down is a
        # cancellation. Click-to-carry deliberately has no held button.
        if not latched and (event.button_mask & MOUSE_BUTTON_MASK_LEFT)==0:
            _return_home()
            return
        _move(event.position)
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        # After a click pickup the next press can still close the map,
        # open the notebook or turn a clue. Do not eat that press.
        if latched and event.pressed and not event.canceled:
            var control:=get_viewport().gui_get_hovered_control()
            if control is BaseButton and control!=lift and not map.is_ancestor_of(control):
                _return_home()
                return
        get_viewport().set_input_as_handled()
        if event.canceled:
            _return_home()
            return
        if event.pressed:return
        _move(event.position)
        if not moving and not latched:
            latched=true
            letter.position.y=home.y-9
            start_position=letter.position
            _update_accessibility()
            return
        var chosen:=place
        var depart:bool=moving and not chosen.is_empty() and not host.busy and token==host.campaign.journey.token()
        _return_home(depart)
        if depart:
            if carrying_town_letter(host.campaign.journey):
                host._carry_to_door(chosen)
            else:host._visit_map_destination(chosen)

func _notification(what:int)->void:
    if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT] and held:_return_home()

func _move(viewport_point:Vector2)->void:
    var aim:=get_global_transform_with_canvas().affine_inverse()*viewport_point
    var distance:=aim.distance_to(origin)
    if not moving and distance<7.0:return
    moving=true
    # Use the target the player actually sees, including its printed name.
    var hit:=map._sync_pointer_hover(viewport_point)
    _preview(hit)

    # Keep the original grip for a short pull. Once clear of the margin
    # the letter stays small, even when crossing back to a nearby stop.
    carry_ratio=maxf(carry_ratio,smoothstep(7.0,152.0,distance))
    var half:=letter.size*.5
    var center:=aim+carry_half+Vector2(3,8)
    if hit:
        var label:Control=map._postal_hit if hit.name==&"Map_post_office" else map._caption
        if is_instance_valid(label):
            var bounds:=get_global_transform().affine_inverse()*label.get_global_rect()
            center.y=maxf(center.y,bounds.end.y+carry_half.y+7.0)
    var edge:=carry_half+Vector2(8,8)
    var limit:=Vector2(size.x,map.position.y+map.size.y)
    var target:=center.clamp(edge,limit-edge)-half
    letter.position=(start_position+aim-origin).lerp(target,carry_ratio)
    letter.scale=Vector2.ONE*lerpf(1.0,CARRY_SCALE,carry_ratio)
    letter.rotation=lerpf(tilt,CARRY_ANGLE,carry_ratio)

func _return_home(depart:=false)->void:
    voice.finish()
    place=""
    held=false
    moving=false
    latched=false
    if not depart:host.sound.play("letter_return",-4.0)
    tween=create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    tween.tween_property(letter,"position",home,.19)
    tween.tween_property(letter,"rotation",tilt,.19)
    tween.tween_property(letter,"scale",Vector2.ONE,.19)
    tween.chain().tween_callback(func():letter.z_index=resting_z)
    _update_accessibility()

func _preview(target:Button)->void:
    var key:=str(target.name).trim_prefix("Map_") if is_instance_valid(target) else ""
    if key==place:return
    place=key if Map.DESTINATION_NAMES.has(key) else ""
    _update_accessibility()

func _process(delta:float)->void:
    if not is_visible_in_tree():return
    if held and moving:
        voice.sample(host.sound,place,delta)
