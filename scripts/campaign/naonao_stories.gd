extends RefCounted
## Only approved, individually reviewed transcriptions can be included here.
## The research bank belongs outside both the project and the export.
const RELEASED:Array=[]

static func appropriate(state:Dictionary,token:String)->bool:
    if state.get("flight_pending",false) or state.get("finished",false):return false
    if int(state.get("day",0)) not in [2,3,4,5]:return false
    if token.get_slice(":",0) in ["war_letter","old_quarrel","maya_truth","maya_private","maya_fracture","rae","last_letter","performance","somewhere"]:return false
    for id in ["war_letter","old_quarrel","last_letter"]:
        var row:Dictionary=state.get("events",{}).get(id,{})
        if id=="last_letter" and (row.get("collected",false) or row.get("done",false)):return false
        if not row.get("done",false) and (row.get("collected",false) or int(row.get("step",0))>0):return false
    return true

static func eligible(catalog:Array,spot:String)->Array:
    var result:=[]
    for entry:Dictionary in catalog:
        if not entry.get("enabled",false) or not entry.get("id","").begins_with("J"):continue
        if not entry.get("source_url","").begins_with("https://") or entry.get("locator","").is_empty():continue
        if entry.get("rights_review")!="approved" or entry.get("sensitivity_review")!="approved":continue
        if entry.get("translation_review")!="approved" or entry.get("humor_review")!="approved":continue
        if entry.get("zh","").strip_edges()=="" or entry.get("en","").strip_edges()=="":continue
        var tags:Array=entry.get("scene",[])
        if "casual" in tags or spot in tags:result.append(entry)
    return result

static func draw(state:Dictionary,catalog:Array,lang:String,spot:String,again:bool,rng:RandomNumberGenerator)->Dictionary:
    var pool:=eligible(catalog,spot)
    if pool.is_empty():return {}
    var prev:Dictionary=state.get("naonao_stories",{}).get(lang,{})
    var heard:Array=prev.get("heard",[]).duplicate()
    var pending:=pool.filter(func(r:Dictionary):return r.id not in heard)
    if pending.is_empty():
        # A local subset cannot start the next cycle for the entire town.
        if not again:return {}
        for entry:Dictionary in catalog:
            var tags:Array=entry.get("scene",[])
            if tags.is_empty() or entry.get("id","") in heard:continue
            if not eligible([entry],str(tags.front())).is_empty():return {}
        heard=[]
        pending=pool.duplicate()
    var last:String=prev.get("last","")
    if pending.size()>1:pending=pending.filter(func(row:Dictionary):return row.id!=last)
    var selected:Dictionary=pending[rng.randi_range(0,pending.size()-1)]
    heard.append(selected.id)
    return {"text":selected[lang],"id":selected.id,"next":{"heard":heard,"last":selected.id}}

static func claim(journey,entry:Dictionary,lang:String)->bool:
    var old:Variant=journey.state.get("naonao_stories")
    var reading:Dictionary=old.duplicate(true) if old is Dictionary else {}
    reading[lang]=entry.next
    journey.state.naonao_stories=reading
    if journey.save():return true
    if old==null:journey.state.erase("naonao_stories")
    else:journey.state.naonao_stories=old
    return false

static func has_next(journey,lang:String,spot:String,repeat:bool)->bool:
    if RELEASED.is_empty() or not appropriate(journey.state,journey.token()):return false
    return not draw(journey.state,RELEASED,lang,spot,repeat,RandomNumberGenerator.new()).is_empty()
