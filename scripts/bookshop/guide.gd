extends RefCounted
## A small folded directory. Nothing here records a quest or opens a modal on entry.
const Print=preload("res://scripts/bookshop/print.gd")
const Pile=preload("res://scripts/bookshop/book_pile.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")

static func tent(game:Control,open:Callable)->void:
	var button:=Button.new()
	button.name="ShopGuide"
	button.flat=true
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	# The rear counter is wood between y=540 and y=588. The feet must
	# stay on that strip, even on hover. Visitors stand left of the free copy.
	var x:=565 if game.view=="bookshop_free" else 368
	UI.place(button,game.stage,Rect2(x,516,174,64))
	button.move_to_front.call_deferred()
	for k in ["normal","hover","pressed","hover_pressed","disabled"]:button.add_theme_stylebox_override(k,StyleBoxEmpty.new())
	button.add_theme_stylebox_override("focus",UI.ink_focus())
	var paper:=ColorRect.new()
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(paper,button,Rect2(-5,0,184,70))
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://scripts/bookshop/guide_tent.gdshader")
	paper.material=finish
	Print.icon(button,"map",Rect2(15,21,26,26),Color("874e34"))
	var caption:=Print.print_on(button,"",Rect2(45,12,105,42),19,Color("334735"))
	caption.name="GuideTitle"
	caption.autowrap_mode=TextServer.AUTOWRAP_OFF
	refresh_tent(game,button)
	button.mouse_entered.connect(func():paper.modulate=Color(1.07,1.06,1.03))
	button.mouse_exited.connect(func():paper.modulate=Color.WHITE)
	button.pressed.connect(open)

static func refresh_tent(game:Control,button:Button)->void:
	var caption:=button.get_node("GuideTitle") as Label
	button.accessibility_name=game._tr("书店导览","Shop guide")
	button.tooltip_text=button.accessibility_name
	caption.text=button.accessibility_name
	var font:=caption.get_theme_font("font")
	for px in range(19,13,-1):
		caption.add_theme_font_size_override("font_size",px)
		if font.get_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x<=caption.size.x:break

# The first leaf is a map in words. A single click takes the reader to any section.
const TOPICS:=[
	["书架在哪里","Around the room","最高那层，得借右边的梯子才够得着。","For the top shelf, try the ladder on the right."],
	["街坊们包的书","Wrapped by neighbours","街坊们把书名藏在了包装纸底下，只留一张手写的纸笺。挑一张读着合心意的，解开绳子看看。纸笺背面留给你写几句。","Our neighbours wrapped each book and left a note instead of a title. Pick a note you like and untie the string. There’s room on the back for your own thoughts."],
	["找书和借书","Find and borrow","记得半个书名就能查。想马上翻开一本，选「现在就能读」。第一次借书，写个称呼，在借书证上盖个章。架上暂时没有的，记在「想读」里。","Part of a title will do. Choose Available to read for books you can open now. On your first visit, sign and stamp a card to borrow a book. Save sold-out titles to your reading list."],
	["翻页和做笔记","Read and annotate","点页角、滚动滚轮或按方向键翻页。页码下的细线可以跳页。想摘一句，选中那行字，再点「笔记与设置」。右下角能调字号。影印本点书页放大。","Turn with the page corners, wheel or arrow keys. Jump ahead on the line below the page number. Select a passage and open Tools to save it. Change type size at the bottom right, or tap a scanned page to enlarge it."],
	["做一枚书签","Make a bookmark","挑张现成的，或自己裁纸、画画、盖章。先打孔，再穿绳。想夹在哪一页，就翻到那儿再打开书签册。下次点露在书边的书签，直接翻回来。","Pick a design or draw, stamp and cut your own. Punch a hole before threading the cord. Open Bookmarks on the page you want to keep. Tap the tab to return."],
	["写书和装订","Write and bind","书名自己起，署名可以空着。写完一页再添一页，顺序随时能换。预览过再装订，旧版仍在。想把不同日子写的字留在一起，就放进第 101 本书。","Give your book a title. You can leave the byline blank. Add or rearrange pages, then preview and bind it. Your old edition stays on the shelf. Book 101 keeps writing from different days together."],
	["柜台上的信","Letters at the counter","在收发件里写一封信，挑一枚自己做的书签夹进去。信和小刊的草稿都留在这里，不会寄出去。读者推荐册也只收你自己写的推荐。","Compose a letter at the counter and enclose a bookmark you made. Letters, zine drafts and your own recommendations stay on this device."],
	["下次再来","Your next visit","读到一半，合上就好。下次到柜台接着读，借阅记录、笔记和书签也在那儿。柜台旁的黑猫喜欢被摸摸头。故事结束后，从主菜单选「再待一会儿」，就能回镇上来。","Close a book whenever you like. Pick up where you left off at the counter, where you’ll also find your loans, notes and bookmarks. The cat likes a scratch behind the ears. After the story, choose Stay a While to return to town."],
	["从书堆里抽一本","Pick a local book","柜台旁的矮架上，都是镇上自己印的书。\n点一下书脊，或按住往下抽，就能看封面。\n点封面翻开，读完了选「放回书架」。","The low shelf by the counter holds books printed here in town. Click a spine or drag it down and let go. Click the cover to read. Choose Put back to return it."]
]

