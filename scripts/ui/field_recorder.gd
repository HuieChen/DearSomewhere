extends Control
signal closed
signal cue(kind:String)
signal recording_saved(path:String)
const UI=preload("res://scripts/ui/paper_ui.gd")
const RecorderPaper=preload("res://scripts/ui/recorder_paper.gd")
const ToolUI=preload("res://scripts/ui/field_tool_ui.gd")
const Metadata=preload("res://scripts/ui/media_metadata.gd")
const FONT=preload("res://assets/fonts/DearRounded.tres")
const BUS:="SolmereAmbience"
const Details=preload("res://scripts/ui/recorder_details.gd")
var details:=Details.new()
const MAX_SECONDS:=120.0
const RECORD_TRIGGER:=Rect2(966,44,88,88)
const RECORD_HINT:=Rect2(965,122,90,26)
const MOVEMENT_KEYS:=[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_W,KEY_A,KEY_S,KEY_D]
var locale:="zh"
var location_caption:=""
var location_label:Label
var location_provider:Callable
var visited_locations:Array[String]=[]
var mode_label:Label
var _wave_history:Array[float]=[]
var _wave_clock:=0.0
var _meter_peak:=Vector2.ZERO
var directory:="user://recordings"
var library_only:=false
var road:Control
var sound:Node
var recording:=false
var elapsed:=0.0
var last_path:=""
var selected_path:=""
var paths:Array[String]=[]
var effect:AudioEffectRecord
var meter:AudioEffectCapture
var playback:AudioStreamPlayer
var pending_audio:AudioStreamWAV
var _pending_take_details:Dictionary={}
var _pending_metadata:Dictionary={}
var _pending_metadata_path:=""
var _selected_seconds:=0.0
var _loaded_title:=""
var record_button:Button
var record_hint:Label
var _retry_displayed:=false
var _recording_on_press:=false
var _retry_on_press:=false
var _listening_on_press:=false
var play_button:Button
var clock_label:Label
var status:Label
var library:ItemList
var title_edit:LineEdit
var empty_library:Label
var visual_hint:Button
var levels:=Vector2.ZERO
var aim_point:=Vector2(800,420)
var _closing:=false
var _page:Control
var dock:=RecorderPaper.new()
var _ink:Control
var library_button:Button
var _replay_preparing:=false
var _replay_job:Node
var _replay_key:=""
var _replay_cache:Dictionary={}
var _replay_latency:=0.0
func _init()->void:set_meta("owns_interaction_feedback",true)
func t(zh:String,en:String)->String:return en if locale=="en" else zh
func _ready()->void:
	name="FieldRecorder";mouse_filter=Control.MOUSE_FILTER_STOP
	# The recorder is a field tool, not a modal pause screen. Keep the courier
	# input route alive while its library is closed; the library itself pauses it.
	if is_instance_valid(road) and is_instance_valid(road.courier):road.courier.manual_enabled=true
	_page=Control.new();UI.place(_page,self,Rect2(0,0,1600,900));_page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var surface:=Control.new();surface.name="RecordingWalkSurface";UI.place(surface,_page,Rect2(0,0,1600,900));surface.mouse_default_cursor_shape=Control.CURSOR_CROSS;surface.gui_input.connect(_aim_input)
	# Match the camera's small actions and edge anchors; leave the panorama clear.
	ToolUI.heading(_page,t("录音回听","Playback") if library_only else t("录音机","Recorder")).name="RecorderHeading"
	location_label=ToolUI.label(_page,location_caption,ToolUI.LOCATION,22)
	location_label.name="RecordingLocation"
	dock.setup(self)
	clock_label=label("00:00",Rect2(770,69,72,30),20)
	mode_label=label(t("监听","MONITOR"),Rect2(665,69,99,30),18)
	status=ToolUI.label(_page,"",Rect2(1030,794,450,38),18);status.clip_text=true;status.tooltip_text=""
	record_button=button("",RECORD_TRIGGER,_record_click);record_button.name="RecordToggle";record_button.tooltip_text=t("R · 开始 / 停止录音","R · Start / stop recording");record_button.accessibility_name=t("录音 / 停止","Record / stop")
	record_button.button_down.connect(func():
		_recording_on_press=recording
		# Leaving the name field can save notes before the click is released.
		_retry_on_press=_retry_displayed or _save_waiting())
	record_button.draw.connect(func():
		if recording:
			var stop:=StyleBoxFlat.new();stop.bg_color=UI.ACTION_PAPER;stop.set_corner_radius_all(4);record_button.draw_style_box(stop,Rect2(31,31,26,26))
		elif _save_waiting():
			record_button.draw_arc(Vector2(44,44),17,-PI*.9,PI*.65,28,UI.ACTION_PAPER,4,true)
			record_button.draw_colored_polygon(PackedVector2Array([Vector2(31,53),Vector2(23,53),Vector2(29,62)]),UI.ACTION_PAPER)
		else:record_button.draw_circle(Vector2(44,44),16,UI.ACTION_PAPER))
	record_hint=ToolUI.label(_page,"R",RECORD_HINT,18,HORIZONTAL_ALIGNMENT_CENTER)
	play_button=button(t("P  回听","P  Play"),ToolUI.FIRST_ACTION,_play_click);play_button.name="PlaybackToggle"
	play_button.button_down.connect(func():_listening_on_press=playback.playing or _replay_preparing)
	library_button=button(t("录音簿","Recordings"),ToolUI.SECOND_ACTION,_toggle_library);library_button.name="RecordingLibrary"
	var close:=button("×",ToolUI.CLOSE,request_close);close.name="CloseRecorder";close.add_theme_font_size_override("font_size",30);close.tooltip_text=t("关闭录音机","Close recorder")
	visual_hint=Button.new()
	visual_hint.toggle_mode=true
	visual_hint.text=t("方向提示 · H","Direction hints · H")
	visual_hint.name="DirectionHint"
	visual_hint.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	visual_hint.toggled.connect(func(_enabled:bool):cue.emit("paper"))
	visual_hint.visible=is_instance_valid(road)
	var list_panel:=UI.paper_leaf(_page,Rect2(64,188,510,550))
	list_panel.name="RecordingPaper";list_panel.hide()
	UI.place(visual_hint,list_panel,Rect2(34,488,442,32))
	library=ItemList.new();library.add_theme_font_override("font",FONT);library.add_theme_font_size_override("font_size",21);UI.place(library,list_panel,Rect2(34,66,442,344));library.item_selected.connect(_select)
	library.item_activated.connect(_activate_take)
	library.focus_entered.connect(_release_movement)
	empty_library=UI.label(list_panel,t("还没有录音","No recordings yet"),Rect2(36,170,438,60),22,Color("776f61"));empty_library.name="EmptyRecordingLibrary";empty_library.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;empty_library.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title_edit=LineEdit.new();title_edit.placeholder_text=t("名称","Name");title_edit.max_length=60;title_edit.add_theme_font_override("font",FONT);title_edit.add_theme_font_size_override("font_size",21);UI.place(title_edit,list_panel,Rect2(34,428,442,46));title_edit.text_submitted.connect(func(_v:String):_save_name());title_edit.focus_exited.connect(_save_name)
	title_edit.focus_entered.connect(_release_movement)
	var title_paper:=StyleBoxEmpty.new()
	title_paper.content_margin_left=46
	title_paper.content_margin_right=8
	title_edit.add_theme_stylebox_override("normal",title_paper)
	title_edit.add_theme_stylebox_override("read_only",title_paper)
	title_edit.add_theme_stylebox_override("focus",title_paper)
	title_edit.add_theme_color_override("font_color",UI.ACTION_INK);title_edit.add_theme_color_override("font_placeholder_color",Color("776f61"))
	_ink=Control.new();UI.place(_ink,self,Rect2(0,0,1600,900));_ink.mouse_filter=Control.MOUSE_FILTER_IGNORE;_ink.draw.connect(_draw_feedback)
	playback=AudioStreamPlayer.new();playback.bus="SolmereFoley";add_child(playback);playback.finished.connect(_playback_finished)
	effect=AudioEffectRecord.new();effect.format=AudioStreamWAV.FORMAT_16_BITS
	meter=AudioEffectCapture.new();meter.buffer_length=.5
	var bus:=AudioServer.get_bus_index(BUS)
	if bus<0:record_button.disabled=true;status.text=t("声音暂不可用","Audio unavailable")
	else:AudioServer.add_bus_effect(bus,effect);AudioServer.add_bus_effect(bus,meter)
	add_child(details)
	sound.recorder_focus=true
	if is_instance_valid(road):road.field_sound.set_focus(true,_world_aim())
	RecorderPaper.controls(self)
	_refresh_library();get_window().focus_exited.connect(_focus_lost)
	if library_only:
		location_label.hide()
		surface.mouse_default_cursor_shape=Control.CURSOR_ARROW
		record_button.hide()
		record_hint.hide()
	else:record_button.grab_focus()
