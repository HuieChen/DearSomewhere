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
    var pointer_focus := false
    var motion: Tween
    var destination := 0.0
    var moving_art: Control
    var art_home := Vector2.ZERO
    var surface_light := Rect2()
    var paper: StyleBoxTexture
    var paper_top := 0.0
    var paper_bottom := 0.0
    var local_hint := Vector2.ZERO

    func bind(control: Control, manager: Node) -> void:
        controller = manager
        target = control
        surface_light = control.get_meta("feedback_light", Rect2())
        name = CUE_NAME
        if control.has_meta("feedback_art"):moving_art = control.get_meta("feedback_art") as Control
        if moving_art != null:art_home = moving_art.position
        if not moving_art and not surface_light.has_area() and target is Button and not target.flat:
            var stock := target.get_theme_stylebox("hover")
            # The paper edge moves independently of the hit rectangle and
            # the label. Never edit another button's shared theme resource.
            if stock is StyleBoxTexture and stock.texture != null and not target.text.is_empty():
                paper = stock.duplicate()
                paper_top = paper.expand_margin_top
                paper_bottom = paper.expand_margin_bottom
                target.add_theme_stylebox_override("hover",paper)
        mouse_filter = MOUSE_FILTER_IGNORE
        focus_mode = FOCUS_NONE
        z_index = 3
        target.add_child(self)
        target.mouse_entered.connect(_hover.bind(true))
        target.mouse_exited.connect(_hover.bind(false))
        target.focus_entered.connect(_refresh)
        target.focus_exited.connect(_forget_pointer_focus)
        target.visibility_changed.connect(_visibility)
        target.gui_input.connect(_input_on_target)
        if target is BaseButton:
            target.button_down.connect(_press.bind(true))
            target.button_up.connect(_press.bind(false))

    func _enabled() -> bool:
        return not target is BaseButton or not target.disabled

    func _hover(over: bool) -> void:
        pointer_over = over
        if over:local_hint = target.get_local_mouse_position()
        _refresh()

    func _press(down: bool) -> void:
        held = down
        _refresh()

    func _forget_pointer_focus() -> void:
        pointer_focus = false
        _refresh()

    func _clear_touch() -> void:
        held = false
        pointer_over = false
        pointer_focus = true
        if motion and motion.is_valid():motion.kill()
        destination = 0.0
        _ink(0.0)

    func _visibility() -> void:
        if not target.is_visible_in_tree():
            _clear_touch()
        else:
            _forget_pointer_focus()

    func _input_on_target(event: InputEvent) -> void:
        if event is InputEventMouseMotion and pointer_over and not paper and not moving_art and not surface_light.has_area() and (target.size.x>210 or target.size.y>146):
            local_hint = event.position
            queue_redraw()
        if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
            if event.canceled:
                _clear_touch()
                return
            if event.pressed:pointer_focus = true
            if not target is BaseButton:_press(event.pressed)
        elif event is InputEventMouseMotion and held and pointer_focus:
            # A button continues receiving motions after a drag leaves it.
            var inside := Rect2(Vector2.ZERO,target.size).has_point(event.position)
            if pointer_over != inside:_hover(inside)

    func _notification(what: int) -> void:
        if not is_instance_valid(target):return
        if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:_clear_touch()
        elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN and controller.keyboard_navigation:
            _forget_pointer_focus()

    func _refresh() -> void:
        if not is_inside_tree():return
        var aim := 0.0
        if _enabled() and target.is_visible_in_tree():
            if held and (pointer_over or not pointer_focus):aim = .62
            elif pointer_over or (target.has_focus() and not pointer_focus):aim = 1.0
        # Focus and hover often arrive as a pair. Keep the original easing
        # instead of repeatedly restarting it while the pointer is moving.
        queue_redraw()
        if motion and motion.is_valid():
            if destination == aim:return
            motion.kill()
        destination = aim
        if is_equal_approx(aim,amount):
            if is_instance_valid(moving_art):_ink(aim)
            return
        motion = create_tween()
        motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        motion.tween_method(_ink,amount,aim,.075 if held else .14)

    func _ink(value: float) -> void:
        amount = value
        if paper and is_instance_valid(target) and target.get_theme_stylebox("hover")==paper:
            var lift := minf(4.0,target.size.y*.09)*amount
            paper.expand_margin_top = paper_top+lift
            paper.expand_margin_bottom = paper_bottom-lift
        if is_instance_valid(moving_art):
            moving_art.position = art_home+Vector2.DOWN*amount*(3.0 if held else -6.0)
        queue_redraw()

    func _draw() -> void:
        if amount < .01 or is_instance_valid(moving_art) or not is_instance_valid(target) or not _enabled():return
        if surface_light.has_area():
            controller.draw_local_light(self,surface_light.intersection(Rect2(Vector2.ZERO,target.size)),amount*(.85 if held else 1.0),held)
            return
        # Painted hotspots without a detachable drawing used to respond to
        # keyboard focus only. Light just the point of contact on large art.
        if pointer_over and not paper and target is BaseButton:
            var area := Rect2(Vector2.ZERO,target.size)
            if area.size.x<8.0 or area.size.y<8.0:return
            var brush := area.size.min(Vector2(118,84))
            var at := area.get_center()
            if area.size.x>210 or area.size.y>146:
                at = local_hint.clamp(brush*.5,area.size-brush*.5)
            controller.draw_local_light(self,Rect2(at-brush*.5,brush),amount*(.74 if held else .68),held)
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
        if accent is Accent:
            accent.pointer_focus = not active
            accent._refresh()
            accent.queue_redraw()

