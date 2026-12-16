extends Control
const Ink=preload("../desk_ink.gd")
const Swatch=preload("../studio/asset_texture.gd")
const SETS=[
	["met_36721","1f4ee","watercolor_9_0","1f337","met_45434","1f686","1f33f","watercolor_5_0","met_436535","1f34e","1f9fa","1f35e","met_437853","1f570"],
	["floral","roman","watercolor_4_0","rococo","lace","watercolor_6_0","watercolor_1_0","watercolor_2_0","watercolor_3_0","watercolor_7_0","watercolor_8_0","watercolor_10_0"],
	["met_45434","met_36721","met_55433","met_36937","met_36490","met_56897","met_436535","met_437881","met_436819","met_436575","met_437853","met_437654","met_436947"],
	["watercolor_11_0","1f4da","1f374","watercolor_12_0","26f4","1f39e","1f337","1f570","1f4ee","1f686","1f9fa","1f34e"]]
const TAGS=["bc6548","638979","d5a44c","798599","98615a","70826a"]
var office
var catalogue:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://modules/letter_office/atelier/sources.json"))
var cache:Dictionary={}
var tiles:Array=[]
var section:=0
var spread:=0
var closed:=false
var held:=""
var mouse:=Vector2.ZERO
var origin:=Vector2.ZERO
var query:LineEdit
var index:Array=[]
var focus_id:=""

func texture(id:String)->Texture2D:
	if not catalogue.has(id):return null
	if not cache.has(id):
		var file:String=catalogue[id].path
		cache[id]=Swatch.get_texture(file,480) if file.ends_with(".webp") else load(file)
	return cache[id]

func _ready()->void:
	size=Vector2(523,505)
	position=Vector2(24,184)
	focus_mode=FOCUS_ALL
	query=LineEdit.new()
	query.placeholder_text=office.t("查找图名或作者","Title or artist")
	query.position=Vector2(22,17)
	query.size=Vector2(398,36)
	query.add_theme_font_override("font",office.FONT)
	add_child(query)
	query.hide()
	query.text_changed.connect(func(_s):spread=0;layout())
	layout()

func layout()->void:
	index=[]
	tiles.clear()
	if query.visible:
		for id:String in catalogue:
			if query.text.to_lower() in str(catalogue[id]).to_lower():index.append(id)
	elif section<4:index=SETS[section]
	else:index=office.state.get("stars" if section==4 else "recent",[])
	var n:=7 if section==0 else 6
	var count:=maxi(1,ceili(float(index.size())/n))
	spread=posmod(spread,count)
	var slots:=[Rect2(32,75,162,177),Rect2(64,275,135,132),Rect2(265,64,153,106),Rect2(254,190,171,121),Rect2(268,331,79,80),Rect2(358,343,68,69)]
	match section:
		0:slots=[Rect2(32,82,155,207),Rect2(119,305,75,77),Rect2(36,262,76,139),Rect2(268,65,66,74),Rect2(255,152,170,150),Rect2(321,327,90,69),Rect2(355,72,60,72)]
		1:slots=[Rect2(27,68,173,220),Rect2(28,303,104,109),Rect2(139,303,63,109),Rect2(252,68,172,184),Rect2(252,266,172,70),Rect2(252,347,172,66)]
		3:slots=[Rect2(38,78,153,159),Rect2(45,264,77,101),Rect2(130,290,70,99),Rect2(264,78,161,149),Rect2(276,279,112,117),Rect2(331,177,78,86)]
	if not closed:
		for i in mini(n,index.size()-spread*n):
			var id:String=index[spread*n+i]
			var tex:=texture(id)
			if not tex:continue
			var r:Rect2=slots[i]
			var angle:float=0.0 if section==1 else [-.067,.084,-.094,.05,-.055,.11,-.035][i]
			var factor:float=minf(r.size.x/tex.get_width(),r.size.y/tex.get_height())
			var dims:=tex.get_size()*factor
			tiles.append({"id":id,"pose":Transform2D(angle,r.get_center()),"area":Rect2(-dims*.5,dims)})
	queue_redraw()

func word(caption:String,r:Rect2,tint:Color,point:=18)->void:
	draw_string(office.FONT,Vector2(r.position.x,r.get_center().y+point*.34),caption,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,point,tint)

func plank(r:Rect2,tint:Color,radius:int=6)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=tint
	style.set_corner_radius_all(radius)
	draw_style_box(style,r)

