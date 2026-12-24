extends SceneTree
## In a graphical Godot build this exercises the production resolver, independent
## of animation cadence. Fixed input is local to this test, never in a save.
const Reading=preload("res://scripts/tarot/reading_engine.gd")
var engine:=Reading.new()
var rng:=RandomNumberGenerator.new()
var errors:=[]
var checks:=0

func check(ok:bool,desc:String)->void:
	checks+=1
	if not ok:
		if errors.size()<10:print("FAILED ",desc)
		errors.append(desc)

func example(q:String,raw:Array,locale:="zh")->Dictionary:
	var order:=[]
	var orient:={}
	for v in raw:
		var id:=str(absi(v)) if v is int else str(v).trim_suffix("r")
		order.append(id)
		orient[id]="reversed" if str(v).ends_with("r") or str(v).begins_with("-") else "upright"
	return engine.plan(q,order,orient,locale)

func _initialize()->void:
	_run.call_deferred()

func _run()->void:
	var start:=Time.get_ticks_msec()
	rng.seed=240012
	check(engine.meanings.size()==78 and engine.catalog.questions.size()==60,"catalog")
	for id in ["70","18","6"]:
		for face in ["upright","reversed"]:
			for locale in ["zh","en"]:
				var texts:={}
				for q in ["general_today","love_outlook","study_outlook","career_outlook","money_today","friendship_outlook","deep_paths"]:
					var order:=[id,"16","23","35","4"].slice(0,engine.spread(q).slots.size())
					var ori:={id:face,"16":"upright","23":"upright","35":"upright","4":"upright"}
					var card:Dictionary=engine.plan(q,order,ori,locale).cards[0]
					texts[card.text]=1
				check(texts.size()==7,"seven contexts "+id)
	var future:=example("general_tomorrow",[8])
	check(future.cards[0].text!=example("general_today",[8]).cards[0].text and future.cards[0].text.contains("明天"),"a different time horizon")
	var hold:=example("career_barrier",[7,-4,"0r"])
	var pressure:=example("career_barrier",[7,-4,5])
	check(hold.cards[1].thread!=pressure.cards[1].thread and hold.cards[1].text!=pressure.cards[1].text,"a missing decision versus too many rules")
	var block:=example("career_barrier",[7,0,4])
	var permit:=example("career_barrier",[7,4,0])
	check(block.links[0].text!=permit.links[0].text and block.cards[1].text!=permit.cards[2].text,"advice changes with order")
	var trio:=example("general_quarter",[16,9,17])
	var back:=example("general_quarter",[17,9,16])
	check(trio.chapters[1].text!=back.chapters[1].text,"don’t invert the arrow")
	check(example("general_quarter",[16,9,-17]).chapters[1].rule.contains("17r"),"no promise of recovery")
	check(example("general_quarter",[18,-40,-17]).cards[1].orientation=="reversed","acceptance")
	check(example("deep_career",[70,-29,22,66,7,67,14,63,0,-21]).cards[6].role=="advice","staff starts with advice")
	check(example("general_quarter",[-70,29,0]).cards[0].support==[0,1],"harvest haste")
	check(example("career_project",[-18,19,0]).cards[0].rule!=example("career_project",[-18,-51,0]).cards[0].rule,"new clues versus ongoing uncertainty")
	check(example("general_quarter",[16,16,0]).is_empty(),"reject repeated print")
	check(example("general_quarter",[23,4]).is_empty(),"reject missing slot")
	for locale in ["zh","en"]:
		var luck:=example("general_luck",[-13,-30,63],locale)
		check(luck.chapters[0].text.begins_with(luck.cards[0].picture) and luck.chapters[0].text.contains(luck.cards[1].action),"luck opens on the first print and gives the second card's opportunity")
		var meetup:=example("love_meet",[-64,-76,-56],locale)
		var together:String=meetup.chapters[0].text
		for token in (["星币","改天见","张罗","宝剑七逆位","周六"] if locale=="zh" else ["Pentacles","sometime","busy","Seven of Swords","Saturday"]):
			check(together.contains(token),"first meeting stays about arranging the date "+token)
		check(not together.contains("家务") and not together.contains("housework") and not together.contains("还要把"),"no established couple or dangling topic")
		var fish:=example("love_meet",[46,38,47],locale)
		var offer:=example("love_meet",[47,38,46],locale)
		check(fish.chapters[0].text!=offer.chapters[0].text and fish.chapters[0].text.contains("鱼" if locale=="zh" else "fish"),"moving towards an invitation and moving back to curiosity differ")
		for subject in ["general_today","study_outlook","career_outlook","friendship_outlook","love_outlook"]:
			var scope:=[46] if subject=="general_today" else [46,12,25]
			var court:=example(subject,scope,locale)
			check(court.cards[0].text.contains("鱼" if locale=="zh" else "fish"),"Page looks at an actual fish in "+subject)
		for n in 78:
			for suffix in ["","r"]:
				var demo:=example("love_meet",[str(n)+suffix,(n+1)%78,(n+2)%78],locale)
				check(demo.chapters[0].text.begins_with(demo.cards[0].picture if n>=36 and n<=49 else demo.cards[0].scene) and demo.chapters[0].text.contains(demo.cards[0].scene) and demo.cards[0].text.contains(demo.cards[0].picture),"every first meeting has a print and a new-person reading")
		print("FIRST_MEETING ",locale," ",together)
		check(not engine.question("general_luck").lens[engine.lang].contains("second") and not engine.question("general_luck").lens[engine.lang].contains("第二张"),"no false pointer to a second print")
		var work:=example("deep_career",[66,49,57,73,26,-76,72,24,68,-7],locale)
		var last:Dictionary=work.chapters.filter(func(p):return p.rule=="conditions").front()
		check(last.focus==[6,7,3,9] and last.text.contains(work.cards[6].action),"outcome uses the career advice, setting and near future")
		check(work.cards[4].text.begins_with(work.cards[4].scene) and work.cards[4].text.contains("?" if locale=="en" else "？"),"goal is a question, not an assumption")
		var ask:=example("love_closer",[46,38,66,49,2],locale)
		var reply:=example("love_closer",[38,46,66,49,2],locale)
		check(ask.cards[0].text.contains("鱼" if locale=="zh" else "fish") and ask.cards[0].text!=reply.cards[1].text and ask.chapters[0].text.contains("做顿饭" if locale=="zh" else "meal together"),"cups describe the correct person before joint work")
		var closer:=example("love_closer",[22,7,38,49,2],locale)
		check(closer.chapters.any(func(p):return p.focus==[3,4] and p.text.contains(closer.cards[3].shadow)),"a helpful quality can still be overdone")
		var team:=example("career_barrier",[7,38,6],locale)
		check(team.chapters[0].text.contains(team.cards[1].shadow) and team.chapters[0].text.contains(team.cards[2].action),"see the risk in the celebration and take advice from the third print")
	var links:={}
	for id in ["love_outlook","career_outlook","friendship_outlook"]:links[example(id,[6,37,11]).links[0].text]=1
	check(links.size()==3,"partnership, affection and friendship")
	var same_suit:=example("general_year",[-22,-23,-24,-25,-26,-27,-28,-29,-30,-31,-32,-33])
	check(same_suit.chapters.any(func(p):return p.rule=="suit/Wands"),"a whole suit reversed")
	for rule in engine.catalog.spreads.values():
		for edge in rule.edges:
			check(int(edge[0])!=int(edge[1]) and int(edge[0])<rule.slots.size() and int(edge[1])<rule.slots.size(),"legal edge")
	var first:=[]
	first.resize(78)
	first.fill(0)
	var reversed_count:=0
	for i in 4096:
		var pack:=engine.shuffle_pack(true)
		first[int(pack.deck[0])]+=1
		reversed_count+=int(pack.orient[pack.deck[0]]=="reversed")
		check(pack.orient.size()==78 and pack.deck.size()==78,"production deck")
	check(first.min()>12 and first.max()<100 and abs(reversed_count-2048)<220,"shuffle sanity")
	print("SAMPLE first=",first.min(),"..",first.max()," reversed=",reversed_count,"/4096")
	var qids:Array=engine.catalog.questions.keys()
	var ids:Array=engine.cards.keys()
	var output:=FileAccess.open(OS.get_environment("TAROT_QA_OUT")+"/sample.jsonl",FileAccess.WRITE)
	for trial in 10000:
		var q:String=qids[trial%qids.size()]
		var n:int=engine.spread(q).slots.size()
		var order:=[]
		var orient:={}
		while order.size()<n:
			var id:String=ids[rng.randi_range(0,77)]
			if orient.has(id):continue
			order.append(id)
			orient[id]="upright" if rng.randf()<.5 else "reversed"
		var locale:="zh" if (trial/60)%2==0 else "en"
		var p:=engine.plan(q,order,orient,locale)
		check(p.cards.size()==n and (n==1 or not p.chapters.is_empty()),q)
		for i in n:
			var c:Dictionary=p.cards[i]
			check(not c.voice.is_empty() and not c.thread.is_empty() and not c.reply.is_empty(),q+" printed detail")
			check(c.id==order[i] and c.orientation==orient[order[i]] and not c.text.is_empty() and not c.rule.is_empty(),q)
		var unique:={}
		for entry in p.chapters:
			check(not unique.has(entry.text) and not entry.text.contains("%s"),"no repeated paragraph or unfinished phrase")
			unique[entry.text]=true
			check(not entry.text.is_empty() and not entry.rule.is_empty() and not entry.focus.is_empty(),q)
			for i in entry.focus.size():
				check(entry.ids[i]==order[entry.focus[i]] and entry.roles[i]==p.cards[entry.focus[i]].role,q)
		if trial<240:
			check(engine.plan(q,order,orient,locale)==p,"replay")
			var other:=engine.plan(q,order,orient,"en" if locale=="zh" else "zh")
			check(other.chapters.size()==p.chapters.size(),"localisation")
			for i in n:check(other.cards[i].rule==p.cards[i].rule,"same resolution")
			output.store_line(JSON.stringify([q,order,orient,locale,p.chapters,p.cards.map(func(c):return c.text)]))
		if trial%200==0:await process_frame
	output.close()
	print("TAROT_MEANINGS readings=10000 checks=",checks," errors=",errors.size()," ms=",Time.get_ticks_msec()-start)
	quit(int(not errors.is_empty()))