func _ready() -> void:
    get_tree().node_added.connect(_consider_later)
    _existing(get_parent())

func _existing(parent: Node) -> void:
    for child in parent.get_children():
        _consider(child)
        _existing(child)

func _consider_later(node: Node) -> void:
    # A caption or still image cannot own an accent. Buttons can still be
    # configured after add_child, so defer the actual binding as before.
    if node is Control and (node is BaseButton or node.has_meta("feedback_art") or node.has_meta("feedback_light") or node.has_method("interaction_feedback_rect")):
        _consider_id.call_deferred(node.get_instance_id())

func _consider_id(id: int) -> void:
    var node := instance_from_id(id) as Node
    if is_instance_valid(node) and node.is_inside_tree():_consider(node)

func _consider(node: Node) -> void:
    if not is_instance_valid(node) or not get_parent().is_ancestor_of(node):return
    var control := node as Control
    # Include the handmade hit targets, not just PaperUI's factory buttons.
    # A contact belongs to an activated control, never hover or a cancelled drag.
    if control is BaseButton and not control.has_meta("paper_button_sound") and not control.has_meta("silent_control") and control.get_viewport()==get_viewport():
        var mixer:Variant=get_parent().get("sound")
        if is_instance_valid(mixer) and mixer.has_method("contact_button"):
            var action:Callable=mixer.contact_button.bind(control)
            if not control.pressed.is_connected(action):control.pressed.connect(action)
    if control == null or control is HandPaperButton or control is BagObjectButton or control.get_node_or_null(NodePath(CUE_NAME)) != null:return
    if control.mouse_filter == Control.MOUSE_FILTER_IGNORE or control.has_method("owns_interaction_feedback"):return
    if control.has_meta("owns_interaction_feedback") or str(control.name).begins_with("Map_"):return
    var surface:Node=control.get_parent()
    while surface!=null and surface!=get_parent():
        if surface.get_meta("owns_interaction_feedback",false):return
        surface=surface.get_parent()
    if control is BaseButton or control.has_meta("feedback_art") or control.has_meta("feedback_light") or control.has_method("interaction_feedback_rect"):
        Accent.new().bind(control,self)
