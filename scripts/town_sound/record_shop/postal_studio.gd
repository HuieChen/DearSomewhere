extends Control
signal keepsake_action(word:String, source:String)

const Arrangement = preload("res://scripts/town_sound/studio/Arrangement.gd")
const Timeline = preload("res://scripts/town_sound/studio/Timeline.gd")
const Library = preload("res://scripts/town_sound/network/LocalRecordLibrary.gd")
const Press = preload("res://scripts/town_sound/record_shop/PressingTable.gd")
const Visual = preload("res://scripts/town_sound/visual/VisualCanvas.gd")
const Words = preload("res://extensions/collage_letter/scripts/v3/chinese.gd")
const Paper = preload("res://scripts/ui/paper_ui.gd")
const LiftedObject = preload("res://scripts/ui/bag_object_item.gd")
const SAVED := "user://postal_record_studio"
var locale := "zh"
var day := 1
var studio = self
var library = Library.new()
var model = Arrangement.new()
var timeline
var press
var mixer: Control
var drawer: Control
var status: Label
var player := AudioStreamPlayer.new()
var samples := OptionButton.new()
var sample_items: Array[Dictionary] = []
var track := OptionButton.new()
var mixing := false
var shelf_status:Label
var shelf_track:=""

func _ready() -> void:
	name = "PostalRecordStudio"
	size = Vector2(1600,900)
	Words.locale=locale
	model.project_path=SAVED+"/arrangement.json"
	library.root_path=SAVED+"/records"
	model.load_project()
	# Player-made recordings obey the same effects control as the field recorder.
	player.bus="SolmereFoley" if AudioServer.get_bus_index("SolmereFoley")>=0 else "Master"
	player.volume_db=-12.0
	add_child(player)
	player.finished.connect(func():
		shelf_track=""
		if is_instance_valid(shelf_status):shelf_status.text="")
	var room_art:=TextureRect.new()
	room_art.texture=load("res://scripts/rebuild/authored_bitmap.gd").texture("res://assets/authoring/coastal_shop_interiors_20261206/record_store.webp")
	room_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	room_art.size=size;room_art.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(room_art)
	mixer=Control.new()
	mixer.size=size
	add_child(mixer)
	Paper.paper_leaf(mixer,Rect2(170,123,1260,683))
	place(label(t("声音制作台","The sound desk"),34),Rect2(214,151,1172,51))
	load_samples()
	place(samples,Rect2(214,219,432,52))
	for i in 4: track.add_item(t("音轨 ","Track ")+str(i+1))
	place(track,Rect2(664,219,154,52))
	place(button(t("放上音轨","Add to track"),add_sample),Rect2(838,219,218,52))
	timeline=Timeline.new()
	timeline.arrangement=model
	timeline.edited.connect(edited)
	timeline.seek_requested.connect(func(seconds:float): timeline.playhead=seconds;timeline.queue_redraw())
	place(timeline,Rect2(214,296,1172,318))
	place(button(t("试听 / 停止","Listen / Stop"),play_mix),Rect2(214,645,202,55))
	place(button(t("拿走选段","Remove clip"),remove_clip),Rect2(432,645,202,55))
	place(button(t("压制唱片","Press record"),begin_press),Rect2(921,645,214,55))
	place(button(t("我的唱片架","My record shelf"),open_shelf),Rect2(1152,645,234,55))
	status=label("",20)
	Paper.contain_caption(status,2)
	place(status,Rect2(214,722,1172,54))
	if not model.error.is_empty():status.text=word(model.error)

func t(zh:String,en:String) -> String:
	return en if locale=="en" else zh

func word(value:String) -> String:
	return Words.show(value) if locale=="en" else value

func label(caption:String, point:int=20) -> Label:
	var node:=Label.new()
	node.text=word(caption)
	node.add_theme_font_override("font",preload("res://assets/fonts/grandma_20261205/Xiaolai-Regular.ttf"))
	node.add_theme_font_size_override("font_size",point)
	node.add_theme_color_override("font_color",Color("403b35"))
	node.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	Paper.contain_caption(node)
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return node

func button(caption:String,action:Callable) -> Button:
	var node:=Button.new()
	node.text=word(caption)
	node.add_theme_font_size_override("font_size",21)
	Paper.apply_button_style(node,false)
	Paper.apply_stationery_action(node,false)
	Paper.NavigationMark.caption(node,node.text)
	node.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	node.pressed.connect(action)
	return node

