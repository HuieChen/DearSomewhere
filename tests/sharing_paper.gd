extends SceneTree
## Run with --script res://tests/sharing_paper.gd. This scene uses no save
## directory, player profile or audio device. Failure is reflected in the exit code.

const R := preload("res://scripts/sharing/paper_rules.gd")
const Table := preload("res://scripts/sharing/paper_table.gd")
const KINDS := ["P04","P05","P06","P06b","P07"]
const ORDERS := [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]
var passed := 0
var failed := 0
var table:Table
var viewport:SubViewport
var history:Array = []
var signals_seen:Array = []

func _initialize() -> void:
	_run.call_deferred()

func test(ok:bool, why:String) -> void:
	if ok: passed += 1
	else:
		failed += 1
		push_error(why)

func _roundtrip(item:Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(item))

func _rules() -> void:
	for k:String in KINDS:
		var untouched := R.fresh(k)
		test(R.valid(k,untouched) and not R.can_seal(k,untouched),k + " fresh")
		test(not R.can_seal(k,{}),k + " missing data")
		var aid := R.solution(k)
		test(R.can_seal(k,aid) and R.can_seal(k,_roundtrip(aid)),k + " solved and reloaded")
		test(R.restore(k,_roundtrip(aid)) == aid,k + " exact integer restoration")
		test(not R.can_seal("P06b" if k != "P06b" else "P06",aid),k + " wrong desk")
		aid["solved"] = true
		test(not R.can_seal(k,aid),k + " foreign fields not trusted")
	for fold:String in R.STATES:
		for back:bool in [false,true]:
			for window:bool in [false,true]:
				var letter := R.fresh("P04")
				letter.fold = fold
				letter.back = back
				letter.window = window
				test(R.can_seal("P04",letter) == (fold=="LR" and not back and window),"face %s %s %s" % [fold,back,window])
				if window:
					for op:String in ["L","R","flip","open"]:
						test(R.move("P04",letter,op).error=="lift","window holds paper")
				else:
					var other:Dictionary = R.move("P04",letter,"flip").state
					test(R.move("P04",other,"flip").state==letter,"two flips")
					test(R.panels(letter)[0].is_empty() == R.panels(other)[2].is_empty(),"mirror left edge")
					test(R.panels(letter)[2].is_empty() == R.panels(other)[0].is_empty(),"mirror right edge")
					if fold != "F": test(R.move("P04",letter,"open").state.fold == R.UNFOLD[fold],"unfold")
	test(R.move("P05",R.fresh("P05"),"disc",0,1).error=="diameter","12-inch record, 7-inch sleeve")
	test(R.move("P05",R.fresh("P05"),"sleeve",0,0).error=="empty","empty sleeve")
	for inner:Array in ORDERS:
		for casing:Array in ORDERS:
			var discs := R.fresh("P05")
			discs.disc = inner.duplicate()
			discs.sleeve = casing.duplicate()
			test(R.valid("P05",discs) == (inner[0]==0 and casing[0]==0),"all sizes and sleeves")
			test(R.can_seal("P05",discs) == (inner==[0,2,1] and casing==[0,1,2]),"independent inner and jacket")
		for k:String in ["P06","P06b"]:
			for source:int in ([0] if k == "P06" else [0,1,2,3]):
				var item := R.fresh(k)
				item.to = inner.duplicate()
				item.proof = source
				var expected := inner == [0,1,2] if k=="P06" else inner == [1,0,2] and source > 0
				test(R.can_seal(k,_roundtrip(item))==expected,k + " assignments and proof")
				if not expected: test(R.move(k,item,"check").state==item,k + " mismatched group stays editable")
	var book := R.fresh("P06")
	book = R.move("P06",book,"link",0,0).state
	book = R.move("P06",book,"check").state
	test(book.checked==1 and not R.can_seal("P06",book),"partial sign-off")
	var revised:Dictionary = R.move("P06",book,"link",2,0).state
	test(revised.to==[-1,-1,0] and revised.checked==0 and book.checked==1,"replacement releases the old slip without mutating history")
	var bad := R.solution("P06b")
	bad.to = [1,0,2.5]
	test(not R.valid("P06b",bad),"fractions rejected")
	bad.to = [0,0,2]
	test(not R.valid("P06b",bad),"duplicate slip rejected")
	bad.to = [1,0,2]
	bad.proof = 0
	test(not R.valid("P06b",bad),"visible receipt without proof rejected")
	var fits := 0
	for a in 3:
		for b in 3:
			for guard in 3:
				for rae in 4:
					for nao in 4:
						var pins := R.fresh("P07")
						for p in 3:
							var point:Vector2 = R.CARD[[a,b,guard][p]]
							pins.pose[p] = [int(point.x),int(point.y),[rae,nao,0][p],false]
						var ok := R.can_seal("P07",pins)
						if ok: fits += 1
						test(ok == (a==0 and b==1 and rae==0 and nao==0),"card, orientation and reusable guard")
						for p in 2:
							pins.pose[p][3] = true
							test(not R.can_seal("P07",pins),"turn clasp down before fastening")
							pins.pose[p][3] = false
	test(fits == 3,"one pair independent of which card is covered")
	for anchor:Vector2 in R.CARD:
		for direction:Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			test(R.snap(anchor+direction*72,0)==anchor and R.snap(anchor+direction*73,0)!=anchor,"same snap tolerance on all edges")

