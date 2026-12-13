extends SceneTree
## Scene-free simulation. Cast bits include an empty panel (0) and both actors (3).
const Plot = preload("res://scripts/puzzles/comic_rules.gd")
var failures := 0
var checks := 0

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(why)

func _initialize() -> void:
	var shift := [Plot.panel("hire",2),Plot.panel("key",2),Plot.panel("night",3),Plot.panel("post",3)]
	var a := Plot.play(0,shift)
	check(a.won and a.frames[3].action == "reversal","S1-T01 reverse the job, not the postal role")
	check(a.frames[0].props.aprons == 2 and a.frames[0].props.key == 0,"only the helper is hired")
	check(a.frames[1].props.key == 2 and not a.frames[1].props.mailbag,"key issued at the truck")
	check(a.frames[2].props.aprons == 3 and a.frames[2].props.server == 1,"both aprons stay")
	check(a.frames[3].props.mailbag and a.frames[3].props.key == 2,"Gull carries both")
	shift[0].cast = 3
	check(Plot.play(0,shift).won,"hiring both beforehand works too")
	shift[0].cast = 1
	check(not Plot.play(0,shift).won,"changing the first actor rewrites the rest")
	shift[1].cast = 1
	check(Plot.play(0,shift).frames.back().action == "double_boss","Raccoon has both jobs")
	shift[0].cast = 2
	shift[1].cast = 2
	shift[3] = Plot.panel("key",2)
	var returned := Plot.play(0,shift)
	check(not returned.won and returned.frames[3].props.key == 0 and returned.frames[3].props.aprons == 3,"return only the key")
	shift[2] = Plot.panel("hire",2)
	check(Plot.play(0,shift).frames[2].action == "overqualified","no second job application")
	var lunch: Array = []
	for place: String in Plot.LUNCH: lunch.append(Plot.panel(place,3))
	var b := Plot.play(1,lunch,1)
	check(b.won and b.photo == b.frames[1] and b.photo.action == "bite_r","S1-T02 real exposure")
	check(not b.photo.props.blamed and b.frames[2].props.blamed and b.frames[3].props.apology,"no future props in a past photo")
	for lens in [-1,0,2,3]:
		var edited := Plot.play(1,lunch,lens)
		check(not edited.won and not edited.frames.back().props.apology,"S1-T03 no stale apology")
		check(edited.photo == ({} if lens == -1 else edited.frames[lens]),"capture only the new scene")
	lunch[0].cast = 2
	check(not Plot.play(1,lunch,1).won and Plot.play(1,lunch,1).photo.action == "no_food","S1-T04 no lunch without handover")
	lunch[0].cast = 3
	lunch[1].cast = 2
	var gull := Plot.play(1,lunch,1)
	check(not gull.won and gull.photo.action == "bite_g" and gull.frames[3].action == "beak","wrong animal on film")
	lunch[1].cast = 3
	var decoded: Array = JSON.parse_string(JSON.stringify(lunch))
	check(Plot.play(1,decoded,1).won,"integer casts survive a JSON round trip")
	_enumerate_shifts()
	_enumerate_lunch()
	print("S1 checks=%d failures=%d" % [checks,failures])
	quit(0 if failures == 0 else 1)

func _enumerate_shifts() -> void:
	var all: Array = []
	for place: String in Plot.SHIFT:
		for cast in 4: all.append(Plot.panel(place,cast))
	var outcomes := {}
	var solutions := 0
	var sound := true
	for packed in 65536:
		var strip: Array = []
		for i in 4: strip.append(all[(packed >> (4*i)) & 15])
		var outcome := Plot.play(0,strip)
		for frame: Dictionary in outcome.frames:
			outcomes[frame.action] = true
			var holder: int = frame.props.key
			if holder == Plot.BOTH or (holder & int(frame.props.aprons)) != holder: sound = false
		if outcome.won: solutions += 1
	check(sound,"only one employed animal can hold a key")
	check(solutions == 3,"all three legitimate hiring and handover casts are accepted")
	for action in ["big_key","unhired","letters_only","no_shift","overqualified","one_rag","key_returned","double_boss"]:
		check(outcomes.has(action),"reachable feedback: "+action)
	print("S1 shifts=65536 solutions=%d outcomes=%d"%[solutions,outcomes.size()])

func _enumerate_lunch() -> void:
	# Scene and cast may repeat. The shortcut changes the gestures, never the proof.
	var all: Array = []
	for place: String in Plot.LUNCH:
		for cast in 4: all.append(Plot.panel(place, cast))
	var wins := 0
	var sound := true
	for packed in 65536:
		var strip: Array = []
		for i in 4: strip.append(all[(packed >> (4*i)) & 15])
		for lens in range(-1, 4):
			var result := Plot.play(1, strip, lens)
			if not result.won: continue
			wins += 1
			if lens != 1 or result.photo.action != "bite_r" or result.frames[3].action != "sorry":
				sound = false
	check(sound and wins == 1, "only a photographed theft followed by blame and proof earns an apology")
	print("S1 lunch=327680 solutions=%d" % wins)
