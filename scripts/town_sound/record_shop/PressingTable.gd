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
var artist_input: LineEdit
var note_input: LineEdit
var instructions: Label
var next_button: Button
var preview: VisualCanvas
var cover_viewport: SubViewport
var cover_container: SubViewportContainer
var crop_overlay: Control
var crop_slider: HSlider
var cover_time := 0.0
var sound: AudioStreamPlayer
var saved_record: Dictionary = {}
var balance_after_shelving := 0
var photo_album: Control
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
var cover_caption:Label
var cover_sources: HBoxContainer
var pending_photo: Image
var photo_preview: TextureRect
var cover_source := "visual"
var source_photo_id := ""
var inspecting_record := false
var pointer_over := false
var guided_step := -1
var guide_age := 0.0
const PRINT_BUTTON := Rect2(550,515,52,52)
const LEVER := Rect2(765,480,95,240)
const LEVER_PIVOT:=Vector2(744,647)
const COVER_VIEW := Rect2(170,310,720,405)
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
	serial = library.list_records().size() + 1
	instructions = room.studio.label("", 23)
	instructions.name = "PressInstruction"
	Paper.contain_caption(instructions,2)
	instructions.add_theme_color_override("font_color",Color("fff4dc"))
	instructions.add_theme_color_override("font_shadow_color",Color("3d2c29"))
	instructions.add_theme_constant_override("shadow_offset_y",2)
	Paper.place(instructions,self,Rect2(74,253,730,57))
	title_input = LineEdit.new()
	title_input.placeholder_text = room.studio.t("唱片标题","Record title")
	title_input.max_length = 60
	title_input.position=Vector2(170,456); title_input.size=Vector2(660,48); add_child(title_input)
	artist_input = LineEdit.new()
	artist_input.placeholder_text = room.studio.t("作者","Artist")
	artist_input.max_length = 40
	artist_input.position=Vector2(170,525); artist_input.size=Vector2(660,48); add_child(artist_input)
	note_input = LineEdit.new()
	note_input.placeholder_text = room.studio.t("留句话，也可以空着","A note, if you like")
	note_input.max_length = 160
	note_input.position=Vector2(170,594); note_input.size=Vector2(660,48); add_child(note_input)

	cover_sources = HBoxContainer.new()
	Paper.place(cover_sources,self,Rect2(170,785,720,52))
	cover_sources.add_child(room.studio.button(room.studio.t("声音画面","Sound image"), func() -> void:
		pending_photo = null
		cover_source = "visual"
		source_photo_id = ""
		photo_preview.hide()
		cover_container.show()
		next_button.text = room.studio.t("印下这一刻","Print this moment")))
	cover_sources.add_child(room.studio.button(room.studio.t("选择照片","Choose a photo"),select_photo_cover))
	cover_sources.add_theme_constant_override("separation",16)
	cover_sources.get_child(0).name="UseSoundCover"
	cover_sources.get_child(1).name="ChoosePhotoCover"
	for choice:Control in cover_sources.get_children():choice.custom_minimum_size=Vector2(252,48)
	cover_sources.hide()
	next_button = room.studio.button("写好了，挑封面 ▶", advance)
	next_button.position=Vector2(170,676); next_button.size=Vector2(350,46); add_child(next_button)
	helper=room.studio.button("需要操作帮助？",func():
		assisted=not assisted
		next_button.visible=assisted
		helper.text=room.studio.t("收起操作帮助","Hide controls") if assisted else room.studio.t("操作帮助","Controls")
		instructions.text=step_hint()
		queue_redraw())
	helper.text=room.studio.t("操作帮助","Controls")
	helper.position=Vector2(1170,235); helper.size=Vector2(310,46); helper.hide(); add_child(helper)
	cover_container = SubViewportContainer.new()
	cover_container.position = COVER_VIEW.position
	cover_container.size = COVER_VIEW.size
	cover_container.stretch = true
	cover_container.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(cover_container)
	cover_viewport = SubViewport.new()
	cover_viewport.size = Vector2i(COVER_VIEW.size)
	cover_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	cover_container.add_child(cover_viewport)
	preview = VisualCanvas.new()
	preview.size = COVER_VIEW.size
	preview.configure(audio, model.prompt, seed_value)
	preview.model=model
	preview.profile=profile.duplicate(true)
	cover_viewport.add_child(preview)
	cover_container.hide()
	photo_preview = TextureRect.new()
	photo_preview.position = COVER_VIEW.position
	photo_preview.size = COVER_VIEW.size
	photo_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	photo_preview.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(photo_preview)
	photo_preview.hide()
	crop_slider = HSlider.new()
	crop_slider.position = Vector2(COVER_VIEW.position.x,COVER_VIEW.end.y+12)
	crop_slider.size = Vector2(COVER_VIEW.size.x,30)
	crop_slider.step=.01
	crop_slider.min_value = 0
	crop_slider.max_value = 1
	crop_slider.value = 0.5
	crop_slider.tooltip_text = room.studio.t("移动封面取景","Move the cover crop")
	add_child(crop_slider)
	crop_slider.hide()
	crop_overlay = Control.new()
	crop_overlay.position = COVER_VIEW.position
	crop_overlay.size = COVER_VIEW.size
	crop_overlay.mouse_filter = MOUSE_FILTER_IGNORE
	crop_overlay.draw.connect(func() -> void:
		if step!=1:return
		var source_size:=pending_photo.get_size() if pending_photo!=null else Vector2i(COVER_VIEW.size)
		var fit_scale:=minf(COVER_VIEW.size.x/source_size.x,COVER_VIEW.size.y/source_size.y)
		var origin:=(COVER_VIEW.size-Vector2(source_size)*fit_scale)*.5
		var region:=Rect2(_cover_region(source_size))
		var selected:=Rect2(origin+region.position*fit_scale,region.size*fit_scale)
		var shade:=Color(.17,.12,.15,.36)
		for part in [Rect2(0,0,COVER_VIEW.size.x,selected.position.y),Rect2(0,selected.end.y,COVER_VIEW.size.x,COVER_VIEW.size.y-selected.end.y),Rect2(0,selected.position.y,selected.position.x,selected.size.y),Rect2(selected.end.x,selected.position.y,COVER_VIEW.size.x-selected.end.x,selected.size.y)]:
			crop_overlay.draw_rect(part,shade)
		crop_overlay.draw_rect(selected,Color("eee4cc"),false,1.5))
	add_child(crop_overlay)
	cover_caption=room.studio.label("",28)
	Paper.contain_caption(cover_caption,3)
	Paper.place(cover_caption,self,Rect2(950,385,480,142))
	cover_caption.hide()
	crop_slider.value_changed.connect(func(_value: float) -> void: crop_overlay.queue_redraw())
	sound = AudioStreamPlayer.new()
	sound.bus = "SolmereFoley" if AudioServer.get_bus_index("SolmereFoley") >= 0 else ("SoundEffects" if AudioServer.get_bus_index("SoundEffects") >= 0 else "Master")
	sound.volume_db = -12.0
	add_child(sound)
	title_input.text_submitted.connect(func(_text:String):artist_input.grab_focus())
	artist_input.text_submitted.connect(func(_text:String):note_input.grab_focus())
	note_input.text_submitted.connect(func(_text:String):next_button.grab_focus())
	title_input.grab_focus()
	queue_redraw()

