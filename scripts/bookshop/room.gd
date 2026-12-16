extends RefCounted
## Coordinates in the 1600×900 authored room. Maya's portrait, her note,
## the dialogue bubble, and the HUD retain their existing targets.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Library=preload("res://scripts/bookshop/profile.gd")
const Print=preload("res://scripts/bookshop/print.gd")
const Desk=preload("res://scripts/bookshop/desk.gd")
const Cat=preload("res://scripts/bookshop/cat.gd")
const ZONES=[
	["Left","左侧书架","Left shelves",Rect2(0,332,181,118),"left"],
	["Rear","后方书架","Back shelves",Rect2(963,190,242,335),"rear"],
	["Right","右侧书架","Right shelves",Rect2(1450,189,150,526),"right"],
	["Display",Desk.Catalogue.WORDS["rec.npc"][0],Desk.Catalogue.WORDS["rec.npc"][1],Rect2(760,247,186,194),"display"],
	["Counter","柜台","Counter",Rect2(64,563,280,112),"counter"],
	["High","高层书架","Upper shelves",Rect2(1216,327,115,400),"high"]
]

static func install(game:Control,standalone:=false)->void:
	var cat:=Cat.new()
	cat.name="BookshopCat"
	UI.place(cat,game.stage,Rect2(Vector2(1000,1040)/1.6,Vector2(201,251)/1.6))
	for row:Array in ZONES:
		var label:String=game._tr(row[1],row[2])
		var hit:Button=game._surface_hotspot(game.stage,"Bookshop"+row[0],label,row[3],open.bind(game,row[4],"Bookshop"+row[0]))
		hit.tooltip_text=label
		hit.accessibility_name=label
		hit.add_theme_stylebox_override("focus",UI.ink_focus(Color("fff3c239")))
		hit.set_meta("feedback_light",Rect2(Vector2(8,8),hit.size-Vector2(16,16)))
	preload("res://scripts/bookshop/guide.gd").tent(game,open.bind(game,"guide","ShopGuide"))
	if standalone:
		UI.paper_action(game.stage,game._tr("◀  回主菜单","◀  Main menu"),Rect2(40,812,229,60),game._title).name="ReturnFromBookshop"

static func open(game:Control,route:String,opener:String)->void:
	if game.busy or is_instance_valid(game.modal) or game.view not in ["bookstore","bookshop_free"]:return
	var desk:=Desk.new()
	desk.name="SolmereBooks"
	desk.en=game.preferences.values.language=="en"
	desk.initial=route
	desk.closed.connect(game._close)
	desk.cue.connect(game.sound.play)
	game.get_node("ModalFocus").remember_opener(game.stage.get_node(opener))
	var cat:Control=game.stage.get_node("BookshopCat")
	cat.stop()
	desk.tree_exited.connect(cat.load_level)
	game.modal=desk
	UI.place(desk,game,Rect2(0,0,1600,900))

static func visit(game:Control)->void:
	if game.busy or is_instance_valid(game.modal) or game.view!="title" or not Library.unlocked(game.campaign.journey):return
	game._new_stage("bookshop_free")
	var art:=UI.texture(game.stage,"",Rect2(0,0,1600,900))
	art.texture=game._interior_for("bookstore")
	art.name="AuthoredShopInterior"
	install(game,true)
	# These standing figures are already cleared for town scenes. Do not
	# run the journey, schedule appointments or sample its clock here.
	var guests:=[["chef","我猜错了。你别告诉我答案，我再想想。","Wrong again. Don’t tell me the answer. I’ll work it out."],
		["resident","这一局我是会下的。上次只是没睡好。","I know how to play this one. I just hadn’t slept well last time."]]
	guests.shuffle()
	for n in randi_range(0,2):
		var info:Array=guests[n]
		var npc:=preload("res://scripts/rebuild/authored_cast.gd").scene_figure(info[0])
		if npc.texture==null:
			npc.free()
			continue
		var extent:=npc.texture.get_size()*(362.0/npc.texture.get_height())
		var foot:=Vector2([512,1078][n],774)
		UI.place(npc,game.stage,Rect2(foot-Vector2(extent.x/2,extent.y),extent))
		var say:=func():
			var leaf:=UI.paper_leaf(game.stage,Rect2(foot.x-175,305,350,100))
			var line:=Print.print_on(leaf,game._tr(info[1],info[2]),Rect2(20,7,310,86),18,UI.INK)
			line.name="GuestGreeting"
			leaf.create_tween().tween_callback(leaf.queue_free).set_delay(4)
		var hit:Button=game._surface_hotspot(game.stage,"Guest"+str(n),info[0],Rect2(foot.x-62,456,124,270),say)
		hit.accessibility_name=game._tr("打招呼","Say hello")
		hit.pressed.connect(func():hit.disabled=true)

