extends "res://tests/five_day_playthrough.gd"
## Reopen a copy of a real English, food-application save through the chapter board.
## DEAR_QA_D2 is read only. No NewShift, state mutation or forced travel.
const State=preload("res://scripts/campaign/five_day_state.gd")

func run()->void:
    var src:=OS.get_environment("DEAR_QA_D2")
    if src.is_empty() or not FileAccess.file_exists(src) or "--english" not in OS.get_cmdline_user_args():
        push_error("Need --english and DEAR_QA_D2 pointing to a QA campaign.json")
        quit(2)
        return
    var hash_before:=FileAccess.get_sha256(src)
    var saves:=evidence.path_join("resume-"+str(Time.get_ticks_usec()))+"/"
    if DirAccess.make_dir_recursive_absolute(saves)!=OK or DirAccess.copy_absolute(src,saves+"campaign.json")!=OK:
        quit(3)
        return
    root.unfocusable=true
    root.size=Vector2i(1600,900)
    root.content_scale_size=root.size
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path=saves+"legacy.json"
    host.preferences.path=saves+"preferences.json"
    host.preferences.values.text_speed="instant"
    host.preferences.set_value("language","en")
    var j=host.campaign.journey
    j.path=saves+"campaign.json"
    verify(FileAccess.get_sha256(j.path)==hash_before,"exact copy before continuing")
    print("D2_SOURCE ",hash_before)
    host._title()
    await settle(.6)
    await shot("cover")
    if not await resume_from_cover():
        quit(1)
        return
    await wait_ready()
    await shot("after-application")
    verify(j.state.day==2 and not j.state.finished and j.token()=="food_application:1","same day and next step")
    var checked:Dictionary=j.state.events.food_application.choices["0"].duplicate(true)
    verify(preload("res://scripts/puzzles/folio.gd").finding("food_application:0",checked,true).is_empty(),"no stale finding in a previous save")
    for pos in [1,2]:
        if not errors.is_empty():break
        var step:Dictionary=j.current_step()
        var id:String="food_application:"+str(pos)
        if not verify(j.token()==id and step.kind=="talk","ready for "+id):break
        if not await open_current():
            verify(false,"open "+id)
            break
        await shot("conversation-"+str(pos))
        if not verify(host.campaign.at(step.place) and is_instance_valid(node("AdvanceDialogue")),"at "+step.place):break
        await operate(j,step,id,"en","contact")
        await settle(.55)
        var disk:=State.new()
        disk.path=j.path
        verify(disk.load_journey() and disk.token()==j.token() and j.token()=="food_application:"+str(pos+1),"stored continuation "+id)
        verify(disk.state.events.food_application.choices["0"]==checked,"original inspection stays intact")
        print("D2_RESUMED ",id," ",step.place," -> ",j.token())
    await shot("saved-next-step")
    verify(FileAccess.get_sha256(src)==hash_before,"the original checkpoint stays untouched")
    print("RESUME_D2 checks=",checks," failures=",errors.size())
    if errors.is_empty():
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:
        quit(1)
