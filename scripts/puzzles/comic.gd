extends "res://scripts/puzzles/leaf.gd"
## S1. Raccoon's hypothetical shift and lunch stories, drawn on the application insert.
const Plot := preload("res://scripts/puzzles/comic_rules.gd")
const Stage := preload("res://scripts/puzzles/comic_art.gd")
const Pen := preload("res://scripts/rebuild/character_handwriting.gd")
const LOCATIONS := {
	"post":["邮局值班","Post duty"], "hire":["餐车招聘","Hiring"],
	"key":["餐车交接","Cover shift"], "night":["餐车晚班","Night shift"],
	"bag":["邮局交接","Lunch bag"], "beach":["海边午餐","Picnic"],
	"blame":["邮局评理","Accuse"], "show":["出示照片","Show photo"],
	"":["",""], "r":["小浣熊","Raccoon"], "g":["海鸥","Gull"],
	"lens":["拍立得","Camera"], "pair":["同框","Both"]
}
const LINES := {
	"waiting":["谁先来？","Who’s coming?"],
	"no_scene":["选一张场景贴进来","Pick a backdrop."],
	"no_gull":["信袋呢？跑腿的呢？","One bag. No courier."],
	"no_boss":["老大还没来？","Where’s the boss?"],
	"reversal":["餐车听你的，邮局听我的！","Your kitchen. My mail!"],
	"no_shift":["你管餐车，我可没上班。","Your truck. I’m off duty."],
	"double_boss":["怎么哪儿都是你管我？","You’re my boss here too?"],
	"letters_only":["信送完了，午饭呢？","Mail’s out. Any lunch?"],
	"on_duty":["今天还得送信呢。","Still on mail duty today."],
	"overqualified":["带着店钥匙来应聘？","Applying with the shop key?"],
	"owner_away":["老板去采购了，晚班再来。","She’s out. Try the night shift."],
	"small_apron":["给尾巴也留个洞啊！","Where does my tail go?"],
	"hired_gull":["我来应聘，管饭吗？","Does the job include lunch?"],
	"hired_both":["两位都来应聘？","Two applicants?"],
	"already_hired":["已经登记过了呀。","You already signed up."],
	"key_returned":["老板回来了，钥匙还她。","She’s back. Key, please."],
	"one_key":["店里只有一把钥匙。","Only one key to the truck."],
	"unhired":["先应聘，才能代班。","Apply before taking the key."],
	"tug_of_war":["两位帮工，只能留一位。","Two helpers. One key."],
	"big_key":["这把钥匙比我尾巴还重。","Heavier than my tail!"],
	"bell":["老板去采购，今天听我的！","She’s out. I’m in charge!"],
	"one_rag":["一块抹布，谁说了算？","One rag. Who’s in charge?"],
	"empty_counter":["拿钥匙的没来。","Who’s got the key?"],
	"solo":["我管谁？管盘子？","Just me and the dishes?"],
	"wipe":["老大，桌子还没擦呢。","Boss, you missed a spot."],
	"dishes":["海鸥，盘子归你啦！","Gull, you’re on dishes!"],
	"no_refill":["空袋子可变不出午饭。","It won’t refill itself."],
	"delivered":["午饭已经交给海鸥了。","Gull has the bag already."],
	"empty_desk":["谁来送午饭？","Who’s bringing lunch?"],
	"packed":["包好了，等海鸥来取。","All packed. Where’s Gull?"],
	"handover":["拿稳了，里面有三明治。","Careful with that sandwich."],
	"crumbs":["还剩一粒面包屑。","One last crumb."],
	"alone":["海鸥和它的午饭呢？","Where’s Gull with lunch?"],
	"no_food":["空着手来野餐？","A picnic with no lunch?"],
	"bite_r":["你看那边！……啊呜。","Look over there! … Chomp."],
	"bite_g":["趁老大没来，先吃一口。","A bite before the boss arrives."],
	"no_witness":["得叫上另一位。","We need the other one."],
	"where":["午饭呢？明明还没吃。","Lunch? Nobody’s eaten yet."],
	"again":["这话你刚才说过啦！","You said that already!"],
	"accuse":["小浣熊：海鸥，是你吃的吧！","Raccoon: Gull ate it!"],
	"caught":["你嘴边还有面包屑。","Crumbs on your beak."],
	"no_accusation":["我还什么都没说呢。","I haven’t accused anyone."],
	"sorry":["小浣熊：是我吃的，对不起。","Raccoon: It was me. Sorry."],
	"beak":["这张嘴是你的呀，海鸥。","That’s your beak, Gull."],
	"portrait":["只拍到了交接，没拍到吃。","That’s the handoff, not the bite."],
	"glare":["瞪得挺凶，没拍到吃。","A fierce stare. No bite."],
	"no_picture":["相纸还是空白的。","No picture yet."],
	"no_proof":["照片里可没人吃东西。","Nobody’s eating in that one."]
}
const PINE := Color("28574e")
const RUSSET := Color("833e2e")
var _chosen := ""
var _pulse := 0.0
var _changed_panels: Array[int] = []
var _changed := -1
var _film: SubViewport
var _negative: Control
var _exposure := {}

