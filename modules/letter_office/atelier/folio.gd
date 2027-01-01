extends Control
const ORIGIN:=Vector2(23,166)
const OPEN_SIZE:=Vector2(477,477)
const BINDING:=Rect2(0,0,477,543)
const RINGS_REGION:=Rect2(9,25,1245,1202)
const Ink=preload("../desk_ink.gd")
const Swatch=preload("../studio/asset_texture.gd")
static var SETS:Array=JSON.parse_string(FileAccess.get_file_as_string("res://modules/letter_office/atelier/spreads.json"))
const Post=preload("postage.gd")
const TAGS=["a2c8be","d6a6a0","abc1cb","dfc897","b6acc4","b4bba5"]
const INK:=Color("274e4e")
const PRINTS_PER_SPREAD:=6
const CUTOUTS:=6
var cut_pages:Array=[]
var jacket:Texture2D
var binding:Texture2D
var turning:Tween
var flip:=0.0
var corner:=0
var grab:=0.0
var per_page:=6
var page_count:=1
var office
static var library:Dictionary=Post.library
var catalogue:Dictionary=library
var cache:Dictionary={}
var tab_covers:Dictionary={}
var tiles:Array=[]
var section:=0
var spread:=0
var closed:=true
var held:=""
var cutting_tile:Dictionary={}
var album_line:=PackedVector2Array()
var lifted:TextureRect
var grab_offset:=Vector2.ZERO
var press_on_desk:=Vector2.ZERO
var mouse:=Vector2.ZERO
var origin:=Vector2.ZERO
var query:LineEdit
var credit:Label
var credit_delay:Timer
var credited:=""
var index:Array=[]
var search_labels:Dictionary={}
var extracts:Array=[]
var printed:Dictionary={}

func received_word(word:String)->String:
	var id:="kept_"+word.sha256_text().left(20)
	if not catalogue.has(id):
		if is_same(catalogue,library):catalogue=library.duplicate()
		catalogue[id]={"title":word,"creator":"Dear Somewhere","excerpt":word,"source":"Solmere","license":"In-game letter"}
	office.state.get_or_add("kept_words",{})[id]=word
	return id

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

# The same cover and binding are used in the office and the bookshop.
# Decode their large PNGs off the input path when the chair is available.
static var furniture_cache:Dictionary={}
static var preparing:Dictionary={}

static func prime()->void:
	# Serialise the two uploads. Workers finishing together can otherwise
	# put both large textures on the same frame as the counter is mounted.
	if not preparing.is_empty():return
	for id:String in ["mixtape","rings"]:
		if not furniture_cache.has(id):
			prepare_part(id)
			return

static func prepare_part(id:String)->void:
	var job:=PrintJob.new()
	job.id=id
	# Keep the RefCounted job alive until its deferred main-thread callback.
	preparing[id]=job
	job.done=part_ready
	job.task=WorkerThreadPool.add_task(job.run.bind(read_part.bind(id)))

static func read_part(file:String)->Image:
	var im:=Image.new()
	if im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://modules/letter_office/atelier/art/"+file+".png.bin"))!=OK:return null
	return Swatch.prepare_image(im,0)

static func part_ready(job:PrintJob)->void:
	if job.pixels and not furniture_cache.has(job.id):
		furniture_cache[job.id]=ImageTexture.create_from_image(job.pixels)
	preparing.erase(job.id)
	if job.pixels:prime()

static func furniture(file:String)->Texture2D:
	if not furniture_cache.has(file):
		var pixels:=read_part(file)
		if not pixels:return null
		furniture_cache[file]=ImageTexture.create_from_image(pixels)
	return furniture_cache[file]

func eligible(id:String)->bool:
	if get_meta("sharing_print",false) and not library.has(id):return false
	return catalogue.has(id) and not catalogue[id].get("legacy",false)

# CPU preparation uses two slots. Never pass a Control or a
# texture to the worker. A late result may fill the cache, never change pages.
class PrintJob extends RefCounted:
	var id:String
	var task:int
	var done:Callable
	var pixels:Image
	func run(decode:Callable)->void:
		pixels=decode.call()
		# The folio may disappear during decode. Hold this job through
		# the main-thread join without keeping the old page alive.
		finish.call_deferred(self)
	func finish(ready_job:PrintJob)->void:
		WorkerThreadPool.wait_for_task_completion(task)
		if done.is_valid():done.call(ready_job)

