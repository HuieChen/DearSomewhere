extends SceneTree

const ROOT_UI := "res://scripts/ui/"
var failures: Array[String] = []
var checks := 0
var viewport := SubViewport.new()
var fixture := Control.new()
var paper: TextureRect
var folder := ""

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func panel(position: Vector2, bounds: Vector2, tint: Color) -> ColorRect:
	var layer := ColorRect.new()
	layer.position = position
	layer.size = bounds
	layer.color = tint
	viewport.add_child(layer)
	return layer

func screenshot() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return viewport.get_texture().get_image()

func ink(pixel: Color) -> float:
	return pixel.r - pixel.b

func run() -> void:
	folder = OS.get_environment("DEAR_ART_QA_DIR")
	viewport.size = Vector2i(320, 180)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	panel(Vector2.ZERO, Vector2(320, 180), Color("274674"))
	viewport.add_child(fixture)
	var swatch := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	swatch.fill(Color("da6832"))
	paper = TextureRect.new()
	paper.texture = ImageTexture.create_from_image(swatch)
	paper.position = Vector2(48, 50)
	paper.size = Vector2(64, 64)
	fixture.add_child(paper)
	var faded: Dictionary = {}
	for shader: String in ["backpack_feathers", "pdf_white_matte", "pdf_color_matte", "pdf_tape_matte", "settings_water", "lemon_white_matte", "lemon_companion_water"]:
		var material := ShaderMaterial.new()
		material.shader = load(ROOT_UI + shader + ".gdshader")
		paper.material = material
		var levels: Array[float] = []
		for opacity: float in [0.0, 0.5, 1.0]:
			fixture.modulate.a = opacity
			var frame := await screenshot()
			levels.append(ink(frame.get_pixel(78, 82)))
		faded[shader] = levels
		check(levels[2] - levels[0] > 0.12, shader + " disappears into the desk")
		check(absf((levels[0] + levels[2]) * 0.5 - levels[1]) < 0.035, shader + " follows parent opacity once")
	fixture.visible = false
	panel(Vector2(168, 0), Vector2(7, 180), Color("f6b041"))
	var lens := panel(Vector2(105, 35), Vector2(110, 110), Color.WHITE)
	lens.pivot_offset = lens.size * 0.5
	var material := ShaderMaterial.new()
	material.shader = load(ROOT_UI + "inspection_loupe.gdshader")
	lens.material = material
	for angle: float in [0.0, 0.48, PI * 0.5]:
		lens.rotation = angle
		var frame := await screenshot()
		check(ink(frame.get_pixel(182, 90)) > 0.3, "magnifies stripe at angle " + str(angle))
		check(ink(frame.get_pixel(171, 90)) < 0.0, "no duplicate original stripe at " + str(angle))
		if angle == 0.0:
			# The desk is solid gold here; inside the lens the same area is blue.
			var mixed := 0
			for y in range(34, 41):
				for x in range(169, 175):
					var red := frame.get_pixel(x, y).r
					if red > 0.21 and red < 0.89:
						mixed += 1
			check(mixed > 0, "aperture blends across its one-pixel rim")
	lens.modulate.a = 0.0
	var hidden := await screenshot()
	check(ink(hidden.get_pixel(171, 90)) > 0.3 and ink(hidden.get_pixel(182, 90)) < 0.0, "hidden lens restores the real desk")
	var result := {"checks":checks, "failures":failures, "pixels":faded}
	FileAccess.open(folder + "/optics.json", FileAccess.WRITE).store_string(JSON.stringify(result, "  "))
	print("PAPER_OPTICS ", JSON.stringify(result))
	viewport.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

