extends "res://tests/truck_counter_service_input.gd"
## Requires a drawing-capable window. Arrival is staged on an isolated street.
## The book, text input, ink, save, exit and return all use viewport events.

func enter_book(day: int, place: String, minute: int, again: bool) -> Control:
	if not again:
		host.campaign.journey.state.day = day
		host.campaign.journey.state.minute = minute
		host.core.state.minute = minute
		host.core.state.location = host.campaign._district(place)
		host._world(place)
		await create_timer(.30).timeout
		host.walker.foot = Vector2(float(host._shop_fronts[place].x), 872)
		host._refresh_shop_fronts()
	await wait_for_chef()
	key(KEY_E)
	await settle()
	var view: Control = host.modal
	if not verify(is_instance_valid(view) and view.name == "FoodTruckKitchen", "enter from street"): return null
	var game = view.kitchen
	var flow = game.service
	if not await wait_stage(flow, "order"): return null
	await create_timer(.74).timeout
	if not await finish_line(view, "order") or not await wait_stage(flow, "ready"): return null
	var hook = flow.recipes
	if not verify(is_instance_valid(hook) and hook.is_visible_in_tree() and flow.start.is_visible_in_tree(), "recipe pad beside cooking action"): return null
	var at: Vector2 = hook.get_global_transform_with_canvas() * (hook.size * .5)
	turner_pointer(view, Vector2(230, 784), "hover")
	await create_timer(.2).timeout
	var resting: float = hook.curl
	turner_pointer(view, at, "hover")
	await create_timer(.22).timeout
	verify(hook.is_hovered() and hook.curl > resting + .35 and not game.modal.visible, "paper curls before pressing")
	if not again: await snap("hover")
	turner_pointer(view, at, "down")
	await create_timer(.17).timeout
	verify(hook.is_pressed() and hook.curl < .7 and not game.modal.visible, "pad depresses without early open")
	turner_pointer(view, at, "up")
	await create_timer(.24).timeout
	if not verify(game.modal.visible and game._modal_kind == "cookbook" and flow.phase == "ready", "release opens notebook without starting order"): return null
	var binding := game.modal_body.find_child("RecipeBinding", true, false) as TextureRect
	if not verify(is_instance_valid(binding) and binding.is_visible_in_tree() and binding.texture != null, "book has a visible binding on open and reentry"): return null
	var finish := binding.material as ShaderMaterial
	if not verify(finish != null and finish.shader != null and finish.get_shader_parameter("fibre") != null, "paper finish loads with the binding"): return null
	return view

func activate(view: Control, id: String) -> bool:
	var button := view.kitchen.modal_body.find_child(id, true, false) as Button
	if not verify(is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled, "active " + id): return false
	await click(button, view)
	await create_timer(.19).timeout
	return true

func write_title(view: Control, words: String) -> bool:
	var field: LineEdit = view.kitchen._title_input
	await click(field, view)
	if not verify(field.has_focus(), "title receives mouse focus"): return false
	for character in words:
		for pressed: bool in [true, false]:
			var event := InputEventKey.new()
			event.pressed = pressed
			event.keycode = character.to_upper().unicode_at(0)
			event.unicode = character.unicode_at(0) if pressed else 0
			root.push_input(event, true)
		await process_frame
	return verify(field.text == words, "title typed through viewport: " + field.text)

func leave_book(view: Control) -> bool:
	var game = view.kitchen
	key(KEY_ESCAPE)
	await create_timer(.23).timeout
	if not verify(not game.modal.visible and game.service.phase == "ready" and game.service.start.is_visible_in_tree(), "back to the same counter"): return false
	await click(view.get_node("CloseCooking"))
	await create_timer(.28).timeout
	if not await activate(view, "EndShift"): return false
	if not verify(game._modal_kind == "result", "tally on exit"): return false
	await click(view.get_node("CloseCooking"))
	await settle()
	return verify(host.view == "world" and not is_instance_valid(host.modal) and host.walker.manual_enabled, "back on street")

