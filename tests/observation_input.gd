extends "res://tests/five_day_playthrough.gd"
## A lens mark and its word become visible together, even after a failed save.
const Story=preload("res://scripts/campaign/five_day_state.gd")

func run()->void:
    if not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
        quit(2)
        return
    for id:String in ["tarot_damage","rae"]:
        await _observe(id)
    print("LENS_CHECKPOINT checks=",checks," failures=",errors)
    quit(0 if errors.is_empty() else 1)

func _observe(id:String)->void:
    var j:=Story.new()
    var slot:="user://qa/lens-%d.json"%Time.get_ticks_usec()
    j.path=slot
    if not verify(j.new_journey(),id+" new isolated chapter"):return
    j.state.day=int(j.event(id).day)
    j.state.intro_seen=true
    j.state.selected=id
    for prior:String in j.event(id).get("after",[]):
        j.state.events[prior].done=true
        j.state.events[prior].step=j.event(prior).steps.size()
    j.state.events[id].collected=true
    j.state.events[id].step=0
    var observed:Array[String]=[]
    j.slip_earned.connect(func(word:String):observed.append(word))
    if not verify(j.save(),id+" saved initial state"):return
    var before:=FileAccess.get_file_as_bytes(slot)
    var expected:=id+":0"
    var mark:={"seen":[0]}
    var original:Dictionary=j.state.duplicate(true)
    j.path=slot.path_join("blocked.json")
    var ok:=await j.remember_table(self,id,expected,mark,false,true)
    verify(not ok and not j.last_error.is_empty(),id+" failed save reported")
    verify(observed.is_empty() and j.state==original,id+" failed save reveals nothing")
    verify(FileAccess.get_file_as_bytes(slot)==before,id+" original preserved")
    j.path=slot
    verify(not await j.remember_table(self,id,id+":1",mark,false,true),id+" stale step rejected")
    if not verify(await j.remember_table(self,id,expected,mark,false,true),id+" retry commits"):return
    verify(FileAccess.get_file_as_bytes(slot+".bak")==before,id+" single replacement")
    var disk:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(slot))
    var source:="tarot_carton" if id=="tarot_damage" else "show_program"
    verify(int(disk.events[id].work["0"].answer.seen[0])==0,id+" saved mark")
    verify(observed==["Observe"] and "Observe" in disk.heirloom.words,id+" earned once")
    verify(disk.heirloom.origins.Observe.source==source,id+" correct origin")
    verify(await j.remember_table(self,id,expected,mark,false,true),id+" later update")
    verify(observed==["Observe"] and j.state.heirloom.words.count("Observe")==1,id+" no duplicate")
