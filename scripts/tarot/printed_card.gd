extends Button

const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const FONT = preload("res://assets/fonts/DearRounded.tres")
const ART := "res://assets/authoring/tarot_table/"
var face_index := -1
var caption := ""
var reversed := false
var interactive := true
var stack := false
var lift := 0.0:
	set(value):
		lift=value
		if stock:stock.shadow_offset=Vector2(1+lift*.15,3+lift*.5)
		queue_redraw()
var motion:Tween
var back:Texture2D
static var sheet:Image
static var prints:Dictionary = {}
var stock := StyleBoxFlat.new()
var edge := StyleBoxFlat.new()

# Filter each print in isolation so the next atlas cell cannot bleed into a turned card.
static func print_texture(index:int)->Texture2D:
	if not prints.has(index):
		if sheet == null:
			sheet = preload("res://scripts/rebuild/raw_art.gd").read(ART+"faces.webp")
		var cell := sheet.get_size() / Vector2i(13,6)
		var area := Rect2i(Vector2i(index % 13, floori(index / 13.0)) * cell, cell)
		var picture := sheet.get_region(area)
		picture.generate_mipmaps()
		prints[index] = ImageTexture.create_from_image(picture)
	return prints[index]

func _ready()->void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	back=Bitmap.texture(ART+"back.webp")
	for shape in [stock,edge]:
		shape.set_corner_radius_all(4)
		shape.corner_detail=8
		shape.anti_aliasing=true
	stock.bg_color=Color("#f1debc")
	stock.shadow_color=Color("#23192a55")
	stock.shadow_size=3
	stock.shadow_offset=Vector2(1,3)
	edge.bg_color=Color("#c6b49b")
	flat=true
	pivot_offset=size*.5
	resized.connect(func():pivot_offset=size*.5)
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for key in ["normal","hover","pressed","disabled","focus"]:
		add_theme_stylebox_override(key,StyleBoxEmpty.new())
	mouse_entered.connect(_settle)
	mouse_exited.connect(_settle)
	focus_entered.connect(_settle)
	focus_exited.connect(_settle)
	button_down.connect(_settle)
	button_up.connect(_settle)

func _settle()->void:
	if motion:motion.kill()
	motion=create_tween()
	var target:=0.0
	if interactive and not disabled and (is_hovered() or has_focus()):
		target=3.0 if button_pressed else 10.0
	motion.tween_property(self,"lift",target,.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	queue_redraw()

func _has_point(point:Vector2)->bool:
	# The resting footprint is the input region for the entire lift.
	return Rect2(Vector2.ZERO,size).has_point(point)

# Keep the full rank and suit on the small cards as well as in the enlarged reading.
static func caption_lines(text:String, width:float, points:int)->PackedStringArray:
	if text.contains(" ") and FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>width:
		return text.rsplit(" ",true,1)
	return PackedStringArray([text])

func _draw()->void:
	var page:=Rect2(Vector2(0,-lift),size)
	if stack:
		for i in range(3,0,-1):
			draw_style_box(edge,Rect2(page.position+Vector2(-i*1.5,i*2),size))
	draw_style_box(stock,page)
	var inner:=page.grow(-maxf(2,size.x*.037))
	if face_index<0:
		if back:draw_texture_rect(back,inner,false)
	else:
		var print_face := print_texture(face_index)
		var illustration:=inner
		var available:=inner.size.x-4
		var lines:=caption_lines(caption,available,10)
		var font_size:=clampi(roundi(size.x*.12),12,26)
		for line in lines:
			while font_size>9 and FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>available:
				font_size-=1
		var line_step:=ceilf(FONT.get_height(font_size))
		var caption_height:=maxf(20.0,size.y*.10)+(lines.size()-1)*line_step
		illustration.size.y -= caption_height
		var dimensions := print_face.get_size()
		var print_size := dimensions * minf(illustration.size.x / dimensions.x, illustration.size.y / dimensions.y)
		illustration = Rect2(illustration.get_center() - print_size * .5, print_size)
		if reversed:
			draw_set_transform(illustration.get_center()*2,PI)
		draw_texture_rect(print_face,illustration,false)
		draw_set_transform(Vector2.ZERO)
		for i in lines.size():
			var y:=inner.end.y-size.y*.03-float(lines.size()-1-i)*line_step
			draw_string(FONT,Vector2(inner.position.x,y),lines[i],HORIZONTAL_ALIGNMENT_CENTER,inner.size.x,font_size,Color("#3c3044"))
