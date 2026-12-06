extends Node
## Gives scene hotspots and paper controls the same hover, focus and press accents.
const HandPaperButton := preload("res://scripts/ui/hand_paper_button.gd")
const WholeDoor := preload("res://scripts/ui/post_office_door.gd")
const CUE_NAME := &"InteractionAccent"

class Accent extends Control:
    var target: Control
    var amount := 0.0
    var held := false
    var pointer_over := false
    var motion: Tween
    var moving_art: Control
    var art_home := Vector2.ZERO

    func bind(control: Control) -> void:
        target = control
        name = CUE_NAME
        if control.has_meta("feedback_art"):moving_art = control.get_meta("feedback_art") as Control
        if moving_art != null:art_home = moving_art.position
        mouse_filter = MOUSE_FILTER_IGNORE
        focus_mode = FOCUS_NONE
        z_index = 3
        target.add_child(self)
        target.mouse_entered.connect(_hover.bind(true))
        target.mouse_exited.connect(_hover.bind(false))
        target.focus_entered.connect(_refresh)
        target.focus_exited.connect(_refresh)
        target.visibility_changed.connect(_visibility)
        target.gui_input.connect(_input_on_target)
        if target is BaseButton:
            target.button_down.connect(_press.bind(true))
            target.button_up.connect(_press.bind(false))

    func _enabled() -> bool:
        return not target is BaseButton or not target.disabled

    func _hover(over: bool) -> void:
        pointer_over = over
        _refresh()

    func _press(down: bool) -> void:
        held = down
        _refresh()

    func _visibility() -> void:
        if not target.is_visible_in_tree():
            held = false
            pointer_over = false
        _refresh()

    func _input_on_target(event: InputEvent) -> void:
        if target is BaseButton:return
        if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
            _press(event.pressed and not event.canceled)

    func _notification(what: int) -> void:
        if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_instance_valid(target):
            held = false
            pointer_over = false
            _refresh()

    func _refresh() -> void:
        if not is_inside_tree():return
        if motion and motion.is_valid():motion.kill()
        var aim := 0.0
        if _enabled() and target.is_visible_in_tree():
            if held:aim = .62
            elif pointer_over or target.has_focus():aim = 1.0
        motion = create_tween()
        motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        motion.tween_method(_ink,amount,aim,.075 if held else .14)

    func _ink(value: float) -> void:
        amount = value
        if is_instance_valid(moving_art):
            moving_art.position = art_home+Vector2.DOWN*amount*(3.0 if held else -6.0)
        queue_redraw()

    func _draw() -> void:
        if amount < .01 or is_instance_valid(moving_art) or not is_instance_valid(target) or not _enabled():return
        var bounds: Rect2
        if target.has_method("interaction_feedback_rect"):
            bounds = target.interaction_feedback_rect()
        else:
            var extent := target.size.min(Vector2(192,126))
            bounds = Rect2((target.size-extent)*.5,extent)
        if bounds.size.x < 10.0 or bounds.size.y < 8.0:return
        var tint := Color(1.0,.97,.87,.92*amount)
        var shadow := Color(.24,.17,.13,.46*amount)
        var label:bool = target is Button and not target.text.is_empty()
        if label:
            var width := minf(84.0,bounds.size.x*.55)
            var point := Vector2(bounds.get_center().x,bounds.end.y-4.0)
            _mark(point-Vector2(width*.5,0),point+Vector2(width*.5,0),tint,shadow)
            return
        var inset := 4.0 if held else -2.0*amount
        bounds = bounds.grow(-inset)
        var length := clampf(minf(bounds.size.x,bounds.size.y)*.22,7.0,15.0)
        for side: Vector2 in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
            var corner := bounds.get_center() - side*bounds.size*.5
            _mark(corner+Vector2(side.x*length,0),corner,tint,shadow)
            _mark(corner,corner+Vector2(0,side.y*length),tint,shadow)

    func _mark(from: Vector2,to: Vector2,tint: Color,shadow: Color) -> void:
        draw_line(from+Vector2.DOWN,to+Vector2.DOWN,shadow,3.8,true)
        draw_line(from,to,tint,2.0,true)

func _ready() -> void:
    get_tree().node_added.connect(_consider_later)
    _existing(get_parent())

func _existing(parent: Node) -> void:
    for child in parent.get_children():
        _consider(child)
        _existing(child)

func _consider_later(node: Node) -> void:
    if node is Control:_consider_id.call_deferred(node.get_instance_id())

func _consider_id(id: int) -> void:
    var node := instance_from_id(id) as Node
    if is_instance_valid(node) and node.is_inside_tree():_consider(node)

func _consider(node: Node) -> void:
    if not is_instance_valid(node) or not get_parent().is_ancestor_of(node):return
    var control := node as Control
    if control == null or control is HandPaperButton or control.get_node_or_null(NodePath(CUE_NAME)) != null:return
    if control is WholeDoor or control.has_meta("owns_interaction_feedback") or str(control.name).begins_with("Map_"):return
    if control.mouse_filter == Control.MOUSE_FILTER_IGNORE or control.has_method("owns_interaction_feedback"):return
    var direct_manipulation := control.has_method("interaction_feedback_rect") or (
        control.mouse_default_cursor_shape in [Control.CURSOR_POINTING_HAND,Control.CURSOR_DRAG,Control.CURSOR_CAN_DROP]
        and not control.gui_input.get_connections().is_empty())
    if control is BaseButton or control is Slider or control is ScrollBar or direct_manipulation:
        Accent.new().bind(control)
