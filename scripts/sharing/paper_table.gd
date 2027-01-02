extends Control
## Sharing Week, at Anne's sorting desk. The parent owns closing, history,
## persistence and dispatch. Here, no drop acts on the last hovered object.

const Rules := preload("res://scripts/sharing/paper_rules.gd")
const Art := preload("res://scripts/sharing/art.gd")
const UI := preload("res://scripts/ui/paper_ui.gd")
const Fittings := preload("res://scripts/ui/desk_fittings.gd")
const Writing := preload("res://scripts/rebuild/character_handwriting.gd")
const CAT := preload("res://assets/bookshop/black_cat.png")
const INK_PRINT := preload("res://assets/art/letter_impressions/ink.png")
const INK := Color("4a3932")
const TEAL := Color("275e5c")
const RUST := Color("8b4b34")
const PAGE := Color("fff5df")
const DIM := Color("4c302340")
const TABLE := Rect2(0,0,1500,680)

signal hint(zh:String,en_text:String)
signal changed(data:Dictionary)
signal cue(kind:String)

var _kind := ""
var _en := false
var _data := {}
var _stage:Control
var _targets := {}
var _buttons := {}
var _held := ""
var _picked := ""
var _press := Vector2.ZERO
var _origin := Vector2.ZERO
var _dragging := false
var _damaged := false

const ISSUES := {
	"wide":["纸还露着一截","The letter is still wider than the envelope."],
	"outside":["信纸还在信封外","The letter is still outside its envelope."],
	"address":["窗口里看不见地址","The address isn’t showing yet."],
	"lift":["信封压着纸","Lift off the envelope first."],
	"face":["写着寄语的一面朝上，沿折痕往里折","Turn the note face up to fold along the creases."],
	"inner":["还有唱片没套内袋","There’s still a record without an inner sleeve."],
	"jacket":["还有内袋没装进封套","A sleeve still needs its jacket."],
	"catalogue":["有张唱片的厂牌或编号跟目录不符","A label or number doesn’t match the catalogue."],
	"take_out":["内袋还在封套里","Take the sleeve out of its jacket first."],
	"occupied":["这里已经有一件了","There’s something here already."],
	"diameter":["袋口大小不合","The opening is the wrong size."],
	"empty":["这只内袋是空的","This sleeve is empty."],
	"together":["还有寄件没配上存根","A parcel still needs its slip."],
	"proof":["纸套可能用过，原签或托盘底单上有号码","This wrapper may have been reused. Check the original label or the tray copy."],
	"mismatch":["标签跟实物对不上","This label doesn’t match the item."],
	"loose":["还有徽章没上背卡","A badge is still off its backing."],
	"holes":["针扣两头没对上孔","The ends of a clasp don’t line up with the holes."],
	"short":["彩带还没够到固定带","The ribbon doesn’t reach the tabs."],
	"long":["彩带超出了护边","The ribbon sticks out past the tabs."],
	"back":["针扣朝上了，翻过来才能扣住","The clasp is facing up. Turn the badge over to fasten it."],
	"damaged":["没能照原样摆好，记录还在","I couldn’t lay out the saved pieces. The original record is intact."],
	"invalid":["手里的还没放下","Put the piece back first."]}

func setup(puzzle:String, en:bool, saved:Dictionary) -> void:
	_kind = puzzle
	_en = en
	name = "PaperTable"
	size = TABLE.size
	clip_contents = true
	mouse_filter = MOUSE_FILTER_STOP
	_picked = ""
	_held = ""
	_dragging = false
	var resume := Rules.valid(_kind,saved)
	_damaged = not resume and not saved.is_empty()
	if _damaged:
		_data = saved.duplicate(true)
		if _stage: _stage.hide()
		_issue("damaged")
		return
	_data = Rules.restore(_kind,saved) if resume else Rules.fresh(_kind)
	_build()
	_guide()

func snapshot() -> Dictionary:
	return _data.duplicate(true)

func ready_to_seal() -> bool:
	return _held == "" and not _damaged and Rules.can_seal(_kind,_data)

func explain() -> void:
	if _held != "": _cancel()
	var issue := Rules.problem(_kind,_data)
	if issue != "": _issue(issue)
	else: _guide()

func assist() -> void:
	_cancel()
	if _damaged:
		_issue("damaged")
		return
	if ready_to_seal():
		_guide()
		return
	var solved := Rules.solution(_kind)
	if not Rules.can_seal(_kind,solved): return
	if _kind in ["P06","P06b"]:
		solved.view = _data.view.duplicate()
		solved.proof = int(solved.proof) | int(_data.proof)
		solved = Rules.move(_kind,solved,"check").state
	if not Rules.can_seal(_kind,solved) or solved == _data: return
	_data = solved
	_picked = ""
	_build()
	_guide()
	cue.emit("pin_clasp" if _kind == "P07" else "paper_stop")
	changed.emit(snapshot())

func _text(zh:String, english:String) -> String:
	return english if _en else zh

func _issue(key:String) -> void:
	var pair:Array = ISSUES.get(key,ISSUES.invalid)
	hint.emit(pair[0],pair[1])

func _guide() -> void:
	# Retire the handling hint once the object is secure.
	if (_picked.is_empty() or _kind=="P07") and ready_to_seal():
		match _kind:
			"P04": hint.emit("窗口里只露着地址","Only the address shows through.")
			"P05": hint.emit("三张唱片都在各自的封套里","All three records are in their own jackets.")
			"P06","P06b": hint.emit("三件邮件都找到了原来的存根","Each parcel is back with its slip.")
			"P07": hint.emit("针扣合上了，彩带也没压皱","The pins are fastened and the ribbons lie flat.")
		return
	match _kind:
		"P04":
			if _data.window:
				if _data.fold in ["LR","RL"]:
					hint.emit("窗口里露出来的是哪一面？","Which side shows through the window?")
				else: _issue("wide")
			elif _data.back: hint.emit("寄语在另一面","You’re looking at the back of the note.")
			elif _data.fold in ["LR","RL"]:
				hint.emit("套上信封，看看地址露出来没有","Slip on the envelope to see what shows.")
			else: hint.emit("信封有扇小窗，寄语得藏在里面","The address goes in the window. The note stays private.")
		"P05":
			if _picked.begins_with("Disc"):
				hint.emit("内袋大小得合适","Choose a sleeve that fits.")
			elif _picked.begins_with("Inner"):
				hint.emit("连袋装进封套，想取出唱片就再点内袋","Choose a jacket, or tap the sleeve again to take the record out.")
			elif -1 not in _data.sleeve: hint.emit("对着目录查盘标、内袋和封套","Check each record, sleeve and jacket against the catalogue.")
			elif -1 not in _data.disc: hint.emit("内袋都套好了，还有封套空着","All three records have sleeves. Some jackets are still empty.")
			else: hint.emit("少了内袋，路上容易刮花唱片","Without a sleeve, the record could get scratched in the post.")
		"P06","P06b":
			if _picked != "": hint.emit("放在存根上，再点一次取回","Lay it on a slip. Tap it again to take it back.")
			elif _kind == "P06b": hint.emit("纸带上写的是代交人，纸套可能是旧的","The bands say who handed them in. A wrapper may have been reused.")
			else: hint.emit("纸带散了，三张存根还在","The bands came loose. All three slips are here.")
		"P07":
			if _picked == "Pin2": hint.emit("保护片盖上去，孔眼该对得上","Lay the clear guard over a badge to compare the openings.")
			else: hint.emit("背卡上有针孔，下面能夹住彩带","The backing has pinholes and two tabs for the ribbon.")

