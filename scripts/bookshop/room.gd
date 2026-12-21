extends RefCounted
## Coordinates in the 1600×900 authored room. Maya's portrait, her note,
## the dialogue bubble, and the HUD retain their existing targets.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Library=preload("res://scripts/bookshop/profile.gd")
const Print=preload("res://scripts/bookshop/print.gd")
const Desk=preload("res://scripts/bookshop/desk.gd")
const Guide=preload("res://scripts/bookshop/guide.gd")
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
	low_shelf(game)
	Guide.tent(game,open.bind(game,"guide","ShopGuide"))
	if standalone:
		UI.paper_action(game.stage,game._tr("◀  回主菜单","◀  Main menu"),Rect2(40,812,229,60),game._title).name="ReturnFromBookshop"

# The two open cubbies are part of the authored counter, just above the cat's tail.
static func low_shelf(game:Control)->void:
	var shelf:=Button.new()
	shelf.name="BookshopPress"
	shelf.flat=true
	shelf.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	shelf.accessibility_name=game._tr("小镇印本","Local books")
	shelf.set_meta("owns_interaction_feedback",true)
	UI.place(shelf,game.stage,Rect2(751,604,173,151))
	# Maya's foreground is installed after the shop controls, over both cubbies.
	shelf.move_to_front.call_deferred()
	for style in ["normal","hover","pressed","disabled"]:
		shelf.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	shelf.add_theme_stylebox_override("focus",UI.ink_focus())
	# A few coloured bindings in each opening. Keep the centre divider clear.
	for item:Array in [[6,9,21,56,0.],[3,32,10,48,0.],[1,44,15,52,.12],
			[2,89,14,51,.12],[4,112,22,58,0.],[10,136,14,45,0.]]:
		var tint:=Print.Jacket.paper(item[0]).lightened(.08)
		var width:float=item[2]
		var height:float=item[3]
		var book:=Print.card(shelf,Rect2(item[1],76-height,width,height),tint,2)
		book.pivot_offset=Vector2(width*.5,height)
		book.rotation=item[4]
		Print.card(book,Rect2(0,0,3,height),Color("ffedbb38"),1)
		Print.card(book,Rect2(width-3,0,3,height),Color("26190947"),1)
		var band:=Color("d1b885") if item[0]!=3 else Color("4a645e")
		for line:float in [6.,height-8.]:Print.card(book,Rect2(1,line,width-2,2),band,1)
	var tag:=Print.card(shelf,Rect2(15,96,144,42),Color("e5c796"),3,2)
	Print.card(tag,Rect2(5,4,134,1),Color("9a613c87"),1)
	Print.card(tag,Rect2(5,37,134,1),Color("9a613c87"),1)
	var title:=Print.print_on(tag,shelf.accessibility_name,Rect2(3,1,138,39),19,Color("4b3825"))
	title.name="ShelfTag"
	title.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title.autowrap_mode=TextServer.AUTOWRAP_OFF
	var update:=_label_shelf.bind(game,shelf,title)
	shelf.mouse_entered.connect(update)
	shelf.mouse_exited.connect(update)
	shelf.focus_entered.connect(update)
	shelf.focus_exited.connect(update)
	shelf.pressed.connect(open.bind(game,"indie","BookshopPress"))

static func _label_shelf(game:Control,shelf:Button,title:Label)->void:
	var active:=shelf.is_hovered() or shelf.has_focus()
	shelf.accessibility_name=game._tr("小镇印本","Local books")
	title.text=game._tr("抽一本看看","Pick a book") if active else shelf.accessibility_name
	title.get_parent().modulate=Color(1.08,1.08,1.08) if active else Color.WHITE

static func refresh_language(game:Control)->void:
	var guide:=game.stage.get_node_or_null("ShopGuide") as Button
	if guide==null:return
	Guide.refresh_tent(game,guide)
	for row:Array in ZONES:
		var hit:=game.stage.get_node("Bookshop"+row[0]) as Button
		hit.accessibility_name=game._tr(row[1],row[2])
		hit.tooltip_text=hit.accessibility_name
	var shelf:=game.stage.get_node("BookshopPress") as Button
	_label_shelf(game,shelf,shelf.find_child("ShelfTag",true,false) as Label)

static func open(game:Control,route:String,opener:String)->void:
	if game.busy or is_instance_valid(game.modal) or game.view not in ["bookstore","bookshop_free"]:return
	if game.view=="bookshop_free":
		for paper in game.stage.find_children("GuestPaper","Control",true,false):
			paper.queue_free()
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
		_place_guest(game,n,guests[n])

static func _place_guest(game:Control,n:int,info:Array)->void:
	var npc:=preload("res://scripts/rebuild/authored_cast.gd").scene_figure(info[0])
	if npc.texture==null:
		npc.free()
		return
	var extent:=npc.texture.get_size()*(362.0/npc.texture.get_height())
	var foot:=Vector2([512,1078][n],774)
	UI.place(npc,game.stage,Rect2(foot-Vector2(extent.x/2,extent.y),extent))
	# The rear shelf is usable through transparent parts of the visitor.
	# Both the hit silhouette and the paper follow the actual sprite.
	var hit:=TextureButton.new()
	hit.name="Guest"+str(n)
	hit.texture_normal=npc.texture
	hit.ignore_texture_size=true
	hit.stretch_mode=TextureButton.STRETCH_SCALE
	hit.texture_click_mask=BitMap.new()
	hit.texture_click_mask.create_from_image_alpha(npc.texture.get_image(),.1)
	hit.self_modulate.a=0
	hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	hit.accessibility_name=game._tr("打招呼","Say hello")
	UI.place(hit,npc,Rect2(Vector2.ZERO,extent))
	hit.pressed.connect(func():
		if game.busy or game.view!="bookshop_free" or is_instance_valid(game.modal):return
		if not preload("res://scripts/rebuild/authored_dialogue_art.gd").painted(npc) or npc.has_node("GuestPaper"):return
		var leaf:=UI.paper_leaf(npc,Rect2(npc.size.x*.5-175,-112,350,100))
		leaf.name="GuestPaper"
		var line:=Print.print_on(leaf,game._tr(info[1],info[2]),Rect2(20,7,310,86),18,UI.INK)
		line.name="GuestGreeting"
		leaf.create_tween().tween_callback(leaf.queue_free).set_delay(4))
