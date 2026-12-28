extends Control
## A printed sleeve, baked into the saved cover PNG rather than a UI-only caption.
const PAPER:=Color("f6f0df")
const BLUE:=Color("524358")
var crop:=Rect2()
const PANEL:=Rect2(18,18,476,400)
var picture: Texture2D
var album_title := ""
var artist := ""
var serial := 1
var imprint := ""
var stock := PAPER
var print_font: Font
var on_shelf:=false

static func bake(host: Control, source: Image, title: String, by: String, number: int) -> Image:
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(512,512); viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	host.add_child(viewport)
	var art=load("res://scripts/town_sound/record_shop/AlbumCover.gd").new()
	art.size=Vector2(512,512); art.picture=ImageTexture.create_from_image(source)
	art.album_title=title; art.artist=by; art.serial=number; art.print_font=host.get_theme_default_font()
	viewport.add_child(art)
	await RenderingServer.frame_post_draw
	var result:=viewport.get_texture().get_image()
	viewport.queue_free()
	return result

func _draw() -> void:
	draw_rect(Rect2(0,0,512,512),stock)
	var font:Font=print_font if print_font!=null else get_theme_default_font()
	if picture!=null:
		var region:=crop if crop.has_area() else Rect2(Vector2.ZERO,picture.get_size())
		# A whole print keeps both edges. A section cut to the panel aspect fills it.
		var scale_factor:=minf(PANEL.size.x/region.size.x,PANEL.size.y/region.size.y)
		var extent:=(region.size*scale_factor).round()
		var panel_rect:=Rect2((PANEL.get_center()-extent*.5).round(),extent)
		draw_texture_rect_region(picture,panel_rect,region)
	draw_texture_rect(preload("res://scripts/ui/paper_fibre.gd").MASK,Rect2(0,0,512,512),false,Color(1,1,1,.10))
	# The title lives on the shelf edge at browsing size. Leave a single
	# larger artist credit and catalogue imprint on the actual sleeve.
	if on_shelf:
		draw_string(font,Vector2(20,455),_fit(font,artist,29,472),HORIZONTAL_ALIGNMENT_CENTER,472,29,BLUE)
		draw_line(Vector2(20,481),Vector2(133,481),Color(BLUE,.54),2)
		draw_line(Vector2(379,481),Vector2(492,481),Color(BLUE,.54),2)
		draw_string(font,Vector2(133,490),imprint,HORIZONTAL_ALIGNMENT_CENTER,246,25,BLUE)
		return
	var point:=title_size(font,album_title)
	draw_string(font,Vector2(20,456),_fit(font,album_title,point,470),HORIZONTAL_ALIGNMENT_LEFT,470,point,BLUE)
	draw_string(font,Vector2(21,489),_fit(font,artist,18,296),HORIZONTAL_ALIGNMENT_LEFT,296,18,BLUE)
	draw_string(font,Vector2(318,488),imprint if not imprint.is_empty() else "33⅓ RPM   /   %04d"%serial,HORIZONTAL_ALIGNMENT_RIGHT,174,15,BLUE)

static func title_size(font:Font,value:String)->int:
	var point:=30
	while point>18 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>470:point-=1
	return point

func _fit(font:Font,value:String,point:int,width:float)->String:
	var clipped:=value
	while clipped.length()>1 and font.get_string_size(clipped,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>width:
		clipped=clipped.left(clipped.length()-2)+"…"
	return clipped
