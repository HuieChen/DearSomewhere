extends "res://tests/kitchen_legacy/native_material_station.gd"
## The actual game host, kitchen invitation and campaign viewport. Observe only;
## every cooking, serving, saving and leaving action uses normal player controls.
var host

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): folder = arg.trim_prefix("--qa-out=")
	if folder.is_empty() or not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
		quit(2)
		return
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1600,900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.tree_exiting.connect(save_capture)
	call_deferred("run")

func run() -> void:
	AudioServer.add_bus_effect(0,recording)
	recording.format = AudioStreamWAV.FORMAT_16_BITS
	started_ms = Time.get_ticks_msec()
	recording.set_recording_active(true)
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	host = scene.instantiate()
	host.allow_display_changes = false
	root.add_child(host)
	current_scene = host
	host.size = Vector2(1600,900)
	host.preferences.values.language = "en" if "--english" in OS.get_cmdline_user_args() else "zh"
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen = true
	host.campaign.journey.state.minute = 780
	host.core.state.minute = 780
	host.core.state.location = "food_truck"
	host._world("food_truck")
	await create_timer(.4).timeout
	root.title = "Dear Somewhere — Full kitchen native check"
	observer = Observer.new()
	observer.station = self
	root.add_child(observer)
	host._chef_conversation(0)
	log_event({"kind":"start","fixture":"native_campaign_kitchen","source":OS.get_environment("KITCHEN_SOURCE_SHA"),"setup":"isolated noon food-truck save; production title scene and ordinary chef invitation","audio":"actual engine Master mix including game music and SFX; not OS loopback or subjective listening"})
	if "--probe-smoke" in OS.get_cmdline_user_args():
		await create_timer(.5).timeout
		sample_state()
		print("SMOKE_ONLY production host and chef invitation loaded; no native cooking claimed")
		host._close_window_after_save()

func sample_state() -> void:
	if not is_instance_valid(host): return
	var mounted: bool = is_instance_valid(host.modal) and host.modal.name=="FoodTruckKitchen"
	log_event({"kind":"host","location":host.core.state.location,"mode":host.modal.name if is_instance_valid(host.modal) else "street","kitchen":mounted})
	if not mounted:
		game = null
		return
	game = host.modal.kitchen
	super.sample_state()
	var spills := 0.0
	for body in game.world._foods.get_children():
		if body.get_meta("overflow",false): spills += float(body.get_meta("volume_ml",0))
	log_event({"kind":"meal","phase":game.session.phase,"served":game.session.served,"recipes":game.repository._recipes.size(),"photo_bytes":game._photo.length(),"photo_is_plating":game._photo_is_plating,"lid_covered":game.world.lid.covered,"steam":game.world.lid.steam_ml,"spills_ml":spills,"counter_framebuffer":str(host.modal.viewport.size),"pan_recovering":game.world.pan.recovering})

func save_capture() -> void:
	if closing: return
	closing = true
	recording.set_recording_active(false)
	var wav := recording.get_recording()
	if wav != null:
		var error := wav.save_to_wav(folder.path_join("native-kitchen-mix.wav"))
		log_event({"kind":"audio_saved","error":error,"length":wav.get_length(),"format":wav.format,"rate":wav.mix_rate,"stereo":wav.stereo})
	print("NATIVE_CAMPAIGN_KITCHEN_FINISHED ",folder)
