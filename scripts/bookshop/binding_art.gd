extends Control
## Open volumes, in the reader's 1600 x 900 coordinates. All ornaments are
## printer's rules and ink strokes. The only sampled texture is stationery.
const Jacket=preload("res://scripts/bookshop/jackets.gd")
const FIBRE=preload("res://scripts/ui/paper_fibre.gd").MASK
const Kind=Jacket.Art
const RED=Color("983f30")
var id:String
var kind:int
var case_color:Color
var paper:Color
var ink:Color
var accent:Color
var age:float
var simple:bool
var grain:int
var edge:int
var top:int
enum Finish { LAID, LINEN, BAST, PULP, WOVE }
var finish:int
var pitch:float
var strength:float
var surface:ColorRect
var ledger:=false
var rng:=RandomNumberGenerator.new()

func bind(key:String,title:String,year:int,plain:bool,english:bool)->void:
	id=key
	name="OpenVolume"
	mouse_filter=MOUSE_FILTER_IGNORE
	grain=(id+"-"+str(year)).hash()
	kind=Jacket.family_for(key)
	if id.begins_with("S"):kind=-1
	if id in ["028","029","040"]:kind=Kind.COLUMN
	if id in ["008","014","015","093"] and not english:kind=Kind.THREAD
	age=clampf((2026-year)/175.0,0.0,1.0) if year>0 else (.86 if kind==Kind.THREAD else .035)
	if id=="S09":age=.62
	finish=[Finish.WOVE,Finish.LINEN,Finish.BAST,Finish.LAID,Finish.BAST,Finish.PULP,Finish.PULP,Finish.WOVE,Finish.LINEN][kind] if kind>=0 else [3,4,2,3,1,0,2,4,0,1][int(id.right(2))-1]
	if id in ["010","008","014","015","093"]:finish=Finish.BAST
	if id in ["025","016","007"]:finish=Finish.LAID
	if id=="096":finish=Finish.WOVE
	if id=="097":finish=Finish.LAID
	case_color=Jacket.cloth_for(id,title,age)
	simple=plain
	var palette:Array={
		-1:["fffae8","355b6a",166,54],Kind.ROOFS:["fff6e5","755039",163,51],
		Kind.GARDEN:["fff9e8","365c46",164,47],Kind.THREAD:["fcf1d6","334a56",153,35],
		Kind.COLUMN:["fff5e2","843e39",161,34],Kind.WATER:["faf9ee","30616a",181,72],
		Kind.SHOUT:["fff6dd","9b3923",172,62],Kind.NOIR:["f8f1da","8a3225",176,45],
		Kind.PASTURE:["fff7e6","7b4d32",158,62],Kind.ORBIT:["faf7ea","324769",168,53]
	}[kind]
	var tints:=["fff5df","fffaf2","f9f6df","f9eed9","f6faf7"]
	var fresh:=Color(palette[0]).lerp(Color(tints[finish]),.61)
	if kind==-1:
		fresh=Color(["f9ebd4","f2f6e9","eef5f6","fff4d8","f2eee6","faf3e6","f1f5dc","ffefea","fff5e4","f1eee7"][int(id.right(2))-1])
	if id=="096":fresh=Color("e8f5f2")
	if id=="029":fresh=Color("ffeae0")
	if id=="015":fresh=Color("fff2cd")
	paper=fresh.lerp(Color("ebc47a" if finish!=Finish.BAST else "e9c77e"),age*.54)
	accent=Color(palette[1])
	edge=palette[2]
	top=palette[3]
	ink=Color("28211b").lerp(accent,.15)
	pitch=.81+float(grain%49)/100.
	strength=(.45+float(grain%19)/100.)*(.85+.38*age)
	if plain:
		paper=Color("fff9e9")
		accent=Color("524337")

func register_book(screen:String)->void:
	ledger=true
	id=screen
	name="ShopRegister"
	mouse_filter=MOUSE_FILTER_IGNORE
	var spec:Array={
		"guide":["3e645d","395c4a","f1f2db",Finish.BAST,.41,191,60],
		"indie":["605b43","555440","faf2de",Finish.PULP,.09,162,69],
		"counter":["7b4435","703b30","fce7bc",Finish.LAID,.72,166,41],
		"list":["795143","774137","f9edd6",Finish.LINEN,.36,166,50],
		"tools":["374954","3e514c","fcf5e1",Finish.LINEN,.15,170,44],
	}.get(id,["2e5149","2b5043","f9ebd0",Finish.LAID,.59,165,37])
	case_color=Color(spec[0])
	accent=Color(spec[1])
	paper=Color(spec[2])
	finish=spec[3]
	age=spec[4]
	edge=spec[5]
	top=spec[6]
	grain=screen.hash()
	pitch=.96+float(grain%22)*.01
	strength=.48
	kind=-1 if screen in ["indie","guide"] else Kind.ROOFS

func curvature()->float:
	return 5. if kind in [-1,Kind.THREAD,Kind.SHOUT] else 15.