func _build(focus_key:="") -> void:
	if is_instance_valid(_stage):
		_stage.hide()
		_stage.queue_free()
	_targets.clear()
	_buttons.clear()
	_stage = _group(self,TABLE)
	match _kind:
		"P04": _letter()
		"P05": _records()
		"P06","P06b": _materials()
		"P07": _rosettes()
	var focus:Control = _targets.get(focus_key,_buttons.get(focus_key))
	if focus and focus.is_inside_tree() and focus.is_visible_in_tree(): focus.grab_focus()

func _change(op:String, i:=-1, j:=-1, at:=Vector2.ZERO, focus_key:="") -> void:
	if _damaged: return
	_cancel()
	var response := Rules.move(_kind,_data,op,i,j,at)
	if response.error != "":
		_issue(response.error)
		cue.emit("paper_stop")
		return
	if response.state == _data:
		if op == "check": hint.emit("这几份核过了","Those slips have already been checked.")
		return
	var previous := _data
	_data = response.state
	if _kind != "P07" or op == "home": _picked = ""
	elif op in ["flip","rotate","place"]: _picked = "Pin%d" % i
	_build(focus_key)
	_animate(op,i,j,previous)
	if op == "check": hint.emit("这几份跟存根都对得上","The parcels on the slips all match.")
	else: _guide()
	if _kind == "P05" and op == "disc": cue.emit("letter_slide")
	elif _kind == "P05" and op == "sleeve": cue.emit("needle_land")
	elif op in ["L","R","flip","open","view","copy"]: cue.emit("paper_fold")
	elif _kind == "P07" and op == "place" and i != 2 and Rules.on_card(_data.pose[i]) != -1:
		cue.emit("pin_clasp")
	else: cue.emit("paper_stop")
	changed.emit(snapshot())

func _group(parent:Control, box:Rect2) -> Control:
	var node := Control.new()
	node.mouse_filter = MOUSE_FILTER_IGNORE
	return UI.place(node,parent,box)

func _image(parent:Control, image:Texture2D, box:Rect2, tint:=Color.WHITE) -> TextureRect:
	var pic := TextureRect.new()
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	pic.texture = image
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	pic.self_modulate = tint
	UI.place(pic,parent,box)
	return pic

# A printed rectangle on an envelope cannot impersonate a window. Keep the
# entire aperture clear even on an antialiased, warm-coloured paper edge.
# All four strips reference the same source, including when it is an atlas.
func _cut(parent:Control, id:String, hole:Rect2, tone:=Color.WHITE) -> void:
	var tex := Art.texture(id)
	var extent := parent.size
	var source := Rect2(hole.position/extent,hole.size/extent)
	if id == "window_envelope":
		# The original stationery has a grey, right-of-centre paper insert.
		# Keep the flap and edges, omitting only that printed insert.
		source = Rect2(.467,.402,.466,.45)
	var dest := _strips(extent,hole)
	var uv := _strips(Vector2.ONE,source)
	for i in 4:
		var section:Rect2 = dest[i]
		var scale_to := section.size/uv[i].size
		var edge := _group(parent,section)
		edge.clip_contents = true
		_image(edge,tex,Rect2(-uv[i].position*scale_to,scale_to),tone)

func _strips(full:Vector2, gap:Rect2) -> Array[Rect2]:
	return [Rect2(0,0,full.x,gap.position.y),
		Rect2(0,gap.end.y,full.x,full.y-gap.end.y),
		Rect2(0,gap.position.y,gap.position.x,gap.size.y),
		Rect2(gap.end.x,gap.position.y,full.x-gap.end.x,gap.size.y)]

func _art(parent:Control, id:String, box:Rect2, shade:=true) -> TextureRect:
	var picture := Art.texture(id)
	if shade: _image(parent,picture,Rect2(box.position + Vector2(2,6),box.size),DIM)
	return _image(parent,picture,box)

func _note(parent:Control, box:Rect2, colour:=PAGE) -> Control:
	UI.paper_leaf(parent,Rect2(box.position + Vector2(2,5),box.size),DIM)
	return UI.paper_leaf(parent,box,colour)

func _ink(parent:Control, words:String, box:Rect2, px:=24, colour:=INK, hand:="") -> Label:
	var face:Font = UI.ACTION_FONT if hand == "" else Writing.font_for(hand,_en)
	var lines := words.split("\n")
	while px > 17:
		var fits := ceilf(face.get_height(px)) * lines.size() <= box.size.y
		for row:String in lines:
			if face.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > box.size.x - 4:
				fits = false
				break
		if fits: break
		px -= 1
	var line := Label.new()
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_theme_font_override("font",face)
	line.add_theme_constant_override("line_spacing",0)
	line.add_theme_color_override("font_color",colour)
	line.add_theme_font_size_override("font_size",px)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI.contain_caption(line,lines.size())
	# Newlines are part of the handwritten layout. A second wrap on a narrow
	# ticket would shift its catalogue number onto the next row.
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.text = words
	UI.place(line,parent,box)
	line.size = box.size
	return line

func _ticket(parent:Control, words:String, box:Rect2, colour:=PAGE, cut:="ticket", px:=22) -> void:
	var slip := Panel.new()
	slip.mouse_filter = MOUSE_FILTER_IGNORE
	slip.add_theme_stylebox_override("panel",Fittings.stock(cut,colour,Vector2.ZERO))
	slip.clip_contents = true
	UI.place(slip,parent,box)
	var inset := 14 if cut == "ticket" else 11
	_ink(slip,words,Rect2(inset,3,box.size.x-inset*2,box.size.y-6),px)

