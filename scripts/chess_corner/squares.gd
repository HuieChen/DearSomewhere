extends RefCounted
## Between the Squares. A copy gets its own serial while retaining rank and suit.
# The introductory shuffle is public, fixed and outside the ordinary seed range.
const LESSON:=1228000
const OPENING:=[17,29,5,43,30]
const GOALS:=[10,15,21,28,35]
const ORIGINAL_GOALS:=[12,19,27,36,46]
const LINES:=[[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]]
const RULES:=["cross","echo","diag","color","wide","pair","flush","straight","triple","corners","scraps","choice","refresh","center","edges"]
const POINTS:={"pair":2,"flush":4,"straight":5,"triple":8,"run":12,"none":0}
var data:Dictionary

static func rank_of(id:int)->int:return id%13+1
static func suit(id:int)->int:return (id%52)/13

static func line(cards:Array,rules:Array)->String:
    var ranks:=[]
    var flush:=true
    for card:int in cards:
        if card<0:return ""
        ranks.append(rank_of(card))
        if suit(card)!=suit(cards[0]) and ("color" not in rules or suit(card)%2!=suit(cards[0])%2):
            flush=false
    ranks.sort()
    if ranks[0]==ranks[2]:return "triple"
    var pair:bool=ranks[0]==ranks[1] or ranks[1]==ranks[2]
    if not pair and ranks[2]-ranks[0]<=(3 if "wide" in rules else 2):
        return "run" if flush else "straight"
    if flush:return "flush"
    return "pair" if pair else "none"

static func score(board:Array,rules:Array)->Dictionary:
    var log:=[]
    var hits:=[0,0,0,0,0,0,0,0,0]
    var middle:=[]
    for i in (8 if "diag" in rules else 6):
        var ids:Array=LINES[i]
        var kind:=line([board[ids[0]],board[ids[1]],board[ids[2]]],rules)
        if kind.is_empty():continue
        var base:int=POINTS[kind]
        var points:=base
        if base>0:
            for id in ids:hits[id]+=1
            if kind in rules:points+={"pair":3,"flush":4,"straight":4,"triple":6}[kind]
            if kind=="run":
                if "straight" in rules:points+=4
                if "flush" in rules:points+=4
            if i in [1,4]:middle.append(base)
        elif "scraps" in rules:points=3
        log.append([kind,i,points])
    if "cross" in rules and middle.size()==2:log.append(["cross",-1,middle[0]+middle[1]])
    if "echo" in rules:log.append(["echo",-1,2*hits.filter(func(n):return n>=2).size()])
    if "center" in rules:log.append(["center",-1,hits[4]*3])
    if "corners" in rules:
        var corners:=[board[0],board[2],board[6],board[8]]
        if -1 not in corners:
            var same:=corners.all(func(c):return suit(c)==suit(corners[0]))
            var color:=corners.all(func(c):return suit(c)%2==suit(corners[0])%2)
            if color:log.append(["corners",-1,14 if same else 8])
    if "edges" in rules:
        var n:=0
        for i in 9:
            if board[i]<0:continue
            for j in [i+1,i+3]:
                if j>=9 or (j==i+1 and i%3==2) or board[j]<0:continue
                if rank_of(board[j])==rank_of(board[i]):n+=3
        if n:log.append(["edges",-1,n])
    var total:=0
    for item in log:total+=int(item[2])
    return {"log":log,"total":total}

func start(number:int)->void:
    data={"curve":2,"seed":number,"round":0,"deck":range(52),"rules":[],"history":[],"recaps":[]}
    _deal()

func shuffled(pool:Array,offset:int)->Array:
    var rng:=RandomNumberGenerator.new()
    rng.seed=int(data.seed)+int(data.round)*193+offset
    var result:=pool.duplicate()
    for i in range(result.size()-1,0,-1):
        var j:=rng.randi_range(0,i)
        var tmp=result[i]
        result[i]=result[j]
        result[j]=tmp
    return result

func _deal()->void:
    data.phase="play"
    data.board=[-1,-1,-1,-1,-1,-1,-1,-1,-1]
    data.draw=shuffled(data.deck,0)
    if data.seed==LESSON and data.round==0:
        for card in OPENING:data.draw.erase(card)
        for i in range(OPENING.size()-1,-1,-1):data.draw.append(OPENING[i])
    data.hand=[]
    data.discard=[]
    data.sequence=[]
    data.swaps=4 if "refresh" in data.rules else 2
    data.offers=[]
    data.undo={}
    data.used=false
    _fill()

