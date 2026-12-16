extends RefCounted
## Both prints are composed from the same two field figures, even on a reload.
const Cast = preload("res://scripts/rebuild/authored_cast.gd")
const Supplied = preload("res://scripts/rebuild/supplied_character_art.gd")
const OFFICE = preload("res://assets/authoring/post_office_20261120/post_office_base_no_clock.png")
const STREET = "res://assets/authoring/streets_20261101/community_morning.png"
const COURTYARD = Rect2i(1730,32,1020,590)

static func draw_pair(canvas: Control, paper: Rect2, garden: bool) -> void:
	var bg: Texture2D = Supplied.world_texture(STREET, COURTYARD) if garden else OFFICE
	var scene := Rect2(Vector2.ZERO, bg.get_size()) if garden else Rect2(3170,300,1770,1100)
	var view := paper.size * minf(scene.size.x / paper.size.x, scene.size.y / paper.size.y)
	canvas.draw_texture_rect_region(bg, paper, Rect2(scene.get_center() - view * .5, view))
	var dog := Cast.scene_texture("南星")
	var cici := Cast.scene_texture("community")
	if garden:
		# Star South is seated on the path, Cici to the right.
		var feet := paper.position + paper.size * Vector2(.327,.94)
		canvas.draw_set_transform(feet,0,Vector2(1,.13))
		canvas.draw_circle(Vector2.ZERO,paper.size.y*.25,Color(.27,.13,.07,.20))
		_pose(canvas, dog, feet, Vector2(243,304), 100, paper.size.y*.81, .05)
		_south_laugh(canvas)
		_pose(canvas, cici, paper.position + paper.size*Vector2(.69,1), Vector2(290,390), 145, paper.size.y*.95)
		_cici_laugh(canvas)
	else:
		# The posed desk shot is closer, looking straight at the camera.
		_pose(canvas, cici, paper.position + paper.size*Vector2(.29,1), Vector2(290,338), 145, paper.size.y*.96)
		_pose(canvas, dog, paper.position + paper.size*Vector2(.70,1), Vector2(243,234), 100, paper.size.y*.86)
	canvas.draw_set_transform(Vector2.ZERO)

# Coordinates below are local to the original head drawings, independent of
# the print size or the angle the player is holding it at.
static func _pose(canvas: Control, texture: Texture2D, base: Vector2, view: Vector2, anchor: float, height: float, angle := 0.0) -> void:
	var zoom := height / view.y
	var offset := Vector2(anchor,view.y).rotated(angle) * zoom
	canvas.draw_set_transform(base-offset, angle, Vector2.ONE*zoom)
	var source := Vector2(texture.get_width(), texture.get_width()*view.y/view.x)
	canvas.draw_texture_rect_region(texture, Rect2(Vector2.ZERO,view), Rect2(Vector2.ZERO,source))

static func _south_laugh(canvas: Control) -> void:
	var brown := Color("43261b")
	for centre in [Vector2(65,95),Vector2(118,94)]:
		canvas.draw_circle(centre,13.5,Color("f3c556"))
		canvas.draw_arc(centre + Vector2(0,6),11,PI*1.07,PI*1.93,12,brown,5.5,true)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(76,147),Vector2(92,151),Vector2(109,146),Vector2(102,161),Vector2(92,165),Vector2(83,161)]),brown)
	canvas.draw_circle(Vector2(93,162),8.0,Color("ea8272"))
	canvas.draw_line(Vector2(93,155),Vector2(93,161),Color("c95b54"),1.7,true)

static func _cici_laugh(canvas: Control) -> void:
	# The fringe sits in front of the eyelids. Follow its two points.
	var skin := Color("ffd7c2")
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(78,196),Vector2(99,162),Vector2(138,207),Vector2(138,251),Vector2(95,249),Vector2(83,227)]),skin)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(153,207),Vector2(184,159),Vector2(215,175),Vector2(221,216),Vector2(204,250),Vector2(158,251)]),skin)
	for eye in [Vector2(112,219),Vector2(187,216)]:
		canvas.draw_arc(eye,18,PI*1.06,PI*1.94,12,Color("741e30"),8,true)
		canvas.draw_line(eye + Vector2(-10,13),eye+Vector2(10,11),Color("f49b98"),7,true)
	canvas.draw_arc(Vector2(149,245),19,.15*PI,.85*PI,12,Color("8d3541"),5,true)
