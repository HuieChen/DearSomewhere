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
const Camera=preload("res://scripts/ui/field_camera.gd")
var photo_directory:="user://photos"
const SAVED := "user://postal_record_studio"
var locale := "zh"
var day := 1
var sound_feedback:Node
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
var playing_caption:=""
var _reading_sleeve:Button
var undo_stack:Array[Dictionary]=[]
var redo_stack:Array[Dictionary]=[]
var undo_button:Button
var redo_button:Button
var mix_button:Button
var remove_button:Button
var press_button:Button
var audition_button:Button
var add_button:Button
var mute_button:Button
var gain_options:OptionButton
const LEVELS:Array[float]=[0.0,.25,.5,.75,1.0,1.25,1.5]
var _revision:=0
var _last_saved:Dictionary={}
var _pending_edit:Dictionary={}
var _playing_mix:=false
var room_art:TextureRect
var beat_tab:Button

func _ready() -> void:
	name = "PostalRecordStudio"
	size = Vector2(1600,900)
	Words.locale=locale
	model.project_path=SAVED+"/arrangement.json"
	library.root_path=SAVED+"/records"
	_read_tape()
	# Player-made recordings obey the same effects control as the field recorder.
	player.bus="SolmereFoley" if AudioServer.get_bus_index("SolmereFoley")>=0 else "Master"
	player.volume_db=-12.0
	add_child(player)
	if is_instance_valid(sound_feedback) and sound_feedback.has_method("focus_story_recording"):sound_feedback.call("focus_story_recording",player)
	player.finished.connect(func():
		shelf_track=""
		if is_instance_valid(shelf_status):_shelf_note(""))
	room_art=TextureRect.new()
	room_art.texture=load("res://scripts/rebuild/authored_bitmap.gd").texture("res://assets/authoring/coastal_shop_interiors_20261206/record_store.webp")
	room_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	room_art.size=size;room_art.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(room_art)
	mixer=Control.new()
	mixer.size=size
	add_child(mixer)
	var worktop:=TextureRect.new()
	worktop.texture=load("res://scripts/rebuild/authored_bitmap.gd").texture("res://assets/record_craft_20261215/counter.png")
	worktop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	worktop.mouse_filter=MOUSE_FILTER_IGNORE
	place(worktop,Rect2(Vector2.ZERO,size))
	var heading:=Paper.paper_heading(mixer,t("声音剪接","Sound cutting"),Rect2(110,238,500,44),28)
	heading.mouse_filter=MOUSE_FILTER_IGNORE
	load_samples()
	samples.name="RecordSamples"
	place(samples,Rect2(110,295,252,52))
	samples.item_selected.connect(func(_index:int):player.stop();_playing_mix=false;_sync_actions())
	audition_button=button(t("听一听","Audition"),audition_sample)
	audition_button.name="AuditionSample"
	place(audition_button,Rect2(110,355,252,48))
	for i in 4:track.add_item(t("纸带 ","Tape ")+str(i+1))
	track.name="RecordTrack"
	track.item_selected.connect(_choose_tape)
	place(track,Rect2(110,435,252,48))
	add_button=button(t("放上纸带","Add to tape"),add_sample)
	add_button.name="AddRecordSample"
	place(add_button,Rect2(110,498,252,52))
	mute_button=button(t("静音","Mute"),toggle_track_mute)
	mute_button.name="MuteRecordTape"
	place(mute_button,Rect2(110,560,118,44))
	gain_options=OptionButton.new()
	gain_options.name="RecordTapeLevel"
	gain_options.tooltip_text=t("纸带音量","Tape volume")
	for level:float in LEVELS:
		gain_options.add_item("%d%%"%roundi(level*100))
		gain_options.set_item_metadata(gain_options.item_count-1,level)
	gain_options.item_selected.connect(func(index:int):
		if model.local_read_failed:return
		_remember()
		model.gains[track.selected]=float(gain_options.get_item_metadata(index))
		edited())
	place(gain_options,Rect2(244,560,118,44))
	timeline=Timeline.new()
	timeline.locale=locale
	timeline.view_seconds=clampf(ceilf(model.length()/5.0)*5.0+5.0,15.0,60.0)
	timeline.arrangement=model
	timeline.edit_started.connect(_remember)
	timeline.edited.connect(edited)
	timeline.selected_changed.connect(func(_index:int):_sync_actions())
	timeline.seek_requested.connect(_seek)
	timeline.tape_chosen.connect(_choose_tape)
	place(timeline,Rect2(410,278,1072,318))
	mix_button=button(t("试听","Listen"),play_mix)
	mix_button.name="ListenArrangement"
	place(mix_button,Rect2(110,645,210,52))
	remove_button=button(t("拿走选段","Remove clip"),remove_clip)
	remove_button.name="RemoveRecordClip"
	place(remove_button,Rect2(338,645,210,52))
	undo_button=button(t("撤回","Undo"),undo_edit)
	undo_button.name="UndoRecordEdit"
	undo_button.tooltip_text=t("撤回 · Ctrl+Z","Undo · Ctrl+Z")
	place(undo_button,Rect2(568,645,170,52))
	redo_button=button(t("重做","Redo"),redo_edit)
	redo_button.name="RedoRecordEdit"
	redo_button.tooltip_text=t("重做 · Ctrl+Shift+Z","Redo · Ctrl+Shift+Z")
	place(redo_button,Rect2(754,645,170,52))
	beat_tab=button(t("用录音排节奏","Make a rhythm"),open_beats)
	beat_tab.name="OpenBeatSlip"
	beat_tab.tooltip_text=t("把两段录音剪成八拍，试听后再接到纸带上。","Arrange two recordings over eight beats, then listen before adding them.")
	place(beat_tab,Rect2(1188,221,290,47))
	press_button=button(t("去做唱片","Make a record"),begin_press)
	press_button.name="BeginRecordPress"
	place(press_button,Rect2(1090,645,340,52))
	place(button(t("我的唱片架","My record shelf"),open_shelf),Rect2(1160,732,270,52))
	status=label("",20)
	Paper.contain_caption(status,2)
	place(status,Rect2(110,727,1010,58))
	if model.local_read_failed:status.text=""
	elif not model.error.is_empty():status.text=word(model.error)
	elif model.clips.is_empty():status.text=t("选一段录音放上纸带，或用两段录音排节奏。","Add a recording to the tape, or make a rhythm from two sounds.")
	else:status.text=t("拖动纸带移动，拉两端裁短。","Move a strip to place it. Pull either end to trim.")
	player.finished.connect(func():
		_playing_mix=false
		if mixer.visible:status.text=""
		_sync_actions())
	get_window().focus_exited.connect(func():
		if is_instance_valid(timeline):timeline.cancel_drag())
	_sync_actions()