# Two decoders feed at most one spread of ready images. Decoding
# the next file need not wait for the GPU to take the previous one.
var warming:Dictionary={}
var uploads:Dictionary={}
var visible_ids:Array=[]
var waiting:Dictionary={}
var upcoming:Array[String]=[]
var coverage:Dictionary={}

func _exit_tree()->void:
	for job:PrintJob in warming.values():
		job.done=Callable()
	warming.clear()
	upcoming.clear()
	uploads.clear()
	waiting.clear()
	set_process(false)

static func make_print(id:String,source:Dictionary)->Image:
	var im:=Image.new()
	if source.has("offset"):
		if im.load_webp_from_buffer(Post.bytes(source))!=OK:return null
	else:
		if source.has("mask"):
			var baked:=cutout(id)
			if baked:return baked
		if im.load_jpg_from_buffer(FileAccess.get_file_as_bytes(source.path))!=OK:return null
		if source.get("mask","")=="black":remove_field(im,id)
	return Swatch.prepare_image(im,0 if source.has("offset") else 720)

# Display cache of the five original die cuts, including transparent
# edges. Export and attribution still use the museum's original bytes.
static func cutout(id:String)->Image:
	var path:="res://modules/letter_office/atelier/art/"+id+".cut.bin"
	if not FileAccess.file_exists(path):return null
	var data:=FileAccess.get_file_as_bytes(path)
	if data.size()<=8:return null
	var w:=data.decode_u32(0)
	var h:=data.decode_u32(4)
	if w<1 or h<1 or w>720 or h>720:return null
	var pixels:=data.slice(8).decompress(w*h*4,FileAccess.COMPRESSION_ZSTD)
	if pixels.size()!=w*h*4:return null
	var im:=Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,pixels)
	im.generate_mipmaps()
	return im

static func remove_field(im:Image,id:String)->void:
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

func keep_print(id:String,im:Image)->void:
	if not im or cache.has(id):return
	if catalogue[id].has("mask"):
		var bits:=BitMap.new()
		bits.create_from_image_alpha(im,.06)
		coverage[id]=bits
	cache[id]=ImageTexture.create_from_image(im)
	limit_cache()
	# A slow neighbour should not hold back the picture already under the hand.
	if waiting.has(id) and waiting.size()>1 and not closed:show_prints()

func limit_cache()->void:
	if cache.size()<=36:return
	for oldest:String in cache.keys():
		if oldest==held or oldest in visible_ids or tab_covers.has(oldest):continue
		coverage.erase(oldest)
		cache.erase(oldest)
		break

func request_prints(ids:Array,visible_now:=false)->void:
	for id:String in ids:
		if cache.has(id):continue
		var info:Dictionary=catalogue[id]
		var file:String=info.get("path","")
		if not info.has("offset") and not file.ends_with(".jpg.bin") and not file.ends_with(".jpg"):continue
		if visible_now:waiting[id]=true
		if not warming.has(id) and not uploads.has(id) and not id in upcoming:upcoming.append(id)
	start_next()

func start_next()->void:
	if not is_inside_tree():return
	while warming.size()<2 and uploads.size()+warming.size()<PRINTS_PER_SPREAD and not upcoming.is_empty():
		var id:String=upcoming.pop_front()
		if cache.has(id):
			if waiting.erase(id) and waiting.is_empty() and not closed:show_prints()
			continue
		var job:=PrintJob.new()
		job.id=id
		job.done=prepared
		warming[id]=job
		job.task=WorkerThreadPool.add_task(job.run.bind(make_print.bind(id,catalogue[id].duplicate())))

func prepared(job:PrintJob)->void:
	warming.erase(job.id)
	if not is_inside_tree():return
	uploads[job.id]=job.pixels
	set_process(true)
	start_next()

func _process(_delta:float)->void:
	# Prioritize what the player just asked for. Upload a single
	# speculative texture at a time, or up to two visible ones.
	var budget_end:=Time.get_ticks_usec()+1400
	for i in 2:
		if uploads.is_empty():break
		var id:String=uploads.keys()[0]
		for visible_id:String in waiting:
			if uploads.has(visible_id):
				id=visible_id
				break
		keep_print(id,uploads[id])
		uploads.erase(id)
		if waiting.erase(id) and waiting.is_empty() and not closed:show_prints()
		start_next()
		if waiting.is_empty() or Time.get_ticks_usec()>=budget_end:break
	set_process(not uploads.is_empty())

