extends "res://tests/five_day_playthrough.gd"
const Lookout = preload("res://tests/film_routes/lookout.gd")
const Photos = preload("res://tests/film_routes/camera.gd")

var capture: AudioEffectCapture
var measuring := false
var last_tick := 0
var max_gap := 0
var frames := 0
var audio_frames := 0
var audible_frames := 0
var silent_frames := 0
var max_silence := 0
var first_flash := 0
var active_camera: Control

func meter() -> void:
	if not measuring:
		return
	var now := Time.get_ticks_usec()
	max_gap = maxi(max_gap, now - last_tick)
	last_tick = now
	frames += 1
	if first_flash == 0 and active_camera._flash.modulate.a > 0.0:
		first_flash = now
	var available := capture.get_frames_available()
	audio_frames += available
	for sample in capture.get_buffer(available):
		if sample.length_squared() > 0.00000001:
			audible_frames += 1
			silent_frames = 0
		else:
			silent_frames += 1
			max_silence = maxi(max_silence, silent_frames)

func run() -> void:
	root.title = "Dear Somewhere - 4K capture performance"
	root.unfocusable = true
	root.content_scale_size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size = Vector2i(1600, 900)
	host = Host.new()
	host.allow_display_changes = false
	root.add_child(host)
	host.size = Vector2(1600, 900)
	var prefix := "user://qa/4k-capture/"
	host.core.save_path = prefix + "legacy.json"
	host.preferences.path = prefix + "prefs.json"
	host.preferences.values.language = "en" if "--english" in OS.get_cmdline_user_args() else "zh"
	var journey = host.campaign.journey
	journey.path = prefix + "campaign.json"
	host.core.new_game()
	journey.new_journey()
	journey.state.intro_seen = true
	journey.state.events.grandmother.done = true
	journey.state.events.grandmother.step = 4
	journey.state["briefings"] = {"1": true}
	journey.save()
	host._world("post_office")
	await wait_ready()
	if not await travel("lookout") or not await click("TelescopeLens") or not await Photos.wait_until(self, func(): return Photos.visible(self, "TelescopeObservation"), "lookout did not open", 18):
		quit(2)
		return
	var telescope: Control = node("TelescopeObservation")
	var evening:bool="--evening" in OS.get_cmdline_user_args()
	if evening:
		verify(host._recent_sky_print()==null,"no invented photograph before the shutter")
		await shot("sky-rest")
	var street: Control = host.stage
	var foot: Vector2 = host.walker.foot
	var rows := []
	var paths: Array[String] = []
	capture = AudioEffectCapture.new()
	capture.buffer_length = 50.0
	AudioServer.add_bus_effect(0, capture)
	process_frame.connect(meter)
	for target: String in Lookout.TARGETS:
		if not await Lookout.aim(self, target):
			quit(2)
			return
		if evening:
			var forward:=InputEventKey.new()
			forward.keycode=KEY_W
			forward.physical_keycode=KEY_W
			forward.pressed=true
			root.push_input(forward)
			var until:=Time.get_ticks_msec()+12000
			while telescope.station<73 and Time.get_ticks_msec()<until:await process_frame
			verify(telescope.streak_age>0.0 and telescope.travel_hint.modulate.a<.01,"clear view at speed "+target)
			verify(telescope.travel_bar.modulate.a<.01,"top bar clears with the lens "+target)
			await shot(target+"-pair")
			var up:=forward.duplicate() as InputEventKey
			up.pressed=false
			root.push_input(up)
		else:
			telescope.forward_held = true
			await settle(0.5)
			telescope.forward_held = false
		await settle(0.25)
		if evening:
			verify(telescope.travel_bar.modulate.a>.99,"camera and map return "+target)
			verify(telescope.travel_hint.modulate.a>.99 and telescope.mount_action.modulate.a>.99,"captions restored "+target)
		verify(telescope.station > 0.5, target + " can travel forward")
		if "--deep-survey" in OS.get_cmdline_user_args():
			telescope.station=184.0
			telescope.station_goal=telescope.station
			telescope._camera()
			await settle(.25)
		await key(KEY_C)
		var camera: Control = host.modal
		if not verify(is_instance_valid(camera) and camera.has_method("take_photo"), target + " field camera opens"):
			quit(2)
			return
		if target == "eta_carinae":
			camera.lab.select_recipe(3)
		await settle(0.28)
		var point: Vector2 = root.get_final_transform() * camera.shutter.get_global_rect().get_center()
		var held := InputEventMouseButton.new()
		held.position = point
		held.global_position = point
		held.button_index = MOUSE_BUTTON_LEFT
		held.pressed = true
		var hover := InputEventMouseMotion.new()
		hover.position = point
		hover.global_position = point
		root.push_input(hover, true)
		root.push_input(held, true)
		await process_frame
		held = held.duplicate()
		held.pressed = false
		capture.clear_buffer()
		last_tick = Time.get_ticks_usec()
		var start := last_tick
		max_gap = 0
		frames = 0
		audio_frames = 0
		audible_frames = 0
		silent_frames = 0
		max_silence = 0
		first_flash = 0
		active_camera = camera
		measuring = true
		root.push_input(held, true)
		verify(camera.capture_busy, target + " releases actual shutter")
		await camera.wait_for_pending_save()
		await process_frame
		measuring = false
		var elapsed := Time.get_ticks_usec() - start
		var path: String = camera.last_photo_path
		var metadata := Photos.Camera.photo_metadata(path)
		var exposed := Image.load_from_file(path)
		var original := Image.load_from_file(str(metadata.get("original", "")))
		verify(exposed != null and exposed.get_size() == Vector2i(3840, 2160), target + " 4K print")
		verify(original != null and original.get_size() == Vector2i(3840, 2160), target + " 4K original")
		verify(metadata.get("object", "") == target and is_equal_approx(float(metadata.get("station", -1)), telescope.station), target + " attribution and position")
		if exposed != null and original != null:
			var print_hash := FileAccess.get_sha256(path)
			var backup_hash := FileAccess.get_sha256(str(metadata.original))
			verify((print_hash != backup_hash) == (target == "eta_carinae"), target + " film print or exact neutral original")
		if evening:
			verify(host._last_sky_path==path and host._recent_sky_print()!=null,"preview follows the saved print "+target)
			verify(telescope.streak_age<0 and not telescope.snapshot_busy,"no optical trace left on capture "+target)
		paths.append(path)
		var row := {"target": target, "save_ms": elapsed / 1000.0, "max_frame_ms": max_gap / 1000.0, "flash_ms": (first_flash - start) / 1000.0 if first_flash > 0 else -1.0, "frames": frames, "audio_samples": audio_frames, "non_silent_samples": audible_frames, "max_silent_ms": 1000.0 * max_silence / AudioServer.get_mix_rate()}
		rows.append(row)
		print("CAPTURE_PROFILE ", JSON.stringify(row))
		if "--require-responsive" in OS.get_cmdline_user_args():
			verify(first_flash > start and first_flash - start < 200000, target + " immediate shutter flash")
			verify(max_gap < 200000, target + " no frame stall of 200 ms")
			verify(audible_frames > 0 and max_silence < AudioServer.get_mix_rate() * .15, target + " continuous Master signal during capture")
		if not await Photos.close_camera(self, false):
			quit(2)
			return
		verify(host.stage == street and node("TelescopeObservation") == telescope, target + " returns to the same telescope")
	if not await click("LeaveTelescope"):
		quit(2)
		return
	await wait_ready()
	verify(host.view == "world" and host.stage == street and host.walker.manual_enabled and host.walker.foot.distance_to(foot) < 1.0, "lookout restores movement at the original position")
	for path in paths:
		if not await Photos.reopen_from_bag(self, path) or not await click("BackToCamera") or not await click("CloseBag"):
			quit(2)
			return
	if evening:await visit_with_print()
	var report := {"locale": host.preferences.values.language, "checks": checks, "failures": errors, "shots": rows}
	FileAccess.open(evidence.path_join("receipt.json"), FileAccess.WRITE).store_string(JSON.stringify(report, "  "))
	print("TELESCOPE_4K_CAPTURE ", JSON.stringify(report))
	host.queue_free()
	await process_frame
	await process_frame
	quit(0 if errors.is_empty() else 1)

