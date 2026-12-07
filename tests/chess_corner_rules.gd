extends SceneTree
const Chess:=preload("res://scripts/chess_corner/chess.gd")
const Stones:=preload("res://scripts/chess_corner/stones.gd")
const Visitor:=preload("res://scripts/chess_corner/visitor.gd")
var failures:=0
var checks:=0

func expect(value:bool,label:String) -> void:
	checks+=1
	if not value:
		failures+=1
		push_error(label)

func _initialize() -> void:
	var c:=Chess.new()
	expect(c.legal.size()==20,"20 legal opening moves")
	var nodes:=0
	for m in c.legal:
		var next:=c._after(c.cells,m,-1)
		nodes+=c.all_legal(next,-1,15,-1).size()
	expect(nodes==400,"perft depth 2")
	for m:Vector2i in [Vector2i(53,45),Vector2i(12,28),Vector2i(54,38),Vector2i(3,39)]:
		expect(c.play(m),"legal Fool’s Mate move")
	expect(c.result=="black" and c.legal.is_empty(),"mate ends the game")
	c=Chess.new()
	for m:Vector2i in [Vector2i(52,36),Vector2i(8,16),Vector2i(36,28),Vector2i(11,27),Vector2i(28,19)]:
		expect(c.play(m),"en passant sequence")
	expect(c.cells[27]==0 and c.captured.has(27),"en passant removes the adjacent pawn")
	c=Chess.new()
	c.cells.fill(0);c.cells[60]=Chess.K;c.cells[63]=Chess.R;c.cells[4]=-Chess.K
	c._refresh()
	expect(c.play(Vector2i(60,62)) and c.cells[61]==Chess.R and c.cells[63]==0,"castle moves both pieces")
	c=Chess.new()
	c.cells.fill(0);c.cells[60]=Chess.K;c.cells[63]=Chess.R;c.cells[4]=-Chess.K;c.cells[5]=-Chess.R
	c._refresh()
	expect(Vector2i(60,62) not in c.legal,"no castling through check")
	c=Chess.new()
	c.cells.fill(0);c.cells[60]=Chess.K;c.cells[4]=-Chess.K;c.cells[8]=Chess.P;c._refresh()
	expect(c.play(Vector2i(8,0),Chess.N) and c.cells[0]==Chess.N,"underpromotion")
	var g:=Stones.new(true)
	for i in [1,0,9]:expect(g.play(i),"corner capture")
	expect(g.cells[0]==0 and g.prisoners[0]==1,"captured stone removed")
	expect(not g.play(0) and g.reason=="suicide","suicide rejected")
	g=Stones.new(true)
	for i in [1,9,19]:g.cells[i]=1
	for i in [2,10,12,20]:g.cells[i]=-1
	g.past={str(g.cells):true}
	expect(g.play(11) and g.cells[10]==0,"ko capture")
	expect(not g.play(10) and g.reason=="ko","repeated position rejected")
	g.pass_turn();g.pass_turn()
	expect(g.scoring and g.result=="","two passes enter scoring")
	g.toggle_dead(11);expect(g.dead.has(11),"dead group selection")
	g.resume_play();expect(not g.scoring and g.dead.is_empty(),"disputed score resumes play")
	g.pass_turn();g.pass_turn();g.finish_scoring()
	expect(not g.result.is_empty(),"area result")
	for d:Vector2i in Stones.AXES:
		var f:=Stones.new(false)
		for k in 4:f.cells[(7+k*d.y)*15+5+k*d.x]=1
		expect(f.play((7+4*d.y)*15+5+4*d.x) and f.result=="black" and f.line.size()==5,"five in "+str(d))
	var block:=Stones.new(false)
	block.cells[0]=1;block.cells[1]=1;block.cells[2]=1;block.cells[3]=1;block.side=-1
	block.reply(2)
	expect(block.last==4,"expert blocks forced five")
	var counts:={}
	for day in range(1,6):
		for minute in [540,680,820,960]:
			var id:=Visitor.visitor_for(day,minute,false)
			counts[id]=int(counts.get(id,0))+1
	expect(counts=={"resident":9,"Naonao":5,"南星":2,"chef":2,"community":2},"five distinct scheduled regulars")
	expect(Visitor.visitor_for(3,680,true)=="resident","letters keep Arthur at the table")
	print("CHESS_RULES ",checks," checks / ",failures," failures")
	quit(1 if failures else 0)
