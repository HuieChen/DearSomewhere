extends Button
## Each entry is a physical copy. Rects describe the front edge in desk units.
const ORDER:=[6,3,1,2,4,10]
# Left, length, thickness, visible depth, angle in degrees. Indexed by catalogue number.
const CUTS:=[
	[276,383,64,45,-.35], [221,449,53,54,.3], [226,461,43,58,.25],
	[207,493,78,60,0.], [229,409,77,44,-.4], [251,420,88,59,-.65],
	[260,370,69,59,.5], [282,397,45,43,-.5], [209,490,108,62,.3],
	[230,457,57,57,0.]]
const TYPE=preload("res://modules/restaurant/assets/fonts/noto_serif_sc.ttf")
const FIBRE=preload("res://scripts/ui/paper_fibre.gd").MASK
const Jacket=preload("res://scripts/bookshop/press_jacket.gd")
const FOIL=Jacket.GOLD
const PAPER=Jacket.IVORY
const INK=Color("37291d")
var number:int
var dye:Color
var depth:Vector2
var rest:Vector2
var bottom:bool
var face_only:=false
var slide:Tween

func bind_copy(n:int,title:String,author:String,en:bool,y:float,row:int,is_bottom:bool)->void:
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
	dye=Jacket.paper(n)
	if not face_only:
		var board:=Jacket.new()
		board.imprint(n,title,author,en)
		var slope:=Node2D.new()
		slope.transform=Transform2D(depth/board.size.x,Vector2(size.x/board.size.y,0),Vector2.ZERO)
		slope.add_child(board)
		add_child(slope)
	bottom=is_bottom
	var margin:float=[48,38,39,65,56,56,42,34,71,37][n-1]
	var label:=Label.new()
	label.name="SpineTitle"
	label.mouse_filter=MOUSE_FILTER_IGNORE
	label.text=title
	label.position=Vector2(margin,-1)
	label.size=Vector2(size.x-margin*2,size.y)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color",PAPER)
	if n in [1,4,6,10]:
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
		slide.tween_property(self,"position",rest+offset,.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func outline()->PackedVector2Array:
	var right:=Vector2(size.x,0)
	return PackedVector2Array([Vector2.ZERO,depth,right+depth,size+depth,size,Vector2(0,size.y)])

func _has_point(point:Vector2)->bool:
	# Keep the original contact area while a book slides forward.
	var rim:=outline()
	return Geometry2D.is_point_in_polygon(point,rim) or Geometry2D.is_point_in_polygon(point+(position-rest).rotated(-rotation),rim)

func stroke(a:Vector2,b:Vector2,c:Color,weight:=1.)->void:
	draw_line(a,b,c,weight,true)

func _draw()->void:
	var w:=size.x
	var h:=size.y
	var right:=Vector2(w,0)
	var board:=2. if number==3 else 5.
	if not face_only:
		var rim:=outline()
		for i in range(rim.size()):rim[i]+=Vector2(3,6)
		for i in 3:
			draw_colored_polygon(rim,Color("36201315"))
			for j in range(rim.size()):rim[j]-=Vector2(1,2)
		# Exposed boards, hinge, and tipped-in print on the top copy.
		draw_colored_polygon([Vector2.ZERO,depth,right+depth,right],dye.lightened(.13))
		stroke(depth,right+depth,dye.darkened(.24),2)
		stroke(depth*.073,right+depth*.073,Color("1c0f084f"),2)
		stroke(depth*.106,right+depth*.106,Color("fff3c657"),1.5)
		# Page block sits inside the boards. Shorter strokes show the signatures.
		draw_colored_polygon([right,right+depth,size+depth,size],dye.darkened(.22))
		var a:=right+Vector2(0,board)
		var edge:=depth*.91
		var paper:=Color("e4cea5") if number in [4,10] else Color("f6e7c8")
		var block:=Vector2(0,h-board*2)
		draw_colored_polygon([a,a+edge,a+edge+block,a+block],paper)
		stroke(a+Vector2(0,2),a+edge+Vector2(0,2),Color("62381164"),4)
		for i in range(6,int(block.y),4):
			var line:=a+Vector2(0,i)
			stroke(line+edge*(.05*(i%7)),line+edge*(1.-.04*(i%5)),Color("79532b49"),1.3)
	# A strip from the same town book wraps over the spine of each copy.
	var id:int=Jacket.STOCK[number-1]
	var cut:Rect2=Jacket.Binding.BOARDS[id]
	cut.position+=cut.size*Vector2(.10,.18)
	cut.size*=Vector2(.8,.17)
	draw_texture_rect_region(Jacket.Binding.COVERS[id],Rect2(Vector2.ZERO,size),cut,Color(Jacket.Binding.TINT[id]))
