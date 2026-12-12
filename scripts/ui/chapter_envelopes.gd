extends Control

signal chapter_requested(day:int)
signal legacy_requested
signal closed
signal paper_sound(cue:String)

const UI = preload("res://scripts/ui/paper_ui.gd")
const ART = preload("res://assets/authoring/chapter_select/envelopes.png")
const GRADE = preload("res://scripts/ui/chapter_envelopes.gdshader")
const SIZE := Vector2(1920,1080)
const SEALS := [Vector2(316,448),Vector2(600,760),Vector2(977,422),Vector2(1386,749),Vector2(1585,432)]
# The original lettering's centre and angle on each painted flap.
const INK_POSES := [
	Vector3(294, 371, -15), Vector3(611, 677, 8), Vector3(975, 333, 4),
	Vector3(1375, 672, -8), Vector3(1602, 355, 15),
]
# Traced in the painting's coordinates. The two lower envelopes sit on top.
const OUTLINES := [
	[Vector2(25,324),Vector2(491,185),Vector2(509,193),Vector2(602,530),Vector2(585,552),Vector2(147,683),Vector2(128,679)],
	[Vector2(374,556),Vector2(389,536),Vector2(854,596),Vector2(869,633),Vector2(810,970),Vector2(790,973),Vector2(336,900)],
	[Vector2(713,226),Vector2(728,204),Vector2(1207,214),Vector2(1223,230),Vector2(1215,588),Vector2(1197,610),Vector2(747,614),Vector2(704,590)],
	[Vector2(1118,592),Vector2(1139,567),Vector2(1574,511),Vector2(1608,534),Vector2(1642,890),Vector2(1626,913),Vector2(1175,961),Vector2(1152,951)],
	[Vector2(1292,508),Vector2(1391,180),Vector2(1410,162),Vector2(1866,288),Vector2(1879,305),Vector2(1768,655),Vector2(1750,661),Vector2(1309,535)]]

class Envelope extends Button:
	var outline:PackedVector2Array
	func _has_point(point:Vector2)->bool:
		return Geometry2D.is_point_in_polygon(point,outline)

var surface:=ShaderMaterial.new()
var buttons:Dictionary={}
var caption:=Label.new()
var selected:=false
var ink_tween:Tween
var highlighted:=0
var language:String
var current_day:=0
var first_morning:=false

func configure(journey,locale:String,legacy:bool)->void:
	language=locale
	current_day=int(journey.state.get("day",0))
	first_morning=current_day!=1 and not journey._valid_chapter(1)
	name="ChapterEnvelopes"
	mouse_filter=Control.MOUSE_FILTER_STOP
	var art:=TextureRect.new()
	art.texture=ART
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_SCALE
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surface.shader=GRADE
	art.material=surface
	add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scale_to_board:Vector2=size/SIZE
	if locale == "zh":
		_localize_flap_ink(art, scale_to_board)
	var open_days:=PackedFloat32Array()
	for day in range(1,6):
		open_days.append(1.0 if journey.chapter_available(day) else 0.0)
	surface.set_shader_parameter("available",open_days)
	for day:int in [1,3,5,2,4]:
		var button:=Envelope.new()
		button.name="ChapterDay%d"%day
		var points:=PackedVector2Array()
		for pt:Vector2 in OUTLINES[day-1]:points.append(pt*scale_to_board)
		var box:=Rect2(points[0],Vector2.ZERO)
		for pt in points:box=box.expand(pt)
		for i in points.size():points[i]-=box.position
		button.outline=points
		button.position=box.position
		button.size=box.size
		button.disabled=open_days[day-1]==0.0
		button.focus_mode=Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
		button.mouse_default_cursor_shape=Control.CURSOR_ARROW if button.disabled else Control.CURSOR_POINTING_HAND
		button.accessibility_name=_day_label(day,button.disabled)
		for style:String in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
			button.add_theme_stylebox_override(style,StyleBoxEmpty.new())
		add_child(button)
		buttons[day]=button
		button.mouse_entered.connect(_highlight.bind(day))
		button.mouse_exited.connect(_restore_focus)
		button.focus_entered.connect(_highlight.bind(day))
		button.focus_exited.connect(_restore_focus.call_deferred)
		button.pressed.connect(_choose.bind(day))
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.name="ChapterStatus"
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption.position=Vector2(630,821)
	caption.size=Vector2(340,56)
	caption.add_theme_stylebox_override("normal",UI.label_stock(UI.STOCK_TINT,Vector2(18,6)))
	caption.add_theme_font_override("font",UI.ACTION_FONT)
	caption.add_theme_font_size_override("font_size",22)
	caption.add_theme_color_override("font_color",UI.ACTION_INK)
	add_child(caption)
	var close:=UI.paper_action(self,"×",Rect2(1500,26,62,56),request_close)
	close.name="CloseChapters"
	close.text="×"
	close.accessibility_name="返回封面" if locale=="zh" else "Back to title"
	close.tooltip_text=close.accessibility_name
	var order:Array[Control]=[]
	for day in range(1,6):
		if not buttons[day].disabled:order.append(buttons[day])
	if legacy:
		var old:=UI.paper_action(self,"继续旧旅程" if locale=="zh" else "Earlier save",Rect2(25,822,225,50),func():
			if not selected:
				selected=true
				legacy_requested.emit())
		old.name="LegacyJourney"
		order.append(old)
	order.append(close)
	for i in order.size():
		var next:=order[i].get_path_to(order[(i+1)%order.size()])
		var prior:=order[i].get_path_to(order[posmod(i-1,order.size())])
		order[i].focus_next=next
		order[i].focus_neighbor_right=next
		order[i].focus_neighbor_bottom=next
		order[i].focus_previous=prior
		order[i].focus_neighbor_left=prior
		order[i].focus_neighbor_top=prior
	modulate.a=0
	create_tween().tween_property(self,"modulate:a",1.0,.22)
	buttons[int(journey.state.get("day",1))].grab_focus()