func place(node:Control,r:Rect2) -> void:
	if node is OptionButton:
		Paper.apply_button_style(node,false)
		Paper.apply_stationery_action(node,false)
	mixer.add_child(node)
	node.position=r.position
	node.size=r.size

func load_samples() -> void:
	for kind in ["wind","water","fire"]:
		var wav = load("res://art/town_sound_cc0/"+kind+".wav") as AudioStreamWAV
		if wav:
			var names:Dictionary={"wind":t("风","Wind"),"water":t("流水","Water"),"fire":t("炉火","Fire")}
			register_sample("shop_"+kind,names[kind],wav.get_length(),kind)
	var folder:=DirAccess.open("user://recordings")
	if folder:
		for file in folder.get_files():
			if file.get_extension().to_lower()!="wav":continue
			var wav:=AudioStreamWAV.load_from_file("user://recordings/"+file)
			if wav:register_sample("field_"+file,file.get_basename(),wav.get_length(),"pulse")

func register_sample(id:String,caption:String,duration:float,kind:String) -> void:
	sample_items.append({"id":id,"name":caption,"duration":minf(duration,60.0),"sound_kind":kind})
	samples.add_item(caption)

func add_sample() -> void:
	if samples.selected < 0:return
	var index:int=model.add_sample(sample_items[samples.selected],track.selected,timeline.playhead)
	if index<0:return
	timeline.selected=index
	edited()

func edited() -> void:
	player.stop()
	timeline.queue_redraw()
	save_game()

func remove_clip() -> void:
	if timeline.selected<0 or timeline.selected>=model.clips.size():return
	model.clips.remove_at(timeline.selected)
	timeline.selected=-1
	edited()

func play_mix() -> void:
	if player.playing:player.stop();return
	if mixing:return
	mixing=true
	var wav = await model.mix_async()
	mixing=false
	if wav==null:status.text=word(model.error);return
	player.stream=wav
	player.play()

func begin_press() -> void:
	if mixing or is_instance_valid(press):return
	mixing=true
	player.stop()
	var wav = await model.mix_async()
	mixing=false
	if wav==null:status.text=word(model.error);return
	if not is_inside_tree():return
	press=Press.new()
	press.name="PressingTable"
	press.room=self
	press.model=model
	press.audio=wav
	press.profile=Visual.parse_prompt(model.prompt,model.seed_value)
	mixer.hide()
	add_child(press)

func return_to_mixer() -> void:
	if is_instance_valid(press):
		remove_child(press)
		press.queue_free()
	press=null
	mixer.show()

func panel(heading:String,paper_size:=Vector2(760,525)) -> VBoxContainer:
	close_drawer()
	drawer=Control.new()
	drawer.size=size
	drawer.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(drawer)
	var shade:=ColorRect.new()
	shade.color=Color(.19,.13,.12,.20)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	Paper.place(shade,drawer,Rect2(Vector2.ZERO,size))
	var paper:=Paper.paper_leaf(drawer,Rect2((size-paper_size)*.5,paper_size))
	var title:=label(heading,30)
	Paper.place(title,paper,Rect2(42,28,paper_size.x-84,48))
	var scroll:=ScrollContainer.new()
	scroll.position=Vector2(42,87)
	scroll.size=Vector2(paper_size.x-84,paper_size.y-180)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	paper.add_child(scroll)
	var column:=VBoxContainer.new()
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",12)
	scroll.add_child(column)
	var back:=button(t("放回","Put back"),close_drawer)
	back.add_theme_stylebox_override("focus",Paper.label_stock(Color("ebdbc0"),Paper.ACTION_INSET))
	Paper.place(back,paper,Rect2(paper_size.x-221,paper_size.y-72,179,48))
	back.grab_focus()
	return column

func choose_photo(callback:Callable) -> void:
	var column:=panel(t("选一张照片","Choose a photograph"))
	var folder:=DirAccess.open("user://photos")
	if folder:
		for file in folder.get_files():
			if file.get_extension().to_lower() not in ["png","jpg","webp"]:continue
			var path:="user://photos/"+file
			var choice:=button(file.get_basename(),func():
				var photo:=Image.load_from_file(path)
				if photo!=null:callback.call(photo,{"photo_id":file});close_drawer())
			choice.custom_minimum_size.y=48
			column.add_child(choice)
	if column.get_child_count()==0:
		column.add_child(label(t("用相机拍下的照片会放在这里。","Photos taken with your camera appear here.")))