func _log(data:Dictionary) -> void:
	history.append(data)
	test(R.valid(table._kind,data),"changed only emits a valid snapshot")

func _mount(k:String,en:bool,save:Dictionary={}) -> void:
	if is_instance_valid(table):
		table.hide()
		table.queue_free()
	history.clear()
	table = Table.new()
	viewport.add_child(table)
	table.changed.connect(_log)
	table.cue.connect(func(kind:String): signals_seen.append(kind))
	table.setup(k,en,save)

func _point(key:String) -> Vector2:
	var node:Control = table._targets.get(key,table._buttons.get(key))
	if not node:
		test(false,"missing active surface "+key)
		return Vector2.ZERO
	return node.get_global_transform_with_canvas() * (node.size*.5)

func _mouse(point:Vector2,down:bool,cancel:=false) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = point
	click.global_position = point
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	click.pressed = down
	click.canceled = cancel
	viewport.push_input(click,true)

func _key(code:Key) -> void:
	for pressed:bool in [true,false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = pressed
		viewport.push_input(key,true)

func _visit(key:String,keyboard:=false) -> void:
	if keyboard:
		var node:Control = table._targets.get(key,table._buttons.get(key))
		if node:
			node.grab_focus()
			_key(KEY_ENTER)
		else: test(false,"missing key target "+key)
	else:
		var point := _point(key)
		_mouse(point,true)
		_mouse(point,false)
	await process_frame

func _drag(key:String,target:String,cancel:="",use_motion:=true) -> void:
	var start := _point(key)
	var end := _point(target)
	_mouse(start,true)
	if use_motion:
		var event := InputEventMouseMotion.new()
		event.position = end
		event.global_position = end
		event.relative = end-start
		event.button_mask = 0 if cancel=="lost" else MOUSE_BUTTON_MASK_LEFT
		viewport.push_input(event,true)
	if cancel == "esc": _key(KEY_ESCAPE)
	if cancel == "focus": table.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_mouse(end,false,cancel=="mouse")
	await process_frame

func _layout() -> void:
	for label:Label in table.find_children("*","Label",true,false):
		if not label.is_visible_in_tree(): continue
		var font := label.get_theme_font("font")
		var px := label.get_theme_font_size("font_size")
		for words:String in label.text.split("\n"):
			test(font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x <= label.size.x+1,"label width "+words)
		test(font.get_height(px)*label.text.split("\n").size()<=label.size.y+2,"label height "+label.text)
	for pic:TextureRect in table.find_children("*","TextureRect",true,false):
		if pic.is_visible_in_tree(): test(pic.texture!=null and pic.texture.get_width() > 1,"painted texture")

func _input_test(k:String,en:bool) -> void:
	_mount(k,en)
	await process_frame
	_layout()
	var original := table.snapshot()
	var pair:Array = {"P04":["Panel0","Panel1"],"P05":["Disc0","Inner0"],"P06":["Item0","Slip0"],"P06b":["Item0","Slip1"],"P07":["Pin0","Backing0"]}[k]
	for cancel:String in ["esc","focus","lost","mouse"]:
		await _drag(pair[0],pair[1],cancel)
		test(history.is_empty() and original==table.snapshot(),k + " cancellation " + cancel)
	match k:
		"P04":
			await _visit("FlipLetter",true)
			test(table.snapshot().back,"back preview")
			await _visit("FlipLetter",true)
			await _visit("FoldRight")
			await _visit("FoldLeft")
			await _visit("TryWindow",true)
			test(not table.ready_to_seal() and R.problem(k,table.snapshot())=="address","decoration at the window")
			await _visit("LiftWindow")
			await _visit("OpenLetter")
			await _visit("OpenLetter")
			await _drag("Panel0","Panel1","",false)
			await _visit("FoldRight",true)
			await _visit("TryWindow")
		"P05":
			await _drag("Disc0","Inner1")
			test(history.is_empty(),"wrong diameter leaves the record in hand")
			for i in 3:
				var j:int = [0,2,1][i]
				await _drag("Disc%d" % i,"Inner%d" % j,"",i!=0)
				await _visit("Inner%d" % j,true)
				await _visit("Jacket%d" % j,true)
		"P06","P06b":
			for i in 3:
				var j:int = i if k == "P06" else [1,0,2][i]
				await _drag("Item%d" % i,"Slip%d" % j)
				if i == 0: await _visit("CheckSlips",true)
			test(table.snapshot().checked == 1,"partial checks survive later placements")
			if k == "P06b":
				test(not table.ready_to_seal(),"paper band alone is not proof")
				await _visit("ReadCopy" if en else "View2",true)
				_layout()
				await _visit("ReadCopy" if en else "View2",true)
		"P07":
			await _drag("Pin0","Backing2")
			await _visit("FlipPin",true)
			await _visit("TurnPin")
			await _visit("PutBack")
			_mount(k,en)
			await process_frame
			await _drag("Pin0","Backing0")
			await _visit("Pin1",true)
			await _visit("Backing1",true)
			await _drag("Pin2","Backing1")
	_layout()
	test(table.ready_to_seal(),k + " completed by inputs")
	test(not history.is_empty() and history.back()==table.snapshot(),k + " only commit on release")
	var done := table.snapshot()
	_mount(k,en,_roundtrip(done))
	test(table.ready_to_seal() and history.is_empty() and table.snapshot()==done,k + " reload has no extra move")
	_mount(k,en,original)
	test(not table.ready_to_seal(),k + " undo")
	table.assist()
	test(table.ready_to_seal() and history.size()==1,k + " help follows real rules")
	await process_frame

func _run() -> void:
	_rules()
	viewport = SubViewport.new()
	viewport.disable_3d = true
	viewport.size = Vector2i(1500,680)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	for en:bool in [false,true]:
		for k:String in KINDS:
			await _input_test(k,en)
	for signal_name:String in ["paper_touch","paper_stop","paper_fold","pin_clasp","letter_slide","needle_land"]:
		test(signal_name in signals_seen,"cue "+signal_name)
	viewport.queue_free()
	await process_frame
	print("SHARING_PAPER ",passed," passed, ",failed," failed")
	quit(0 if failed==0 else 1)