func texture(id:String)->Texture2D:
	if not eligible(id):return null
	if catalogue[id].has("excerpt"):return print_piece(id)
	if cache.has(id):return cache[id]
	var info:Dictionary=catalogue[id]
	var file:String=info.path
	if info.has("offset") or file.ends_with(".jpg.bin") or file.ends_with(".jpg"):
		keep_print(id,make_print(id,info))
	elif file.ends_with(".webp"):cache[id]=Swatch.get_texture(file,480)
	elif ResourceLoader.exists(file):cache[id]=load(file)
	limit_cache()
	return cache.get(id)

func _ready()->void:
	set_process(false)
	size=Vector2(544,553)
	position=ORIGIN
	tooltip_text=office.t("打开素材夹","Open the folio")
	# The strip below the folio leaves the paper and address visible.
	credit=Label.new()
	credit.name="MaterialCredit"
	# Leave the two pale ribbon tails of the binding unobstructed.
	credit.position=Vector2(57,478)
	credit.size=Vector2(483,78)
	credit.clip_text=true
	credit.mouse_filter=Control.MOUSE_FILTER_IGNORE
	credit.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	credit.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	credit.add_theme_font_override("font",preload("res://assets/fonts/DearRounded.tres"))
	credit.add_theme_color_override("font_color",Color("fff1d4"))
	credit.add_theme_color_override("font_shadow_color",Color("352314b0"))
	credit.add_theme_constant_override("shadow_offset_y",1)
	credit.add_theme_constant_override("line_spacing",-2)
	credit.hide()
	add_child(credit)
	credit_delay=Timer.new()
	credit_delay.one_shot=true
	credit_delay.wait_time=.32
	add_child(credit_delay)
	credit_delay.timeout.connect(credit.show)
	mouse_exited.connect(_credit.bind(""))
	focus_mode=FOCUS_ALL
	jacket=furniture("mixtape")
	binding=furniture("rings")
	for key:String in catalogue:
		if catalogue[key].has("excerpt"):extracts.append(key)
	var order:=extracts.duplicate()
	for i in extracts.size():extracts[i]=order[(i*37)%order.size()]
	var first:=extracts.filter(func(id):return catalogue[id].source.contains("gutenberg"))
	extracts=first+extracts.filter(func(id):return not catalogue[id].source.contains("gutenberg"))
	for word:String in office.state.get("kept_words",{}).values():received_word(word)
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
	# The four tabs always return to their first spread. Keep those 24
	# prints in the existing 36-entry budget, leaving two spreads for turns.
	for group in SETS.slice(0,4):
		var cover:Array=group.slice(0,PRINTS_PER_SPREAD)
		for id:String in cover:tab_covers[id]=true
		request_prints(cover)

func is_scrapbook()->bool:
	return not query.visible and section==0

func picture_spreads()->int:
	return floori(SETS[3].size()/float(PRINTS_PER_SPREAD))

# Keep each curated pair of pages intact. Shuffle the spreads just once
# per desk, independently of the campaign RNG, so going back is predictable.
func cutout_index()->Array:
	if cut_pages.is_empty():
		var rng:=RandomNumberGenerator.new()
		var order:=range(floori(SETS[4].size()/float(PRINTS_PER_SPREAD)))
		# Leave the bust and harp at the front as landmarks.
		for i in range(order.size()-1,1,-1):
			var j:=rng.randi_range(1,i)
			var previous:int=order[i]
			order[i]=order[j]
			order[j]=previous
		for page:int in order:
			var start:=page*PRINTS_PER_SPREAD
			cut_pages.append_array(SETS[4].slice(start,start+PRINTS_PER_SPREAD))
	return cut_pages

func cutout_slots()->Array:
	var out:=[]
	if visible_ids.size()!=PRINTS_PER_SPREAD:return out
	for side in 2:
		var x:=30+237*side
		var tilt:=1 if side else -1
		# One tall subject, then two small objects or two fine horizontal trims.
		if catalogue[visible_ids[side*3+1]].get("strip",false):
			out.append_array([[x,65,178,187,tilt],[x,264,178,68,0],[x,342,178,60,0]])
		else:
			out.append_array([[x,65,178,208,tilt],[x,287,84,115,-tilt],[x+94,287,84,115,tilt]])
	return out