func t(zh:String,en:String) -> String:
	return en if locale=="en" else zh

func word(value:String) -> String:
	return Words.show(value) if locale=="en" else value

func label(caption:String, point:int=20, literal:=false) -> Label:
	var node:=Label.new()
	node.text=caption if literal else word(caption)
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
	# Open a take on demand. Reading every full-length WAV at entry can stall the shop.
	var directory:String=model.recording_directory
	if not DirAccess.dir_exists_absolute(directory):return
	var files:=DirAccess.get_files_at(directory)
	files.sort()
	files.reverse()
	var first_field:=sample_items.size()
	for file:String in files:
		if file.get_extension().to_lower()!="wav" or file.ends_with(".pending.wav"):continue
		var path:=directory.path_join(file)
		var metadata:Dictionary=Camera.Metadata.read(path+".json")
		var duration:=float(metadata.get("seconds",0.0))
		if duration<=0 or not is_finite(duration):
			var wav:=AudioStreamWAV.load_from_file(path)
			if wav==null:continue
			duration=wav.get_length()
		if duration<=0:continue
		var title:=str(metadata.get("name",""))
		if title.is_empty():
			var detail:=preload("res://scripts/ui/recorder_details.gd").label_for(metadata,locale)
			var place:=Camera.Metadata.location_label(metadata,locale)
			title=place+" · "+detail if not place.is_empty() and not detail.is_empty() else place+detail
		if title.is_empty():title=t("随身录音 ","Field recording ")+str(sample_items.size()-first_field+1)
		register_sample("field_"+file,title,duration,"pulse")
		samples.set_item_tooltip(samples.item_count-1,title+" · %ds"%ceili(duration))
	if sample_items.size()>first_field:samples.select(first_field)