func label(text:String,rect:Rect2,px:int)->Label:
	var value:=UI.label(_page,text,rect,px,UI.ACTION_INK);value.autowrap_mode=TextServer.AUTOWRAP_OFF;value.clip_text=true;value.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;value.size=rect.size;value.mouse_filter=Control.MOUSE_FILTER_IGNORE;return value
func button(text:String,rect:Rect2,callback:Callable)->Button:
	var value:=ToolUI.button(_page,text,rect);value.pressed.connect(callback)
	return value
func allows_world_walk()->bool:
	return not _closing and is_instance_valid(road) and not library.get_parent().visible
func _world_aim()->Vector2:return road.world.get_global_transform().affine_inverse()*get_global_transform()*aim_point if is_instance_valid(road) else aim_point
func _aim_input(event:InputEvent)->void:
	if event is InputEventMouseMotion:
		aim_point=(get_global_transform().affine_inverse()*get_global_mouse_position()).clamp(Vector2(20,20),Vector2(1580,800))
	elif event is InputEventMouseButton and allows_world_walk():
		var ground:InputEventMouseButton=event.duplicate()
		# GUI events are local to the recorder; the panorama has already scrolled.
		# Convert into world-local space or a right-hand click can walk left.
		ground.position=road.world.get_global_transform().affine_inverse()*get_global_transform()*event.position
		road.world.get_node("WalkTarget")._ground_input(ground)
