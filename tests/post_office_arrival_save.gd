extends SceneTree
## No input to the actual campaign slot. Exercise the ordering of office
## checkpoints and later writes using a disposable, isolated journey.
const State=preload("res://scripts/campaign/five_day_state.gd")
var failures:=0
var checks:=0
func _initialize()->void:
    run.call_deferred()

func expect(ok:bool,detail:String)->void:
    checks+=1
    if not ok:
        push_error(detail)
        failures+=1

func run()->void:
    var j=State.new()
    var dir:="user://arrival-test-%d/"%Time.get_ticks_usec()
    j.path=dir+"isolated.json"
    var path:String=j.path
    expect(j.new_journey(),"create slot")
    var original:=FileAccess.get_file_as_bytes(path)
    var home:={"location":"post_office","room":0,"view":"post_office_room","exploration":{"round":1}}
    j.state.street_checkpoint={"x":32}
    var first=j.begin_arrival(home)
    expect(first!=null and j.begin_arrival(home)==null,"only one arrival write at a time")
    j.state.exploration.round=2
    expect(await j.finish_arrival(self,first),"write verified")
    var saved:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
    expect(saved.exploration.round==1 and not saved.has("street_checkpoint"),"immutable office snapshot")
    expect(j.state.exploration.round==2,"finishing never rolls back live state")
    expect(FileAccess.get_file_as_bytes(path+".bak")==original,"previous slot preserved")
    home.exploration={"round":3}
    var second=j.begin_arrival(home)
    j.state.exploration.round=4
    expect(j.save() and second.finished,"direct save joins the arrival")
    expect(await j.finish_arrival(self,second),"late acknowledgement")
    expect(j.load_journey() and j.state.exploration.round==4,"later save wins")
    var street:={"location":"bookstore","room":0,"view":"world","exploration":{"round":5},"street_checkpoint":{"x":81}}
    var crossing=j.begin_arrival(street)
    j.state.street_checkpoint.x=92
    expect(await j.finish_arrival(self,crossing),"map arrival verified")
    saved=JSON.parse_string(FileAccess.get_file_as_string(path))
    expect(saved.street_checkpoint.x==81 and j.state.street_checkpoint.x==92 and saved.view=="world","street checkpoint belongs to the exact landing")
    var good:=FileAccess.get_file_as_bytes(path+".bak")
    var corrupt:=FileAccess.open(path,FileAccess.WRITE)
    corrupt.store_string("{")
    corrupt.close()
    expect(j.load_journey() and j.recovered_backup,"recover previous slot")
    var repair=j.begin_arrival(home)
    expect(await j.finish_arrival(self,repair) and not j.recovered_backup,"repair without losing the good copy")
    expect(FileAccess.get_file_as_bytes(path+".bak")==good,"backup unaltered")
    var final_slot:=FileAccess.get_file_as_bytes(path)
    j.path=path+"/blocked.json"
    var denied=j.begin_arrival(home)
    expect(not await j.finish_arrival(self,denied) and not j.last_error.is_empty(),"failed write reports error")
    j.path=path
    expect(FileAccess.get_file_as_bytes(path)==final_slot,"failed save leaves valid slot intact")
    var retry=j.begin_arrival(home)
    expect(await j.finish_arrival(self,retry) and j.last_error.is_empty(),"retry clears save error")
    # Both the inspected music card and Xia’s inventory persist via remember_table.
    for id:String in ["music_found","tarot_damage"]:
        j.state.day=int(j.event(id).day)
        for dependency:String in j.event(id).get("after",[]):
            j.state.events[dependency].done=true
            j.state.events[dependency].step=j.event(dependency).steps.size()
        j.state.events[id].step=1
        j.state.events[id].done=false
        var expected:String=j.token(id)
        var active:={"seen":[0]} if id=="music_found" else {"cards":["m5","c6"]}
        expect(j.remember(id,"note","retained"),"prime previous draft "+id)
        expect(await j.remember_table(self,id,expected,active),"confirm input "+id)
        var work:Dictionary=j.work(id)
        expect(work.answer==active and work.note=="retained","keep other current work "+id)
        var before:=FileAccess.get_file_as_bytes(path)
        expect(not await j.remember_table(self,id,id+":99",{}),"refuse stale step "+id)
        j.path=path+"/blocked.json"
        expect(not await j.remember_table(self,id,expected,{}) and j.work(id)==work,"failure preserves work "+id)
        j.path=path
        expect(FileAccess.get_file_as_bytes(path)==before,"failure preserves file "+id)
        expect(await j.remember_table(self,id,expected,active) and j.last_error.is_empty(),"retry "+id)
    print("ARRIVAL_SAVE checks=",checks," failures=",failures)
    quit(int(failures>0))