# Printed leaf numbers, indexed in the same order as the four picture tabs.
# Mount tall pairs diagonally rather than cutting each poster into a strip.
const TALL_PAIRS:=[[20],[3,8,11,18,22,27,34,42,51,53,66,83],[15,58],[5,28,36,41,51]]
const PANORAMAS:=[[],[],[36,48,60,72,84,120,125,156],[48]]

# A spread is two independent three-piece leaves. The cut sits on top so
# transparent pixels still pass the pointer through to the print below.
func mixed_slots()->Array:
	var boxes:=[]
	for side in 2:
		var first:=side*3
		var x:=30+237*side
		var accent:Dictionary=catalogue[visible_ids[first+2]]
		var flip_side:bool=(side+spread)%2==1
		var tilt:=1 if flip_side else -1
		var left:=x+94 if flip_side else x
		var right:=x if flip_side else x+94
		var leaf_number:=spread*2+side+1
		if leaf_number in TALL_PAIRS[section]:
			boxes.append_array([[x,68,129,170,-3],[x+57,165,119,177,3],[x,354,178,48,0]])
		elif accent.get("strip",false):
			# Reserve the full page width for fine lace and book ornaments.
			boxes.append_array([[x,68,178,137,tilt],[x+4,211,172,132,-2*tilt],[x,354,178,48,0]])
		elif accent.get("mask","")=="alpha":
			# An upright clipping can rise a little over the edge of the mat.
			boxes.append_array([[x+2,68,174,194,tilt],[left,266,86,133,3*tilt],[right-8,242,101,161,-tilt]])
		elif spread%3==1:
			boxes.append_array([[x,66,178,141,tilt],[left,213,85,184,-2*tilt],[right,212,85,184,2*tilt]])
		elif leaf_number in PANORAMAS[section]:
			boxes.append_array([[x,67,178,119,-tilt],[x,189,178,111,tilt],[x,304,178,96,-tilt]])
		else:
			boxes.append_array([[x+2,69,174,202,2*tilt],[x-2,271,95,128,3*tilt],[x+96,279,84,121,-3*tilt]])
	return boxes

func slots()->Array:
	if not query.visible and section==CUTOUTS:return cutout_slots()
	if not query.visible and section<4 and visible_ids.size()==PRINTS_PER_SPREAD and (section!=3 or spread<picture_spreads()):
		return mixed_slots()
	var out:=[]
	if section==3 and spread>=picture_spreads() and not query.visible:
		for j in 8:out.append([31+237*floori(j/4.0),58+(j%4)*90,175,79,[-1,1,0,-1][j%4]])
		return out
	for i in 6:out.append([30+238*floori(i/3.0),62+(i%3)*118,175,102,[-2,2,-1,1,-2,2][i]])
	return out

func layout()->void:
	_credit("")
	index=[]
	tiles.clear()
	if query.visible:
		var term:=query.text.strip_edges().to_lower()
		for id:String in catalogue:
			var info:Dictionary=catalogue[id]
			if get_meta("sharing_print",false) and not library.has(id):continue
			if info.get("legacy",false) or info.get("saved_only",false):continue
			if not search_labels.has(id):
				var search:String=info.title+" "+info.creator+" "+info.get("excerpt","")+" "+info.get("tags","")
				search_labels[id]=search.to_lower()
			if term in search_labels[id] and (section!=CUTOUTS or info.get("mask","")=="alpha"):index.append(id)
	elif section==CUTOUTS:index=cutout_index()
	elif section==3:index=SETS[3]+extracts
	elif section<4:index=SETS[section]
	else:
		for id in office.state.get("stars" if section==4 else "recent",[]):
			if eligible(id):index.append(id)
	per_page=PRINTS_PER_SPREAD
	page_count=maxi(1,ceili(float(index.size())/per_page))
	if section==3 and not query.visible:page_count=picture_spreads()+ceili(float(extracts.size())/8)
	spread=posmod(spread,page_count)
	var start:=spread*per_page
	if section==3 and spread>=picture_spreads() and not query.visible:
		start=SETS[3].size()+(spread-picture_spreads())*8
		per_page=8
	waiting.clear()
	visible_ids.clear()
	if closed:texture_filter=TEXTURE_FILTER_PARENT_NODE
	tooltip_text=office.t("打开素材夹","Open the folio") if closed else ""
	if not closed:
		# A search or a second turn supersedes any still queued tiles.
		# Use the same visible IDs for texture placement and hit testing.
		upcoming.clear()
		visible_ids=index.slice(start,start+per_page)
		# Fine engravings need area sampling when reduced to page thumbnails.
		var fine_lines:=visible_ids.any(func(id):return catalogue[id].get("mask","")=="alpha")
		texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if fine_lines else TEXTURE_FILTER_PARENT_NODE
		request_prints(visible_ids,true)
		show_prints()
		if not query.visible and (section<4 or section==CUTOUTS):
			var next:=start+per_page
			request_prints(index.slice(next,next+per_page))
	queue_redraw()

