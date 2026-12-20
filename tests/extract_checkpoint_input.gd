extends "res://tests/five_day_playthrough.gd"
## Isolated counter saves. Exercise the flap, a partial pull, failed write,
## fresh grip, successful retry and reopening for both long letters.
const State = preload("res://scripts/campaign/five_day_state.gd")

func run()->void:
    var english := "--qa-language=en" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var dir:="user://qa/letter-check-%d/"%Time.get_ticks_usec()
    host.preferences.path=dir+"options.json"
    host.preferences.values.language="en" if english else "zh"
    host.core.save_path=dir+"world.json"
    host.core.new_game()
    var j=host.campaign.journey
    j.path=dir+"journey.json"
    verify(j.new_journey(),"isolated journey")
    for id:String in ["war_letter","last_letter"]:
        await test_pull(id)
        if not errors.is_empty():break
    print("EXTRACTION checks=",checks," failures=",errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

func wait_for_pull(previous:Node,id:String)->bool:
    # Saving runs on a worker. A fixed number of animation frames can elapse
    # before the write finishes. Both success and rollback replace the pocket.
    var deadline:=Time.get_ticks_msec()+5000
    while is_instance_valid(previous) and previous.is_inside_tree() and Time.get_ticks_msec()<deadline:
        await process_frame
    return verify(not is_instance_valid(previous) or not previous.is_inside_tree(),"pocket replaced after save "+id)

func test_pull(id:String)->void:
    var j=host.campaign.journey
    var item:Dictionary=j.event(id)
    j.state.day=item.day
    j.state.intro_seen=true
    j.state.briefings={str(item.day):true}
    j.state.selected=id
    for required:String in item.get("after",[]):
        j.state.events[required].step=j.event(required).steps.size()
        j.state.events[required].done=true
    j.state.events[id].done=false
    j.state.events[id].step=1
    j.state.events[id].collected=true
    host._post_office_room(0)
    await wait_ready()
    if not verify(j.may_extract(id+":1"),"authorized step for "+id):return
    host.campaign._open_paper(j.current_step())
    await settle(.4)
    var pull=node("DrawOutLetter")
    if not verify(pull!=null and not pull.opened,"closed pocket "+id):return
    pull.grab_focus()
    await key(KEY_ENTER)
    await settle(.25)
    if not verify(pull.opened and j.work(id).answer.flap_open,"saved open flap "+id):return
    var point:Vector2=pull.get_global_transform()*pull.grip()
    await slide_on_desk(point,point-Vector2(0,22))
    await settle(.35)
    if not verify(node("DrawOutLetter")==pull and not j.work(id).answer.get("extracted",false),"short pull returns "+id):return
    var path:String=j.path
    var good:=FileAccess.get_file_as_bytes(path)
    j.path=path.path_join("blocked.json")
    await click_at(pull.get_global_transform()*pull.grip())
    var restored:=await wait_for_pull(pull,id)
    j.path=path
    if not restored:return
    await settle(.5)
    pull=node("DrawOutLetter")
    if not verify(pull!=null and pull.opened and not pull.finishing,"grip restored on failure "+id):return
    verify(not host.modal.last_save_notice.is_empty() and not host.modal.locked,"failed save can be retried "+id)
    verify(not j.work(id).answer.get("extracted",false) and FileAccess.get_file_as_bytes(path)==good,"old file and state survive "+id)
    await shot(id+"-retry")
    await click_at(pull.get_global_transform()*pull.grip())
    if not await wait_for_pull(pull,id):return
    await settle(.5)
    if not verify(node("DrawOutLetter")==null and j.work(id).answer.get("extracted",false),"retry opens the sheet "+id):return
    verify(host.modal.last_save_notice.is_empty() and not host.modal.locked,"finished without a stale notice "+id)
    await shot(id+"-open")
    await key(KEY_ESCAPE)
    await wait_ready()
    var reloaded:=State.new()
    reloaded.path=path
    if not verify(reloaded.load_journey() and reloaded.work(id).get("answer",{}).get("extracted",false),"verified after restart "+id):return
    host.campaign._open_paper(j.current_step())
    await settle(.45)
    verify(node("DrawOutLetter")==null and host.modal.answer.get("extracted",false),"reopen without pulling twice "+id)
    await key(KEY_ESCAPE)
    await wait_ready()