func reset_transient() -> void:
	_chosen = ""
	_changed_panels.clear()
	_pulse = 0.0

func _page_no() -> int:
	return 1 if int(d.get("chapter",0)) == 1 else 0

func _panels() -> Array:
	var row: Variant = d.get("row"+str(_page_no()),[])
	if row is Array and row.size() == 4 and row.all(func(p): return p is Dictionary):
		return row.duplicate(true)
	var board := [Plot.panel("",0)]
	for i in 3: board.append(Plot.panel("",0))
	return board

func _camera_index() -> int:
	return int(d.get("photo_at",-1)) if _page_no() == 1 else -1

func _replay() -> Dictionary:
	return Plot.play(_page_no(),_panels(),_camera_index())

func _words(pair: Array) -> String:
	return tr2(pair[0],pair[1])

func prompt() -> String:
	if _page_no() == 0:
		return tr2("排出海鸥当上餐车代班的经过。晚班小浣熊听它的，回到邮局正好相反。","Gull gets the truck key and directs Raccoon at night. At the post office their roles reverse.")
	return tr2("排好午餐前后的四格。相机只能拍一次，要拍到谁偷吃，才能替海鸥洗清冤枉。","Put the lunch story in order. You have one photo to prove who ate the sandwich.")

func _process(delta: float) -> void:
	if _pulse > 0:
		_pulse = maxf(0,_pulse - delta / .33)
		queue_redraw()

# One reusable print plate. Re-expose only if the facts inside the chosen
# frame changed. A camera on the reveal itself can't photograph its own print.
func _print_photo(frame: Dictionary) -> Texture2D:
	if frame.is_empty(): return null
	if _film == null:
		_film = SubViewport.new()
		_film.size = Vector2i(460,180)
		_film.disable_3d = true
		_film.gui_disable_input = true
		_negative = Control.new()
		_negative.size = Vector2(460,180)
		_negative.draw.connect(_expose)
		_film.add_child(_negative)
		add_child(_film)
	if _exposure != frame:
		_exposure = frame
		_negative.queue_redraw()
		_film.render_target_update_mode = SubViewport.UPDATE_ONCE
	return _film.get_texture()

func _expose() -> void:
	Stage.draw_panel(_negative,_exposure,0)

func _frame_rect(i: int) -> Rect2:
	return Rect2(22+(i%2)*486,10+floori(i/2.0)*263,468,247)

func _caption(box: Rect2, line: String) -> void:
	var face: Font = Pen.font_for("小浣熊",english)
	var px := 25
	while px > 18 and face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > box.size.x: px -= 1
	var baseline := box.get_center().y + (face.get_ascent(px) - face.get_descent(px)) * .5
	draw_string(face,Vector2(box.position.x,baseline),line,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,px,Color("4c392d"))

