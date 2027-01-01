extends Control
const Arrangement = preload("res://scripts/town_sound/studio/Arrangement.gd")
const LocalRecordLibrary = preload("res://scripts/town_sound/network/LocalRecordLibrary.gd")
const VisualCanvas = preload("res://scripts/town_sound/visual/VisualCanvas.gd")
const Paper = preload("res://scripts/ui/paper_ui.gd")
var room
var model: Arrangement
var audio: AudioStreamWAV
var profile: Dictionary
var seed_value := 23817
var step := 0
var locked := false
var dragging := false
var returning:=false
var _return_motion:Tween
var drag_position := Vector2.ZERO
var drag_offset := Vector2.ZERO
var action_origin := Vector2.ZERO
var dropped := false
var cover: Image
var texture: ImageTexture
var title_input: LineEdit
var missing_title:=false
var _original_frame:Dictionary={}
var _printer_choice:Dictionary={}
var _draft_artist:=""
var artist_input: LineEdit
var note_input: LineEdit
var instructions: Label
var next_button: Button
var preview: VisualCanvas
var cover_viewport: SubViewport
var picker=preload("res://scripts/town_sound/record_shop/SleevePicker.gd").new()
var change_button:Button
var replay:Button
var editing:Dictionary={}
var source_art_id:=0
var cover_time := 0.0
var sound: AudioStreamPlayer
var saved_record: Dictionary = {}
var balance_after_shelving := 0
var library := LocalRecordLibrary.new()
var progress := 0.0
var holding := false
var hold_seconds := 0.0
var stamp_picked := false
var serial := 1
var assisted := false
var helper: Button
var lever_start := Vector2.ZERO
var lever_pull := 0.0
var record_slide:=0.0
var contact:=false
# Fraction of the released motion spent aligning the leading edge outside
# the mouth. Nothing changes layer during a grab, miss or cancellation.
var align_until:=0.0
var pending_photo: Image
var cover_source := "visual"
var source_photo_id := ""
var pointer_over := false
var guided_step := -1
var guide_age := 0.0
const PRINT_BUTTON := Rect2(815,365,82,82)
const LEVER_PIVOT:=Vector2(853,665)
const Artwork=preload("res://scripts/town_sound/record_shop/PackagingArtwork.gd")

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme=Theme.new()
	Paper.theme_writing_controls(theme)
	mouse_entered.connect(func():pointer_over=true;queue_redraw())
	mouse_exited.connect(func():pointer_over=false;queue_redraw())
	custom_minimum_size = Vector2(1000, 720)
	focus_mode=FOCUS_ALL
	get_window().focus_exited.connect(cancel_gesture)
	library.root_path = room.studio.library.root_path
	serial = int(editing.serial) if editing.has("serial") else library.list_records().size() + 1
	instructions = room.studio.label("", 23)
	instructions.name = "PressInstruction"
	Paper.contain_caption(instructions,2)
	instructions.add_theme_color_override("font_color",Color("fff4dc"))
	instructions.add_theme_color_override("font_shadow_color",Color("3d2c29"))
	instructions.add_theme_constant_override("shadow_offset_y",2)
	Paper.place(instructions,self,Rect2(74,253,730,57))
	title_input = LineEdit.new()
	title_input.name="RecordTitle"
	title_input.placeholder_text=room.studio.t("唱片名","Record title")
	title_input.accessibility_name=title_input.placeholder_text
	title_input.add_theme_font_size_override("font_size",23)
	title_input.max_length = maxi(60,str(editing.get("title","")).length())
	title_input.position=Vector2(170,456); title_input.size=Vector2(660,48); add_child(title_input)
	artist_input = LineEdit.new()
	artist_input.placeholder_text=room.studio.t("署名（选填）","Artist (optional)")
	artist_input.add_theme_font_size_override("font_size",20)
	artist_input.max_length = 40 if editing.is_empty() else 0
	artist_input.position=Vector2(170,525); artist_input.size=Vector2(660,48); add_child(artist_input)
	note_input = LineEdit.new()
	note_input.placeholder_text = room.studio.t("留句话，也可以空着","A note, if you like")
	note_input.max_length = 160
	note_input.add_theme_font_size_override("font_size",20)
	note_input.position=Vector2(170,594); note_input.size=Vector2(660,48); add_child(note_input)

	picker.table=self
	Paper.place(picker,self,Rect2(Vector2.ZERO,size))
	picker.hide()
	change_button=room.studio.button(room.studio.t("改名或换封面","Edit title or cover"),_choose_again)
	change_button.name="ChangeCover"
	Paper.place(change_button,self,Rect2(1090,560,300,54))
	change_button.hide()
	replay=room.studio.button(room.studio.t("试听唱片","Play record"),_replay)
	replay.name="PlayFinishedRecord"
	Paper.place(replay,self,Rect2(862,794,240,54))
	replay.hide()
	room.studio.player.finished.connect(_sync_replay)
	next_button=room.studio.button(room.studio.t("挑选封面","Choose a cover"),advance)
	add_child(next_button)
	helper=room.studio.button("需要操作帮助？",func():
		assisted=not assisted
		next_button.visible=assisted
		helper.text=room.studio.t("收起操作帮助","Hide controls") if assisted else room.studio.t("操作帮助","Controls")
		instructions.text=step_hint()
		queue_redraw())
	helper.text=room.studio.t("操作帮助","Controls")
	helper.position=Vector2(1170,235); helper.size=Vector2(310,46); helper.hide(); add_child(helper)
	cover_viewport=SubViewport.new()
	cover_viewport.size=Vector2i(720,405)
	cover_viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(cover_viewport)
	preview = VisualCanvas.new()
	preview.size = Vector2(cover_viewport.size)
	preview.configure(audio, model.prompt, seed_value)
	preview.model=model
	preview.profile=profile.duplicate(true)
	cover_viewport.add_child(preview)
	sound = AudioStreamPlayer.new()
	sound.bus = "SolmereFoley" if AudioServer.get_bus_index("SolmereFoley") >= 0 else ("SoundEffects" if AudioServer.get_bus_index("SoundEffects") >= 0 else "Master")
	sound.volume_db = -12.0
	add_child(sound)
	title_input.text_changed.connect(_label_changed)
	artist_input.text_changed.connect(_label_changed)
	title_input.text_submitted.connect(func(_text:String):
		if _accept_title(title_input):artist_input.grab_focus())
	artist_input.text_submitted.connect(func(_text:String):note_input.grab_focus())
	note_input.text_submitted.connect(func(_text:String):next_button.grab_focus())
	if editing.is_empty():
		title_input.text=model.sleeve_draft.get("title","")
		artist_input.text=model.sleeve_draft.get("artist","")
		note_input.text=model.sleeve_draft.get("note","")
		_show_label()
	else:
		title_input.text=editing.title
		artist_input.text=editing.artist
		note_input.text=str(editing.get("one_line_note",""))
		advance()
	queue_redraw()

