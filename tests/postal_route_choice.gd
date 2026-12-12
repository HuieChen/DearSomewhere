extends "res://tests/five_day_playthrough.gd"
## Exercise routing and checkpoint isolation through the existing letters and chat cues.

func fresh_day(day:int)->void:
    host.core.new_game()
    var journey=host.campaign.journey
    journey.new_journey()
    journey.state.day=day
    journey.state.intro_seen=true
    journey.state.briefings={str(day):true}
    journey.save()
    host.core.state.location="post_office"
    host.core.state.minute=585
    host._post_office_room(0)
    await wait_ready()

func take_at_counter(id:String)->bool:
    var mail:=node("DeskLetter_"+id)
    if not verify(mail!=null,"letter on the counter "+id):return false
    await click_at(mail.get_global_transform()*(mail.size*.5))
    await wait_ready()
    if not verify(is_instance_valid(host.modal) and host.modal.name=="DailyMailDesk","the letter brings Anne to the actual desk"):return false
    mail=host.modal.get_node_or_null("DeskLetter_"+id)
    if not verify(mail!=null,"letter on the close desk "+id):return false
    await click_at(mail.get_global_transform()*(mail.size*.5))
    await wait_ready()
    return verify(host.campaign.journey.current_id()==id and is_instance_valid(host.modal),"chosen mail opens "+id)

func choose_other_letter()->void:
    await fresh_day(3)
    var journey=host.campaign.journey
    verify(journey.available("war_letter") and journey.available("cici_forward"),"both third-day routes are available")
    if not await take_at_counter("cici_forward"):return
    await shot("day-three-forward-first")
    verify(journey.remember("cici_forward","hypothesis","community_center"),"separate forwarding checkpoint")
    await key(KEY_ESCAPE)
    await wait_ready()
    if not await take_at_counter("war_letter"):return
    await shot("day-three-war-second")
    verify(journey.load_journey() and journey.current_id()=="war_letter" and journey.work("cici_forward").get("hypothesis")=="community_center","switch and disk reload retain each letter's checkpoint")
    journey.state.events.cici_forward.done=true
    verify(not journey.available("future_self"),"the loft chapter waits for Arthur as well as forwarding")
    journey.state.events.cici_forward.done=false
    journey.state.events.war_letter.done=true
    verify(not journey.available("future_self"),"the loft chapter also waits for forwarding")
    journey.state.events.cici_forward.done=true
    verify(journey.available("future_self"),"the two routes converge at the loft")

func choose_application_then_maya()->void:
    await fresh_day(4)
    var journey=host.campaign.journey
    verify(journey.available("maya_truth") and journey.available("visible"),"both fourth-day routes are available")
    if not await take_at_counter("visible"):return
    await shot("day-four-application-first")
    await key(KEY_ESCAPE)
    if not await travel("bookstore"):return
    if host.view=="world" and not await enter_story_shop("bookstore"):return
    if not await click("ShopConversation"):return
    if not verify(journey.current_id()=="maya_truth" and node("ReadDialogue")!=null,"Maya's real talk cue resumes the interview"):return
    await shot("day-four-interview-second")
    verify(journey.load_journey() and journey.current_id()=="maya_truth" and journey.state.events.visible.collected,"the application stays carried after speaking to Maya")
    journey.state.events.visible.done=true
    verify(not journey.available("solmere"),"public circulation waits for Maya's outgoing mail")
    journey.state.events.visible.done=false
    journey.state.events.maya_private.done=true
    verify(not journey.available("solmere"),"public circulation also waits for Visible")
    journey.state.events.visible.done=true
    verify(journey.available("solmere"),"the two routes converge at the public letter")

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(1024,576) if "--english" in OS.get_cmdline_user_args() else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var folder:="user://qa/two-routes/"
    host.core.save_path=folder+"world.json"
    host.campaign.journey.path=folder+"journey.json"
    host.preferences.path=folder+"preferences.json"
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.preferences.values.text_speed="instant"
    await choose_other_letter()
    host._close()
    await choose_application_then_maya()
    print("POSTAL_ROUTES checks=",checks," failures=",errors.size())
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
