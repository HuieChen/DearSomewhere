extends Control
const Dialogue = preload("res://scripts/rebuild/scene_dialogue.gd")
## Interaction areas over the authored 1600 x 900 room composition.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Photos = preload("res://scripts/campaign/grandma_photos.gd")
const PhotoView = preload("res://scripts/ui/kept_photo_view.gd")
const Art = preload("res://scripts/campaign/campaign_art.gd")
const ROOM := Rect2(0, 0, 1600, 900)
const BED := Rect2(426, 472, 501, 263)
const NOTEBOOK := Rect2(69, 327, 186, 73)
const OBJECTS := [
    [Rect2(1132, 322, 100, 67), Rect2(1341, 147, 41, 62)],
    [NOTEBOOK, Rect2(1355, 244, 46, 61)],
    [Rect2(1020, 349, 94, 45), Rect2(1410, 167, 56, 104)],
    [Rect2(1165, 377, 102, 68), Rect2(1157, 285, 42, 47)],
    []
]
const PHOTO_PLANES := {
    "childhood_photo": [Vector2(366,186),Vector2(484,183),Vector2(486,253),Vector2(367,257)],
    "young_photo": [Vector2(1139,350),Vector2(1217,348),Vector2(1233,380),Vector2(1149,383)],
    "departure_photo": [Vector2(188,405),Vector2(259,395),Vector2(239,421),Vector2(171,433)],
    "rae_photo": [Vector2(1123,391),Vector2(1184,388),Vector2(1182,412),Vector2(1127,414)]
}

var controller: Node
var lifting_photo := false

func configure(value: Node) -> void:
    controller = value
    name = "PostalSecondFloor"
    mouse_filter = MOUSE_FILTER_STOP
    var background := UI.texture(self, str(Art.get_binding("loft_background")), ROOM)
    background.name = "LoftArtwork"
    background.mouse_filter = MOUSE_FILTER_IGNORE

    var down := UI.paper_action(self, controller.host._tr("↓ 一楼", "↓ Downstairs"),
            Rect2(1350, 811, 200, 52), func():
                controller.host._change_scene(func():
                    controller.host._post_office_room(1)
                    controller.persist()))
    down.name = "LoftDownstairs"

    if controller.journey.state.flags.get("last_letter_place","")=="attic":
        var letter_bounds:=Rect2(1158,348,93,48)
        var letter:=preload("res://scripts/campaign/authored_mail.gd").place(self,"ordinary_closed",letter_bounds)
        _hotspot("AtticKeptLetter",controller.host._tr("外婆的最后一封信","Grandma’s last letter"),letter_bounds,func():
            preload("res://scripts/campaign/kept_letter_viewer.gd").show_grandma(controller.host,"last_letter")
            if is_instance_valid(controller.host.modal):
                letter.hide()
                controller.host.modal.tree_exited.connect(letter.show,CONNECT_ONE_SHOT))
    var day: int = controller.journey.state.day
    if day < 5:
        _hotspot("CampaignSleep", controller.host._tr("休息", "Rest"), BED, _rest)
    # The childhood print travelled with Anne. It is already in the bag,
    # and has a permanent place in the room, independent of nightly gates.
    _photo_on_surface("AtticChildhoodPhoto",controller.host._tr("小时候的我们","When I was little"),"childhood_photo")
    if controller.journey.available("future_self") and controller.journey.state.evidence.has("attic_key"):
        _letter("AtticSelfLetters","future_self","war_closed",OBJECTS[2][0],controller.host._tr("给将来的我","For my future self"))
    if controller.journey.state.flags.get("maya_letter_permission",false):
        _letter("AtticMayaLetter","maya_truth","ordinary_closed",Rect2(57,403,108,49),controller.host._tr("Jo 写给 Maya 的信","Jo’s letter to Maya"))
    var unlocked:int=controller.journey.attic_unlocked_day()
    for night in range(1,mini(4,unlocked)+1):
        var objects:Array=controller.journey.catalog.nights[night-1].objects
        for i in objects.size():
            var object:Dictionary=objects[i]
            if object.has("manuscript"):continue
            var title:String=controller.host._tr(str(object.title),str(object.get("title_en",object.title)))
            var bounds:Rect2=OBJECTS[night-1][i]
            var id:String="AtticObject_"+str(i) if night==day else "AtticPast_%d_%d"%[night,i]
            var photo_id:String=object.get("photo","")
            if not photo_id.is_empty():
                _photo_on_surface(id,title,photo_id,i,night)
            else:
                var reading:String=controller.host._tr(str(object.text),str(object.get("text_en",object.text)))
                _hotspot(id,title,bounds,_read.bind(title,reading,i,night,bounds))

func _letter(id:String,event_id:String,role:String,bounds:Rect2,title:String)->void:
    var art:=preload("res://scripts/campaign/authored_mail.gd").place(self,role,bounds)
    _hotspot(id,title,bounds,func():
        controller._show_attic_letter(event_id)
        if is_instance_valid(controller.host.modal):
            art.hide()
            controller.host.modal.tree_exited.connect(art.show,CONNECT_ONE_SHOT))

