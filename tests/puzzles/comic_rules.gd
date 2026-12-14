extends SceneTree
const Plot = preload("res://scripts/puzzles/comic_rules.gd")
var failures := 0
var checks := 0

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(why)

func _initialize()->void:
	var raid_wins:=0
	for i in 64:
		var row:=Plot.start(0)
		for j in 3:row[j+1].cast=(i>>(j*2))&3
		var result:=Plot.play(0,row)
		if result.won:
			raid_wins+=1
			check(row[1].cast in [1,2] and row[1].cast+row[2].cast==3 and row[3].cast==3,"one lookout, one thief, a shared meal")
			check(result.frames[1].props.loot==0 and result.frames[2].props.loot==row[2].cast,"no future loot in the bell panel")
	check(raid_wins==2,"either animal can be the lookout")
	var scenes:Array=[]
	for place:String in Plot.LAST:
		for actor in 4:scenes.append(Plot.panel(place,actor))
	var endings:=0
	var bad:=false
	for variant in 65536:
		var strip:Array=[]
		for j in 4:strip.append(scenes[(variant>>(4*j))&15])
		var replay:=Plot.play(1,strip)
		if replay.won:
			endings+=1
			if replay.frames[3].action!="halves" or replay.frames[2].props.given!=Plot.BOTH or replay.frames[2].props.eaten:
				bad=true
			check(Plot.play(1,JSON.parse_string(JSON.stringify(strip))).won,"fry ownership survives JSON")
	check(endings==2 and not bad,"both thieves can start, both must give up the last fry")
	var test:=[Plot.panel("take",Plot.G),Plot.panel("pass",Plot.G),Plot.panel("bite",Plot.R),Plot.panel("split",Plot.BOTH)]
	check(Plot.play(1,test).frames[3].action=="gone","a stolen bite removes the fry")
	test[2].place="pass"
	check(Plot.play(1,test).won,"substituting a gift for a bite changes the ending")
	test[0].cast=Plot.R
	check(not Plot.play(1,test).won,"the wrong animal cannot give away a fry it doesn't have")
	print("S1 checks=%d failures=%d raid=%d endings=%d"%[checks,failures,raid_wins,endings])
	quit(0 if failures==0 else 1)