func register_sample(id:String,caption:String,duration:float,kind:String) -> void:
	sample_items.append({"id":id,"name":caption,"duration":minf(duration,60.0),"sound_kind":kind})
	samples.add_item(caption)

func _project_snapshot()->Dictionary:
	var state:=_snapshot()
	# Undo shares a live label. The save comparison must keep its own copy.
	state.sleeve_draft=model.sleeve_draft.duplicate(true)
	state.prompt=model.prompt
	state.seed=model.seed_value
	return state

func _read_tape()->void:
	var loaded:bool=model.load_project()
	if loaded or not model.local_read_failed:_last_saved=_project_snapshot()
	if not is_instance_valid(timeline):return
	timeline.view_seconds=clampf(ceilf(model.length()/5.0)*5.0+5.0,15.0,60.0)
	timeline.queue_redraw()
	status.text=t("纸带已读回。","Tape restored.") if loaded else ""
	_sync_actions()

func add_sample() -> void:
	if model.local_read_failed:
		_read_tape()
		return
	if samples.selected < 0 or mixing or timeline.playhead>=60.0:return
	_remember()
	var index:int=model.add_sample(sample_items[samples.selected],track.selected,timeline.playhead)
	if index<0:return
	timeline.selected=index
	_choose_tape(track.selected)
	timeline.playhead=minf(59.8,model.length())
	edited()

func edited() -> void:
	if model.local_read_failed:return
	if not _pending_edit.is_empty():
		if _pending_edit!=_snapshot():
			undo_stack.append(_pending_edit)
			if undo_stack.size()>30:undo_stack.pop_front()
			redo_stack.clear()
		_pending_edit={}
	# Detach on the last removal. Undo can still recover the previous mix and its label.
	if model.clips.is_empty():model.sleeve_draft={}
	_revision+=1
	player.stop()
	_playing_mix=false
	timeline.view_seconds=clampf(ceilf(model.length()/5.0)*5.0+5.0,15.0,60.0)
	timeline.queue_redraw()
	if save_game():status.text=t("纸带已放好。","Tape saved.")
	_sync_actions()

func _snapshot()->Dictionary:
	# Tape edits share the current label, so undoing a trim cannot roll back the player's words.
	return {"clips":model.clips.duplicate(true),"muted":model.muted.duplicate(),"gains":model.gains.duplicate(),"sleeve_draft":model.sleeve_draft}

func _remember()->void:
	_pending_edit=_snapshot()

func _restore(state:Dictionary)->void:
	model.sleeve_draft=state.sleeve_draft
	model.clips.assign(state.clips)
	model.muted=state.muted.duplicate()
	model.gains=state.gains.duplicate()
	timeline.selected=-1
	timeline.playhead=minf(timeline.playhead,model.length())
	edited()

func undo_edit()->void:
	if not timeline.drag_mode.is_empty():timeline.cancel_drag();return
	if undo_stack.is_empty() or mixing:return
	redo_stack.append(_snapshot())
	_restore(undo_stack.pop_back())

func redo_edit()->void:
	if not timeline.drag_mode.is_empty():timeline.cancel_drag();return
	if redo_stack.is_empty() or mixing:return
	undo_stack.append(_snapshot())
	_restore(redo_stack.pop_back())

func _sync_actions()->void:
	if not is_instance_valid(press_button):return
	beat_tab.visible=not model.local_read_failed and sample_items.size()>=3
	beat_tab.disabled=mixing
	undo_button.visible=not undo_stack.is_empty()
	redo_button.visible=not redo_stack.is_empty()
	samples.disabled=mixing
	track.disabled=mixing
	mute_button.disabled=mixing
	gain_options.disabled=mixing
	_sync_track_controls()
	add_button.disabled=mixing
	add_button.text=t("重新读取","Retry loading") if model.local_read_failed else t("放上纸带","Add to tape")
	mute_button.visible=not model.local_read_failed
	gain_options.visible=not model.local_read_failed
	if model.local_read_failed and not player.playing:
		status.text=t("暂时读不到纸带，原文件未改动。","Can’t read this tape. The original file is unchanged.")
	audition_button.disabled=mixing
	undo_button.disabled=mixing
	redo_button.disabled=mixing
	remove_button.visible=timeline.selected>=0 and timeline.selected<model.clips.size()
	remove_button.disabled=mixing
	press_button.text=t("去做唱片","Make a record") if model.sleeve_draft.is_empty() else t("继续做唱片","Resume record")
	press_button.visible=not model.clips.is_empty()
	press_button.disabled=mixing
	mix_button.visible=not model.clips.is_empty()
	mix_button.disabled=mixing
	mix_button.text=t("停下","Stop") if _playing_mix and player.playing else t("试听","Listen")
	audition_button.text=t("停下","Stop") if not _playing_mix and player.playing and shelf_track.is_empty() else t("听一听","Audition")

