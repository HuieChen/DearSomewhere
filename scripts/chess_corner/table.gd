extends Control
signal leave
signal cue(kind:String, gain:float)
const Chess:=preload("res://scripts/chess_corner/chess.gd")
const Stones:=preload("res://scripts/chess_corner/stones.gd")
const Board:=preload("res://scripts/chess_corner/board.gd")
const UI:=preload("res://scripts/ui/paper_ui.gd")
const GAMES:=["chess","go","gomoku"]
const NAMES:=[["国际象棋","Chess"],["围棋","Go"],["五子棋","Gomoku"]]
const RULES:=[
	["把白棋拖到有标记的格子，也可以依次点选棋子和落点。","Drag a white piece to a marked square, or click the piece and then its square."],
	["你执黑。围住对方的棋子即可提子。双方停着后数子，白贴 6.5 点。","You play Black. Surround stones to capture. Two passes start area scoring. White gets 6.5 points."],
	["横、竖或斜向连成五子即胜。","Make a line of five or more in any direction."]
]
var english:=false
var opponent:String
var skill:=1
var persist:Callable
var saved:Dictionary
var mode:String
var model
var board:Control
var title:Label
var status:Label
var detail:Label
var rule:Label
var actions:HFlowContainer
var restart:Button
var pending:=Vector2i(-1,-1)
var restarting:=false
var countdown:=-1.0

func words(zh:String,en:String) -> String:
	return en if english else zh

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	var leaf:=UI.paper_leaf(self,Rect2(948,118,455,665))
	leaf.name="ScorePaper"
	title=UI.label(leaf,"",Rect2(46,39,305,62),33,UI.INK)
	title.name="GameTitle"
	title.autowrap_mode=TextServer.AUTOWRAP_OFF
	title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var close:=UI.paper_close(leaf,Rect2(353,27,72,72),func():leave.emit())
	close.name="LeaveTable"
	close.add_theme_font_size_override("font_size",48)
	close.accessibility_name=words("起身离桌","Leave the table")
	var name_tag:=UI.label(leaf,words("对座　","Playing with ")+opponent,Rect2(47,110,361,62),25,UI.INK)
	name_tag.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	var notes:=VBoxContainer.new()
	notes.add_theme_constant_override("separation",16)
	UI.place(notes,leaf,Rect2(47,181,361,0))
	status=UI.label(notes,"",Rect2(),29,UI.ACTION_INK)
	detail=UI.label(notes,"",Rect2(),24,UI.INK)
	rule=UI.label(notes,"",Rect2(),24,UI.INK)
	status.name="Turn"
	detail.name="Score"
	rule.name="Rules"
	for label in [status,detail,rule]:
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		label.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	actions=HFlowContainer.new()
	actions.name="MoveActions"
	actions.add_theme_constant_override("h_separation",8)
	actions.add_theme_constant_override("v_separation",6)
	notes.add_child(actions)
	restart=UI.ink_action(leaf,words("重新摆棋","New game"),Rect2(47,576,210,58),_restart_request)
	restart.alignment=HORIZONTAL_ALIGNMENT_LEFT
	restart.name="NewGame"
	restart.add_theme_font_size_override("font_size",25)
	select(mode,false)

