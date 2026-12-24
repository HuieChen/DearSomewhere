extends SceneTree
## Load actual JSON rather than handing typed values directly to a mock reader.
const Journey=preload("res://scripts/campaign/five_day_state.gd")
var checks:=0
var errors:Array[String]=[]

func check(ok:bool,detail:String)->void:
    checks+=1
    if not ok:errors.append(detail)

func write_slot(path:String,data:Dictionary)->void:
    var file:=FileAccess.open(path,FileAccess.WRITE)
    file.store_string(JSON.stringify(data))
    file.close()

func _initialize()->void:
    if not OS.get_user_data_dir().contains("letter-office-qa"):
        quit(2)
        return
    var j:=Journey.new()
    j.path="user://passages-%d.json"%Time.get_ticks_usec()
    check(j.token()==":-1" and j.token("maya_truth")=="maya_truth:-1","street before chapter selection")
    write_slot(j.path+".bak",j._first_morning())
    var good:={"token":"first","turn":2,"group":0,"line":"speech-a","part":1,"fragment":0,"asked":true,"in_reply":false}
    var legacy:={"token":"second","page":1}
    # JSON numbers return as floats, even inside nested cursor dictionaries.
    var on_disk:Dictionary=JSON.parse_string(JSON.stringify(good))
    var old_page:Dictionary=JSON.parse_string(JSON.stringify(legacy))
    for day in range(1,6):
        var s:Dictionary=j._first_morning()
        s.day=day
        s.flags.mayor_reply="decline"
        s.events.grandmother.work["0"]={"answer":{"seen":[1]},"bookmark":good}
        s.conversation_stops={"visit/right":good,"exchange/legacy":legacy,"exchange/trial":legacy}
        var broken:Array=[null,[],false,42,{"token":null},{"token":"bad","line":3},{"token":"bad","asked":"false"},{"token":"bad","in_reply":1}]
        for field in ["page","turn","group","fragment","part"]:
            for invalid in [null,-2,0.5,{},2147483648]:
                var value:={"token":"bad"}
                value[field]=invalid
                broken.append(value)
        for index in broken.size():
            s.conversation_stops[str(index)]=broken[index]
            s.events.mayor.work[str(index)]={"answer":{"seen":[0]},"bookmark":broken[index]}
        write_slot(j.path,s)
        var source:=FileAccess.get_sha256(j.path)
        check(j.load_journey() and not j.recovered_backup and j.state.day==day,"prefer primary %d"%day)
        check(FileAccess.get_sha256(j.path)==source,"read only %d"%day)
        check(j.state.flags.get("mayor_reply")=="decline","retain earlier reply %d"%day)
        check(j.state.conversation_stops.size()==2 and j.conversation_stop("visit/right","first")==on_disk and j.conversation_stop("exchange/legacy","second")==old_page,"valid conversations %d"%day)
        check(j.work("grandmother").get("bookmark")==on_disk,"letter bookmark %d"%day)
        for index in broken.size():
            var job:Dictionary=j.state.events.mayor.work[str(index)]
            check(not job.has("bookmark") and job.answer.seen==[0],"day %d invalid cursor %d"%[day,index])
        check(j.save() and j.load_journey() and j.state.conversation_stops.size()==2,"second load %d"%day)
        if day>1:
            var slot:Dictionary=s.duplicate(true)
            slot.day=day-1
            j.state.chapter_saves={str(day-1):slot}
            check(j.select_chapter(day-1) and j.state.conversation_stops.size()==2,"previous day %d"%day)
            check(j.select_chapter(day) and j.state.flags.mayor_reply=="decline","return day %d"%day)
    for id:String in ["old_quarrel","cat_letter"]:
        var flag:String=j.event(id).steps[2].flag
        for option in j.event(id).steps[2].options:
            var s:Dictionary=j._first_morning()
            s.day=j.event(id).day
            s.events[id].step=3
            s.events[id].choices["2"]={"choice":"broken"}
            s.flags[flag]=option.id
            write_slot(j.path,s)
            check(j.load_journey() and j.state.flags[flag]==option.id and j.state.events[id].choices["2"].choice==option.id,"restore known "+option.id)
            s.events[id].choices["2"].choice=option.id
            s.flags[flag]="broken"
            write_slot(j.path,s)
            check(j.load_journey() and j.state.flags[flag]==option.id,"prefer committed "+option.id)
            s.events[id].choices["2"].choice="broken"
            write_slot(j.path,s)
            check(j.load_journey() and j.state.events[id].step==2 and not j.state.flags.has(flag),"never skip undecided "+id)
    # Reopening a chapter must neither rewrite the handoff nor mint a photo early.
    for id:String in ["xanni_photo","food_truck_photo","theo_photo","maya_photo"]:
        var photo:Dictionary=Journey.Photos.info(id)
        var copy:Dictionary=j._first_morning()
        copy.day=j.event(photo.event).day
        var progress:Dictionary=copy.events[photo.event]
        progress.step=int(photo.step)
        write_slot(j.path,copy)
        check(j.load_journey() and not j.state.evidence.has(id),"no premature "+id)
        progress.step+=1
        progress.done=progress.step==j.event(photo.event).steps.size()
        write_slot(j.path,copy)
        check(j.load_journey() and j.state.evidence.get(id)==photo.note,"repair missing "+id)
        copy.evidence[id]="handoff "+id
        write_slot(j.path,copy)
        check(j.load_journey() and j.state.evidence.get(id)==copy.evidence[id],"preserve handoff "+id)
    # Core story state cannot be guessed from an ill-typed value.
    var intact:Dictionary=j._first_morning()
    intact.private_sheet="private draft"
    write_slot(j.path+".bak",intact)
    for key in ["briefings","intro_turn","intro_seen","private_sheet","collected"]:
        var damaged:Dictionary=j._first_morning()
        if key=="collected":damaged.events.mayor.collected="false"
        elif key=="briefings":damaged.briefings={"1":"false"}
        else:damaged[key]=[]
        write_slot(j.path,damaged)
        check(j.load_journey() and j.recovered_backup and j.state.get("private_sheet")=="private draft","use safe backup for "+key)
    print("PASSAGE_PROBE failures before table read ",errors.size()," ",errors.slice(0,3))
    for bad in [null,[],0,"broken"]:
        var s:Dictionary=j._first_morning()
        s.day=5
        s.conversation_stops=bad
        write_slot(j.path,s)
        check(j.load_journey() and j.state.get("conversation_stops",{}) is Dictionary and j.state.day==5 and not j.recovered_backup,"malformed table "+str(bad))
    print("CHECKPOINT_INTEGRITY ",checks," checks / ",errors.size()," failures ",errors.slice(0,6))
    quit(int(not errors.is_empty()))

