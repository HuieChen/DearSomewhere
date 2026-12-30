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
    var ok:bool=await walk_with_lantern("--qa-cancel-lamp" in OS.get_cmdline_user_args())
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
