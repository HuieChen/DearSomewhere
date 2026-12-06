extends Node
## Lifts the supplied mail art and underlines labelled buttons.
const HandPaperButton := preload("res://scripts/ui/hand_paper_button.gd")
const WholeDoor := preload("res://scripts/ui/post_office_door.gd")
const CUE_NAME := &"InteractionAccent"

class Accent extends Control:
    var target: BaseButton
    var amount := 0.0
    var held := false
    var pointer_over := false
    var motion: Tween
    var moving_art: Control
    var art_home := Vector2.ZERO

    func bind(control: BaseButton) -> void:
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
        target.button_down.connect(_press.bind(true))
        target.button_up.connect(_press.bind(false))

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

    func _notification(what: int) -> void:
        if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_instance_valid(target):
            held = false
            pointer_over = false
            _refresh()

    func _refresh() -> void:
        if not is_inside_tree():return
        if motion and motion.is_valid():motion.kill()
        var aim := 0.0
        if not target.disabled and target.is_visible_in_tree():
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
        if amount < .01 or is_instance_valid(moving_art) or not is_instance_valid(target):return
        var button := target as Button
        if button == null or button.disabled or button.text.is_empty():return
        var extent := button.size.min(Vector2(192,126))
        if extent.x < 10.0 or extent.y < 8.0:return
        var center := Vector2(button.size.x*.5,(button.size.y+extent.y)*.5-4.0)
        var half_line := Vector2(minf(84.0,extent.x*.55)*.5,0)
        draw_line(center-half_line+Vector2.DOWN,center+half_line+Vector2.DOWN,Color(.24,.17,.13,.46*amount),3.8,true)
        draw_line(center-half_line,center+half_line,Color(1.0,.97,.87,.92*amount),2.0,true)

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
    var control := node as BaseButton
    if control == null or control is HandPaperButton or control.get_node_or_null(NodePath(CUE_NAME)) != null:return
    if control is WholeDoor or control.has_meta("owns_interaction_feedback") or str(control.name).begins_with("Map_"):return
    var surface:Node=control.get_parent()
    while surface!=null and surface!=get_parent():
        if surface.get_meta("owns_interaction_feedback",false):return
        surface=surface.get_parent()
    if control.mouse_filter == Control.MOUSE_FILTER_IGNORE or control.has_method("owns_interaction_feedback"):return
    if control is Button or control.has_meta("feedback_art"):
        Accent.new().bind(control)
