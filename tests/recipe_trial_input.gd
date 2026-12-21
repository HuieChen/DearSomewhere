extends "res://tests/five_day_playthrough.gd"
## The old test entry point now guards against the retired side-view board.
const Journey = preload("res://scripts/campaign/five_day_state.gd")
const Prints = preload("res://scripts/campaign/grandma_photos.gd")
var forbidden:Array[String]=[]

func choose_kitchen()->bool:return false

func watch(object:Node)->void:
    if object.name in ["TrialBoard","TrialTastingSurface","CookAction","TrialSkillet","TrialPlate","CookReset"]:
        forbidden.append(str(object.name))

func run()->void:
    var english:bool="--english" in OS.get_cmdline_user_args() or "--qa-language=en" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if english else "zh"
    var folder:="user://qa/chef-visit-%d/"%Time.get_ticks_usec()
    host.core.save_path=folder+"world.json"
    host.core.new_game()
    var j=host.campaign.journey
    j.path=folder+"journey.json"
    if not verify(j.new_journey(),"new visit"):quit(1);return
    j.state.intro_seen=true
    j.state.day=2
    j.state.briefings={"2":true}
    j.state.selected="recipe"
    for earlier:Dictionary in j.catalog.events:
        if earlier.id=="recipe":break
        j.state.events[earlier.id].step=earlier.steps.size()
        j.state.events[earlier.id].done=true
    var base:Dictionary=j.state.duplicate(true)
    for old in [1,2,3]:
        j.state=base.duplicate(true)
        j.state.events.recipe.step=old
        j.state.events.recipe.work["2"]={"answer":{"ingredients":["甜菜"],"actions":["切碎"],"trial_cuts":["甜菜"]}}
        j.state.evidence.ingredients="old"
        j.state.conversation_stops={"exchange/trial":{"token":"recipe:2"}}
        verify(j.save() and j.load_journey() and not j.recovered_backup and j.token()=="recipe:3","old checkpoint resumes before the photo "+str(old))
        verify(not j.state.events.recipe.work.has("2") and not j.state.evidence.has("ingredients") and not j.state.conversation_stops.has("exchange/trial"),"no old controls survive")
        verify(not j.state.evidence.has("food_truck_photo"),"the unfinished conversation did not grant the photo")
        verify(j.save() and j.load_journey() and j.token()=="recipe:3","repeat reload without skipping the conversation")
    if not choose_kitchen():
        j.state=base.duplicate(true)
        verify(j.save() and j.load_journey() and j.token()=="recipe:0","start at the chef")
    else:
        j.state=base.duplicate(true)
        j.state.events.recipe.step=2
        verify(j.save() and j.load_journey() and j.token()=="recipe:3","rejoin from an old pan")
    host.core.state.day=2
    host.core.state.minute=j.progress_minute()
    host.core.state.location="food_truck"
    node_added.connect(watch)
    host._world("food_truck")
    await wait_ready()
    await exercise(j)
    verify(forbidden.is_empty(),"no retired component even for one frame "+str(forbidden))
    node_added.disconnect(watch)
    await report()

func exercise(j)->void:
    host.campaign.open_current(false,true)
    await settle(.5)
    if not verify(node("AdvanceDialogue")!=null,"chef starts the conversation"):return
    if j.token()=="recipe:0":
        await shot("01-recipe")
        for i in 14:
            if j.token()!="recipe:0":break
            if not await click("AdvanceDialogue"):return
        if not verify(j.token()=="recipe:3" and node("AdvanceDialogue")!=null and node("ResidentInvitation")==null,"the chef continues without another interaction"):return
        var pending=Journey.new()
        pending.path=j.path
        verify(pending.load_journey() and pending.token()=="recipe:3" and not pending.state.evidence.has("food_truck_photo"),"a mid-story reload resumes before receiving the photo")
    await shot("02-lemon")
    for i in 22:
        if node("KeptPhotoViewer")!=null:break
        if node("AdvanceDialogue")!=null:await click("AdvanceDialogue")
        else:await settle(.1)
    if not verify(node("KeptPhotoViewer")!=null and j.state.events.recipe.done,"received print before the invitation"):return
    await shot("03-photo")
    var disk=Journey.new()
    disk.path=j.path
    verify(disk.load_journey() and disk.token()!="recipe:3" and Prints.owned(disk.state).count("food_truck_photo")==1,"reload keeps exactly one print")
    verify(disk.available("tarot_damage"),"the next delivery is available")
    if not await click("SheetAction_0"):return
    await shot("04-optional")
    if not await answer_invitation("accept" if choose_kitchen() else "later"):return
    if choose_kitchen():
        var limit:=Time.get_ticks_msec()+15000
        while node("FoodTruckKitchen")==null and Time.get_ticks_msec()<limit:await process_frame
        await wait_ready()
        verify(node("FoodTruckKitchen")!=null,"voluntary visit uses the official kitchen")
        await shot("05-kitchen")
        host._close()
        await settle(.3)
    else:
        await wait_ready()
        verify(node("FoodTruckKitchen")==null and host.view=="world" and not is_instance_valid(host.modal),"later leaves the player on the street")
        await shot("05-street")
    verify(disk.load_journey() and disk.state.events.recipe.done and Prints.owned(disk.state).count("food_truck_photo")==1 and disk.available("tarot_damage"),"no second print or required cook after a reload")


func report() -> void:
    if is_instance_valid(host):
        # This visit returns directly to the street. Its ambiences have their
        # own buses and are independent of the UI sound player.
        var voices:Array[WeakRef]=[]
        if is_instance_valid(host._street_road) and is_instance_valid(host._street_road.field_sound):
            var field=host._street_road.field_sound
            for source:Dictionary in field.sources:
                var player:AudioStreamPlayer=source.player
                if is_instance_valid(player) and player.has_stream_playback():
                    voices.append(weakref(player.get_stream_playback()))
            field.shutdown()
        host.sound.shutdown()
        var deadline:=Time.get_ticks_msec()+1000
        var active:=func(voice:WeakRef)->bool:return voice.get_ref()!=null
        while (host.sound.has_pending_playbacks() or voices.any(active)) and Time.get_ticks_msec()<deadline:
            await process_frame
        print("TRIAL_VOICES ",voices.size()," active=",voices.filter(active).size())
        verify(not voices.any(active),"the street lets go of its voices before the window closes")
        verify(not host.sound.has_pending_playbacks(),"visit playback retired before teardown")
        host.queue_free()
        await process_frame
        await process_frame
    print("RECIPE_TRIAL_INPUT checks=%d failures=%d"%[checks,errors.size()])
    quit(0 if errors.is_empty() else 1)
