extends "res://tests/bag_object_layout.gd"
## Mixed pointer/keyboard input and replay of a recording brought upstairs.
const Recorder=preload("res://scripts/ui/field_recorder.gd")
const FOURTH_NIGHT_TITLE:="Pier · 海风"
var older:String
var newer:String

func _wave(folder:String,title:String)->String:
	var path:=folder.path_join("Recording_"+title+".wav")
	var wave:=AudioStreamWAV.new()
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate=8000
	var samples:=PackedByteArray()
	samples.resize(16000)
	for i in 8000:samples.encode_s16(i*2,roundi(sin(i*.17)*2000))
	wave.data=samples
	check(wave.save_to_wav(path)==OK,"isolated audio "+title)
	check(Recorder.Metadata.write(path+".json",{"name":title,"seconds":1.0}),"named "+title)
	return path

func _is(page:String)->bool:
	return is_instance_valid(game.modal) and game.modal.name==page

func _selected()->String:
	return game._bag_entries[game._bag_selected_index].id

func _slot(path:String)->Button:
	for i in game._bag_entries.size():
		if game._bag_entries[i].id==path:return game._bag_slots[i]
	return null

func _shot(label:String)->void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(label+".png"))

func _letter(code:Key,character:String)->void:
	# ItemList searches by unicode. A keycode alone misses that input path.
	for down:bool in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.unicode=character.unicode_at(0) if down else 0
		event.pressed=down
		root.push_input(event,true)
		await process_frame

func _left(point:Vector2,down:bool,second:=false)->void:
	var event:=InputEventMouseButton.new()
	event.position=point
	event.global_position=point
	event.button_index=MOUSE_BUTTON_LEFT
	event.double_click=second and down
	event.pressed=down
	root.push_input(event,true)
	await process_frame

func _row_click(list:ItemList,index:int,second:bool)->void:
	var point:=list.get_global_transform_with_canvas()*list.get_item_rect(index,true).get_center()
	await _left(point,true,second)
	await _left(point,false)

func _verify_tape(label:String,path:String,expected_title:="")->void:
	var recorder=game.modal
	check(recorder.selected_path==path,label+" opened the requested file")
	var row:int=recorder.paths.find(path)
	check(row>=0 and recorder.library.get_selected_items()==PackedInt32Array([row]),label+" library highlights the playing file")
	if expected_title.is_empty():expected_title=path.get_file().get_basename().trim_prefix("Recording_")
	check(recorder.title_edit.text==expected_title,label+" shows the right name")
	check(row>=0 and recorder.library.get_item_text(row)==recorder.title_edit.text+" · 1s",label+" no empty place separator")

