extends Button
## Each entry is a physical copy. Rects describe the front edge in desk units.
const ORDER:=[6,3,1,2,4,7,5,8,9,10]
# Left, length, thickness, visible depth, angle in degrees. Indexed by catalogue number.
const CUTS:=[
	[276,383,85,45,-.35], [221,449,60,54,.3], [226,461,46,58,.25],
	[207,493,95,60,0.], [229,409,77,44,-.4], [251,420,92,59,-.65],
	[260,370,69,59,.5], [282,397,45,43,-.5], [209,490,108,62,.3],
	[230,457,65,57,0.]]
const TYPE=preload("res://modules/restaurant/assets/fonts/noto_serif_sc.ttf")
const FIBRE=preload("res://scripts/ui/paper_fibre.gd").MASK
const Plates=preload("res://scripts/bookshop/plates.gd")
const FOIL=Color("efd194")
const PAPER=Color("fff3d6")
const INK=Color("37291d")
var number:int
var dye:Color
var depth:Vector2
var rest:Vector2
var top_plate:Texture2D
var bottom:bool
var slide:Tween

func bind_copy(n:int,title:String,cloth:Color,y:float,row:int)->void:
	number=n
	name="SpineS%02d"%n
	accessibility_name=title
	mouse_default_cursor_shape=CURSOR_POINTING_HAND
	set_meta("owns_interaction_feedback",true)
	for state in ["normal","hover","pressed","disabled","focus"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var cut:Array=CUTS[n-1]
	size=Vector2(cut[1],cut[2])
	depth=Vector2(cut[3],-cut[3]*(1.18 if row==0 else .95))
	rest=Vector2(cut[0],y)
	position=rest
	pivot_offset=size*.5
	rotation_degrees=cut[4]
	dye=cloth
	if n in [3,8]:dye=Color("efe3c6").lerp(cloth,.16)
	if row==0:top_plate=Plates.load_plate("S%02d"%n)
	bottom=row==4
	var margin:float=[48,38,39,65,56,56,42,34,71,37][n-1]
	var label:=Label.new()
	label.name="SpineTitle"
	label.mouse_filter=MOUSE_FILTER_IGNORE
	label.text=title
	label.position=Vector2(margin,-1)
	label.size=Vector2(size.x-margin*2,size.y)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color",INK if n in [3,8] else PAPER)
	if n in [1,4,6,9,10]:
		var face_variant:=FontVariation.new()
		face_variant.base_font=TYPE
		face_variant.variation_embolden=.43
		label.add_theme_font_override("font",face_variant)
	var face:=label.get_theme_font("font")
	var pt:=30 if n==6 else (25 if size.y>=65 else 21)
	while pt>16 and face.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>label.size.x-4:pt-=1
	label.add_theme_font_size_override("font_size",pt)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_child(label)

func extract(offset:Vector2,instant:=false)->void:
	if slide and slide.is_valid():slide.kill()
	if instant:
		position=rest+offset
	else:
		slide=create_tween()
		slide.tween_property(self,"position",rest+offset,.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func outline()->PackedVector2Array:
	var right:=Vector2(size.x,0)
	return PackedVector2Array([Vector2.ZERO,depth,right+depth,size+depth,size,Vector2(0,size.y)])

func _has_point(point:Vector2)->bool:
	# Keep the original contact area while a book slides forward.
	var rim:=outline()
	return Geometry2D.is_point_in_polygon(point,rim) or Geometry2D.is_point_in_polygon(point+(position-rest).rotated(-rotation),rim)

func stroke(a:Vector2,b:Vector2,c:Color,weight:=1.)->void:
	draw_line(a,b,c,weight,true)

func band(x:float,w:float,c:Color)->void:
	draw_rect(Rect2(x,1,w,size.y-2),c)

func rib(x:float)->void:
	band(x-5,11,Color("1b100a70"))
	band(x-5,8,dye.lightened(.08))
	band(x-5,2,Color("fffad85c"))
	band(x+3,2,Color("1a0c0860"))

func _draw()->void:
	var w:=size.x
	var h:=size.y
	var right:=Vector2(w,0)
	var foot:=Vector2(0,h)
	var board:=2. if number in [3,8] else 5.
	var rim:=outline()
	for i in range(rim.size()):rim[i]+=Vector2(3,6)
	for i in 3:
		draw_colored_polygon(rim,Color("36201315"))
		for j in range(rim.size()):rim[j]-=Vector2(1,2)
	if bottom:
		for i in 5:
			draw_rect(Rect2(-5+i*2,h-6, w+21-i*4,22-i*3),Color("45250d10"))
	# Exposed boards, hinge, and tipped-in print on the top copy.
	draw_colored_polygon([Vector2.ZERO,depth,right+depth,right],dye.lightened(.13))
	stroke(depth,right+depth,dye.darkened(.24),2)
	stroke(depth*.073,right+depth*.073,Color("1c0f084f"),2)
	stroke(depth*.106,right+depth*.106,Color("fff3c657"),1.5)
	if top_plate:
		draw_set_transform_matrix(Transform2D(depth/510.,right/710.,Vector2.ZERO))
		var photo:=Rect2(66,208,402,390) if number==6 else Rect2(54,271,426,320)
		draw_rect(photo.grow(4),FOIL)
		if number==6:
			draw_texture_rect_region(top_plate,photo,Rect2(12,48,576,558),Color("e7d7ae"))
		else:draw_texture_rect(top_plate,photo,false)
		var title_pt:=29
		while title_pt>15 and TYPE.get_string_size(accessibility_name,HORIZONTAL_ALIGNMENT_LEFT,-1,title_pt).x>430:title_pt-=1
		draw_string(TYPE,Vector2(36,158),accessibility_name,HORIZONTAL_ALIGNMENT_CENTER,438,title_pt,PAPER)
		for y:int in [81,677]:draw_rect(Rect2(51,y,430,2),FOIL)
		draw_set_transform(Vector2.ZERO,0)
	# Page block sits inside the boards. Shorter strokes show the signatures.
	draw_colored_polygon([right,right+depth,size+depth,size],dye.darkened(.22))
	var a:=right+Vector2(0,board)
	var edge:=depth*.91
	var paper:=Color("e4cea5") if number in [4,9,10] else Color("f6e7c8")
	var block:=Vector2(0,h-board*2)
	draw_colored_polygon([a,a+edge,a+edge+block,a+block],paper)
	stroke(a+Vector2(0,2),a+edge+Vector2(0,2),Color("62381164"),4)
	for i in range(6,int(block.y),4):
		var line:=a+Vector2(0,i)
		stroke(line+edge*(.05*(i%7)),line+edge*(1.-.04*(i%5)),Color("79532b49"),1.3)
	if number in [6,9]:
		var tie:=size+depth*.57-Vector2(0,h*.44)
		draw_colored_polygon([tie,tie+Vector2(13,-12),tie+Vector2(26,49),tie+Vector2(16,45),tie+Vector2(11,56)],Color("a14b36"))
		stroke(tie+Vector2(10,-8),tie+Vector2(21,46),Color("eb9c66"),1.5)
	# Curved shoulders and highlights on the cloth.
	var bow:=2. if board<3 else 6.
	var front:=PackedVector2Array([Vector2.ZERO,right,right+Vector2(bow*.65,5),right+Vector2(bow,h*.29),
		right+Vector2(bow,h*.72),size+Vector2(bow*.65,-5),size,foot,Vector2(-bow*.65,h-5),
		Vector2(-bow,h*.78),Vector2(-bow,h*.25),Vector2(-bow*.65,5)])
	draw_colored_polygon(front,dye)
	match number:
		6:
			for x:float in [15.,w-17,42.,w-44]:band(x,2,FOIL)
			for x:float in [28.,w-29]:rib(x)
			for y:float in [15.,h-16]:
				stroke(Vector2(104,y),Vector2(w-104,y),FOIL)
				draw_circle(Vector2(w*.5,y),3.5,FOIL)
		3:
			for i in 3:
				var p:=Vector2(7+i*8,12+(i%2)*9)
				stroke(p,p+Vector2(6,3),Color("425a60"),2)
				stroke(p+Vector2(6,3),p+Vector2(11,-2),Color("425a60"),2)
			for i in 3:band(w-12-i*6,3,Color("51666b"))
		1,9:
			for x:float in [0.,w-41]:
				band(x,41,Color("664337"))
				for i in [5,32,36]:band(x+i,1.6,FOIL)
			if number==9:
				for x:float in [52.,w-52]:rib(x)
		2:
			for i in 6:
				var p:=Vector2(12+i*6,0)
				stroke(p,p+Vector2(-12,13),FOIL,2)
				stroke(size-p,size-p+Vector2(12,-13),FOIL,2)
		4:
			for x:float in [9.,47.,w-12,w-50]:band(x,3,FOIL)
			for x:float in [28.,w-29]:
				for i in 4:
					var p:=Vector2(x,18+i*19)
					draw_colored_polygon([p+Vector2.UP*7,p+Vector2.RIGHT*6,p+Vector2.DOWN*7,p+Vector2.LEFT*6],FOIL)
		5:
			for x:float in [8.,w-38]:
				for i in 6:
					for j in 3:
						if (i+j)%2==0:draw_rect(Rect2(x+10*j,8+i*10,10,10),PAPER)
		7:
			for x:float in [20.,w-20]:
				draw_circle(Vector2(x,h*.54),10,FOIL)
				stroke(Vector2(x,h*.54-13),Vector2(x+8,h*.54-18),PAPER,4)
		8:
			for i in 5:
				for x:float in [0.,w-10]:
					draw_rect(Rect2(x,i*9,10,7),Color("855047") if i%2 else Color("536772"))
		10:
			for x:float in [10.,18.,w-18,w-10]:band(x,2,Color("dba773"))
	draw_texture_rect(FIBRE,Rect2(Vector2.ZERO,size),false,Color(1,1,1,.85))
	# Narrow diffuse reflection and a rolled underside, continuous across the tooling.
	for i in 9:
		draw_rect(Rect2(-1,4+i*h*.025,w+2,h*.025),Color(1,.94,.75,(9-i)*.011))
		draw_rect(Rect2(-1,h-(i+1)*h*.027,w+2,h*.027),Color(.12,.06,.02,(9-i)*.022))
	draw_rect(Rect2(0,0,w,3),Color("2d140c50"))
	draw_rect(Rect2(-1,4,w+2,2),Color("fff5ca46"))
	draw_rect(Rect2(0,h-4,w,4),Color("160e0b48"))

