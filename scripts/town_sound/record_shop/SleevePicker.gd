extends Control
## The same sleeve layout paints the proof and the final jacket.
const Album=preload("res://scripts/town_sound/record_shop/AlbumCover.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Raw=preload("res://scripts/rebuild/raw_art.gd")
const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
const Lift=preload("res://scripts/ui/bag_object_item.gd")
const PRINTS=[
	[45434,"神奈川冲浪里","The Great Wave",.20],
	[36721,"燕子与芙蓉","Swallows and Rose Mallows",.22],
	[55433,"大桥骤雨","Sudden Shower",.69],
	[36937,"蒲原夜雪","Snow at Kanbara",.55],
	[36490,"凯风快晴","Red Fuji",.96],
	[56897,"比良暮雪","Snow on Mount Hira",.48]
]
const PROOF:=Rect2(153,264,512,512)
var table
var proof:=Album.new()
var slider:=HSlider.new()
var caption:Label
var choices:=HBoxContainer.new()
var positioning:=false
var _down:=Vector2.ZERO
var _before:=.5
var _selected:=-1
var _tiles:Array[Button]=[]
var _memo:Dictionary={}

func _ready()->void:
	var studio=table.room.studio
	mouse_filter=MOUSE_FILTER_IGNORE
	proof.name="SleeveProof"
	proof.print_font=table.get_theme_default_font()
	proof.mouse_default_cursor_shape=CURSOR_DRAG
	proof.gui_input.connect(_drag)
	UI.place(proof,self,PROOF)
	slider.name="SleeveCrop"
	slider.min_value=0
	slider.max_value=1
	slider.step=.001
	slider.value=.5
	slider.tooltip_text=studio.t("拖动图片取景","Drag the picture to frame it")
	slider.value_changed.connect(func(_v:float):refresh())
	UI.place(slider,self,Rect2(165,788,488,44))
	UI.place(choices,self,Rect2(790,278,666,54))
	choices.add_theme_constant_override("separation",24)
	var generated:Button=studio.button(studio.t("声音画面","Sound image"),use_sound)
	generated.name="UseSoundCover"
	var photo:Button=studio.button(studio.t("我的照片","My photos"),table.select_photo_cover)
	photo.name="ChoosePhotoCover"
	for choice in [generated,photo]:
		choice.custom_minimum_size=Vector2(304,52)
		choices.add_child(choice)
	for index in PRINTS.size():
		var item:Array=PRINTS[index]
		var tile:=Lift.new()
		tile.name="Print_%d"%item[0]
		tile.tooltip_text=studio.t(item[1],item[2])
		tile.accessibility_name=tile.tooltip_text
		tile.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		UI.place(tile,self,Rect2(788+(index%3)*221,370+int(index/3)*158,194,140))
		var mount:=ColorRect.new()
		mount.color=Color("fff5df")
		mount.mouse_filter=MOUSE_FILTER_IGNORE
		UI.place(mount,tile,Rect2(0,0,194,140))
		var thumb:=TextureRect.new()
		thumb.texture=Bitmap.texture(_path(index))
		thumb.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		thumb.mouse_filter=MOUSE_FILTER_IGNORE
		UI.place(thumb,mount,Rect2(7,7,180,126))
		tile.attach_art(mount)
		tile.mouse_entered.connect(tile.set_raised.bind(true))
		tile.pressed.connect(use_art.bind(index))
		_tiles.append(tile)
	caption=studio.label("",21,true)
	UI.place(caption,self,Rect2(790,678,650,56))
	get_window().focus_exited.connect(cancel_drag)

func _draw()->void:
	draw_rect(Rect2(PROOF.position+Vector2(6,9),PROOF.size),Color("663e58",.20))
	for i in _tiles.size():
		var r:=_tiles[i].get_rect()
		draw_rect(Rect2(r.position+Vector2(4,6),r.size),Color("663e58",.19))
		if _selected==i:draw_rect(r.grow(5),Color("864756"),3)

func _path(i:int)->String:
	return "res://assets/record_craft_20261215/met_%d.jpg"%PRINTS[i][0]

func _key()->String:
	return table.cover_source+str(table.source_art_id)+table.source_photo_id

func use_sound()->void:
	if table.locked:return
	_set_source(null,"visual","",0,-1,.5)

func use_art(i:int)->void:
	if table.locked:return
	var pixels:=Raw.read(_path(i))
	if pixels==null:return
	_set_source(pixels,"print","",PRINTS[i][0],i,PRINTS[i][3])

func use_photo(pixels:Image,id:String)->void:
	if table.locked:return
	_set_source(pixels,"photo",id,0,-1,.5)

func _set_source(pixels:Image,kind:String,photo_id:String,art_id:int,index:int,initial:float)->void:
	if proof.picture!=null:_memo[_key()]=slider.value
	_selected=index
	table.pending_photo=pixels
	table.cover_source=kind
	table.source_photo_id=photo_id
	table.source_art_id=art_id
	proof.picture=ImageTexture.create_from_image(pixels) if pixels!=null else table.cover_viewport.get_texture()
	table.cover_viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if pixels==null else SubViewport.UPDATE_DISABLED
	slider.value=float(_memo.get(_key(),initial))
	var studio=table.room.studio
	caption.text=studio.t("拖动图片调整取景","Drag the picture to frame it")
	if index>=0:
		var item:Array=PRINTS[index]
		var author:String=studio.t("葛饰北斋","Hokusai") if art_id in [36490,45434] else studio.t("歌川广重","Hiroshige")
		caption.text=studio.t(item[1],item[2])+"   ·   "+author
	refresh()
	queue_redraw()

func refresh()->void:
	if proof.picture==null:return
	proof.album_title=table.title_input.text
	proof.artist=table.artist_input.text
	proof.serial=table.serial
	proof.crop=Rect2(region(Vector2i(proof.picture.get_size())))
	slider.visible=proof.crop.size!=proof.picture.get_size()
	proof.mouse_default_cursor_shape=CURSOR_DRAG if slider.visible else CURSOR_ARROW
	proof.queue_redraw()

func region(dims:Vector2i)->Rect2i:
	var extent:=Vector2i((Album.PANEL.size*minf(float(dims.x)/Album.PANEL.size.x,float(dims.y)/Album.PANEL.size.y)).round()).max(Vector2i.ONE)
	return Rect2i(Vector2i((Vector2(dims-extent)*slider.value).round()),extent)

func cancel_drag()->void:
	if positioning:slider.value=_before
	positioning=false

func _drag(event:InputEvent)->void:
	if table.locked or not slider.visible:return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		positioning=event.pressed and Album.PANEL.has_point(event.position)
		_down=event.position
		_before=slider.value
		proof.accept_event()
	elif event is InputEventMouseMotion and positioning:
		var travel:Vector2=(proof.picture.get_size()-proof.crop.size)*Album.PANEL.size/proof.crop.size
		var delta:Vector2=event.position-_down
		slider.value=_before-(delta.x/travel.x if travel.x>travel.y else delta.y/travel.y)
		proof.accept_event()
