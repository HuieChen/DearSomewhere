extends Node2D

const L=preload("localization.gd")
const PaperArt=preload("paper_art.gd")
const Piece=preload("collage_piece.gd")
const LetterPaper=preload("letter_paper.gd")
const Paint=preload("pigment_brush.gd")
const DeskDrawers=preload("desk_drawers.gd")
const Desk=preload("res://modules/letter_office/desk_view.gd")
const Composer=preload("res://extensions/collage_letter/scripts/v3/composer.gd")
const InkOverlay=preload("work_overlay.gd")
const LETTER=Rect2(543,306,354,500)
const MAX_CACHED_MATERIALS=96
const MATERIAL_TYPES = {"图案":"decoration","纸张":"paper","文字":"print","票据":"ticket","乐谱":"score","画作":"art","广告":"advert","照片":"photo","字母":"letter"}
var desk
var paint
var tools_open:=false
var drawer_group:="票据"
var drawer_page:=0
var source_preview_id: int=-1
var source_overrides: Dictionary={}
var conversation_open:=false
var selected: Node2D
var dragging := false
var drag_offset := Vector2.ZERO
var start := Vector2.ZERO
var path := PackedVector2Array()
var cutting_source := -1
var secondary := 1
var last_sound := Vector2.ZERO
var tape_start := Vector2.ZERO
var tape_drawing := false
var glue_drawing:=false
var glue_last:=Vector2.ZERO
var glue_piece:Node2D
var glue_tip:=Vector2.ZERO
var wet_time:=0.0
var cutouts:Dictionary={}
var leaf_cache:Dictionary={}
var textures: Array[Texture2D] = []
var sources:Array[Rect2]=[]
var stage := "WORKBENCH"
var tool := "move"
var materials: Array = []
var source_materials: Array = []
var texture_cache: Dictionary = {}
var texture_viewports: Dictionary = {}
var texture_use_order: Array[String] = []
var primary := 0
var album_source := 4
var photo_source:=620
var tape_style:=0
var doodle_drawing:=false
var doodle_path:=PackedVector2Array()
var pen_color:=Color("40566b")
var pen_width:=3.0
var busy := false
var dock_open := false
var help_open := false
var ready_done := false
var letter_paper_style:=1
var pieces_root: Node2D
var shelf_open:=true
var office
var audio
var font:Font
var ink_view:SubViewport
var underlay
var dirty_ink:=false
var updating:=false

func _ready()->void:
	L.initialize()
	L.language=office.Text.locale
	audio=office.audio
	font=office.FONT
	paint=Paint.new(self)
	source_materials=JSON.parse_string(FileAccess.get_file_as_string("res://modules/letter_office/studio/assets/materials.json"))
	textures.resize(source_materials.size())
	for raw in source_materials:
		materials.append(L.material(raw,L.language))
		sources.append(Rect2())
	ink_view=SubViewport.new()
	ink_view.size=Vector2i(LETTER.size)
	ink_view.transparent_bg=true
	ink_view.disable_3d=true
	ink_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(ink_view)
	ink_view.canvas_transform=Transform2D(0,-LETTER.position)
	pieces_root=Node2D.new()
	ink_view.add_child(pieces_root)
	underlay=Composer.new()
	underlay.read_only=true
	underlay.typed_body=office.composer.typed_body
	underlay.typed_styles=office.composer.typed_styles
	underlay.paper_style=office.composer.paper_style
	underlay.custom_stock=office.composer.custom_stock
	letter_paper_style=office.composer.custom_stock if office.composer.custom_stock>=0 else office.composer.paper_style
	underlay.scale=LETTER.size/Composer.PAGE.size
	underlay.position=LETTER.position-Composer.PAGE.position*underlay.scale
	add_child(underlay)
	underlay.restore(office.composer.serialize())
	var top:=Sprite2D.new()
	top.texture=ink_view.get_texture()
	top.centered=false
	top.position=LETTER.position
	add_child(top)
	var overlay:=InkOverlay.new()
	overlay.game=self
	add_child(overlay)
	var handles:=preload("piece_handles.gd").new()
	handles.game=self
	add_child(handles)
	restore(office.draft().get("studio",{}))
	build_ui()
	ready_done=true

func _draw()->void:
	draw_rect(Rect2(0,0,1600,900),Color("7b4223"))

func build_ui()->void:
	if is_instance_valid(desk):
		remove_child(desk)
		desk.queue_free()
	desk=DeskDrawers.new()
	desk.g=self
	add_child(desk)

