extends SceneTree
const Words = preload("res://modules/restaurant/ui/local_words.gd")
var game
var checks := 0
var failures: Array[String] = []
var english := false
var cjk := RegEx.new()
func _initialize() -> void:
	cjk.compile("[\\x{3400}-\\x{9fff}]")
	english = "--english" in OS.get_cmdline_user_args()
	call_deferred("run")
func run() -> void:
	check(Words.english("从锅里盛出 100 ml 汤；碗中共 250 ml。") == "Served 100 ml of broth; 250 ml in the bowl.", "live broth amounts are translated without dropping quantities")
	check(Words.english("周晓六 来了，聊聊再决定今晚的主题推荐。").begins_with("Zhou Xiaoliu is here."), "formatted guest notice localizes the actual resident name")
	check(Words.english("餐后 62，变化 +8") == "After: 62, change +8", "signed numerical feedback keeps its meaning")
	check(Words.english("我自己写的菜名") == "我自己写的菜名", "unknown player-authored text is preserved")
	game = preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true,"locale":"en" if english else "zh","repository_path":"user://kitchen_locale/book.json","letters_path":"user://kitchen_locale/letters.json"})
	root.add_child(game)
	await process_frame
	var originals: Array = JSON.parse_string(FileAccess.get_file_as_string("res://modules/restaurant/data/customers.json"))
	var by_id := {}
	for original: Dictionary in originals: by_id[str(original.id)]=original
	for i in game.session.customers.size():
		var guest: Dictionary = game.session.customers[i]
		for field: String in ["name","quote","today_story","past_story","habit","role","leave_quote","schedule"]:
			if not guest.has(field): continue
			if english: check(cjk.search(str(guest[field])) == null, "English guest %s / %s" % [guest.id,field])
			else:
				var original: Variant = "cici" if guest.id=="wu_wu" and field=="name" else by_id[str(guest.id)][field]
				check(guest[field] == original, "Chinese guest %s / %s stays original" % [guest.id,field])
	for method: String in ["_show_intro","_show_help","_show_plating","_show_pantry","_show_cookbook","_show_letters","_show_poster"]:
		game.call(method)
		await process_frame
		if english: scan(game.modal,method)
		else: check(game.modal.visible, "Chinese page opens: " + method)
	game._close_modal()
	game._start_shift()
	await process_frame
	game._update_hud()
	if english:
		scan(game.hud,"live HUD")
		scan(game.truck_room,"truck and guest note")
		for station: String in game.world._hints:
			game._focus(str(game.world._titles.get(station,"")),game.world._hints[station])
			check(cjk.search(game.hint_label.text)==null,"world hover hint: "+station+" / "+game.hint_label.text)
		for definition in game.session.ingredients:
			game._focus(str(definition.name),game.world.ingredient_operation_hint(definition))
			check(cjk.search(game.hint_label.text)==null,"actual ingredient hint: "+str(definition.id))
	game.queue_free()
	await process_frame
	await process_frame
	for failure in failures: push_error(failure)
	print("%s: kitchen locale %s, %d checks" % ["PASS" if failures.is_empty() else "FAIL", "en" if english else "zh", checks])
	quit(0 if failures.is_empty() else 1)
func scan(node: Node, route: String) -> void:
	if node is CanvasItem and not node.is_visible_in_tree(): return
	if node is Label or node is Button or node is RichTextLabel:
		var words: String = node.text
		check(cjk.search(words) == null, "%s / %s: %s" % [route,node.name,words])
	if node is LineEdit or node is TextEdit:
		check(cjk.search(node.placeholder_text) == null, route + " placeholder: " + node.placeholder_text)
	for child in node.get_children(): scan(child,route)
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures.append(message)
