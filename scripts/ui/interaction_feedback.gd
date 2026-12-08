extends Node
## Gives scene hotspots and paper controls the same hover, focus and press accents.
const HandPaperButton := preload("res://scripts/ui/hand_paper_button.gd")
const WholeDoor := preload("res://scripts/ui/post_office_door.gd")
const BagObjectButton := preload("res://scripts/ui/bag_object_item.gd")
const CUE_NAME := &"InteractionAccent"

# Only objects that declare a spot on their artwork get a feedback light.
# Coordinates are relative to the hit surface to follow resizing and rotation.
static func mark_light(button:BaseButton, anchor:Vector2, at_rest:bool, available:Callable=Callable(), partners:Array[BaseButton]=[])->void:
    button.set_meta("interaction_light",{"anchor":anchor,"at_rest":at_rest,"available":available,"partners":partners})

# A material point on a moving piece of art, in that piece's local coordinates.
static func mark_on_art(button:BaseButton, art:Control, point:Vector2, at_rest:bool, available:Callable=Callable())->void:
    mark_light(button,Vector2.ZERO,at_rest,available)
    var options:Dictionary=button.get_meta("interaction_light")
    options.art=art
    options.point=point

class Light extends Control:
    var artwork:Control
    var artwork_point:=Vector2.ZERO
    var target:BaseButton
    var manager:Node
    var at_rest:bool
    var available:Callable
    var partners:Array[BaseButton]
    var strength:=0.0
    var pressed:=false
    var phase:=0.0
    static var halo:GradientTexture2D

    func bind(button:BaseButton, owner_node:Node, options:Dictionary)->void:
        name="InteractionLight"
        target=button
        artwork=options.get("art") as Control
        artwork_point=options.get("point",Vector2.ZERO)
        manager=owner_node
        at_rest=options.at_rest
        available=options.available
        partners=options.partners
        mouse_filter=MOUSE_FILTER_IGNORE
        focus_mode=FOCUS_NONE
        z_index=4
        if halo==null:
            var gradient:=Gradient.new()
            gradient.offsets=PackedFloat32Array([0.0,.28,.64,1.0])
            gradient.colors=PackedColorArray([Color("ffe5a9e8"),Color("ffc369bd"),Color("f6ac463c"),Color("f6ac4600")])
            halo=GradientTexture2D.new()
            halo.gradient=gradient
            halo.width=64
            halo.height=64
            halo.fill=GradientTexture2D.FILL_RADIAL
            halo.fill_from=Vector2(.5,.5)
            halo.fill_to=Vector2(1,.5)
        target.add_child(self)
        set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
        anchor_left=options.anchor.x
        anchor_right=anchor_left
        anchor_top=options.anchor.y
        anchor_bottom=anchor_top
        offset_left=0
        offset_top=0
        offset_right=0
        offset_bottom=0
        _process(0.0)

    func _process(delta:float)->void:
        var game:Node=manager.get_parent()
        var modal:Node=game.get("modal")
        var usable:bool=target.is_visible_in_tree() and not target.disabled and not game.get("busy")
        usable=usable and (modal==null or modal.is_ancestor_of(self)) and (not available.is_valid() or available.call())
        var hovered:=target.is_hovered() or (target.has_focus() and bool(manager.get("keyboard_navigation")))
        for partner:BaseButton in partners:
            if is_instance_valid(partner) and partner.is_visible_in_tree():
                hovered=hovered or partner.is_hovered() or (partner.has_focus() and bool(manager.get("keyboard_navigation")))
        pressed=target.get_draw_mode() in [BaseButton.DRAW_PRESSED,BaseButton.DRAW_HOVER_PRESSED]
        var show_light:bool=usable and (at_rest or hovered or pressed)
        if not show_light:
            hide()
            strength=0.0
            return
        if is_instance_valid(artwork):
            position=target.get_global_transform().affine_inverse()*artwork.get_global_transform()*artwork_point
        show()
        phase=fmod(phase+delta*TAU/3.0,TAU)
        var aim:=1.0 if hovered or pressed else .57+.09*sin(phase)
        strength=move_toward(strength,aim,delta*7.0)
        queue_redraw()

    func _draw()->void:
        if strength<=0:return
        var radius:=(12.0+10.0*strength)*(.76 if pressed else 1.0)
        draw_texture_rect(halo,Rect2(-Vector2.ONE*radius,Vector2.ONE*radius*2),false,Color(1,1,1,strength))
        var core:=2.6+strength*2.0
        draw_circle(Vector2.ZERO,core+1.25,Color("8b592e"),true,-1,true)
        draw_circle(Vector2.ZERO,core,Color("fff3c9"),true,-1,true)
        if strength>.78:
            draw_arc(Vector2.ZERO,core+3.6,0,TAU,24,Color(1,.91,.65,(strength-.78)*3),1.25,true)

class Accent extends Control:
    var controller: Node
    var target: Control
    var amount := 0.0
    var held := false
    var pointer_over := false
    var motion: Tween
    var moving_art: Control
    var art_home := Vector2.ZERO

    func bind(control: Control, manager: Node) -> void:
        controller = manager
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
        # Keep keyboard-only hotspots visible when navigating without a pointer.
        if not target.has_focus(true) or not controller.get("keyboard_navigation"):return
        var bounds := Rect2(Vector2.ZERO,target.size)
        if bounds.size.x<10 or bounds.size.y<8:return
        var ink := Color("5e493b")
        var paper := Color("faf0d5")
        ink.a = amount*.9
        paper.a = amount*.9
        var width := minf(bounds.size.x*.6,46.0)
        if target is Button and not target.text.is_empty():
            var font := target.get_theme_font("font")
            width = minf(bounds.size.x-8,font.get_string_size(target.text,HORIZONTAL_ALIGNMENT_LEFT,-1,target.get_theme_font_size("font_size")).x)
        var middle := Vector2(bounds.get_center().x,bounds.end.y-4)
        var half_line := Vector2(width*.5,0)
        draw_line(middle-half_line+Vector2.DOWN,middle+half_line+Vector2.DOWN,paper,2.8,true)
        draw_line(middle-half_line,middle+half_line,ink,1.7,true)

var keyboard_navigation := false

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
    if control is BaseButton and control.has_meta("interaction_light") and not control.has_node("InteractionLight"):
        Light.new().bind(control,self,control.get_meta("interaction_light"))
    if control == null or control is HandPaperButton or control is BagObjectButton or control.get_node_or_null(NodePath(CUE_NAME)) != null:return
    if control is WholeDoor or control.has_meta("owns_interaction_feedback") or str(control.name).begins_with("Map_"):return
    var surface:Node=control.get_parent()
    while surface!=null and surface!=get_parent():
        if surface.get_meta("owns_interaction_feedback",false):return
        surface=surface.get_parent()
    if control.mouse_filter == Control.MOUSE_FILTER_IGNORE or control.has_method("owns_interaction_feedback"):return
    if control is Button or control.has_meta("feedback_art") or control.has_method("interaction_feedback_rect"):
        Accent.new().bind(control,self)
