extends SceneTree
var game
var paper
var checks:=0
var failures:Array[String]=[]
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
	checks+=1
	if not ok:failures.append(message)
func pointer(point:Vector2,action:String):
	var pixels:Vector2=root.get_final_transform()*paper.get_global_transform_with_canvas()*point
	var event:InputEventMouse
	if action=="move":
		event=InputEventMouseMotion.new()
		event.button_mask=MOUSE_BUTTON_MASK_LEFT
	else:
		event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=action=="down"
	event.position=pixels;event.global_position=pixels
	Input.parse_input_event(event)
	await process_frame;await process_frame
func run():
	root.size=Vector2i(1280,757);root.content_scale_size=Vector2i(1600,946)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	game=preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true,"locale":"en","repository_path":"user://qa/handle/book.json"})
	root.add_child(game);await process_frame
	game._show_recipe_editor()
	paper=game._recipe_canvas
	var image:=Image.create(64,32,false,Image.FORMAT_RGBA8);image.fill(Color("eadbbd"))
	paper.add_photo(ImageTexture.create_from_image(image))
	await process_frame;await process_frame
	var handle:Vector2=paper.transform_handles().scale
	var initial:float=paper.stickers[0].scale
	await pointer(handle,"down")
	check(paper._transform_mode=="scale","the visible photo corner starts scaling through actual viewport input")
	await pointer(handle+Vector2(85,45),"move")
	await pointer(handle+Vector2(95,50),"up")
	check(paper.selected_index==0 and float(paper.stickers[0].scale)>initial,"the selected photo grows after the handle drag")
	check(paper._transform_mode.is_empty(),"release ends the same transform")
	paper.undo();await process_frame
	check(is_equal_approx(float(paper.stickers[0].scale),initial),"one Undo restores the original photo size")
	for message in failures:printerr(message)
	print("RECIPE_HANDLE_INPUT ",checks," ",failures)
	await preload("res://tests/kitchen_legacy/kitchen_test_teardown.gd").close(game,self)
	quit.call_deferred(0 if failures.is_empty() else 1)