func paint() -> void:
	var story := _replay()
	var photo := _print_photo(story.photo)
	var chapter := _page_no()
	for i in 4:
		var frame: Dictionary = story.frames[i]
		var card := _frame_rect(i)
		var pos := card.position
		var lift := _pulse if i in _changed_panels else 0.0
		var pulse := sin(lift * PI)
		sheet(card,Color("fff3d7"))
		ink(Rect2(pos+Vector2(5,1),Vector2(37,29)),str(i+1),24,RUSSET)
		ink(Rect2(pos+Vector2(64,0),Vector2(340,31)),_words(LOCATIONS[frame.place]),23,PINE)
		Stage.draw_panel(self,frame,pulse,photo if i>_camera_index() else null,pos+Vector2(4,31),lift*lift)
		if frame.cast == 0 and frame.place.is_empty():
			for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
				var along: Vector2 = Vector2.ONE - corner*2
				var mark: Vector2 = pos + Vector2(20,47) + corner*Vector2(428,148)
				draw_line(mark,mark+Vector2(0,along.y*18),Color("a88562"),2.0)
				draw_line(mark,mark+Vector2(along.x*18,0),Color("a88562"),2.0)
			ink(Rect2(pos+Vector2(104,94),Vector2(260,52)),tr2("＋ 贴入场景","＋ Add a scene"),23,Color("65432f"))
		elif frame.cast == 0:
			var badge := Rect2(pos+Vector2(106,95),Vector2(256,51))
			sheet(badge)
			ink(badge,tr2("＋ 贴入角色","＋ Add an animal"),23)
		if _camera_index() == i:
			draw_texture_rect_region(Stage.CAMERA,Rect2(pos+Vector2(406,3),Vector2(55,45)),Stage.CASE)
		if not frame.place.is_empty() or frame.cast:
			_caption(Rect2(pos+Vector2(10,210),Vector2(448,36)),_words(LINES[frame.action]))
		var border := PINE if held != "" and card.has_point(pointer) else Color("805534")
		draw_rect(Rect2(pos+Vector2(4,31),Vector2(460,180)),border,false,2.5,true)
		hot("frame"+str(i),card,true)
	_palette(chapter,photo)
	var end := Rect2(654,541,320,56)
	if story.won:
		sheet(end,Color("d6e7cf"))
		ink(end,tr2("下一页  →","Next page  →") if chapter == 0 else tr2("收好漫画","Keep the comic"),26,PINE)
		hot("keep",end)
	if chapter == 1:
		sheet(Rect2(23,541,221,56))
		ink(Rect2(23,541,221,56),tr2("←  上一页","←  First page"),23)
		hot("prev",Rect2(23,541,221,56))
	var title := tr2("一    明明都是老板","I    Two bosses") if chapter == 0 else tr2("二    被抓现行","II    Caught in the act")
	_caption(Rect2(247,543,399,51),title)
	_drag_cutout(story,photo)

func _palette(chapter: int, photo: Texture2D) -> void:
	ink(Rect2(1000,6,384,41),tr2("拖入场景，再放角色","Place scenes, then animals") if chapter==0 else tr2("排好场景，再放相机","Order scenes, then add a camera"),24,PINE)
	ink(Rect2(1000,48,384,35),tr2("同一张再点可取下，拖格子互换","Repeat to remove · Drag to swap") if chapter==0 else tr2("角色会跟来，也能单独换掉","Both join in. Tap to change the cast."),20)
	var places: Array = Plot.SHIFT if chapter == 0 else Plot.LUNCH
	for i in 4:
		var rect := Rect2(1010+(i%2)*186,97+floori(i/2.0)*115,174,104)
		var place: String = places[[0,3,1,2][i]]
		_sticker(rect,place)
		Stage.sticker(self,place,Rect2(rect.position+Vector2(8,7),Vector2(158,60)))
	# Keep both original actors available. A pair is two ordinary cast bits in the save.
	var actors := ["r","g"] if chapter == 0 else ["r","pair","g"]
	var stride := 186 if chapter == 0 else 124
	for i in actors.size():
		var rect := Rect2(1010+i*stride,334,stride-12,132)
		_sticker(rect,actors[i])
		_cast_sticker(rect,actors[i])
	if chapter == 0:
		ink(Rect2(1010,480,364,48),tr2("点一格，看看谁在管谁","Tap a panel to check their roles"),21,PINE)
		draw_texture_rect(Stage.KEY,Rect2(1158,530,65,45),false)
	else:
		var lens := Rect2(1010,481,145,116)
		_sticker(lens,"lens")
		draw_texture_rect_region(Stage.CAMERA,Rect2(1045,492,77,63),Stage.CASE)
		var print_at := Vector2(1168,487+(_pulse*17 if _camera_index() == _changed else 0.0))
		sheet(Rect2(print_at,Vector2(200,99)),Color("fff9e5"))
		var print_frame := Rect2(print_at+Vector2(6,6),Vector2(188,74))
		if photo: draw_texture_rect(photo,print_frame,false)
		else: ink(print_frame,tr2("还没拍","No photo yet"),21)

