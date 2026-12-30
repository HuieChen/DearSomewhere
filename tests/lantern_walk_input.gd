extends "res://tests/five_day_playthrough.gd"
## Isolated Tuesday test. The normal route takes the same walk after actual mail.
const Trail=preload("res://scripts/campaign/doubao_trail.gd")

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--proof-width="):
            var wide:=int(arg.get_slice("=",1))
            root.size=Vector2i(wide,roundi(wide*9.0/16))
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if en else "zh"
    host.preferences.values.text_speed="normal" if normal_text else "instant"
    host.core.save_path="user://qa/lamp_legacy.json"
    var j=host.campaign.journey
    j.path="user://qa/lamp.json"
    verify(j.new_journey(),"private lamp slot")
    j.state.intro_seen=true
    j.state.day=2
    j.state.briefings={"2":true}
    j.state.evidence.attic_key=true
    j.state.location="residential"
    j.state.minute=1200
    for item:Dictionary in j.catalog.events:
        if int(item.day)<=2 and not item.get("optional",false):
            var progress:Dictionary=j.state.events[item.id]
            progress.done=true
            progress.collected=true
            progress.step=item.steps.size()
    j.state.flags.cat_open="naonao"
    j.state.journal.append({"id":"cat_letter","day":2,"title":j.event("cat_letter").title,"text":j.journal_note("cat_letter",false)})
    verify(not Trail.available(j),"do not invent an appointment in a completed old save")
    if "--qa-day" in OS.get_cmdline_user_args():
        await daytime(en,j)
        await retire_fixture()
        print("LANTERN ",checks," checks ",errors)
        quit(int(not errors.is_empty()))
        return
    j.state.flags.doubao="asked"
    j.state.minute=668
    verify(not Trail.available(j),"do not offer the lamp during delivery")
    j.state.minute=1200
    for d:int in [1,3,4,5]:
        j.state.day=d
        verify(not Trail.available(j),"no extra Naonao on day "+str(d))
    j.state.day=2
    verify(not Trail.change(j,"carrying"),"a map arrival cannot give Anne a packet")
    # A real Tuesday already carries Monday's words, even in a map-only run.
    preload("res://scripts/campaign/heirloom_words.gd").reconcile(j,true)
    verify(Trail.available(j) and j.save(),"the visit is available this evening")
    # Take the other fork on a different file. Inspect the same objects and
    # sleep without ever touching the lamp, then read tomorrow back from disk.
    var declined=preload("res://scripts/campaign/five_day_state.gd").new()
    declined.path="user://qa/skipped.json"
    declined.state=j.state.duplicate(true)
    var complaint:String=declined.journal_note("cat_letter",en)
    for index:int in declined.catalog.nights[1].objects.size():
        if not declined.inspect_attic(index):verify(false,"inspect the attic after declining the invitation")
    verify(declined.can_sleep() and declined.sleep(),"sleep on Tuesday without going out")
    var next_morning=await checked_continuation(declined.path,"skipped")
    if verify(next_morning!=null and next_morning.state.day==3 and not Trail.available(next_morning),"the offer expires after Tuesday"):
        verify(complaint==next_morning.journal_note("cat_letter",en),"skipping the walk never invents a memory")
    host.core.state.location="residential"
    host._world("residential")
    await settle(.8)
    RenderingServer.frame_post_draw.connect(inspect_grips)
    var ok:bool=await walk_with_lantern("--qa-cancel-lamp" in OS.get_cmdline_user_args())
    RenderingServer.frame_post_draw.disconnect(inspect_grips)
    print("CARRY frames=",lit_frames,",",both_frames," hands_px=",lamp_offset,",",bag_offset," pickup_px=",contact," strides=",outbound.size(),",",homeward.size()," uncovered=",uncovered," transfer=",transfer)
    verify(lit_frames>120 and both_frames>120 and contact<6.0,"the hand meets the cord before the bag leaves the ground")
    verify(lamp_offset<.1 and bag_offset<.1 and uncovered==0,"the grips never slip off the painted hands")
    verify(outbound.size()==12 and homeward.size()==12,"both walks visit each source pose")
    verify(transfer>1,"the close-up lantern comes down into the street")
    if not ok:
        await shot("lantern-failure")
        print("LAMP STOP ",j.state.flags," ",host.modal," ",host.walker.foot)
    else:
        var reloaded=await checked_continuation(j.path,"night-2")
        verify(reloaded!=null and not reloaded.recovered_backup and reloaded.state.flags.get("doubao","")=="fed","reload the verified ending")
        verify(reloaded.journal_note("cat_letter",true).contains("dried fish") and reloaded.journal_note("cat_letter",false).contains("鱼干"),"both journal versions remember the same trip")
        verify(not Trail.available(reloaded) and reloaded.day_complete() and reloaded.attic_unlocked_day()==2,"no repeats and no impact on the attic")
        await shot("lantern-after")
    await retire_fixture()
    print("LANTERN ",checks," checks ",errors)
    quit(0 if ok and errors.is_empty() else 1)

