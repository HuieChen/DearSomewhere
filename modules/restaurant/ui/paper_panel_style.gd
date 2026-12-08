extends StyleBoxTexture
## The same painted paper edge used by the town's menus.
const UI = preload("res://scripts/ui/paper_ui.gd")
static var stock:ImageTexture

func _init() -> void:
	if stock==null:
		var cropped:=UI.PAINTED_PAPER.get_image().get_region(Rect2i(UI.PAINTED_PAPER_REGION))
		var size:=Vector2i(Vector2(cropped.get_size())*.38)
		cropped.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
		stock=ImageTexture.create_from_image(cropped)
	texture=stock
	region_rect=Rect2(Vector2.ZERO,stock.get_size())
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		set_texture_margin(side,45)
		set_content_margin(side,34 if side in [SIDE_LEFT,SIDE_RIGHT] else 26)
