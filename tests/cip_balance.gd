extends SceneTree
## No peeking at the draw order. All policies see the same 1,000 seeded openings.
const Game=preload("res://scripts/chess_corner/squares.gd")
var failures:=0
var scenarios:=1000
var directory:="user://"
var cache:={}
var redraw:="--test-redraw" in OS.get_cmdline_user_args()

func _initialize()->void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):directory=arg.trim_prefix("--qa-out=")
    DirAccess.make_dir_recursive_absolute(directory)
    run.call_deferred()

func check(ok:bool,reason:String)->void:
    if not ok:
        failures+=1
        if failures<=4:push_error(reason)

static func rank_open(board:Array,rules:Array)->float:
    var value:=float(Game.score(board,rules).total)
    if board[4]>=0:value+=.1
    for i in (8 if "diag" in rules else 6):
        var line:Array=Game.LINES[i]
        var a:int=board[line[0]]
        var b:int=board[line[1]]
        var c:int=board[line[2]]
        if int(a<0)+int(b<0)+int(c<0)!=1:continue
        if a<0:a=c
        elif b<0:b=c
        var gap:=absi(Game.rank_of(a)-Game.rank_of(b))
        if gap==0:value+=1.3
        elif gap<=2:value+=1.2
        if Game.suit(a)==Game.suit(b):value+=.9
    return value

static func options(d:Dictionary,board:Array,skip:=-1)->Array:
    var moves:=[]
    for k in d.hand.size():
        if k==skip:continue
        for i in 9:
            if board[i]!=-1:continue
            board[i]=d.hand[k]
            var v:=rank_open(board,d.rules)
            board[i]=-1
            moves.append([v,i,k])
    moves.sort_custom(func(x,y):
        if x[0]!=y[0]:return x[0]>y[0]
        if x[2]!=y[2]:return x[2]<y[2]
        return x[1]<y[1])
    return moves

static func pick(d:Dictionary,mode:String,rng:RandomNumberGenerator)->Array:
    if mode=="random":
        var empty:=[]
        for i in 9:
            if d.board[i]==-1:empty.append(i)
        return [0,empty[rng.randi_range(0,empty.size()-1)],rng.randi_range(0,d.hand.size()-1)]
    var moves:=options(d,d.board)
    var choice:Array=moves.front()
    if mode=="ahead" and d.board.count(-1)>1:
        var high:=-1.0
        for move:Array in moves.slice(0,3):
            d.board[move[1]]=d.hand[move[2]]
            var best:Array=options(d,d.board,move[2]).front()
            d.board[move[1]]=-1
            var total:float=best[0]+move[0]*.08
            if total>high:
                choice=move
                high=total
    return choice

func simulate(number:int,mode:String)->Dictionary:
    var game:=Game.new()
    game.start(number)
    var rng:=RandomNumberGenerator.new()
    rng.seed=number*97+1
    var d:=game.data
    var turns:=0
    var swaps:=0
    var first:Array=d.hand.duplicate()
    while not d.phase in ["won","lost"] and turns<84:
        turns+=1
        match d.phase:
            "play":
                # A separate experiment. No knowledge of the draw order.
                # Try a fresh hand only if the last square would fall short.
                if redraw and mode!="random" and d.swaps>0 and d.board.count(-1)==1:
                    var best:=0
                    for slot:int in d.hand.size():
                        best=maxi(best,int(game.preview(slot,d.board.find(-1)).total))
                    if best<game.goal():
                        check(game.refresh(),"legal redraw")
                        swaps+=1
                        continue
                var move:=pick(d,mode,rng)
                if not game.place(move[2],move[1]):break
            "lock":
                var pool:Array=d.hand+d.draw+d.board+d.discard
                pool.sort()
                var deck:Array=d.deck.duplicate()
                deck.sort()
                check(pool==deck and -1 not in d.board,"card conservation")
                check(game.settle() and not game.settle(),"one settlement")
            "upgrade":
                var key:String=d.offers.front()
                check(game.upgrade(key) and not game.upgrade(key),"one reward")
            "edit":
                check(game.edit(["remove","clone","skip"][number%3],4),"legal edit")
    check(turns<=78 and d.phase in ["won","lost"],"finite, no blocked draw")
    return {"redraws":swaps,"seed":number,"first":first,"score":d.history,"rules":d.rules,"won":d.phase=="won","gap":maxi(0,game.goal()-int(d.history.back()))}

func run()->void:
    var start:=Time.get_ticks_msec()
    var report:={"redraw":redraw,"goals":Game.GOALS,"samples":scenarios,"failures":0}
    for policy in ["random","greedy","ahead"]:
        var scores:=[[],[],[],[],[]]
        var reached:=[0,0,0,0,0]
        var passed:=[0,0,0,0,0]
        var rules:={}
        var gaps:={}
        var history:=[]
        var redraws:=0
        var stream:=FileAccess.open(directory.path_join("squares-"+policy+".jsonl"),FileAccess.WRITE)
        for n in range(1,scenarios+1):
            var result:=simulate(n,policy)
            if policy=="random":cache[n]=result.first
            else:check(cache[n]==result.first,"same hand at seed "+str(n))
            stream.store_line(JSON.stringify(result))
            redraws+=int(result.redraws)
            history.append(int(result.score.back()))
            for i in result.score.size():
                reached[i]+=1
                if result.score[i]>=Game.GOALS[i]:passed[i]+=1
                scores[i].append(result.score[i])
            for r in result.rules:
                if not rules.has(r):rules[r]={"chosen":0,"won":0}
                rules[r].chosen+=1
                rules[r].won+=int(result.won)
            if not result.won:gaps[str(result.gap)]=int(gaps.get(str(result.gap),0))+1
        stream.close()
        history.sort()
        var stats:=[]
        for series:Array in scores:
            series.sort()
            stats.append([] if series.is_empty() else [series[0],series[series.size()/2],series[int(series.size()*.9)],series.back()])
        report[policy]={"redraws":redraws,"reached":reached,"passed":passed,"min_median_p90_max":stats,"last_round_median":history[scenarios/2],"upgrade_results":rules,"loss_deficit":gaps}
        print("POLICY ",policy," ",passed," ",stats)
    report.failures=failures
    report.elapsed_ms=Time.get_ticks_msec()-start
    var file:=FileAccess.open(directory.path_join("balance.json"),FileAccess.WRITE)
    file.store_string(JSON.stringify(report,"  "))
    file.close()
    print("BALANCE ",failures," failures ",report.elapsed_ms," ms")
    quit(int(failures>0))
