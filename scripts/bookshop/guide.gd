extends RefCounted
## A small folded directory. Nothing here records a quest or opens a modal on entry.
const Print=preload("res://scripts/bookshop/print.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")

static func tent(game:Control,open:Callable)->void:
	var button:=Button.new()
	button.name="ShopGuide"
	button.flat=true
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.accessibility_name=game._tr("书店导览","Shop guide")
	button.tooltip_text=button.accessibility_name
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
	Print.icon(button,"map",Rect2(20,21,26,26),Color("874e34"))
	var caption:=Print.print_on(button,button.accessibility_name,Rect2(47,12,101,42),19,Color("334735"))
	caption.autowrap_mode=TextServer.AUTOWRAP_OFF
	var font:=caption.get_theme_font("font")
	for px in range(19,13,-1):
		caption.add_theme_font_size_override("font_size",px)
		if font.get_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x<=caption.size.x:break
	button.mouse_entered.connect(func():paper.modulate=Color(1.07,1.06,1.03))
	button.mouse_exited.connect(func():paper.modulate=Color.WHITE)
	button.pressed.connect(open)

# The first leaf is a map in words. A single click takes the reader to any section.
const TOPICS:=[
	["书架在哪里","Around the room","左边是文学、哲学和谈生死的书。右边有推理、漫画、日常和幻想。想找女性写作、身份、艺术与战争，去看后排。够不着的那几本，梯子就在旁边。","Left for literature, philosophy, life and death. Right for mysteries, comics, everyday life and fantasy. Look along the back wall for women’s writing, identity, art and war. Use the ladder for the top shelf."],
	["镇上人在读什么","Neighbours’ picks","中间那几本包得严严实实，连书名也藏起来了。先读纸笺，凭一句喜欢的话挑一本。拆开后翻到纸笺背面，还可以写下自己的读后感。","On the centre shelf, pick a wrapped book by a neighbour’s note. Unwrap it, turn the note over and add a few words of your own."],
	["找书和借书","Find and borrow","书名只记得一半也能查。索引里选「现在就能读」，就能找到有货的书。借第一本时，在借书证上写个称呼，盖个章就好。已售罄的书可以先记在「想读」里。","Part of a title will do. Choose Available to read to see what’s in stock. For your first loan, write a name on your card and stamp it. Save sold-out books to your reading list."],
	["翻页和做笔记","Read and annotate","用滚轮或方向键翻页，点页码下的细线可以跳读。想记下一句话，就拖过那行字，打开左边的「笔记与设置」。右下角能调字号，影印本点书页就能放大。","Turn with the wheel or arrow keys. Click the line below the page number to skip ahead. Select a passage, then open Tools to save it. Resize type at the bottom right, or tap a scanned page to enlarge it."],
	["做一枚书签","Make a bookmark","可以挑张现成的，也可以自己裁纸、画画、盖章。打过孔才穿得进绳子。要夹在某一页，先翻到那页，再打开书签册。点露在书边的标签就能翻回来。","Pick a design or draw, stamp and cut your own. Punch a hole before threading it. To keep a page, open Bookmarks while reading. Tap the tab to return."],
	["写书和装订","Write and bind","名字自己起，署名可以空着。写好一页就添下一页，也可以调换顺序。预览过再装订，旧版仍在。想把不同日子写的字留在一起，就放进第 101 本书。","Give your book a title. You can leave the byline blank. Add or rearrange pages, then preview and bind it. Your old edition stays on the shelf. Book 101 keeps writing from different days together."],
	["柜台上的信","Letters at the counter","在收发件里写一封信，挑一枚自己做的书签夹进去。信和小刊的草稿都留在这里，不会寄出去。读者推荐册也只收你自己写的推荐。","Compose a letter at the counter and enclose a bookmark you made. Letters, zine drafts and your own recommendations stay on this device."],
	["下次再来","Your next visit","借过的书、笔记和书签收在柜台。读到一半，合上就好，下次还能接着读。猫喜欢被摸摸头，音量也在柜台调。故事结束后，主菜单里还有「再待一会儿」。","Close a book whenever you like. Your place, notes, loans and bookmarks are kept at the counter. Try petting the cat’s head. The counter controls its volume. After the story, choose Stay a Little Longer."]
]

static func draw(d)->void:
	var i:=int(d.route.get("topic",0))
	var lang:=int(d.en)
	d.head(d.L("书店导览","Shop guide"),TOPICS[i][lang])
	for j in TOPICS.size():
		var btn:Button=d.row("GuideTopic"+str(j),TOPICS[j][lang],217+j*65,func():
			d.route.topic=j
			d.cue.emit("journal_turn")
			d.draw_page())
		btn.add_theme_color_override("font_color",d.RUST if j==i else d.GREEN)
		btn.add_theme_font_size_override("font_size",23 if j==i else 20)
		if i==j:
			Print.icon(btn,"bookmark",Rect2(393,6,32,32),Print.RED)
			Print.card(btn,Rect2(-17,5,5,35),Print.RED,1)
		Print.card(btn,Rect2(2,48,436,1),Color("9d6e4b47"))
	var copy:Label=d.label(TOPICS[i][2+lang],Rect2(884,203,464,249),20 if d.en else 23)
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
		var btn:Button=d.row("Visit"+dest+str(j),link[lang],469+64*j,visit,true)
		Print.icon(btn,"chevron-right",Rect2(409,9,25,25),Print.GREEN)
		Print.card(btn,Rect2(2,48,436,1),Color("9d6e4b47"))