func customer_material_ids()->Array:
	return []

func set_tool(value:String)->void:
	if paint.active:paint.end()
	_cancel_contact()
	tool=value
	dragging=false
	cutting_source=-1
	tape_drawing=false
	build_ui()

func say(message:String)->void:
	# The actions give their result on paper. Expose the description to assistive input.
	office.modal.accessibility_description=L.t(message)

func choose_letter_paper(index:int)->void:
	letter_paper_style=clampi(index,0,LetterPaper.NAMES.size()-1)
	underlay.custom_stock=letter_paper_style
	office.composer.custom_stock=letter_paper_style
	underlay.queue_redraw()
	audio.play("PAPER_MOVE")
	changed()
	build_ui()

func _process(dt:float)->void:
	wet_time=maxf(0.0,wet_time-dt)
	if taping_or_drawing():queue_redraw()
	for child in get_children():
		if child is InkOverlay:child.queue_redraw()

func taping_or_drawing()->bool:
	return tape_drawing or doodle_drawing or cutting_source>=0

func changed()->void:
	refresh_paper_stack()
	queue_redraw()
	dirty_ink=true
	if ready_done and not updating:flush.call_deferred()

func save_game()->void:
	changed()

func flush()->void:
	if not is_inside_tree() or updating or not dirty_ink:return
	updating=true
	while dirty_ink and is_inside_tree():
		dirty_ink=false
		var records:Array=[]
		for piece in pieces_root.get_children():records.append(piece.serialize())
		var overrides:Dictionary={}
		for key in source_overrides:
			overrides[key]=Marshalls.raw_to_base64(source_overrides[key].get_image().save_png_to_buffer())
		office.draft().studio={"pieces":records,"overrides":overrides,"cutouts":cutouts}
		office.draft().erase("folding")
		await RenderingServer.frame_post_draw
		if not is_inside_tree():return
		var pixels:=ink_view.get_texture().get_image()
		var has_marks:=pixels.get_used_rect().has_area()
		office.draft().studio_png=Marshalls.raw_to_base64(pixels.save_png_to_buffer()) if has_marks else ""
		office.composer.install_studio(office.draft().studio_png)
		office.save_game()
	updating=false

func restore(data:Dictionary)->void:
	cutouts=data.get("cutouts",{}).duplicate(true)
	for key in data.get("overrides",{}):
		var image:=Image.new()
		if image.load_png_from_buffer(Marshalls.base64_to_raw(data.overrides[key]))==OK:
			source_overrides[key]=ImageTexture.create_from_image(image)
	for record in data.get("pieces",[]):
		var piece := Piece.new()
		piece.set_meta("letter_page",int(record.get("letter_page",0)))
		piece.source_id=int(record.get("source",0))
		piece.font=font
		piece.material_revision=int(record.get("material_revision",1))
		if piece.source_id>=0 and piece.source_id<textures.size():
			piece.source_language=L.language if str(record.get("painted_png","")).is_empty() else str(record.get("source_language",L.language))
			piece.texture=get_material_texture(piece.source_id,piece.source_language,piece.material_revision)
		for p in record.get("polygon",[]):
			piece.polygon.append(Vector2(p[0],p[1]))
		for p in record.get("uv",[]):
			piece.uv.append(Vector2(p[0],p[1]))
		if piece.polygon.size()<3:
			piece.free()
			continue
		piece.position=Vector2(record.position[0],record.position[1])
		piece.rotation=float(record.rotation)
		piece.scale=Vector2(record.scale[0],record.scale[1])
		piece.paper_thickness=clampf(float(record.get("paper_thickness",0.8)),0.25,1.8)
		piece.is_glued=bool(record.get("glued",false))
		piece.glue_coverage=float(record.get("glue_coverage",0))
		piece.back_visible=false # Legacy drafts always reopen face up; never lock their edits.
		for mark in record.get("glue_marks",[]):piece.glue_marks.append(Vector2(mark[0],mark[1]))
		piece.painted_png=str(record.get("painted_png",""))
		if not piece.painted_png.is_empty():
			var img:=Image.new()
			if img.load_png_from_buffer(Marshalls.base64_to_raw(piece.painted_png))==OK:piece.texture=ImageTexture.create_from_image(img)
		piece.is_taped=record.get("taped",false)
		piece.handwriting=record.get("text","")
		piece.alpha_hit=bool(record.get("alpha_hit",false))
		piece.tape_style=int(record.get("tape_style",0))
		piece.pen_color=Color(str(record.get("pen_color","40566b")))
		piece.pen_width=float(record.get("pen_width",3))
		for p in record.get("strokes",[]): piece.strokes.append(Vector2(p[0],p[1]))
		pieces_root.add_child(piece)
	refresh_paper_stack()