func _input(event:InputEvent)->void:
	if not event is InputEventKey:return
	var key:int=event.physical_keycode if event.physical_keycode else event.keycode
	# Key-up belongs to the tool even after focus has moved into an editor or
	# list. Otherwise its explicit movement cache outlives the physical key.
	if key in MOVEMENT_KEYS and not event.pressed and is_instance_valid(road) and is_instance_valid(road.courier):road.courier.set_tool_movement(key,false)
	if key==KEY_ESCAPE and event.pressed and not event.echo and library.get_parent().visible:
		get_viewport().set_input_as_handled()
		if library_only:request_close()
		else:_set_library_visible(false)
		return
	var focus:=get_viewport().gui_get_focus_owner()
	if _closing or focus==title_edit or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:return
	# A printable P otherwise reaches ItemList's name search before playback.
	# Leave normal typing in the name editor and all list navigation intact.
	if event.pressed and key in [KEY_P,KEY_R,KEY_H]:
		get_viewport().set_input_as_handled()
		if event.echo:return
		match key:
			KEY_P:toggle_playback()
			KEY_R:toggle_recording()
			KEY_H:
				if visual_hint.visible:visual_hint.button_pressed=not visual_hint.button_pressed
		return
	if focus==library:return
	# Only a new press can start a walk. Echoes may outlive a shortcut,
	# a title edit or a trip to another window. Key-up was handled above.
	if key in MOVEMENT_KEYS and event.pressed and not event.echo and allows_world_walk() and is_instance_valid(road.courier):
		road.courier.set_tool_movement(key,true)
	# The walker reads these physical keys. Prevent buttons from also navigating.
	if key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_W,KEY_A,KEY_S,KEY_D,KEY_E]:get_viewport().set_input_as_handled()
func _unhandled_key_input(event:InputEvent)->void:
	if not event is InputEventKey or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:return
	var key:int=event.physical_keycode if event.physical_keycode else event.keycode
	if key==KEY_ESCAPE and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		request_close()
func _replay_seconds()->float:
	return maxf(0.0,playback.get_playback_position()+AudioServer.get_time_since_last_mix()-_replay_latency)

func _replay_level(seconds:float)->Vector2:
	var bins:PackedVector2Array=_replay_cache.envelope
	if bins.is_empty():return Vector2.ZERO
	var index:=clampi(floori(seconds*float(_replay_cache.rate)),0,bins.size()-1)
	return bins[index]*db_to_linear(playback.volume_db)