func select(which:String,feedback:=true) -> void:
	if is_instance_valid(board):
		remove_child(board)
		board.queue_free()
	mode=which
	model=Chess.new() if mode=="chess" else Stones.new(mode=="go",int(saved.get("size",15)))
	for action in saved.get("moves",[]):
		if mode=="chess":model.play(Vector2i(int(action[0]),int(action[1])),int(action[2]))
		elif int(action)>=0:model.play(int(action))
		elif int(action)==-1:model.pass_turn()
		elif int(action)==-1000:model.finish_scoring()
		elif int(action)==-1001:model.resume_play()
		else:model.toggle_dead(-2-int(action))
	pending=Vector2i(-1,-1)
	restarting=false
	board=Board.new()
	board.name="PlayingBoard"
	board.chess=mode=="chess"
	board.model=model
	board.accessibility_name=words("棋盘，方向键移动，回车落子","Board. Arrow keys to move, Enter to play.")
	UI.place(board,self,Rect2(189,85,718,718))
	board.picked.connect(_pick)
	board.illegal_drop.connect(func(i:int):_refuse(i,words("这枚棋子走不到那里。","This piece can’t reach that square.")))
	board.captured_piece_removed.connect(func():cue.emit("chess_wood_take" if mode=="chess" else "chess_capture",-2))
	board.landed.connect(_contact)
	board.grab_focus()
	board.keyboard=false
	board.cursor=-1
	if feedback:cue.emit("wood",-4)
	_refresh()
	_schedule()

func _schedule() -> void:
	countdown=.57 if model.side==-1 and model.result.is_empty() and (mode!="go" or not model.scoring) else -1.0

func _process(delta:float) -> void:
	if countdown<0 or restarting:return
	countdown-=delta
	if countdown<=0:
		countdown=-1.0
		var previous:int=model.last
		model.reply(skill)
		if not _commit():return
		if mode=="go" and model.passes>0 and model.last==previous:
			cue.emit("paper",-5)
		else:_land()
		_refresh()

func _pick(i:int) -> void:
	if restarting or not model.result.is_empty() or pending.x>=0:return
	if mode=="go" and model.scoring:
		model.toggle_dead(i)
		if not _commit():return
		board.queue_redraw()
		_refresh()
		return
	if model.side!=1:return
	if mode=="chess":
		if model.cells[i]>0:
			board.selection=-1 if board.selection==i else i
			board.allowed.clear()
			for m:Vector2i in model.legal:
				if m.x==board.selection:board.allowed.append(m.y)
			board.queue_redraw()
			if board.selection>=0:cue.emit("chess_lift",0)
			return
		var move:=Vector2i(board.selection,i)
		if move not in model.legal:
			_refuse(i,words("先选白棋，再点有标记的格子。","Pick a white piece, then a marked square."))
			return
		if model.cells[move.x]==Chess.P and i<8:
			pending=move
			_refresh()
			actions.get_child(0).grab_focus()
			return
		model.play(move)
	elif not model.play(i):
		var issue:String={"occupied":words("这里已有棋子。","That point is occupied."),"suicide":words("这手棋没有气。","This group would have no liberties."),"ko":words("这手会重复先前的盘面。","That repeats an earlier position.")}.get(model.reason,"")
		_refuse(i,issue)
		return
	_player_moved()

func _promote(kind:int) -> void:
	if pending.x<0:return
	model.play(pending,kind)
	pending=Vector2i(-1,-1)
	board.grab_focus()
	_player_moved()

func _player_moved() -> void:
	if not _commit():return
	board.selection=-1
	board.allowed.clear()
	_land()
	_refresh()
	_schedule()

func _land() -> void:
	board.animate()

func _contact(game_over:bool) -> void:
	cue.emit("chess_wood" if mode=="chess" else "chess_stone",0)
	if game_over:cue.emit("bell",-3)

func _refuse(i:int,why:String) -> void:
	board.reject(i)
	status.text=why
	cue.emit("wood",-12)

func _pass() -> void:
	if model.side!=1:return
	model.pass_turn()
	if not _commit():return
	cue.emit("paper",-5)
	_refresh()
	_schedule()

func _restart_request() -> void:
	if model.result!="" or (model.last<0 and (mode!="go" or model.passes==0)):
		_restart()
		return
	restarting=true
	_refresh()
	actions.get_child(1).grab_focus()

func _restart() -> void:
	var old:=saved
	saved={}
	select(mode)
	if not persist.call({}):
		saved=old
		select(mode)
		status.text=words("没能保存，棋局还在。","Couldn’t save. The game is still here.")