func daytime(en:bool,j)->void:
    j.state.events.cat_letter.done=false
    j.state.events.cat_letter.step=5
    j.state.minute=668
    j.state.selected="cat_letter"
    j.state.journal.clear()
    host.core.state.location="residential"
    host._world("residential")
    await settle(.7)
    if not verify(j.token()=="cat_letter:5","end of the cat complaint"):return
    host.campaign._start_conversation(j.current_step())
    var actual:=""
    for i:int in 16:
        if not is_instance_valid(node("CampaignConversation")):break
        await read_spoken_line()
        var label=node("SpokenLine") as RichTextLabel
        actual+=" "+label.get_parsed_text()
        await shot("lantern-day-"+str(i))
        if ("after work" if en else "收工") in actual:
            await shot("lantern-invitation")
            break
        if not await click("AdvanceDialogue"):return
    print("DAY ",actual)
    verify(("after work" if en else "收工") in actual and ("tonight" if en else "今晚") in actual,"the invitation follows Naonao's original promise")
    verify(not Trail.available(j) and node("VioletEnvelope")==null,"the daytime conversation has no lamp")
    host._close()
    await settle(.3)

# Sample the rendered hierarchy, including changes of direction, rather
# than moving the hand markers independently of the painted wrists.
var lit_frames:=0
var both_frames:=0
var lamp_offset:=0.0
var bag_offset:=0.0
var contact:=999.0
var uncovered:=0
var transfer:=0
var outbound:={}
var homeward:={}
var printed:={}

func keep_frame(tag:String)->void:
    if printed.has(tag) or "--qa-no-captures" in OS.get_cmdline_user_args():return
    printed[tag]=true
    verify(root.get_texture().get_image().save_jpg(evidence+"lantern-"+tag+".jpg",.96)==OK,"record "+tag)

func inspect_grips()->void:
    if not is_instance_valid(host.modal) or not host.modal is Trail:return
    var scene=host.modal
    var rig=scene.holder
    if not is_instance_valid(rig):return
    if scene.changing:
        transfer+=1
        if scene.desk.modulate.a>.1 and scene.ground.modulate.a>.001:uncovered+=1
        if scene.desk.modulate.a<.48:keep_frame("transfer")
        return
    var walker=host.walker
    var source_index:int=walker._frame_for_time(walker.carry_time())
    var geometry:Dictionary=walker._frame_geometry[walker._walk_keys[source_index]]
    var anchor:=Vector2(geometry.foot_anchor_px[0],geometry.foot_anchor_px[1])
    var factor:=Vector2(walker._facing,1)*float(walker.actor_height)/float(geometry.reference_height_px)
    var hands:Array=[Vector2(631,1199),Vector2(626,1178),Vector2(926,1251),Vector2(1009,1226)]
    var wrists:Array=[Vector2(987,1153),Vector2(893,1311),Vector2(757,1376),Vector2(552,1340)]
    var far:Vector2=hands[source_index%4]
    var close:Vector2=wrists[source_index%4]
    var reg:Vector2=walker.walk_shift(walker.carry_time())
    var front:Vector2=walker.get_global_transform()*(walker.foot+factor*(far-anchor+reg*(1-smoothstep(.58,.8,far.y/1920.0))))
    var near_wrist:Vector2=walker.get_global_transform()*(walker.foot+factor*(close-anchor+reg*(1-smoothstep(.58,.8,close.y/1920.0))))
    var handle:Vector2=rig.lamp.get_global_transform()*(rig.lamp.size*Vector2(.494,.094))
    var loop:Vector2=scene.bag.get_global_transform()*Vector2(38.5,-16)
    if not rig.lamp.is_visible_in_tree() or not rig.lamp.show_behind_parent or rig.get_parent()!=host.walker or host.walker.self_modulate.a==0 or not walker.lantern_in_hand or rig.pose!=source_index or not rig.lamp.has_node("WickLight") or scene.features.texture!=scene.dog.texture or scene.features.modulate!=walker.modulate:uncovered+=1
    lamp_offset=maxf(lamp_offset,front.distance_to(handle))
    if scene.returning:
        both_frames+=1
        if scene.bag.get_parent()!=rig or scene.bag.show_behind_parent or not scene.bag.has_node("TwineEnd"):uncovered+=1
        bag_offset=maxf(bag_offset,near_wrist.distance_to(loop))
        if host.walker.velocity.x< -50:
            homeward[rig.pose]=true
            if rig.pose==3:keep_frame("stride")
    else:
        lit_frames+=1
        if host.walker.velocity.x>50:outbound[rig.pose]=true
        if scene.reaching>=0.0:
            if scene.bag.z_index<=host.walker.z_index+rig.z_index:uncovered+=1
            contact=minf(contact,near_wrist.distance_to(loop))
            if scene.reaching>.16:keep_frame("stoop")