func open_shelf() -> void:
	close_drawer()
	mixer.hide()
	drawer=Control.new()
	drawer.name="RecordShelf"
	drawer.size=size
	drawer.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(drawer)
	var shade:=ColorRect.new()
	shade.color=Color(.18,.12,.17,.20)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	Paper.place(shade,drawer,Rect2(Vector2.ZERO,size))
	var title:=label(t("我的唱片","My records"),34)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color",Color("fff6df"))
	title.add_theme_color_override("font_outline_color",Color("544254"))
	title.add_theme_constant_override("outline_size",4)
	Paper.place(title,drawer,Rect2(565,113,470,64))
	var back:=Paper.paper_action(drawer,t("放回","Put back"),Rect2(686,792,228,52),close_drawer)
	back.grab_focus()
	shelf_status=label("",21)
	shelf_status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	shelf_status.add_theme_color_override("font_color",Color("fff6df"))
	shelf_status.add_theme_color_override("font_outline_color",Color("544254"))
	shelf_status.add_theme_constant_override("outline_size",3)
	Paper.place(shelf_status,drawer,Rect2(480,724,640,44))
	var records:Array=library.list_records()
	if records.is_empty():
		shelf_status.text=""
		return
	var columns:=mini(3,records.size())
	var side:=332.0 if columns==1 else 274.0
	var pitch:=side+35.0
	var width:=pitch*columns+22.0
	var browsable:=ScrollContainer.new()
	browsable.name="BrowseSleeves"
	browsable.follow_focus=true
	browsable.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	Paper.place(browsable,drawer,Rect2((size.x-width)*.5,210,width,495))
	var grid:=GridContainer.new()
	grid.columns=columns
	grid.add_theme_constant_override("h_separation",21)
	grid.add_theme_constant_override("v_separation",22)
	browsable.add_child(grid)
	for record in records:
		var sleeve:=LiftedObject.new()
		sleeve.name="RecordSleeve"
		sleeve.custom_minimum_size=Vector2(side+14,side+67)
		sleeve.accessibility_name=t("试听 ","Listen to ")+str(record.title)
		sleeve.tooltip_text=str(record.title)+" · "+str(record.artist)
		sleeve.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		grid.add_child(sleeve,true)
		var cover_box:=Rect2(12,16,side-10,side-10)
		var shadow:=ColorRect.new()
		shadow.color=Color(.20,.12,.16,.35)
		shadow.mouse_filter=Control.MOUSE_FILTER_IGNORE
		Paper.place(shadow,sleeve,Rect2(cover_box.position+Vector2(5,7),cover_box.size))
		var cover_art:=Paper.texture(sleeve,"",cover_box)
		cover_art.name="RecordCover"
		var cover:=Image.load_from_file(record.cover_path)
		if cover!=null:cover_art.texture=ImageTexture.create_from_image(cover)
		sleeve.attach_art(cover_art)
		var tag:=label(str(record.title),21)
		tag.name="SleeveTitle"
		tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		tag.add_theme_color_override("font_color",Color("fff6df"))
		tag.add_theme_color_override("font_outline_color",Color("544254"))
		tag.add_theme_constant_override("outline_size",4)
		Paper.place(tag,sleeve,Rect2(9,side+20,side-4,38))
		sleeve.mouse_entered.connect(sleeve.set_raised.bind(true))
		sleeve.pressed.connect(_listen_to_record.bind(record))

func _listen_to_record(record:Dictionary)->void:
	var path:=str(record.final_audio_path)
	if player.playing and shelf_track==path:
		player.stop()
		shelf_track=""
		shelf_status.text=""
		return
	var audio:=AudioStreamWAV.load_from_file(path)
	if audio==null:
		shelf_status.text=t("这张唱片暂时读不到。","This record is unavailable.")
		return
	shelf_track=path
	player.stream=audio
	player.play()
	shelf_status.text=t("正在试听 · ","Playing · ")+str(record.title)

func close_drawer() -> void:
	if is_instance_valid(drawer):
		if drawer.name=="RecordShelf":mixer.show()
		remove_child(drawer)
		drawer.queue_free()
	drawer=null
	shelf_status=null
	shelf_track=""
	player.stop()

func step_back() -> bool:
	if is_instance_valid(drawer):close_drawer();return true
	if is_instance_valid(press):return_to_mixer();return true
	return false

func save_game() -> bool:
	var success:bool=model.save_project()
	if not success and is_instance_valid(status):status.text=word(model.error)
	return success