func _fill()->void:
    while data.hand.size()<(5 if "choice" in data.rules else 4) and not data.draw.is_empty():
        data.hand.append(data.draw.pop_back())

func goal()->int:
    return GOALS[int(data.round)] if int(data.get("curve",1))>=2 else ORIGINAL_GOALS[int(data.round)]

func refresh(index:=-1)->bool:
    return discard([] if index==-1 else [index])

func _legal_picks(picks:Array)->bool:
    if data.phase!="play" or picks.size()>3:return false
    var seen:={}
    for i:int in picks:
        if i<0 or i>=data.hand.size() or seen.has(i):return false
        seen[i]=true
    return true

func discard(picks:Array)->bool:
    if not _legal_picks(picks) or data.swaps<=0 or data.draw.is_empty():return false
    var kept:=[]
    for i in data.hand.size():
        if picks.is_empty() or i in picks:data.discard.append(data.hand[i])
        else:kept.append(data.hand[i])
    data.hand=kept
    data.swaps-=1
    _fill()
    return true

# A row (or column) is read from the chosen starting square, wrapping
# within the same line first. Gaps from earlier hands are legal.
func destinations(count:int,start:int,vertical:bool,grip:int=0)->Array:
    if start<0 or start>8 or count<1 or count>3 or data.board[start]!=-1:return []
    if grip<0 or grip>=count:return []
    if grip>0:
        # The player can drag any raised card. Walk backwards along the
        # chosen line first, skipping occupied cells, to find card one.
        var at:=start
        var previous:=0
        for distance in range(1,3):
            at=posmod(at-3,9) if vertical else (start/3)*3+posmod(at-1,3)
            if data.board[at]>=0:continue
            previous+=1
            if previous==grip:return destinations(count,at,vertical)
        # The line itself has too few gaps. Wrap the group, preserving
        # which card is actually under the pointer and the other cards' order.
        var wrap:=destinations(count,start,vertical)
        if wrap.size()!=count:return []
        return wrap.slice(count-grip)+wrap.slice(0,count-grip)
    var result:=[]
    var along:=start/3 if vertical else start%3
    var across:=start%3 if vertical else start/3
    for turn in 3:
        var axis:=(across+turn)%3
        for offset in 3:
            var at:=((along if turn==0 else 0)+offset)%3
            var cell:=axis+3*at if vertical else axis*3+at
            if data.board[cell]<0:result.append(cell)
            if result.size()==count:return result
    return []

func preview(slot:int,i:int)->Dictionary:
    return plan([slot],i,false)

func plan(picks:Array,start:int,vertical:bool,grip:int=0)->Dictionary:
    if picks.is_empty() or not _legal_picks(picks):return {}
    var cells:=destinations(picks.size(),start,vertical,grip)
    if cells.is_empty():return {}
    var board:Array=data.board.duplicate()
    for n in cells.size():board[cells[n]]=data.hand[picks[n]]
    var result:=score(board,data.rules)
    var before:=score(data.board,data.rules)
    result.delta=int(result.total)-int(before.total)
    result.cells=cells
    result.lines=[]
    result.additions=[]
    var prior:={}
    for row:Array in before.log:
        if row[1]<0:prior[row[0]]=int(row[2])
    for row:Array in result.log:
        if row[1]>=0:
            for cell in cells:
                if cell in LINES[row[1]]:
                    result.lines.append(row)
                    break
        else:
            var delta:=int(row[2])-int(prior.get(row[0],0))
            if delta>0:result.additions.append([row[0],-1,delta])
    return result

# Count possible third cards on this square only. The pile is a multiset.
# Never draw, rank positions or expose which card will replace the placed one.