# Exercise the two real entries in the same isolated save. The journey to the
# street is not timed here. The capture above must supply the actual texture.
func visit_with_print()->void:
	var print_texture:Texture2D=host._recent_sky_print()
	if not verify(print_texture!=null and print_texture.get_width()<=768,"reuse the small print"):return
	var path:String=host._last_sky_path
	var before:=print_texture.get_image().get_data()
	var journey=host.campaign.journey
	if not verify(journey.save(),"save the journey after leaving the telescope"):return
	journey.state.closing_photos=[]
	if not verify(journey.load_journey() and not journey.recovered_backup and path.get_file() in journey.state.get("closing_photos",[]),"resume the actual save with the sky photograph"):return
	await host._restore_sky_print()
	print_texture=host._recent_sky_print()
	if not verify(print_texture!=null and host._last_sky_path==path and before==print_texture.get_image().get_data(),"restore the same print from the last 24 files"):return
	host.core.state.minute=780
	host.campaign.journey.state.minute=780
	host._shop_room("record_store")
	await wait_ready()
	await settle(.55)
	if not await click("ListenInShop"):return
	await settle(.5)
	var desk=host.modal
	if not verify(is_instance_valid(desk) and desk.name=="ShopListeningDesk","mounted shop"):return
	verify(desk.deck.sky_print==print_texture and desk.deck.lamp==0,"reflection waits for the needle")
	await shot("record-at-rest")
	await click_at(Vector2(488,484))
	await settle(1.45)
	verify(desk.player.playing and desk.deck.lamp>.99,"reflected sky on playing side")
	await shot("record-night")
	await key(KEY_SPACE)
	await settle(1.0)
	verify(desk.paused and desk.deck.motor==0 and desk.deck.lamp==0,"lift clears reflection")
	await key(KEY_ESCAPE)
	await wait_ready()
	host._post_office_room(1)
	await wait_ready()
	await settle(.55)
	if not await click("WindowWritingChair"):return
	await settle(.6)
	var work=host.modal.desk
	verify(work.session.sky_print==print_texture and work.folio.closed,"same photograph on the closed folio")
	var draft:String=JSON.stringify(work.draft())
	await shot("desk-night")
	await click_at((work.folio.position+Vector2(274,362))*1600/1440)
	await settle(.5)
	verify(not work.folio.closed and draft==JSON.stringify(work.draft()),"opens folio and never adds photo to mail")
	await shot("folio-open")
	await key(KEY_ESCAPE)
	await settle(.4)
	var previous=host.campaign.journey.state.closing_photos
	host.campaign.journey.state.closing_photos=[]
	verify(host._recent_sky_print()==null,"no preview on another journey")
	host.campaign.journey.state.closing_photos=previous
