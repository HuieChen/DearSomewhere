extends Control
const Ink=preload("../desk_ink.gd")
const Swatch=preload("../studio/asset_texture.gd")
const SETS=[["aic_25825", "ph_vinyl-record", "aic_7631", "aic_51864", "ph_music-notes", "aic_41908", "aic_16568", "ph_headphones", "aic_16564", "aic_8496", "ph_planet", "aic_14620", "aic_120125", "ph_music-notes", "aic_200854", "aic_41908", "ph_sparkle", "aic_59541", "k_several_circles", "ph_shooting-star", "aic_13602", "aic_59541", "ph_planet", "aic_67170"],
	["aic_13606", "aic_7631", "aic_200854", "aic_82287", "aic_67170", "aic_13598", "aic_13602", "aic_31892", "aic_14591", "aic_13404", "aic_154496", "aic_18642"],
	["aic_286", "aic_19", "aic_219254", "aic_13852", "k_circles_in_a_circle", "k_composition_8", "k_yellow_red_blue", "k_several_circles", "aic_159136", "aic_22", "aic_262", "met_437853", "aic_14620", "aic_16564", "aic_87088", "aic_64818", "aic_81539", "aic_20545", "aic_59927", "aic_30361", "met_436535", "met_437881", "met_436819", "met_436947", "aic_20534", "aic_26650", "aic_12248", "aic_110982", "aic_121377", "aic_81537", "aic_16571", "aic_14624"],
	["aic_13160", "aic_148997", "ph_butterfly", "aic_20534", "aic_18642", "aic_31322", "ph_ticket", "ph_camera", "ph_envelope-simple", "ph_cassette-tape", "ph_cherries", "ph_paper-plane-tilt", "aic_76033", "aic_202545", "aic_76706", "aic_202544", "aic_1943", "aic_8622", "aic_1978", "aic_47661", "aic_766", "aic_39146", "aic_102142", "aic_1979"]]
const TAGS=["a2c8be","d6a6a0","abc1cb","dfc897","b6acc4","b4bba5"]
const INK:=Color("274e4e")
const WIDTHS:=[6,3,4,6,6,6]
var jacket:Texture2D
var binding:Texture2D
var turning:Tween
var flip:=0.0
var corner:=0
var grab:=0.0
var per_page:=6
var page_count:=1
var office
var catalogue:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://modules/letter_office/atelier/sources.json"))
var cache:Dictionary={}
var tiles:Array=[]
var section:=0
var spread:=0
var closed:=true
var held:=""
var mouse:=Vector2.ZERO
var origin:=Vector2.ZERO
var query:LineEdit
var index:Array=[]
var extracts:Array=[]
var printed:Dictionary={}

func print_piece(id:String)->Texture2D:
	if printed.has(id):return printed[id].get_texture()
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(296,192)
	viewport.disable_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(viewport)
	var card:=Control.new()
	card.size=Vector2(viewport.size)
	viewport.add_child(card)
	var text:String=catalogue[id].excerpt
	card.draw.connect(func():
		card.draw_rect(Rect2(Vector2.ZERO,card.size),Color("f7f4e9"))
		card.draw_line(Vector2(12,15),Vector2(284,15),Color("7f9f98"),3)
		card.draw_line(Vector2(12,177),Vector2(284,177),Color("7f9f98"),2)
		var point:=30
		while point>12 and office.FONT.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_CENTER,260,point).y>138:point-=1
		var height:float=office.FONT.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_CENTER,260,point).y
		card.draw_multiline_string(office.FONT,Vector2(18,96-height*.5+point),text,HORIZONTAL_ALIGNMENT_CENTER,260,point,-1,Color("273d3e")))
	printed[id]=viewport
	return viewport.get_texture()

func furniture(file:String)->Texture2D:
	var im:=Image.new()
	if im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://modules/letter_office/atelier/art/"+file+".png.bin"))!=OK:return null
	return Swatch.from_image(im,0)

