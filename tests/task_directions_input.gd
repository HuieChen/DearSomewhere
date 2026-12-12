extends "res://tests/five_day_playthrough.gd"

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/directions.json"
    j.new_journey()
    j.state.intro_seen=true
    host._post_office_room(0)
    await wait_ready()
    var fresh:Dictionary=j.state.duplicate(true)
    var days:Dictionary={}
    for event:Dictionary in j.catalog.events:
        j.state=fresh.duplicate(true)
        j.state.day=int(event.day)
        j.state.selected=event.id
        j.state.briefings={str(int(event.day)):true}
        for predecessor:String in event.get("after",[]):j.state.events[predecessor].done=true
        j.state.events[event.id].collected=true
        for i:int in event.steps.size():
            j.state.events[event.id].step=i
            if event.id=="cici_forward" and i==2:
                j.state.events[event.id].choices["1"]={"entry":2,"boundary":3,"door":2,"peeled":true}
            if not host.campaign.has_mail_to_present():continue
            var token:String=j.token()
            var hint:String=host.campaign.route_suggestion()
            verify(not hint.is_empty(),"a next stop is available for "+token)
            if hint.is_empty():continue
            verify(hint not in host.campaign._presentation_sources(),"not filed as a witness for "+token)
            days[event.day]=int(days.get(event.day,0))+1
            if int(days[event.day])>1:continue
            var task:String=host.campaign._task_summary()
            verify(task==host.campaign.round_question(),"keep the current question for "+token)
            verify(("Tap for a hint" if host.preferences.values.language=="en" else "点任务单问路") in host.campaign._short_task(task),"hint is discoverable on the HUD "+token)
            var saved:Dictionary=j.state.duplicate(true)
            host.campaign.TaskSlip.open(host.campaign)
            await settle(.32)
            var button:=node("AskForDirection")
            verify(is_instance_valid(button),"optional hint on task paper "+token)
            if is_instance_valid(button):
                await shot("before-"+str(event.day))
                await click("AskForDirection")
                await settle(.28)
                verify(node("AskForDirection")==null,"hint revealed "+token)
                verify(saved==j.state,"viewing a suggestion preserves work and observations "+token)
                await shot("after-"+str(event.day))
            host._close()
            await process_frame
    print("DIRECTIONS ",days," checks ",checks," errors ",errors)
    quit(0 if errors.is_empty() else 1)
