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
		_tap(page,"r")
		_tap(page,"frame1")
		_drop(page,"r",2)
		_drop(page,"pair",3)
		_check(not page._replay().won and "bell" in sounds,"same animal at two doors cannot take the carton")
		_drop(page,"g",2)
		_check(page._replay().won and not filed,"first strip needs its ending")
		_tap(page,"keep")
		_check(page._page_no()==1,"turn the page")
		_tap(page,"prev")
		_check(page._replay().won,"preserve the cast on return")
		_tap(page,"keep")
		_drop(page,"pass",1)
		_drop(page,"r",1)
		_drop(page,"pass",2)
		_drop(page,"g",2)
		_drop(page,"split",3)
		_check(page._replay().won,"the fry passes to Gull and back before sharing")
		_drop(page,"frame1",2)
		_check(not page._replay().won,"a swap recomputes ownership")
		page.undo_one()
		_check(page._replay().won,"undo restores the ending")
		_drop(page,"bite",2)
		_check(not page._replay().won,"a bite changes the next panel")
		page.free()
		page=_new_page(not en)
		_check(page._page_no()==1 and page._replay().frames.back().action=="gone","restore failed attempt in the other language")
		read_only=true
		_drop(page,"pass",2)
		_check(not page._replay().won,"rejected write restores the old strip")
		read_only=false
		_drop(page,"pass",2)
		read_only=true
		_tap(page,"keep")
		_check(not filed and page._result.is_empty(),"rejected filing is retryable")
		read_only=false
		_tap(page,"keep")
		_check(filed and page._replay().won,"both strips are saved")
		page.free()
		saved={"chapter":1,"row0":[{"place":"hire","cast":1}],"photo_at":1}
		filed=false
		page=_new_page(en)
		_check(page._page_no()==0 and page._panels()[0].place=="stall","legacy roles do not become stolen food")
		for i in 10:page.run(page.assist)
		_check(filed and page._replay().won,"opt-in help uses the same win predicate")
		page.free()
	print("S1 input model checks=%d failures=%d"%[checks,failures])
	quit(0 if failures==0 else 1)