func _reset_meter()->void:
	levels=Vector2.ZERO
	_meter_peak=Vector2.ZERO
	_wave_clock=0.0
	_wave_history.clear()
	if meter!=null:meter.clear_buffer()

func _process(delta:float)->void:
	if _closing:return
	if location_provider.is_valid():location_caption=location_provider.call()
	if is_instance_valid(location_label) and location_label.text!=location_caption:location_label.text=location_caption
	if recording and location_caption not in visited_locations:visited_locations.append(location_caption)
	if is_instance_valid(road):road.field_sound.set_focus(true,_world_aim())
	details.listen(delta,road,_world_aim(),not library.get_parent().visible and not playback.playing and not _replay_preparing,recording)
	var peak:=Vector2.ZERO
	if playback.playing:
		# The microphone-free field bus still contains the live street.
		# Never let a passerby move the meter for a saved recording.
		peak=_replay_level(_replay_seconds())
	elif meter!=null and not library_only:
		var available:=meter.get_frames_available()
		if available>0:
			for frame:Vector2 in meter.get_buffer(available):peak=Vector2(maxf(peak.x,absf(frame.x)),maxf(peak.y,absf(frame.y)))
	levels=Vector2(maxf(peak.x,levels.x*exp(-delta*4.0)),maxf(peak.y,levels.y*exp(-delta*4.0)))
	_meter_peak=Vector2(maxf(levels.x,_meter_peak.x*exp(-delta*.6)),maxf(levels.y,_meter_peak.y*exp(-delta*.6)))
	_wave_clock+=delta
	if _wave_clock>=.05:
		_wave_clock=0.0;_wave_history.append(clampf((linear_to_db(maxf(peak.length(),.00001))+60.0)/60.0,0.0,1.0))
		if _wave_history.size()>55:_wave_history.pop_front()
	var waiting:=_save_waiting()
	if waiting!=_retry_displayed:_retry_displayed=waiting;record_button.queue_redraw()
	record_hint.text=t("R · 重试","R · Retry") if waiting else "R"
	record_button.tooltip_text=t("R · 重试保存","R · Retry saving") if waiting else t("R · 开始 / 停止录音","R · Start / stop recording")
	record_button.accessibility_name=t("重试保存","Retry saving") if waiting else t("录音 / 停止","Record / stop")
	mode_label.text=t("录制","REC") if recording else (t("待保存","UNSAVED") if pending_audio!=null else (t("待补记","DETAILS") if waiting else (t("回听","PLAY") if playback.playing else t("监听","MONITOR"))))
	if library_only and not playback.playing:mode_label.text=t("录音","LIBRARY")
	if recording:
		elapsed+=delta
		if elapsed>=MAX_SECONDS:stop_recording()
	var seconds:=elapsed if recording else (pending_audio.get_length() if pending_audio!=null else (_replay_seconds() if playback.playing else _selected_seconds))
	clock_label.text="%02d:%02d"%[int(seconds)/60,int(seconds)%60]
	var has_recording:=not selected_path.is_empty() or not last_path.is_empty()
	# A missing bag entry clears the selection, not the other saved takes.
	library_button.visible=not paths.is_empty() and not library_only
	play_button.visible=has_recording
	library_button.disabled=recording or pending_audio!=null
	play_button.disabled=recording or pending_audio!=null or not has_recording
	status.tooltip_text=status.text
	_ink.queue_redraw()
func _draw_feedback()->void:
	dock.feedback(_ink,self)
	if visual_hint.button_pressed:
		_ink.draw_arc(aim_point,16,0,TAU,24,Color("fff3d5"),2,true)
		if is_instance_valid(road):
			var source:Dictionary=road.field_sound.strongest()
			if not source.is_empty():
				var screen:Vector2=get_global_transform().affine_inverse()*road.world.get_global_transform()*source.at
				var delta:Vector2=(screen-aim_point).normalized()
				_ink.draw_line(aim_point+delta*22,aim_point+delta*42,Color("fff3d5"),2,true)
func _toggle_library()->void:
	_set_library_visible(not library.get_parent().visible)
