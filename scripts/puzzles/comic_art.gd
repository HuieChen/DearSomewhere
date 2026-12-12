extends RefCounted
## All positions are paper cutout positions on one 460 × 180 stage.
## The print and the live panel both render the same stage at the same pose.
const Rules := preload("res://scripts/puzzles/comic_rules.gd")
const Truck := preload("res://modules/restaurant/assets/truck_art.gd")
const POST := preload("res://assets/authoring/post_office_20261120/post_office_base_no_clock.png")
const RACCOON := preload("res://assets/authoring/music_card_20261208/raccoon.webp")
const GULL := preload("res://assets/authoring/grandma_journal_20261205/gull_for_comic.jpg")
const WRAP := preload("res://assets/authoring/grandma_journal_20261205/accent_p04.png")
const KEY := preload("res://assets/illustrated_objects_20261206/attic_key.png")
const BREAD := preload("res://assets/illustrated_objects_20261206/bread.png")
const STASH := preload("res://assets/food_stash/stash_objects.png")
const PAPER := preload("res://assets/ui/paper_fibre.png")
const MAIL := preload("res://assets/authoring/quickbar_20261106/bag.png")
const CAMERA := preload("res://assets/authoring/quickbar_20261106/camera.png")
const SHADOW := Color("42291850")
const STAGE := Rect2(0,0,460,180)
const CASE := Rect2(461,88,1027,840)

# Match the journal bird against its source before the gingham corner was
# pasted over the eye. The public-domain scan is used without retouching.
const GULL_EDGE := [
    Vector2(47,548),Vector2(173,600),Vector2(178,577),Vector2(222,563),
    Vector2(260,574),Vector2(308,601),Vector2(309,560),Vector2(330,531),
    Vector2(179,405),Vector2(177,389),Vector2(247,300),Vector2(282,274),
    Vector2(318,262),Vector2(350,291),Vector2(413,409),Vector2(442,424),
    Vector2(466,401),Vector2(436,365),Vector2(425,328),Vector2(477,302),
    Vector2(531,293),Vector2(485,221),Vector2(447,169),Vector2(431,118),
    Vector2(517,148),Vector2(608,222),Vector2(680,308),Vector2(735,393),
    Vector2(791,491),Vector2(810,553),Vector2(804,588),Vector2(790,585),
    Vector2(711,517),Vector2(684,503),Vector2(676,539),Vector2(703,702),
    Vector2(729,742),Vector2(810,779),Vector2(838,802),Vector2(851,825),
    Vector2(898,858),Vector2(910,876),Vector2(909,897),Vector2(835,862),
    Vector2(754,855),Vector2(693,820),Vector2(632,802),Vector2(541,727),
    Vector2(477,747),Vector2(474,765),Vector2(558,846),Vector2(558,869),
    Vector2(523,887),Vector2(401,875),Vector2(316,843),Vector2(195,724),Vector2(91,616)
]

static func cutout(c: CanvasItem, actor: int, box: Rect2, tilt := 0.0, origin := Vector2.ZERO) -> void:
	var center := origin + box.get_center()
	if actor == Rules.R:
		var extent := Vector2(box.size.y * 263 / 274, box.size.y)
		var rect := Rect2(-extent * .5,extent)
		c.draw_set_transform(center,tilt)
		c.draw_texture_rect(RACCOON,Rect2(rect.position+Vector2(2,4),extent),false,SHADOW)
		c.draw_texture_rect(RACCOON,rect,false)
	else:
		var vertices := PackedVector2Array()
		var uvs := PackedVector2Array()
		for pt: Vector2 in GULL_EDGE:
			vertices.append((pt - Vector2(480,508)) * (box.size.y / 820.0))
			uvs.append(pt / GULL.get_size())
		c.draw_set_transform(center+Vector2(2,4),tilt)
		c.draw_colored_polygon(vertices,SHADOW)
		c.draw_set_transform(center,tilt)
		var edge := vertices.duplicate()
		edge.append(edge[0])
		c.draw_polyline(edge,Color("fff5dc"),3.0,true)
		c.draw_colored_polygon(vertices,Color.WHITE,uvs,GULL)
	c.draw_set_transform(origin)

static func backdrop(c: CanvasItem, place: String, rect: Rect2) -> void:
	match place:
		"hire","key","night":
			var late := place == "night"
			c.draw_texture_rect(Truck.texture("window_night" if late else "window_noon"),rect,false)
			var crop := Rect2(100,133,2350,920)
			if place == "key": crop = Rect2(45,483,2220,869)
			c.draw_texture_rect_region(Truck.texture("room"),rect,crop,Color("b3a4bc") if late else Color.WHITE)
		"beach":
			c.draw_texture_rect_region(Truck.texture("window_noon"),rect,Rect2(0,119,456,178))
		"":
			c.draw_rect(rect,Color("eddcbc"))
			c.draw_texture_rect(PAPER,rect,false)
		_:
			c.draw_texture_rect_region(POST,rect,Rect2(40,228,2440,955))
	# A faint paper wash only on the set. Keep the character ink untouched.
	c.draw_rect(rect,Color("fff3dc2d"))