func _commit() -> bool:
	var next:={"size":model.n,"moves":model.moves.duplicate(true),"finished":not model.result.is_empty()}
	if persist.call(next):
		saved=next
		return true
	select(mode,false)
	countdown=-1
	status.text=words("没能保存，请重试。","Couldn’t save this move. Please retry.")
	if model.side==-1:_action(words("重试","Retry"),_schedule)
	return false

func _action(label:String,action:Callable) -> void:
	var b:=UI.paper_action(actions,label,Rect2(0,0,72,54),action)
	b.add_theme_font_size_override("font_size",24)
	var text_width:=b.get_theme_font("font").get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
	var padding:=b.get_theme_stylebox("normal").get_minimum_size().x
	b.custom_minimum_size=Vector2(maxf(78,ceilf(text_width+padding)+4),54)

func _refresh() -> void:
	board.can_lift=not restarting and pending.x<0 and model.side==1 and model.result.is_empty()
	for b in actions.get_children():
		actions.remove_child(b)
		b.queue_free()
	var index:=GAMES.find(mode)
	title.text=words(NAMES[index][0],NAMES[index][1])+"  ·  "+str(model.n)+(" 路" if not english and mode=="go" else " × "+str(model.n))
	detail.text=words("你执白棋，棋友执黑。","Your pieces are ivory. Your opponent plays slate.") if mode=="chess" else words("你执黑子，棋友执白。","Your stones are black. Your opponent plays white.")
	rule.text=words(RULES[index][0],RULES[index][1])
	if mode=="go":detail.text=words("提子   黑 %d   白 %d","Captures   Black %d   White %d")%model.prisoners
	restart.visible=not restarting and pending.x<0
	detail.visible=restart.visible and model.result.is_empty()
	rule.visible=detail.visible and mode!="chess"
	board.accessibility_description=rule.text
	if restarting:
		status.text=words("收起这一局，重新摆棋？","Clear this game and start again?")
		_action(words("重新摆棋","Start again"),_restart)
		_action(words("接着下","Keep playing"),func():restarting=false;_refresh();board.grab_focus())
	elif pending.x>=0:
		status.text=words("兵到底线了，升为什么？","Promotion. Which piece?")
		for k:int in [Chess.Q,Chess.R,Chess.B,Chess.N]:
			var names:Array={Chess.Q:["后","Queen"],Chess.R:["车","Rook"],Chess.B:["象","Bishop"],Chess.N:["马","Knight"]}[k]
			_action(words(names[0],names[1]),_promote.bind(k))
	elif model.result!="":
		var outcomes:={"black":words("黑方胜","Black wins"),"white":words("白方胜","White wins"),"stalemate":words("无子可动，和棋","Stalemate"),"draw":words("和棋","Draw")}
		status.text=outcomes[model.result]
		if mode=="chess" and model.result in ["black","white"]:
			detail.show()
			detail.text=words("将杀","Checkmate")
		if mode=="go":
			detail.show()
			detail.text=_score()
	elif mode=="go" and model.scoring:
		status.text=words("双方停着 · 数子","Two passes · Score")
		detail.text=_score()
		rule.hide()
		board.accessibility_description=words("点选死棋可整组标记，再点一次可恢复。","Tap a dead group to mark it. Tap again to restore it.")
		_action(words("确认数子","Finish scoring"),func():
			model.finish_scoring()
			if not _commit():return
			cue.emit("bell",-3);_refresh();board.queue_redraw())
		_action(words("继续下","Resume"),func():
			model.resume_play()
			if not _commit():return
			_refresh();board.queue_redraw();_schedule())
	else:
		status.text=words("轮到你了","Your move") if model.side==1 else words("%s 在看棋……","%s is thinking…")%opponent
		if mode=="chess" and model.in_check():status.text=words("将军 · ","Check · ")+status.text
		if mode=="go" and model.side==1:_action(words("停一手","Pass"),_pass)

func _score() -> String:
	return words("黑 %d 点    白 %.1f 点","Black %d    White %.1f")%[int(model.area[0]),model.area[1]]
