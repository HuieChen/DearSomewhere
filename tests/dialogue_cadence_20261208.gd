extends SceneTree

const Dialogue = preload("res://scripts/rebuild/scene_dialogue.gd")
var checks := 0
var errors: Array[String] = []

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors.append(label)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var panel = Dialogue.new()
	panel.authored_text_enabled = true
	root.add_child(panel)
	panel.size = Vector2(1600, 900)
	for language: String in ["zh", "en"]:
		panel.locale = language
		panel.set_text_rate(25.0)
		var sample := "看看，起风了。再走。" if language == "zh" else "Look, over there. Go."
		panel.configure("Mossner", sample)
		await create_timer(.4).timeout
		var ink := panel.get_node("SpokenLine") as RichTextLabel
		panel.set_text_rate(25.0)
		panel.set_process(false)
		var times: PackedFloat32Array = panel._reveal_at
		verify(times.size() == sample.length(), language+" counts original glyphs")
		var comma := sample.find("，" if language == "zh" else ",")
		verify(times[comma+1]-times[comma] > times[1]-times[0], language+" clause has a breath")
		panel._process(times[1] / 25.0 + .001)
		verify(ink.visible_characters == 2, language+" two letters advance at chosen speed")
		panel._advance()
		verify(ink.visible_characters == -1 and not panel._locked, language+" first press finishes ink without advancing the story")
		panel.set_text_rate(0)
		verify(ink.visible_characters == -1, language+" instant preference remains instant")
		panel.set_process(true)
	panel.queue_free()
	await process_frame
	var result := {"checks": checks, "failures": errors}
	FileAccess.open(OS.get_environment("DEAR_ART_QA_DIR")+"/result.json",FileAccess.WRITE).store_string(JSON.stringify(result))
	print("DIALOGUE_PACING ", JSON.stringify(result))
	quit(0 if errors.is_empty() else 1)

