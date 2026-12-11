extends SceneTree
## Model-level checks supplement input and rendering on the packaged game.
const Words = preload("res://scripts/campaign/heirloom_words.gd")

class TestJourney extends RefCounted:
    var state: Dictionary = {"day": 4}
    var last_error := "simulated write failure"
    var writable := true
    func save() -> bool: return writable

class TestHost extends RefCounted:
    var journey := TestJourney.new()
    var sound: Variant:
        get: return self
    var host: Variant:
        get: return self
    var chimes := 0
    var problems := 0
    func active() -> bool: return true
    func localized_error(why: String) -> String: return why
    func _show_save_problem(_why: String) -> void: problems += 1
    func _clear_save_problem() -> void: pass
    func _refresh_task_caption() -> void: pass
    func play(_cue: String, _volume: float) -> void: chimes += 1

var checks := 0
var failed := 0

func check(ok: bool, wording: String) -> void:
    checks += 1
    if not ok:
        failed += 1
        push_error(wording)

func _initialize() -> void:
    var c := TestHost.new()
    var j := c.journey
    check(not Words.earn(c, "Exhale", "tide"), "do not give day-five strip on day four")
    check(not j.state.has("heirloom"), "too early leaves the suitcase untouched")
    j.writable = false
    check(not Words.earn(c, "Make", "pressed_record"), "propagate a failed reward write")
    check(not j.state.has("heirloom") and c.chimes == 0 and c.problems == 1, "failed write leaves no ghost slip, note or reward sound")
    j.writable = true
    check(Words.earn(c, "Make", "pressed_record"), "retry succeeds")
    check(j.state.heirloom.origins.Make == {"source":"pressed_record","day":4}, "late collection remembers the actual day")
    check(Words.earn(c, "Make", "sealed_letter") and c.chimes == 1, "a second way to earn the same word stays quiet")
    check(j.state.heirloom.origins.Make.source == "pressed_record", "keep the first act of making")
    for source: String in Words.SOURCES:
        var word: String = Words.SOURCES[source][0]
        for en: bool in [false,true]:
            var back := Words.back_of({"origins":{word:{"source":source,"day":4.0}}}, word, en)
            check(back[0] == ("Day 4" if en else "第 4 天") and back[1] == Words.SOURCES[source][2 if en else 1], "registered mark in both languages: "+source)
    for bad_origin: Variant in [null,[],{"source":"tide","day":4},{"source":"pressed_record","day":"4"},{"source":"pressed_record","day":2.5}]:
        check(Words.back_of({"origins":{"Make":bad_origin}}, "Make", false)[0].is_empty(), "do not invent a mark for damaged metadata")
    j.state.day = 5
    var es := ["Eat","Exchange","Exhale"]
    for first: String in es:
        for second: String in es:
            if second == first: continue
            var last := es.duplicate()
            last.erase(first)
            last.erase(second)
            var order := ["Sit","Observe","Make",first,"Wander","Hear",second,"Rest",last[0]]
            j.state.heirloom = {"words":Words.WORDS.duplicate(),"order":order}
            check(Words.unlock(j) and Words.read(j).open, "each valid arrangement of the three E strips opens the latch")
    print("WORD_RULES checks=%d failures=%d"%[checks,failed])
    quit(0 if failed == 0 else 1)
