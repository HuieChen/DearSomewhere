extends RefCounted
## One satchel of 52 cards. A round ends when the postmark is reached.
## No state is spent by lifting, sorting or previewing a combination.
const GOALS:=[95,165,270,405,550]
const TYPES:=[
    ["单张","High card",4,1],["对子","Pair",10,2],["两对","Two pair",16,2],
    ["三条","Three of a kind",18,3],["顺子","Straight",25,4],["同花","Flush",30,4],
    ["葫芦","Full house",38,5],["四条","Four of a kind",50,6],["同花顺","Straight flush",70,7]]
const STAMPS:={
    "pair":["双份","Double post","对子、两对多 2 倍率","Pairs and two pair gain +2 mult."],
    "triple":["厚信","Thick letters","三条、葫芦、四条多 3 倍率","Triples, full houses and quads gain +3 mult."],
    "straight":["沿街","Down the street","顺子、同花顺多 4 倍率","Straights gain +4 mult."],
    "flush":["同乡","Hometown","同花、同花顺多 3 倍率","Flushes gain +3 mult."],
    "scraps":["余白","In the margin","每留一张手牌加 3 点","Each card held adds 3 points."],
    "choice":["大邮袋","Big satchel","手牌上限加一","Hold one more card."],
    "refresh":["回邮","Return post","每轮多换两次牌","Two extra discards each round."],
    "echo":["回声","Echo","连邮再加 3 倍率","Linked hands gain +3 more mult."],
    "edges":["末班车","Last post","每轮最后一手加 4 倍率","Final hand of a round gains +4 mult."],
    "center":["加急","Express","每轮第一手加 24 点","First hand each round adds 24 points."],
    "corners":["四季","Four seasons","四种花色齐，加 28 点","All four suits together add 28 points."],
    "color":["朱印","Red seal","参与计分的红牌每张加 6 点","Each scoring red card adds 6 points."]}
var run:Dictionary={}
var rng:=RandomNumberGenerator.new()

static func rank(id:int)->int:return 14 if id%13==0 else id%13+1
static func suit(id:int)->int:return floori(float(id%52)/13)
static func value(id:int)->int:return 11 if rank(id)==14 else mini(10,rank(id))

func start(seed_value:int=0,first_deal:=false)->void:
    if seed_value==0:rng.randomize()
    else:rng.seed=seed_value
    run={"version":1,"round":0,"stamps":[],"deck":range(52),"total":0,"seed":str(rng.seed),"phase":"play"}
    _deal(first_deal)

func restore(data:Dictionary)->bool:
    if not str(data.get("rng","")).is_valid_int() or not data.get("last_score") is Dictionary:return false
    if data.get("version")!=1 or not str(data.get("phase","")) in ["play","won","lost","upgrade"]:return false
    for key in ["round","hands","swaps","score","total","last_suit"]:
        if not data.get(key) is float and not data.get(key) is int:return false
    for key in ["deck","hand","draw","last","stamps","offers"]:
        if not data.get(key) is Array:return false
    var next:=data.duplicate(true)
    for key in ["round","hands","swaps","score","total","last_suit"]:next[key]=int(next[key])
    if next.round<0 or next.round>=GOALS.size() or next.hand.size()>9 or next.deck.size()<20:return false
    for key in ["deck","hand","draw","last"]:
        var seen:={}
        for i in next[key].size():
            var raw=next[key][i]
            if not raw is int and not raw is float:return false
            var id:=int(raw)
            if raw!=id:return false
            if id<0 or seen.has(id):return false
            seen[id]=true
            next[key][i]=id
    if next.last.size()>5 or (next.last.is_empty() and next.phase!="play"):return false
    for id in next.draw:
        if id not in next.deck:return false
    for id in next.last:
        if id not in next.deck or id in next.draw or id in next.hand:return false
    for id in next.hand:
        if id in next.draw or id not in next.deck:return false
    if next.phase=="play" and (next.hand.is_empty() or next.hands<1):return false
    if not next.last.is_empty():
        for key in ["kind","points","mult","score"]:
            if not next.last_score.get(key) is int and not next.last_score.get(key) is float:return false
            next.last_score[key]=int(next.last_score[key])
        if not next.last_score.get("scoring") is Array or next.last_score.kind<0 or next.last_score.kind>=TYPES.size():return false
        if next.last_score.scoring.is_empty():return false
        for i in next.last_score.scoring.size():
            var face=next.last_score.scoring[i]
            if not face is int and not face is float:return false
            if face!=int(face) or int(face) not in next.last:return false
            next.last_score.scoring[i]=int(face)
    for k in next.stamps+next.offers:
        if k not in STAMPS:return false
    if next.phase=="upgrade" and next.offers.size()!=3:return false
    run=next
    rng.state=int(run.rng)
    return true

