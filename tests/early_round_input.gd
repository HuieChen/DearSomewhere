extends "res://tests/round_guidance_input.gd"

func run()->void:
    root.unfocusable=true
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder:="user://qa/early-round-%d/"%Time.get_ticks_usec()
    var j=host.campaign.journey
    host.core.save_path=folder+"world.json"
    host.preferences.path=folder+"prefs.json"
    j.path=folder+"story.json"
    host.preferences.values.language="en" if en else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    j.new_journey()
    j.state.intro_seen=true
    fresh=j.state.duplicate(true)
    var c=host.campaign
    setup_step("mayor",3)
    j.state.events.offer.collected=true
    j.state.events.offer.work["0"]={"pocketed":true}
    verify(j.knows_flyer() and j.token()=="mayor:3","a pocketed flyer does not replace the bone")
    if not en:
        j.state.events.offer.work.clear()
        j.state.events.offer.step=1
        j.state.events.offer.choices["0"]={"seen":[0]}
    await arrive("residential")
    verify(j.token()=="mayor:3" and not j.state.events.offer.done and not j.state.events.mayor.done,"detour cannot buy a bone or deliver either letter")
    verify(host._tr("红单","flyer") in c._task_summary(),"two letters distinguishable")
    var artist:String=host._tr("画画的姑娘","The artist")
    var talk_to_artist:String=host._tr("和画画的姑娘说话","Talk to the artist")
    for language in ["zh","en",("en" if en else "zh")]:
        host.preferences.values.language=language
        c.refresh_stage_language()
        verify(node("XiaoliuAtWork").accessibility_name==host._tr("画画的姑娘","the artist"),"only her drawing is known before the introduction "+language)
        verify(node("XiaoliuConversation").accessibility_name==host._tr("和画画的姑娘说话","Talk to the artist"),"refresh the artist cue without revealing her name "+language)
    await shot("early-residence")
    await note_shot("two-letters")
    if await click("XiaoliuConversation"):
        for f in 230:
            if is_instance_valid(node("AdvanceDialogue")):break
            await process_frame
        var promised:=false
        var met_artist:=false
        for page in 8:
            await settle(.45)
            if not is_instance_valid(node("AdvanceDialogue")):break
            await shot("early-talk-"+str(page))
            var text:String=node("SpokenLine").text
            var caption:String=node("Speaker").text
            verify(caption in ["Anne",artist],"the early chat never names Saturday")
            if caption==artist:met_artist=true
            if host._tr("红单","red flyer") in text:promised=true
            print("EARLY_LINE ",text)
            await click("AdvanceDialogue")
        await settle(.55)
        verify(met_artist and promised and host.modal==null and j.token()=="mayor:3" and not j.state.events.offer.done,"early meeting is not a signature")
    var solution:String=preload("res://scripts/campaign/letter_clues.gd").LEAVES["offer:1"].back()[int(en)]
    verify(host._tr("海阶","Sea Steps") in solution and artist.to_lower() in solution.to_lower() and host._tr("晓六","Saturday") not in solution,"the last hint offers an action without a name")
    setup_step("offer",1)
    j.state.events.offer.work["1"]={"bookmark":{"token":"offer:1","group":1}}
    verify(c._artist_name()==host._tr("周晓六","Saturday") and j.delivery_record("offer:1").is_empty(),"a paused introduction gives a name but no receipt")
    for visit in ["portfolio","cover_letter"]:
        setup_step(visit,0)
        await arrive("residential")
        verify(node("XiaoliuConversation").accessibility_name==host._tr("和周晓六说话","Talk to Saturday"),"her name stays on the cue after the introduction "+visit)
    # An old save with no pencil mark should still allow a local question.
    for stop in ["residential","food_truck"]:
        setup_step("offer",1)
        if stop=="food_truck":j.state.events.offer.choices["0"]={"case_verified":true}
        await arrive(stop)
        if await click("OpenTasks"):
            await settle(.4)
            if await click("AskForDirection"):
                await settle(.42)
                var hint:Label=node("PendingTask1")
                verify(hint!=null and hint.text==c.route_suggestion(),"show the observed pencil or ask locally "+stop)
                if stop=="food_truck":verify(host._tr("海阶","Sea Steps") in c.route_suggestion(),"skip a second question at the truck")
                await shot("help-"+stop)
            await key(KEY_ESCAPE)
            await settle(.3)
    for person in ["cici","Maya","咸鱼"]:
        setup_step("offer",1)
        j.state.events.offer.work["1"]={"heard_directions":[person]}
        await arrive("residential")
        verify(node("XiaoliuConversation").accessibility_name==talk_to_artist,"even a known address leaves the introduction to her "+person)
        verify(c.route_suggestion().is_empty(),"no new errand on the steps "+person)
        var knows_ducks:bool=host._tr("鸭","duck") in c._task_summary().to_lower()
        verify(knows_ducks==(person!="咸鱼"),"only recall the duck clue if heard "+person)
        var witness:String="chef" if person=="咸鱼" else person
        await shot("at-"+witness)
        await note_shot("heard-"+witness)

    setup_step("returned_mayor",2)
    await arrive("community_center")
    print("HELP ",c._short_task(c._task_summary()))
    await shot("choose-for")
    for token in c.INVITED_WALKS:
        var id:String=token.get_slice(":",0)
        var n:=int(token.get_slice(":",1))
        setup_step(id,n)
        var source:String=c.INVITED_WALKS[token][0]
        var destination:String=j.step_place()
        verify(not c._walk_available(token),"no unearned wayfinding "+token)
        if token=="offer:1":
            j.state.events.offer.choices["0"]={"seen":[0]}
        elif id=="solmere":j.state.events.solmere.choices[str(n-1)]={}
        elif id=="maya_fracture":j.state.flags["morning:3"]=true
        else:
            var prior:String="food_application" if id=="theo" else "music_home"
            var old:String="3" if id=="theo" else "2"
            j.state.events[prior].choices[old]={"lead":token}
        await arrive(source)
        if id=="offer":verify(host._tr("海阶","Sea Steps") in c.route_suggestion(),"do not ask twice about a pencil")
        var label:String=token.replace(":","-")
        print("OFFER ",token," ",source," ",destination," ",c.at(source)," ",j.token()," ",c._walk_available(token)," ",host.modal)
        await shot("walk-"+label)
        if not await click("AlongTheWay"):continue
        await wait_ready()
        await settle(.68)
        print("ARRIVAL ",token," ",host.view," ",host.core.state.location," ",j.token()," ",host.modal)
        var present:bool=c.at(destination) or (destination=="post_office" and c.at("post_office_door"))
        verify(present and j.token()==token and not j.state.events[id].done,"only travel "+token)
        await shot("arrival-"+label)
        if id=="offer":
            await note_shot("artist")
            await key(KEY_E)
            await settle(.52)
            verify(node("PresentEnvelope")!=null,"player chooses whether to deliver")
            await key(KEY_ESCAPE)
            await settle(.48)
            verify(j.token()=="offer:1" and j.delivery_record("offer:1").is_empty(),"red flyer kept on cancel")
    print("WAYFINDING checks=",checks," failures=",errors.size())
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

func arrive(place:String)->void:
    var j=host.campaign.journey
    j.state.minute=maxi(j.progress_minute(),int(j.event(j.current_id()).minute))
    host.core.state.minute=j.state.minute
    host.core.state.location="community_center" if place=="food_truck" else place
    host._world(place)
    await wait_ready()
    await settle(.68)

func note_shot(label:String)->void:
    if not await click("OpenTasks"):return
    await settle(.45)
    await shot(label)
    await key(KEY_ESCAPE)
    await settle(.4)
