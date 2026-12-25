extends SceneTree
## Enumerate the authored branches without writing thousands of artificial
## user saves. Each fork uses normal submission, dependency and validation rules.
const Answers=preload("res://tests/five_day_state_smoke.gd")
class Run extends "res://scripts/campaign/five_day_state.gd":
    func save()->bool:return true

const OPTIONS:={
    "returned_mayor:2":["ask","decline"],
    "maya_truth:2":["listen","acknowledge"],"old_quarrel:2":["intact","hold","contact","edit"],
    "old_quarrel:5":[[0],[1],[0,1],[2],[0,2],[1,2],[0,1,2],[3],[0,3],[1,3],[0,1,3],[2,3],[0,2,3],[1,2,3],[0,1,2,3]],
    "dog_gift:1":["garden","desk"],"cover_letter:1":[[],[0],[1],[0,1]],
    "last_letter:2":["bag","attic"],"performance:0":["keep","rae","later"]
}
const ORDERS:=[[1,2,3],[1,3,2],[2,1,3],[2,3,1],[3,1,2],[3,2,1]]
var seen:={}
var fault:=""
var game:=Run.new()
var reloads:=0

static func advance(g,option:Variant=null)->String:
    if g.day_complete() and not g.state.finished:
        for i in g.catalog.nights[int(g.state.day)-1].objects.size():
            if not g.inspect_attic(i):return "attic"
        return "" if g.sleep() else "sleep"
    if g.token()=="war_letter:0" and not g.collect_mail("war_letter",["war_letter","cici_forward","blank"]):return "collect"
    var key:String=g.token()
    var item:Dictionary=g.current_step()
    if item.is_empty():return "unreachable"
    var answer:Dictionary=Answers.solve(item)
    if key=="returned_mayor:0":answer.return_disposition="signed_return"
    if key=="food_application:2" and not g.remember("food_application","stash_recovered",true):return "stash"
    if key=="mayor:4" and not g.give_bone(key,item.place):return "bone"
    if option!=null and item.kind=="choice":
        answer.choice=option
        if option in ["open","edit"]:answer.extracted=true
    if option is Array:answer.strikes=option.duplicate()
    var problem:String=g.submit(key,answer,item.place)
    if problem.is_empty() and key=="performance:0" and not g.decide_last_photo(option):return "photo"
    return problem

static func snapshot_at(stop:String,number:int)->Dictionary:
    var g:=Run.new()
    if not g.new_journey():return {}
    for n in 145:
        if g.token()==stop:
            g.state.intro_seen=true
            g.state.briefings={str(int(g.state.day)):true}
            g.state.events[g.current_id()].collected=true
            return g.state
        var key:String=g.token()
        var option:Variant=null
        if OPTIONS.has(key):
            var index:int=number
            if key=="maya_truth:2":index=number/4
            if key=="returned_mayor:2":index=number/2
            if key=="old_quarrel:5":index=number/4
            option=OPTIONS[key][index%OPTIONS[key].size()]
        var error:=advance(g,option)
        if not error.is_empty():
            push_error("route "+key+" "+error)
            break
    return {}

func _initialize()->void:
    if not game.new_journey():quit(1);return
    walk({})
    print("CHOICE_GRID branches=",seen.size()," reloads=",reloads," error=",fault)
    quit(0 if seen.size()==20736 and fault.is_empty() else 1)

# Use the real JSON reader's type checks and chapter migration. This is an
# in-memory round trip. Process restarts are covered by choice_relaunch.gd.
func round_trip(decisions:Dictionary)->bool:
    var decoded:Variant=JSON.parse_string(JSON.stringify(game.state))
    if not game._valid_save(decoded):
        fault="unreadable "+game.token()
        return false
    var before:=game.token()
    game.state=decoded
    game._restore_active_chapter()
    if game.token()!=before:
        fault="next event changed "+before+" to "+game.token()
        return false
    for flag:String in decisions:
        if game.state.flags.get(flag)!=decisions[flag]:
            fault="changed "+flag+" at "+before
            return false
    reloads+=1
    return true

func walk(decisions:Dictionary)->void:
    while fault.is_empty() and not game.state.finished:
        var key:=game.token()
        # Suspended chapters are never re-selected during forward enumeration.
        game.state.erase("chapter_saves")
        if not OPTIONS.has(key):
            fault=advance(game)
            if not fault.is_empty():fault=key+" "+fault
            continue
        var saved:=game.state.duplicate(true)
        for choice:Variant in OPTIONS[key]:
            var planned:=decisions.duplicate()
            var flag:String=game.current_step().get("flag","last_photo_choice")
            planned[flag]=JSON.parse_string(JSON.stringify(choice))
            fault=advance(game,choice)
            if not fault.is_empty():fault=key+" "+fault;return
            if not round_trip(planned):return
            walk(planned)
            if not fault.is_empty():return
            game.state=saved.duplicate(true)
        return
    if not fault.is_empty():return
    if not round_trip(decisions):return
    if not game.select("anonymous"):fault="unavailable postgame";return
    var ending:=game.state.duplicate(true)
    for order:Array in ORDERS:
        game.state=ending.duplicate(true)
        for n:int in order:
            if not game.sort_unsigned(n) or game.token()!="anonymous:"+str(n):fault="wrong envelope";return
            fault=advance(game)
            if not fault.is_empty():return
        if not game.state.events.anonymous.done or not game.state.finished:fault="not signed";return
        for flag:String in decisions:
            if game.state.flags.get(flag)!=decisions[flag]:fault="changed "+flag;return
        if game.state.evidence.has("last_photo")!=(decisions.last_photo_choice=="keep"):fault="photo";return
        seen[JSON.stringify([decisions,order])]=true
        if seen.size()%2880==0:print("CROSSED ",seen.size())