func show_prints()->void:
	tiles.clear()
	var boxes:=slots()
	for i in visible_ids.size():
		var id:String=visible_ids[i]
		if waiting.has(id) and not cache.has(id):continue
		var tex:=texture(id)
		if not tex:continue
		var b:Array=boxes[i]
		var r:=Rect2(b[0],b[1],b[2],b[3])
		var trim:bool=not query.visible and section<4 and not catalogue[id].has("mask") and not catalogue[id].has("excerpt")
		var dims:=r.size if trim else tex.get_size()*minf(r.size.x/tex.get_width(),r.size.y/tex.get_height())
		var bounds:=Rect2(-dims*.5,dims)
		var crop:=tex.get_size()
		if trim:crop=dims*minf(crop.x/dims.x,crop.y/dims.y)
		var start:=(tex.get_size()-crop)*.5
		if trim and tex.get_height()>tex.get_width()*1.13:start.y*=.56
		tiles.append({"id":id,"tex":tex,"bits":coverage.get(id),"pose":Transform2D(deg_to_rad(b[4]),r.get_center()),"area":bounds,"source":Rect2(start,crop)})
	queue_redraw()

func word(caption:String,r:Rect2,tint:Color,point:=18)->void:
	draw_string(preload("res://assets/fonts/DearRounded.tres"),Vector2(r.position.x,r.get_center().y+point*.34),caption,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,point,tint)

# Photo corners stay on the outside of the personal folio. The print is
# not a clipping, so it cannot silently enter a draft or a resident's mail.
func _print_on_cover(photo:Texture2D)->void:
	var extent:=photo.get_size()
	extent*=minf(167.0/extent.x,98.0/extent.y)
	draw_set_transform(Vector2(274,362),-.107)
	var frame:=Rect2(-extent*.5,extent)
	var card:=frame.grow_individual(6,6,6,13)
	Ink.shadow(self,card,1.35)
	draw_rect(card,Color("fbf1d9"))
	draw_texture_rect(photo,frame,false)
	for at in [card.position,card.end]:
		var corner:Vector2=at
		var s:=1 if corner.x<0 else -1
		var a:=corner+Vector2(-3,-3)*s
		draw_colored_polygon(PackedVector2Array([a,a+Vector2(23,0)*s,a+Vector2(0,23)*s]),Color("629e96"))
		draw_line(a+Vector2(23,0)*s,a+Vector2(0,23)*s,Color("d7e9ce"),1.5,true)

func covers()->void:
	draw_set_transform(Vector2(248,253),0)
	var cover:=Rect2(-143,-241,286,516)
	Ink.shadow(self,Rect2(-137,-235,276,430),2.3)
	# The translucent cloth sits on a pale board. Do not let the desk shadow bleed through.
	draw_rect(Rect2(-134,-234,268,413),Color("e0faf2"))
	draw_texture_rect_region(jacket,cover,Rect2(125,94,774,1404),Color("fff7e7"))
	if office.session.sky_print and office.session.context=="personal_compose" and not get_meta("sharing_print",false):
		_print_on_cover(office.session.sky_print)
	draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_binding(canvas:CanvasItem,texture:Texture2D)->void:
	canvas.draw_texture_rect_region(texture,BINDING,RINGS_REGION)

static func tab_style(index:int)->StyleBoxFlat:
	var tag:=StyleBoxFlat.new()
	tag.bg_color=Color(TAGS[index])
	tag.corner_radius_top_right=7
	tag.corner_radius_bottom_right=7
	return tag

