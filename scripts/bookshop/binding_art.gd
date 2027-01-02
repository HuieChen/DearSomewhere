extends Control
## The fold stays at x=800 across reading, register and craft views.
const OPEN_BOOK=preload("res://assets/authoring/bindery_0102/spread.png")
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
	if ledger:
		# The shop's stationery carries the same light grain as the writing
		# desk. Do not run the antique paper, fray and fold pass over it.
		var skin:=TextureRect.new()
		skin.name="PaperFibre"
		skin.mouse_filter=MOUSE_FILTER_IGNORE
		skin.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		skin.texture=FIBRE
		skin.position=Vector2(151,66)
		skin.size=Vector2(1298,745)
		skin.self_modulate.a=.19
		target.add_child(skin)
		return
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
	mat.set_shader_parameter("age",age*.18)
	mat.set_shader_parameter("salt",float(grain%65521)/65521.)
	mat.set_shader_parameter("pitch",pitch)
	mat.set_shader_parameter("stock",finish)
	mat.set_shader_parameter("leaf",float(n))
	mat.set_shader_parameter("strength",strength*.38)
	mat.set_shader_parameter("sheet",layer.size)
	mat.set_shader_parameter("flat_sheet",flat)
	mat.set_shader_parameter("curl",curvature())

func open_at(n:int)->void:
	if is_instance_valid(surface):surface.material.set_shader_parameter("leaf",float(n))

func header_width()->int:
	return 312 if kind in [Kind.THREAD,Kind.ORBIT] else 405

func _draw()->void:
	# Keep the binding over the same fold at all reading sizes. Both the
	# bottom lines and the title should sit inside the uneven paper edges.
	var spread:=Rect2(91,4,1418,881)
	if not ledger:
		var left:=float(edge-66)
		spread=Rect2(left,0,(800.-left)*2.,890)
	draw_texture_rect(OPEN_BOOK,spread,false,Color.WHITE if simple or ledger else Color.WHITE.lerp(paper,.26))