func _at_counter(locale:String)->void:
	game._post_office_room()
	await create_timer(.38).timeout
	game._bag(newer,false,true)
	await create_timer(.28).timeout
	var other:=_slot(older)
	if other==null:
		check(false,"missing older tape")
		return
	var motion:=InputEventMouseMotion.new()
	motion.position=other.get_global_transform_with_canvas()*(other.size*.5)
	motion.global_position=motion.position
	motion.relative=Vector2(12,0)
	root.push_input(motion,true)
	await create_timer(.16).timeout
	check(_selected()==older,locale+" hovered tape updates the caption")
	check(other.has_focus(),locale+" keyboard follows the displayed tape")
	await key(KEY_ENTER)
	await create_timer(.25).timeout
	check(_is("FieldRecorder"),locale+" opens from hover then Enter")
	if _is("FieldRecorder"):
		_verify_tape(locale+" mixed input",older)
		game.modal.request_close()
	await create_timer(.26).timeout
	check(_is("CampaignSatchel") and _selected()==older,locale+" mixed input returns to the same tape")
	game._bag(older,false,true)
	await create_timer(.26).timeout
	await click(_slot(older))
	await create_timer(.3).timeout
	check(_is("FieldRecorder"),locale+" opens by pointer")
	if _is("FieldRecorder"):
		_verify_tape(locale+" pointer",older)
		await _shot(locale+"-counter")
		await key(KEY_UP)
		await process_frame
		_verify_tape(locale+" move to newer tape",newer)
		var recorder=game.modal
		recorder.title_edit.text="Z2"
		await key(KEY_ESCAPE)
		check(recorder.library.get_item_text(0)=="Z2 · 1s",locale+" renamed tape keeps a clean caption")
		check(not recorder.open_library(older+".missing") and recorder.selected_path.is_empty() and recorder._selected_seconds==0.0,locale+" no substitute or previous duration for a missing tape")
		check(not recorder.title_edit.editable,locale+" a missing recording cannot accept a lost name")
		await process_frame
		await key(KEY_ESCAPE)
		check(not recorder.library.get_parent().visible and recorder.library_button.is_visible_in_tree() and not recorder.play_button.visible,locale+" after a missing take only the library remains available")
		await click(recorder.library_button)
		check(recorder.library.get_parent().visible and recorder.selected_path.is_empty() and recorder.paths.size()==2,locale+" reopen the list without silently selecting a replacement")
		check(recorder.open_library(newer) and recorder.title_edit.editable and recorder.status.text.is_empty(),locale+" reopen the saved tape after a missing file")
		recorder.title_edit.text="Pier"
		await key(KEY_DOWN)
		check(recorder.selected_path==older and recorder.library.has_focus(),locale+" select the other tape before pressing P")
		await _letter(KEY_P,"p")
		await create_timer(.16).timeout
		check(recorder.playback.playing and recorder.selected_path==older,locale+" P plays the selected tape without jumping to Pier")
		await _letter(KEY_P,"p")
		check(not recorder.playback.playing and not recorder._replay_preparing and recorder.selected_path==older,locale+" P stops without changing rows")
		check(recorder.open_library(newer),locale+" return to the renamed tape")
		recorder.title_edit.text="Z"
		await key(KEY_ESCAPE)
		check(_is("FieldRecorder") and not game.modal.library.get_parent().visible,locale+" field recorder still folds its list first")
		await key(KEY_ESCAPE)
		await create_timer(.23).timeout
		check(_is("CampaignSatchel") and _selected()==newer,locale+" returns to the last selected tape")
	game._close()