func visit(day: int, place: String, minute: int) -> void:
	tag = "%d-recipe" % day
	var view := await enter_book(day, place, minute, false)
	if not is_instance_valid(view): return
	var game = view.kitchen
	var previous: int = game.repository.load_recipes().size()
	var guest := str(game.session.current_customer.id)
	var title := ("Tomato " if lang == "en" else "番茄 ") + str(day)
	if not await activate(view, "NewRecipe"): return
	if not verify(game._modal_kind == "recipe_editor", "open fresh page"): return
	var canvas = game._recipe_canvas
	if not verify(is_instance_valid(canvas) and canvas.strokes.is_empty(), "fresh ink layer"): return
	if not await write_title(view, title): return
	var transform: Transform2D = canvas.get_global_transform_with_canvas()
	verify((transform * (canvas.size * .5)).distance_to(Vector2(800, 418)) < 8.0, "canvas at center of worktop")
	if not await activate(view, "RecipeInk1") or not await activate(view, "Brush2"): return
	await swipe(view, [transform * Vector2(349, 188), transform * Vector2(298, 285),
		transform * Vector2(379, 374), transform * Vector2(531, 372),
		transform * Vector2(602, 270), transform * Vector2(532, 171), transform * Vector2(349, 188)])
	if not await activate(view, "RecipeInk2") or not await activate(view, "Brush0"): return
	await swipe(view, [transform * Vector2(386, 139), transform * Vector2(449, 180),
		transform * Vector2(470, 106), transform * Vector2(472, 178), transform * Vector2(535, 135)])
	if not verify(canvas.strokes.size() == 2 and canvas.strokes[0].brush == "marker" and canvas.strokes[1].brush == "ink" and canvas.strokes[0].color != canvas.strokes[1].color, "two different strokes"): return
	if not await activate(view, "UndoInk"): return
	verify(canvas.strokes.size() == 1, "undo one stroke")
	if not await activate(view, "RedoInk"): return
	verify(canvas.strokes.size() == 2, "redo one stroke")
	var original: Array = canvas.strokes.duplicate(true)
	await snap("drawing")
	if not await activate(view, "FileRecipe"): return
	if not verify(game._modal_kind == "cookbook" and game.repository.load_recipes().size() == previous + 1, "one saved page"): return
	var saved_id := str(game._recipe_selected.get("id", ""))
	verify(not saved_id.is_empty() and game._recipe_selected.title == title, "saved page is selected")
	await snap("mine")
	if not await activate(view, "OtherRecipes"): return
	var imports := game.modal_body.find_child("ImportRecipe", true, false) as Button
	verify(is_instance_valid(imports) and imports.is_visible_in_tree() and game.modal_body.find_child("ExportRecipe", true, false) == null, "separate incoming shelf")
	await snap("friends")
	if not await activate(view, "MyRecipes"): return
	verify(str(game.session.current_customer.id) == guest, "guest unchanged while drawing")
	if not await leave_book(view): return
	view = await enter_book(day, place, minute, true)
	if not is_instance_valid(view): return
	game = view.kitchen
	if not verify(game.repository.load_recipes().size() == previous + 1 and game._recipe_selected.get("id", "") == saved_id, "fresh kitchen reads same page from disk"): return
	if not await activate(view, "DrawRecipe"): return
	var restored = game._recipe_canvas
	if not verify(game._title_input.text == title and restored.strokes.size() == 2, "title and strokes restored"): return
	for i in 2:
		verify(restored.strokes[i].brush == original[i].brush and restored.strokes[i].color == original[i].color and restored.strokes[i].points.size() == original[i].points.size(), "stroke %d brush, color and size" % i)
		for j in mini(original[i].points.size(), restored.strokes[i].points.size()):
			var old: Array = original[i].points[j]
			var fresh: Array = restored.strokes[i].points[j]
			verify(Vector2(old[0], old[1]).is_equal_approx(Vector2(fresh[0], fresh[1])), "stroke %d point %d" % [i, j])
	await snap("reloaded")
	if not await activate(view, "BackToBook"): return
	verify(game._modal_kind == "cookbook" and game.repository.load_recipes().size() == previous + 1, "return without duplicate")
	await leave_book(view)