func advance() -> void:
	if locked or returning:return
	if step == 0:
		title_input.text = title_input.text.strip_edges()
		artist_input.text = artist_input.text.strip_edges()
		if title_input.text.is_empty(): title_input.text = room.studio.word("今天听见的东西")
		if artist_input.text.is_empty(): artist_input.text = "Anonymous"
		set_meta("album_record",{"title":title_input.text,"artist":artist_input.text,"serial":serial})
		title_input.editable = false
		artist_input.editable = false
		note_input.editable = false
		title_input.hide()
		artist_input.hide()
		note_input.hide()

		step = 1
		next_button.position=Vector2(950,565)
		next_button.size=Vector2(460,52)
		cover_caption.text=title_input.text+"\n"+artist_input.text
		cover_caption.show()
		cover_sources.show()
		crop_overlay.queue_redraw()
		cover_container.show()
		crop_slider.show()
		next_button.text = room.studio.t("印下这一刻","Print this moment")
	elif step == 1:
		locked = true
		await RenderingServer.frame_post_draw
		var frame: Image = pending_photo if pending_photo != null else cover_viewport.get_texture().get_image()
		cover = frame.get_region(_cover_region(frame.get_size()))
		cover.resize(512, 512)
		cover = await preload("res://scripts/town_sound/record_shop/AlbumCover.gd").bake(self,cover,title_input.text,artist_input.text,serial)
		texture = ImageTexture.create_from_image(cover)
		cover_container.hide()
		photo_preview.hide()
		cover_sources.hide()
		crop_slider.hide()
		crop_overlay.hide()
		cover_caption.hide()
		locked = false
		step = 2
		next_button.position=Vector2(1170,290); next_button.size=Vector2(310,46)
		next_button.text = room.studio.word("辅助：打印封面纸套")
		next_button.hide(); helper.show();grab_focus()
	elif step >= 2 and step <= 10:
		await complete_action()
	elif step == 11:
		room.studio.return_to_mixer()
	if step < 11: instructions.text = step_hint()
	queue_redraw()

