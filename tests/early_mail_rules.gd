extends SceneTree

const State = preload("res://scripts/campaign/five_day_state.gd")
var failures:=0
var checks:=0

func check(ok:bool,label:String)->void:
    checks+=1
    if not ok:
        push_error(label)
        failures+=1

func _initialize()->void:
    var j:=State.new()
    j.path="user://qa/early-mail/%d/journey.json"%Time.get_ticks_usec()
    check(j.new_journey() and j.token()=="grandmother:2","start at the private seal")
    for index in [0,1,2,3]:
        var archive:=j._first_morning()
        archive.erase("private_opening")
        archive.events.grandmother.step=index
        archive.events.grandmother.collected=index>=2
        archive.intro_seen=true
        if index==2:archive.events.grandmother.work["2"]={"answer":{"handling":"folded"}}
        j.state=archive
        check(j.save() and j.load_journey(),"legacy save %d"%index)
        check(j.token()==("grandmother:3" if index==3 else "grandmother:2") and j.state.intro_seen,"legacy film and paper checkpoint %d"%index)
        if index==2:check(j.work("grandmother").answer.handling=="folded","preserve fold")
    for id:String in State.ROUND_EXTERIORS:
        j.state=j._first_morning()
        var item:Dictionary=j.event(id)
        j.state.day=item.day
        check(not j.pocket_outside(id,{"seen":[0]}),"uncollected "+id)
        check(j.collect_mail(id,[id]),"pickup "+id)
        check(not j.pocket_outside(id,{"seen":[],"leaf":{"fixed":true}}),"partial "+id)
        check(j.remember_exterior(id,id+":0",{"seen":[0]}),"uncommitted mark "+id)
        check(j.save() and j.load_journey() and not j.work(id).get("pocketed",false),"no phantom submit "+id)
        var before:int=j.state.minute
        check(j.pocket_outside(id,{"seen":[0]}),"put away "+id)
        check(j.state.minute==before and j.state.events[id].step==0 and not j.available(id),"order and clock "+id)
        check(j.load_journey() and j.work(id).pocketed,"reload before appointment "+id)
        for prior:String in item.after:
            j.state.events[prior].done=true
            j.state.events[prior].step=j.event(prior).steps.size()
        j._use_checked_mail()
        check(j.state.events[id].step==1 and j.state.events[id].choices["0"].seen.size()==1,"carry mark "+id)
        check(j.save() and j.load_journey() and j.state.events[id].step==1 and not j.state.events[id].done,"stop at the real handoff "+id)
        check(j.state.task_marks[str(int(item.day))].count("step:"+id+":0")==1,"exactly once "+id)
    print("EARLY_MAIL checks=%d failures=%d"%[checks,failures])
    quit(int(failures>0))
