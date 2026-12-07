extends Control

const Arrangement = preload("res://scripts/town_sound/studio/Arrangement.gd")
const Timeline = preload("res://scripts/town_sound/studio/Timeline.gd")
const Library = preload("res://scripts/town_sound/network/LocalRecordLibrary.gd")
const Press = preload("res://scripts/town_sound/record_shop/PressingTable.gd")
const Visual = preload("res://scripts/town_sound/visual/VisualCanvas.gd")
const Words = preload("res://extensions/collage_letter/scripts/v3/chinese.gd")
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

func _ready() -> void:
	name = "PostalRecordStudio"
	size = Vector2(1600,900)
	Words.locale=locale
	model.project_path=SAVED+"/arrangement.json"
	library.root_path=SAVED+"/records"
	model.load_project()
	add_child(player)
	var room_art:=TextureRect.new()
	room_art.texture=load("res://scripts/rebuild/authored_bitmap.gd").texture("res://assets/authoring/coastal_shop_interiors_20261206/record_store.webp")
	room_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	room_art.size=size;room_art.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(room_art)
	mixer=Control.new()
	mixer.size=size
	add_child(mixer)
	load("res://scripts/ui/paper_ui.gd").paper_leaf(mixer,Rect2(58,36,1485,803))
	place(label(t("唱片店里的声音制作台","The record shop's sound desk"),34),Rect2(114,65,1200,62))
	load_samples()
	place(samples,Rect2(114,166,550,56))
	for i in 4: track.add_item(t("音轨 ","Track ")+str(i+1))
	place(track,Rect2(693,166,194,56))
	place(button(t("放上音轨","Add to track"),add_sample),Rect2(907,166,215,56))
	timeline=Timeline.new()
	timeline.arrangement=model
	timeline.edited.connect(edited)
	timeline.seek_requested.connect(func(seconds:float): timeline.playhead=seconds;timeline.queue_redraw())
	place(timeline,Rect2(114,278,1360,320))
	place(button(t("试听 / 停止","Listen / Stop"),play_mix),Rect2(114,647,220,61))
	place(button(t("拿走选段","Remove clip"),remove_clip),Rect2(359,647,210,61))
	place(button(t("压制这张唱片","Press this record"),begin_press),Rect2(801,647,285,61))
	place(button(t("我的唱片架","My record shelf"),open_shelf),Rect2(1115,647,268,61))
	status=label(t("选一段声音放上音轨。拖动波形可以移动，拖边缘可以裁剪。","Place a sound on a track. Drag its waveform to move it or its edges to trim."),20)
	place(status,Rect2(114,752,1380,65))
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
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return node

func button(caption:String,action:Callable) -> Button:
	var node:=Button.new()
	node.text=word(caption)
	node.add_theme_font_size_override("font_size",21)
	var paper=load("res://scripts/ui/paper_ui.gd")
	paper.apply_button_style(node,false);paper.apply_stationery_action(node,false)
	node.pressed.connect(action)
	return node

func place(node:Control,r:Rect2) -> void:
	if node is OptionButton:
		var paper=load("res://scripts/ui/paper_ui.gd")
		paper.apply_button_style(node,false);paper.apply_stationery_action(node,false)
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

func panel() -> VBoxContainer:
	close_drawer()
	drawer=Panel.new()
	drawer.position=Vector2(325,120)
	drawer.size=Vector2(950,675)
	drawer.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(drawer)
	var scroll:=ScrollContainer.new()
	scroll.position=Vector2(35,32)
	scroll.size=Vector2(880,540)
	drawer.add_child(scroll)
	var column:=VBoxContainer.new()
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	var back:=button(t("放回","Put back"),close_drawer)
	back.position=Vector2(700,592);back.size=Vector2(210,54)
	drawer.add_child(back)
	return column

func choose_photo(callback:Callable) -> void:
	var column:=panel()
	var folder:=DirAccess.open("user://photos")
	if folder:
		for file in folder.get_files():
			if file.get_extension().to_lower() not in ["png","jpg","webp"]:continue
			var path:="user://photos/"+file
			column.add_child(button(file.get_basename(),func():
				var photo:=Image.load_from_file(path)
				if photo!=null:callback.call(photo,{"photo_id":file});close_drawer()))
	if column.get_child_count()==0:
		column.add_child(label(t("用相机拍下的照片会放在这里。","Photos taken with your camera appear here.")))

func open_shelf() -> void:
	var column:=panel()
	for record in library.list_records():
		var sleeve:=button(str(record.title)+"   /   "+str(record.artist),func():
			player.stream=AudioStreamWAV.load_from_file(record.final_audio_path)
			if player.stream:player.play())
		var cover:=Image.load_from_file(record.cover_path)
		if cover!=null:
			cover.resize(94,94,Image.INTERPOLATE_LANCZOS)
			sleeve.icon=ImageTexture.create_from_image(cover)
		column.add_child(sleeve)
	if column.get_child_count()==0:
		column.add_child(label(t("压好的唱片会放在这里。","Your pressed records go here.")))

func close_drawer() -> void:
	if is_instance_valid(drawer):
		remove_child(drawer)
		drawer.queue_free()
	drawer=null
	player.stop()

func step_back() -> bool:
	if is_instance_valid(drawer):close_drawer();return true
	if is_instance_valid(press):return_to_mixer();return true
	return false

func save_game() -> bool:
	var success:bool=model.save_project()
	if not success and is_instance_valid(status):status.text=word(model.error)
	return success

