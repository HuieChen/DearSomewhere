extends RefCounted
## All positions are paper cutout positions on one 460 × 180 stage.
## The print and the live panel both render the same stage at the same pose.
const Rules := preload("res://scripts/puzzles/comic_rules.gd")
const Truck := preload("res://modules/restaurant/assets/truck_art.gd")
const POST := preload("res://assets/authoring/post_office_20261120/post_office_base_no_clock.png")
const CardInk := preload("res://scripts/campaign/music_card_ink.gd")
const GULL := preload("res://assets/authoring/paper_comic_20261213/gull.png")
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

# Ink bounds of the transparent print. The feet and the beak stay in the
# same local coordinates on the palette, in a frame, and in a photograph.
const GULL_INK := Rect2(144,154,958,992)

static func cutout(c: CanvasItem, actor: int, box: Rect2, tilt := 0.0, origin := Vector2.ZERO, away:=false) -> void:
	var center := origin + box.get_center()
	if actor == Rules.R:
		var ink := CardInk.raccoon()
		var extent := Vector2(box.size.y * 263 / 274, box.size.y)
		var rect := Rect2(-extent * .5,extent)
		c.draw_set_transform(center,tilt)
		c.draw_texture_rect(ink,Rect2(rect.position+Vector2(2,4),extent),false,SHADOW)
		c.draw_texture_rect(ink,rect,false)
	else:
		var size := GULL_INK.size * minf(box.size.x / GULL_INK.size.x,box.size.y / GULL_INK.size.y)
		var dst := Rect2(-size * .5,size)
		c.draw_set_transform(center,tilt,Vector2(-1,1) if away else Vector2.ONE)
		c.draw_texture_rect_region(GULL,Rect2(dst.position+Vector2(2,3),size),GULL_INK,SHADOW)
		c.draw_texture_rect_region(GULL,dst,GULL_INK)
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
			c.draw_rect(Rect2(rect.position+rect.size*Vector2(0,.79),rect.size*Vector2(1,.21)),Color("eed296"))
			for line in 2:
				var surf:=PackedVector2Array()
				for i in 47:surf.append(rect.position+rect.size*Vector2(i/46.0,.78+sin(i*.41)*.027-line*.09))
				c.draw_polyline(surf,Color("fdf5dcba"),maxf(1.0,rect.size.y*.022),true)
		"blame":
			c.draw_texture_rect_region(POST,rect,Rect2(2630,407,2100,822))
		"show":
			c.draw_texture_rect_region(POST,rect,Rect2(655,395,1960,767))
		"":
			c.draw_rect(rect,Color("eddcbc"))
			c.draw_texture_rect(PAPER,rect,false)
		_:
			c.draw_texture_rect_region(POST,rect,Rect2(40,228,2440,955))
	# A faint paper wash only on the set. Keep the character ink untouched.
	c.draw_rect(rect,Color("fff3dc2d"))

static func sticker(c: CanvasItem, place:String, rect:Rect2)->void:
	backdrop(c,place,rect)
	var m:=rect.get_center()
	match place:
		"bag":c.draw_texture_rect_region(STASH,Rect2(m-Vector2(23,26),Vector2(46,52)),Rect2(19,6,217,244))
		"beach":c.draw_texture_rect(BREAD,Rect2(m-Vector2(31,20),Vector2(62,40)),false)
		"blame":
			c.draw_texture_rect(WRAP,Rect2(m-Vector2(42,8),Vector2(84,24)),false)
			for i in 4:c.draw_circle(m+Vector2(10*i-14,-12+i%2*5),3,Color("a35f2e"))
		"show":c.draw_texture_rect_region(CAMERA,Rect2(m-Vector2(30,24),Vector2(60,48)),CASE)
		"key":c.draw_texture_rect(KEY,Rect2(m-Vector2(32,22),Vector2(64,44)),false)
		"post":c.draw_texture_rect_region(MAIL,Rect2(m-Vector2(20,26),Vector2(40,52)),Rect2(625,96,678,883))

static func _apron(c: CanvasItem, at: Vector2) -> void:
	# The check is sampled from the wrapper by the gull, not painted over the animal's face.
	var shape := PackedVector2Array([at+Vector2(-14,0),at+Vector2(14,0),at+Vector2(21,44),at+Vector2(-21,44)])
	var patch := PackedVector2Array()
	for p: Vector2 in [Vector2(100,25),Vector2(129,25),Vector2(131,75),Vector2(99,75)]:
		patch.append(p/WRAP.get_size())
	c.draw_colored_polygon(shape,Color("f5d3a7"),patch,WRAP)
	c.draw_line(at+Vector2(-15,13),at+Vector2(15,13),Color("ffebc7"),3)
	c.draw_rect(Rect2(at+Vector2(-9,20),Vector2(18,14)),Color("fff3d2"))

