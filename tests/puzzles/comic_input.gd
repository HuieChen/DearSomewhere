extends SceneTree
## S1 interaction model, using the real leaf transaction and JSON round trips.
## Runs without waiting for drawing. GPU evidence and novice tests are separate.
const Comic = preload("res://scripts/puzzles/comic.gd")
var saved := {}
var read_only := false
var filed := false
var sounds: Array[String] = []
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _save(data: Dictionary, complete: bool) -> bool:
	if read_only: return false
	saved = JSON.parse_string(JSON.stringify(data))
	filed = complete
	return true

func _new_page(en: bool) -> Comic:
	var page := Comic.new()
	root.add_child(page)
	page.size = Vector2(1400,610)
	page.setup(saved,en,_save,func(cue: String): sounds.append(cue))
	return page

func _check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("S1 " + why)

func _tap(page: Comic, key: String) -> void:
	page.run(page.act.bind(key,Vector2.ZERO,false))

func _drop(page: Comic, sticker: String, index: int) -> void:
	# Reuse the exact plate regions in the headless target map.
	if page._index("frame0") == -1:
		for i in 4: page.hot("frame"+str(i),page._frame_rect(i),true)
	page.run(page.act.bind(sticker,page._frame_rect(index).get_center(),true))

func _run() -> void:
	for en in [false,true]:
		saved.clear()
		filed = false
		sounds.clear()
		var page := _new_page(en)
		_tap(page,"keep")
		_check(not filed and page.d.is_empty(),"cannot submit a blank strip")
		_drop(page,"post",0)
		_tap(page,"r")
		_tap(page,"frame0")
		_drop(page,"g",0)
		_check(page._replay().frames[0].props.mailbag,"introductory shift gives a bag")
		_drop(page,"frame0",3)
		_check(page._replay().frames[3].props.mailbag,"drag the introductory panel to the end")
		_drop(page,"hire",0)
		_drop(page,"g",0)
		_drop(page,"key",1)
		_drop(page,"g",1)
		_check("bell" in sounds,"key handover bell")
		_drop(page,"night",2)
		_drop(page,"g",2)
		_drop(page,"r",2)
		_check(page._replay().won and not filed,"first strip needs a second strip")
		_tap(page,"keep")
		_check(page._page_no() == 1,"turn to lunch")
		_tap(page,"prev")
		_check(page._replay().won,"going back preserves the actors")
		_tap(page,"keep")
		var places := ["bag","beach","blame","show"]
		for i in 4:
			for piece: String in [places[i],"pair","g","r"]:
				_tap(page,piece)
				_tap(page,"frame"+str(i))
		_check(not page._replay().won,"cast and scenes cannot prove the theft")
		_drop(page,"lens",1)
		_check(page._replay().won,"capture the bite")
		_drop(page,"lens",0)
		_check(page._replay().photo.action == "handover" and not page._replay().won,"moving the camera revokes proof")
		page.undo_one()
		_check(page._replay().won,"undo restores the camera")
		_drop(page,"r",0)
		_check("camera" in sounds and not page._replay().won,"a changed first panel replaces the print")
		page.free()
		page = _new_page(not en)
		_check(page._page_no() == 1 and page._replay().photo.action == "no_food","rebuild in the other language from disk format")
		read_only = true
		_drop(page,"r",0)
		_check(not page._replay().won,"rejected write restores old strip")
		read_only = false
		_drop(page,"r",0)
		read_only = true
		_tap(page,"keep")
		_check(not filed and page._result.is_empty(),"rejected filing is retryable")
		read_only = false
		_tap(page,"keep")
		_check(filed and page._replay().won,"both strips saved")
		page.free()
		saved.clear()
		filed = false
		page = _new_page(en)
		for i in 10: page.run(page.assist)
		_check(filed and page._replay().won,"opt-in single steps use the same win predicate")
		page.free()
	print("S1 input model checks=%d failures=%d"%[checks,failures])
	quit(0 if failures == 0 else 1)