func continuations(slot:int,i:int)->Array:
    if data.phase!="play" or slot<0 or slot>=data.hand.size() or i<0 or i>=9 or data.board[i]>=0:return []
    var result:=[]
    for k:int in (8 if "diag" in data.rules else 6):
        var cells:Array=LINES[k]
        if i not in cells:continue
        var pair:=[data.hand[slot]]
        for j in cells:
            if data.board[j]>=0:pair.append(data.board[j])
        if pair.size()!=2:continue
        var held:=0
        var unseen:=0
        for n in data.hand.size():
            if n!=slot and line([pair[0],pair[1],data.hand[n]],data.rules)!="none":held+=1
        for candidate in data.draw:
            if line([pair[0],pair[1],candidate],data.rules)!="none":unseen+=1
        result.append([k,held,unseen])
    return result

func place(slot:int,i:int)->bool:
    return play_hand([slot],i,false)

func play_hand(picks:Array,start:int,vertical:bool,grip:int=0)->bool:
    if picks.is_empty() or not _legal_picks(picks):return false
    var cells:=destinations(picks.size(),start,vertical,grip)
    if cells.is_empty():return false
    if not data.used:
        data.undo={}
        for k in ["board","hand","draw","discard","sequence"]:
            if data.has(k):data.undo[k]=data[k].duplicate()
        data.undo.swaps=data.swaps
    for n in cells.size():
        if data.has("sequence"):data.sequence.append(cells[n])
        data.board[cells[n]]=data.hand[picks[n]]
    var order:=picks.duplicate()
    order.sort()
    order.reverse()
    for i in order:data.hand.remove_at(i)
    _fill()
    if -1 not in data.board:data.phase="lock"
    return true

func undo()->bool:
    if data.phase not in ["play","lock"] or data.undo.is_empty() or data.used:return false
    data.merge(data.undo,true)
    data.undo={}
    data.used=true
    data.phase="play"
    return true

func settle()->bool:
    if data.phase!="lock":return false
    var total:int=score(data.board,data.rules).total
    data.history.append(total)
    if not data.has("recaps"):data.recaps=[]
    # A restored older hand has no placement order. Keep its final board only.
    var order:Array=data.get("sequence",[])
    data.recaps.append({"round":int(data.round)+1,"board":data.board.duplicate(),"rules":data.rules.duplicate(),
        "goal":goal(),"sequence":order.duplicate() if order.size()==9 else []})
    if data.recaps.size()>5:data.recaps.pop_front()
    data.undo={}
    if total<goal():data.phase="lost"
    elif data.round==4:data.phase="won"
    else:
        data.phase="upgrade"
        data.offers=shuffled(RULES.filter(func(k):return k not in data.rules),91).slice(0,3)
    return true

func upgrade(id:String)->bool:
    if data.phase!="upgrade" or id not in data.offers:return false
    data.rules.append(id)
    data.phase="edit"
    return true

func edit(kind:String,i:int)->bool:
    if data.phase!="edit" or kind not in ["remove","clone","skip"]:return false
    if kind!="skip":
        if i<0 or i>8:return false
        var card:int=data.board[i]
        var index:int=data.deck.find(card)
        if index<0:return false
        if kind=="remove":data.deck.remove_at(index)
        else:data.deck.append(52*(1+int(data.round))+card%52)
    data.round+=1
    _deal()
    return true

func restore(save:Dictionary)->void:
    data=save.duplicate(true)
    for key in ["seed","round","swaps","curve"]:
        if data.has(key):data[key]=int(data[key])
    if data.undo.has("swaps"):data.undo.swaps=int(data.undo.swaps)
    for state:Dictionary in [data,data.undo]:
        for key in ["hand","board","draw","discard","deck","history","sequence"]:
            if state.has(key):state[key]=state[key].map(func(n):return int(n))

    for row:Dictionary in data.get("recaps",[]):
        for k in ["round","goal"]:row[k]=int(row[k])
        for k in ["board","sequence"]:row[k]=row[k].map(func(n):return int(n))

# Rebuild a view of a past move without looking at the current draw pile.
static func rewind(record:Dictionary,count:int)->Dictionary:
    var board:Array=record.board.duplicate()
    var seq:Array=record.sequence
    var last:=-1
    var gain:=0
    if seq.size()==9:
        count=clampi(count,0,9)
        for i in range(count,9):board[seq[i]]=-1
        if count>0:
            last=seq[count-1]
            var prior:=board.duplicate()
            prior[last]=-1
            gain=int(score(board,record.rules).total)-int(score(prior,record.rules).total)
    return {"board":board,"last":last,"gain":gain,"tally":score(board,record.rules)}