func _label_changed(_value:String)->void:
	var title:=LocalRecordLibrary.clean_title(title_input.text)
	if not title.is_empty():missing_title=false
	var byline:=artist_input.text.strip_edges() if editing.is_empty() else artist_input.text
	set_meta("album_record",{"title":title,"artist":byline,"serial":serial})
	queue_redraw()

func _accept_title(field:LineEdit)->bool:
	var title:=LocalRecordLibrary.clean_title(field.text)
	if title.is_empty():
		missing_title=true
		field.clear()
		field.grab_focus()
		queue_redraw()
		return false
	missing_title=false
	field.text=title
	title_input.text=title
	_label_changed("")
	return true

func advance() -> void:
	if locked or returning:return
	if step == 0:
		if editing.is_empty():
			if not _accept_title(title_input):return
			_draft_artist=artist_input.text
			artist_input.text=artist_input.text.strip_edges()
			if artist_input.text.is_empty():artist_input.text="Anonymous"
		_label_changed("")
		title_input.editable = false
		artist_input.editable = false
		note_input.editable = false
		title_input.hide()
		artist_input.hide()
		note_input.hide()

		_choose_again()
		if not editing.is_empty():
			_restore_frame(editing)
			_original_frame=_source_data()
	elif step == 1:
		if picker.proof.picture==null:return
		if picker.positioning or not _accept_title(picker.title_line):return
		var details:=_source_data()
		# A reselected sound image is a new live frame, even when its source IDs match.
		var same_art:=not editing.is_empty() and pending_photo!=null and details==_original_frame
		if same_art and title_input.text==editing.title:
			room.studio.finish_sleeve_edit()
			return
		locked=true
		picker.slider.editable=false
		picker.title_line.editable=false
		next_button.disabled=true
		await RenderingServer.frame_post_draw
		var frame:Image=pending_photo if pending_photo!=null else cover_viewport.get_texture().get_image()
		var cropped:=frame.get_region(picker.region(frame.get_size()))
		cover=await preload("res://scripts/town_sound/record_shop/AlbumCover.gd").bake(self,cropped,title_input.text,artist_input.text,serial)
		locked=false
		next_button.disabled=false
		picker.title_line.editable=true
		picker.slider.editable=true
		if not editing.is_empty():
			# Preserve the exact original image, even if the photograph is no longer in the album.
			if same_art and FileAccess.file_exists(editing.cover_path):
				var prior:=Image.load_from_file(editing.cover_path)
				if prior!=null and prior.get_size()==cover.get_size():
					prior.convert(cover.get_format())
					cover.blit_rect(prior,Rect2i(0,0,512,418),Vector2i.ZERO)
			details.title=title_input.text
			if library.replace_cover(editing,cover,details):
				room.studio.finish_sleeve_edit()
			elif library.last_error==LocalRecordLibrary.STALE_SLEEVE:
				picker.caption.text=room.studio.t(library.last_error,"Record updated. Reopen it from the shelf.")
			else:picker.caption.text=room.studio.t("封面未保存，可以重试。","Could not save the cover. Try again.")
			return
		texture=ImageTexture.create_from_image(cover)
		_show_printer()
	elif step >= 2 and step <= 10:
		await complete_action()
	elif step == 11:
		room.studio.return_to_mixer()
	if is_inside_tree() and step < 11: instructions.text = step_hint()
	queue_redraw()