func _shuffle(items:Array)->void:
    for i in range(items.size()-1,0,-1):
        var j:=rng.randi_range(0,i)
        var old=items[i]
        items[i]=items[j]
        items[j]=old
    run.rng=str(rng.state)

func _deal(lesson:bool)->void:
    run.merge({"phase":"play","score":0,"hands":3,"swaps":4 if "refresh" in run.stamps else 2,
        "hand":[],"last":[],"last_suit":-1,"last_score":{},"offers":[],"draw":run.deck.duplicate()},true)
    _shuffle(run.draw)
    if lesson:
        run.hand=[2,16,30,44,6,19,37,39]
        for id in run.hand:run.draw.erase(id)
    refill()

func refill()->void:
    while run.hand.size()<(9 if "choice" in run.stamps else 8) and not run.draw.is_empty():
        run.hand.append(run.draw.pop_back())

func target()->int:return GOALS[run.round]

func preview(ids:Array)->Dictionary:
    if ids.is_empty() or ids.size()>5 or run.phase!="play":return {}
    var groups:={}
    var suits:={}
    var sorted:=ids.duplicate()
    for id:int in sorted:
        if not id in run.hand or ids.count(id)!=1:return {}
        var v:=rank(id)
        if not groups.has(v):groups[v]=[]
        groups[v].append(id)
        suits[suit(id)]=true
    var ranks:=groups.keys()
    ranks.sort()
    var flush:=ids.size()==5 and suits.size()==1
    var straight:bool=ranks.size()==5 and (ranks[4]-ranks[0]==4 or ranks==[2,3,4,5,14])
    ranks.sort_custom(func(a,b):return groups[a].size()>groups[b].size() if groups[a].size()!=groups[b].size() else a>b)
    var count:int=groups[ranks[0]].size()
    var two:bool=ranks.size()>1 and groups[ranks[1]].size()==2
    var kind:=0
    if straight and flush:kind=8
    elif count>=4:kind=7
    elif count==3 and two:kind=6
    elif flush:kind=5
    elif straight:kind=4
    elif count==3:kind=3
    elif count==2:kind=2 if two else 1
    var scoring:Array=groups[ranks[0]].duplicate()
    # A copied card may be the fifth of a rank. The first four count in play order.
    if kind==7:scoring=scoring.slice(0,4)
    elif kind in [4,5,6,8]:scoring=ids.duplicate()
    elif kind==2:scoring.append_array(groups[ranks[1]])
    # Link the next post by continuing the suit the player ended on.
    var link:=suit(ids.front())==int(run.last_suit)
    var base:int=TYPES[kind][2]
    var mult:int=TYPES[kind][3]+int(link)
    for id:int in scoring:
        base+=value(id)
        if "color" in run.stamps and suit(id)%2==1:base+=6
    for stamp in run.stamps:
        match stamp:
            "pair":mult+=2 if kind in [1,2] else 0
            "triple":mult+=3 if kind in [3,6,7] else 0
            "straight":mult+=4 if straight else 0
            "flush":mult+=3 if flush else 0
            "scraps":base+=3*(run.hand.size()-ids.size())
            "echo":mult+=3 if link else 0
            "edges":mult+=4 if run.hands==1 else 0
            "center":base+=24 if run.hands==3 else 0
            "corners":base+=28 if suits.size()==4 else 0
    return {"kind":kind,"points":base,"mult":mult,"score":base*mult,"link":link,"scoring":scoring}

func use(ids:Array,discard:=false)->bool:
    var result:=preview(ids)
    if result.is_empty() or (discard and (run.swaps<=0 or run.draw.size()<ids.size())):return false
    for id in ids:run.hand.erase(id)
    if discard:run.swaps-=1
    else:
        run.last=ids.duplicate()
        run.last_score=result
        run.last_suit=suit(ids.back())
        run.hands-=1
        run.score+=result.score
        run.total+=result.score
    if run.score>=target():
        if run.round==GOALS.size()-1:run.phase="won"
        else:
            var offers:=STAMPS.keys().filter(func(k):return k not in run.stamps)
            _shuffle(offers)
            run.offers=offers.slice(0,3)
            run.phase="upgrade"
    elif run.hands<=0:run.phase="lost"
    else:refill()
    return true

func choose(stamp:String,edit_id:=-1,copy:=false)->bool:
    if run.phase!="upgrade" or stamp not in run.offers:return false
    if edit_id>=0:
        if edit_id not in run.hand:return false
        if copy:
            var extra:=edit_id+52
            while extra in run.deck:extra+=52
            run.deck.append(extra)
        else:run.deck.erase(edit_id)
    run.stamps.append(stamp)
    run.round+=1
    _deal(false)
    return true
