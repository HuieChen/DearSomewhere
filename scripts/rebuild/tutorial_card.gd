class_name TutorialCard
extends Control

const UI=preload("res://scripts/ui/paper_ui.gd")
const CARD_SIZE := Vector2(560, 144)
const DETAILS_WIDTH := 378.0
const DETAILS_WIDTH_WITHOUT_HINT := 532.0
const PAPER_COLOR := Color("f1ece5")
const INSET_COLOR := Color("e4d1b6")
const TEXT_COLOR := Color("46372b")

var _details: Panel
var _shortcut: Panel
var _step:Label
var _title:Label
var _body:Label
var _hint:Label

func _ready()->void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mount_panel(self, Rect2(Vector2.ZERO, CARD_SIZE), PAPER_COLOR, 20)
	_details = _mount_panel(self, Rect2(14, 13, DETAILS_WIDTH, 118), INSET_COLOR, 12)
	_shortcut = _mount_panel(self, Rect2(409, 13, 137, 118), INSET_COLOR, 12)
	_step = UI.label(_details, "", Rect2(15, 8, 348, 20), 15, Color("6c5340"))
	_title = UI.label(_details, "", Rect2(15, 29, 348, 29), 24, TEXT_COLOR)
	_body = UI.label(_details, "", Rect2(15, 59, 348, 54), 17, TEXT_COLOR)
	_hint = UI.label(_shortcut, "", Rect2(10, 8, 117, 102), 17, TEXT_COLOR)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func _mount_panel(parent: Control, rect: Rect2, color: Color, radius: int) -> Panel:
	var panel := Panel.new()
	var surface := StyleBoxFlat.new()
	surface.bg_color = color
	surface.set_corner_radius_all(radius)
	panel.add_theme_stylebox_override("panel", surface)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(panel, parent, rect)
	return panel

func configure(step:String,title:String,body:String,hint:String)->void:
	if _step==null:return
	_step.text=step
	_title.text=title
	_body.text=body
	_hint.text=hint
	_shortcut.visible = not hint.is_empty()
	_details.size.x = DETAILS_WIDTH if _shortcut.visible else DETAILS_WIDTH_WITHOUT_HINT
	for label: Label in [_step, _title, _body]:
		label.size.x = _details.size.x - 30.0