func _upstairs(locale:String,day:int)->void:
	var j=game.campaign.journey
	j.state.day=day
	j.state.view="postal_loft"
	game.campaign._build_loft()
	await create_timer(.24).timeout
	var label:="%s day %d"%[locale,day]
	var previous:String=j.token()
	await key(KEY_B)
	await create_timer(.22).timeout
	if not _is("CampaignSatchel") or _slot(older)==null:
		check(false,label+" missing tape in loft bag")
		game._close()
		return
	_slot(older).grab_focus()
	await process_frame
	if day==5:
		check(_selected()==older and game._bag_entries[game._bag_selected_index].label==FOURTH_NIGHT_TITLE,label+" bag recognizes yesterday's renamed tape by path")
	if day%2==1:await key(KEY_ENTER)
	else:await click(_slot(older))
	await create_timer(.25).timeout
	check(_is("FieldRecorder"),label+" can open an existing tape upstairs")
	if _is("FieldRecorder"):
		_verify_tape(label,older,FOURTH_NIGHT_TITLE if day==5 else "A")
		check(not game.modal.playback.playing and not game.modal._replay_preparing and not game.sound.recorder_playback,label+" returning opens quietly, without playing yesterday's selection")
		var note=game.modal._page.get_node("RecorderDock")
		check(note.get_script()==preload("res://scripts/ui/recorder_paper.gd") and note.playback_only and note.visible and not note.has_node("PaintedStock"),label+" loft uses short stamped note")
		check(not game.modal.record_button.is_visible_in_tree(),label+" playback only")
		check(not game.modal.location_label.is_visible_in_tree(),label+" no location text across the prints")
		check(not game.stage.find_child("LoftDownstairs",true,false).is_visible_in_tree(),label+" no inactive stairs behind playback")
		await key(KEY_R)
		check(not game.modal.recording and game.modal.library.get_parent().visible,label+" R cannot record upstairs")
		if day==2:
			await key(KEY_ENTER)
			await create_timer(.16).timeout
			check(game.modal.playback.playing and game.modal.selected_path==older,label+" Enter plays the focused row")
			await key(KEY_ENTER)
			check(not game.modal.playback.playing and not game.sound.recorder_playback,label+" Enter stops playback and restores ambience")
		elif day==3:
			var row:int=game.modal.paths.find(newer)
			await _row_click(game.modal.library,row,false)
			check(game.modal.selected_path==newer and not game.modal.playback.playing and not game.modal._replay_preparing,label+" one click selects quietly")
			await _row_click(game.modal.library,row,true)
			await create_timer(.16).timeout
			check(game.modal.playback.playing and game.modal.selected_path==newer,label+" double click plays the new row")
			await key(KEY_DOWN)
			check(game.modal.selected_path==older and not game.modal.playback.playing,label+" changing rows stops the previous sound")
		elif day==4:
			var field:LineEdit=game.modal.title_edit
			await click(field)
			field.caret_column=field.text.length()
			await _letter(KEY_P,"p")
			await _letter(KEY_R,"r")
			await _letter(KEY_H,"h")
			check(field.text=="Aprh" and not game.modal.playback.playing and not game.modal.recording,label+" shortcut letters are ordinary text while renaming")
			field.text=FOURTH_NIGHT_TITLE
		elif day==5:
			var play:Button=game.modal.play_button
			await click(play)
			await create_timer(.16).timeout
			check(game.modal.playback.playing,label+" Play starts the selected tape by pointer")
			await _shot(locale+"-loft-"+str(day))
			var stop_at:=play.get_global_transform_with_canvas()*(play.size*.5)
			await _left(stop_at,true)
			await create_timer(1.05).timeout
			check(not game.modal.playback.playing and not game.sound.recorder_playback,label+" tape ends while Stop is held")
			await _left(stop_at,false)
			check(not game.modal.playback.playing and not game.modal._replay_preparing,label+" releasing Stop cannot restart the finished tape")
			await click(play)
			check(game.modal.playback.playing,label+" a fresh click can replay the finished tape")
		else:
			await key(KEY_P)
			await create_timer(.32).timeout
			check(game.modal.playback.playing,label+" plays the selected tape")
			await _shot(locale+"-loft-"+str(day))
		if day%2==1:await key(KEY_ESCAPE)
		else:await click(game.modal.find_child("CloseRecorder",true,false))
		await create_timer(.26).timeout
		check(_is("CampaignSatchel") and _selected()==older and _slot(older).has_focus(),label+" returns to the same item")
		check(not game.sound.recorder_focus and not game.sound.recorder_playback,label+" releases recorder sound")
		if day>=4:
			check(Recorder.Metadata.read(older+".json").get("name","")==FOURTH_NIGHT_TITLE and Recorder.Metadata.read(newer+".json").get("name","")=="Z",label+" closing preserves the edited title and leaves the other take alone")
		await key(KEY_ESCAPE)
		await key(KEY_ENTER)
		await create_timer(.25).timeout
		check(not is_instance_valid(game.modal) and game.view=="postal_loft" and game._modal_dismissing_id==0,label+" fast confirm cannot reopen an outgoing item")
		check(game.stage.find_child("LoftDownstairs",true,false).is_visible_in_tree(),label+" stairs restored after leaving the bag")
	check(j.token()==previous,label+" preserves story position")
	game._close()

func run()->void:
	root.unfocusable=true
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	game=Host.new()
	game.allow_display_changes=false
	root.add_child(game)
	game.size=Vector2(1600,900)
	game.core.save_path="user://qa/return/core.json"
	game.campaign.journey.path="user://qa/return/journey.json"
	game.preferences.path="user://qa/return/preferences.json"
	game.core.new_game()
	for locale:String in ["zh","en"]:
		game.core.save_path="user://qa/return/"+locale+"/core.json"
		var folder:String=game._recording_directory()
		DirAccess.make_dir_recursive_absolute(folder)
		older=_wave(folder,"A")
		newer=_wave(folder,"Z")
		var original:=FileAccess.get_sha256(older)
		root.size=Vector2i(960,540) if locale=="zh" else Vector2i(1280,720)
		game.preferences.values.language=locale
		game.campaign.journey.new_journey()
		game.campaign.journey.state.intro_seen=true
		await _at_counter(locale)
		for day in range(1,6):
			await _upstairs(locale,day)
			print("RETURN_DAY ",locale,day," checks=",checks," failed=",failures.size())
		check(Recorder.saved_paths(folder)==[newer,older],locale+" no added or lost recording")
		check(not original.is_empty() and FileAccess.get_sha256(older)==original,locale+" the same audio survives all five loft visits and the rename")
	game.sound.shutdown()
	game.queue_free()
	await process_frame
	await process_frame
	FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures},"  "))
	print("BAG_RETURN ",checks," checks / ",failures.size()," failures")
	quit(int(not failures.is_empty()))
