extends Control
## A quick diversion with Arthur. The actual game and mail saves are untouched.
signal leave
signal cue(kind:String, gain:float)
const UI:=preload("res://scripts/ui/paper_ui.gd")
const Props:=preload("res://scripts/campaign/desk_props.gd")
const Board:=preload("res://scripts/chess_corner/board.gd")
const INK:=Color("43655b")
const PORCELAIN:=Color("f6dbad")
const HONEY:=Color("a57245")
const SPAN:=278.0
const Y:=536.0
const LIFT:=172.0
enum {READY, COVER, SHUFFLE, GUESS, LIFTING, RESULT}
var english:=false
var phase:=READY
var start_slot:=1
var target:=1
var picked:=-1
var order:Array[int]=[]
var path:Array[int]=[]
var turn:=0
var elapsed:=0.0
var slow:=false
const BEAT:=[.56,.465,.385]
const HOLD:=.82
var speed:=.56
var _origin:=Vector2.ZERO
var _size_factor:=1.0
var touched:=false
var level:=0
var rng:=RandomNumberGenerator.new()
var remembered:=false
var note:Label
var caption:Label
var play:Button
var replay:Button
var spots:Array[Button]=[]
var stage:Control

func words(zh:String,en:String)->String:
	return en if english else zh

func _ready()->void:
	mouse_filter=MOUSE_FILTER_STOP
	var desk:=TextureRect.new()
	var surface:=AtlasTexture.new()
	surface.atlas=Props.table()
	surface.region=Rect2(surface.atlas.get_size()*Vector2(.14,.27),surface.atlas.get_size()*Vector2(.72,.47))
	desk.texture=surface
	desk.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	desk.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	desk.mouse_filter=MOUSE_FILTER_IGNORE
	UI.place(desk,self,Rect2(0,0,1600,900))
	stage=Control.new()
	stage.mouse_filter=MOUSE_FILTER_IGNORE
	UI.place(stage,self,Rect2(0,0,1600,900))
	stage.draw.connect(_paint)
	var page:=UI.paper_leaf(self,Rect2(1038,158,475,582))
	page.name="ArthurSlip"
	UI.label(page,words("杯底藏子","Under the cups"),Rect2(48,56,310,56),32,UI.INK)
	var close:=UI.paper_close(page,Rect2(368,35,64,64),func():leave.emit())
	close.name="LeaveCups"
	close.accessibility_name=words("离开棋摊","Leave the table")
	close.add_theme_font_size_override("font_size",42)
	caption=UI.label(page,"",Rect2(48,137,371,76),27,UI.ACTION_INK)
	note=UI.label(page,"",Rect2(48,219,371,193),25,UI.INK)
	play=UI.paper_action(page,"",Rect2(45,435,183,66),_new_round,true)
	play.name="MixCups"
	replay=UI.ink_action(page,words("慢放一次","Slow replay"),Rect2(237,435,197,66),_begin.bind(true))
	replay.name="ReplayCups"
	for i in 3:
		var spot:=Button.new()
		spot.name="LiftCup"+str(i)
		spot.accessibility_name=[words("左边的杯子","Left cup"),words("中间的杯子","Middle cup"),words("右边的杯子","Right cup")][i]
		for key in ["normal","hover","pressed","hover_pressed","disabled","focus"]:spot.add_theme_stylebox_override(key,StyleBoxEmpty.new())
		spot.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		spot.pressed.connect(_pick.bind(i))
		for sig in [spot.focus_entered,spot.focus_exited,spot.mouse_entered,spot.mouse_exited]:sig.connect(stage.queue_redraw)
		UI.place(spot,self,Rect2(_at(i)-Vector2(112,191),Vector2(224,237)))
		spots.append(spot)
	for i in 3:
		spots[i].focus_neighbor_left=spots[i].get_path_to(spots[(i+2)%3])
		spots[i].focus_neighbor_right=spots[i].get_path_to(spots[(i+1)%3])
	rng.randomize()
	_deal()

func _at(slot:int)->Vector2:
	return Vector2(279+SPAN*slot,Y)

func _deal()->void:
	phase=READY
	start_slot=rng.randi_range(0,2)
	# Pick a destination uniformly. Otherwise a stone that starts on an
	# outside edge can be guessed from the number of swaps alone.
	var count:=4+level
	var end_slot:=rng.randi_range(0,2)
	var candidates:Array=[]
	for pattern in (1<<count):
		var slot:=start_slot
		var moves:=0
		var pairs:Array[int]=[]
		for i in count:
			var pair:=(pattern>>i)&1
			if i>1 and pair==pairs[i-1] and pair==pairs[i-2]:break
			pairs.append(pair)
			if slot==pair or slot==pair+1:
				slot=2*pair+1-slot
				moves+=1
		if pairs.size()==count and slot==end_slot and moves>=2+level:
			candidates.append(pairs)
	path.assign(candidates[rng.randi_range(0,candidates.size()-1)])
	_reset_positions()
	caption.text=words("Arthur 的黑子","Arthur’s black stone")
	note.text=words("“盯紧这颗黑子。等我把杯子换完，你来揭。”","“Keep an eye on that black stone. Once I’ve shuffled the cups, lift one.”")
	play.text=words("开始","Start")
	play.show()
	replay.hide()
	play.grab_focus()

