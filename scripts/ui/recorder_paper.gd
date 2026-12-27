extends Control
## One page from Anne's notebook, whether the recorder is live or playing a take.
const Paper=preload("res://scripts/ui/paper_ui.gd")
const Tool=preload("res://scripts/ui/field_tool_ui.gd")
const NOTE=preload("res://assets/authoring/grandma_journal_20261205/accent_p12.png")
const POST=preload("res://assets/authoring/grandma_journal_20261205/accent_p01.png")
const CLIP=preload("res://assets/authoring/grandma_journal_20261205/accent_p08.png")
const STAMP=preload("res://assets/authoring/grandma_journal_20261205/accent_p02.png")
const INK:=Color("453745")
const RUST:=Color("a44839")
const TEAL:=Color("315956")
const FAINT:=Color("895d4e85")
const TRACE:=Rect2(648,101,288,30)
const SAMPLES:=61

var playback_only:=false
var trace:=PackedVector2Array()

func _draw()->void:
	var sheet:=Rect2(Vector2.ZERO,size)
	draw_texture_rect(NOTE,Rect2(Vector2(2,5),size),false,Color("462b3159"))
	draw_texture_rect(NOTE,sheet,false)
	draw_texture_rect_region(POST,Rect2(26,22,104,76),Rect2(252,19,98,66))
	if not playback_only:
		draw_line(Vector2(446,21),Vector2(446,107),Color("a867597e"),1.5,true)
		draw_circle(Vector2(504,56),36,Color("a85548"),false,1.6,true)

func setup(d)->void:
	name="RecorderDock"
	playback_only=d.library_only
	mouse_filter=MOUSE_FILTER_IGNORE
	Paper.place(self,d._page,Rect2(506,32,463 if playback_only else 571,138))

static func controls(d)->void:
	for glyph:Label in [d.mode_label,d.clock_label,d.record_hint]:
		glyph.add_theme_color_override("font_color",INK)
		glyph.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
	var button:Button=d.record_button
	for state in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
		var plate:=StyleBoxFlat.new()
		plate.bg_color=Color("bd5b43") if state in ["hover","focus"] else Color("a44037")
		if state in ["pressed","hover_pressed"]:plate.bg_color=Color("823a32")
		if state=="disabled":plate.bg_color=Color("9d8c75")
		plate.set_corner_radius_all(34)
		plate.set_expand_margin_all(-11)
		if state=="focus":
			plate.bg_color=Color.TRANSPARENT
			plate.set_border_width_all(2)
			plate.border_color=Color("f5cf97")
		button.add_theme_stylebox_override(state,plate)
	for b:Button in [d.play_button,d.library_button]:
		Tool.bare(b)
		b.draw.connect(_index.bind(b,d))
	d.library.get_parent().visibility_changed.connect(d.library_button.queue_redraw)
	var page:Control=d.library.get_parent()
	page.get_node("PaintedStock").self_modulate=Color("fff5de")
	var heading:=Control.new()
	heading.name="FieldNotes"
	heading.mouse_filter=MOUSE_FILTER_IGNORE
	Paper.place(heading,page,Rect2(Vector2.ZERO,page.size))
	page.move_child(heading,1)
	heading.draw.connect(_page.bind(heading,d.t("街声","Field notes")))
	var inset:=StyleBoxEmpty.new()
	inset.content_margin_left=8
	inset.content_margin_right=6
	d.library.add_theme_stylebox_override("panel",inset)
	d.library.add_theme_constant_override("v_separation",16)
	d.library.add_theme_color_override("font_color",TEAL)
	d.library.add_theme_color_override("font_selected_color",INK)
	var tag:=StyleBoxFlat.new()
	tag.bg_color=Color("b9c6a58f")
	tag.border_color=TEAL
	tag.border_width_left=3
	tag.expand_margin_left=7
	tag.set_corner_radius_all(2)
	for key in ["selected","selected_focus"]:
		d.library.add_theme_stylebox_override(key,tag)
	d.library.add_theme_stylebox_override("focus",Paper.ink_focus(Color("74584c0a")))

# The sheet ends just after the last entry. Longer lists scroll inside the
# same maximum height, keeping the name, hints and close controls reachable.
static func fit_list(d)->void:
	var page:Control=d.library.get_parent()
	var head:Control=page.get_node("FieldNotes")
	var h:=clampi(48*d.library.item_count+8,96,344)
	d.library.size.y=h
	d.empty_library.position.y=66+(h-60)*.5
	d.title_edit.position.y=84+h
	d.visual_hint.position.y=144+h
	head.size.y=h+84
	page.size.y=h+(206 if d.visual_hint.visible else 156)
	head.queue_redraw()

