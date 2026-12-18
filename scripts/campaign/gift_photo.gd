extends RefCounted
## Gift prints use the supplied portraits, independent of street sprites.
const Art = preload("res://scripts/rebuild/authored_dialogue_art.gd")
const Supplied = preload("res://scripts/rebuild/supplied_character_art.gd")
const OFFICE = preload("res://assets/authoring/post_office_20261120/post_office_base_no_clock.png")
const STREET = "res://assets/authoring/streets_20261101/community_morning.png"
const COURTYARD = Rect2i(1730,32,1020,590)

# The garden photograph samples a small part of a full street. Decode
# the crop during the last morning, then share it with both frame sizes.
static func prepare_courtyard()->bool:
	const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
	var key:="%s|%s"%[STREET,COURTYARD]
	if Supplied.cache.has(key):return true
	if not Bitmap.queued(key):
		Bitmap.prepare_image(STREET,true,COURTYARD)
		return false
	if not Bitmap.ready_to_upload(key):return false
	Supplied.world_texture(STREET,COURTYARD)
	return true

static func draw_pair(canvas: Control, paper: Rect2, garden: bool) -> void:
	var bg: Texture2D = Supplied.world_texture(STREET, COURTYARD) if garden else OFFICE
	var scene := Rect2(Vector2.ZERO, bg.get_size()) if garden else Rect2(3170,300,1770,1100)
	var view := paper.size * minf(scene.size.x / paper.size.x, scene.size.y / paper.size.y)
	canvas.draw_texture_rect_region(bg, paper, Rect2(scene.get_center() - view * .5, view))

	# Use the same upper-body crop of the original Cici in both prints.
	var cici: Texture2D = Art.texture("cast/community_portrait.png").atlas
	var cici_crop := Rect2(Vector2.ZERO, cici.get_size()*Vector2(1,.56))
	var cici_size := cici_crop.size * (paper.size.y/cici_crop.size.y)
	var left := paper.position + Vector2(paper.size.x*(.56 if garden else .09),0)
	canvas.draw_texture_rect_region(cici, Rect2(left,cici_size), cici_crop)

	# The two supplied poses share an aligned atlas region. Keep the same
	# magnification so even the small print shows the change in expression.
	var south := Supplied.texture("nanxing_happy" if garden else "nanxing_neutral")
	var south_crop := Rect2(0,0,1710,1710)
	var side := paper.size.y*.89
	var origin := paper.position + Vector2(paper.size.x*(.055 if garden else .445),paper.size.y-side)
	canvas.draw_texture_rect_region(south, Rect2(origin, Vector2.ONE*side), south_crop)