func apply_stock(target:Control,n:int,flat:=true)->void:
	if simple:return
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/bookshop/page_stock.gdshader")
	var layer:=ColorRect.new()
	layer.name="PaperFibre"
	layer.mouse_filter=MOUSE_FILTER_IGNORE
	layer.material=mat
	if flat:
		layer.size=target.size.max(target.custom_minimum_size)
	else:
		surface=layer
		layer.position=Vector2(edge,top)
		layer.size=Vector2((800-edge)*2,852-top*1.59+curvature())
	target.add_child(layer)
	mat.set_shader_parameter("fibre",FIBRE)
	mat.set_shader_parameter("age",age)
	mat.set_shader_parameter("salt",float(grain%65521)/65521.)
	mat.set_shader_parameter("pitch",pitch)
	mat.set_shader_parameter("stock",finish)
	mat.set_shader_parameter("leaf",float(n))
	mat.set_shader_parameter("strength",strength)
	mat.set_shader_parameter("sheet",layer.size)
	mat.set_shader_parameter("flat_sheet",flat)
	mat.set_shader_parameter("curl",curvature())

func open_at(n:int)->void:
	if is_instance_valid(surface):surface.material.set_shader_parameter("leaf",float(n))

func header_width()->int:
	return 312 if kind in [Kind.THREAD,Kind.ORBIT] else 405

func rule(x:float,y:float,u:float,v:float,c:Color,w:=1.4)->void:
	draw_line(Vector2(x,y),Vector2(u,v),c,w,true)

func diamond(x:float,y:float,w:float,h:float,c:Color)->void:
	draw_colored_polygon(PackedVector2Array([Vector2(x-w,y),Vector2(x,y-h),Vector2(x+w,y),Vector2(x,y+h)]),c)

func sprig(origin:Vector2,angle:float,scale_by:float)->void:
	draw_set_transform(origin,angle,Vector2.ONE*scale_by)
	var stem:=PackedVector2Array()
	for i in 31:stem.append(Vector2(i*2,-.035*i*i))
	draw_polyline(stem,accent,1.6,true)
	for j in 6:
		var t:=6+j*4
		var p:=Vector2(t*2,-.035*t*t)
		var d:=Vector2(15,-(j%2)*18+5).rotated(-.02*t)
		var n:=d.orthogonal()*.3
		draw_colored_polygon(PackedVector2Array([p,p+d*.45+n,p+d,p+d*.58-n*.65]),Color(accent,.88))
	for p in [Vector2(57,-36),Vector2(67,-32),Vector2(61,-42)]:draw_circle(p,3.5,RED,true,-1,true)
	draw_set_transform(Vector2.ZERO,0)

func bird(x:float,y:float,s:float)->void:
	draw_set_transform(Vector2(x,y),-.18,Vector2.ONE*s)
	draw_colored_polygon(PackedVector2Array([Vector2(-27,-11),Vector2(-11,-10),Vector2(0,-3),Vector2(11,-13),Vector2(30,-17),Vector2(13,-9),Vector2(0,4),Vector2(-13,-6)]),accent)
	draw_set_transform(Vector2.ZERO,0)

func leaf(side:int,offset:float,c:Color)->void:
	var points:=PackedVector2Array()
	var curl:=curvature()
	for j in 2:
		for i in 25:
			var t:float=i/24.0 if j==0 else 1-i/24.0
			var arc:=curl*(1.0-sin(t*2.4))*(1.0-t)
			var y:=top+arc if j==0 else 852-top*.59+arc
			points.append(Vector2(800+side*t*(800-edge+offset),y+offset*.6))
	draw_colored_polygon(points,c)

