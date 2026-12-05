extends Control
## Interaction areas over the authored 1600 x 900 room composition.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Art = preload("res://scripts/campaign/campaign_art.gd")
const ROOM := Rect2(0, 0, 1600, 900)
const BED := Rect2(426, 472, 501, 263)
const NOTEBOOK := Rect2(69, 327, 186, 73)
const OBJECTS := [
    [Rect2(1341, 147, 41, 62), NOTEBOOK],
    [Rect2(1380, 302, 58, 70), NOTEBOOK],
    [Rect2(1020, 349, 94, 45), Rect2(1410, 167, 56, 104)],
    [Rect2(1452, 266, 43, 81), Rect2(1157, 343, 42, 47)],
    []
]

var controller: Node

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
    var tonight: bool = controller.journey.day_complete()
    var index: int = day - 1 if tonight else maxi(0, day - 2)
    var objects: Array = controller.journey.catalog.nights[index].objects
    for i in objects.size():
        var object: Dictionary = objects[i]
        var title: String = controller.host._tr(str(object.title), str(object.get("title_en", object.title)))
        var reading: String = controller.host._tr(str(object.text), str(object.get("text_en", object.text)))
        _hotspot("AtticObject_" + str(i), title, OBJECTS[index][i], _read.bind(title, reading, i, tonight, OBJECTS[index][i]))

func _hotspot(id: String, title: String, bounds: Rect2, action: Callable) -> void:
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

func _read(title: String, reading: String, index: int, tonight: bool, bounds: Rect2) -> void:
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
    var gradient := Gradient.new()
    gradient.set_color(0,Color(0.13,0.095,0.08,0))
    gradient.set_color(1,Color(0.13,0.095,0.08,.92))
    var shade := GradientTexture2D.new()
    shade.gradient=gradient
    shade.fill_from=Vector2(.5,0)
    shade.fill_to=Vector2(.5,.8)
    var lower := TextureRect.new()
    lower.texture=shade
    lower.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    lower.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(lower,root,Rect2(0,519,1600,381))
    var words := UI.label(root,reading,Rect2(186,650,1228,175),28,Color("fff4df"))
    words.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    words.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    words.mouse_filter=MOUSE_FILTER_IGNORE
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
        if tonight and not controller.journey.inspect_attic(index):
            controller.host._show_save_problem(controller.localized_error(controller.journey.last_error))
            return
        object.disabled=true
        controller.host.sound.play("paper")
        controller.host._close())
    object.grab_focus()
    var close := UI.button(root,"×",Rect2(1470,38,68,60),controller.host._close)
    preload("res://scripts/campaign/daily_mail_desk.gd").bare(close)
    close.accessibility_name=controller.host._tr("回到房间","Back to the room")
    controller.host.sound.play("paper")

func _rest() -> void:
    if controller.journey.can_sleep():
        controller._sleep()
    elif controller.journey.day_complete():
        controller.host._say(controller.host._tr("还有带上来的东西没看完。", "There’s still something upstairs to look through."))
    else:
        controller.host._say(controller.host._tr("今天还有信没送完。", "There’s still mail to deliver today."))