func pick(point: Vector2) -> Node2D:
	var children := pieces_root.get_children()
	children.reverse()
	for piece in children:
		if piece.visible and piece.hit(point):
			return piece
	return null

func select(piece: Node2D) -> void:
	if selected and is_instance_valid(selected):
		selected.selected = false
		selected.queue_redraw()
	selected = piece
	if selected:
		selected.selected = true
		selected.queue_redraw()

var _pickup_position:=Vector2.ZERO

func _cancel_contact()->void:
	if dragging and is_instance_valid(selected):
		selected.position=_pickup_position
		selected.release_lift()
	dragging=false
	glue_drawing=false
	doodle_drawing=false
	tape_drawing=false
	cutting_source=-1
	if paint and paint.active:paint.end()
	queue_redraw()

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel_contact()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.canceled:
		_cancel_contact()
		get_viewport().set_input_as_handled()
		return
	if stage!="WORKBENCH" or conversation_open:return
	# A release outside the window can be lost without a focus change.
	if event is InputEventMouseMotion and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		if dragging or glue_drawing or tape_drawing or doodle_drawing or cutting_source>=0 or (paint and paint.active):
			_cancel_contact()
		return
	if event is InputEventMouse:event=make_input_local(event)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		if paint and paint.active:paint.move(event.position);paint.end()
		if glue_drawing:
			stroke_to(event.position)
			glue_drawing=false
			if is_instance_valid(glue_piece):
				press_glued_piece(glue_piece)
				changed()
		if dragging and is_instance_valid(selected):
			selected.position=(event.position+drag_offset).clamp(Vector2(25,130),Vector2(1415,770))
			dragging=false
			selected.release_lift()
			if not press_glued_piece(selected):
				audio.play("PHOTO_DROP" if selected.source_id==4 else "PAPER_PRESS")
			changed()
			get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not ready_done or help_open or busy or dock_open or conversation_open:
		return
	var mouse := get_global_mouse_position()
	# Fast queued press/release events can share the latest OS cursor position.
	# Use each event's own viewport position so short drags retain their origin.
	if event is InputEventMouse:
		mouse=get_canvas_transform().affine_inverse()*event.position
	if event is InputEventKey and event.pressed and stage == "WORKBENCH":
		if selected and is_instance_valid(selected):
			match event.keycode:
				KEY_Q: selected.rotation -= 0.075; changed()
				KEY_E: selected.rotation += 0.075; changed()
				KEY_DELETE: delete_selected()
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and stage == "WORKBENCH":
			set_tool("move")
			return
		if stage == "WORKBENCH" and selected and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var factor := 1.07 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0/1.07
			if absf(selected.scale.x*factor) >= 0.25 and absf(selected.scale.x*factor) <= 3.0:
				selected.scale *= factor
				changed()
			return
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if event.pressed:
			start = mouse
			last_sound = mouse
			if tool in ["rect","free"]:
				for i in ([source_preview_id] if shelf_open and source_preview_id>=0 else []):
					if sources[i].has_point(mouse) and has_leaf_at(i,(mouse-sources[i].position)/sources[i].size):
						cutting_source = i
						path = PackedVector2Array([mouse])
						break
			elif tool=="brush":
				paint.begin(mouse)
			elif tool=="glue":
				glue_piece=pick(mouse)
				glue_drawing=is_instance_valid(glue_piece) and glue_piece.source_id>=0 and not glue_piece.is_glued
				glue_last=mouse
				if glue_drawing:apply_glue(mouse)
			elif tool == "tape":
				tape_start = mouse
				tape_drawing = true
				audio.play("TAPE_PULL")
			elif tool=="pen" and LETTER.has_point(mouse):
				doodle_drawing=true;doodle_path=PackedVector2Array([mouse])
				audio.play("PENCIL_DRAW")
			elif tool == "move":
				select(pick(mouse))
				if selected:
					_pickup_position=selected.position
					selected.raise_paper()
					dragging = true
					drag_offset = selected.position-mouse
					audio.play("PAPER_MOVE")
				build_ui()
		else:
			if paint.active:paint.move(mouse);paint.end()
			glue_drawing=false
			if doodle_drawing: finish_doodle()
			if cutting_source >= 0:
				finish_cut(mouse)
			if tape_drawing:
				finish_tape(mouse)
			changed()
	elif event is InputEventMouseMotion:
		if stage == "WORKBENCH":
			if paint.active:paint.move(mouse)
			if glue_drawing:stroke_to(mouse)
			if doodle_drawing and LETTER.has_point(mouse) and doodle_path[-1].distance_to(mouse)>2:
				doodle_path.append(mouse);audio.play("PENCIL_DRAW")
			if dragging and selected:
				selected.position = mouse+drag_offset
				selected.position = selected.position.clamp(Vector2(25,130),Vector2(1415,770))
				refresh_paper_stack()
			if cutting_source >= 0:
				var bound: Rect2 = sources[cutting_source]
				var clamped := mouse.clamp(bound.position+Vector2(1,1),bound.end-Vector2(1,1))
				if path[-1].distance_to(clamped)>4:
					path.append(clamped)
					if clamped.distance_to(last_sound)>21 and bound.has_point(mouse):
						audio.play("KNIFE_SLICE",0.52)
						last_sound=clamped
	queue_redraw()