func _button(key:String, words:String, box:Rect2, callback:Callable) -> void:
	var button := UI.paper_action(_stage,words,box,callback)
	button.name = key
	button.accessibility_name = words
	button.clip_text = true
	button.size = box.size
	UI.fit_action(button,24)
	_buttons[key] = button

func _hot(key:String, words:String, box:Rect2, draggable:=false) -> Control:
	var node := Control.new()
	node.name = key
	node.mouse_filter = MOUSE_FILTER_STOP
	node.focus_mode = FOCUS_ALL
	node.accessibility_name = words
	node.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	node.set_meta("can_drag",draggable)
	UI.place(node,_stage,box)
	node.pivot_offset = box.size * .5
	var wash := Panel.new()
	wash.name = "FocusWash"
	wash.mouse_filter = MOUSE_FILTER_IGNORE
	wash.add_theme_stylebox_override("panel",UI.ink_focus(Color("fff3be38")))
	UI.place(wash,node,Rect2(Vector2.ZERO,box.size))
	wash.z_index = 1
	wash.hide()
	node.focus_entered.connect(wash.show)
	node.focus_exited.connect(wash.hide)
	node.gui_input.connect(_item_input.bind(key))
	node.mouse_entered.connect(_hover.bind(key,true))
	node.mouse_exited.connect(_hover.bind(key,false))
	_targets[key] = node
	return node

func _hover(key:String, entering:bool) -> void:
	if _held != "" or not _targets.has(key) or _picked == key: return
	var node:Control = _targets[key]
	node.modulate = Color(1.07,1.07,1.04) if entering else Color.WHITE

func _pick(key:String) -> void:
	var selected := key if _picked != key else ""
	_picked = selected
	_build(key)
	if _picked != "": cue.emit("paper_touch")
	_guide()

func _picked_style(node:Control) -> void:
	if node.name != _picked: return
	node.scale = Vector2(1.035,1.035)
	node.modulate = Color(1.08,1.07,1.02)
	node.z_index = 2

func _cancel() -> void:
	if _held != "" and _targets.has(_held):
		var item:Control = _targets[_held]
		item.position = _origin
		item.z_index = 0
		item.modulate = Color.WHITE
		_picked_style(item)
	_held = ""
	_dragging = false

func cancel_drag() -> bool:
	if _held == "" and _picked == "": return false
	_cancel()
	if _picked != "":
		_picked = ""
		_build()
	_guide()
	return true

