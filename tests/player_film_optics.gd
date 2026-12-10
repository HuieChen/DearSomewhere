extends "res://tests/five_day_playthrough.gd"
const Street=preload("res://tests/film_routes/camera.gd")
const Lookout=preload("res://tests/film_routes/lookout.gd")

func run()->void:
    if DisplayServer.get_name()=="headless" or not OS.get_user_data_dir().contains("PlayerFilm-Optics"):
        push_error("Use the isolated graphical film QA profile.")
        quit(2)
        return
    root.title="Dear Somewhere · optics film rehearsal"
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(1280,720) if "--english" in OS.get_cmdline_user_args() else Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var prefix:="user://qa/film/"
    host.core.save_path=prefix+"legacy.json"
    host.preferences.path=prefix+"prefs.json"
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    var journey=host.campaign.journey
    journey.path=prefix+"campaign.json"
    host.core.new_game()
    journey.new_journey()
    journey.state.intro_seen=true
    journey.state.events.grandmother.done=true
    journey.state.events.grandmother.step=4
    journey.state["briefings"]={"1":true}
    journey.save()
    host._world("post_office")
    await wait_ready()
    var before:Dictionary=journey.state.events.duplicate(true)
    var street:=await Street.play(self)
    var sky:=false
    if street:sky=await Lookout.play(self)
    verify(journey.state.events==before and journey.state.day==1,"film route did not advance campaign mail or the day")
    var directory:String=host._photo_directory()
    var saved:=[]
    var prints=Street.Camera.photo_paths(directory)
    for path in prints:
        var metadata:Dictionary=Street.Camera.photo_metadata(path)
        saved.append({"file":ProjectSettings.globalize_path(path),"sha256":FileAccess.get_sha256(path),"caption":metadata.get("caption",""),"telescope":metadata.get("telescope",false),"target":metadata.get("object",""),"station":metadata.get("station",0.0)})
    verify(prints.size()==4,"one street and three celestial photographs persist")
    if sky:
        var restored=host.campaign.State.new()
        restored.path=journey.path
        if verify(restored.load_journey(),"fresh journey reads the saved observing states"):
            var telescope:Dictionary=restored.state.flags.get("telescope",{})
            var orbits:Dictionary=telescope.get("orbits",{})
            for row in saved:
                if not row.telescope:continue
                var orbit:Dictionary=orbits.get(row.target,{})
                verify(is_equal_approx(float(orbit.get("station",-999)),float(row.station)),"reloaded orbit matches the saved photograph for "+row.target)
            verify(telescope.get("selected",-1)==2,"the last chart selection survives a fresh journey")
    var receipt:={"locale":host.preferences.values.language,"street":street,"lookout":sky,"checks":checks,"failures":errors,"photos":saved}
    FileAccess.open(evidence+"receipt.json",FileAccess.WRITE).store_string(JSON.stringify(receipt,"  ",false))
    print("PLAYER_FILM_OPTICS ",JSON.stringify(receipt))
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if street and sky and errors.is_empty() else 1)