# Topic numbers are stable for existing links. Place the two displays by the shelves.
const ORDER:=[0,8,1,2,3,4,5,6,7]

static func turn_hint(d,button:Button)->void:
	var left:=button.position.x<800
	var word:String=d.L("翻页","Next")
	button.text=("◀  "+word) if left else (word+"  ▶")
	button.tooltip_text=d.w("read.turn")
	button.add_theme_font_override("font",preload("res://scripts/bookshop/editions.gd").FACE)
	button.add_theme_font_size_override("font_size",21)
	button.add_theme_color_override("font_color",d.RUST)

static func try_stack(d)->void:
	if not d.history.is_empty() and d.history.back().screen=="indie":
		d.history.back().practice=true
		d.request_close()
	else:
		d.go("indie",{"practice":true})

static func sample(d)->void:
	var tip:Label=d.label(TOPICS[8][2+int(d.en)],Rect2(884,209,464,157),20 if d.en else 22)
	tip.name="ShelfInstructions"
	tip.add_theme_font_override("font",preload("res://scripts/bookshop/editions.gd").FACE)
	tip.add_theme_constant_override("line_spacing",4)
	var link:Button=d.action("TryPress","",Rect2(882,371,458,316),try_stack.bind(d))
	link.accessibility_name=d.L("去书堆挑一本","Browse the stack")
	var paper:=Control.new()
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	paper.mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_DISABLED
	paper.focus_behavior_recursive=Control.FOCUS_BEHAVIOR_DISABLED
	paper.scale=Vector2(.67,.67)
	paper.position=Vector2(-86,-174)
	link.add_child(paper)
	var y:=342.
	for j in 3:
		var n:int=Pile.ORDER[j]
		var copy:Dictionary=d.volume("S%02d"%n)
		var spine:=Pile.new()
		spine.bind_copy(n,copy.title,d.byline(copy),d.en,y,j,j==2)
		spine.name="Example"+str(j)
		spine.focus_mode=Control.FOCUS_NONE
		paper.add_child(spine)
		paper.move_child(spine,0)
		y+=spine.size.y-2
		if j==0 and not d.lib.data.settings.get("reduce",false):
			var motion:=spine.create_tween().set_trans(Tween.TRANS_SINE)
			motion.tween_interval(.44)
			motion.tween_property(spine,"position",spine.rest+Vector2(-48,33),.46)
			motion.tween_interval(.55)
			motion.tween_property(spine,"position",spine.rest,.32)
	Print.print_on(link,link.accessibility_name,Rect2(0,219,458,49),22,d.GREEN).mouse_filter=Control.MOUSE_FILTER_IGNORE
	var keys:Label=d.caption(d.L("上下键选书，回车拿起。","Use ↑ ↓ to choose a book, Enter to pick it up."),Rect2(882,654,458,46),18,d.INK)
	keys.name="ShelfKeys"