func complete_action() -> void:
	if locked or returning or dragging or holding or step<2 or step>10:return
	change_button.hide()
	locked = true
	action_origin=drag_position if dropped else source_rect().get_center()
	dropped=false
	instructions.text=step_hint()
	progress = 0.0
	play_feedback()
	next_button.disabled = true
	if step < 10:
		var duration := 1.75 if step == 4 else (.95 if step==2 else .31)
		var motion := create_tween()
		if step in [5,6,7]:
			var distance:=local_object(action_origin).distance_to(entry_point())
			var approach:=clampf(distance/830.0,.06,.36)
			duration=.38+approach
			align_until=approach/duration
			motion.tween_property(self,"progress",1.0,duration).set_trans(Tween.TRANS_LINEAR)
		else:
			motion.tween_property(self, "progress", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await motion.finished
	if step == 10:
		var payment := randi_range(80, 120)
		var tracks: Dictionary = {}
		var samples: Dictionary = {}
		for clip in model.clips:
			tracks[clip.track] = true
			samples[clip.sample_id] = true
		payment += (tracks.size() - 1) * 5
		if samples.size() >= 4: payment += randi_range(5, 15)
		payment += randi_range(5, 15) + randi_range(-10, 20)
		payment = clampi(payment, 60, 180)
		if saved_record.is_empty():
			var role := "Anne"
			var day: int = room.studio.day
			saved_record = library.save_record({"title": title_input.text, "artist": artist_input.text,
				"one_line_note": note_input.text, "duration": audio.get_length(), "visual_prompt": model.prompt,
				"visual_profile": profile, "mv_clips": model.clips.duplicate(true), "mv_muted":model.muted.duplicate(), "mv_gains":model.gains.duplicate(), "sound_kinds":preload("res://scripts/town_sound/data/SoundAtlas.gd").audible_kinds(model), "visual_seed": seed_value, "visual_version": int(profile.get("visual_version", 2)), "source_sample_count": samples.size(),
				"packaging_version":2, "record_format":"12-inch 33⅓ RPM / 180 g", "packaging_layers":["paper_inner","printed_jacket","resealable_pp_outer"],
				"serial":serial,"cover_layout_version":2,"source_art_id":source_art_id,"crop_position":picker.slider.value,"whole_art":picker.whole_art,"spine_title":title_input.text,"spine_artist":artist_input.text,"shelf_orientation":"upright_spine",
				"cover_source": cover_source, "source_photo_id": source_photo_id,
				"payment": payment, "project_path": model.project_path, "created_by": role,
				"game_day": day, "location": "record_store"}, audio, cover)
		if saved_record.is_empty():
			instructions.text = room.studio.word(library.last_error)
			locked = false
			next_button.disabled = false
			return
		# A failed handoff can still return to this label. A completed one starts fresh.
		if not model.sleeve_draft.is_empty():
			model.sleeve_draft.clear()
			room.studio.save_game()
		balance_after_shelving = library.money()
		if room.studio.has_signal("keepsake_action"):
			room.studio.emit_signal("keepsake_action","Make","pressed_record")
		instructions.text = ""
		var tween := create_tween()
		tween.tween_property(self, "progress", 1.0, 1.03).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tween.finished
	step += 1
	contact=false
	if step==5:
		# Leave the approach to the open sleeve clear even with help enabled.
		instructions.position=Vector2(1090,558)
		instructions.size=Vector2(420,80)
	elif step==10:
		instructions.position.x=74
		instructions.size=Vector2(730,57)
		instructions.position.y=405
		helper.position=Vector2(258,781)
		next_button.position=Vector2(895,781)
	locked = false
	next_button.disabled = false
	progress = 0
	stamp_picked = false
	var buttons := {3: "辅助操作：对齐标签", 4: "辅助操作：压下把手", 5: "辅助操作：滑入内袋", 6: "辅助操作：装进外套", 7: "辅助操作：装入透明外袋", 8: "辅助操作：折合翻盖", 9: "辅助操作：贴上编号", 10: "辅助操作：交给老板", 11: "回到声音手作桌"}
	next_button.text = room.studio.word(buttons.get(step, "继续"))
	if step == 11:
		guide_age=0.0
		next_button.text = room.studio.t("回声音桌","Back to the sound desk")
		next_button.position=Vector2(210,778)
		next_button.size=Vector2(424,58)
		replay.show()
		change_button.position=Vector2(1130,794)
		change_button.show()
		next_button.show(); helper.hide()
		instructions.text = ""
	else:
		instructions.text = step_hint()
		guide_age=0.0
	queue_redraw()

func unfinished_label()->Dictionary:
	var artist:=artist_input.text if step==0 else _draft_artist
	var draft:={"title":title_input.text,"artist":artist,"note":note_input.text}
	if picker.proof.picture!=null:
		draft.frame=_source_data()
		draft.frame.page=picker.page
	elif model.sleeve_draft.has("frame"):
		# A second visit to the label need not open the album again.
		draft.frame=model.sleeve_draft.frame
	if not draft.has("frame") and title_input.text.is_empty() and artist.is_empty() and note_input.text.is_empty():
		return {}
	return draft

func _restore_frame(frame:Dictionary)->void:
	var art_id:int=int(frame.source_art_id) if Arrangement.valid_number(frame.get("source_art_id")) else 0
	var photo_id:=str(frame.get("source_photo_id",""))
	if art_id!=0:
		for i in picker.PRINTS.size():
			if picker.PRINTS[i][0]==art_id:
				picker.use_art(i)
				break
	elif not photo_id.is_empty() and photo_id==photo_id.get_file() and photo_id.get_extension().to_lower()=="png":
		var file:String=room.studio.photo_directory.path_join(photo_id)
		if FileAccess.file_exists(file):
			var old:=Image.load_from_file(file)
			if old!=null:picker.use_photo(old,photo_id)
	# Published sleeves keep their printed image even after the original photo is gone.
	if not editing.is_empty() and pending_photo==null and FileAccess.file_exists(str(editing.get("cover_path",""))):
		var jacket:=Image.load_from_file(editing.cover_path)
		if jacket!=null and jacket.get_size()==Vector2i(512,512):
			picker.restore_printed_art(jacket,editing)
	if source_art_id!=0 and frame.get("whole_art") is bool:
		picker.whole_art=frame.whole_art
	if Arrangement.valid_number(frame.get("crop_position")):
		picker.slider.value=clampf(float(frame.crop_position),0.0,1.0)
	if editing.is_empty() and Arrangement.valid_number(frame.get("page")):
		var last:=ceili(float(picker.PRINTS.size())/picker.PER_PAGE)-1
		picker._show_page(clampi(int(frame.page),0,last))
	picker.refresh()
	if pending_photo==null and (not editing.is_empty() or art_id!=0 or not photo_id.is_empty()):
		# Never silently print a live visual in place of the player's lost photograph.
		cover_viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		picker.show_missing_source()

func _source_data()->Dictionary:
	return {"source_art_id":source_art_id,"source_photo_id":source_photo_id,"cover_source":cover_source,"cover_layout_version":2,"crop_position":picker.slider.value,"whole_art":picker.whole_art}

func _show_printer()->void:
	_printer_choice.clear()
	step=2
	picker.hide()
	cover_viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	next_button.position=Vector2(1170,290)
	next_button.size=Vector2(310,46)
	next_button.text=room.studio.word("辅助：打印封面纸套")
	next_button.visible=assisted
	helper.show()
	change_button.show()
	instructions.text=step_hint()
	grab_focus()
	queue_redraw()

func leave_draft_proof()->void:
	missing_title=false
	if not _printer_choice.is_empty():
		# The existing print, label and source must remain a single choice on cancel.
		title_input.text=_printer_choice.title
		_label_changed("")
		picker.restore_choice(_printer_choice)
		_show_printer()
		return
	# First visit to the proof. Keep the photo, crop and page while editing the label.
	var title:=LocalRecordLibrary.clean_title(picker.title_line.text)
	if not title.is_empty():title_input.text=title
	artist_input.text=_draft_artist
	_show_label()

func _show_label()->void:
	step=0
	picker.hide()
	cover_viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	for field:LineEdit in [title_input,artist_input,note_input]:
		field.editable=true
		field.show()
	next_button.position=Vector2(170,676)
	next_button.size=Vector2(350,46)
	next_button.text=room.studio.t("挑选封面","Choose a cover")
	next_button.show()
	_label_changed("")
	title_input.grab_focus()
	title_input.caret_column=title_input.text.length()

func _choose_again()->void:
	if locked:return
	if step==11:
		room.studio.edit_sleeve(saved_record)
		return
	if step==2:_printer_choice=picker.current_choice()
	step=1
	picker.title_line.text=title_input.text
	picker.show()
	if picker.proof.picture==null:
		picker.use_sound()
		if editing.is_empty() and model.sleeve_draft.get("frame") is Dictionary:
			_restore_frame(model.sleeve_draft.frame)
	else:
		if pending_photo==null:cover_viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		picker.refresh()
	helper.hide()
	change_button.hide()
	next_button.position=Vector2(790,756)
	next_button.size=Vector2(414,60)
	next_button.text=room.studio.t("印制这张封面","Print this cover") if editing.is_empty() else room.studio.t("保存修改","Save changes")
	next_button.visible=picker.proof.picture!=null
	picker.choices.get_child(0).grab_focus()
	instructions.text=""
	queue_redraw()

func select_photo_cover()->void:
	if step==1 and not locked:room.studio.choose_photo(use_photo_cover)

func use_photo_cover(image:Image,metadata:Dictionary)->void:
	if step==1:picker.use_photo(image,str(metadata.get("photo_id","")))

func _replay()->void:
	if step!=11:return
	var player:AudioStreamPlayer=room.studio.player
	if player.playing:player.stop()
	else:
		player.stream=audio
		player.play()
	_sync_replay()

func _sync_replay()->void:
	replay.text=room.studio.t("停下","Stop") if room.studio.player.playing else room.studio.t("试听唱片","Play record")
	queue_redraw()

func _process(delta: float) -> void:
	if guided_step!=step:
		guided_step=step
		guide_age=0.0
		queue_redraw()
	if guide_age<1.7:
		guide_age+=delta
		queue_redraw()
	if step==11:
		var last_slide:=record_slide
		record_slide=move_toward(record_slide,1.0 if room.studio.player.playing else 0.0,delta*3.5)
		if record_slide!=last_slide:queue_redraw()
	if holding and step == 4 and not locked:
		if lever_pull>=100: hold_seconds += delta
		queue_redraw()
		if lever_pull>=100 and hold_seconds >= .36:
			holding = false
			complete_action()
	if step == 1 and not locked and pending_photo==null:
		cover_time = fposmod(cover_time + delta, audio.get_length())
		preview.time = cover_time
		preview.queue_redraw()
	if locked or returning or (step==11 and room.studio.player.playing): queue_redraw()

func step_hint()->String:
	if not assisted:return ""
	const ZH:=["给这张唱片起个名字。","拖动图片取景，再印制封面。","按下打印机的红键。","把纸标签放到圆心。","往下拉把手，按住片刻。","拿住唱片边缘，滑进纸袋。","把纸内袋滑进封套右侧。","从上方把封套放进保护袋。","把透明翻盖向下折。","把编号贴在右下角。","把唱片放进左边的架子。","点封面试听。"]
	const EN:=["Give the record a name.","Drag to frame the picture, then print.","Press the red printer button.","Set the paper label over the centre.","Pull the lever down and hold briefly.","Hold the rim and slide the record into the sleeve.","Slide the inner sleeve in from the right.","Slip the jacket into the clear sleeve from above.","Fold the clear flap down.","Put the number on the lower-right corner.","Slide the record into the rack on the left.","Click the cover to listen."]
	return room.studio.t(ZH[step],EN[step])

func _grab_area()->Rect2:
	match step:
		0:return Rect2()
		1:return picker.PROOF
		2:return PRINT_BUTTON
		4:return Rect2(lever_knob()-Vector2(34,34),Vector2(68,68))
		11:return Artwork.FINISHED
	return source_rect()

func _can_grab(at:Vector2)->bool:
	if locked or returning or not _grab_area().has_point(at):return false
	if step!=5:return true
	var radius:=at.distance_to(source_rect().get_center())/object_scale()
	return radius<=37.0 or (radius>=76.0 and radius<=114.0)

func _draw_guidance()->void:
	if locked or returning or step in [0,1,11] or (step==10 and not dragging):return
	var light := preload("res://scripts/ui/interaction_feedback.gd")
	if dragging:
		if step==10:
			draw_set_transform(Artwork.SHELF_TAG.get_center(),Artwork.LEAN)
			var spot:=Rect2(-Artwork.SHELF_TAG.size*.5,Artwork.SHELF_TAG.size)
			draw_rect(spot.grow(2),Color("fff3cf",.83 if contact else .4),false,3,true)
			draw_set_transform(Vector2.ZERO)
			return
		# The mouth indicators are painted below the held item by Artwork.
		if step not in [5,6,7]:light.draw_local_light(self,target_rect(),1.0 if contact else .55)
		return
	var hover:=(pointer_over and _can_grab(get_local_mouse_position())) or has_focus()
	var strength:=1.0 if hover or holding else .85*(1.0-smoothstep(.42,1.65,guide_age))
	if strength<.01:return
	var area:=_grab_area()
	light.draw_local_light(self,area,strength)

func play_feedback() -> void:
	if step in [2,3,5,6,7,8,9,10]:
		sound.stream=preload("res://scripts/town_sound/data/SoundAtlas.gd").stream("wood" if step in [2,10] else "paper")
		sound.volume_db=-18; sound.play(); return
	sound.volume_db=-19
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var data := PackedByteArray()
	var frames := 38587
	data.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = step + 42
	var filtered := 0.0
	for i in frames:
		var phase := float(i) / 22050
		filtered = lerpf(filtered, rng.randf_range(-1, 1), 0.07)
		var duration := float(frames) / 22050
		var envelope := minf(1, phase / 0.03) * minf(1, (duration - phase) / 0.1)
		var value:float=(sin(phase*TAU*72)*.045+sin(phase*TAU*144)*.012+filtered*.026)*envelope
		for contact_time:float in [0.0,.76,1.69]:
			var impact:=phase-contact_time
			if impact>=0:value+=(sin(impact*TAU*130)*.17+filtered*.16)*exp(-impact*43)
		data.encode_s16(i * 2, int(value * 32767))
	wav.data = data
	sound.stream = wav
	sound.play()

func object_scale()->float:
	if step in [5,6,7,8,9]:return 1.46
	return 1.68 if step==3 else 1.0

func object_offset()->Vector2:
	var anchor:=Vector2(537,563)
	if step==3:anchor.x=680
	# At full extension the 262-unit cover and 282-unit bag both fit,
	# including the clear flap. Keep this framing through sealing.
	if step in [5,6,7,8,9]:anchor.y=651
	return anchor-Vector2(540,505)*object_scale() if object_scale()!=1 else Vector2.ZERO

func local_object(point:Vector2)->Vector2:
	return (point-object_offset())/object_scale()

func entry_point()->Vector2:
	var lip:=_target_rect().get_center()
	var half:=_source_rect().size*.5
	return lip+Vector2(half.x+2,0) if step==6 else lip-Vector2(0,half.y+2)

func behind_lip()->bool:
	return locked and step in [5,6,7] and progress>=align_until

func packing_position()->Vector2:
	var entry:=entry_point()
	if not behind_lip():
		return local_object(action_origin).lerp(entry,smoothstep(0,align_until,progress))
	var seat:=Vector2(385,505) if step==6 else Vector2(695,505)
	return entry.lerp(seat,smoothstep(align_until,1,progress))

func _on_target(point:Vector2)->bool:
	var offset:=local_object(point)-_target_rect().get_center()
	match step:
		3:return offset.length()<=50
		# Accept the leading rim or the middle over the opening. Crossing a
		# closed side, or dropping on the bottom seam, must not insert.
		5,7:return absf(offset.x)<=74 and offset.y>=-_source_rect().size.y*.5-26 and offset.y<=79
		6:return absf(offset.y)<=74 and offset.x>=-79 and offset.x<=_source_rect().size.x*.5+26
		8:return offset.y>=-21 and absf(offset.x)<140
		9:return absf(offset.x)<=50 and absf(offset.y)<=36
		10:return Artwork.RACK.grow(68).has_point(point)
	return false

func _follow(at:Vector2)->Vector2:
	if step==10:
		var point:Vector2=(at-drag_offset).clamp(Vector2(240,195),Vector2(1340,635))
		contact=_on_target(point) or Artwork.RACK.has_point(at)
		return point
	var extent:=source_rect().size*.5
	var top:=54.0 if step in [5,6,7] else 175.0
	var bottom:=size.y-14.0 if step in [5,6,7] else 858.0
	var raw:=(at-drag_offset).clamp(Vector2(14,top)+extent,Vector2(1064,bottom)-extent)
	if step==8:raw.x=source_rect().get_center().x
	contact=_on_target(raw)
	if contact and step in [3,9]:raw=raw.lerp(target_rect().get_center(),.55)
	return raw

func source_rect() -> Rect2:
	if step==10:return Artwork.FINISHED
	var r:=_source_rect()
	return Rect2(object_offset()+r.position*object_scale(),r.size*object_scale())

func _source_rect() -> Rect2:
	match step:
		3: return Rect2(575,469,72,72)
		7: return Rect2(254,374,262,262)
		6: return Rect2(572,380,246,250)
		8: return Rect2(560,327,270,34)
		9: return Rect2(331,488,108,34)
	return Rect2(272,392,226,226)

func target_rect() -> Rect2:
	if step==10:return Artwork.RACK
	var r:=_target_rect()
	return Rect2(object_offset()+r.position*object_scale(),r.size*object_scale())

func _target_rect() -> Rect2:
	match step:
		3: return Rect2(361,481,48,48)
		5: return Rect2(649,341,92,86)
		6: return Rect2(467,463,86,84)
		7: return Rect2(649,321,92,86)
		8: return Rect2(560,366,270,42)
		9: return Rect2(743,603,48,34)
	return Rect2(620,365,285,275)

func _finished_hit(at:Vector2)->bool:
	var center:Vector2=Artwork.FINISHED.get_center()+Vector2(record_slide*185,0)
	return Artwork.FINISHED.has_point(at) or Artwork.shelf_contains(at) or center.distance_to(at)<221

func _gui_input(event: InputEvent) -> void:
	if (dragging or holding) and ((event is InputEventMouseButton and event.canceled) or (event is InputEventMouseMotion and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT))):
		cancel_gesture()
		accept_event()
		return
	if event is InputEventMouseMotion:
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if _can_grab(event.position) else CURSOR_ARROW
		queue_redraw()
	if step==11 and event is InputEventMouseMotion and _finished_hit(event.position):mouse_default_cursor_shape=CURSOR_POINTING_HAND
	if step==11 and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if _finished_hit(event.position):
			_replay();accept_event();return
	if locked or returning or step<2 or step>10: return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT and (dragging or holding):
		cancel_gesture()
		accept_event()
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if step==2 and event.pressed and PRINT_BUTTON.has_point(event.position):
			complete_action(); accept_event(); return
		if step==4:
			if not event.pressed and not holding:return
			if event.pressed and not _grab_area().has_point(event.position):return
			holding=event.pressed
			lever_start=event.position
			hold_seconds=0
			if not event.pressed:_return_lever()
			queue_redraw();accept_event();return
		if event.pressed and not dragging and source_rect().has_point(event.position):
			# Keep the exact grab offset; grabbing the rim never snaps the disc center to the cursor.
			if not _can_grab(event.position):
				instructions.text=step_hint()
				return
			grab_focus()
			dragging=true; drag_offset=event.position-source_rect().get_center()
			contact=false;drag_position=source_rect().get_center();queue_redraw();accept_event()
		elif not event.pressed and dragging:
			drag_position=_follow(event.position)
			dragging=false
			if contact:
				dropped=true; complete_action()
			else:_return_object()
			queue_redraw(); accept_event()
	elif event is InputEventMouseMotion and holding and step==4:
		if event.position.y<lever_start.y:hold_seconds=0
		var downward:=maxf(0.0,event.position.y-lever_start.y)
		var angle:=wrapf((event.position-LEVER_PIVOT).angle()-(lever_start-LEVER_PIVOT).angle(),-PI,PI)
		lever_pull=clampf(maxf(angle/1.28*150,downward*1.06),0,150)
		if lever_pull<100:hold_seconds=0
		queue_redraw(); accept_event()
	elif event is InputEventMouseMotion and dragging:
		drag_position=_follow(event.position); queue_redraw(); accept_event()