func texture(id:String)->Texture2D:
	if not catalogue.has(id):return null
	if catalogue[id].has("excerpt"):return print_piece(id)
	if cache.has(id):return cache[id]
	var file:String=catalogue[id].path
	var im:=Image.new()
	if file.trim_suffix(".bin").ends_with(".svg"):
		var svg:=FileAccess.get_file_as_string(file)
		if id.begins_with("ph_"):
			var tone:="#193c45" if id not in ["ph_star-four","ph_music-notes","ph_cherries","ph_shooting-star","ph_butterfly"] else "#ae5146"
			svg=svg.replace("currentColor",tone).replace("opacity=\"0.2\"","opacity=\"0.7\" fill=\"#a4c8c2\"")
		if id=="ph_vinyl-record":svg=svg.replace("#a4c8c2","#25434a").replace("#193c45","#142f35").replace("opacity=\"0.7\"","opacity=\"1\"")
		if im.load_svg_from_string(svg,2.0)==OK:cache[id]=Swatch.from_image(im,512)
	elif file.ends_with(".webp"):cache[id]=Swatch.get_texture(file,480)
	elif FileAccess.file_exists(file):
		if im.load_jpg_from_buffer(FileAccess.get_file_as_bytes(file))==OK:
			if catalogue[id].get("mask","")=="black":
				im.convert(Image.FORMAT_RGBA8)
				# Remove only the outer dark field on marble. Recesses inside the sculpture stay intact.
				if id in ["aic_13852","aic_286"]:
					for y in im.get_height():
						for side in [1,-1]:
							var x:=0 if side==1 else im.get_width()-1
							while x>=0 and x<im.get_width():
								var value:=im.get_pixel(x,y).v
								if value>.33:break
								im.set_pixel(x,y,Color.TRANSPARENT)
								x+=side
				else:
					for y in im.get_height():
						for x in im.get_width():
							var alpha:=smoothstep(.14,.88,im.get_pixel(x,y).v)
							im.set_pixel(x,y,Color(1,.99,.95,alpha))
			cache[id]=Swatch.from_image(im,720)
	elif ResourceLoader.exists(file):cache[id]=load(file)
	if cache.size()>36:cache.erase(cache.keys()[0])
	return cache.get(id)

func _ready()->void:
	size=Vector2(544,553)
	position=Vector2(23,166)
	tooltip_text=office.t("打开素材夹","Open the folio")
	focus_mode=FOCUS_ALL
	jacket=furniture("mixtape")
	binding=furniture("rings")
	for key:String in catalogue:
		if catalogue[key].has("excerpt"):extracts.append(key)
	var order:=extracts.duplicate()
	for i in extracts.size():extracts[i]=order[(i*37)%order.size()]
	var first:=extracts.filter(func(id):return catalogue[id].source.contains("gutenberg"))
	extracts=first+extracts.filter(func(id):return not catalogue[id].source.contains("gutenberg"))
	query=LineEdit.new()
	query.placeholder_text=office.t("查找图名或作者","Title or artist")
	query.position=Vector2(23,12)
	query.size=Vector2(391,37)
	query.add_theme_font_override("font",office.FONT)
	var stock:=StyleBoxFlat.new()
	stock.bg_color=Color("e5ede5")
	for style in ["focus","normal"]:query.add_theme_stylebox_override(style,stock)
	for tone in ["font_color","caret_color","font_placeholder_color"]:query.add_theme_color_override(tone,INK)
	add_child(query)
	query.hide()
	query.text_changed.connect(func(_s):spread=0;layout())
	layout()

func is_scrapbook()->bool:
	return not query.visible and section==0

