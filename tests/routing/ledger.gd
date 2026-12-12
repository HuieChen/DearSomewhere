extends RefCounted
## Isolated exercise. The journal holds only accepted actions. Locations and
## permissions are derived on replay, never restored from a UI snapshot.
const SCHEMA := "solmere-practice-1"
const ISSUE_DAY := 19
const MOVE_DAY := 18
const CLAIMS := [
    {"number":"P71","power":"collect"},
    {"number":"P17","power":"carry"},
    {"number":"P17","power":"collect"}
]
const SITES := ["market","centre"]
const PIECE := Vector2(278,182)
const TARGET := [Vector2(461,106),Vector2(164,221)]
const SNAP := 46.0
var path := "user://solmere-practice/dispatch.json"
var logbook:Array=[]
var recovered:=false
var blocked:=false
var busy:=false

func facts()->Dictionary:
    var out:Dictionary={}
    for action:Dictionary in logbook:
        out[action.id]=action.destination
    return out

func venue()->String:
    return "centre" if facts().has("notice") else "market"

func proof()->String:
    var done:=facts()
    if not done.has_all(["notice","letter","order"]):return ""
    if done.letter==done.order:return "joint" if done.letter=="centre" else "old"
    return "split"

func clashes(person:int,site:String)->Array:
    var reasons:=[]
    if person<0 or person>=CLAIMS.size() or not site in SITES:return ["unknown"]
    if CLAIMS[person].power!="collect":reasons.append("authority")
    if CLAIMS[person].number!="P17":reasons.append("number")
    if site!=SITES[int(ISSUE_DAY>=MOVE_DAY)]:reasons.append("date")
    return reasons

func fits(index:int,point:Vector2,turn:int)->bool:
    return index in [0,1] and turn%4==0 and point.distance_to(TARGET[index])<=SNAP

func check(id:String,destination:String)->String:
    var done:=facts()
    if done.has(id):return "done"
    match id:
        "notice":
            if destination!="cici":return "clerk" if destination==venue() else "moved"
        "letter","order":
            if destination not in SITES:return "recipient"
            if destination!=venue():return "moved"
        "venue":
            if proof().is_empty():return "incomplete"
            if destination!=("side_gate" if proof()=="joint" else "main_gate"):return "notice_date"
        "parcel":
            var pair:=destination.split("/")
            if pair.size()!=2 or not pair[0] in ["0","1","2"]:return "unknown"
            var problems:=clashes(int(pair[0]),pair[1])
            if not problems.is_empty():return problems.front()
        "map","photo":
            if id=="photo" and not done.has("map"):return "incomplete"
            var parts:=destination.split("/")
            if parts.size()!=3:return "unknown"
            for n:String in parts:
                if not n.is_valid_int():return "unknown"
            if not fits(int(id=="photo"),Vector2(int(parts[0]),int(parts[1])),int(parts[2])):return "align"
        "redirect":
            if not done.has("photo"):return "incomplete"
            if destination!="market":return "forward"
        _:return "unknown"
    return "ok"

func request(id:String,destination:String,expected:int)->String:
    if blocked or busy:return "locked"
    if facts().get(id,null)==destination:return "replay"
    if expected!=logbook.size():return "stale"
    var result:=check(id,destination)
    if result!="ok":return result
    busy=true
    var next:=logbook.duplicate(true)
    next.append({"id":id,"destination":destination})
    if _write(next):
        logbook=next
        recovered=false
    else:result="save"
    busy=false
    return result

func _encode(entries:Array)->String:
    return JSON.stringify({"schema":SCHEMA,"events":entries,"digest":JSON.stringify(entries).sha256_text()})

func _write(entries:Array)->bool:
    var dest:=ProjectSettings.globalize_path(path)
    if DirAccess.make_dir_recursive_absolute(dest.get_base_dir())!=OK:return false
    var raw:=_encode(entries)
    var tmp:=dest+".tmp"
    var file:=FileAccess.open(tmp,FileAccess.WRITE)
    if file==null:return false
    file.store_string(raw)
    file.flush()
    var ok:=file.get_error()==OK
    file.close()
    if not ok or FileAccess.get_file_as_string(tmp)!=raw:return false
    if not recovered and FileAccess.file_exists(dest):
        if DirAccess.copy_absolute(dest,dest+".bak")!=OK:return false
    return DirAccess.rename_absolute(tmp,dest)==OK

func restore()->void:
    logbook=[]
    recovered=false
    blocked=false
    for file:String in [path,path+".bak"]:
        if not FileAccess.file_exists(file):continue
        blocked=true
        var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(file))
        if not data is Dictionary or data.get("schema")!=SCHEMA:continue
        if not data.get("events") is Array or data.events.size()>8:continue
        if JSON.stringify(data.events).sha256_text()!=data.get("digest"):continue
        logbook=[]
        for e:Variant in data.events:
            if not e is Dictionary or not e.get("id") is String or not e.get("destination") is String:break
            if check(e.id,e.destination)!="ok":break
            logbook.append(e.duplicate(true))
        if logbook.size()==data.events.size():
            blocked=false
            recovered=file!=path
            return
        logbook=[]