func _cast_sticker(box: Rect2, actor: String) -> void:
	if actor == "pair":
		Stage.cutout(self,Plot.R,Rect2(box.position+Vector2(5,22),Vector2(56,58)))
		Stage.cutout(self,Plot.G,Rect2(box.position+Vector2(48,26),Vector2(56,56)))
	else:
		Stage.cutout(self,Plot.R if actor == "r" else Plot.G,Rect2(box.position+Vector2(box.size.x/2-50,8),Vector2(100,83)))

func _sticker(box: Rect2, key: String) -> void:
	var picked := key == _chosen or held == key
	sheet(box,Color("d4e5ce") if picked else Color("ffefcc"))
	if picked: draw_rect(box.grow(-3),PINE,false,2.5,true)
	ink(Rect2(box.position+Vector2(6,box.size.y-37),Vector2(box.size.x-12,34)),_words(LOCATIONS[key]),23)
	hot(key,box,true)

func shadow_enabled() -> bool: return false

func _drag_cutout(story: Dictionary, photo: Texture2D) -> void:
	if held.is_empty(): return
	var idx := _index(held)
	if idx < 0: return
	var lifted: Rect2 = _hits[idx].rect
	lifted.position += pointer-grab
	sheet(lifted,Color("fff1ca"))
	if held.begins_with("frame"):
		var frame: Dictionary = story.frames[int(held.right(1))]
		Stage.draw_panel(self,frame,0,photo,lifted.position+Vector2(4,31))
		if not frame.place.is_empty():
			ink(Rect2(lifted.position,Vector2(468,31)),_words(LOCATIONS[frame.place]),22)
			_caption(Rect2(lifted.position+Vector2(10,210),Vector2(448,36)),_words(LINES[frame.action]))
		return
	if held in ["r","g","pair"]:
		_cast_sticker(lifted,held)
	elif held == "lens":
		draw_texture_rect_region(Stage.CAMERA,Rect2(lifted.position+Vector2(34,11),Vector2(77,63)),Stage.CASE)
	else:
		Stage.sticker(self,held,Rect2(lifted.position+Vector2(8,7),Vector2(158,60)))
	ink(Rect2(lifted.position+Vector2(6,lifted.size.y-37),Vector2(lifted.size.x-12,34)),_words(LOCATIONS[held]),23)

func _role(actor: int, props: Dictionary) -> String:
	if props.key == actor: return tr2("代班","in charge")
	if int(props.hired) & actor: return tr2("帮工","helper")
	return tr2("未上工","off duty")

func _inspect(frame: Dictionary) -> void:
	if frame.cast == 0 or frame.place.is_empty():
		note(tr2("先点右边的贴纸，再点这里。","Pick a sticker on the right, then tap here."))
	elif _page_no() == 0:
		note(tr2("邮局归小浣熊管。餐车里，小浣熊%s，海鸥%s。","Raccoon runs the post. At the truck, Raccoon is %s and Gull is %s.") % [
			_role(Plot.R,frame.props),_role(Plot.G,frame.props)])
	else:
		note(_words(LINES[frame.action]))

