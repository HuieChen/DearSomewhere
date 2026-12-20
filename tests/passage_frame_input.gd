extends SceneTree
## A location click dismisses its map in input, before process_frame.
## The frozen doorway must sample the newly exposed scene.
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func check(ok:bool,where:String) -> void:
	if not ok: failures.append(where)

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		print("Requires a rendered viewport")
		quit(2)
		return
	var passage: Script = load("res://scripts/ui/scene_passage.gd")
	root.size=Vector2i(960,540)
	root.content_scale_size=Vector2i(1600,900)
	var room:=ColorRect.new()
	room.size=Vector2(1600,900)
	root.add_child(room)
	var page:=ColorRect.new()
	page.size=room.size
	page.color=Color("c85340")
	root.add_child(page)
	for door in 3:
		page.show()
		room.color=Color("4a7851")
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().get_pixel(80,80).r>.65,"visible map")
		await physics_frame
		page.hide()
		var fade:Control=passage.new()
		fade.size=room.size
		fade.set_loading_enabled(false)
		root.add_child(fade)
		await fade.cover(false)
		room.color=Color("36558d")
		await RenderingServer.frame_post_draw
		var first:=root.get_texture().get_image().get_pixel(80,80)
		print("CAPTURE ",door," ",first)
		check(first.g>first.r and first.g>first.b,"no stale map at door "+str(door))
		await fade.uncover(false,0.0,.12)
		check(fade.get_node("PreviousScene").texture==null,"retire old room")
		fade.queue_free()
		await RenderingServer.frame_post_draw
		var inside:=root.get_texture().get_image().get_pixel(80,80)
		check(inside.b>inside.r and inside.b>inside.g,"arrive")
	print("PASSAGE_RESULT ",failures)
	quit(0 if failures.is_empty() else 1)