func roughen(poly: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i+1)%poly.size()]
		var length := a.distance_to(b)
		var steps := maxi(1,int(length/10))
		var normal := (b-a).normalized().orthogonal()
		for j in steps:
			result.append(a.lerp(b,float(j)/steps)+normal*randf_range(-1.5,1.5))
	if Geometry2D.triangulate_polygon(result).is_empty():
		return poly
	return result

func finish_cut(mouse: Vector2) -> void:
	var source := cutting_source
	cutting_source = -1
	var bound: Rect2 = sources[source]
	var poly := PackedVector2Array()
	if tool == "rect":
		var box := Rect2(start,mouse-start).abs().intersection(bound)
		if box.size.x < 14 or box.size.y < 14:
			say("切口太小了，试着圈住更大一点的纸。")
			return
		poly = PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)])
	else:
		poly = path.duplicate()
		if poly.size()<5 or Geometry2D.triangulate_polygon(poly).is_empty():
			say("这条轮廓没有形成可裁区域。请画一圈不交叉的轮廓。")
			return
	var center := Vector2.ZERO
	for point in poly:
		center += point
	center /= poly.size()
	var piece := Piece.new()
	piece.paper_thickness=1.4 if materials[source].kind in ["photo","art"] else (0.4 if materials[source].kind in ["score","advert"] else 0.85)
	piece.source_id = source
	piece.font = font
	piece.source_language=L.language
	piece.texture = leaf_texture(source)
	if cutouts.has(str(source)) or source_overrides.has(L.language+":"+str(source)):piece.painted_png=Marshalls.raw_to_base64(piece.texture.get_image().save_png_to_buffer())
	for point in poly:
		piece.polygon.append(point-center)
		piece.uv.append((point-bound.position).clamp(Vector2.ZERO,bound.size)/bound.size)
	piece.position=LETTER.get_center()+(center-bound.get_center())*0.35
	var uv_loop:Array=[]
	for point in piece.uv:uv_loop.append([point.x,point.y])
	var key:=str(source)
	if not cutouts.has(key):cutouts[key]=[]
	cutouts[key].append(uv_loop)
	leaf_cache.erase(key)
	piece.alpha_hit=true
	pieces_root.add_child(piece)
	select(piece)
	audio.play("PAPER_CUT")
	set_tool("move")
	say("裁下来了。拖到喜欢的位置，松手就放好；随时可以重新排列。")
	changed()

func finish_tape(mouse: Vector2) -> void:
	tape_drawing = false
	if mouse.distance_to(tape_start)<16:
		return
	var length := minf(mouse.distance_to(tape_start),500)
	var piece := Piece.new()
	piece.source_id = -2
	piece.tape_style=tape_style
	piece.font = font
	piece.polygon = roughen(PackedVector2Array([Vector2(-length/2,-11),Vector2(length/2,-11),Vector2(length/2,11),Vector2(-length/2,11)]))
	piece.position = (tape_start+mouse)/2
	piece.rotation = (mouse-tape_start).angle()
	piece.is_taped = true
	pieces_root.add_child(piece)
	for other in pieces_root.get_children():
		if other == piece:
			continue
		for i in 20:
			if other.hit(tape_start.lerp(mouse,float(i)/19)):
				other.is_taped = true
				break
	select(piece)
	audio.play("TAPE_TEAR")
	get_tree().create_timer(0.16).timeout.connect(func(): audio.play("TAPE_STICK"))
	set_tool("move")
	say("胶带贴好了。选中后拖角调整大小，拖圆柄旋转。")