func _draw()->void:
	rng.seed=grain
	draw_rect(Rect2(0,0,1600,900),Color("342922"))
	for i in 150:
		var x:=rng.randf_range(0,1600)
		var y:=rng.randf_range(0,900)
		rule(x-520,y+20,x+520,y-20,Color("b7896308"),rng.randf_range(1,9))
	var width:=800-edge
	var bottom:=852-top*.59
	var layers:=3 if kind==-1 else (5 if kind in [Kind.NOIR,Kind.WATER] else 11)
	var thick:=layers+10
	var case_rect:=Rect2(edge-thick,top-10,width*2+thick*2,bottom-top+thick+16)
	for i in range(9,0,-1):
		draw_rect(Rect2(case_rect.position+Vector2(0,9),case_rect.size).grow(i),Color("140d0b14"))
	draw_rect(case_rect,case_color)
	draw_rect(case_rect.grow(-4),Color("f9da964d"),false,1.6)
	for side:int in [-1,1]:
		var outer:=800+width*side
		for i in range(layers,0,-1):
			leaf(side,i,paper.darkened(.14 if i%2 else .27))
		leaf(side,0,paper)
		if not simple:
			for i in range(1,ceili(age*12)+2):
				rule(outer-i*side,top+1,outer-i*side,bottom,Color("ae632a",.065/i),2)
		for i in range(1,46):
			var shade:=pow(1.0-i/46.0,3.0)
			rule(800+i*side,top+shade*13,800+i*side,bottom+shade*13,Color("734421",shade*.16),1.2)
		if ledger:
			var center:=800+320*side
			var y:=top+121
			for a:int in [-1,1]:
				rule(center+12*a,y,center+242*a,y,Color(accent,.58))
				rule(center+12*a,y+4,center+242*a,y+4,Color(accent,.24),1.)
				diamond(center+a*243,y+2,4,4,accent)
			diamond(center,y+2,6,6,accent)
			if kind!=-1:
				for i in 2:
					var pos:=outer-side*(24+5*i)
					rule(pos,top+22,pos,bottom-24,Color(accent,.35),2.-i)
		elif not simple:ornament(side,outer,bottom)
	rule(800,top+15,800,850-top*.59+17,Color("64443088"),2)
	if simple:return
	if ledger and id=="guide":
		for y in [155,681]:
			rule(800,y-4,800,y+48,Color("584a3a"),4.)
			rule(799,y,799,y+45,Color("eee0bd"),1.8)
	elif kind in [-1,Kind.THREAD]:
		for y in range(150,790,125):
			for j in [0,32]:draw_circle(Vector2(800,y+j),3,Color("775034"))
			rule(800,y,800,y+32,case_color,3.5)
			rule(799,y,799,y+32,Color("ffedc7"),1)
	else:
		var foot:=852-top*.59+14
		draw_colored_polygon(PackedVector2Array([Vector2(788,foot),Vector2(812,foot),Vector2(816,888),Vector2(804,877),Vector2(792,888)]),accent)
		rule(793,foot,796,878,Color("f1d294aa"))

func ornament(side:int,outer:int,bottom:float)->void:
	var left:=side==-1
	var x:=800+320*side
	var tint:=Color(accent,.62)
	var frame:=Rect2(outer+34 if left else 842,top+29,724-edge,bottom-top-54)
	var end:=outer-side*37
	match kind:
		Kind.THREAD:
			draw_rect(frame,accent,false,2.8)
			draw_rect(frame.grow(-6),accent,false,1)
			rule(frame.position.x+6,137,frame.end.x-6,137,tint)
			rule(frame.position.x+6,731,frame.end.x-6,731,tint)
			var seal:=Vector2(x+side*176,101)
			draw_rect(Rect2(seal-Vector2(13,13),Vector2(26,26)),RED,false,2)
			for j:int in [-1,1]:
				var a:=seal.x+5*j
				rule(a,93,a,110,RED,3)
				rule(a,98,a+5*j,98,RED,2)
				rule(a,106,a-4*j,106,RED,2)
		Kind.COLUMN:
			for s:int in [-1,1]:
				var u:=x+s*259
				for i in 3:
					rule(u-i*7*s,82+i*7,u-i*7*s,121-i*7,accent,2)
					rule(u-i*7*s,82+i*7,u-44*s,82+i*7,accent,2)
				diamond(x+172*s,762,5,8,accent)
			rule(x-260,133,x+260,133,accent,2)
			rule(x-260,138,x+260,138,tint,1)
			if not left:rule(x-160,762,x+160,762,tint)
		Kind.WATER:
			if left and id=="096":
				bird(280,139,.73)
				bird(331,137,.48)
				bird(240,128,.44)
			elif not left:
				for i in 3:
					var pts:=PackedVector2Array()
					for j in 125:pts.append(Vector2(996+j*1.4,744+i*8+sin(j*.1+i)*3))
					draw_polyline(pts,tint,1.5,true)
				if id=="096":
					bird(1193,753,.54)
					bird(1230,739,.37)
		Kind.GARDEN,Kind.PASTURE:
			rule(x-194,131,x+194,131,tint)
			sprig(Vector2(end,131),.07 if left else PI+.96,.82)
			if left:return
			sprig(Vector2(x-5,766),PI+.65,.61)
			sprig(Vector2(x+5,766),.26,.61)
			diamond(x,766,4,6,RED)
		Kind.NOIR,Kind.SHOUT:
			draw_rect(Rect2(end-14,top,28,83),accent)
			for j in 4:rule(end-14,88+j*8,end+14,78+j*8,paper,3)
			rule(x-248,133,x+248,133,ink,3)
			rule(x-248,740,x+248,740,accent,1)
		Kind.ORBIT:
			for j in (0 if left else 3):
				draw_arc(Vector2(x,766),13+j*6,.15,TAU-.42,48,tint,1.3,true)
			if not left:diamond(x,766,4,10,accent)
			for s:int in [-1,1]:
				diamond(x+s*214,104,4,10,accent)
				diamond(x+s*214,104,10,3,accent)
		-1:
			rule(end,top,end,bottom,Color("bf594582"),2)
			rule(x-243,130,x+243,130,tint)
		_:
			for s:int in [-1,1]:
				rule(x+s*18,133,x+s*244,133,tint)
				diamond(x+s*15,133,4,3,tint)
			diamond(x,133,7,5,accent)
