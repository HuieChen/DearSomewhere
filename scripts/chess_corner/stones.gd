extends RefCounted
## Black is positive and starts. Both games place stones on intersections.
const ORTHO := [Vector2i(0,1),Vector2i(1,0),Vector2i(0,-1),Vector2i(-1,0)]
const AXES := [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1),Vector2i(-1,1)]
const KOMI := 6.5
var moves:Array=[]
var go:bool
var n:int
var cells:=PackedInt32Array()
var side:=1
var last:=-1
var origin:=-1
var captured:={}
var prisoners:=[0,0]
var past:={}
var passes:=0
var scoring:=false
var dead:={}
var area:=[0.0,KOMI]
var result:=""
var line:=PackedInt32Array()
var reason:=""

func _init(is_go:bool, legacy_size:=15) -> void:
	go=is_go
	n=9 if go else legacy_size
	cells.resize(n*n)
	past[str(cells)]=true

func step(i:int,d:Vector2i) -> int:
	var x:=i%n+d.x
	var y:=i/n+d.y
	return y*n+x if x>=0 and x<n and y>=0 and y<n else -1

func group(board:PackedInt32Array,at:int) -> Dictionary:
	var points:=[at]
	var visited:={at:true}
	var border:={}
	var index:=0
	while index<points.size():
		for d:Vector2i in ORTHO:
			var j:=step(points[index],d)
			if j<0 or visited.has(j):continue
			visited[j]=true
			if board[j]==board[at]:points.append(j)
			else:border[j]=true
		index+=1
	return {"points":points,"border":border}

func liberties(board:PackedInt32Array,g:Dictionary) -> int:
	var count:=0
	for j:int in g.border:
		if board[j]==0:count+=1
	return count

func trial(i:int) -> Dictionary:
	if i<0 or i>=cells.size() or cells[i]!=0:return {"error":"occupied"}
	var next:=cells.duplicate()
	next[i]=side
	var taken:={}
	if go:
		for d:Vector2i in ORTHO:
			var j:=step(i,d)
			if j<0 or next[j]!=-side:continue
			var g:=group(next,j)
			if liberties(next,g)==0:
				for p:int in g.points:
					taken[p]=next[p]
					next[p]=0
		var air:=liberties(next,group(next,i))
		if air==0:return {"error":"suicide"}
		if past.has(str(next)):return {"error":"ko"}
		return {"cells":next,"taken":taken,"air":air}
	return {"cells":next,"taken":taken}

func run_from(i:int,d:Vector2i,who:int) -> Array[int]:
	var run:Array[int]=[]
	var j:=step(i,d)
	while j>=0 and cells[j]==who:
		run.append(j)
		j=step(j,d)
	return run

func play(i:int) -> bool:
	if not result.is_empty() or scoring:return false
	var move:=trial(i)
	reason=move.get("error","")
	if not reason.is_empty():return false
	moves.append(i)
	cells=move.cells
	captured=move.taken
	last=i
	passes=0
	if go:
		past[str(cells)]=true
		prisoners[0 if side==1 else 1]+=captured.size()
	else:
		for d:Vector2i in AXES:
			var left:=run_from(i,-d,side)
			var right:=run_from(i,d,side)
			if left.size()+right.size()>=4:
				left.reverse()
				line=PackedInt32Array(left+[i]+right)
				result="black" if side==1 else "white"
				break
		if result.is_empty() and not cells.has(0):result="draw"
	side=-side
	return true

func pass_turn() -> void:
	if not go or scoring or not result.is_empty():return
	moves.append(-1)
	passes+=1
	captured.clear()
	side=-side
	if passes==2:
		scoring=true
		tally()

func toggle_dead(i:int) -> void:
	if not scoring or cells[i]==0:return
	moves.append(-2-i)
	var remove:=dead.has(i)
	for p:int in group(cells,i).points:
		if remove:dead.erase(p)
		else:dead[p]=true
	tally()

func tally() -> void:
	var board:=cells.duplicate()
	for i:int in dead:board[i]=0
	area=[float(board.count(1)),float(board.count(-1))+KOMI]
	var seen:={}
	for i in board.size():
		if board[i]!=0 or seen.has(i):continue
		var g:=group(board,i)
		var owners:={}
		for p:int in g.border:owners[board[p]]=true
		for p:int in g.points:seen[p]=true
		if owners.size()==1:area[0 if owners.has(1) else 1]+=g.points.size()

func finish_scoring() -> void:
	if not scoring:return
	moves.append(-1000)
	scoring=false
	result="black" if area[0]>area[1] else "white"

func resume_play() -> void:
	if not scoring:return
	moves.append(-1001)
	dead.clear()
	scoring=false
	passes=0

func _line_value(i:int,who:int) -> float:
	var value:=0.0
	for d:Vector2i in AXES:
		var a:=run_from(i,d,who)
		var b:=run_from(i,-d,who)
		var count:=1+a.size()+b.size()
		if count>=5:return 10000000.0
		var ends:=0
		for j:int in [step(i if a.is_empty() else a.back(),d),step(i if b.is_empty() else b.back(),-d)]:
			if j>=0 and cells[j]==0:ends+=1
		if ends>0:value+=pow(9.0,count-1)*pow(3.0,ends-1)
	return value

func _go_value(i:int,move:Dictionary) -> float:
	var own:=0
	var opposing:=0
	var saves:=0
	var threats:=0
	var seen:={}
	for d:Vector2i in ORTHO:
		var j:=step(i,d)
		if j<0:continue
		if cells[j]==side:own+=1
		if cells[j]==-side:opposing+=1
		if cells[j]==0 or seen.has(j):continue
		var g:=group(cells,j)
		for p:int in g.points:seen[p]=true
		if cells[j]==side and liberties(cells,g)==1 and int(move.air)>1:saves+=g.points.size()
		if cells[j]==-side and liberties(cells,g)==2:threats+=1
	var empty_around:=0
	for d:Vector2i in ORTHO:
		if step(i,d)>=0 and cells[step(i,d)]==0:empty_around+=1
	if own>0 and opposing==0 and empty_around==0:return -100.0
	var value:float=move.taken.size()*15+saves*9+threats*3
	if int(move.air)==1:value-=12
	var edge:=mini(mini(i%n,n-1-i%n),mini(i/n,n-1-i/n))
	value+=minf(edge,2)*0.9+opposing*.8-own*.55
	return value

func reply(skill:int=1) -> void:
	if go and passes==1:
		pass_turn()
		return
	var best:=-1
	var top:=-INF
	var casual:=skill==0 and randf()<.51
	for i in cells.size():
		if cells[i]!=0:continue
		var value:float
		if go:
			var move:=trial(i)
			if move.has("error"):continue
			value=_go_value(i,move)
		else:
			value=maxf(_line_value(i,side),_line_value(i,-side)*.90)
			value-=Vector2(i%n,i/n).distance_to(Vector2(n/2,n/2))*.1
		if casual:
			value=randf()*4.0-Vector2(i%n,i/n).distance_to(Vector2(n/2,n/2))*.12
		elif skill==2 and not go and value<1000000.0:
			value+=minf(_line_value(i,side),_line_value(i,-side))*.45
		elif skill==2 and go:
			# Stay clear of single-liberty groups and contest the opponent’s loose formations.
			var attack:=0
			for d:Vector2i in ORTHO:
				var j:=step(i,d)
				if j>=0 and cells[j]==-side:attack+=1
			value+=minf(attack,2)*.9
		value+=randf()*(.12 if skill==2 else .65)
		if value>top:top=value;best=i
	if go and (best<0 or top<0):pass_turn()
	elif best>=0:play(best)
