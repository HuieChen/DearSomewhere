extends SceneTree

const Quickbar = preload("res://scripts/rebuild/authored_quickbar.gd")
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const ENTRY = "res://assets/authoring/quickbar_20261105/nameplate.png"
const TOOL = "res://assets/authoring/quickbar_20261106/nameplate.png"

var checks := 0
var failures: Array[String] = []
var samples: Array = []
var output := ""

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):
			output = arg.trim_prefix("--qa-out=")
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func draw_paper(atlas: AtlasTexture, viewport: SubViewport, dimensions: Vector2) -> Image:
	var paper := TextureRect.new()
	paper.texture = atlas
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.size = dimensions
	paper.position = Vector2(5, 6)
	viewport.add_child(paper)
	await RenderingServer.frame_post_draw
	var frame := viewport.get_texture().get_image()
	viewport.remove_child(paper)
	paper.free()
	return frame

func compare_art(path: String, bounds: Rect2i, viewport: SubViewport) -> void:
	var start := Time.get_ticks_usec()
	var entry := path == ENTRY
	var actual := (Quickbar.entry_nameplate_texture() if entry else Quickbar.nameplate_texture()) as AtlasTexture
	var elapsed := (Time.get_ticks_usec() - start) / 1000.0
	check(actual != null, path + " loads original")
	if actual == null:
		return
	check(actual == (Quickbar.entry_nameplate_texture() if entry else Quickbar.nameplate_texture()), path + " reuses texture")
	var source := Image.load_from_file(path)
	check(source.get_used_rect() == bounds, path + " authored bounds")
	check(actual.get_size() == Vector2(bounds.size), path + " logical dimensions")
	var texture_size := Vector2i(actual.atlas.get_size())
	check(texture_size.x * texture_size.y <= source.get_width() * source.get_height() / 2, path + " compact mipmap input")
	Bitmap.prepare_mipmaps(source)
	var reference := AtlasTexture.new()
	reference.atlas = ImageTexture.create_from_image(source)
	reference.region = Rect2(bounds)
	reference.filter_clip = true
	for dims in [Vector2(60,30), Vector2(142,72), Vector2(256,110)]:
		var expected := await draw_paper(reference, viewport, dims)
		var result := await draw_paper(actual, viewport, dims)
		var max_diff := 0
		var total_diff := 0
		var a := expected.get_data()
		var b := result.get_data()
		for i in a.size():
			var diff := absi(a[i] - b[i])
			max_diff = maxi(max_diff, diff)
			total_diff += diff
		var mean := float(total_diff) / a.size()
		samples.append({"path":path,"width":dims.x,"atlas":str(texture_size),"first_request_ms":elapsed,"max_channel_diff":max_diff,"mean_channel_diff":mean})
		check(max_diff <= 3 and mean < 0.05, path + " preserves actual GPU pixels at " + str(dims))

func run() -> void:
	root.unfocusable = true
	var view := SubViewport.new()
	view.size = Vector2i(272,128)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	await compare_art(ENTRY, Rect2i(548,344,824,393), view)
	await compare_art(TOOL, Rect2i(550,387,820,306), view)
	view.queue_free()
	await process_frame
	FileAccess.open(output.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures,"samples":samples},"  "))
	print("TRAVEL_SIGNS ", checks, " checks / ", failures.size(), " failures")
	quit(0 if failures.is_empty() else 1)
