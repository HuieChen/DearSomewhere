extends RefCounted
## Optional help at the truck. This adds no mail, reward or story-progress flag.
const ChefFace = preload("res://scripts/rebuild/chef_expression.gd")
const LINES := [
	["咸鱼", "Xianyu", "Anne，救个急，替我看会儿餐车！我推的男主出新卡了，围着围裙做饭，还问我饿不饿……", "Anne, cover for me! My otome game's new card is out. He's cooking in an apron… and asking if I've eaten."],
	["Anne", "Anne", "你先擦擦口水。", "Wipe your chin first."],
	["咸鱼", "Xianyu", "咳，围裙给你！胡萝卜在冰箱里，柜里有纸卷。来吃饭的都是街坊，做什么先问问他们。", "Apron's yours! Carrots in the fridge; rolls up top. Ask the neighbours what they'd like."],
	["咸鱼", "Xianyu", "我去肝升级材料，有事喊我！要是他刚好在表白……等他讲完再喊。", "Off to grind his upgrades! Shout if you need me. Unless he's confessing his love. Let him finish first."]
]
static func has_served(save_path:String)->bool:
	var ledger:=preload("res://modules/restaurant/storage/kitchen_archive.gd").read(save_path.get_basename()+"_kitchen/shifts.json",TYPE_DICTIONARY)
	if ledger.value is Dictionary:
		for shift in ledger.value.values():
			if shift is Dictionary and int(shift.get("served",0))>0:return true
	return false


static func present(dialogue: Control, page: int) -> void:
	page = clampi(page, 0, LINES.size()-1)
	var same_page: bool = int(dialogue.get_meta("favour_page",-1)) == page
	var replies_open: bool = same_page and dialogue._showing_choices
	dialogue.set_meta("favour_page",page)
	var en: bool = dialogue.locale == "en"
	var line: Array = LINES[page]
	if dialogue.get_meta("truck_return",false):
		line=["咸鱼","Xianyu","刚才多亏你啦！围裙还在老地方，要再做一份吗？","Thanks for helping out! Your apron’s right where you left it. Fancy another shift?"]
	var choices: Array = []
	if page == LINES.size()-1:
		choices = [{"id":"cook","text":"I'll cover for you" if en else "我来帮你看餐车"},
			{"id":"chat","text":"Stay and chat" if en else "聊一会儿"},
			{"id":"leave","text":"Maybe later" if en else "下次再来"}]
	if dialogue._presented:
		dialogue._choices=choices
		dialogue._choice_page=0
		dialogue._showing_choices=false
		dialogue.set_line_immediately(str(line[int(en)]),str(line[2+int(en)]))
		if replies_open:
			dialogue._showing_choices=true
			dialogue._render_choice_page()
	else:
		dialogue.configure(str(line[int(en)]),str(line[2+int(en)]),choices,"courier_source.jpg","chef_source.jpg")
	ChefFace.set_drooling(dialogue._right_portrait,page < 2)
	if dialogue._scene_actors.size() > 1 and dialogue._scene_actors[1] is TextureRect:
		ChefFace.set_drooling(dialogue._scene_actors[1],page < 2,true)

static func clear(dialogue: Control) -> void:
	if dialogue._scene_actors.size() > 1 and dialogue._scene_actors[1] is TextureRect:
		ChefFace.set_drooling(dialogue._scene_actors[1],false,true)

