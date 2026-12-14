extends RefCounted
## All positions are paper cutout positions on one 460 × 180 stage.
## The carton comes from the same print as the empty boxes under the tree.
const Rules := preload("res://scripts/puzzles/comic_rules.gd")
const Truck := preload("res://modules/restaurant/assets/truck_art.gd")
const CardInk := preload("res://scripts/campaign/music_card_ink.gd")
const GULL := preload("res://assets/authoring/paper_comic_20261213/gull.png")
const STASH := preload("res://assets/food_stash/stash_objects.png")
const SHADOW := Color("42291850")
const Bitmap := preload("res://scripts/rebuild/authored_bitmap.gd")
const TREE := "res://assets/faefever_v2/backgrounds/BG_chess_stall.png"
const STAGE := Rect2(0,0,460,180)

# Ink bounds of the transparent print. The feet and the beak stay in the
# same local coordinates on the palette, in a frame, and in a photograph.
const GULL_INK := Rect2(144,154,958,992)

static func cutout(c: CanvasItem, actor: int, box: Rect2, tilt := 0.0, origin := Vector2.ZERO) -> void:
	var center := origin + box.get_center()
	if actor == Rules.R:
		var ink := CardInk.raccoon()
		var extent := ink.get_size()*minf(box.size.x/ink.get_width(),box.size.y/ink.get_height())
		var rect := Rect2(-extent * .5,extent)
		c.draw_set_transform(center,tilt)
		c.draw_texture_rect(ink,Rect2(rect.position+Vector2(2,4),extent),false,SHADOW)
		c.draw_texture_rect(ink,rect,false)
	else:
		var size := GULL_INK.size * minf(box.size.x / GULL_INK.size.x,box.size.y / GULL_INK.size.y)
		var dst := Rect2(-size * .5,size)
		c.draw_set_transform(center,tilt)
		c.draw_texture_rect_region(GULL,Rect2(dst.position+Vector2(2,3),size),GULL_INK,SHADOW)
		c.draw_texture_rect_region(GULL,dst,GULL_INK)
	c.draw_set_transform(origin)

static func backdrop(c:CanvasItem,place:String,rect:Rect2)->void:
	if place in ["stall","window","bell"]:
		c.draw_texture_rect_region(Truck.texture("window_noon"),rect,Rect2(0,119,456,178))
		var crop:=Rect2(100,133,2350,920)
		if place=="window":crop=Rect2(45,483,2220,869)
		elif place=="bell":crop=Rect2(1030,344,1450,567)
		c.draw_texture_rect_region(Truck.texture("room"),rect,crop)
	else:
		c.draw_texture_rect_region(Bitmap.texture(TREE),rect,Rect2(0,204,1672,654))
	c.draw_rect(rect,Color("f4deb83a"))

static func _chip(c:CanvasItem,at:Vector2,angle:float,length:float)->void:
	var end:=at+Vector2.from_angle(angle)*length
	c.draw_line(at+Vector2(1,2),end+Vector2(1,2),Color("713d21"),10,true)
	c.draw_line(at,end,Color("c87d31"),9,true)
	c.draw_line(at-Vector2(0,1),end-Vector2(0,1),Color("ffcd56"),6,true)

static func _carton(c:CanvasItem,at:Vector2,full:bool)->void:
	var region:=Rect2(262,8,244,239)
	var box:=Rect2(at-Vector2(30,56),Vector2(60,59))
	c.draw_texture_rect_region(STASH,Rect2(box.position+Vector2(1,3),box.size),region,SHADOW)
	c.draw_texture_rect_region(STASH,box,region)
	if full:
		for i in 5:
			_chip(c,at+Vector2((i-2)*8,-43),-PI*.5+(i-2)*.13,29+(i%2)*9)

static func _ring(c:CanvasItem,at:Vector2,active:bool)->void:
	c.draw_circle(at,25,Color("654633"),true,-1,true)
	c.draw_circle(at-Vector2(1,1),22,Color("cf9350"),true,-1,true)
	c.draw_circle(at,13,Color("894b30"),true,-1,true)
	c.draw_circle(at-Vector2(1,2),11,Color("e6bb66"),true,-1,true)
	if active:
		for i in [-1,1]:
			for y in [-1,0,1]:
				var ray:=Vector2(i,y*.5).normalized()
				c.draw_line(at+ray*30,at+ray*43,Color("773f27"),3.5,true)

