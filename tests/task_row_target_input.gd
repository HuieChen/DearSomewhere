extends "res://tests/round_guidance_input.gd"
## Reach the current job by pointing at the printed circle, not the text centre.
const PaperScreen=preload("res://scripts/campaign/campaign_paper.gd")

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.core.save_path="user://qa/row-world.json"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/row-mail.json"
    verify(j.new_journey(),"isolated task slip")
    j.state.intro_seen=true
    fresh=j.state.duplicate(true)
    for pair:Array in [["portfolio",1],["theo",1],["cici_forward",1],["rae",0],["music_home",1]]:
        setup_step(pair[0],pair[1])
        var day:int=j.state.day
        var width:int=[960,1280,1920,2560,960][day-1]
        root.size=Vector2i(width,width*9/16)
        host._post_office_room(0)
        await wait_ready()
        var token:String=j.token()
        if not await click("OpenTasks"):break
        var line:=node("FindMail_"+str(pair[0])) as Button
        if not verify(line!=null,"visible row "+token):break
        var point:Vector2=line.get_global_transform_with_canvas()*line.get("circle")
        var target:=line.get_global_rect()
        var motion:=InputEventMouseMotion.new()
        motion.position=root.get_final_transform()*point
        motion.global_position=motion.position
        Input.parse_input_event(motion)
        await settle(.24)
        verify(line.is_hovered() and target.has_point(point),"printed circle is live "+token)
        verify(line.tooltip_text.is_empty() and target.is_equal_approx(line.get_global_rect()),"no duplicate label or moving target "+token)
        await shot("circle-day-"+str(day))
        await click_at(point)
        await settle(.36)
        verify(host.modal is PaperScreen and host.modal.expected_token==token,"opens the expected object "+token)
        verify(j.token()==token,"opening does not complete a job "+token)
        await key(KEY_ESCAPE)
        if is_instance_valid(host.modal):host._close()
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    print("TASK_CIRCLES checks=",checks," failures=",errors)
    quit(0 if errors.is_empty() else 1)