func delete_selected() -> void:
	if selected and is_instance_valid(selected):
		pieces_root.remove_child(selected)
		selected.queue_free()
		selected = null
		changed()
		build_ui()

func refresh_paper_stack() -> void:
	var below: Array=[]
	for piece in pieces_root.get_children():
		piece.refresh_stack(below)
		below.append(piece)

func get_material_texture(id: int, locale: String = "",revision:int=2) -> Texture2D:
	if locale.is_empty(): locale=L.language
	var key:=locale+":"+str(id)+(":legacy" if revision<2 else "")
	if source_overrides.has(key):return source_overrides[key]
	if not texture_cache.has(key):
		var viewport:=SubViewport.new()
		viewport.size=Vector2i(300,240)
		viewport.transparent_bg=true
		viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		add_child(viewport)
		var art:=PaperArt.new()
		var raw:Dictionary=source_materials[id]
		art.kind=id;art.sheet_data=L.material(raw,locale);art.font=font
		viewport.add_child(art)
		texture_cache[key]=viewport.get_texture()
		texture_viewports[key]=viewport
	texture_use_order.erase(key)
	texture_use_order.append(key)
	if locale==L.language: textures[id]=texture_cache[key]
	prune_material_textures(key)
	return texture_cache[key]

func prune_material_textures(keep_key: String = "") -> void:
	if texture_cache.size()<=MAX_CACHED_MATERIALS: return
	var protected: Dictionary={keep_key:true}
	for id in [primary,secondary,album_source,photo_source]:
		protected[L.language+":"+str(id)]=true
	if source_preview_id>=0:protected[L.language+":"+str(source_preview_id)]=true
	if is_instance_valid(desk) and is_instance_valid(desk.shelf):
		for card in desk.shelf.find_children("Material_*","Button",true,false):
			protected[L.language+":"+card.name.trim_prefix("Material_")]=true
	for piece in pieces_root.get_children():
		if piece.source_id>=0:
			protected[piece.source_language+":"+str(piece.source_id)+(":legacy" if piece.material_revision<2 else "")]=true
	for old_key in texture_use_order.duplicate():
		if texture_cache.size()<=MAX_CACHED_MATERIALS: break
		if protected.has(old_key): continue
		var old_texture: Texture2D=texture_cache[old_key]
		texture_cache.erase(old_key)
		texture_use_order.erase(old_key)
		var old_viewport: SubViewport=texture_viewports[old_key]
		texture_viewports.erase(old_key)
		old_viewport.queue_free()
		var parts: PackedStringArray=old_key.split(":",false,1)
		if parts[0]==L.language:
			var old_id:=int(parts[1])
			if textures[old_id]==old_texture: textures[old_id]=null

func finish_doodle() -> void:
	doodle_drawing=false
	if doodle_path.size()<2:return
	var piece:=Piece.new()
	piece.source_id=-3;piece.font=font;piece.pen_color=pen_color;piece.pen_width=pen_width
	piece.position=doodle_path[0]
	var bounds:=Rect2(Vector2.ZERO,Vector2.ONE)
	for point in doodle_path:
		piece.strokes.append(point-piece.position);bounds=bounds.expand(point-piece.position)
	bounds=bounds.grow(5)
	piece.polygon=PackedVector2Array([bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)])
	pieces_root.add_child(piece);changed()

func take_letter(id: int, at: Vector2) -> void:
	if id<0 or id>=materials.size() or materials[id].kind!="letter": return
	var raw: Texture2D=preload("asset_texture.gd").get_texture("res://modules/letter_office/studio/assets/open_pack/"+str(materials[id].asset))
	var dimensions:=raw.get_size()*minf(170.0/raw.get_width(),165.0/raw.get_height())
	var piece:=Piece.new()
	piece.source_id=id;piece.source_language=L.language;piece.font=font
	piece.texture=get_material_texture(id);piece.alpha_hit=true
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var point: Vector2=corner*dimensions*0.5
		piece.polygon.append(point)
		piece.uv.append((Vector2(150,119)+point)/Vector2(300,240))
	piece.position=at;piece.scale=Vector2(0.45,0.45)
	pieces_root.add_child(piece);select(piece);set_tool("move")
	audio.play("PAPER_MOVE")
	say("字母已拿到信纸上。选中后拖角缩放、拖边调整宽高，圆柄旋转。")
	changed();build_ui()