func _reset_positions()->void:
	order.assign([0,1,2])
	target=start_slot
	picked=-1
	turn=0
	elapsed=0
	for b in spots:b.hide()
	stage.queue_redraw()

func _new_round()->void:
	if phase==READY:_begin(false)
	elif phase==RESULT:
		if picked==target and not slow:level=mini(2,level+1)
		_deal()

func _begin(again:bool)->void:
	if phase not in [READY,RESULT]:return
	_reset_positions()
	slow=again
	speed=.94 if slow else BEAT[level]
	touched=false
	phase=COVER
	play.hide()
	replay.hide()
	caption.text=words("慢一点，再看一遍","Same moves, slower") if slow else words("看好啦","Watch closely")
	note.text=words("“还是刚才那几下。”","“Just like last time.”") if slow else ""
	cue.emit("chess_stone",-4)

func _pick(slot:int)->void:
	if phase!=GUESS:return
	phase=LIFTING
	elapsed=0
	picked=slot
	for b in spots:b.hide()
	cue.emit("cup_lift",0)
	stage.queue_redraw()

func _finish()->void:
	phase=RESULT
	if picked==target:
		caption.text=words("找到了！","There it is!")
		note.text=words("“你外婆路过这儿，隔着老远就喊左边。我一揭开，还真在左边。”","“Your grandma once called out ‘Left!’ from across the street. I lifted the cup. Sure enough.”")
		if remembered:note.text=words("“这回看清了吧？你要不要再来一局？”","“Caught me, did you? One more round?”")
		remembered=true
		cue.emit("chess_stone",-2)
	else:
		caption.text=words("猜偏了","Not that one")
		note.text=words("“瞧，黑子在%s。要不要我慢点儿，照刚才的样子再来一遍？”","“See? It was %s. Shall I do the same moves again, a bit slower?”")%[words("左边","on the left"),words("中间","in the middle"),words("右边","on the right")][target]
	play.text=words("再来一局","New round")
	play.show()
	replay.show()
	if picked==target:play.grab_focus()
	else:replay.grab_focus()

func _process(delta:float)->void:
	if phase not in [COVER,SHUFFLE,LIFTING]:return
	elapsed+=minf(delta,.05)
	if phase==COVER and not touched and elapsed>=.62:
		touched=true
		cue.emit("cup_set",0)
	if phase==COVER and elapsed>=HOLD:
		phase=SHUFFLE
		elapsed=0
		cue.emit("cup_move",0)
	elif phase==SHUFFLE and elapsed>=speed:
		var a:=path[turn]
		var tmp:=order[a]
		order[a]=order[a+1]
		order[a+1]=tmp
		target=order.find(start_slot)
		turn+=1
		elapsed=0
		if turn<path.size():cue.emit("cup_move",0)
		else:cue.emit("cup_set",-3)
		if turn==path.size():
			phase=GUESS
			caption.text=words("黑子在哪儿？","Where’s the stone?")
			note.text=words("“挑一只杯子，揭开看看。”","“Go on, lift a cup.”")
			for b in spots:b.show()
			spots[1].grab_focus()
	elif phase==LIFTING and picked!=target and elapsed>=.46 and touched:
		touched=false
		cue.emit("cup_lift",-3)
	elif phase==LIFTING and elapsed>=.98:
		_finish()
	stage.queue_redraw()

func _oval(at:Vector2,radius:Vector2,color:Color)->void:
	stage.draw_set_transform(_origin+at*_size_factor,0,Vector2(1,radius.y/radius.x)*_size_factor)
	stage.draw_circle(Vector2.ZERO,radius.x,color,true,-1,true)
	stage.draw_set_transform(_origin,0,Vector2.ONE*_size_factor)

func _band(p:Vector2,y:float,w:float,depth:float,h:float,color:Color)->void:
	var points:=PackedVector2Array()
	for i in range(33):
		var a:=PI*i/32
		points.append(p+Vector2(w*cos(a),y+depth*sin(a)))
	for i in range(32,-1,-1):
		var a:=PI*i/32
		points.append(p+Vector2(w*cos(a),y+h+depth*sin(a)))
	stage.draw_colored_polygon(points,color)