static func saved_paths(folder:String)->Array[String]:
	var found:Array[String]=[]
	if not DirAccess.dir_exists_absolute(folder):return found
	for file:String in DirAccess.get_files_at(folder):
		if file.begins_with("Recording_") and file.ends_with(".wav") and not file.ends_with(".pending.wav"):found.append(folder.path_join(file))
	found.sort();found.reverse();return found
func open_library(path:String="")->bool:
	if not _set_library_visible(true):return false
	if path.is_empty():return true
	if not _save_name():return false
	stop_playback()
	selected_path=path
	_refresh_library(false)
	if selected_path.is_empty():
		status.text=t("无法打开录音","Recording unavailable");return false
	status.text=""
	library.ensure_current_is_visible()
	return true
func _release_movement()->void:
	if not is_instance_valid(road) or not is_instance_valid(road.courier):return
	for key:Key in MOVEMENT_KEYS:road.courier.set_tool_movement(key,false)
	road.courier.cancel()
func _set_library_visible(visible:bool)->bool:
	if _closing or recording or (visible and pending_audio!=null) or (not visible and not _save_name()):return false
	if library.get_parent().visible==visible:
		if visible:library.grab_focus()
		return true
	_release_movement()
	library.get_parent().visible=visible
	if visible:preload("res://scripts/ui/paper_presentation.gd").fade_in(library.get_parent())
	library_button.text=t("收起列表","Hide list") if visible else t("录音簿","Recordings")
	if is_instance_valid(road) and is_instance_valid(road.courier):
		road.courier.manual_enabled=not visible
	if visible:library.grab_focus()
	elif library_button.is_visible_in_tree():library_button.grab_focus()
	elif record_button.is_visible_in_tree():record_button.grab_focus()
	return true
# If a clip ends or the two-minute limit is reached under a held Stop,
# releasing the same press must not start the next recording or replay.
func _record_click()->void:
	if _recording_on_press==recording and _retry_on_press==_save_waiting():toggle_recording()
func _play_click()->void:
	if _listening_on_press==(playback.playing or _replay_preparing):toggle_playback()
func toggle_recording()->void:
	if library_only or _closing:return
	if recording:stop_recording();return
	# A retry completes the stopped take. Starting another take is a new press.
	if pending_audio!=null:
		_persist_pending()
		return
	if not _pending_metadata_path.is_empty():
		# A failed rename is still only in the editor. Save it before retrying
		# the notes, without resetting the list or dropping the current row.
		if _save_name():_persist_metadata()
		return
	if effect==null or AudioServer.get_bus_index(BUS)<0:return
	if not _save_name():return
	if not _set_library_visible(false):return
	details.arm()
	stop_playback();_pending_take_details.clear();library.mouse_filter=Control.MOUSE_FILTER_IGNORE;library.focus_mode=Control.FOCUS_NONE;title_edit.editable=false;record_button.grab_focus();effect.set_recording_active(true);elapsed=0;visited_locations=[location_caption];recording=true;status.text="";record_button.queue_redraw();cue.emit("recorder_start")
func _save_waiting()->bool:return pending_audio!=null or not _pending_metadata_path.is_empty()
func stop_recording()->bool:
	if not recording:return _persist_pending()
	effect.set_recording_active(false);recording=false;library.mouse_filter=Control.MOUSE_FILTER_STOP;library.focus_mode=Control.FOCUS_ALL;title_edit.editable=not selected_path.is_empty();record_button.queue_redraw()
	pending_audio=effect.get_recording()
	if pending_audio==null or pending_audio.data.is_empty():pending_audio=null;status.text=t("录音太短","Recording too short");return true
	var saved:=_persist_pending();cue.emit("recorder_stop");return saved