func _photo_on_surface(hotspot_id: String, title: String, id: String, index := -1, night := -1) -> void:
    var corners := PackedVector2Array(PHOTO_PLANES[id])
    var bounds := Rect2(corners[0],Vector2.ZERO)
    for corner in corners:bounds = bounds.expand(corner)
    var photo := PhotoView.place_on_surface(self,id,corners)
    var rest := photo.position
    var button := _hotspot(hotspot_id,title,bounds.grow(5),func():
        if lifting_photo or is_instance_valid(controller.host.modal):return
        lifting_photo = true
        photo.z_index = 2
        var lift := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        lift.tween_property(photo,"position",rest-Vector2(0,25),.17)
        lift.tween_property(photo,"scale",Vector2(1.22,1.36),.17)
        lift.chain().tween_callback(func():
            lifting_photo = false
            if is_instance_valid(controller.host.modal):
                photo.position=rest;photo.scale=Vector2.ONE;photo.z_index=0
                return
            var viewer:Control
            if index<0:
                viewer=PhotoView.show_photo(controller.host,id)
            else:
                viewer=PhotoView.show_photo(controller.host,id,
                    func():controller.host._close();controller._build_loft(),
                    func():return controller.journey.inspect_attic(index,night))
            if not is_instance_valid(viewer):return
            photo.hide()
            viewer.tree_exited.connect(func():
                if not is_instance_valid(photo):return
                photo.position=rest;photo.scale=Vector2.ONE;photo.z_index=0;photo.show(),CONNECT_ONE_SHOT)))
    button.set_meta("owns_interaction_feedback",true)
    button.tooltip_text = ""
    button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    button.focus_entered.connect(func():
        if not button.is_hovered() and not lifting_photo:photo.position = rest-Vector2(0,5))
    button.focus_exited.connect(func():
        if not lifting_photo:photo.position = rest)

func _hotspot(id: String, title: String, bounds: Rect2, action: Callable) -> Button:
    var button := Button.new()
    button.name = id
    button.accessibility_name = title
    button.tooltip_text = title
    button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    for state in ["normal", "pressed", "hover", "hover_pressed"]:
        button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
    var focus := UI.style(Color.TRANSPARENT, Color(1.0, 0.93, 0.78, 0.95), 8)
    button.add_theme_stylebox_override("focus", focus)
    UI.place(button, self, bounds)
    button.pressed.connect(action)
    return button

func _read(title: String, reading: String, index: int, night: int, bounds: Rect2) -> void:
    var root: Control = controller.host._overlay(false,0.0)
    root.name = "LoftObjectView"
    root.clip_contents = true
    var room := UI.texture(root,str(Art.get_binding("loft_background")),ROOM)
    room.mouse_filter = MOUSE_FILTER_IGNORE
    var zoom := 1.85
    var point := bounds.get_center()
    var corner := Vector2(800,330)-point*zoom
    corner = corner.clamp(ROOM.size*(1.0-zoom),Vector2.ZERO)
    var motion := root.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_property(room,"scale",Vector2.ONE*zoom,.34)
    motion.parallel().tween_property(room,"position",corner,.34)
    # Anne's own words stay with the object she is holding, in the usual dialogue paper.
    var frame := Dialogue.PAPER_RECT
    Dialogue.paper_art(root)
    var speaker_at := Dialogue.paper_point(frame,Dialogue.SPEAKER_CENTER)
    var speaker := UI.label(root,"Anne",Rect2(speaker_at-Vector2(62,17),Vector2(124,34)),23)
    speaker.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    var body_at := Dialogue.paper_point(frame,Vector2(250,198))
    var words := UI.body(root,reading,Rect2(body_at,Vector2(824,149)),27)
    words.name="AtticReflection"
    words.scroll_active=false
    words.selection_enabled=false
    words.mouse_filter=MOUSE_FILTER_IGNORE
    preload("res://scripts/rebuild/character_handwriting.gd").apply(words,speaker,"Anne",reading)
    var put_back: String = controller.host._tr("放回原处","Put it back")
    var object := Button.new()
    object.name="SheetAction_0"
    object.accessibility_name=title+" · "+put_back
    object.tooltip_text=put_back
    object.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    preload("res://scripts/campaign/daily_mail_desk.gd").bare(object)
    UI.place(object,root,Rect2(bounds.position*zoom+corner,bounds.size*zoom).grow(18))
    object.pressed.connect(func():
        if object.disabled:return
        if not controller.journey.inspect_attic(index,night):
            controller.host._show_save_problem(controller.localized_error(controller.journey.last_error))
            return
        object.disabled=true
        controller.host.sound.play("paper")
        controller.host._close())
    object.grab_focus()
    var close_at := Dialogue.paper_point(frame,Dialogue.CLOSE_CENTER)
    var close := UI.button(root,"×",Rect2(close_at-Vector2(24,23),Vector2(48,46)),controller.host._close)
    preload("res://scripts/campaign/daily_mail_desk.gd").bare(close)
    close.accessibility_name=controller.host._tr("回到房间","Back to the room")
    controller.host.sound.play("paper")

func _rest() -> void:
    if controller.journey.can_sleep():
        controller._sleep()
    elif controller.journey.day_complete():
        var day:int=controller.journey.state.day
        var put_back:Array=controller.journey.state.attic.get(str(day),[])
        for index in controller.journey.catalog.nights[day-1].objects.size():
            if index not in put_back:
                var object:Dictionary=controller.journey.catalog.nights[day-1].objects[index]
                var name_in_room:="AtticSelfLetters" if object.has("manuscript") else "AtticObject_"+str(index)
                var item:=get_node_or_null(name_in_room) as Button
                if item!=null:item.grab_focus()
                break
    else:
        get_node("LoftDownstairs").grab_focus()