func _seek(seconds:float)->void:
	timeline.playhead=seconds
	if _playing_mix and player.playing:
		if seconds<player.stream.get_length():player.seek(seconds)
		else:player.stop();_playing_mix=false;_sync_actions()
	timeline.queue_redraw()

func _process(_delta:float)->void:
	if _playing_mix and player.playing and is_instance_valid(timeline):
		timeline.playhead=player.get_playback_position()
		timeline.queue_redraw()

func audition_sample()->void:
	if samples.selected<0 or mixing:return
	if player.playing and not _playing_mix:
		player.stop();status.text="";_sync_actions();return
	player.stop()
	_playing_mix=false
	var preview_model:=Arrangement.new()
	preview_model.recording_directory=model.recording_directory
	preview_model.cache=model.cache
	var index:int=preview_model.add_sample(sample_items[samples.selected],0,0)
	preview_model.clips[index].length=minf(8.0,preview_model.clips[index].length)
	mixing=true;_sync_actions()
	var wav=await preview_model.mix_async()
	if not is_inside_tree():return
	mixing=false
	if wav==null:status.text=word(preview_model.error)
	else:
		_playing_mix=false
		player.stream=wav;player.play()
		status.text=t("试听 · ","Listening · ")+str(sample_items[samples.selected].name)
	_sync_actions()


func remove_clip() -> void:
	if mixing or not timeline.drag_mode.is_empty() or timeline.selected<0 or timeline.selected>=model.clips.size():return
	_remember()
	model.clips.remove_at(timeline.selected)
	timeline.selected=-1
	edited()

func play_mix() -> void:
	if _playing_mix and player.playing:
		player.stop()
		_playing_mix=false
		status.text=""
		_sync_actions()
		return
	player.stop()
	if mixing or model.clips.is_empty():return
	mixing=true;_sync_actions()
	var version:=_revision
	var wav=await model.mix_async()
	if not is_inside_tree():return
	mixing=false
	if version!=_revision:_sync_actions();return
	if wav==null:status.text=word(model.error);_sync_actions();return
	player.stream=wav
	_playing_mix=true
	player.play(timeline.playhead if timeline.playhead<wav.get_length() else 0.0)
	_sync_actions()

func begin_press() -> void:
	if mixing or is_instance_valid(press):return
	mixing=true
	_sync_actions()
	var version:=_revision
	player.stop()
	_playing_mix=false
	var wav = await model.mix_async()
	if not is_inside_tree():return
	mixing=false
	_sync_actions()
	if version!=_revision:return
	if wav==null:status.text=word(model.error);return
	press=Press.new()
	press.name="PressingTable"
	press.room=self
	press.model=model
	press.audio=wav
	press.profile=Visual.parse_prompt(model.prompt,model.seed_value)
	mixer.hide()
	add_child(press)