func take_material_whole(id: int, at: Vector2) -> void:
	if materials[id].kind=="letter":take_letter(id,at);return
	var piece:=Piece.new();piece.source_id=id;piece.source_language=L.language;piece.texture=get_material_texture(id);piece.font=font
	piece.polygon=PackedVector2Array([Vector2(-150,-120),Vector2(150,-120),Vector2(150,120),Vector2(-150,120)])
	piece.uv=PackedVector2Array([Vector2.ZERO,Vector2(1,0),Vector2.ONE,Vector2(0,1)])
	piece.alpha_hit=true;piece.position=at;piece.scale=Vector2.ONE*0.68;piece.paper_thickness=1.3 if materials[id].kind in ["photo","art"] else 0.65
	var override_key:=L.language+":"+str(id)
	if source_overrides.has(override_key):piece.painted_png=Marshalls.raw_to_base64(piece.texture.get_image().save_png_to_buffer())
	pieces_root.add_child(piece);select(piece);set_tool("move");audio.play("PAPER_MOVE",0.5);changed()

func stroke_to(at:Vector2)->void:
	var span:=at-glue_last
	var steps:=maxi(1,ceili(span.length()/9.0))
	for i in range(1,steps+1):apply_glue(glue_last+span*(float(i)/steps))
	glue_last=at

func apply_glue(at:Vector2)->void:
	if not is_instance_valid(glue_piece) or not LETTER.has_point(at) or pick(at)!=glue_piece:return
	glue_tip=at
	if glue_piece.add_glue(at):
		wet_time=1.2
		audio.play("GLUE_BRUSH",0.42)

func has_leaf_at(id:int,unit:Vector2)->bool:
	for saved in cutouts.get(str(id),[]):
		var loop:=PackedVector2Array()
		for p in saved:loop.append(Vector2(p[0],p[1]))
		if Geometry2D.is_point_in_polygon(unit,loop):return false
	return true

func leaf_texture(id:int)->Texture2D:
	var original:=get_material_texture(id)
	var key:=str(id)
	if not cutouts.has(key):return original
	var cached:Dictionary=leaf_cache.get(key,{})
	if cached.get("base")==original:return cached.texture
	var image:=original.get_image()
	if not image or image.get_used_rect().size==Vector2i.ZERO:return original
	image.convert(Image.FORMAT_RGBA8)
	# Scan-convert each saved cut into the preview. The catalogue master stays intact.
	for saved in cutouts[key]:
		var loop:=PackedVector2Array()
		for p in saved:loop.append(Vector2(p[0],p[1])*Vector2(image.get_size()))
		for row in image.get_height():
			var y:=row+0.5
			var hits:=PackedFloat32Array()
			for i in loop.size():
				var a:=loop[i-1]
				var b:=loop[i]
				if (a.y<=y and b.y>y) or (b.y<=y and a.y>y):
					hits.append(lerpf(a.x,b.x,(y-a.y)/(b.y-a.y)))
			hits.sort()
			for i in range(1,hits.size(),2):
				var left:=clampi(ceili(hits[i-1]-0.5),0,image.get_width())
				var right:=clampi(ceili(hits[i]-0.5),left,image.get_width())
				if right>left:image.fill_rect(Rect2i(left,row,right-left,1),Color.TRANSPARENT)
	var result:=ImageTexture.create_from_image(image)
	leaf_cache[key]={"base":original,"texture":result}
	return result

func press_glued_piece(piece) -> bool:
	if piece.is_glued or piece.source_id<0 or piece.back_visible or piece.glue_coverage<0.6 or not LETTER.has_point(piece.position):return false
	piece.is_glued=true;piece.release_lift();piece.queue_redraw();audio.play("PAPER_PRESS");say("贴好了，仍然可以拖动和调整大小。")
	return true

func transform_selected(factor: float, angle: float) -> void:
	if not is_instance_valid(selected):return
	if absf(selected.scale.x*factor)>=0.25 and absf(selected.scale.x*factor)<=3.0:selected.scale*=factor
	selected.rotation+=angle;changed()