func _draw()->void:
	if closed:
		covers()
		return
	var labels:=[office.t("音乐","Mix"),office.t("杂志","Zine"),office.t("图版","Art"),office.t("纸片","Bits"),office.t("收藏","Stars"),office.t("最近","Last"),office.t("贴纸","Stickers")]
	Ink.shadow(self,Rect2(8,7,460,451),2)
	for i in 6:
		var y:=52+i*66
		var w:=68 if section==i and not query.visible else 58
		draw_style_box(tab_style(i),Rect2(455,y,17+w,49))
		word(labels[i],Rect2(473,y,w,48),INK,16)
	draw_binding(self,binding)
	if not query.visible:
		word(labels[section]+"   %02d – %02d  /  %d"%[spread*2+1,spread*2+2,page_count*2],Rect2(14,12,207,38),INK,16)
		word(office.t("索引","Find"),Rect2(247,12,78,38),INK)
		var tab:=Rect2(327,14,75,33)
		var marker:=StyleBoxFlat.new()
		marker.bg_color=Color("b8d5ca") if section==CUTOUTS else Color("e5ede5")
		marker.set_corner_radius_all(6)
		draw_style_box(marker,tab)
		word(labels[CUTOUTS],tab,INK)
	word("×",Rect2(410,11,44,39),INK,25)
	if is_scrapbook():
		draw_rect(Rect2(24,59,184,296),Color(["bfd5cb","d2ddeb","d9cbba","c3bed4"][spread%4]))
		for y in range(74,408,22):
			draw_line(Vector2(267,y),Vector2(448,y),Color("9fb7b766"),1)
	if not query.visible and section==2 and spread in [0,2]:
		draw_rect(Rect2(28,65,178,298),Color("b6c3bb"))
		draw_rect(Rect2(271,64,171,253),Color("cec1ac"))
	if section==3 and spread==0 and not query.visible:draw_rect(Rect2(24,62,193,345),Color("899f98"))
	for i in tiles.size():
		var tile:Dictionary=tiles[i]
		var id:String=tile.id
		if id==held and is_instance_valid(lifted):continue
		draw_set_transform_matrix(tile.pose)
		var r:Rect2=tile.area
		var die_cut:bool=catalogue[id].has("mask")
		if id in ["aic_13160","aic_148997","aic_31322"]:
			# These three legacy lace scans contain white thread on clear pixels.
			# Back the thread on the album only. The pasted piece stays transparent.
			var mat:=r.grow(6)
			if not query.visible and section==3:
				mat=Rect2(-90,-68,180,136) if id=="aic_13160" else r.grow(7)
			draw_rect(mat,Color("687c74") if id=="aic_13160" else Color("8d7263"))
		if not die_cut:
			if query.visible or section!=3 or spread not in [2,3]:
				Ink.shadow(self,r.grow(3),1.1)
				draw_rect(r.grow(4),Color("fffdf5"))
				if section in [0,1] and id==visible_ids[0]:draw_rect(Rect2(r.position.x-4,r.end.y,r.size.x+8,13),Color("fffdf5"))
		draw_texture_rect_region(tile.tex,r,tile.source)
		if not die_cut and id==visible_ids[0] and not query.visible and section in [0,1]:
			draw_rect(Rect2(-30,r.position.y-10,60,17),Color("e8dbadbc"))
		if id in office.state.get("stars",[]):draw_circle(r.position,6,Ink.RED)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if is_scrapbook() or (section==3 and spread<2 and not query.visible):
		for x in [23,259]:
			draw_rect(Rect2(x,353,194,60),Color("d6e5e530"))
			draw_line(Vector2(x,353),Vector2(x+194,353),Color("abc4be99"),1)
			draw_line(Vector2(x,355),Vector2(x+194,355),Color("fffdf580"),1)
			draw_dashed_line(Vector2(x,410),Vector2(x+193,410),Color("658d88"),1,5)
	if tiles.is_empty() and waiting.is_empty():word(office.t("空白页","Empty"),Rect2(23,194,167,52),Ink.SEA)
	for x in [22,259]:draw_line(Vector2(x,420),Vector2(x+194,420),Color("c3ccc1"),1)
	word("‹",Rect2(13,416,50,47),INK,26)
	word(office.t("换一页","Shuffle"),Rect2(77,418,117,45),INK)
	word(office.t("合上","Close"),Rect2(268,418,109,45),INK)
	word("›",Rect2(400,416,55,47),INK,26)
	if not cutting_tile.is_empty() and album_line.size()>1:
		if office.front.tool=="box":
			draw_set_transform_matrix(cutting_tile.pose)
			var inv:Transform2D=cutting_tile.pose.affine_inverse()
			var start:Vector2=inv*album_line[0]
			var box:=Rect2(start,inv*album_line[-1]-start).abs().intersection(cutting_tile.area)
			if box.has_area():
				draw_rect(box,Color("fff2d4"),false,4,true)
				draw_rect(box,Color("395c50"),false,2,true)
			draw_set_transform_matrix(Transform2D.IDENTITY)
		else:
			preload("leaves.gd").trace_line(self,album_line)
	if absf(flip)>.001:
		var side:=signf(flip)
		var reach:=220.0*absf(flip)
		var x:=238+side*217
		var at:=x-side*reach
		draw_colored_polygon(PackedVector2Array([Vector2(x,456),Vector2(at,456),Vector2(at,52),Vector2(x,76)]),Color("f7f1e5"))
		draw_line(Vector2(at,52),Vector2(at,456),Color("a9b9ae"),2)