static func _page(c:Control,title:String)->void:
	c.draw_texture_rect_region(CLIP,Rect2(25,-9,201,47),Rect2(120,27,181,44))
	c.draw_string(Tool.FONT,Vector2(79,24),title,HORIZONTAL_ALIGNMENT_LEFT,-1,22,INK)
	c.draw_texture_rect_region(STAMP,Rect2(394,4,79,49),Rect2(301,37,84,59),Color(TEAL,.75))
	c.draw_line(Vector2(35,47),Vector2(477,47),Color("985247a1"),1.6,true)
	c.draw_line(Vector2(35,51),Vector2(477,51),Color("98524769"),1,true)
	c.draw_line(Vector2(35,c.size.y-7),Vector2(477,c.size.y-7),Color("98524782"),1.4,true)
	c.draw_line(Vector2(23,65),Vector2(23,c.size.y-19),Color("bb756452"),1.4,true)

static func _index(b:Button,d)->void:
	var list_mode:bool=b==d.library_button
	var active:bool=d.library.get_parent().visible if list_mode else d.playback.playing or d._replay_preparing
	var over:=b.has_focus() or b.is_hovered()
	var w:=b.size.x
	var ink:Color=Color("846e60") if b.disabled else (RUST if active else TEAL)
	var p:=PackedVector2Array([Vector2(0,1),Vector2(w-8,0),Vector2(w,8),Vector2(w,38),Vector2(0,38)])
	b.draw_set_transform(Vector2(1,3))
	b.draw_colored_polygon(p,Color("462b3145"))
	b.draw_set_transform(Vector2.ZERO)
	var uv:=PackedVector2Array()
	for point in p:uv.append((Vector2(762,518)+point*1.37)/Paper.NOTEBOOK_PAPER.get_size())
	b.draw_polygon(p,PackedColorArray([Color("ffe1a8") if active or over else Color("fff9eb")]),uv,Paper.NOTEBOOK_PAPER)
	b.draw_rect(Rect2(0,1,5,37),ink)
	b.draw_line(Vector2(44,5),Vector2(44,34),Color(ink,.38),1.3,true)
	if list_mode:
		for i in 3:b.draw_line(Vector2(15,12+7*i),Vector2(34-3*i,12+7*i),ink,2.4,true)
	elif active:b.draw_rect(Rect2(17,12,14,14),ink)
	else:b.draw_colored_polygon(PackedVector2Array([Vector2(18,9),Vector2(34,19),Vector2(18,29)]),ink)
	Tool.type_line(b,46,19,w-52,21,ink)
	if over and not b.disabled:b.draw_line(Vector2(8,37),Vector2(w-2,37),ink,2,true)

# Downsample once per playback, retaining the loudest sound under each nib
# width. A short take can have fewer 40 ms envelopes than points on paper.
func prepare(bins:PackedVector2Array,gain:float)->void:
	trace.clear()
	if bins.is_empty():return
	var volume:=db_to_linear(gain)
	for i in SAMPLES:
		var peak:=0.0
		for j in range(i*bins.size()/SAMPLES,ceili((i+1)*bins.size()/float(SAMPLES))):
			peak=maxf(peak,bins[j].length())
		var amplitude:=clampf((linear_to_db(maxf(peak*volume,.00001))+48.0)/45.0,0,1)
		trace.append(_point(i/float(SAMPLES-1),amplitude*amplitude))

static func _point(at:float,amplitude:float)->Vector2:
	return TRACE.position+Vector2(TRACE.size.x*at,TRACE.size.y*.5*(1.0-amplitude))

static func _stroke(c:Control,tip:Vector2,tint:Color)->void:
	var axis:=TRACE.get_center().y
	var height:=maxf(.85,axis-tip.y)
	c.draw_line(Vector2(tip.x,axis-height),Vector2(tip.x,axis+height),tint,2.7,true)

func feedback(c:Control,d)->void:
	var red:bool=d.recording
	c.draw_circle(Vector2(653,84),3.5,RUST if red else TEAL,true,-1,true)
	for channel in 2:
		var level:=clampf((linear_to_db(maxf(d.levels[channel],.00001))+60.0)/60.0,0.0,1.0)
		var start:=Vector2(851,79+channel*9)
		c.draw_line(start,start+Vector2(85,0),Color("85674e52"),1.5,true)
		if level>0:c.draw_line(start,start+Vector2(85*level,0),RUST if red else TEAL,3,true)
	if d.playback.playing and not trace.is_empty():
		var progress:=clampf(d._replay_seconds()/maxf(.001,d.playback.stream.get_length()),0,1)
		var at:=TRACE.position.x+TRACE.size.x*progress
		for tip in trace:
			_stroke(c,tip,TEAL if tip.x<=at else FAINT)
		c.draw_line(Vector2(at,101),Vector2(at,132),RUST,2,true)
		c.draw_circle(Vector2(at,102),3,RUST,true,-1,true)
	else:
		var history:Array=d._wave_history
		for i in history.size():
			var tip:=_point(1.0-(history.size()-1-i)/54.0,history[i])
			_stroke(c,tip,RUST if red else TEAL)
