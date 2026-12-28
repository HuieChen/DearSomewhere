extends RefCounted

const Art = preload("res://modules/letter_office/seaside_art.gd")
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const ART := "res://modules/letter_office/"
const SURFACE := Rect2(0, 0, 1440, 810)
const PAGE := Rect2(578,143,400,562)
const LETTERS := Rect2(1229,653,148,45)
const DRAWER_PULL := Rect2(403,735,118,45)
const OUTGOING := Rect2(1096, 434, 267, 143)
const OLD_LETTER_POSE := Transform2D(-.035, Vector2(1,.789), 0, Vector2(-109,123))
const PRE_ATELIER_POSE := Transform2D(-.017, Vector2.ONE*.89, 0, Vector2(130,60))

# Preserve the coordinate system used for cuts inside a saved letter.
static func page_pose(source:Rect2) -> Transform2D:
	var factor:=minf(PAGE.size.x/source.size.x,PAGE.size.y/source.size.y)
	return Transform2D(0,Vector2.ONE*factor,0,PAGE.get_center()-source.get_center()*factor)

# The letter counter and the roll-top use the same artist-painted walnut.
# The seated crop ends below the window, parcels and telephone.
const WALNUT=preload("res://assets/authoring/postal_sorting_20261208/sorting_counter_closeup.png")
const STOCK=preload("res://assets/authoring/campaign_mail_20261204/cutouts/thanks_sheet.png")
const STOCK_REGION=Rect2(216,48,647,820)
const FRONT_CROP=Rect2(166,235,1420,669)
const HAND_CROP=Rect2(168,271,1321,549)

static func stock_color(warm:bool)->Color:
	return Color("f9d9a4") if warm else Color("fbf3e6")

static func sheet(canvas:CanvasItem,rect:Rect2,warm:=false)->void:
	canvas.draw_texture_rect_region(STOCK,rect,STOCK_REGION,stock_color(warm))

static func envelope_face(canvas:CanvasItem,rect:Rect2,kraft:bool,ruled:=true)->void:
	canvas.draw_texture_rect_region(STOCK,Rect2(rect.position+Vector2(-4,6),rect.size),STOCK_REGION,Color("2b150c68"))
	canvas.draw_texture_rect_region(STOCK,rect,STOCK_REGION,Color("d4a66b") if kraft else Color("fcf2db"))
	if not ruled:return
	var line:=Color("89503285") if kraft else Color("a7806066")
	for h in [.68,.81]:
		canvas.draw_line(rect.position+rect.size*Vector2(.14,h),rect.position+rect.size*Vector2(.86,h),line,1.3,true)

static func draw_surface(canvas: CanvasItem, close_up := false, seated := true) -> void:
	if seated or close_up:
		canvas.draw_texture_rect_region(WALNUT,SURFACE,HAND_CROP if close_up else FRONT_CROP)
		return
	var room:=preload("res://assets/authoring/post_office_20261120/post_office_base_no_clock.png")
	canvas.draw_rect(SURFACE,Color("7b4223"))
	canvas.draw_texture_rect_region(room,Rect2(0,0,1440,111),Rect2(3100,398,1380,148))
	canvas.draw_rect(Rect2(0,111,1440,30),Color("704022"))
	canvas.draw_rect(Rect2(0,141,1440,18),Color("68381e"))
	canvas.draw_texture_rect_region(room,Rect2(0,718,1440,92),Rect2(3450,1295,1430,145))
	canvas.draw_rect(Rect2(673,744,95,15),Color("4f2919"))
	canvas.draw_rect(Rect2(674,741,93,12),Color("d5a86b"))