func _persist_pending()->bool:
	if pending_audio==null:return _persist_metadata()
	if _pending_take_details.is_empty():
		# Freeze the place while this is still the stopped take, before any I/O
		# can fail. Walking elsewhere before retry must not relabel the sound.
		_pending_take_details={"version":2,"name":"","location":location_caption,"location_id":Metadata.location_id(location_caption),"locations":visited_locations.duplicate(),"seconds":pending_audio.get_length(),"captured_bus":BUS,"field_details":details.captured.duplicate()}
	if DirAccess.make_dir_recursive_absolute(directory)!=OK or not DirAccess.dir_exists_absolute(directory):status.text=t("未保存，请重试","Not saved. Retry.");return false
	var stamp:=Time.get_datetime_string_from_system().replace(":","").replace("-","")
	var path:=directory.path_join("Recording_"+stamp+"_"+str(Time.get_ticks_usec())+".wav")
	var temp:=path+".pending.wav"
	if pending_audio.save_to_wav(temp)!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))!=OK:
		status.text=t("未保存，请重试","Not saved. Retry.");return false
	var data:=_pending_take_details.duplicate(true)
	_pending_metadata=data;_pending_metadata_path=path
	var metadata_saved:=_persist_metadata()
	last_path=path;selected_path=path;pending_audio=null;_pending_take_details.clear();_refresh_library();recording_saved.emit(path)
	if metadata_saved:status.text=t("已保存","Saved")
	return metadata_saved
func _persist_metadata()->bool:
	if _pending_metadata_path.is_empty():return true
	if not Metadata.write(_pending_metadata_path+".json",_pending_metadata):status.text=t("录音存好了，重试保存备注","Audio saved. Retry notes.");return false
	_pending_metadata.clear();_pending_metadata_path="";status.text=t("已保存","Saved");return true
func _library_caption(data:Dictionary,index:int)->String:
	var title:String=data.get("name","")
	if title.is_empty():title=Details.label_for(data,locale)
	if title.is_empty():title=t("录音 ","Recording ")+str(paths.size()-index)
	var parts:=PackedStringArray([title])
	var place:=Metadata.location_label(data,locale).strip_edges()
	if not place.is_empty():parts.append(place)
	var duration:=ceili(float(data.get("seconds",0)))
	if duration>0:parts.append("%ds"%duration)
	return " · ".join(parts)

func _display_take(path:String)->void:
	selected_path=path
	var data:=_metadata(path) if not path.is_empty() else {}
	title_edit.text=str(data.get("name",""))
	_loaded_title=title_edit.text
	_selected_seconds=float(data.get("seconds",0.0))
	title_edit.editable=not recording and not path.is_empty()
	play_button.visible=not path.is_empty()

func _refresh_library(select_latest:=true)->void:
	paths.clear();library.clear()
	paths=saved_paths(directory)
	for i in paths.size():
		var entry:=_library_caption(_metadata(paths[i]),i)
		library.add_item(entry);library.set_item_tooltip(i,entry)
	if select_latest and not paths.is_empty() and selected_path not in paths:selected_path=paths[0]
	if selected_path in paths:
		library.select(paths.find(selected_path))
		_display_take(selected_path)
	else:
		last_path=""
		playback.stream=null
		_replay_cache.clear()
		_display_take("")
		library.deselect_all()
	library_button.visible=not paths.is_empty() and not library_only
	empty_library.visible=paths.is_empty()
	RecorderPaper.fit_list(self)
func _select(index:int)->void:
	if recording or not _save_name():
		if selected_path in paths:
			library.select(paths.find(selected_path))
			library.ensure_current_is_visible()
		return
	if index<0 or index>=paths.size():return
	if not FileAccess.file_exists(paths[index]):
		_drop_missing_take()
		return
	status.text=""
	stop_playback()
	_display_take(paths[index])
func _activate_take(index:int)->void:
	# A failed rename can move selection back. Never play a different row.
	if index<0 or index>=paths.size() or paths[index]!=selected_path:return
	if library.is_visible_in_tree() and library.is_selected(index):toggle_playback()
func toggle_playback()->void:
	if recording or pending_audio!=null or _closing:return
	if playback.playing or _replay_preparing:stop_playback();return
	var path:=selected_path if not selected_path.is_empty() else last_path
	if path.is_empty():return
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null:
		_replay_unavailable(path)
		return
	_replay_key="%s:%s:%s"%[path,FileAccess.get_modified_time(path),file.get_length()];file.close()
	if _replay_cache.get("key","")==_replay_key:
		playback.stream=_replay_cache.stream;_begin_replay(float(_replay_cache.gain));return
	_replay_preparing=true
	status.text=t("准备回放…","Getting ready…");play_button.text=t("P  取消","P  Cancel")
	_replay_job=preload("res://scripts/ui/replay_preparation.gd").new()
	get_tree().root.add_child(_replay_job)
	_replay_job.completed.connect(_replay_prepared.bind(_replay_job,_replay_key,path))
	if _replay_job.start(path)!=OK:
		stop_playback();status.text=t("没能播放，再试一次","Can’t play it. Try again.")
