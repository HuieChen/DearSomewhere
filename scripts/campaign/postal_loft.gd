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
        _hotspot("AtticObject_" + str(i), title, OBJECTS[index][i], _read.bind(title, reading, i, tonight))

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

func _read(title: String, reading: String, index: int, tonight: bool) -> void:
    var put_back: String = controller.host._tr("放回原处", "Put it back")
    controller.host.sound.play("paper")
    controller.host._sheet(title, reading, [[put_back, func():
        if tonight and not controller.journey.inspect_attic(index):
            controller.host._show_save_problem(controller.localized_error(controller.journey.last_error))
            return
        controller.host._close()]])

func _rest() -> void:
    if controller.journey.can_sleep():
        controller._sleep()
    elif controller.journey.day_complete():
        controller.host._say(controller.host._tr("还有带上来的东西没看完。", "There’s still something upstairs to look through."))
    else:
        controller.host._say(controller.host._tr("今天还有信没送完。", "There’s still mail to deliver today."))
