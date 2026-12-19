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
    print("ARRIVAL_SAVE checks=",checks," failures=",failures)
    quit(int(failures>0))