func return_to_mixer() -> void:
	player.stop()
	_playing_mix=false
	if is_instance_valid(press):
		if press.editing.is_empty() and press.saved_record.is_empty():
			var label_draft:Dictionary=press.unfinished_label()
			if label_draft!=model.sleeve_draft:
				model.sleeve_draft.clear()
				model.sleeve_draft.merge(label_draft)
				save_game()
		remove_child(press)
		press.queue_free()
	press=null
	mixer.show()
	_sync_actions()
	press_button.grab_focus()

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
	var paths:=Camera.photo_paths(photo_directory)
	var folder:=DirAccess.open(photo_directory)
	if folder:
		for file in folder.get_files():
			var path:=photo_directory.path_join(file)
			if file.get_extension().to_lower() in ["jpg","jpeg","webp","png"] and not paths.has(path):paths.append(path)
	var paper_size:=Vector2(560,320) if paths.is_empty() else Vector2(126+mini(3,paths.size())*256,215+mini(3,ceili(paths.size()/3.0))*184)
	var column:=panel(t("我的照片","My photographs"),paper_size)
	if paths.is_empty():
		column.add_child(label(t("用相机拍下的照片会放在这里。","Photos taken with your camera appear here.")))
		return
	var grid=preload("res://scripts/ui/photo_pocket_grid.gd").new()
	grid.columns=mini(3,paths.size())
	grid.scroller=column.get_parent()
	grid.scroller.follow_focus=true
	grid.unavailable_text=t("照片无法打开","Photo unavailable")
	grid.add_theme_constant_override("h_separation",26)
	grid.add_theme_constant_override("v_separation",14)
	grid.caption_loader=func(path:String):
		var data:=Camera.photo_metadata(path)
		var name_on_paper:=str(data.get("caption",""))
		if name_on_paper.is_empty():name_on_paper=Camera.Metadata.location_label(data,locale)
		return ("★ " if data.get("favorite",false) else "")+name_on_paper
	column.add_child(grid)
	paths.reverse()
	for path:String in paths:
		var item:=Button.new()
		item.name="CoverPhoto_%d"%grid.get_child_count()
		item.set_meta("photo_path",path)
		item.custom_minimum_size=Vector2(230,170)
		item.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		item.flat=true
		for state in ["normal","hover","pressed"]:item.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		item.add_theme_stylebox_override("focus",Paper.ink_focus())
		grid.add_child(item)
		var print_art:=Camera.PhotoPaper.new()
		print_art.name="PhotoPrint"
		print_art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		Paper.place(print_art,item,Rect2(5,2,220,151))
		var caption:=label("",17)
		caption.name="PhotoCaption"
		caption.autowrap_mode=TextServer.AUTOWRAP_OFF
		caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		Paper.place(caption,print_art,Rect2(15,124,190,24))
		item.pressed.connect(func():
			var photo:=Image.new()
			if photo.load(path)!=OK or photo.is_empty():
				caption.text=grid.unavailable_text
				return
			callback.call(photo,{"photo_id":path.get_file()})
			close_drawer())

func edit_sleeve(record:Dictionary)->void:
	var master:=AudioStreamWAV.load_from_file(record.final_audio_path)
	if master==null:
		_shelf_note(t("唱片暂时读不到。","Record unavailable."))
		return
	close_drawer()
	if is_instance_valid(press):return_to_mixer()
	var saved:=Arrangement.new()
	saved.clips.assign(record.get("mv_clips",[]))
	saved.muted=record.get("mv_muted",saved.muted).duplicate()
	saved.gains=record.get("mv_gains",saved.gains).duplicate()
	saved.prompt=str(record.get("visual_prompt",saved.prompt))
	saved.seed_value=int(record.get("visual_seed",saved.seed_value))
	press=Press.new()
	press.room=self
	press.audio=master
	press.model=saved
	press.seed_value=saved.seed_value
	press.profile=record.get("visual_profile",Visual.parse_prompt(saved.prompt,saved.seed_value))
	press.editing=record
	mixer.hide()
	add_child(press)

# Keep player text live, even when the printed jacket is viewed at thumbnail size.
func _sleeve_caption(sleeve:Button,caption:String,side:float,note:String)->Label:
	var tag:=label(caption,32,true)
	tag.name="SleeveTitle"
	tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_color_override("font_color",Color("392535"))
	tag.add_theme_stylebox_override("normal",Paper.label_stock(Color("fff1d1"),Vector2(10,2)))
	var face:=tag.get_theme_font("font")
	var wide:=side-26
	var point:=32
	while point>27 and face.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>wide:point-=1
	var wraps:=face.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>wide
	if wraps:
		point=26
		Paper.contain_caption(tag,2)
		tag.add_theme_constant_override("line_spacing",-1)
	tag.add_theme_font_size_override("font_size",point)
	var height:=76 if wraps else 57
	Paper.place(tag,sleeve,Rect2(9,side+18,side-4,height))
	sleeve.custom_minimum_size.y=side+height+22
	var reading:=note.strip_edges()
	sleeve.accessibility_description=reading
	if reading.is_empty() and wraps and face.get_multiline_string_size(caption,HORIZONTAL_ALIGNMENT_CENTER,wide,point).y>height-4:
		reading=caption
	if not reading.is_empty():
		sleeve.focus_entered.connect(_preview_sleeve.bind(sleeve,reading))
		sleeve.mouse_entered.connect(_preview_sleeve.bind(sleeve,reading))
		sleeve.focus_exited.connect(_restore_shelf_note.bind(sleeve))
		sleeve.mouse_exited.connect(_restore_shelf_note.bind(sleeve))
	return tag