func slots()->Array:
	# Slot coordinates belong to the binding. Selection uses the same transform as the print.
	if not query.visible:
		match section:
			0:
				return [[34,69,168,212,-3],[124,218,100,100,11],[32,292,143,109,-6],[277,78,162,218,4],[250,60,57,57,-14],[285,266,162,138,-9]]
			1:
				if spread%2==0:return [[23,67,193,292,-2],[263,63,175,124,4],[273,159,173,251,-4]]
				return [[30,66,180,214,3],[76,222,135,189,-6],[261,86,192,286,1]]
			2:
				if spread in [0,2]:return [[46,57,150,224,0],[26,259,185,142,-3],[264,67,184,155,3],[277,216,160,185,-3]]
				if spread%2==1:return [[25,61,186,182,0],[26,255,185,149,0],[263,60,187,145,0],[263,215,187,189,0]]
				return [[27,64,177,213,-3],[42,248,168,144,4],[278,67,167,138,-2],[272,203,165,199,4]]
			3:
				if spread==0:return [[24,94,189,124,-7],[32,221,179,51,-3],[54,269,121,123,10],[268,72,172,138,5],[265,204,178,129,-6],[268,333,177,67,0]]
				if spread==1:return [[41,76,150,110,-9],[49,189,123,98,8],[60,290,136,108,-9],[269,70,166,136,10],[314,198,106,89,-15],[285,292,139,110,-12]]
				if spread<4:return [[25,61,183,200,0],[25,267,88,138,0],[119,267,89,138,0],[268,61,179,125,0],[268,192,179,112,0],[268,310,179,95,0]]
	var out:=[]
	if section==3 and spread>=4 and not query.visible:
		for j in 8:out.append([31+237*floori(j/4.0),58+(j%4)*90,175,79,[-1,1,0,-1][j%4]])
		return out
	for i in 6:out.append([30+238*floori(i/3.0),62+(i%3)*118,175,102,[-2,2,-1,1,-2,2][i]])
	return out

func layout()->void:
	index=[]
	tiles.clear()
	if query.visible:
		for id:String in catalogue:
			var info:Dictionary=catalogue[id]
			if info.get("legacy",false):continue
			var search:String=info.title+" "+info.creator+" "+info.get("excerpt","")+" "+info.get("tags","")
			if query.text.to_lower() in search.to_lower():index.append(id)
	elif section==3:index=SETS[3]+extracts
	elif section<4:index=SETS[section]
	else:
		for id in office.state.get("stars" if section==4 else "recent",[]):
			if catalogue.has(id) and not catalogue[id].get("legacy",false):index.append(id)
	per_page=6 if query.visible else WIDTHS[section]
	page_count=maxi(1,ceili(float(index.size())/per_page))
	if section==3 and not query.visible:page_count=4+ceili(float(extracts.size())/8)
	spread=posmod(spread,page_count)
	var start:=spread*per_page
	if section==3 and spread>=4 and not query.visible:
		start=24+(spread-4)*8
		per_page=8
	if not closed:
		var boxes:=slots()
		for i in mini(per_page,index.size()-start):
			var id:String=index[start+i]
			var tex:=texture(id)
			if not tex:continue
			var b:Array=boxes[i]
			var r:=Rect2(b[0],b[1],b[2],b[3])
			var trim:bool=section==3 and spread in [2,3] and not query.visible
			var dims:=r.size if trim else tex.get_size()*minf(r.size.x/tex.get_width(),r.size.y/tex.get_height())
			var bounds:=Rect2(-dims*.5,dims)
			var crop:=tex.get_size()
			if trim:crop=dims*minf(crop.x/dims.x,crop.y/dims.y)
			tiles.append({"id":id,"pose":Transform2D(deg_to_rad(b[4]),r.get_center()),"area":bounds,"source":Rect2((tex.get_size()-crop)*.5,crop)})
	queue_redraw()

func word(caption:String,r:Rect2,tint:Color,point:=18)->void:
	draw_string(office.FONT,Vector2(r.position.x,r.get_center().y+point*.34),caption,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,point,tint)

