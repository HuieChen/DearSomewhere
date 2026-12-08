extends Node
## Gives scene hotspots and paper controls the same hover, focus and press accents.
const HandPaperButton := preload("res://scripts/ui/hand_paper_button.gd")
const BagObjectButton := preload("res://scripts/ui/bag_object_item.gd")
const CUE_NAME := &"InteractionAccent"

class Accent extends Control:
    var controller: Node
    var target: Control
    var amount := 0.0
    var held := false
    var pointer_over := false
    var motion: Tween
    var moving_art: Control
    var art_home := Vector2.ZERO
    var surface_light := Rect2()

    func bind(control: Control, manager: Node) -> void:
        controller = manager
        target = control
        surface_light = control.get_meta("feedback_light", Rect2())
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
        if surface_light.has_area():
            controller.draw_local_light(self,surface_light.intersection(Rect2(Vector2.ZERO,target.size)),amount*(.85 if held else 1.0),held)
            return
        # Keep keyboard-only hotspots visible when navigating without a pointer.
        if not target.has_focus(true) or not controller.get("keyboard_navigation"):return
        var bounds := Rect2(Vector2.ZERO,target.size)
        if bounds.size.x<10 or bounds.size.y<8:return
        if target is Button and not target.get_theme_stylebox("focus") is StyleBoxEmpty:return
        var wash:=StyleBoxFlat.new()
        wash.bg_color=Color(1.0,.94,.80,amount*.18)
        wash.set_corner_radius_all(8)
        draw_style_box(wash,bounds.grow(-3.0))

var keyboard_navigation := false
static var _light: GradientTexture2D

static func draw_local_light(canvas:CanvasItem,bounds:Rect2,strength:float,pressed:bool=false)->void:
    if not bounds.has_area():return
    if _light == null:
        var gradient := Gradient.new()
        gradient.offsets = PackedFloat32Array([0.0,.42,.76,1.0])
        gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,.65), Color(1,1,1,.16), Color(1,1,1,0)])
        _light = GradientTexture2D.new()
        _light.gradient = gradient
        _light.fill = GradientTexture2D.FILL_RADIAL
        _light.fill_from = Vector2(.5,.5)
        _light.fill_to = Vector2(1.0,.5)
    var tint := Color(.35,.23,.16,.37*strength) if pressed else Color(1.0,.86,.58,.38*strength)
    canvas.draw_texture_rect(_light,bounds,false,tint)

func _input(event: InputEvent) -> void:
    var active := keyboard_navigation
    if event is InputEventKey or event is InputEventJoypadButton:
        if event.pressed:active = true
    elif event is InputEventJoypadMotion:
        if absf(event.axis_value) > .5:active = true
    elif event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch:
        active = false
    if active == keyboard_navigation:return
    keyboard_navigation = active
    var focused := get_viewport().gui_get_focus_owner()
    if focused:
        var accent := focused.get_node_or_null(NodePath(CUE_NAME)) as Control
        if accent:accent.queue_redraw()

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
    if control == null or control is HandPaperButton or control is BagObjectButton or control.get_node_or_null(NodePath(CUE_NAME)) != null:return
    if control.has_meta("owns_interaction_feedback") or str(control.name).begins_with("Map_"):return
    var surface:Node=control.get_parent()
    while surface!=null and surface!=get_parent():
        if surface.get_meta("owns_interaction_feedback",false):return
        surface=surface.get_parent()
    if control.mouse_filter == Control.MOUSE_FILTER_IGNORE or control.has_method("owns_interaction_feedback"):return
    if control is Button or control.has_meta("feedback_art") or control.has_method("interaction_feedback_rect"):
        Accent.new().bind(control,self)