func clipping_size(id:String,tex:Texture2D)->Vector2:
	var long_side:=230 if id in SETS[1] and catalogue[id].get("mask","")!="alpha" else 175
	if catalogue[id].get("strip",false):long_side=290
	return tex.get_size()*long_side/maxf(tex.get_width(),tex.get_height())

func page_center(point:Vector2,dims:Vector2)->Vector2:
	return point.clamp(dims*.5,office.PAGE.size-dims*.5)

# A thumbnail can be tilted and cropped. Keep the same point on the original
# print under the hand, even as the folio finishes its opening animation.
func start_clip(at:Vector2)->void:
	_credit("")
	held=hit(at)
	if held.is_empty():return
	press_on_desk=get_transform()*at
	tooltip_text=""
	for tile:Dictionary in tiles:
		if tile.id!=held:continue
		if office.menu=="cut" and office.front.cutting() and not office.front.is_tape(office.front.item()):
			cutting_tile=tile
			album_line=PackedVector2Array([at])
			queue_redraw()
		var spot:Vector2=tile.pose.affine_inverse()*at
		var uv:Vector2=(spot-tile.area.position)/tile.area.size
		var pixel:Vector2=tile.source.position+uv*tile.source.size
		grab_offset=(pixel/tile.tex.get_size()-Vector2(.5,.5))*clipping_size(held,tile.tex)
		break
	office.audio.play("PAPER_PICK")

# Trace on the tilted thumbnail, then project through the exact source
# rectangle used to draw it. Never crop or alter the album original.
func trace_album(at:Vector2)->void:
	if office.front.tool=="free":
		if album_line[-1].distance_to(at)>1.1:
			if album_line.size()>=1600:
				var shorter:=PackedVector2Array()
				for i in range(0,album_line.size(),2):shorter.append(album_line[i])
				album_line=shorter
			album_line.append(at)
	else:album_line=PackedVector2Array([album_line[0],at])
	queue_redraw()

func take_traced(at:Vector2)->void:
	trace_album(at)
	var trial:=PackedVector2Array()
	var tile:=cutting_tile
	var dims:=clipping_size(held,tile.tex)
	var inv:Transform2D=tile.pose.affine_inverse()
	if album_line.size()>2 or album_line[0].distance_to(at)>5:
		for p:Vector2 in album_line:
			var uv:Vector2=(inv*p-tile.area.position)/tile.area.size
			if office.front.tool=="box":uv=uv.clamp(Vector2.ZERO,Vector2.ONE)
			var point:Vector2=(tile.source.position+uv*tile.source.size)/tile.tex.get_size()
			trial.append(office.PAGE.size*.5+(point-Vector2(.5,.5))*dims)
	office.insert(held,office.PAGE.size*.5,trial)

func move_clip(at:Vector2)->void:
	if not is_instance_valid(lifted):
		if at.distance_to(press_on_desk)<7:return
		var tex:=texture(held)
		if not tex:
			cancel()
			return
		lifted=TextureRect.new()
		lifted.name="HeldClipping"
		lifted.texture=tex
		lifted.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		lifted.size=clipping_size(held,tex)
		lifted.mouse_filter=MOUSE_FILTER_IGNORE
		lifted.texture_filter=texture_filter
		lifted.z_index=5
		office.ui.add_child(lifted)
		queue_redraw()
	var center:=at-grab_offset
	if office.PAGE.has_point(at):
		center=office.PAGE.position+page_center(center-office.PAGE.position,lifted.size)
	lifted.position=center-lifted.size*.5