func act(key: String, at: Vector2, drag: bool) -> void:
	if key == "keep" and _replay().won:
		_chosen = ""
		if _page_no() == 0:
			d.chapter = 1
			note("","flip")
		else: solve(tr2("两页漫画都画好了。","Both comic strips are finished."))
		return
	if key == "prev":
		_chosen = ""
		d.chapter = 0
		note("","flip")
		return
	var landing := target(at) if drag else key
	if not landing.begins_with("frame"):
		if drag:
			if key in LOCATIONS: _chosen = key
			note(tr2("贴在四格里就好。","Drop it inside one of the four panels."))
		elif key in LOCATIONS:
			_chosen = "" if _chosen == key else key
			note("" if _chosen.is_empty() else tr2("把「%s」贴在哪一格？","Which panel gets “%s”?") % _words(LOCATIONS[key]))
		return
	var i := int(landing.right(1))
	var sticker := key if drag else _chosen
	if sticker in Plot.LUNCH or sticker == "lens":
		if _page_no() != 1: sticker = ""
	elif sticker in Plot.SHIFT and _page_no() != 0: sticker = ""
	var row := _panels()
	var snap := _camera_index()
	if sticker.begins_with("frame") and sticker != landing:
		var j := int(sticker.right(1))
		var old: Dictionary = row[i]
		row[i] = row[j]
		row[j] = old
		if snap == i: snap = j
		elif snap == j: snap = i
	elif sticker == "lens":
		snap = -1 if i == snap and not drag else i
	elif sticker == "pair" and _page_no() == 1:
		row[i].cast = 0 if int(row[i].cast) == Plot.BOTH else Plot.BOTH
	elif sticker in ["r","g"]:
		var bit := Plot.R if sticker == "r" else Plot.G
		row[i].cast = int(row[i].cast) ^ bit
	elif not sticker.is_empty() and sticker in LOCATIONS:
		if _page_no()==1 and row[i].place=="" and int(row[i].cast)==0:
			row[i].cast=Plot.BOTH
		row[i].place = "" if row[i].place == sticker else sticker
	else:
		_inspect(_replay().frames[i])
		return
	_apply(row,snap,i)

func _apply(row: Array, snap: int, i: int) -> void:
	_chosen = ""
	var old := _replay()
	d["row"+str(_page_no())] = row
	if _page_no() == 1: d.photo_at = snap
	_changed = i
	_pulse = 1
	var updated := _replay()
	_changed_panels.clear()
	for index in 4:
		if old.frames[index] != updated.frames[index]: _changed_panels.append(index)
	var shutter:bool = not updated.photo.is_empty() and updated.photo != old.photo
	if updated.won:
		note(tr2("两份差事，两位老大。翻页试试下一出！","Two jobs, two bosses. Turn the page!") if _page_no() == 0 else tr2("有照片为证。可以收好漫画了。","Proof at last. You can keep the comic now."),"camera" if shutter else "stamp")
	elif old.won:
		note(tr2("结尾变了！想拿回上一版，可以撤销。","A different ending! Undo to get the old one back."),"camera" if shutter else "flip")
	elif shutter:
		var shot:Dictionary=updated.photo
		note(tr2("洗出来的照片里没拍到偷吃。再选一格。","The print missed the bite. Move the camera.") if shot.action!="bite_r" else tr2("照片里有面包屑。谁还没看到它？","Crumbs in the picture. Who still needs to see it?"),"camera")
	elif updated.frames[i].action in ["unhired","no_food","no_picture","no_witness","tug_of_war","no_accusation","no_scene"]:
		note(_words(LINES[updated.frames[i].action]))
	elif updated.frames[i].action == "bell":
		note("","bell")
	else: note("","paper")

func hints() -> Array:
	if _page_no() == 0:
		return [
			tr2("邮局和餐车，谁说了算？点一格看看各自的差事。","Tap a panel. Who is in charge at each workplace?"),
			tr2("先应聘才能接钥匙。交接两次，老板就回来了。","Only a helper can take the key. A second handover gives it back."),
			tr2("海鸥应聘再接班，晚班雇小浣熊，最后一起回邮局。","Hire Gull, give Gull the key, then put both on nights and back on mail.")]
	return [
		tr2("小浣熊为什么肯认错？谁能证明它吃了午饭？","What could prove who ate lunch?"),
		tr2("相机只拍它所在的那一格。仔细看印出来的照片。","The camera only captures its own panel. Check the print."),
		tr2("两人交接，海边拍下偷吃，再评理，最后亮照片。","Both in each panel. Bag, picnic with camera, accusation, then photo.")]

func assist() -> void:
	if _replay().won:
		act("keep",Vector2.ZERO,false)
		return
	# The worked example is only for the opt-in assistance. Acceptance is
	# always computed from the cast, props and the current sequence of events.
	var row := _panels()
	var sample := ["hire","key","night","post"] if _page_no() == 0 else Plot.LUNCH
	for i in 4:
		var actors := Plot.G if _page_no() == 0 and i < 2 else Plot.BOTH
		var next := Plot.panel(sample[i],actors)
		if row[i].get("place","") != next.place or int(row[i].get("cast",0)) != actors or (_page_no() == 1 and i == 1 and _camera_index() != 1):
			row[i] = next
			_apply(row,1 if _page_no() == 1 and i == 1 else _camera_index(),i)
			return
