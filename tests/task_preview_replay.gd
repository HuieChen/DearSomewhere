extends "res://tests/round_guidance_input.gd"

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    evidence=OS.get_environment("RESPONSE_QA_OUT")+"/"
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    var lang:="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.preferences.values.language=lang
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/steady.json"
    j.new_journey()
    j.state.intro_seen=true
    fresh=j.state.duplicate(true)
    setup_step("grandmother",1,false)
    host._post_office_room(0)
    await wait_ready()
    await settle(1.6)
    var preview=node("OpenTasks")
    # Replay only the text layout. No visit or save from this desk is counted as a story run.
    var logs:Array=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("HUD_SAMPLING_INPUT")))
    var result:=[]
    var short_count:=0
    for entry:Dictionary in logs:
        preview._print(entry.folded,false)
        var lines:=PackedStringArray()
        for item:Label in preview.rows:
            if not item.text.is_empty():lines.append(item.text)
        var actual:=" / ".join(lines)
        if (entry.step=="cat_letter:5" or entry.step=="food_application:3" or entry.step=="dog_gift:4") and entry.phase=="start":
            preview.get_node("TaskCaption").text=host._tr("第 %d 天 · 备忘","Day %d · Notes")%int(entry.day)
            await shot("fit-"+entry.step.get_slice(":",0))
        if actual.ends_with("…"):
            if short_count<3:await shot("compact-"+str(short_count))
            short_count+=1
        result.append({"day":entry.day,"step":entry.step,"phase":entry.phase,"actual":actual,"source":entry.folded,"goal":entry.goal,"shown":entry.shown and not entry.covered})
    var file:=FileAccess.open(evidence+"stationary.json",FileAccess.WRITE)
    file.store_string(JSON.stringify(result,"  "))
    file.close()
    print("STATIONARY samples=",logs.size()," shortened=",short_count)
    verify(short_count==0,"every folded line is readable at rest")
    host.sound.shutdown()
    await settle(.35)
    host.queue_free()
    await settle(.7)
    quit(0 if errors.is_empty() else 1)