static func _foot_shadow(c: CanvasItem, at: Vector2, span: float) -> void:
	# Ground the feet on the set, leaving the palette stickers flat.
	c.draw_set_transform(at,0.0,Vector2(1,.12))
	c.draw_circle(Vector2.ZERO,span,Color("44271940"),true,-1.0,true)

static func draw_panel(c: CanvasItem, frame: Dictionary, bounce: float, print_texture: Texture2D = null, origin := Vector2.ZERO, lift := 0.0) -> void:
	c.draw_set_transform(origin)
	var place: String = frame.place
	var action: String = frame.action
	var cast: int = frame.cast
	var props: Dictionary = frame.props
	backdrop(c,place,STAGE)
	var r := Rect2(44,27,141,147)
	var g := Rect2(266,32,148,141)
	if place == "show":
		r.position.x=9
		g.position.x=299
	elif place == "blame":
		r.position.x=74
		g.position.x=294
	elif place == "bag":
		g.position.x=243
	if place == "post":
		r.position += Vector2(-7,-10)
	if action == "sorry":
		r.position.y -= 7
	if cast & Rules.R:
		_foot_shadow(c,origin+r.position+Vector2(88,144),46)
		r.position.y -= bounce * (2 if action == "big_key" else 10)
		var tilt := .19 if action == "sorry" else (-.15 if action == "accuse" else 0.0)
		cutout(c,Rules.R,r,tilt+.05*bounce,origin)
		if int(props.hired) & Rules.R: _apron(c,r.position+Vector2(84,76))
		if props.key == Rules.R:
			c.draw_texture_rect(KEY,Rect2(r.position+Vector2(76,72),Vector2(92,63)),false)
	if place == "post":
		c.draw_texture_rect_region(POST,Rect2(0,140,225,40),Rect2(746,1150,540,96))
	if cast & Rules.G:
		_foot_shadow(c,origin+g.position+Vector2(60,138),50)
		g.position.y -= bounce * (13 if action == "bell" else 6)
		var lean := .06*bounce + (.11 if action == "accuse" else 0.0)
		cutout(c,Rules.G,g,lean,origin,action=="bite_r")
		if props.key == Rules.G:
			var beak := g.get_center() + Vector2(-60,-54).rotated(lean)
			c.draw_set_transform(origin+beak,lean+.94)
			c.draw_texture_rect(KEY,Rect2(-10,-9,53,36),false)
		c.draw_set_transform(origin)
		if props.mailbag and place == "post":
			var bag_at := g.position+Vector2(-24,60)
			if cast == Rules.BOTH: bag_at = bag_at.lerp(Vector2(157,68),lift)
			c.draw_texture_rect_region(MAIL,Rect2(bag_at,Vector2(52,68)),Rect2(625,96,678,883))
	if (int(props.bag) & cast) != 0:
		if not props.eaten:
			var x := 224.0 if props.bag == Rules.G else 146.0
			if action == "handover": x = lerpf(x,146,lift)
			c.draw_texture_rect_region(STASH,Rect2(x,110,57,64),Rect2(19,6,217,244))
		elif action not in ["bite_r","bite_g"]:
			c.draw_texture_rect(WRAP,Rect2(180,141,98,25),false)
	if action == "bite_r" or action == "bite_g":
		var raccoon:=action=="bite_r"
		var mouth:=r.position+Vector2(99,54) if raccoon else g.position+Vector2(9,21)
		var food:=mouth+Vector2(-6 if raccoon else -55,-6)
		food=food.lerp(Vector2(199,117),lift)
		c.draw_texture_rect(BREAD,Rect2(food,Vector2(61,41)),false)
		c.draw_texture_rect(WRAP,Rect2(food+Vector2(-4,24),Vector2(68,17)),false)
		for i in 4:
			c.draw_circle(mouth+Vector2(6*i-11,14+9*i),2.4+(i%2),Color("b87736"),true,-1,true)
	elif action in ["one_rag","wipe","dishes"]:
		var cloth_x := 197.0 + 28.0*bounce
		if action == "wipe": cloth_x = lerpf(155.0,275.0,lift)
		if action == "dishes": cloth_x = lerpf(266.0,145.0,lift)
		c.draw_texture_rect_region(Truck.texture("room"),Rect2(cloth_x,118,62,53),Rect2(690,1210,210,180))
	if place == "show" and action in ["sorry","beak","portrait","glare","no_proof"] and print_texture and cast & Rules.G:
		c.draw_set_transform(origin+Vector2(24*lift,-9*bounce))
		c.draw_rect(Rect2(149,55,174,85),SHADOW)
		c.draw_rect(Rect2(147,52,174,85),Color("fffbf0"))
		c.draw_texture_rect(print_texture,Rect2(153,58,162,63),false)
	c.draw_set_transform(Vector2.ZERO)
