extends SceneTree

const Restaurant = preload("res://modules/restaurant/restaurant.tscn")
const Appearance = preload("res://modules/restaurant/assets/cooking_appearance.gd")
var out := ""
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--qa-out="): out = argument.trim_prefix("--qa-out=")
	if out.is_empty(): quit(2); return
	run.call_deferred()

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures.append(label); printerr(label)

func image(name: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))

func pointer(canvas: Control, local: Vector2, kind: String) -> void:
	var point: Vector2 = canvas.get_global_transform_with_canvas()*local
	var event: InputEventMouse
	if kind == "move":
		event = InputEventMouseMotion.new()
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_RIGHT if kind=="cancel" else MOUSE_BUTTON_LEFT
		button.pressed = kind != "up"
		event = button
	event.position = point
	event.global_position = point
	root.push_input(event,true)
	await process_frame

func run() -> void:
	root.size = Vector2i(960,540) if "--english" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	root.content_scale_size = Vector2i(1600,900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var english := "--english" in OS.get_cmdline_user_args()
	var game = Restaurant.instantiate()
	game.configure({"food_truck":true,"locale":"en" if english else "zh","repository_path":"user://qa/dish-table.json","letters_path":"user://qa/dish-letters.json"})
	root.add_child(game)
	await create_timer(.35).timeout
	print("TABLE visible kitchen")
	var world: Node2D = game.world
	var food: Array[RigidBody2D] = []
	for id in ["carrot","mushroom"]:
		var definition: Dictionary=game._definition(id)
		verify(world.spawn_ingredient(definition),"take "+id)
		var item: RigidBody2D = world._held
		if not is_instance_valid(item): quit(1); return
		food.append(item)
		world.drop_into_pan()
		await create_timer(1.10).timeout
	verify(game.session.dish.size()==2,"both originals in the pan")
	for item in food:
		verify(world.pan.contains_food(item) and item.get_meta("enrolled",false),"food touches its real pan support")
		verify(Appearance.juice_amount(item.get_meta("definition"),world.reactions.ensure_state(item))<.05,"raw food has no cooked juice film")
	game.pan_closeup.enter()
	await create_timer(.26).timeout
	await image("raw-pan")
	game._change_heat("medium")
	var seconds := 0.0
	while seconds < 46.0 and not food.all(func(piece): return float(world.reactions.ensure_state(piece).cooked)>=.99):
		await create_timer(.5).timeout
		seconds += .5
	for item in food:
		var state: Dictionary = world.reactions.ensure_state(item)
		verify(state.cooked>=.99 and Appearance.juice_amount(item.get_meta("definition"),state)>.05,"cooked outline and juice state")
	await image("cooked-pan")
	game.pan_closeup.leave(true)
	game._change_heat("off")
	game._show_plating()
	var canvas: Control = game._plating_canvas
	await create_timer(.24).timeout
	game._plate_bodies(food)
	await image("dish-table")
	verify(canvas._ceramic_rect().size.x>704 and canvas._visuals.size()==food.size(),"large plate keeps both visible pieces")
	for tab: Button in game.modal_body.find_children("*","Button",true,false):
		if tab.is_visible_in_tree(): verify(tab.get_global_rect().end.y<900,"control is inside the stage: "+tab.text)
	var first: Dictionary = canvas._visuals[food[0].get_instance_id()]
	var pressed: Vector2 = first.art.position
	var original: Vector2 = food[0].position
	var edge: Vector2 = canvas.center()+Vector2(-.96,-.77)*canvas.radius()
	await pointer(canvas,pressed,"down")
	if canvas.selected!=food[0]:
		# A whole painted root can have transparent pixels at its origin.
		await pointer(canvas,pressed,"up")
		var region: PackedVector2Array = first.outline
		pressed = first.art.transform * ((region[0]+region[1]+region[2])/3.0)
		await pointer(canvas,pressed,"down")
	verify(canvas.dragging and canvas.selected==food[0],"take the visible piece")
	await pointer(canvas,edge,"move")
	verify(food[0].position.is_equal_approx(original),"preview has not moved the real body")
	await pointer(canvas,edge,"cancel")
	await pointer(canvas,edge,"up")
	verify(not canvas.dragging and food[0].position.is_equal_approx(original),"cancel keeps the body on the original spot")
	await pointer(canvas,pressed,"down")
	await pointer(canvas,edge,"move")
	await pointer(canvas,edge,"up")
	await create_timer(.25).timeout
	verify(food[0].freeze and not food[0].position.is_equal_approx(original),"release leaves a stable arrangement")
	for tip: Vector2 in first.outline:
		verify(((first.art.transform*tip-canvas.center())/canvas.radius()).length()<=.98,"cooked outline is inside the rim")
	if await game._photograph_plating():
		var photo := Image.new()
		verify(photo.load_png_from_buffer(Marshalls.base64_to_raw(game._photo))==OK and photo.get_size()==Vector2i(640,357),"same arrangement can be photographed")
		photo.save_png(out.path_join("dish-photo.png"))
	else: verify(false,"plating shutter completes")
	game.world.audio.stop_all()
	print("TABLE checks=",checks," failures=",failures)
	game.queue_free()
	await process_frame
	quit(int(not failures.is_empty()))