static func action_icon(c:CanvasItem,key:String,box:Rect2)->void:
	var at:=box.get_center()
	match key:
		"take":
			c.draw_texture_rect_region(STASH,Rect2(at+Vector2(-33,-16),Vector2(42,41)),Rect2(262,8,244,239))
			_chip(c,at+Vector2(-9,-7),-.51,47)
		"pass":
			_chip(c,at+Vector2(-43,0),0,45)
			c.draw_polyline([at+Vector2(7,0),at+Vector2(46,0)],Color("85502d"),4,true)
			c.draw_polyline([at+Vector2(33,-12),at+Vector2(46,0),at+Vector2(33,12)],Color("85502d"),4,true)
		"bite":
			_chip(c,at+Vector2(-27,8),-.44,34)
			for p:Vector2 in [Vector2(17,-14),Vector2(12,3),Vector2(29,-3)]:
				c.draw_circle(at+p,3.5,Color("c78830"))
		"split":
			_chip(c,at+Vector2(-42,-4),.36,34)
			_chip(c,at+Vector2(8,8),-.36,35)

static func _ground(c:CanvasItem,at:Vector2)->void:
	c.draw_set_transform(at,0,Vector2(1,.12))
	c.draw_circle(Vector2.ZERO,50,SHADOW,true,-1,true)

# The sticker selects who acts. Show the other animal if it receives the
# fry or already has it, without adding a second sticker or changing the plot.
static func visible_cast(frame:Dictionary)->int:
	if frame.action in ["waiting","no_scene"]:return int(frame.cast)
	return int(frame.cast) | int(frame.props.holder)

static func _pass_mark(c:CanvasItem,holder:int)->void:
	var direction:=1 if holder==Rules.G else -1
	var mid:=Vector2(222,23)
	var tip:=mid+Vector2(21*direction,0)
	var tail:=mid-Vector2(21*direction,0)
	var head:=PackedVector2Array([tip-Vector2(11*direction,10),tip,tip-Vector2(11*direction,-10)])
	for width in [7.0,3.5]:
		var pigment:=Color("ffedca") if width==7.0 else Color("743b23")
		c.draw_line(tail,tip,pigment,width,true)
		c.draw_polyline(head,pigment,width,true)

static func draw_panel(c:CanvasItem,frame:Dictionary,bounce:float,_print:Texture2D=null,origin:=Vector2.ZERO,lift:=0.0)->void:
	c.draw_set_transform(origin)
	backdrop(c,frame.place,STAGE)
	var r:=Rect2(48,26,139,144)
	var g:=Rect2(267,30,147,139)
	var action:String=frame.action
	var cast:int=frame.cast
	var holder:int=frame.props.holder
	var visible:=visible_cast(frame)
	if frame.place=="bell":_ring(c,Vector2(229,84),action=="ring")
	if visible & Rules.R:
		_ground(c,origin+Vector2(139,166))
		r.position.y-=bounce*10
		cutout(c,Rules.R,r,.08*bounce,origin)
	if visible & Rules.G:
		_ground(c,origin+Vector2(334,166))
		g.position.y-=bounce*13
		cutout(c,Rules.G,g,-.09*bounce,origin)
	if frame.place in ["stall","window","tree"]:
		if frame.place!="tree" or (int(frame.props.loot)&cast)!=0:
			var location:=Vector2(228,168)
			if action=="stolen":location=location.lerp(Vector2(184 if cast==Rules.R else 277,145),1.0-lift)
			_carton(c,location,action!="share")
		if action=="share":
			_chip(c,Vector2(157,81),-.32,45)
			_chip(c,Vector2(259,53),.25,39)
	elif frame.place!="bell":
		_carton(c,Vector2(229,168),false)
		if action=="halves":
			_chip(c,Vector2(157,81),-.32,25)
			_chip(c,Vector2(277,53),.25,17)
		elif action=="gulp":
			for i in 3:c.draw_circle(Vector2((168 if cast==Rules.R else 293)+i*4,84+i*6),2.6,Color("df952b"))
		elif not frame.props.eaten and action not in ["waiting","no_scene"]:
			# Anchor the near end to Siri's raised paw, the far end to Gull's bill.
			var left:=r.get_center()+Vector2(55,-2).rotated(.08*bounce)
			var right:=g.get_center()+Vector2(-62,-53).rotated(-.09*bounce)-Vector2.from_angle(-.20)*44
			var at:=left if holder==Rules.R else (right if holder==Rules.G else Vector2(207,112))
			if action in ["for_g","for_r","returned"]:
				_pass_mark(c,holder)
				at=at.lerp(right if holder==Rules.R else left,lift)
			_chip(c,at,-.20,44)
	c.draw_set_transform(Vector2.ZERO)
