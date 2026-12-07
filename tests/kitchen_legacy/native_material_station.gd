extends SceneTree
## A normal live restaurant. Only observe real input/state and record its bus.
var game
var folder := ""
var recording := AudioEffectRecord.new()
var started_ms := 0
var closing := false
var capturing := false
var capture_index := 0
var observer: Node
class Observer extends Node:
	var station
	var elapsed := 0.0
	func _process(dt: float) -> void:
		elapsed += dt
		if elapsed >= 0.25:
			elapsed = 0.0
			station.sample_state()
	func _input(event: InputEvent) -> void:
		if event is InputEventMouseButton or event is InputEventKey:
			var detail := {"kind":"input", "event":event.as_text(), "pressed":event.pressed}
			if event is InputEventMouseButton: detail["position"] = [event.position.x,event.position.y]
			if event is InputEventKey:
				detail["logical"] = event.keycode
				detail["physical"] = event.physical_keycode
			station.log_event(detail)
			if (event is InputEventMouseButton and not event.pressed) or (event is InputEventKey and event.pressed): station.capture_frame.call_deferred()
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): folder = arg.trim_prefix("--qa-out=")
	auto_accept_quit = false
	root.close_requested.connect(finish)
	root.title = "Dear Somewhere — Kitchen material native check"
	root.size = Vector2i(1280,757)
	call_deferred("run")
func run() -> void:
	if folder.is_empty(): quit(1); return
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"Kitchen material check")
	AudioServer.set_bus_send(bus,"Master")
	recording.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(bus,recording)
	started_ms = Time.get_ticks_msec()
	recording.set_recording_active(true)
	game = preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true,"locale":"en" if "--english" in OS.get_cmdline_user_args() else "zh", "audio_bus":"Kitchen material check","repository_path":"user://native_kitchen/book.json","letters_path":"user://native_kitchen/letters.json","shift_seconds":3600.0})
	root.add_child(game)
	root.title = "Dear Somewhere — Kitchen material native check"
	root.show()
	game.exit_requested.connect(finish)
	observer = Observer.new()
	observer.station = self
	root.add_child(observer)
	log_event({"kind":"start","pack":ProjectSettings.globalize_path("res://"),"fixture":"native_material_station","simulation":"unmodified player controls","audio":"actual restaurant bus; not operating-system loopback or subjective hearing"})
func log_event(value: Dictionary) -> void:
	value["ms"] = Time.get_ticks_msec()-started_ms
	var path := folder.path_join("native-events.jsonl")
	var file := FileAccess.open(path,FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file == null: return
	file.seek_end()
	file.store_line(JSON.stringify(value))
	file.close()
func sample_state() -> void:
	if not is_instance_valid(game) or game.world == null: return
	var world = game.world
	var pan = world.pan
	log_event({"kind":"controls","pan_active":pan.active,"pan_placing":pan.placing,"knife_held":world._knife_held,"knife_position":[world._knife_visual.position.x,world._knife_visual.position.y],"squeezing":world._squeezing,"bottle_left_ml":world._held.get_meta("remaining_ml",-1.0) if is_instance_valid(world._held) else -1.0})
	log_event({"kind":"state","mode":game._modal_kind if game.modal.visible else "live","room":game.truck_room.visible,"water_ml":pan.water_ml,"water_c":pan.water_heat,"metal_c":world.reactions.pan_c,"air":pan.tap_aeration,"oil_ml":pan.medium.oil_ml,"pigments":pan.medium.pigments,"pan_offset":[pan.offset.x,pan.offset.y],"tap":pan.faucet_amount,"heating":world.cooking,"held":str(world._held.get_meta("id")) if is_instance_valid(world._held) else "","food_count":world._foods.get_child_count(),"effects":world.audio._last_effect,"loops":world.audio.loop_banks,"broth_ml":game.session.presentation.get("broth_ml",0.0),"grease_kg":world.sponge.absorbed_spill_kg,"cloth_kg":world.cloth.absorbed_kg})
func capture_frame() -> void:
	if capturing or closing: return
	capturing = true
	await create_timer(0.15).timeout
	if not closing:
		await RenderingServer.frame_post_draw
		capture_index += 1
		var path := folder.path_join("native-frame-%03d.png" % capture_index)
		var error := root.get_texture().get_image().save_png(path)
		log_event({"kind":"engine_frame","path":path,"saved":error==OK,"note":"engine frame after real input; native visibility checked separately with CUA"})
	capturing = false
func finish() -> void:
	if closing: return
	closing = true
	recording.set_recording_active(false)
	await create_timer(0.15).timeout
	var wav := recording.get_recording()
	if wav != null:
		wav.save_to_wav(folder.path_join("native-kitchen-mix.wav"))
		log_event({"kind":"audio_saved","length":wav.get_length(),"format":wav.format,"rate":wav.mix_rate,"stereo":wav.stereo})
	if is_instance_valid(game): game.queue_free()
	if is_instance_valid(observer): observer.queue_free()
	await process_frame
	await process_frame
	print("NATIVE_KITCHEN_FINISHED ",folder)
	quit()