func _notification(what:int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_cancel()

func _input(event:InputEvent) -> void:
	if not is_visible_in_tree() or _held == "": return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_cancel()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_cancel()
		get_viewport().set_input_as_handled()

func _gui_input(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _picked != "":
		if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			_picked = ""
			_build()
			_guide()
			accept_event()

func _item_input(event:InputEvent, key:String) -> void:
	if not _targets.has(key): return
	var item:Control = _targets[key]
	if event is InputEventKey:
		if event.pressed and not event.echo and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed:
			if _shortcut(event.keycode,key):
				item.accept_event()
				return
		if event.is_action_pressed("ui_accept") and not event.echo:
			item.accept_event()
			_activate(key)
		return
	if not (event is InputEventMouseButton or event is InputEventMouseMotion): return
	var at:Vector2 = item.get_transform() * event.position
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			item.accept_event()
			_cancel()
			_picked = ""
			_build()
			_guide()
			return
		if event.button_index != MOUSE_BUTTON_LEFT: return
		item.accept_event()
		if event.canceled:
			_cancel()
			return
		if event.pressed:
			_cancel()
			item.grab_focus()
			_held = key
			_press = at
			_origin = item.position
			return
		if _held != key: return
		var moved := _dragging or _press.distance_to(at) > 9.0
		var can_drag := bool(item.get_meta("can_drag"))
		var center := _origin + item.size * .5 + at - _press
		_cancel()
		if moved and can_drag and TABLE.has_point(at):
			_drop(key,at,center)
		elif not moved and Rect2(Vector2.ZERO,item.size).grow(3).has_point(event.position):
			_activate(key)
	elif _held == key:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_cancel()
			return
		if item.get_meta("can_drag") and (_dragging or _press.distance_to(at) > 9):
			if not _dragging: cue.emit("paper_touch")
			_dragging = true
			item.z_index = 8
			item.position = _origin + at - _press
			item.modulate = Color(1.07,1.07,1.04)

func _shortcut(code:Key, key:String) -> bool:
	if code == KEY_ESCAPE: return cancel_drag()
	if _held != "": return false
	if _kind == "P04":
		if code == KEY_F: _change("flip",-1,-1,Vector2.ZERO,"Panel1")
		elif code == KEY_BACKSPACE: _change("window" if _data.window else "open",-1,-1,Vector2.ZERO,"Panel1")
		else: return false
	elif _kind == "P07":
		var active := key if key.begins_with("Pin") else _picked
		if active.is_empty(): return false
		var i := active.right(1).to_int()
		if code == KEY_R: _change("rotate",i,-1,Vector2.ZERO,active)
		elif code == KEY_F and i != 2: _change("flip",i,-1,Vector2.ZERO,active)
		elif code == KEY_BACKSPACE: _change("home",i,-1,Vector2.ZERO,active)
		else: return false
	elif _kind in ["P06","P06b"] and key.begins_with("Item"):
		var i := key.right(1).to_int()
		if code == KEY_F: _change("view",i,-1,Vector2.ZERO,key)
		elif code == KEY_BACKSPACE: _change("link",i,-1,Vector2.ZERO,key)
		else: return false
	else: return false
	return true

func _over(prefix:String, point:Vector2) -> int:
	for key:String in _targets:
		if not key.begins_with(prefix): continue
		var node:Control = _targets[key]
		if Rect2(Vector2.ZERO,node.size).grow(5).has_point(node.get_transform().affine_inverse()*point):
			return key.right(1).to_int()
	return -1

func _activate(key:String) -> void:
	match _kind:
		"P04": _turn_page(key)
		"P05": _spin(key)
		"P06","P06b": _pair(key)
		"P07": _pin_down(key)

func _drop(key:String, at:Vector2, center:Vector2) -> void:
	var i := key.right(1).to_int()
	match _kind:
		"P04":
			if key == "Window":
				if _data.window or _over("Panel",at) == 1: _change("window")
			elif key == "Panel1":
				if _data.fold != "F" and absf(at.x-_press.x) > 65: _change("open")
			elif _over("Panel",at) == 1: _change("L" if i == 0 else "R")
		"P05":
			if key.begins_with("Disc"):
				var pocket := _over("Inner",at)
				if pocket >= 0: _change("disc",i,pocket,at,"Inner%d" % pocket)
				elif _over("Jacket",at) >= 0: _issue("inner")
			elif key.begins_with("Inner"):
				var jacket := _over("Jacket",at)
				if jacket >= 0: _change("sleeve",i,jacket,at,"Jacket%d" % jacket)
				elif _over("Disc",at) >= 0 or at.x < 323: _change("disc",_data.disc.find(i),-1)
			elif key.begins_with("Jacket") and at.x < 670:
				_change("sleeve",_data.sleeve.find(i),-1)
		"P06","P06b":
			if key.begins_with("Item"):
				var slip := _over("Slip",at)
				if slip >= 0: _change("link",i,slip,at,key)
				elif at.y < 315 and at.x < 1070: _change("link",i,-1,at,key)
		"P07":
			if key.begins_with("Pin"): _change("place",i,-1,center,key)

# Cici's public address is repeated on the back of the right wing. Fold
# towards the centre around a vertical crease, never mirror the lettering.
const PAGE_RECT := Rect2(45,186,320,246)
const CENTRE := Rect2(365,186,320,246)
const WALLET := Rect2(1119,186,320,246)

func _third(panel:int) -> Rect2:
	return Rect2(PAGE_RECT.position + Vector2(320*panel,0),PAGE_RECT.size)

func _cat_note(where:Control, id:String) -> void:
	_note(where,Rect2(Vector2.ZERO,PAGE_RECT.size),PAGE if id not in ["plain","cat","repeat"] else Color("f9ebd9"))
	match id:
		"message":
			_image(where,CAT,Rect2(122,25,62,78))
			_ink(where,_text("小猫是成对的。\n帽子可以洗，晾干再戴就好。","The cat clips are a pair.\nYou can wash the hat; just let\nit dry before wearing it."),Rect2(16,100,288,128),24,Color("664b57"),"cici")
		"address","repeat":
			_ink(where,_text("邻镇社区中心\n共享物资柜 收","Community Centre\nShared supplies"),Rect2(42,86,236,74),24,TEAL)
		"signed":
			_ink(where,"Cici",Rect2(66,104,170,73),45,Color("664b57"),"cici")
			_paw(where,Vector2(190,159),46)
		"cat":
			_paw(where,Vector2(92,60),82)
			_paw(where,Vector2(172,125),64)

func _paw(parent:Control, at:Vector2, width:int) -> void:
	var paw_ink := AtlasTexture.new()
	paw_ink.atlas = INK_PRINT
	paw_ink.region = Rect2(39,46,388,353)
	_image(parent,paw_ink,Rect2(at,Vector2(width,width*.91)))

func _letter() -> void:
	var panels := Rules.panels(_data)
	var reverse := bool(_data.back)
	var wide:bool = _data.fold not in ["LR","RL"]
	_ticket(_stage,_text("Cici 的寄语","Cici’s note") + _text("  ·  背面","  ·  Back") if reverse else _text("Cici 的寄语","Cici’s note"), Rect2(386,49,278,58))
	for n in 3:
		if panels[n] == "": continue
		var box := _third(n)
		if n == 1 and _data.fold != "F":
			var count := str(_data.fold).length()
			for layer in count:
				var offset := Vector2(-3,4)*(count-layer)
				_note(_stage,Rect2(box.position+offset,box.size),Color("dbc2a4"))
		var action := _text("展开","Unfold") if n == 1 else _text("往中间折","Fold in")
		if reverse or (n == 1 and _data.fold == "F"): action = _text("翻面","Flip")
		var leaf := _hot("Panel%d" % n,action,box,not reverse and not _data.window)
		_cat_note(leaf,panels[n])
	var word := _text("装入信封","Insert") if not wide else _text("试套窗口","Try the window")
	var window := _hot("Window",_text("取下信封","Remove envelope") if _data.window else word,CENTRE if _data.window else WALLET,true)
	_cut(window,"window_envelope",Rect2(34,81,252,84))
	if _data.window:
		_button("LiftWindow",_text("取下信封","Remove envelope"),Rect2(373,500,304,64),_change.bind("window",-1,-1,Vector2.ZERO,"Window"))
		return
	if not reverse:
		if Rules.FOLD[_data.fold].has("L"):
			_button("FoldLeft",_text("折起左边","Fold left side"),Rect2(80,503,250,58),_change.bind("L",-1,-1,Vector2.ZERO,"Panel1"))
		if Rules.FOLD[_data.fold].has("R"):
			_button("FoldRight",_text("折起右边","Fold right side"),Rect2(720,503,250,58),_change.bind("R",-1,-1,Vector2.ZERO,"Panel1"))
	_button("FlipLetter",_text("翻回正面","Face up") if reverse else _text("翻面","Flip"),Rect2(386,503,278,58),_change.bind("flip",-1,-1,Vector2.ZERO,"FlipLetter"))
	if _data.fold != "F":
		_button("OpenLetter",_text("展开一折","Unfold one side"),Rect2(386,577,278,58),_change.bind("open",-1,-1,Vector2.ZERO,"Panel1"))
	_button("TryWindow",word,Rect2(1156,503,246,58),_change.bind("window",-1,-1,Vector2.ZERO,"Window"))

func _turn_page(key:String) -> void:
	if key == "Window": _change("window",-1,-1,Vector2.ZERO,key)
	elif _data.window: _issue("lift")
	elif _data.back or (key == "Panel1" and _data.fold == "F"):
		_change("flip",-1,-1,Vector2.ZERO,"Panel1")
	elif key == "Panel1": _change("open",-1,-1,Vector2.ZERO,"Panel1")
	else: _change("L" if key == "Panel0" else "R",-1,-1,Vector2.ZERO,"Panel1")

func _hinge(previous:Dictionary, op:String) -> void:
	var opening := op == "open"
	var edge := str(previous.fold).right(1) if opening else op
	var index := 0 if edge == "L" else 2
	if previous.back: index = 2-index
	var from := 1 if opening else index
	var to := index if opening else 1
	var next:Control = _targets.get("Panel%d" % to)
	if not next: return
	var face := _group(_stage,_third(from))
	_cat_note(face,Rules.panels(previous)[from])
	face.pivot_offset.x = 320 if from < to else 0
	face.z_index = 2
	next.pivot_offset.x = 320 if to < from else 0
	var scale_before := next.scale
	next.scale.x = .002
	# The old centre stays visible beneath the moving sheet until it lands.
	var beneath:Control
	if not opening:
		beneath = _group(_stage,CENTRE)
		_cat_note(beneath,Rules.panels(previous)[1])
		beneath.z_index = 0
		next.z_index = 1
		_stage.move_child(beneath,0)
	var motion := _stage.create_tween().set_trans(Tween.TRANS_SINE)
	motion.tween_property(face,"scale:x",.002,.11).set_ease(Tween.EASE_IN)
	motion.tween_callback(face.queue_free)
	motion.tween_property(next,"scale",scale_before,.13).set_ease(Tween.EASE_OUT)
	if beneath: motion.tween_callback(beneath.queue_free)

# Xanni's three loose records and their original inner sleeves. Ordered
# differently on each rail, so moving everything straight across is not enough.
const DISC_IDS := ["disc_wave","disc_night","disc_orange"]
const JACKET_IDS := ["sleeve_wave","sleeve_orange","sleeve_night"]
const RECORDS := [2,0,1]
const POCKETS := [1,2,0]
const JACKETS := [2,1,0]

func _manufacturer(entry:Array) -> String:
	return _text("海浪","Wave") if entry[0] == "wave" else _text("夜窗","Night")

func _size_mark(entry:Array) -> String:
	return str(entry[2]) + "″"

func _sticker(entry:Array) -> String:
	return _manufacturer(entry) + "  " + str(entry[1])

func _record_box(column:int, row:int) -> Rect2:
	return Rect2(7 + 337*column,59+204*row,325,195)

func _records() -> void:
	for n in 3:
		_ticket(_stage,[_text("唱片","Records"),_text("内袋","Sleeves"),_text("封套","Jackets")][n],Rect2(58+337*n,4,224,45),Color("ffe9c8"))
	for row in 3:
		var disc := int(RECORDS[row])
		var pocket := int(POCKETS[row])
		var jacket := int(JACKETS[row])
		var inside := int(_data.disc[disc])
		var under := int(_data.sleeve[pocket])
		var label := _sticker(Rules.DISCS[disc])
		var key := "Disc%d" % disc
		if inside < 0:
			var vinyl := _hot(key,label,_record_box(0,row),true)
			_disc(vinyl,disc)
			_picked_style(vinyl)
		else:
			var stowed := _text("取出","Remove") + "  " + label
			var tab := _hot(key,stowed,_record_box(0,row))
			_ticket(tab,stowed,Rect2(26,68,253,55),Color("e9d8bd"))
		key = "Inner%d" % pocket
		var i:int = _data.disc.find(pocket)
		var pocket_title := _text("内袋 ","Sleeve ") + str(Rules.CATALOGUE[pocket][1]) + "  " + _size_mark(Rules.CATALOGUE[pocket])
		if under < 0:
			var inner := _hot(key,pocket_title,_record_box(1,row),i >= 0)
			_inner(inner,pocket,i)
			_picked_style(inner)
		else:
			var tab := _hot(key,_text("取出内袋","Remove sleeve"),_record_box(1,row))
			_ticket(tab,_text("取出内袋 ","Remove sleeve ") + str(Rules.CATALOGUE[pocket][1]),Rect2(22,68,260,55),Color("e9d8bd"))
		var filled:int = _data.sleeve.find(jacket)
		var outer := _hot("Jacket%d" % jacket,_text("封套 ","Jacket ") + _sticker(Rules.CATALOGUE[jacket]),_record_box(2,row),filled >= 0)
		_outer(outer,jacket,filled)
	_catalogue()

func _disc(where:Control, index:int) -> void:
	var side := 164.0 if Rules.DISCS[index][2] == 12 else 96.0
	var pic := _art(where,DISC_IDS[index],Rect2(Vector2(95,96)-Vector2.ONE*side*.5,Vector2.ONE*side))
	pic.name = "Vinyl"
	var words := _sticker(Rules.DISCS[index]) + "\n" + _size_mark(Rules.DISCS[index])
	_ticket(where,words,Rect2(181,56,139,81),PAGE,"ticket",22)

func _inner(where:Control, pocket:int, disc:int) -> void:
	var side := 177.0 if Rules.CATALOGUE[pocket][2] == 12 else 108.0
	var corner := Vector2(96,97)-Vector2.ONE*side*.5
	if disc >= 0:
		var guide := corner + Vector2(.49,.51)*side
		var vinyl := _art(where,DISC_IDS[disc],Rect2(guide-Vector2.ONE*side*.46,Vector2.ONE*side*.92),false)
		vinyl.name = "Vinyl"
	# The supplied sleeve is cut all the way through. Neither the disc nor
	# the paper needs an opacity change to read the actual centre label.
	_art(where,"inner_sleeve",Rect2(corner,Vector2.ONE*side))
	var entry:Array = Rules.CATALOGUE[pocket]
	var words := _size_mark(entry) + "   ·   " + str(entry[1])
	if disc >= 0: words += "\n" + _sticker(Rules.DISCS[disc])
	_ticket(where,words,Rect2(188,56,132,81),Color("efe3c9"),"ticket",21)

func _outer(where:Control, jacket:int, inner:int) -> void:
	var side := 185.0 if Rules.CATALOGUE[jacket][2] == 12 else 116.0
	var corner := Vector2(98,96)-Vector2.ONE*side*.5
	if inner >= 0:
		var inside := _art(where,"inner_sleeve",Rect2(corner-Vector2(8,0),Vector2.ONE*side*.95))
		inside.name = "Sleeve"
	var cover := _art(where,JACKET_IDS[jacket],Rect2(corner+Vector2(6 if inner >= 0 else 0,0),Vector2.ONE*side))
	cover.name = "Cover"
	var entry:Array = Rules.CATALOGUE[jacket]
	var words := "ABC".substr(jacket,1) + "   " + _size_mark(entry) + "\n" + _sticker(entry)
	if inner >= 0:
		var record:int = _data.disc.find(inner)
		words += "\n" + _text("袋 ","Bag ") + str(Rules.CATALOGUE[inner][1])
		words += "\n" + _text("盘 ","Disc ") + str(Rules.DISCS[record][1])
	_ticket(where,words,Rect2(193,24,131,145),PAGE,"ticket",21)

func _catalogue() -> void:
	var list := _note(_stage,Rect2(1043,24,425,622))
	_ink(list,_text("活动室唱片目录","Activity room records"),Rect2(23,17,375,54),29,TEAL)
	for i in 3:
		var entry:Array = Rules.CATALOGUE[i]
		var jacket:String = [_text("海浪","Waves"),_text("橙色枫叶","Orange leaves"),_text("夜窗","Night window")][i]
		var item := "ABC".substr(i,1) + "    " + jacket + "   ·   " + _size_mark(entry)
		_ink(list,item,Rect2(21,82+i*90,382,42),25)
		_ink(list,_text("厂牌  ","Label   ") + _sticker(entry),Rect2(21,121+i*90,382,37),22,RUST)
	_ink(list,_text("暖灯那张明天寄","Lamplight goes tomorrow"),Rect2(16,356,393,45),22,TEAL)
	_ink(list,_text("四张都能放。\n有喜欢的可以多听几遍。\n封套别扔。","All four are playable.\nGive the ones you like another spin.\nKeep the sleeves."),Rect2(17,419,391,132),25,INK,"Xanni")
	_ink(list,"Xanni",Rect2(250,548,127,49),31,INK,"Xanni")

func _spin(key:String) -> void:
	var i := key.right(1).to_int()
	var index := _picked.right(1).to_int()
	if key.begins_with("Disc"):
		var inner := int(_data.disc[i])
		if inner == -1: _pick(key)
		else: _change("unpack",i,-1,Vector2.ZERO,key)
	elif key.begins_with("Inner"):
		if _picked.begins_with("Disc"): _change("disc",index,i,Vector2.ZERO,key)
		elif _data.sleeve[i] >= 0: _change("sleeve",i,-1,Vector2.ZERO,key)
		elif _picked == key: _change("disc",_data.disc.find(i),-1,Vector2.ZERO,key)
		elif i in _data.disc: _pick(key)
		else: _issue("empty")
	elif key.begins_with("Jacket"):
		if _picked.begins_with("Inner"): _change("sleeve",index,i,Vector2.ZERO,key)
		elif i in _data.sleeve: _change("sleeve",_data.sleeve.find(i),-1,Vector2.ZERO,key)
		elif _picked.begins_with("Disc"): _issue("inner")
		else: _guide()

# These are copies of public items. Only the printed registration data is used.
# Ordinary mail, addresses, the donor ledger and personal replies are untouched.
const SLIP_ORDER := [1,2,0]
const PARCEL_ORDER := [2,0,1]
const MATERIAL_IDS := ["wrapped_book","folded_chart","reading_cards"]
const BLUE := Color("badde6")
const PURPLE := Color("d6c8de")

func _band(i:int) -> String:
	if _kind == "P06":
		if i == 0: return _text("蓝带 · 细纹","Blue · Pinstripe")
		if i == 1: return _text("可展开","Unfolds")
		return _text("纸带已断","Torn band")
	if i == 0: return _text("书店代交","Via bookshop")
	if i == 1: return _text("可展开","Unfolds")
	return _text("社区中心","Community centre")

func _inside(i:int) -> String:
	if _kind == "P06":
		if i == 0: return _text("蓝带 · 细纹","Blue · Pinstripe")
		if i == 1: return _text("折页 · 星空图","Fold-out chart")
		return _text("阅读卡 · 紫纹","Reading cards · Lilac")
	if i == 0: return _text("书店代交","Via bookshop")
	if i == 1: return _text("折页","Fold-out")
	return _text("原签  ","Label  ") + Rules.LABEL

func _item_rect(i:int, slot:int) -> Rect2:
	var col := PARCEL_ORDER.find(i) if slot == -1 else SLIP_ORDER.find(slot)
	return Rect2(61 + 352*col,12,250,209) if slot < 0 else Rect2(72+352*col,464,228,174)

func _slip_rect(slot:int) -> Rect2:
	return Rect2(21+352*SLIP_ORDER.find(slot),311,332,342)

func _materials() -> void:
	for slot in 3:
		var header := "ABC".substr(slot,1)
		var label:String
		var facts:String
		var colour:Color
		if _kind == "P06":
			label = [_text("阅读室","Reading room"), _text("创作室","Art room"), _text("活动室","Activity room")][slot]
			facts = [_text("蓝色细纹带\n硬封书册，夹有书签","Blue pinstripe band\nHardback with bookmark"),_text("蓝色细纹带\n可展开的星空图","Blue pinstripe band\nFold-out star chart"),_text("紫色花纹带\n盒装阅读卡","Lilac patterned band\nBoxed reading cards")][slot]
			colour = BLUE if slot < 2 else PURPLE
		else:
			label = str(Rules.STUBS[slot].ref)
			facts = [_text("书店代交\n折页","Via bookshop\nFold-out"), _text("书店代交\n合页小册","Via bookshop\nBound booklet"), _text("社区中心代交\n折页","Via community centre\nFold-out")][slot]
			colour = Color("f8d6ab")
		var key := "Slip%d" % slot
		var stub := _hot(key,header + "  " + label + "  " + facts,_slip_rect(slot))
		_note(stub,Rect2(Vector2.ZERO,stub.size),PAGE)
		_ticket(stub,header + "     " + label,Rect2(13,11,306,49),colour,"ribbon",25)
		_ink(stub,facts,Rect2(10,65,312,77),24,TEAL)
		var owner:int = _data.to.find(slot)
		if owner >= 0 and (int(_data.checked) & (1 << owner)):
			_ticket(stub,_text("已核","Filed"),Rect2(233,140,91,43),Color("c5d5b9"),"seal",20)
	for item in 3:
		var pos := _item_rect(item,int(_data.to[item]))
		var key := "Item%d" % item
		var description := _inside(item) if _data.view[item] else _band(item)
		var parcel := _hot(key,description,pos,true)
		_parcel(parcel,item)
		_picked_style(parcel)
		var btn_x := 66.0 + 352*PARCEL_ORDER.find(item)
		var caption := _text("翻面","Flip")
		if item == 1: caption = _text("展开","Unfold")
		if _kind == "P06b" and item == 2: caption = _text("看内签","Inside label")
		if _data.view[item]: caption = _text("收好","Fold up") if item == 1 else _text("翻回","Turn back")
		if _data.to[item] >= 0:
			var words := _text("取回  ","Take back  ") + str(item+1) + "\n" + description
			var tag := _hot("Home%d" % item,words,_item_rect(item,-1))
			_ticket(tag,words,Rect2(0,56,250,103),Color("e6d8c2"))
			caption = str(item+1) + "   ·   " + caption
		_button("View%d" % item,caption,Rect2(btn_x,235,240,55),_change.bind("view",item,-1,Vector2.ZERO,"View%d" % item))
	_register()

func _parcel(piece:Control, i:int) -> void:
	var seen := bool(_data.view[i])
	var shape := piece.size
	# The inside of the third handoff is another public folded sheet. A
	# plain sleeve hides it until the original label has actually been read.
	var concealed := i == 2 and not seen
	var image_id:String = MATERIAL_IDS[i]
	if _kind == "P06b" and i == 2: image_id = "folded_chart"
	if concealed:
		var side := shape.y*.79
		var top := Vector2((shape.x-side)*.5,3)
		_note(piece,Rect2(top+Vector2(7,8),Vector2.ONE*(side-14)),Color("e7dbc9"))
		_art(piece,"inner_sleeve",Rect2(top,Vector2.ONE*side))
		if _kind == "P06":
			_ticket(piece,_text("紫纹","Lilac"),Rect2(top+Vector2(-7,side*.27),Vector2(90,38)),PURPLE,"ribbon",19)
		else:
			_ticket(piece,_text("社区中心","Centre"),Rect2(top+Vector2(-4,side*.25),Vector2(120,43)),Color("e7d0a7"),"ribbon",20)
	else:
		var asset := Art.texture(image_id)
		var span := asset.get_size()
		var ratio := minf((shape.x-4)/span.x,(shape.y-41)/span.y)
		var extent := span*ratio
		var top := Vector2((shape.x-extent.x)/2,2)
		if i == 1 and not seen:
			# Only the outer leaf is visible until the chart is unfolded.
			var leaf := _group(piece,Rect2(Vector2((shape.x-extent.x*.32)*.5,2),Vector2(extent.x*.32,extent.y)))
			leaf.clip_contents = true
			_image(leaf,asset,Rect2(Vector2.ZERO,extent))
		else:
			_image(piece,asset,Rect2(top+Vector2(2,5),extent),DIM)
			var image := _image(piece,asset,Rect2(top,extent))
			image.flip_h = seen and i == 0
		if seen and i == 1 and _kind == "P06":
			var flap := _group(piece,Rect2(9,shape.y*.405,shape.x-18,shape.y*.343))
			_note(flap,Rect2(Vector2.ZERO,flap.size))
			_ink(flap,_text("晴天的话可以把图\n拿到外面看看。","Take the chart outside\nif the sky is clear."),Rect2(Vector2(4,0),flap.size-Vector2(8,0)),22,INK,"宇星晴")
	var caption := str(i+1) + "   " + (_inside(i) if seen else _band(i))
	var tint := Color("fce5c6")
	if _kind == "P06":
		if i == 0 or (i == 1 and seen): tint = BLUE
		elif i == 2 and seen: tint = PURPLE
	_ticket(piece,caption,Rect2(2,shape.y-48,shape.x-4,48),tint,"ribbon" if not seen else "ticket",22)

func _register() -> void:
	var slip := _note(_stage,Rect2(1094,29,382,619))
	if _kind == "P06b":
		_ink(slip,_text("交接存根","Handoff slips"),Rect2(17,21,348,60),30,TEAL)
		_ink(slip,_text("代交人不一定是原主\n每件都有交接号","The person who handed it in\nmay not be the donor.\nEach item has its own number."),Rect2(14,86,354,127),24)
		var name_copy := _text("放回底单","Put copy back") if _data.copy else _text("查看托盘底单","Read tray copy")
		var receipt := _hot("Receipt",name_copy,Rect2(1113,262,344,134))
		if _data.copy:
			var copy := _note(receipt,Rect2(0,0,344,134),Color("f7dfb5"))
			_ink(copy,_text("托盘底单  ·  3 号件","Tray copy   ·   Item 3"),Rect2(6,10,332,43),24,RUST)
			_ink(copy,_text("交接号  ","No.   ") + Rules.LABEL,Rect2(6,58,332,55),28,TEAL)
		else:
			_ticket(receipt,_text("签收副本","Receipt copy"),Rect2(27,22,289,68),Color("ebc9aa"))
		_button("ReadCopy",name_copy,Rect2(1134,416,301,62),_change.bind("copy",-1,-1,Vector2.ZERO,"ReadCopy"))
	else:
		_ink(slip,_text("材料登记","Registration"),Rect2(19,29,344,58),30,TEAL)
		_ink(slip,_text("三个房间各收一件\n纸带上还能看清些花纹\n有一件能展开","One item for each room.\nSome bands still have\na pattern on them.\nOne parcel folds out."),Rect2(17,102,348,159),26)
		_ticket(slip,_text("阅读室的附条","Reading room slip"),Rect2(31,287,320,50),BLUE,"ribbon")
		_ink(slip,_text("书签夹在哪本都行。\n我自己最喜欢第三本，\n封面其实不太好看。","Put the bookmarks in\nwhichever books you like.\nThe third one is my favourite,\nalthough the cover isn’t\nmuch to look at."),Rect2(12,343,358,170),24,INK,"Maya")
	_button("CheckSlips",_text("核对已放好的材料","Check placed items"),Rect2(1134,563,301,60),_change.bind("check",-1,-1,Vector2.ZERO,"CheckSlips"))

func _pair(key:String) -> void:
	if key == "Receipt":
		_change("copy",-1,-1,Vector2.ZERO,key)
		return
	var i := key.right(1).to_int()
	var holding := _picked.begins_with("Item")
	if key.begins_with("Home") or (key == _picked and _data.to[i] != -1):
		_change("link",i,-1,Vector2.ZERO,"Item%d" % i)
	elif key.begins_with("Item"):
		if holding and _picked != key and _data.to[i] >= 0:
			_change("link",_picked.right(1).to_int(),_data.to[i],Vector2.ZERO,key)
		else: _pick(key)
	elif key.begins_with("Slip"):
		if holding: _change("link",_picked.right(1).to_int(),i,Vector2.ZERO,key)
		elif i in _data.to: _change("link",_data.to.find(i),-1,Vector2.ZERO,key)
		else: _guide()

# The same fastening template is used for each sample, on card or off it.
# Keep both sides physically legible. The transparent guard is a movable
# inspection aid, never a second required copy of the badge.
func _stud(parent:Control, at:Vector2, open:bool) -> void:
	# Board eyelets are smaller than the clasp. Keep the hole centred on the
	# real needle coordinate, and leave the printed card showing at the corners.
	var eye:=Panel.new()
	eye.mouse_filter=MOUSE_FILTER_IGNORE
	var ferrule:=StyleBoxFlat.new()
	ferrule.bg_color=Color("54362c") if open else Color("fff1cc")
	ferrule.border_color=Color("c59668")
	ferrule.set_border_width_all(4)
	ferrule.set_corner_radius_all(10)
	ferrule.corner_detail=10
	ferrule.shadow_color=Color("804b373c")
	ferrule.shadow_offset=Vector2(0,2)
	ferrule.shadow_size=1
	eye.add_theme_stylebox_override("panel",ferrule)
	UI.place(eye,parent,Rect2(at-Vector2(10,10),Vector2(20,20)))

func _ties(layer:Control, level:int, on_top:bool) -> void:
	for x in [45,111]:
		var tab := Panel.new()
		tab.mouse_filter = MOUSE_FILTER_IGNORE
		var tint := Color("dec29c") if on_top else Color("916d5c")
		tab.add_theme_stylebox_override("panel",Fittings.stock("seal",tint,Vector2.ZERO))
		UI.place(tab,layer,Rect2(x,level-44,54,16 if on_top else 19))

func _rosettes() -> void:
	for j in 3:
		var corner:Vector2 = Rules.CARD[j] - Rules.ANCHOR
		var key := "Backing%d" % j
		var card := _hot(key,_text("背卡 ","Backing ") + "ABC".substr(j,1),Rect2(corner,Rules.ANCHOR*2))
		_art(card,["backing_a","backing_b","backing_c"][j],Rect2(Vector2.ZERO,card.size))
		for hole:Vector2 in Rules.holes(Rules.SPACING[j]): _stud(card,hole,true)
		_ties(card,Rules.HEM[j],false)
		_ticket(_stage,_text("背卡 ","Backing ") + "ABC".substr(j,1),Rect2(corner+Vector2(21,317),Vector2(168,48)))
	_ticket(_stage,_text("保护片","Clear guard"),Rect2(1246,425,208,48),Color("d1e4df"))
	for i in 3:
		var pose:Array = _data.pose[i]
		var center := Rules.position_of(pose)
		var key := "Pin%d" % i
		var names := ["Rae",_text("闹闹","Nao"),_text("保护片","Clear guard")]
		var pin := _hot(key,names[i],Rect2(center-Rules.ANCHOR,Rules.ANCHOR*2),true)
		pin.rotation = int(pose[2])*PI*.5
		if i == 2:
			var tint := Color(1,1,1,.46 if center != Rules.REST[i] else .84)
			_cut(pin,"pin_guard",Rect2(37,65,136,46),tint)
			pin.z_index = 4
			continue
		var badge := "rosette_rae" if i == 0 else "rosette_nao"
		if pose[3]: badge += "_back"
		var slot := Rules.on_card(pose)
		var art := _art(pin,badge,Rules.PRINT[i])
		if pose[3]:
			if slot >= 0:
				art.modulate.a = .72
				# Reproject both holes into the turned sample's local coordinates.
				for hole:Vector2 in Rules.holes(Rules.SPACING[slot]):
					_stud(pin,Rules.ANCHOR+(hole-Rules.ANCHOR).rotated(-pin.rotation),true)
			# Leave the two metal fasteners from the painted reverse exposed.
			# Their ends are already at the physical coordinates in Rules.
		elif slot >= 0 and int(pose[2]) == 0:
			_ties(pin,Rules.HEM[slot],true)
		if key == _picked:
			pin.z_index = 2
			pin.modulate = Color(1.07,1.06,1.04)
	# Always reachable by keyboard, even when the clear sheet covers a sample.
	_button("SelectRae","Rae",Rect2(331,502,168,56),_pick.bind("Pin0"))
	_button("SelectNao",_text("闹闹","Nao"),Rect2(510,502,168,56),_pick.bind("Pin1"))
	_button("SelectGuard",_text("拿保护片","Pick up guard"),Rect2(1224,502,254,56),_pick.bind("Pin2"))
	if _picked == "": return
	var active := _picked.right(1).to_int()
	var label:String = ["Rae",_text("闹闹","Nao"),_text("保护片","Clear guard")][active]
	_ticket(_stage,label,Rect2(341,582,186,55),Color("f7d4b6"),"ribbon",24)
	if active < 2:
		_button("FlipPin",_text("翻面","Flip"),Rect2(566,582,206,57),_change.bind("flip",active,-1,Vector2.ZERO,"FlipPin"))
	_button("TurnPin",_text("旋转","Rotate"),Rect2(792,582,206,57),_change.bind("rotate",active,-1,Vector2.ZERO,"TurnPin"))
	_button("PutBack",_text("放回原处","Put back"),Rect2(1018,582,235,57),_change.bind("home",active,-1,Vector2.ZERO,_picked))

func _pin_down(key:String) -> void:
	var i := key.right(1).to_int()
	if key.begins_with("Pin"):
		if _picked == "Pin2" and i != 2: _change("place",2,-1,Rules.position_of(_data.pose[i]),"Pin2")
		else: _pick(key)
	elif _picked != "":
		_change("place",_picked.right(1).to_int(),i,Vector2.ZERO,key)
	else: _guide()

func _animate(op:String, i:int, j:int, previous:Dictionary) -> void:
	var focus:Control
	if _kind == "P04":
		match op:
			"L","R","open":
				_hinge(previous,op)
				return
			"flip":
				for key:String in _targets:
					if key.begins_with("Panel"): _turn_over(_targets[key])
				return
			"window":
				var window:Control = _targets.Window
				var stop := window.position
				window.position += Vector2(0,68)
				window.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(window,"position",stop,.15)
				return
	elif _kind == "P07":
		focus = _targets.get("Pin%d" % i)
		if op == "rotate":
			var angle := focus.rotation
			focus.rotation -= PI*.5
			focus.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(focus,"rotation",angle,.16)
			return
	elif _kind == "P05":
		var id := "Inner%d" % j if op == "disc" else "Jacket%d" % j
		focus = _targets.get(id)
		if focus:
			var part := focus.get_node_or_null("Vinyl" if op == "disc" else "Sleeve") as Control
			if part:
				var final := part.position
				part.position.x -= 52
				part.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(part,"position",final,.18)
				return
	elif i >= 0:
		focus = _targets.get("Item%d" % i)
	if not focus: return
	if op in ["view","flip"]: _turn_over(focus)
	elif op in ["link","place","home"]:
		focus.modulate.a = .79
		focus.create_tween().tween_property(focus,"modulate:a",1.0,.10)

func _turn_over(node:Control) -> void:
	var size_before := node.scale
	node.scale.x = .12
	node.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE).tween_property(node,"scale",size_before,.18)