func covers()->void:
	draw_set_transform(Vector2(248,262),-.055)
	var cover:=Rect2(-150,-236,300,547)
	Ink.shadow(self,Rect2(-137,-231,276,431),2.3)
	# The translucent cloth sits on a pale board. Do not let the desk shadow bleed through.
	draw_rect(Rect2(-140,-225,280,447),Color("e0faf2"))
	draw_texture_rect_region(jacket,cover,Rect2(125,94,774,1404))
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw()->void:
	if closed:
		covers()
		return
	var labels:=[office.t("音乐","Mix"),office.t("杂志","Zine"),office.t("图版","Art"),office.t("纸片","Bits"),office.t("收藏","Stars"),office.t("最近","Last")]
	Ink.shadow(self,Rect2(4,2,470,463),2)
	for i in 6:
		var y:=52+i*66
		var w:=68 if section==i and not query.visible else 58
		var tag:=StyleBoxFlat.new()
		tag.bg_color=Color(TAGS[i])
		tag.corner_radius_top_right=7
		tag.corner_radius_bottom_right=7
		draw_style_box(tag,Rect2(455,y,17+w,49))
		word(labels[i],Rect2(473,y,w,48),INK,16)
	draw_texture_rect_region(binding,Rect2(0,0,477,543),Rect2(9,25,1245,1202))
	if not query.visible:
		word(labels[section]+"   /   %02d"%(spread+1),Rect2(17,12,176,38),INK,18)
		word(office.t("索引","Find"),Rect2(264,12,92,38),INK)
	word("×",Rect2(410,11,44,39),INK,25)
	if is_scrapbook():
		draw_rect(Rect2(24,59,184,296),Color(["bfd5cb","d2ddeb","d9cbba","c3bed4"][spread]))
		for y in range(74,408,22):
			draw_line(Vector2(267,y),Vector2(448,y),Color("9fb7b766"),1)
	if not query.visible and section==2 and spread in [0,2]:
		draw_rect(Rect2(28,65,178,298),Color("b6c3bb"))
		draw_rect(Rect2(272,185,171,214),Color("2d4649"))
	if section==3 and spread==0 and not query.visible:draw_rect(Rect2(24,62,193,345),Color("899f98"))
	for i in tiles.size():
		var tile:Dictionary=tiles[i]
		var id:String=tile.id
		draw_set_transform_matrix(tile.pose)
		var r:Rect2=tile.area
		var die_cut:bool=id.begins_with("ph_") or catalogue[id].has("mask")
		if not die_cut:
			if query.visible or section!=3 or spread not in [2,3]:
				Ink.shadow(self,r.grow(3),1.1)
				draw_rect(r.grow(4),Color("fffdf5"))
				if section in [0,1] and i==0:draw_rect(Rect2(r.position.x-4,r.end.y,r.size.x+8,13),Color("fffdf5"))
		var tex:=texture(id)
		draw_texture_rect_region(tex,r,tile.source)
		if i==0 and not query.visible and section in [0,1]:
			draw_rect(Rect2(-30,r.position.y-10,60,17),Color("e8dbadbc"))
		if id in office.state.get("stars",[]):draw_circle(r.position,6,Ink.RED)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if is_scrapbook() or (section==3 and spread<2 and not query.visible):
		for x in [23,259]:
			draw_rect(Rect2(x,353,194,60),Color("d6e5e549"))
			draw_line(Vector2(x,353),Vector2(x+194,353),Color("abc4be"),1)
			draw_line(Vector2(x,355),Vector2(x+194,355),Color("fffdf5d1"),2)
			draw_dashed_line(Vector2(x,410),Vector2(x+193,410),Color("658d88"),1,5)
	if tiles.is_empty():word(office.t("空白页","Empty"),Rect2(23,194,167,52),Ink.SEA)
	for x in [22,259]:draw_line(Vector2(x,420),Vector2(x+194,420),Color("c3ccc1"),1)
	word("‹",Rect2(13,416,50,47),INK,26)
	word(office.t("换一页","Shuffle"),Rect2(77,418,117,45),INK)
	word(office.t("合上","Close"),Rect2(268,418,109,45),INK)
	word("›",Rect2(400,416,55,47),INK,26)
	if absf(flip)>.001:
		var side:=signf(flip)
		var reach:=220.0*absf(flip)
		var x:=238+side*217
		var at:=x-side*reach
		draw_colored_polygon(PackedVector2Array([Vector2(x,456),Vector2(at,456),Vector2(at,52),Vector2(x,76)]),Color("f7f1e5"))
		draw_line(Vector2(at,52),Vector2(at,456),Color("a9b9ae"),2)
	if held!="":
		var tex:=texture(held)
		var dims:=tex.get_size()*145.0/maxf(tex.get_width(),tex.get_height())
		draw_texture_rect(tex,Rect2(mouse-dims*.5,dims),false,Color(1,1,1,.89))