func _preview_sleeve(sleeve:Button,text:String)->void:
	_reading_sleeve=sleeve
	_show_shelf_text(text)

func _show_shelf_text(text:String)->void:
	if not is_instance_valid(shelf_status):return
	shelf_status.visible=not text.is_empty()
	if shelf_status.text==text:return
	var face:=shelf_status.get_theme_font("font")
	var point:=26
	var breaks:=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
	while point>17 and face.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_CENTER,1136,point,-1,breaks).y>70:
		point-=1
	shelf_status.add_theme_font_size_override("font_size",point)
	shelf_status.text=text

func _restore_shelf_note(sleeve:Button)->void:
	# Another sleeve may have taken keyboard focus while the pointer stayed still.
	if _reading_sleeve!=sleeve:return
	_reading_sleeve=null
	_show_shelf_text(playing_caption)

func _shelf_note(text:String)->void:
	if not is_instance_valid(shelf_status):return
	playing_caption=text
	_reading_sleeve=null
	_show_shelf_text(text)

func finish_sleeve_edit()->void:
	var id:=str(press.editing.record_id)
	return_to_mixer()
	open_shelf(id)

func open_shelf(return_id:String="") -> void:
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
	title.add_theme_color_override("font_color",Color("392535"))
	title.add_theme_stylebox_override("normal",Paper.label_stock(Color("f5dfbd"),Vector2(12,3)))
	Paper.place(title,drawer,Rect2(642,96,316,60))
	var back:=Paper.paper_action(drawer,t("放回","Put back"),Rect2(686,792,228,52),close_drawer)
	back.grab_focus()
	shelf_status=label("",26,true)
	shelf_status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	shelf_status.add_theme_color_override("font_color",Color("392535"))
	shelf_status.add_theme_stylebox_override("normal",Paper.label_stock(Color("ffedcb"),Vector2(10,1)))
	Paper.contain_caption(shelf_status,3)
	shelf_status.add_theme_constant_override("line_spacing",0)
	Paper.place(shelf_status,drawer,Rect2(220,712,1160,74))
	_shelf_note("")
	var records:Array=library.list_records()
	if records.is_empty():
		_shelf_note(t("做好的唱片会放在这里。","Finished records will go here."))
		return
	var columns:=mini(3,records.size())
	var side:=376.0 if columns==1 else 332.0
	var pitch:=side+35.0
	var width:=pitch*columns+22.0
	var browsable:=ScrollContainer.new()
	browsable.name="BrowseSleeves"
	browsable.follow_focus=true
	browsable.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	Paper.place(browsable,drawer,Rect2((size.x-width)*.5,164,width,544))
	var grid:=GridContainer.new()
	grid.columns=columns
	grid.add_theme_constant_override("h_separation",21)
	grid.add_theme_constant_override("v_separation",22)
	browsable.add_child(grid)
	for record in records:
		var cell:=VBoxContainer.new()
		cell.add_theme_constant_override("separation",3)
		grid.add_child(cell)
		var sleeve:=LiftedObject.new()
		sleeve.name="RecordSleeve"
		sleeve.custom_minimum_size=Vector2(side+14,side+67)
		sleeve.accessibility_name=t("试听 ","Listen to ")+str(record.title)
		sleeve.tooltip_text=str(record.title)+" · "+str(record.artist)
		sleeve.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		cell.add_child(sleeve,true)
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
		_sleeve_caption(sleeve,str(record.title),side,str(record.get("one_line_note","")))
		sleeve.mouse_entered.connect(sleeve.set_raised.bind(true))
		sleeve.pressed.connect(_listen_to_record.bind(record))
		var revise:=button(t("改名或换封面","Edit title or cover"),edit_sleeve.bind(record))
		revise.name="ReviseSleeve"
		revise.add_theme_font_size_override("font_size",24)
		revise.custom_minimum_size=Vector2(258,50)
		revise.size_flags_horizontal=SIZE_SHRINK_CENTER
		cell.add_child(revise)
		if not return_id.is_empty() and record.record_id==return_id:
			# The grid needs its final row heights before it can reveal the whole jacket.
			_restore_sleeve_focus(browsable,cell,revise,back)

