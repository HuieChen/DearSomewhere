extends Control
## The same sleeve layout paints the proof and the final jacket.
const Album=preload("res://scripts/town_sound/record_shop/AlbumCover.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Raw=preload("res://scripts/rebuild/raw_art.gd")
const Lift=preload("res://scripts/ui/bag_object_item.gd")
const PER_PAGE:=6
# Saved IDs are independent of display order.
# Negative Chicago object IDs keep a separate namespace from the original Met IDs.
# This new series opens with the whole original, including the outer circles.
const KANDINSKY_FILES:={
	20000001:"kandinsky_composition_8.jpg",
	20000002:"kandinsky_several_circles.jpg",
	20000003:"kandinsky_yellow_red_blue.jpg",
	20000004:"kandinsky_color_study.jpg",
	20000005:"kandinsky_composition_7.jpg",
	20000006:"kandinsky_circles_in_a_circle.jpg"
}
const PRINTS=[
	[20000001,"构成八号","Composition 8",.5,"康定斯基","Kandinsky","1923"],
	[20000002,"几个圆","Several Circles",.5,"康定斯基","Kandinsky","1926"],
	[20000003,"黄、红、蓝","Yellow–Red–Blue",.5,"康定斯基","Kandinsky","1925"],
	[20000004,"方格中的同心圆","Squares with Concentric Circles",.5,"康定斯基","Kandinsky","1913"],
	[20000005,"构成七号","Composition 7",.5,"康定斯基","Kandinsky","1913"],
	[20000006,"圆中圆","Circles in a Circle",.5,"康定斯基","Kandinsky","1923"],
	[-8987,"绿色中心","Painting with Green Center",.5,"康定斯基","Kandinsky","1913"],
	[36721,"燕子与芙蓉","Swallows and Rose Mallows",.22,"歌川广重","Hiroshige","1838"],
	[437881,"持水壶的女子","Woman with a Water Pitcher",.36,"维米尔","Vermeer","1662"],
	[436535,"麦田与柏树","Wheat Field with Cypresses",.86,"梵高","Van Gogh","1889"],
	[45434,"神奈川冲浪里","The Great Wave",.20,"葛饰北斋","Hokusai","1830–32"],
	[10000001,"行走的人","The One Walking",.5,"Heijnsbroek","Heijnsbroek","2012"],
	[-8991,"即兴曲第30号","Improvisation No. 30",.48,"康定斯基","Kandinsky","1913"],
	[436575,"托莱多风景","View of Toledo",.42,"格列柯","El Greco","1599–1600"],
	[10000002,"抽象的天空","Abstract Sky",.5,"Heijnsbroek","Heijnsbroek","1993"],
	[36490,"凯风快晴","Red Fuji",.96,"葛饰北斋","Hokusai","1830–32"],
	[-8980,"两棵白杨的风景","Landscape with Two Poplars",.5,"康定斯基","Kandinsky","1912"],
	[437654,"马戏团的巡演","Circus Sideshow",.50,"修拉","Seurat","1887–88"],
	[-8983,"三驾马车","Painting with Troika",.42,"康定斯基","Kandinsky","1911"],
	[437853,"威尼斯","Venice",.45,"透纳","Turner","1835"],
	[36937,"蒲原夜雪","Snow at Kanbara",.55,"歌川广重","Hiroshige","1833–34"],
	[436819,"梅达肖像","Mäda Primavesi",.015,"克里姆特","Klimt","1912–13"],
	[10000003,"美与真 12","Beauty & Truth 12",.5,"Heijnsbroek","Heijnsbroek","2007"],
	[56897,"比良暮雪","Snow on Mount Hira",.48,"歌川广重","Hiroshige","1832"],
	[-129849,"穆尔瑙的房屋","Houses at Murnau",.46,"康定斯基","Kandinsky","1909"],
	[436947,"泛舟","Boating",.42,"马奈","Manet","1874"],
	[55433,"大桥骤雨","Sudden Shower",.69,"歌川广重","Hiroshige","1857"],
	[10000004,"别样","Something Else",.5,"Vollers & Heijnsbroek","Vollers & Heijnsbroek","2008"],
	[-150806,"无题","Untitled",.44,"康定斯基","Kandinsky","1916"],
	[10000005,"第 5.089 号","No. 5.089",.5,"Heijnsbroek","Heijnsbroek","1999"]
]
var page:=0
var page_number:Label
var _page_motion:Tween
const PROOF:=Rect2(153,264,512,512)
var table
var proof:=Album.new()
var title_line:=LineEdit.new()
var slider:=HSlider.new()
var framing:Button
var _whole:Dictionary={}
var whole_art:=false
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
	# The title is edited on the sleeve itself. Only the printed lettering is baked.
	title_line.name="SleeveTitleEdit"
	title_line.placeholder_text=studio.t("在这里写唱片名","Enter a record title")
	title_line.tooltip_text=studio.t("点这里改名","Edit the title")
	title_line.accessibility_name=studio.t("唱片名","Record title")
	title_line.max_length=table.title_input.max_length
	title_line.add_theme_font_override("font",proof.print_font)
	title_line.add_theme_color_override("font_color",Album.BLUE)
	for state in ["normal","focus","read_only"]:
		var underline:=StyleBoxFlat.new()
		underline.draw_center=false
		underline.border_width_bottom=2 if state=="focus" else 1
		underline.border_color=Color("a36358") if state=="focus" else Color("524358",.22)
		title_line.add_theme_stylebox_override(state,underline)
	title_line.text_changed.connect(_title_changed)
	title_line.text_submitted.connect(func(_text:String):
		if table._accept_title(title_line) and table.next_button.visible:table.next_button.grab_focus())
	UI.place(title_line,proof,Rect2(20,421,472,44))
	slider.name="SleeveCrop"
	slider.min_value=0
	slider.max_value=1
	slider.step=.001
	slider.value=.5
	slider.tooltip_text=studio.t("拖动图片取景","Drag the picture to frame it")
	slider.value_changed.connect(func(_v:float):refresh())
	UI.place(slider,self,Rect2(165,788,488,44))
	framing=studio.button("",_toggle_frame)
	framing.name="PrintFraming"
	UI.place(framing,self,Rect2(165,784,168,48))
	framing.hide()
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
		UI.place(tile,self,Rect2(788+(index%3)*221,370+int((index%PER_PAGE)/3)*158,194,140))
		var mount:=ColorRect.new()
		mount.color=Color("fff5df")
		mount.mouse_filter=MOUSE_FILTER_IGNORE
		UI.place(mount,tile,Rect2(0,0,194,140))
		var thumb:=TextureRect.new()
		thumb.name="Thumbnail"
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
	for direction in [-1,1]:
		var turn:Button=studio.button("◀" if direction<0 else "▶",_turn.bind(direction))
		turn.name="PrevPrints" if direction<0 else "NextPrints"
		turn.tooltip_text=studio.t("上一组","Previous prints") if direction<0 else studio.t("下一组","Next prints")
		turn.accessibility_name=turn.tooltip_text
		UI.place(turn,self,Rect2(1230 if direction<0 else 1374,756,62,60))
	page_number=studio.label("",20,true)
	page_number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	UI.place(page_number,self,Rect2(1292,756,82,60))
	_show_page(0)
	get_window().focus_exited.connect(cancel_drag)

func _turn(direction:int)->void:
	if table.locked or positioning or is_instance_valid(table.room.studio.drawer):return
	_show_page(wrapi(page+direction,0,ceili(float(PRINTS.size())/PER_PAGE)))
	var sound=table.room.studio.sound_feedback
	if is_instance_valid(sound):sound.play("paper")

func _show_page(index:int)->void:
	page=index
	page_number.text="%d / %d"%[page+1,ceili(float(PRINTS.size())/PER_PAGE)]
	if _page_motion:_page_motion.kill()
	_page_motion=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for i in _tiles.size():
		var tile:=_tiles[i]
		tile.visible=int(i/PER_PAGE)==page
		if not tile.visible:continue
		var thumb:=tile.artwork.get_node("Thumbnail") as TextureRect
		if thumb.texture==null:
			var pixels:=_pixels(i)
			if pixels!=null:
				var picture:=ImageTexture.create_from_image(pixels)
				if _full_by_default(i):
					thumb.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					thumb.texture=picture
				else:
					var frame:=AtlasTexture.new()
					frame.atlas=picture
					frame.region=Rect2(_frame(pixels.get_size(),PRINTS[i][3]))
					thumb.texture=frame
		tile.modulate.a=.28
		_page_motion.tween_property(tile,"modulate:a",1.0,.13).set_delay((i%3)*.018)
	queue_redraw()

func _unhandled_key_input(event:InputEvent)->void:
	if not is_visible_in_tree() or is_instance_valid(table.room.studio.drawer):return
	if event is InputEventKey and event.pressed and event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:
		_turn(-1 if event.keycode==KEY_PAGEUP else 1)
		get_viewport().set_input_as_handled()

func _draw()->void:
	draw_rect(Rect2(PROOF.position+Vector2(6,9),PROOF.size),Color("663e58",.20))
	for i in _tiles.size():
		if not _tiles[i].visible:continue
		var r:=_tiles[i].get_rect()
		draw_rect(Rect2(r.position+Vector2(4,6),r.size),Color("663e58",.19))
		if _selected==i:draw_rect(r.grow(5),Color("864756"),3)

func _full_by_default(i:int)->bool:
	return i>=0 and KANDINSKY_FILES.has(PRINTS[i][0])

static func _pixels(i:int)->Image:
	var id:int=PRINTS[i][0]
	var file:="aic_%d.jpg"%(-id) if id<0 else "met_%d.jpg"%id
	if KANDINSKY_FILES.has(id):file=KANDINSKY_FILES[id]
	elif id>=10000001:file="heijnsbroek_%d.jpg"%(id-10000001)
	var image:=Raw.read("res://assets/record_craft_20261215/"+file)
	if id==-8983 and image!=null and image.get_size()==Vector2i(843,619):
		return image.get_region(Rect2i(32,33,777,552))
	# The museum photograph of this canvas includes a black registration margin.
	if id==436947 and image!=null and image.get_size()==Vector2i(600,453):
		return image.get_region(Rect2i(19,21,562,414))
	if id==436535 and image!=null and image.get_size()==Vector2i(599,477):
		return image.get_region(Rect2i(18,20,559,439))
	return image

func _key()->String:
	return table.cover_source+str(table.source_art_id)+table.source_photo_id

func current_choice()->Dictionary:
	var choice:Dictionary=table._source_data()
	choice.title=table.title_input.text
	choice.pixels=table.pending_photo
	choice.index=_selected
	choice.page=page
	choice.crops=_memo.duplicate()
	choice.frames=_whole.duplicate()
	return choice

func restore_choice(choice:Dictionary)->void:
	if page!=choice.page:_show_page(choice.page)
	_set_source(choice.pixels,choice.cover_source,choice.source_photo_id,choice.source_art_id,choice.index,choice.crop_position)
	# _set_source remembers the outgoing proof. Discard that provisional crop too.
	_memo=choice.crops
	_whole=choice.frames
	whole_art=choice.whole_art
	slider.value=choice.crop_position
	title_line.text=choice.title
	refresh()

func restore_printed_art(jacket:Image,record:Dictionary)->void:
	_set_source(jacket.get_region(Rect2i(Album.PANEL)),str(record.get("cover_source","visual")),
		str(record.get("source_photo_id","")),int(record.get("source_art_id",0)),-1,.5)

func show_missing_source()->void:
	proof.picture=null
	proof.mouse_default_cursor_shape=CURSOR_ARROW
	proof.queue_redraw()
	slider.hide()
	table.next_button.hide()
	caption.text=table.room.studio.t("找不到原图了，请重新挑一张。","Original unavailable. Choose another cover.")

func use_sound()->void:
	if table.locked:return
	_set_source(null,"visual","",0,-1,.5)

func use_art(i:int)->void:
	if table.locked:return
	if page!=int(i/PER_PAGE):_show_page(int(i/PER_PAGE))
	var pixels:=_pixels(i)
	if pixels==null:return
	_set_source(pixels,"print","",PRINTS[i][0],i,PRINTS[i][3])

func use_photo(pixels:Image,id:String)->void:
	if table.locked:return
	_set_source(pixels,"photo",id,0,-1,.5)

func _set_source(pixels:Image,kind:String,photo_id:String,art_id:int,index:int,initial:float)->void:
	cancel_drag()
	if proof.picture!=null:
		_memo[_key()]=slider.value
		if _selected>=0:_whole[_key()]=whole_art
	if table.step==1:table.next_button.show()
	_selected=index
	table.pending_photo=pixels
	table.cover_source=kind
	table.source_photo_id=photo_id
	table.source_art_id=art_id
	whole_art=index>=0 and bool(_whole.get(_key(),_full_by_default(index)))
	proof.picture=ImageTexture.create_from_image(pixels) if pixels!=null else table.cover_viewport.get_texture()
	table.cover_viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if pixels==null else SubViewport.UPDATE_DISABLED
	slider.value=float(_memo.get(_key(),initial))
	var studio=table.room.studio
	if index>=0:
		var item:Array=PRINTS[index]
		caption.text=studio.t(item[1],item[2])+"   ·   "+studio.t(item[4],item[5])+"   ·   "+item[6]
	refresh()
	queue_redraw()

func _toggle_frame()->void:
	if table.locked or positioning or _selected<0 or is_instance_valid(table.room.studio.drawer):return
	whole_art=not whole_art
	refresh()
	var sound=table.room.studio.sound_feedback
	if is_instance_valid(sound):sound.play("paper")

func _title_changed(value:String)->void:
	title_line.add_theme_font_size_override("font_size",Album.title_size(proof.print_font,value))
	if table.missing_title and not preload("res://scripts/town_sound/network/LocalRecordLibrary.gd").clean_title(value).is_empty():
		table.missing_title=false
		table.queue_redraw()

func refresh()->void:
	if proof.picture==null:return
	_title_changed(title_line.text)
	proof.artist=table.artist_input.text
	proof.serial=table.serial
	proof.crop=Rect2(region(Vector2i(proof.picture.get_size())))
	var studio=table.room.studio
	framing.visible=_selected>=0
	if framing.visible:
		framing.text=studio.t("局部取景","Crop") if whole_art else studio.t("显示全图","Full artwork")
		framing.accessibility_name=framing.text
		framing.position.x=325 if whole_art else 165
	slider.position.x=353 if framing.visible else 165
	slider.size.x=300 if framing.visible else 488
	slider.visible=proof.crop.size!=proof.picture.get_size()
	if _selected<0:
		caption.text=studio.t("拖动图片调整取景","Drag the picture to frame it") if slider.visible else ""
	proof.mouse_default_cursor_shape=CURSOR_DRAG if slider.visible else CURSOR_ARROW
	proof.queue_redraw()

func region(dims:Vector2i)->Rect2i:
	if whole_art:return Rect2i(Vector2i.ZERO,dims)
	return _frame(dims,slider.value)

func _frame(dims:Vector2i,position_ratio:float)->Rect2i:
	var extent:=Vector2i((Album.PANEL.size*minf(float(dims.x)/Album.PANEL.size.x,float(dims.y)/Album.PANEL.size.y)).round()).max(Vector2i.ONE)
	return Rect2i(Vector2i((Vector2(dims-extent)*position_ratio).round()),extent)

func cancel_drag()->void:
	if positioning:slider.value=_before
	positioning=false

func _drag(event:InputEvent)->void:
	if table.locked or not slider.visible:return
	if event is InputEventMouseButton:
		if positioning and (event.canceled or (event.pressed and event.button_index==MOUSE_BUTTON_RIGHT)):
			cancel_drag()
		elif event.button_index!=MOUSE_BUTTON_LEFT:return
		elif event.pressed and Album.PANEL.has_point(event.position):
			positioning=true
			_down=event.position
			_before=slider.value
		elif positioning and not event.pressed:
			_frame_at(event.position)
			positioning=false
		else:return
		proof.accept_event()
	elif event is InputEventMouseMotion and positioning:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:_frame_at(event.position)
		else:cancel_drag()
		proof.accept_event()

func _frame_at(at:Vector2)->void:
	var travel:Vector2=(proof.picture.get_size()-proof.crop.size)*Album.PANEL.size/proof.crop.size
	var delta:=at-_down
	slider.value=_before-(delta.x/travel.x if travel.x>travel.y else delta.y/travel.y)