func hit(at:Vector2)->String:
	for i in range(tiles.size()-1,-1,-1):
		var tile:Dictionary=tiles[i]
		var spot:Vector2=tile.pose.affine_inverse()*at
		if not tile.area.has_point(spot):continue
		if catalogue[tile.id].has("mask") or tile.id.begins_with("ph_"):
			if not tile.has("pixels"):tile.pixels=texture(tile.id).get_image()
			var uv:Vector2=(spot-tile.area.position)/tile.area.size
			if tile.pixels.get_pixelv(Vector2i(uv*Vector2(tile.pixels.get_size()))).a<.06:continue
		return tile.id
	return ""

func show_edge(value:float)->void:
	flip=value
	queue_redraw()

func turn(delta:int)->void:
	if turning:turning.kill()
	if delta!=0 and not closed:
		turning=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		turning.tween_method(show_edge,-signf(delta)*.88,0.0,.2)
	else:flip=0
	spread+=delta
	office.audio.play("PAPER_SLIDE")
	layout()

func cancel()->void:
	held=""
	corner=0;flip=0
	z_index=0
	queue_redraw()

func _gui_input(e:InputEvent)->void:
	if office.review:return
	if e is InputEventKey and e.pressed and not query.has_focus():
		if corner!=0 or held!="":return
		match e.keycode:
			KEY_LEFT:turn(-1)
			KEY_RIGHT:turn(1)
			KEY_ENTER:closed=not closed;layout()
		return
	if not e is InputEventMouse:return
	mouse=e.position
	if e is InputEventMouseMotion:
		if corner!=0:
			show_edge(corner*clampf(corner*(grab-mouse.x)/220.0,0,1))
		elif held!="":queue_redraw()
		else:
			var key:=hit(mouse)
			tooltip_text=office.t("打开素材夹","Open the folio") if closed else ("" if key=="" else catalogue[key].title+" · "+catalogue[key].creator+" · "+catalogue[key].date+"\n"+catalogue[key].license+"   "+office.t("右键收藏","Right click to star"))
		return
	if not e is InputEventMouseButton:return
	if e.canceled:
		cancel()
		return
	if e.pressed and (corner!=0 or held!=""):
		accept_event()
		return
	if not closed and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		turn(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
		accept_event()
		return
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
		if corner!=0:
			var direction:=corner
			corner=0
			if direction*(grab-mouse.x)>66 or absf(grab-mouse.x)<6:turn(direction)
			else:
				turning=create_tween()
				turning.tween_method(show_edge,flip,0.0,.14)
			return
		if held!="":
			var point:Vector2=mouse+position-office.PAGE.position
			if mouse.distance_to(origin)<7:point=office.PAGE.size*.5
			if Rect2(Vector2.ZERO,office.PAGE.size).has_point(point):office.insert(held,point)
			cancel()
		return
	if closed:
		if Rect2(82,9,337,492).has_point(mouse):
			closed=false;turn(0)
			pivot_offset=Vector2(239,239)
			scale=Vector2(.75,1)
			create_tween().tween_property(self,"scale",Vector2.ONE,.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		return
	if mouse.x>469:
		var i:=floori((mouse.y-52)/66)
		if i>=0 and i<6 and fposmod(mouse.y-52,66)<50:section=i;query.hide();spread=0;turn(0)
	elif mouse.y<53:
		if mouse.x>399:
			if query.visible:query.hide()
			else:closed=true
		elif mouse.x>240:query.show();query.grab_focus()
		spread=0;layout()
	elif mouse.y>417 and mouse.y<471:
		if mouse.x<70 or mouse.x>390:
			if turning:turning.kill()
			corner=1 if mouse.x>390 else -1
			grab=mouse.x;flip=0
		elif mouse.x<221:turn(randi_range(1,maxi(1,page_count-1)))
		elif mouse.x>250:closed=true;turn(0)
	else:
		held=hit(mouse)
		origin=mouse
		if held!="":z_index=5;office.audio.play("PAPER_PICK")
