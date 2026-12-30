extends "res://tests/inspection_desk_input.gd"
## Hold the normal single writer while the lens and a page control receive input.
## Only isolated profiles. No injected delay, fake success or repeated test clicks.
func run()->void:
    if not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
        quit(2)
        return
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var prefix:="user://qa/turn-%d/"%Time.get_ticks_usec()
    host.core.save_path=prefix+"world.json"
    host.preferences.path=prefix+"prefs.json"
    host.preferences.values.language="en" if en else "zh"
    var j=host.campaign.journey
    j.path=prefix+"initial.json"
    j.new_journey()
    host._post_office_room(1)
    await settle(.5)
    for id:String in ["tarot_damage","rae"]:
        for scenario:String in ["turn","edge","key","close","failure"]:
            await attempt_turn(id,scenario,prefix+id+scenario+".json")
    await retire_fixture()
    print("TABLE_TURN checks=",checks," failures=",errors)
    quit(0 if errors.is_empty() else 1)

func attempt_turn(id:String,scenario:String,slot:String)->void:
    host._close()
    await process_frame
    var j=host.campaign.journey
    j.path=slot
    if not verify(j.new_journey(),id+" new slot"):return
    var story:Dictionary=j.event(id)
    j.state.day=story.day
    j.state.intro_seen=true
    j.state.selected=id
    j.state.minute=660
    for dep:String in story.get("after",[]):
        j.state.events[dep].done=true
        j.state.events[dep].step=j.event(dep).steps.size()
    j.state.events[id].collected=true
    j.state.events[id].step=0
    if id=="rae":
        j.state.evidence.notebook="notebook"
        j.state.evidence.xanni_photo="photo"
        j.state.evidence.theo_photo="photo"
        j.state.evidence.arthur_thursday="chess"
    if not verify(j.token()==id+":0" and j.remember(id,"answer",{"seen":[],"page":0,"exterior_restored":true,"signature_reflected":true,"enclosure_returned":true}),id+" first face ready"):return
    var paper:=await _mount_inspection()
    if not verify(node("PageNext")!=null and node("InspectMark")!=null,id+" controls"):return
    await click("LoupeDock")
    var gate=j.begin_arrival(host.campaign._location_snapshot())
    if not verify(gate!=null,id+" real save pending"):return
    await touch_mark(node("InspectMark").get_global_rect().get_center())
    var tag:=id+" "+scenario
    verify(paper.table_saving and paper.page==0,tag+" lens change awaiting verification")
    verify(node("SourcePage").text=="1 / 2",tag+" no finding on the page counter before saving")
    var edge:=scenario=="edge"
    if scenario=="key":await key(KEY_PAGEDOWN)
    else:await click("ObjectEdge" if edge else "PageNext")
    if edge:await click("ObjectEdge")
    verify(paper.page==0 and paper.table_saving and "Observe" not in j.state.get("heirloom",{}).get("words",[]),tag+" no early switch or reward")
    if scenario=="close":paper.request_close()
    verify(await j.finish_arrival(self,gate),tag+" earlier writer completed")
    if scenario=="failure":j.path=slot.path_join("blocked.json")
    var end:=Time.get_ticks_msec()+4000
    while is_instance_valid(paper) and paper.table_saving and Time.get_ticks_msec()<end:
        await process_frame
    await settle(.35)
    j.path=slot
    var disk:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(slot))
    var work:Dictionary=disk.events[id].work["0"].answer
    verify(j._letter_write==null,tag+" no pending job")
    if scenario=="close":
        verify(host.modal==null and int(work.page)==0 and work.seen.size()==1,tag+" close wins and keeps finding")
    elif scenario=="failure":
        verify(host.modal==paper and paper.page==0 and not paper.last_save_notice.is_empty(),tag+" failure keeps the original face and a retry")
        verify(int(work.page)==0 and work.seen.is_empty() and "Observe" not in disk.get("heirloom",{}).get("words",[]),tag+" no premature save")
        await click("LoupeDock")
        await click_at(node("InspectMark").get_global_rect().get_center())
        await wait_for_table_write(tag)
        verify(node("SourcePage").text==("1 / 2  Seen" if host.preferences.values.language=="en" else "1 / 2  已查"),tag+" page counter confirms the saved finding")
        verify(paper.page==0 and paper.answer.seen==[0] and paper.last_save_notice.is_empty(),tag+" retry does not replay the discarded turn")
        disk=JSON.parse_string(FileAccess.get_file_as_string(slot))
        work=disk.events[id].work["0"].answer
        verify(int(work.page)==0 and work.seen.size()==1 and int(work.seen[0])==0 and disk.get("heirloom",{}).get("words",[]).count("Observe")==1,tag+" verified retry saved exactly once")
        await key(KEY_PAGEDOWN)
        disk=JSON.parse_string(FileAccess.get_file_as_string(slot))
        work=disk.events[id].work["0"].answer
        verify(paper.page==1 and int(work.page)==1 and work.seen.size()==1,tag+" fresh request after retry")
    else:
        verify(host.modal==paper and paper.page==1 and paper.finish_button.disabled,tag+" one request advances only one page")
        if scenario=="key":verify(node("EvidenceDesk").lens.visible,tag+" keep the glass on the new face")
        verify(int(work.page)==1 and work.seen.size()==1 and int(work.seen[0])==0 and disk.get("heirloom",{}).get("words",[]).count("Observe")==1,tag+" verified first face and saved second position")
    print("TURN30 ",tag," disk page=",work.page," seen=",work.seen)

# Leave no scripted reading pause between the lens release and the next input.
func touch_mark(point:Vector2)->void:
    var at:Vector2=root.get_final_transform()*point
    var motion:=InputEventMouseMotion.new()
    motion.position=at
    motion.global_position=at
    Input.parse_input_event(motion)
    for down:bool in [true,false]:
        var event:=InputEventMouseButton.new()
        event.position=at
        event.global_position=at
        event.button_index=MOUSE_BUTTON_LEFT
        event.pressed=down
        Input.parse_input_event(event)
        await process_frame
    await process_frame
