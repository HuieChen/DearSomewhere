class_name TutorialCard
extends Control

const UI=preload("res://scripts/ui/paper_ui.gd")
const CARD_SIZE := Vector2(424, 122)
const INK := Color("483b30")
const SECONDARY_INK := Color("795e43")

var _step:Label
var _title:Label
var _body:Label
var _hint:Label
var _paper:Control

func _ready()->void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper = UI.stationery(self, Rect2(Vector2.ZERO, CARD_SIZE))
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.get_node("PaperStock").set_anchor_and_offset(SIDE_BOTTOM, 1.0, 0.0)
	_paper.get_node("PaperGrain").set_anchor_and_offset(SIDE_BOTTOM, 1.0, -23.0)
	_step = _line(_paper, Rect2(21, 12, 252, 23), 15, SECONDARY_INK)
	_hint = _line(_paper, Rect2(278, 12, 125, 23), 15, SECONDARY_INK)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title = _line(_paper, Rect2(21, 34, 382, 30), 24, INK)
	_body = UI.label(_paper, "", Rect2(21, 64, 382, 1), 18, INK)
	_body.minimum_size_changed.connect(_fit_body)

func _fit_body()->void:
	var height := _body.get_combined_minimum_size().y
	_body.size.y = height
	size.y = maxf(CARD_SIZE.y, _body.position.y+height+16.0)
	_paper.size.y = size.y

func _line(parent: Control, rect: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	UI.place(label, parent, rect)
	return label

func configure(step:String,title:String,body:String,hint:String)->void:
	if _step==null:return
	_step.text=step
	_title.text=title
	_body.text=body
	_hint.text=hint
	_hint.visible = not hint.is_empty()
