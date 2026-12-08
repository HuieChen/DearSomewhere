extends Control
## A small two-tone expression on the supplied cutout, never a repainted character.
var portrait: TextureRect
var chibi := false
var active := false
var amount := 0.0
var time := 0.0

static func set_drooling(figure: TextureRect, value: bool, small := false) -> void:
	if not is_instance_valid(figure): return
	var expression = figure.get_node_or_null("NewCardExpression")
	if expression == null:
		expression = load("res://scripts/rebuild/chef_expression.gd").new()
		expression.name = "NewCardExpression"
		expression.portrait = figure
		expression.chibi = small
		figure.add_child(expression)
	expression.active = value

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	amount = move_toward(amount, 1.0 if active else 0.0, delta * 6.0)
	time += delta
	visible = amount > .001
	if visible: queue_redraw()

func _draw() -> void:
	if not is_instance_valid(portrait) or portrait.texture == null: return
	var original := portrait.texture.get_size()
	var fit := minf(portrait.size.x / original.x, portrait.size.y / original.y)
	var offset := (portrait.size - original * fit) * .5
	# Mouth corners measured on the two original cropped PNGs.
	var mouth := Vector2(217, 326) if chibi else Vector2(290, 239)
	var width := 12.5 if chibi else 9.0
	var length := (27.0 if chibi else 22.0) * amount
	var sway := sin(time * 2.1) * 1.2 * amount
	draw_set_transform(offset + mouth * fit, 0.0, Vector2.ONE * fit)
	var line := PackedVector2Array([Vector2(-width*.45,-1),Vector2(width*.36,0),
		Vector2(width*.28,length*.50),Vector2(sway+width*.51,length*.78),
		Vector2(sway+width*.34,length),Vector2(sway-width*.32,length+1),
		Vector2(sway-width*.50,length*.82),Vector2(-width*.31,length*.52)])
	# The same blue-white pair already used by the chef's hat; no black outline.
	draw_colored_polygon(line, Color("aec9d2", amount))
	draw_circle(Vector2(sway,length*.85),width*.50,Color("aec9d2",amount),true,-1,true)
	draw_line(Vector2(-width*.14,2),Vector2(-width*.14,length*.36),Color("e5f0ee",amount),1.7,true)
	draw_circle(Vector2(sway-width*.12,length*.79),width*.12,Color("e5f0ee",amount),true,-1,true)