func hit(at:Vector2)->String:
	for i in range(tiles.size()-1,-1,-1):
		var tile:Dictionary=tiles[i]
		var spot:Vector2=tile.pose.affine_inverse()*at
		if not tile.area.has_point(spot):continue
		if catalogue[tile.id].has("mask"):
			var bits:BitMap=tile.bits
			if not bits:continue
			var uv:Vector2=(spot-tile.area.position)/tile.area.size
			var cell:=Vector2i(uv*Vector2(bits.get_size())).clamp(Vector2i.ZERO,bits.get_size()-Vector2i.ONE)
			if not bits.get_bitv(cell):continue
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
	_credit("")
	cutting_tile={}
	album_line.clear()
	if turning:turning.kill()
	if is_instance_valid(lifted):
		lifted.hide()
		lifted.queue_free()
		lifted=null
	held=""
	corner=0;flip=0
	z_index=0
	queue_redraw()

func _credit(key:String)->void:
	if credited==key:return
	credited=key
	credit.hide()
	credit_delay.stop()
	if key.is_empty():return
	var info:Dictionary=catalogue[key]
	var date:String=info.get("date","")
	credit.text=info.title+" · "+info.creator+(" · "+date if date!="" else "")+"  ·  "+info.license+"  ·  "+office.t("右键收藏","Right click to star")
	# Include fallback glyph heights, wrapping and theme line spacing.
	for point:int in range(18,10,-1):
		credit.add_theme_font_size_override("font_size",point)
		if credit.get_line_count()<=credit.get_visible_line_count():break
	credit_delay.start()

func _gui_input(e:InputEvent)->void:
	if office.review:return
	if e is InputEventKey and e.pressed and not query.has_focus():
		if corner!=0 or held!="" or e.echo and e.keycode==KEY_ENTER:return
		match e.keycode:
			KEY_LEFT:turn(-1)
			KEY_RIGHT:turn(1)
			KEY_ENTER:
				closed=not closed
				if closed:query.hide()
				layout()
			_:return
		accept_event()
		return
	if not e is InputEventMouse:return
	mouse=e.position
	if e is InputEventMouseMotion:
		if (held!="" or corner!=0) and not (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
			cancel()
			return
		if corner!=0:
			show_edge(corner*clampf(corner*(grab-mouse.x)/220.0,0,1))
		elif not cutting_tile.is_empty():trace_album(mouse)
		elif held!="":move_clip(get_transform()*mouse)
		elif not closed:_credit(hit(mouse))
		return
	if not e is InputEventMouseButton:return
	if e.pressed:_credit("")
	if e.canceled or (e.pressed and e.button_index==MOUSE_BUTTON_RIGHT and (held!="" or corner!=0)):
		cancel()
		accept_event()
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
			if direction*(grab-mouse.x)>66 or origin.distance_to(mouse)<6:turn(direction)
			else:
				turning=create_tween()
				turning.tween_method(show_edge,flip,0.0,.14)
			return
		if held!="":
			var at:=get_transform()*mouse
			if not cutting_tile.is_empty():
				if office.PAGE.has_point(at):office.insert(held,at-grab_offset-office.PAGE.position)
				elif Rect2(Vector2.ZERO,size).has_point(mouse):take_traced(mouse)
			elif not is_instance_valid(lifted) and at.distance_to(press_on_desk)<7:
				office.insert(held,office.PAGE.size*.5)
			elif office.PAGE.has_point(at):
				office.insert(held,at-grab_offset-office.PAGE.position)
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
		if i>=0 and i<6 and fposmod(mouse.y-52,66)<50:
			if section==CUTOUTS:query.clear()
			section=i;query.hide();spread=0;turn(0)
	elif mouse.y<53:
		if mouse.x>399:
			if query.visible:query.hide()
			else:closed=true
		elif mouse.x>=326 and not query.visible:
			section=CUTOUTS
			query.clear()
		elif mouse.x>240:
			query.placeholder_text=office.t("图名、作者、蕾丝、雕像…","Title, artist, lace, bust…")
			query.show()
			query.grab_focus()
		spread=0;layout()
	elif mouse.y>417 and mouse.y<471:
		if mouse.x<70 or mouse.x>390:
			if turning:turning.kill()
			corner=1 if mouse.x>390 else -1
			grab=mouse.x;origin=mouse;flip=0
		elif mouse.x<221:turn(randi_range(1,maxi(1,page_count-1)))
		elif mouse.x>250:closed=true;turn(0)
	else:
		start_clip(mouse)