func complete_action() -> void:
	if locked or returning:return
	locked = true
	action_origin=drag_position if dropped else source_rect().get_center()
	dropped=false
	instructions.text=step_hint()
	progress = 0.0
	play_feedback()
	next_button.disabled = true
	if step < 10:
		var duration := 2.8 if step == 4 else (1.0 if step in [2,5,6,7] else .65)
		var motion := create_tween()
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
				"cover_layout_version":1,"spine_title":title_input.text,"spine_artist":artist_input.text,"shelf_orientation":"upright_spine",
				"cover_source": cover_source, "source_photo_id": source_photo_id,
				"payment": payment, "project_path": model.project_path, "created_by": role,
				"game_day": day, "location": "record_store"}, audio, cover)
		if saved_record.is_empty():
			instructions.text = room.studio.word(library.last_error)
			locked = false
			next_button.disabled = false
			return
		balance_after_shelving = library.money()
		if room.studio.has_signal("keepsake_action"):
			room.studio.emit_signal("keepsake_action","Make","pressed_record")
		instructions.text = ""
		var tween := create_tween()
		tween.tween_property(self, "progress", 1.0, 1.6).set_trans(Tween.TRANS_CUBIC)
		await tween.finished
	step += 1
	locked = false
	next_button.disabled = false
	progress = 0
	stamp_picked = false
	var buttons := {3: "辅助操作：对齐标签", 4: "辅助操作：压下把手", 5: "辅助操作：滑入内袋", 6: "辅助操作：装进外套", 7: "辅助操作：装入透明外袋", 8: "辅助操作：折合翻盖", 9: "辅助操作：贴上编号", 10: "辅助操作：交给老板", 11: "回到声音手作桌"}
	next_button.text = room.studio.word(buttons.get(step, "继续"))
	if step == 11:
		next_button.text = room.studio.t("回声音桌","Back to the sound desk")
		next_button.position = Vector2(163,804)
		next_button.show(); helper.hide()
		instructions.text = ""
	else:
		instructions.text = step_hint()
	queue_redraw()

func select_photo_cover() -> void:
	if step != 1 or locked or is_instance_valid(photo_album): return
	room.studio.choose_photo(use_photo_cover)

func use_photo_cover(image: Image, metadata: Dictionary) -> void:
	if step != 1: return
	pending_photo = image.duplicate()
	cover_source = "photo"
	source_photo_id = str(metadata.get("photo_id", ""))
	photo_preview.texture = ImageTexture.create_from_image(pending_photo)
	cover_container.hide()
	photo_preview.show()
	next_button.text = room.studio.word("使用这张照片的当前取景")
	crop_overlay.queue_redraw()
	instructions.text = step_hint()