static func _apron(c: CanvasItem, at: Vector2) -> void:
	# The check is sampled from the wrapper by the gull, not painted over the animal's face.
	var shape := PackedVector2Array([at+Vector2(-14,0),at+Vector2(14,0),at+Vector2(21,44),at+Vector2(-21,44)])
	var patch := PackedVector2Array()
	for p: Vector2 in [Vector2(100,25),Vector2(129,25),Vector2(131,75),Vector2(99,75)]:
		patch.append(p/WRAP.get_size())
	c.draw_colored_polygon(shape,Color.WHITE,patch,WRAP)
	c.draw_line(at+Vector2(-15,13),at+Vector2(15,13),Color("ffebc7"),3)
	c.draw_rect(Rect2(at+Vector2(-9,20),Vector2(18,14)),Color("fff3d2"))

static func draw_panel(c: CanvasItem, frame: Dictionary, bounce: float, print_texture: Texture2D = null, origin := Vector2.ZERO, lift := 0.0) -> void:
	c.draw_set_transform(origin)
	var place: String = frame.place
	var action: String = frame.action
	var cast: int = frame.cast
	var props: Dictionary = frame.props
	backdrop(c,place,STAGE)
	var r := Rect2(44,27,141,147)
	var g := Rect2(279,28,144,135)
	if place == "post":
		r.position += Vector2(-7,-10)
	if action == "sorry":
		r.position.y -= 7
	if cast & Rules.R:
		r.position.y -= bounce * (2 if action == "big_key" else 10)
		var tilt := .19 if action == "sorry" else (-.15 if action == "accuse" else 0.0)
		cutout(c,Rules.R,r,tilt+.05*bounce,origin)
		if int(props.aprons) & Rules.R: _apron(c,r.position+Vector2(84,76))
		if props.key == Rules.R:
			c.draw_texture_rect(KEY,Rect2(r.position+Vector2(76,72),Vector2(92,63)),false)
	if place == "post":
		c.draw_texture_rect_region(POST,Rect2(0,140,225,40),Rect2(746,1150,540,96))
	if cast & Rules.G:
		g.position.y -= bounce * (13 if action == "bell" else 6)
		cutout(c,Rules.G,g,.12*bounce+(-.22 if action == "accuse" else 0.0),origin)
		if int(props.aprons) & Rules.G: _apron(c,g.position+Vector2(55,76))
		if props.key == Rules.G:
			c.draw_texture_rect(KEY,Rect2(g.position+Vector2(40,94),Vector2(55,38)),false)
		if props.mailbag and place == "post":
			var bag_at := g.position+Vector2(6,63)
			if cast == Rules.BOTH: bag_at = bag_at.lerp(Vector2(157,68),lift)
			c.draw_texture_rect_region(MAIL,Rect2(bag_at,Vector2(52,68)),Rect2(625,96,678,883))
	if (int(props.bag) & cast) != 0:
		if not props.eaten:
			var x := 355.0 if props.bag == Rules.G else 146.0
			if action == "handover": x = lerpf(x,146,lift)
			c.draw_texture_rect_region(STASH,Rect2(x,110,57,64),Rect2(19,6,217,244))
		else:
			c.draw_texture_rect(WRAP,Rect2(256,145,119,30),false)
	if action == "bite_r" or action == "bite_g":
		var mouth := r.position+Vector2(111,56) if action == "bite_r" else g.position+Vector2(115,108)
		mouth = mouth.lerp(Vector2(350,123),lift)
		mouth.y -= bounce * 9.0
		c.draw_texture_rect(BREAD,Rect2(mouth,Vector2(57,39)),false)
		c.draw_texture_rect(WRAP,Rect2(mouth+Vector2(-9,19),Vector2(77,20)),false)
	elif action in ["one_rag","wipe","dishes"]:
		var cloth_x := 197.0 + 28.0*bounce
		if action == "wipe": cloth_x = lerpf(155.0,275.0,lift)
		if action == "dishes": cloth_x = lerpf(266.0,145.0,lift)
		c.draw_texture_rect_region(Truck.texture("room"),Rect2(cloth_x,118,62,53),Rect2(690,1210,210,180))
	if place == "show" and print_texture and cast & Rules.G:
		c.draw_set_transform(origin+Vector2(74*lift,-9*bounce))
		c.draw_rect(Rect2(170,81,147,76),SHADOW)
		c.draw_rect(Rect2(168,78,147,76),Color("fffbf0"))
		c.draw_texture_rect(print_texture,Rect2(173,83,137,54),false)
	c.draw_set_transform(Vector2.ZERO)
