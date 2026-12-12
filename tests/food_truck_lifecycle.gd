extends SceneTree

var window: Control
var checks := 0
var errors: Array[String] = []
var visits := 8

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--final-save=user://qa/truck-lifecycle.json"):
		quit(2)
		return
	var patch := OS.get_environment("SHOP_QA_PATCH")
	if not patch.is_empty() and not ProjectSettings.load_resource_pack(patch,true):
		quit(3)
		return
	for arg in args:
		if arg.begins_with("--visits="): visits = maxi(1, int(arg.trim_prefix("--visits=")))
	verify_visits.call_deferred()

func verify_visits() -> void:
	root.content_scale_size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size = Vector2i(1280, 720)
	root.grab_focus()
	window = load("res://scripts/rebuild/final_playable.gd").new()
	window.allow_display_changes = false
	root.add_child(window)
	window.core.new_game()
	window.campaign.journey.new_journey()
	window.campaign.journey.state.intro_seen = true
	window.campaign.journey.state.minute = 780
	window.core.state.minute = 780
	window.core.state.location = "food_truck"
	window._world("food_truck")
	await create_timer(.55).timeout
	window._begin_shop_escort("food_truck")
	await create_timer(1.45).timeout
	check(window._shop_invited("food_truck"), "the chef has opened the truck for the route")
	var street: Control = window.stage
	var road: Control = window._street_road
	var initial_rate := Engine.physics_ticks_per_second
	var initial_steps := Engine.max_physics_steps_per_frame
	var initial_mode := street.process_mode
	var initial_visible := street.visible
	var stable_nodes := -1
	var successful_shifts := 0
	var folder := ""
	for visit in visits:
		window.walker.foot = Vector2(window._shop_fronts.food_truck.x, 872)
		window._refresh_shop_fronts()
		for down: bool in [true, false]:
			var key := InputEventKey.new()
			key.physical_keycode = KEY_E
			key.pressed = down
			Input.parse_input_event(key)
			await process_frame
		# Wait for both the cold script request and the live GPU doorway.
		var deadline := Time.get_ticks_msec() + 8000
		while (window.busy or window.has_node("SceneTransition")) and Time.get_ticks_msec() < deadline:
			await process_frame
		var adapter: Control = window.modal
		var entered := is_instance_valid(adapter) and adapter.name == "FoodTruckKitchen" and not window.has_node("SceneTransition")
		check(entered, "visit %d enters through the production host" % (visit + 1))
		if not entered: break
		folder = adapter.storage_folder
		var indoor_weather: float = road.weather_time
		var minute: int = window.core.state.minute
		var game: Node = adapter.kitchen
		game._start_shift()
		game._take_ingredient(game._definition("carrot" if visit % 2 == 0 else "potato"))
		game.world.drop_into_pan()
		await create_timer(.15).timeout
		check(not street.visible and not road.can_process() and is_equal_approx(road.weather_time, indoor_weather), "covered street stays still during visit %d" % (visit + 1))
		check(game.world.get_world_2d() != road.get_world_2d() and Engine.physics_ticks_per_second == 120, "independent kitchen space reaches its expected tick rate")
		check(window.core.state.minute == minute, "optional cooking leaves the outdoor clock in place")
		game._request_exit()
		await create_timer(.57).timeout
		check(not is_instance_valid(window.modal) and window._street_road == road, "leaving restores the same street")
		if is_instance_valid(window.modal): break
		successful_shifts += 1
		check(street.visible == initial_visible and street.process_mode == initial_mode and road.weather_time > indoor_weather, "street renderer and weather resume")
		check(Engine.physics_ticks_per_second == initial_rate and Engine.max_physics_steps_per_frame == initial_steps, "original outdoor physics budget is restored")
		var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if visit == 1: stable_nodes = nodes
		if visit > 1: check(nodes <= stable_nodes + 4, "kitchen nodes do not accumulate after visit %d" % (visit + 1))
		print("TRUCK_VISIT ", visit + 1, " nodes=", nodes, " orphan_nodes=", int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder + "/shifts.json")) if not folder.is_empty() else null
	check(saved is Dictionary and saved.size() == successful_shifts and successful_shifts == visits, "each visit writes exactly one receipt")
	window.queue_free()
	await process_frame
	print("TRUCK_LIFECYCLE ", checks, " checks, ", errors)
	quit(0 if errors.is_empty() else 1)

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition: errors.append(label)
