extends RefCounted
## Positive pieces are White, negative pieces are Black. Board index 0 is a8.
const P := 1
const N := 2
const B := 3
const R := 4
const Q := 5
const K := 6
const VALUES := [0,100,310,325,500,900,20000]
const DIAGONALS := [Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(1,1)]
const STRAIGHTS := [Vector2i(0,-1),Vector2i(0,1),Vector2i(-1,0),Vector2i(1,0)]
const KNIGHTS := [Vector2i(1,2),Vector2i(2,1),Vector2i(2,-1),Vector2i(1,-2),Vector2i(-1,-2),Vector2i(-2,-1),Vector2i(-2,1),Vector2i(-1,2)]
var moves:Array=[]
var n := 8
var cells := PackedInt32Array()
var side := 1
var rights := 15
var ep := -1
var halfmoves := 0
var history := {}
var last := -1
var origin := -1
var captured := {}
var result := ""
var legal: Array[Vector2i] = []

func _init() -> void:
	cells.resize(64)
	var back := [R,N,B,Q,K,B,N,R]
	for x in 8:
		cells[x] = -back[x]
		cells[8+x] = -P
		cells[48+x] = P
		cells[56+x] = back[x]
	_refresh()

func step(i:int, d:Vector2i) -> int:
	var x := i%8+d.x
	var y := floori(i/8.0)+d.y
	return y*8+x if x>=0 and x<8 and y>=0 and y<8 else -1

func attacked(board:PackedInt32Array, at:int, enemy:int) -> bool:
	for dx:int in [-1,1]:
		var i := step(at,Vector2i(dx,enemy))
		if i>=0 and board[i]==P*enemy:return true
	for d:Vector2i in KNIGHTS:
		var i := step(at,d)
		if i>=0 and board[i]==N*enemy:return true
	for d:Vector2i in STRAIGHTS+DIAGONALS:
		var i := step(at,d)
		var near := true
		while i>=0:
			var kind := board[i]*enemy
			if kind!=0:
				if kind==Q or (near and kind==K):return true
				if kind==(B if d.x!=0 and d.y!=0 else R):return true
				break
			i=step(i,d)
			near=false
	return false

func _pseudo(board:PackedInt32Array, who:int, castle:int, target:int) -> Array[Vector2i]:
	var moves:Array[Vector2i]=[]
	for i in 64:
		var kind := board[i]*who
		if kind<=0:continue
		if kind==P:
			var one:=step(i,Vector2i(0,-who))
			if one>=0 and board[one]==0:
				moves.append(Vector2i(i,one))
				var two:=step(one,Vector2i(0,-who))
				if (i/8==(6 if who==1 else 1)) and board[two]==0:moves.append(Vector2i(i,two))
			for dx:int in [-1,1]:
				var j:=step(i,Vector2i(dx,-who))
				if j>=0 and (board[j]*who<0 or (j==target and board[j+8*who]==-who*P)):moves.append(Vector2i(i,j))
			continue
		var dirs:Array=KNIGHTS if kind==N else (DIAGONALS if kind==B else (STRAIGHTS if kind==R else DIAGONALS+STRAIGHTS))
		for d:Vector2i in dirs:
			var j:=step(i,d)
			while j>=0 and board[j]*who<=0:
				moves.append(Vector2i(i,j))
				if board[j]!=0 or kind in [K,N]:break
				j=step(j,d)
		if kind==K and i==(60 if who==1 else 4) and not attacked(board,i,-who):
			for dir:int in [-1,1]:
				var mask := (1 if dir==1 else 2) * (1 if who==1 else 4)
				var rook := i+(3 if dir==1 else -4)
				if (castle&mask)==0 or board[rook]!=who*R:continue
				if board[i+dir]!=0 or board[i+2*dir]!=0 or (dir==-1 and board[i-3]!=0):continue
				if not attacked(board,i+dir,-who):moves.append(Vector2i(i,i+dir*2))
	return moves

func _after(board:PackedInt32Array,m:Vector2i,target:int,promote:int=Q) -> PackedInt32Array:
	var next:=board.duplicate()
	var piece:=board[m.x]
	next[m.x]=0
	next[m.y]=piece
	if absi(piece)==P:
		if m.y==target and board[m.y]==0:next[m.y+8*signi(piece)]=0
		if m.y<8 or m.y>=56:next[m.y]=signi(piece)*promote
	if absi(piece)==K and absi(m.y-m.x)==2:
		var dir:=signi(m.y-m.x)
		next[m.x+dir]=R*signi(piece)
		next[m.x+(3 if dir==1 else -4)]=0
	return next