func _draw()->void:
	var base:=Rect2(0,0,456,492)
	if closed:base=Rect2(87,20,311,439)
	Ink.shadow(self,base,2.4)
	plank(base.grow(3),Color("344d46"),12)
	plank(base,Color("58786a"),10)
	var labels:=[office.t("拼贴","Mix"),office.t("纹样","Print"),office.t("图像","Art"),office.t("纸片","Bits"),office.t("收藏","Stars"),office.t("最近","Last")]
	if closed:
		for i in 2:
			var tone:Color=[Color("819681"),Color("405f53")][i]
			var pad:=Vector2.ONE*(1-i)*2.0
			draw_rect(Rect2(base.position+pad+Vector2(21,19),base.size-Vector2(39,38)),tone,false,2)
			var at:=base.get_center()+pad
			draw_arc(at,83,0,TAU,72,tone,3,true)
			draw_polyline(PackedVector2Array([at+Vector2(-57,16),at+Vector2(55,-36),at+Vector2(22,42),at+Vector2(-4,14),at+Vector2(55,-36),at+Vector2(-22,9),at+Vector2(-57,16)]),tone,3,true)
		draw_rect(Rect2(103,24,7,430),Color("405e52"))
		draw_rect(Rect2(332,438,17,46),Color("c87953"))
		word(office.t("素材收藏册","Solmere Folio"),Rect2(123,355,240,38),Color("eddbaf"),23)
		return
	for i in 6:
		plank(Rect2(432,38+i*66,75 if section==i else 69,51),Color(TAGS[i]),9)
		word(labels[i],Rect2(449,38+i*66,53,51),Ink.IVORY,16)
	for x in [9,234]:
		for i in range(3,-1,-1):
			plank(Rect2(x-i,10+i*2,213+i,464),[Color("f6e8cb"),Color("d9c7aa"),Color("f7e4bf"),Color("b49876")][i],4)
		draw_line(Vector2(x+15,429),Vector2(x+199,429),Color("ccb994"),1)
	for y in [64,101,204,241,344,381]:
		for x in [211,244]:draw_circle(Vector2(x,y),6,Color("514735"))
		draw_line(Vector2(210,y),Vector2(245,y),Color("725437"),6)
		draw_line(Vector2(210,y-1),Vector2(245,y-1),Color("e4c082"),3)
	if not query.visible:
		word(labels[section]+"   "+("%02d"%(spread+1)),Rect2(22,17,153,43),Ink.JADE,20)
		word(office.t("索引","Find"),Rect2(258,16,91,43),Ink.JADE)
	word("×",Rect2(406,13,38,37),Ink.RED,27)
	for tile in tiles:
		draw_set_transform_matrix(tile.pose)
		var r:Rect2=tile.area
		if not catalogue[tile.id].path.ends_with(".svg"):
			Ink.shadow(self,r.grow(4),1.3)
			draw_rect(r.grow(4),Color("fff6e0"))
		draw_texture_rect(texture(tile.id),r,false)
		if tile.id in office.state.get("stars",[]):draw_circle(r.position,6,Ink.RED)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if section in [0,3]:
		for x in [19,245]:
			draw_rect(Rect2(x,355,190,67),Color("fff9e746"))
			draw_line(Vector2(x,355),Vector2(x+190,355),Color("fff5d8ca"),3)
			draw_dashed_line(Vector2(x,417),Vector2(x+189,417),Color("b59773"),1,4)
	if tiles.is_empty():word(office.t("空白页","Empty"),Rect2(23,194,167,52),Ink.SEA)
	word("◀",Rect2(20,427,55,45),Ink.JADE)
	word(office.t("换一页","Shuffle"),Rect2(80,427,117,45),Ink.JADE)
	word(office.t("合上","Close"),Rect2(251,427,109,45),Ink.JADE)
	word("▶",Rect2(377,427,55,45),Ink.JADE)
	if held!="":
		var tex:=texture(held)
		var dims:=tex.get_size()*132.0/maxf(tex.get_width(),tex.get_height())
		draw_texture_rect(tex,Rect2(mouse-dims*.5,dims),false,Color(1,1,1,.89))

func hit(at:Vector2)->String:
	for i in range(tiles.size()-1,-1,-1):
		var tile:Dictionary=tiles[i]
		if tile.area.has_point(tile.pose.affine_inverse()*at):return tile.id
	return ""

func turn(delta:int)->void:
	spread+=delta
	office.audio.play("PAPER_SLIDE")
	layout()

func cancel()->void:
	held=""
	z_index=0
	queue_redraw()

func _gui_input(e:InputEvent)->void:
	if e is InputEventKey and e.pressed:
		match e.keycode:
			KEY_LEFT:turn(-1)
			KEY_RIGHT:turn(1)
			KEY_ENTER:closed=not closed;layout()
		return
	if not e is InputEventMouse:return
	mouse=e.position
	if e is InputEventMouseMotion:
		if held!="":queue_redraw()
		else:
			var key:=hit(mouse)
			tooltip_text="" if key=="" else catalogue[key].title+" · "+catalogue[key].creator+" · "+catalogue[key].date+"\n"+catalogue[key].license+"   "+office.t("右键收藏","Right click to star")
		return
	if not e is InputEventMouseButton:return
	if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
		var id:=hit(mouse)
		if id!="":
			var stars:Array=office.state.get("stars",[])
			if id in stars:stars.erase(id)
			else:stars.append(id)
			office.state.stars=stars
			office.defer_save()
			layout()
		return
	if e.button_index!=MOUSE_BUTTON_LEFT:return
	if not e.pressed:
		if held!="":
			var point:Vector2=mouse+position-office.PAGE.position
			if mouse.distance_to(origin)<7:point=office.PAGE.size*.5
			if Rect2(Vector2.ZERO,office.PAGE.size).has_point(point):office.insert(held,point)
			cancel()
		return
	if closed:closed=false;turn(0);return
	if mouse.x>448:
		var i:=floori((mouse.y-38)/66)
		if i>=0 and i<6:section=i;query.hide();spread=0;turn(0)
	elif mouse.y<57:
		if mouse.x>395:
			if query.visible:query.hide()
			else:closed=true
		elif mouse.x>240:query.show();query.grab_focus()
		spread=0;layout()
	elif mouse.y>425:
		if mouse.x<75:turn(-1)
		elif mouse.x<222:turn(randi_range(1,4))
		elif mouse.x<362:closed=true;turn(0)
		else:turn(1)
	else:
		held=hit(mouse)
		origin=mouse
		if held!="":z_index=5;office.audio.play("PAPER_PICK")

