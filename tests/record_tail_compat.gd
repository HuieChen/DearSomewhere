extends SceneTree
## Earlier tape projects can store a silent tail on the final recording.
const Arrangement = preload("res://scripts/town_sound/studio/Arrangement.gd")
const PATH := "user://qa/legacy_tape.json"
var checks := 0

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		push_error(label)
		quit(1)
	return ok

func _initialize() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").contains("/isolated/"):
		push_error("Use isolated APPDATA")
		quit(2)
		return
	run.call_deferred()

func run() -> void:
	var original := Arrangement.new()
	original.project_path = PATH
	var sample := {"id": "shop_wind", "name": "Wind", "duration": 0.4}
	if not check(original.add_sample(sample, 2, 3.0) == 0, "Place a normal recording"): return
	if not check(not original.clips[0].has("beat_span") and is_equal_approx(original.length(), 3.4), "New clips end with the sound"): return
	original.clips[0].beat_span = 1.0
	original.sleeve_draft = {"title": "Window", "artist": "Anne", "note": "Wind"}
	if not check(original.save_project(), "Write isolated legacy project"): return
	var tape := Arrangement.new()
	tape.project_path = PATH
	if not check(tape.load_project() and tape.clips.size() == 1, "Reopen recording"): return
	if not check(tape.sleeve_draft == original.sleeve_draft and tape.length() == 4.0, "Keep label and final rest"): return
	var rendered := tape.mix()
	if not check(rendered != null and rendered.data.size() == 8 * Arrangement.RATE, "Render all four seconds of mono PCM"): return
	var tail := rendered.data.slice(roundi(3.4 * Arrangement.RATE) * 2)
	if not check(tail.count(0) == tail.size() and rendered.data.count(0) < rendered.data.size(), "Real audio followed by silence"): return
	if not check(tape.split(0, 3.2) and not tape.clips[0].has("beat_span") and is_equal_approx(tape.length(), 4.0), "Splitting keeps only the final tail"): return
	if not check(tape.save_project() and original.load_project() and original.clips.size() == 2 and is_equal_approx(original.length(), 4.0), "Reopen edited project"): return
	print("RECORD_TAIL ", checks, " passed")
	quit(0)