func _draw() -> void:
	Artwork.paint(self)
	_draw_guidance()

func _return_object()->void:
	if _return_motion:_return_motion.kill()
	returning=true
	_return_motion=create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_return_motion.tween_property(self,"drag_position",source_rect().get_center(),.22)
	_return_motion.tween_callback(func():returning=false;queue_redraw())
	instructions.text=step_hint()

func cancel_gesture()->void:
	picker.cancel_drag()
	contact=false
	if dragging:
		dragging=false
		_return_object()
	holding=false
	hold_seconds=0.0
	if step==4 and lever_pull>0:_return_lever()
	else:lever_pull=0.0
	queue_redraw()

func _unhandled_key_input(event:InputEvent)->void:
	if not event is InputEventKey or not event.pressed or event.echo or locked:return
	if event.keycode==KEY_ESCAPE and (dragging or holding or returning):
		cancel_gesture();get_viewport().set_input_as_handled()
	elif has_focus() and event.keycode in [KEY_ENTER,KEY_SPACE] and step>=2 and step<=10:
		complete_action();get_viewport().set_input_as_handled()

func lever_knob()->Vector2:
	var amount:=clampf(lever_pull/150.0,0,1)
	if locked:amount=lerpf(amount,1.0,smoothstep(0,.2,progress))
	return LEVER_PIVOT+Vector2.from_angle(lerpf(-1.1,.18,amount))*163.0

func _return_lever()->void:
	if _return_motion:_return_motion.kill()
	returning=true
	_return_motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_return_motion.tween_property(self,"lever_pull",0.0,.18)
	_return_motion.tween_callback(func():returning=false;queue_redraw())