func _localize_flap_ink(art: TextureRect, board_scale: Vector2) -> void:
	var font := load("res://assets/fonts/grandma_20261205/Xiaolai-Regular.ttf") as Font
	var poses := PackedVector3Array()
	for index in INK_POSES.size():
		var pose: Vector3 = INK_POSES[index]
		var angle := deg_to_rad(pose.z)
		poses.append(Vector3(pose.x, pose.y, angle))
		var ink := Label.new()
		ink.name = "ChapterFlapInk%d" % (index + 1)
		ink.text = "章节"
		ink.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ink.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ink.add_theme_font_override("font", font)
		ink.add_theme_font_size_override("font_size", roundi(44.0 * board_scale.y))
		ink.add_theme_color_override("font_color", Color("6c5537"))
		ink.size = Vector2(154, 55) * board_scale
		ink.pivot_offset = ink.size * 0.5
		ink.position = Vector2(pose.x, pose.y) * board_scale - ink.pivot_offset
		ink.rotation = angle
		art.add_child(ink)
	surface.set_shader_parameter("ink_poses", poses)
	surface.set_shader_parameter("paper_source", art.texture)
	surface.set_shader_parameter("localize_ink", true)

func _day_label(day:int,locked:bool)->String:
	var zh:=language=="zh"
	var action:="还没到这一天" if zh else "Not reached yet"
	if not locked:
		if day==1 and first_morning:action="从早晨开始" if zh else "Start the morning"
		elif day==current_day:action="继续上次进度" if zh else "Continue"
		else:action="读取存档" if zh else "Load save"
	return ("第 %d 天 · " % day if zh else "Day %d · " % day)+action

func _restore_focus()->void:
	if selected or not is_inside_tree():return
	var focused:=get_viewport().gui_get_focus_owner()
	for day:int in buttons:
		if buttons[day]==focused:
			_highlight(day)
			return
	highlighted=0
	if ink_tween:ink_tween.kill()
	caption.hide()
	caption.text=""
	surface.set_shader_parameter("lift",0.0)

func _highlight(day:int)->void:
	if selected:return
	caption.show()
	caption.text=buttons[day].accessibility_name
	if highlighted==day:return
	highlighted=day
	if ink_tween:ink_tween.kill()
	surface.set_shader_parameter("wax_center",SEALS[day-1])
	surface.set_shader_parameter("lift",0.0)
	if buttons[day].disabled:return
	paper_sound.emit("title_hover")
	ink_tween=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	ink_tween.tween_property(surface,"shader_parameter/lift",1.0,.14)

func _choose(day:int)->void:
	if selected or buttons[day].disabled:return
	_highlight(day)
	selected=true
	if ink_tween:ink_tween.kill()
	paper_sound.emit("letter_slide")
	ink_tween=create_tween().set_trans(Tween.TRANS_SINE)
	ink_tween.tween_property(surface,"shader_parameter/lift",-0.85,.09)
	ink_tween.tween_property(surface,"shader_parameter/lift",1.25,.13)
	ink_tween.tween_callback(func():chapter_requested.emit(day))

func unlock_input()->void:
	selected=false

func request_close()->void:
	if not selected:closed.emit()