func _drop_missing_take()->void:
	stop_playback()
	selected_path=""
	_refresh_library(false)
	status.text=t("无法打开录音","Recording unavailable")
func _replay_unavailable(path:String)->void:
	# A file can disappear while the list is open. Keep unreadable files
	# available for retry, but never switch to a different recording.
	if not FileAccess.file_exists(path):
		if _save_name():_drop_missing_take()
		return
	stop_playback()
	status.text=t("无法打开录音","Recording unavailable")
func _replay_prepared(result:Dictionary,job:Node,key:String,path:String)->void:
	if not _replay_preparing or job!=_replay_job or _closing:return
	_replay_job=null;_replay_preparing=false
	if result.is_empty() or not FileAccess.file_exists(path):
		_replay_unavailable(path)
		return
	# Keep only the last decoded clip, rather than accumulating long recordings.
	_replay_cache=result
	_replay_cache["key"]=key
	playback.stream=result.stream;_begin_replay(float(result.gain))
func _begin_replay(gain:float)->void:
	_replay_preparing=false;status.text=""
	# Playback bypasses the recorded environment bus: never records itself.
	_reset_meter()
	dock.prepare(_replay_cache.envelope,gain)
	_replay_latency=AudioServer.get_output_latency()
	sound.recorder_playback=true;playback.volume_db=gain;playback.play();play_button.text=t("P  停止","P  Stop")
func stop_playback()->void:
	if _replay_preparing:status.text=""
	_replay_preparing=false
	if is_instance_valid(_replay_job):_replay_job.cancel()
	_replay_job=null
	if playback!=null:playback.stop()
	_playback_finished()
func _playback_finished()->void:
	if is_instance_valid(sound) and sound.recorder_playback:
		_reset_meter()
		sound.recorder_playback=false
	if is_instance_valid(play_button):play_button.text=t("P  回听","P  Play")
func _metadata(path:String)->Dictionary:
	if path==_pending_metadata_path:return _pending_metadata.duplicate(true)
	return Metadata.read(path+".json")
func _write_metadata(path:String,data:Dictionary)->bool:
	if not Metadata.write(path+".json",data):return false
	if path==_pending_metadata_path:_pending_metadata.clear();_pending_metadata_path=""
	return true
func _save_name()->bool:
	# A focus change alone must never recreate a missing note or overwrite
	# a newer title. Only a real edit should touch the sidecar.
	if selected_path.is_empty() or title_edit.text==_loaded_title:return true
	var data:=_metadata(selected_path)
	data.name=title_edit.text
	if not _write_metadata(selected_path,data):
		# A delayed start must not erase this warning after a rejected switch.
		stop_playback()
		status.text=t("名称未保存","Name not saved")
		return false
	_loaded_title=title_edit.text
	status.text=t("已保存","Saved")
	var i:=paths.find(selected_path)
	if i>=0:
		var entry:=_library_caption(data,i)
		library.set_item_text(i,entry);library.set_item_tooltip(i,entry)
	return true
func _focus_lost()->void:
	_release_movement()
	if recording:stop_recording()
	stop_playback()
func checkpoint_for_quit()->bool:
	stop_playback()
	return stop_recording() and _save_name()
func request_close()->void:
	if _closing or not checkpoint_for_quit():return
	_closing=true;closed.emit()
func _exit_tree()->void:
	details.stop()
	stop_playback()
	_release_movement()
	if effect!=null:effect.set_recording_active(false)
	if is_instance_valid(sound):sound.recorder_focus=false;sound.recorder_playback=false
	if is_instance_valid(road) and is_instance_valid(road.field_sound):road.field_sound.set_focus(false)
	if playback!=null:playback.stop();playback.stream=null
	var bus:=AudioServer.get_bus_index(BUS)
	if bus>=0:
		for i in range(AudioServer.get_bus_effect_count(bus)-1,-1,-1):
			if AudioServer.get_bus_effect(bus,i) in [effect,meter]:AudioServer.remove_bus_effect(bus,i)
