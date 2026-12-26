extends "res://tests/round_guidance_input.gd"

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
    j.path="user://qa/wayfinding.json"
    j.new_journey()
    j.state.intro_seen=true
    fresh=j.state.duplicate(true)
    var c=host.campaign
    var en:bool=host.preferences.values.language=="en"
    setup_step("offer",1)
    host._post_office_room(0)
    await wait_ready()
    await check_flyer()
    setup_step("offer",1)
    host.core.state.location="community_center"
    host._world("community_center")
    await wait_ready()
    verify(host._tr("餐车","food truck") not in c.route_suggestion(),"cici is already nearby")
    verify(not j.state.events.offer.done and j.delivery_record("offer:1").is_empty(),"visiting does not deliver")
    var split:={"heard_directions":["咸鱼"],"heard_referrals":["咸鱼","cici","Maya"]}
    j.state.events.offer.work["1"]=split
    verify(c._heard_referrals("offer:1",split)==["咸鱼","cici","Maya"],"early clue retained alongside later leads")
    var notes:Array=c.map_letter_notes()
    verify(notes.size()==3 and host._tr("海阶","Sea Steps") in notes[0],"keep a full address above a partial sighting")
    verify(split.heard_referrals==["咸鱼","cici","Maya"] and split.heard_directions==["咸鱼"],"notes leave the save alone")
    verify(c.route_suggestion().is_empty(),"no second trip for a known address")
    await shot("known-address")
    var targets:Array=[]
    for source:String in c.PASSING_WORDS:
        var line:Dictionary=c.PASSING_WORDS[source]
        var target:String=line.next
        verify(target not in targets,"unique note "+target)
        targets.append(target)
        var spoken:Array=[]
        var lead:String=c._add_round_line(spoken,source)
        verify(spoken.size()==1 and lead==target and spoken[0].zh==line.zh and spoken[0].en==line.en,"shared bilingual wording "+source)
        verify(c._heard_round_line(target).is_empty(),"unspoken clue stays absent "+target)
        if source.begins_with("morning:"):
            var day:=int(source.get_slice(":",1))
            j.state.briefings[str(day)]=true
            verify(c._morning_words(day).back().zh!=line.zh,"older morning replay "+source)
            j.state.flags[source]=true
            verify(c._morning_words(day).back().en==line.en,"spoken morning replay "+source)
        else:
            var id:=source.get_slice(":",0)
            var index:=source.get_slice(":",1)
            verify(j.event(id).steps[int(index)].kind=="talk","real conversation "+source)
            j.state.events[id].choices[index]={"heard":true}
            verify(c._heard_round_line(target).is_empty(),"pre-update route "+target)
            j.state.events[id].choices[index]["lead"]=target
        verify(c._heard_round_line(target)==line,"next scene remembers the actual line "+source)
    print("CLUE_MEMORY ",en," ",checks," / ",errors.size()," ",errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)