func all_legal(board:PackedInt32Array,who:int,castle:int,target:int) -> Array[Vector2i]:
	var out:Array[Vector2i]=[]
	var king:=board.find(who*K)
	for m in _pseudo(board,who,castle,target):
		var next:=_after(board,m,target)
		if not attacked(next,m.y if m.x==king else king,-who):out.append(m)
	return out

func _refresh() -> void:
	legal=all_legal(cells,side,rights,ep)
	var effective_ep:=-1
	for m in legal:
		if m.y==ep and absi(cells[m.x])==P and m.x%8!=m.y%8:effective_ep=ep
	var key:=str(cells)+"/%d/%d/%d"%[side,rights,effective_ep]
	history[key]=int(history.get(key,0))+1
	if legal.is_empty():
		result=("black" if side==1 else "white") if in_check() else "stalemate"
	elif halfmoves>=100 or int(history[key])>=3 or _insufficient():result="draw"

func _insufficient() -> bool:
	var pieces:=0
	var bishops:={}
	var knights:=0
	for i in 64:
		match absi(cells[i]):
			P,R,Q:return false
			N:knights+=1;pieces+=1
			B:bishops[(i%8+i/8)%2]=true;pieces+=1
	return pieces<=1 or (knights==0 and bishops.size()<=1)

func in_check() -> bool:
	return attacked(cells,cells.find(side*K),-side)

func play(m:Vector2i,promotion:int=Q) -> bool:
	if not result.is_empty() or m not in legal or promotion not in [Q,R,B,N]:return false
	var before:=cells
	cells=_after(before,m,ep,promotion)
	captured.clear()
	for i in 64:
		if before[i]*side<0 and before[i]!=cells[i]:captured[i]=before[i]
	var piece:=absi(before[m.x])
	if piece==K:rights &= (12 if side==1 else 3)
	for corner:int in [63,56,7,0]:
		if m.x==corner or m.y==corner:rights &= ~int({63:1,56:2,7:4,0:8}[corner])
	ep=(m.x+m.y)/2 if piece==P and absi(m.y-m.x)==16 else -1
	halfmoves=0 if piece==P or not captured.is_empty() else halfmoves+1
	moves.append([m.x,m.y,promotion])
	origin=m.x
	last=m.y
	side=-side
	_refresh()
	return true

func reply(skill:int=1) -> void:
	if skill==0 and randf()<.52 and not legal.is_empty():
		play(legal.pick_random())
		return
	var best:=Vector2i(-1,-1)
	var top:=-INF
	for m in legal:
		var next:=_after(cells,m,ep)
		var kind:=absi(cells[m.x])
		var value:float=VALUES[absi(cells[m.y])]
		if kind==P and m.y==ep:value+=VALUES[P]
		if absi(next[m.y])!=kind:value+=VALUES[Q]-VALUES[P]
		if attacked(next,m.y,-side):value-=VALUES[absi(next[m.y])]*0.96
		if attacked(next,next.find(-side*K),side):value+=24
		if kind==K and absi(m.x-m.y)==2:value+=42
		if kind in [N,B] and m.x/8 in [0,7]:value+=18
		var center:=Vector2(3.5,3.5)
		value+=3.0*(Vector2(m.x%8,m.x/8).distance_to(center)-Vector2(m.y%8,m.y/8).distance_to(center))
		if skill==2:
			var future_rights:=rights
			if kind==K:future_rights &= (12 if side==1 else 3)
			var next_ep:=(m.x+m.y)/2 if kind==P and absi(m.y-m.x)==16 else -1
			var replies:=all_legal(next,-side,future_rights,next_ep)
			if replies.is_empty():
				value=100000.0 if attacked(next,next.find(-side*K),side) else 0.0
			else:
				var threat:=0.0
				for answer in replies:
					var take:float=VALUES[absi(next[answer.y])]
					if take<=threat:continue
					var after:=_after(next,answer,next_ep)
					if attacked(after,answer.y,side):take-=VALUES[absi(next[answer.x])]*.9
					threat=maxf(threat,take)
				value-=threat
		value+=randf()*(1.2 if skill==2 else 4.0)
		if value>top:top=value;best=m
	if best.x>=0:play(best)