func _restore_sleeve_focus(scroll:ScrollContainer,cell:Control,revise:Button,back:Button)->void:
	await get_tree().process_frame
	if not is_instance_valid(scroll) or not scroll.is_visible_in_tree():return
	if back.has_focus():revise.grab_focus()
	scroll.ensure_control_visible(cell)

func _listen_to_record(record:Dictionary)->void:
	var path:=str(record.final_audio_path)
	if player.playing and shelf_track==path:
		player.stop()
		shelf_track=""
		_shelf_note("")
		return
	var audio:=AudioStreamWAV.load_from_file(path)
	if audio==null:
		_shelf_note(t("这张唱片暂时读不到。","This record is unavailable."))
		return
	shelf_track=path
	player.stream=audio
	player.play()
	_shelf_note(t("正在试听 · ","Playing · ")+str(record.title))

func open_beats()->void:
	if mixing or not mixer.visible or model.local_read_failed or samples.selected<0 or sample_items.size()<3 or not timeline.drag_mode.is_empty():return
	close_drawer()
	mixer.hide()
	var slip:=preload("res://scripts/town_sound/studio/beat_slip.gd").new()
	drawer=slip
	add_child(slip)
	slip.mount(self)

func close_drawer() -> void:
	if is_instance_valid(drawer):
		if drawer.name in ["RecordShelf","BeatSlip"]:
			mixer.show()
			if drawer.name=="BeatSlip":beat_tab.grab_focus()
		remove_child(drawer)
		drawer.queue_free()
	drawer=null
	shelf_status=null
	_reading_sleeve=null
	shelf_track=""
	player.stop()
	_playing_mix=false
	_sync_actions()

func step_back() -> bool:
	if is_instance_valid(drawer) and drawer.name=="BeatSlip" and get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
		return true
	if is_instance_valid(drawer):close_drawer();return true
	if is_instance_valid(press):
		if press.locked:return true
		if press.dragging or press.holding or press.picker.positioning:
			press.cancel_gesture()
			return true
		if not press.editing.is_empty():finish_sleeve_edit()
		elif press.step==1:press.leave_draft_proof()
		else:return_to_mixer()
		return true
	if not timeline.drag_mode.is_empty():
		timeline.cancel_drag()
		return true
	return false

func save_game() -> bool:
	# The host uses this result to allow leaving. A protected visit needs no write.
	if model.local_read_failed:return true
	var current:=_project_snapshot()
	if current==_last_saved:return true
	if not model.save_project():
		if is_instance_valid(status):status.text=t("纸带未能保存，请重试。","Couldn’t save this tape. Please try again.")
		return false
	_last_saved=current
	return true


func _unhandled_key_input(event:InputEvent)->void:
	if not mixer.visible or is_instance_valid(drawer) or not event is InputEventKey or not event.pressed or event.echo:return
	if event.ctrl_pressed and event.keycode==KEY_Z:
		if event.shift_pressed:redo_edit()
		else:undo_edit()
	elif event.ctrl_pressed and event.keycode==KEY_Y:redo_edit()
	elif event.keycode==KEY_SPACE:play_mix()
	elif event.keycode==KEY_DELETE and timeline.has_focus():remove_clip()
	else:return
	get_viewport().set_input_as_handled()

func _sync_track_controls()->void:
	if not is_instance_valid(gain_options):return
	mute_button.text=t("开声","Unmute") if model.muted[track.selected] else t("静音","Mute")
	while gain_options.item_count>LEVELS.size():gain_options.remove_item(gain_options.item_count-1)
	var level:=float(model.gains[track.selected])
	var at:=LEVELS.find(level)
	if at<0:
		gain_options.add_item("%d%%"%roundi(level*100))
		at=gain_options.item_count-1
		gain_options.set_item_metadata(at,level)
	gain_options.select(at)

func _choose_tape(index:int)->void:
	track.select(index)
	timeline.active_track=index
	timeline.queue_redraw()
	_sync_track_controls()

func toggle_track_mute()->void:
	if mixing or model.local_read_failed:return
	_remember()
	model.muted[track.selected]=not model.muted[track.selected]
	edited()
