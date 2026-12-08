extends SceneTree
const Words=preload("res://modules/restaurant/ui/local_words.gd")
const Sheet=preload("res://modules/restaurant/ui/recipe_sheet.gd")
var checks:=0
var failures:Array[String]=[]
var han:=RegEx.new()
var game
var out:=""
func _initialize():
	han.compile("[\\x{3400}-\\x{9fff}]")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	run.call_deferred()
func check(ok:bool,message:String):
	checks+=1
	if not ok:failures.append(message)
func english(value:String,where:String):check(han.search(value)==null,where+": "+value)
func inspect(node:Node,mode:String):
	if node is Control and node.is_visible_in_tree():
		if node is Label or node is Button:english(node.text,mode+" "+str(node.name))
		if node is LineEdit or node is TextEdit:english(node.placeholder_text,mode+" placeholder "+str(node.name))
		if node is Button and not node.text.is_empty() and node.get_parent() is HBoxContainer:
			var text_width:float=node.get_theme_font("font").get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,node.get_theme_font_size("font_size")).x
			var style:StyleBox=node.get_theme_stylebox("normal")
			check(text_width<=node.size.x-style.get_content_margin(SIDE_LEFT)-style.get_content_margin(SIDE_RIGHT)+1,mode+" clipped button "+node.text)
	for child in node.get_children():inspect(child,mode)
func settled(mode:String):
	await process_frame;await process_frame
	inspect(game.modal,mode)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out+"/"+mode+".png")
func run():
	root.content_scale_size=Vector2i(1600,946)
	game=preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true,"locale":"en","repository_path":"user://recipe_locale/book.json"})
	root.add_child(game);await process_frame
	for width in [1280,1920,2560]:
		root.size=Vector2i(width,roundi(width*946.0/1600.0))
		game._show_recipe_editor()
		await settled("editor-"+str(width))
		game._show_cookbook()
		await settled("book-"+str(width))
		game._view_recipe(preload("res://modules/restaurant/domain/recipe_method.gd").starter("en"))
		await settled("reading-"+str(width))
		var owned:Dictionary={"id":"layout_owned","title":"My recipe","author":"Anne","notes":"My own notes.","dish":{"ingredients":[{"id":"carrot","cut":true,"heat":6.0,"mass_kg":.125}]},"poster":{"version":1,"caption":"","strokes":[],"stickers":[]}}
		game._view_recipe(owned)
		await settled("owned-reading-"+str(width))
		game._show_recipe_editor(owned)
		await settled("edit-owned-"+str(width))
		game._show_recipe_editor({},true)
		await settled("illustrated-"+str(width))
		for field in game._recipe_canvas._recipe_sheet_layer.fields:english(field.text,"new English example instructions")
	for sample in ["切好了。拿起其中一片，就能把这一份一起下锅。","切成小块了。拿起其中一片，就能把这一份一起下锅。","加入了carrot。"]:
		english(Words.english(sample),"native observed notice")
	var example:Dictionary=preload("res://modules/restaurant/domain/recipe_method.gd").starter("en")
	english(example.title,"English starter title")
	english(example.author,"English starter author")
	english(example.notes,"English starter notes")
	var generated:Dictionary=Sheet.from_dish(example.dish,game.session.ingredients,"en")
	for text in generated.steps:english(text,"generated recipe step")
	for step in preload("res://modules/restaurant/domain/recipe_method.gd").steps(example,game.session.ingredients):
		english(Words.english(str(step.title)),"reference step title")
		english(Words.english(str(step.detail)),"reference step detail")
	var measured:Dictionary={"dish":{"water_ml":250.0,"ingredients":[{"id":"carrot","cut":true,"heat":6.0,"mass_kg":.125},{"id":"olive_oil","volume_ml":8.0},{"id":"ketchup","garnish":true,"volume_ml":5.0}]}}
	var measured_steps:Array=preload("res://modules/restaurant/domain/recipe_method.gd").steps(measured,game.session.ingredients,"en")
	var amounts:=0
	for step in measured_steps:
		english(step.title,"measured recipe title")
		english(step.detail,"measured recipe detail")
		if step.detail.contains("125 g") or step.detail.contains("8 ml"):amounts+=1
	check(amounts==2,"localizing a measured recipe retains its grams and millilitres")
	game._start_recipe_guide(example)
	game._update_recipe_guide()
	english(game._guide_text.text,"live recipe guidance")
	var page=preload("res://modules/restaurant/ui/recipe_page.gd").new()
	root.add_child(page)
	var notes:="自己写的话 stay exactly as entered."
	page.setup({"title":"My own title","notes":notes,"author":"Anne"},"en")
	check(page._title_label.text=="My own title" and page._notes_label.text==notes,"player words stay byte-for-byte in the English paper view")
	page.setup({"title":"Blank notes","author":"Anne"},"en")
	check(page._notes_label.text.is_empty(),"blank player notes do not acquire generated prose")
	for system_word in ["厨房手记","主厨","这一页还没有照片"]:english(page._word(system_word),"drawn system words")
	var private_record:Dictionary={"title":"厨房手记","author":"Anne","notes":"厨房手记","dish":{"ingredients":[{"id":"carrot","heat":6.0}]}}
	check(game.repository.save_recipe(private_record),"a player's recipe is saved through the real repository")
	game._show_cookbook();await process_frame;await process_frame
	var kept_title:=false
	for button in game.modal.find_children("*","Button",true,false):
		if button.text.begins_with("厨房手记\n"):kept_title=true
	check(kept_title,"the English contents page preserves a player's Chinese recipe title")
	game._view_recipe(private_record);await process_frame
	check(game.modal_body.get_child(0).get_child(0).text=="厨房手记","the open-page title remains the player's exact title")
	var kept_notes:=false
	for label in game.modal.find_children("*","Label",true,false):
		if label.text=="厨房手记":kept_notes=true
	check(kept_notes,"the open-page reading column preserves the player's own notes")
	# This fixture owns a standalone kitchen rather than the campaign adapter.
	# Retire its final paper voice through the same API before immediate quit.
	game.process_mode=Node.PROCESS_MODE_DISABLED
	game.world.audio.shutdown()
	var retirement_deadline:=Time.get_ticks_msec()+1000
	while game.world.audio.has_pending_playbacks() and Time.get_ticks_msec()<retirement_deadline:await process_frame
	page.queue_free();game.queue_free();await process_frame;await process_frame
	for message in failures:printerr(message)
	print("RECIPE_LOCALE_LAYOUT ",checks," ",failures)
	quit.call_deferred(0 if failures.is_empty() else 1)