# Use the same categories as the shelf itself. The whole entry opens the shelf.
static func directions(d,link:Array,index:int,visit:Callable)->void:
	var dest:String=link[2]
	var names:=PackedStringArray()
	for group:String in d.GROUPS[dest]:
		names.append(d.w("cat."+group))
	var subjects:=(" · " if d.en else "、").join(names)
	if d.en and names.size()==4:
		subjects=" · ".join(names.slice(0,2))+"\n"+" · ".join(names.slice(2))
	var title:String=link[int(d.en)]
	var button:Button=d.action("Visit"+dest+str(index),"",Rect2(883,267+index*115,460,109),visit)
	button.accessibility_name=title+"  "+subjects.replace("\n"," ")
	var heading:=Print.print_on(button,title,Rect2(0,0,398,39),24,d.GREEN,false)
	var details:=Print.print_on(button,subjects,Rect2(0,39,454,63),18,d.INK,false)
	details.name="Subjects"
	details.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	# PaperUI measures the UI face before the book type is set. Keep the
	# complete 23-character rows on one line and room for two English lines.
	details.add_theme_font_size_override("font_size",18 if d.en else 19)
	for label:Label in [heading,details]:
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_override("font",preload("res://scripts/bookshop/editions.gd").FACE)
	var highlight:=func():
		heading.add_theme_color_override("font_color",d.RUST if button.is_hovered() or button.has_focus() else d.GREEN)
	button.mouse_entered.connect(highlight)
	button.mouse_exited.connect(highlight)
	button.focus_entered.connect(highlight)
	button.focus_exited.connect(highlight)
	Print.icon(button,"chevron-right",Rect2(410,9,24,24),Print.GREEN)
	Print.card(button,Rect2(0,104,438,1),Color("9d6e4b47"))

static func draw(d)->void:
	var i:=int(d.route.get("topic",0))
	var lang:=int(d.en)
	d.head(d.L("书店导览","Shop guide"),TOPICS[i][lang])
	for slot in ORDER.size():
		var j:int=ORDER[slot]
		var btn:Button=d.row("GuideTopic"+str(j),TOPICS[j][lang],208+slot*58,func():
			d.route.topic=j
			d.cue.emit("journal_turn")
			d.draw_page())
		btn.add_theme_color_override("font_color",d.RUST if j==i else d.GREEN)
		btn.add_theme_font_size_override("font_size",23 if j==i else 20)
		if i==j:
			Print.icon(btn,"bookmark",Rect2(393,6,32,32),Print.RED)
			Print.card(btn,Rect2(-17,5,5,35),Print.RED,1)
		Print.card(btn,Rect2(2,48,436,1),Color("9d6e4b47"))
	if i==8:
		sample(d)
		return
	var copy:Label=d.label(TOPICS[i][2+lang],Rect2(884,203,464,56 if i==0 else 249),20 if d.en else 23)
	copy.add_theme_font_override("font",preload("res://scripts/bookshop/editions.gd").FACE)
	copy.add_theme_constant_override("line_spacing",5)
	copy.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var links:Array
	match i:
		0:links=[["左侧书架","Left shelf","left"],["右侧书架","Right shelf","right"],["后排书架","Back shelf","rear"],["梯子上方","Top shelf","high"]]
		1:links=[["与一本陌生的书约会","Blind date with a book","blind"],["按心情找一本","Choose by mood","themes"],["小镇印本","Local editions","indie"],["小镇居民推荐","Locals’ Picks","display"]]
		2:links=[["现在就能读","Available to read","index",{"group":"available"}],["全部书目","All titles","index"],["想读","Reading list","index",{"group":"wishes"}],["借阅中的书","On loan","index",{"group":"loans"}]]
		3:links=[["翻开《呐喊》","Open Pride and Prejudice","read","003" if d.en else "007"],["翻开《如何假装读过一本名著》","Open the guide to classics","read","S06"],["我的笔记","My notes","list",{"table":"marks"}]]
		4:links=[["打开书签工坊","Bookmark workshop","box"],["收藏的书签","My bookmarks","list",{"table":"bookmarks"}]]
		5:links=[["写一本新书","Start a book","writing"],["我的作品","My works","list",{"table":"works"}],["第 101 本书","Book 101","writing",{"key":"101"}]]
		6:links=[["收发件","Letters","list",{"table":"outbox"}],["读者推荐册","Readers’ Picks","list",{"table":"recommendations"}],["共创小刊","Community zine","writing",{"zine":true}]]
		7:links=[["回柜台","Visit the counter","counter"],["借阅记录","Loan history","list",{"table":"history"}]]
	for j in links.size():
		var link:Array=links[j]
		var dest:String=link[2]
		var visit:Callable
		if dest=="read":
			if not d.can_read(link[3]):continue
			visit=d.read_book.bind(link[3])
		else:visit=d.go.bind(dest,link[3] if link.size()>3 else {})
		if i==0:
			directions(d,link,j,visit)
			continue
		var btn:Button=d.row("Visit"+dest+str(j),link[lang],469+64*j,visit,true)
		Print.icon(btn,"chevron-right",Rect2(409,9,25,25),Print.GREEN)
		Print.card(btn,Rect2(2,48,436,1),Color("9d6e4b47"))