func _process(delta: float) -> void:
	if guided_step!=step:
		guided_step=step
		guide_age=0.0
		queue_redraw()
	if guide_age<1.7:
		guide_age+=delta
		queue_redraw()
	if holding and step == 4 and not locked:
		if lever_pull>=100: hold_seconds += delta
		queue_redraw()
		if lever_pull>=100 and hold_seconds >= .6:
			holding = false
			complete_action()
	if step == 1 and not locked:
		cover_time = fposmod(cover_time + delta, audio.get_length())
		preview.time = cover_time
		preview.queue_redraw()
	if locked or returning: queue_redraw()

func step_hint()->String:
	if not assisted:return ""
	const ZH:=["给这张唱片起个名字。","选好取景，再点画面。","按下打印机的绿键。","把纸标签放到圆心。","往下拉把手，按住片刻。","拿住唱片边缘，滑进纸袋。","把纸内袋滑进封套右侧。","从上方把封套放进保护袋。","把透明翻盖向下折。","把编号贴在右下角。","把唱片放到柜台托盘。","点唱片脊背，拿近看看。"]
	const EN:=["Give the record a name.","Frame the cover, then click the image.","Press the green printer button.","Set the paper label over the centre.","Pull the lever down and hold briefly.","Hold the rim and slide the record into the sleeve.","Slide the inner sleeve in from the right.","Slip the jacket into the clear sleeve from above.","Fold the clear flap down.","Put the number on the lower-right corner.","Set the record on the counter tray.","Click the spine to look at your record."]
	return room.studio.t(ZH[step],EN[step])

func _grab_area()->Rect2:
	match step:
		0:return Rect2()
		1:return COVER_VIEW
		2:return PRINT_BUTTON
		4:return Rect2(lever_knob()-Vector2(34,34),Vector2(68,68))
		11:return Artwork.shelf_hit_rect()
	return source_rect()

func _can_grab(at:Vector2)->bool:
	if locked or returning or not _grab_area().has_point(at):return false
	if step!=5:return true
	var radius:=at.distance_to(source_rect().get_center())
	return radius<=37.0 or (radius>=94.0 and radius<=113.0)

func _draw_guidance()->void:
	if locked or step==0:return
	var light := preload("res://scripts/ui/interaction_feedback.gd")
	if dragging:
		var opening:=target_rect()
		light.draw_local_light(self,opening,1.0 if opening.has_point(drag_position) else .55)
		return
	var hover:=(pointer_over and _can_grab(get_local_mouse_position())) or has_focus()
	var strength:=1.0 if hover or holding else .85*(1.0-smoothstep(.42,1.65,guide_age))
	if strength<.01:return
	var area:=_grab_area()
	light.draw_local_light(self,area,strength)

func play_feedback() -> void:
	if step in [2,3,5,6,7,8,9]:
		sound.stream=preload("res://scripts/town_sound/data/SoundAtlas.gd").stream("wood" if step==3 else "paper")
		sound.volume_db=-18; sound.play(); return
	sound.volume_db=-19
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var data := PackedByteArray()
	var frames := 11025 if step != 4 else 77175
	data.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = step + 42
	var filtered := 0.0
	for i in frames:
		var phase := float(i) / 22050
		filtered = lerpf(filtered, rng.randf_range(-1, 1), 0.07)
		var duration := float(frames) / 22050
		var envelope := minf(1, phase / 0.03) * minf(1, (duration - phase) / 0.1)
		var value := filtered * 0.035 * envelope * (0.6 + sin(phase * 33) * 0.4)
		if step == 4:
			value = (sin(phase * TAU * 72) * 0.025 + sin(phase * TAU * 144) * 0.006) * envelope
		elif step == 8:
			value = (sin(phase * TAU * 130) * 0.09 + filtered * 0.02) * exp(-phase * 45)
		data.encode_s16(i * 2, int(value * 32767))
	wav.data = data
	sound.stream = wav
	sound.play()

