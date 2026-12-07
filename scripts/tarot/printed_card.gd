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
		queue_redraw()
var motion:Tween
var back:Texture2D
var atlas:Texture2D

func _ready()->void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	back=Bitmap.texture(ART+"back.webp")
	atlas=Bitmap.texture(ART+"faces.webp")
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

func _draw()->void:
	var page:=Rect2(Vector2(0,-lift),size)
	draw_rect(Rect2(page.position+Vector2(4,6+lift*.2),size),Color("#1e172a7d"))
	if stack:
		for i in range(3,0,-1):
			draw_rect(Rect2(page.position+Vector2(-i*2,i*3),size),Color("#6d534e"))
			draw_rect(Rect2(page.position+Vector2(-i*2,i*3),size),Color("#d5bda0"),false,1)
	draw_rect(page,Color("#f1debc"))
	var inner:=page.grow(-maxf(2,size.x*.037))
	if face_index<0:
		if back:draw_texture_rect(back,inner,false)
	elif atlas:
		var cell:=atlas.get_size()/Vector2(13,6)
		var region:=Rect2(Vector2(face_index%13,floori(face_index/13.0))*cell,cell)
		var illustration:=inner
		var caption_height := maxf(20.0, size.y * .10)
		illustration.size.y -= caption_height
		var print_size := region.size * minf(illustration.size.x / region.size.x, illustration.size.y / region.size.y)
		illustration = Rect2(illustration.get_center() - print_size * .5, print_size)
		if reversed:
			draw_set_transform(illustration.get_center()*2,PI)
		draw_texture_rect_region(atlas,illustration,region)
		draw_set_transform(Vector2.ZERO)
		var font_size:=clampi(roundi(size.x*.12),12,26)
		while font_size>10 and FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>inner.size.x-4:
			font_size-=1
		draw_string(FONT,Vector2(inner.position.x,inner.end.y-size.y*.03),caption,HORIZONTAL_ALIGNMENT_CENTER,inner.size.x,font_size,Color("#3c3044"))
	if interactive and not disabled and (has_focus() or is_hovered()):
		draw_rect(page.grow(2),Color("#f7d88e"),false,3,true)