func _cup(center:Vector2,depth:float)->void:
	var p:=Vector2.ZERO
	var scale_at_depth:=1.0+depth*.00053
	_origin=center
	_size_factor=scale_at_depth
	stage.draw_set_transform(center,0,Vector2.ONE*scale_at_depth)
	# Tapered glazed clay, with the same warm rim and green as the chess board.
	var q:=p+Vector2(0,-162)
	# A thin unglazed foot, broad brush shadow and pale glint. The
	# same small citrus sprig is painted on every cup.
	_oval(p+Vector2(0,2),Vector2(104,35),Color("724930"))
	_oval(p,Vector2(104,35),HONEY)
	stage.draw_colored_polygon(PackedVector2Array([p+Vector2(-104,0),q+Vector2(-69,0),q+Vector2(69,0),p+Vector2(104,0)]),PORCELAIN)
	_oval(p-Vector2(0,6),Vector2(103,34),PORCELAIN)
	stage.draw_colored_polygon(PackedVector2Array([q+Vector2(69,0),p+Vector2(104,0),p+Vector2(73,7),q+Vector2(52,0)]),Color("d7ac7e"))
	_oval(q,Vector2(69,23),Color("f9deae"))
	_oval(q-Vector2(0,6),Vector2(61,21),HONEY)
	_oval(q-Vector2(0,11),Vector2(61,20),Color("fff2d5"))
	_oval(q-Vector2(0,10),Vector2(50,15),Color("d9b17f"))
	_oval(q-Vector2(0,7),Vector2(48,12),Color("eed1a4"))
	stage.draw_colored_polygon(PackedVector2Array([Vector2(-62,-133),Vector2(-47,-127),Vector2(-63,-36),Vector2(-79,-44)]),Color("fff0ce"))
	_band(p,-40,95,31,5,Board.MOSS)
	_band(p,-29,98,31,15,INK)
	_band(p,-10,102,32,4,Board.MOSS)
	var branch:=p+Vector2(-4,-47)
	stage.draw_line(branch,branch+Vector2(9,-43),INK,4,true)
	for side in [-1,1]:
		var f:=float(side)
		var stem:=branch+Vector2(4,-17 if side==1 else -6)
		stage.draw_colored_polygon(PackedVector2Array([stem,stem+Vector2(f*4,-15),stem+Vector2(f*19,-27),stem+Vector2(f*34,-30),stem+Vector2(f*27,-12),stem+Vector2(f*15,-3)]),Board.MOSS if side==1 else INK)
	_oval(branch+Vector2(11,-47),Vector2(15,12),Color("dd8d43"))
	_oval(branch+Vector2(9,-50),Vector2(14,11),Color("f4b74c"))
	_oval(branch+Vector2(4,-55),Vector2(5,2),Color("ffe3a0"))
	_band(p,-135,74,22,5,Board.MOSS)
	_origin=Vector2.ZERO
	_size_factor=1.0
	stage.draw_set_transform(Vector2.ZERO)

func _paint()->void:
	var lift:=0.0
	if phase==READY:lift=1.0
	if phase==COVER:lift=1.0-smoothstep(.20,.62,elapsed)
	if phase==LIFTING:lift=smoothstep(.0,.46,elapsed)
	if phase==RESULT:lift=1.0
	var centers:Array[Vector2]=[_at(0),_at(1),_at(2)]
	if phase==SHUFFLE:
		var left:=path[turn]
		# Follow opposite semicircles, with a short deceleration as the
		# bases come together. Cup depth follows the same table as its shadow.
		var t:=clampf(elapsed/speed,0,1)
		var progress:=.52*t+.48*smoothstep(0,1,t)
		var arc:=Vector2(SPAN*(.5-.5*cos(PI*progress)),-98.0*sin(progress*PI))
		centers[left]+=arc
		centers[left+1]-=arc
	var front:=-1
	for i in 3:
		var p:=centers[i]
		if phase==SHUFFLE and i==path[turn]+1:front=i
		if phase==GUESS and (spots[i].is_hovered() or spots[i].has_focus()):
			_oval(p+Vector2(0,5),Vector2(125,49),Color("f9d682"))
			_oval(p+Vector2(0,5),Vector2(119,44),Color("82502a"))
		_oval(p+Vector2(15,12),Vector2(121,40),Color("49271645"))
		_oval(p+Vector2(5,5),Vector2(108,36),Color("321a1359") if lift==0 or i!=target else Color("321a131e"))
	if phase!=SHUFFLE:
		var stone:=centers[target]
		_oval(stone+Vector2(3,6),Vector2(36,19),Color("39252199"))
		_oval(stone,Vector2(32,21),Color("303c45"))
		_oval(stone-Vector2(0,5),Vector2(31,19),Color("48565e"))
		_oval(stone-Vector2(9,13),Vector2(11,4),Color("899999"))
	for i in 3:
		if i==front:continue
		var h:=lift if i==target or i==picked else 0.0
		if picked>=0 and picked!=target and i==target and phase==LIFTING:h=smoothstep(.46,.93,elapsed)
		_cup(centers[i]-Vector2(0,LIFT*h),centers[i].y-Y)
	if front>=0:_cup(centers[front],centers[front].y-Y)