func source_rect() -> Rect2:
	var r:=_source_rect()
	return Rect2(r.position+Vector2(0,125),r.size)

func _source_rect() -> Rect2:
	match step:
		3: return Rect2(724,469,72,72)
		7: return Rect2(189,374,262,262)
		6,10: return Rect2(627,370,266,270)
		8: return Rect2(625,321,270,34)
		9: return Rect2(261,490,118,30)
	return Rect2(207,392,226,226)

func target_rect() -> Rect2:
	var r:=_target_rect()
	return Rect2(r.position+Vector2(0,125),r.size)

func _target_rect() -> Rect2:
	match step:
		3: return Rect2(296,481,48,48)
		5,7: return Rect2(714,334,92,86)
		6: return Rect2(409,463,86,84)
		8: return Rect2(625,366,270,42)
		9: return Rect2(796,597,48,30)
		10: return Rect2(185,550,290,105)
	return Rect2(620,365,285,275)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if _can_grab(event.position) else CURSOR_ARROW
		queue_redraw()
	if step==11 and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and Artwork.shelf_hit_rect().has_point(event.position):
		inspecting_record=not inspecting_record; queue_redraw(); accept_event(); return
	if step==1 and not locked and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and COVER_VIEW.has_point(event.position):
		advance(); accept_event(); return
	if locked or returning or step<2 or step>10: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if step==2 and event.pressed and PRINT_BUTTON.has_point(event.position):
			complete_action(); accept_event(); return
		if step==4:
			holding=event.pressed and _grab_area().has_point(event.position)
			lever_start=event.position
			hold_seconds=0
			if not event.pressed:_return_lever()
			queue_redraw();accept_event();return
		if event.pressed and source_rect().has_point(event.position):
			# Keep the exact grab offset; grabbing the rim never snaps the disc center to the cursor.
			if not _can_grab(event.position):
				instructions.text=step_hint()
				return
			dragging=true; drag_offset=event.position-source_rect().get_center()
			drag_position=source_rect().get_center(); accept_event()
		elif not event.pressed and dragging:
			drag_position=(event.position-drag_offset).clamp(Vector2(28,324)+source_rect().size/2,Vector2(1063,850)-source_rect().size/2)
			dragging=false
			if target_rect().has_point(drag_position):
				dropped=true; complete_action()
			else:_return_object()
			queue_redraw(); accept_event()
	elif event is InputEventMouseMotion and holding and step==4:
		var angle:float=-1.1+(event.position-LEVER_PIVOT).angle()-(lever_start-LEVER_PIVOT).angle()
		lever_pull=clampf(inverse_lerp(-1.1,.18,angle)*150,0,150)
		if lever_pull<100: hold_seconds=0
		queue_redraw(); accept_event()
	elif event is InputEventMouseMotion and dragging:
		drag_position=(event.position-drag_offset).clamp(Vector2(28,324)+source_rect().size/2,Vector2(1063,850)-source_rect().size/2); queue_redraw(); accept_event()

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

func _cover_region(dimensions:Vector2i)->Rect2i:
	var edge:=mini(dimensions.x,dimensions.y)
	return Rect2i(Vector2i(roundi((dimensions.x-edge)*crop_slider.value),roundi((dimensions.y-edge)*crop_slider.value)),Vector2i(edge,edge))

func lever_knob()->Vector2:
	var amount:=clampf(lever_pull/150.0,0,1)
	if locked:amount=lerpf(amount,1.0,smoothstep(0,.2,progress))
	return LEVER_PIVOT+Vector2.from_angle(lerpf(-1.1,.18,amount))*150.0

func _return_lever()->void:
	if _return_motion:_return_motion.kill()
	returning=true
	_return_motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_return_motion.tween_property(self,"lever_pull",0.0,.18)
	_return_motion.tween_callback(func():returning=false;queue_redraw())
