extends "res://tests/five_day_playthrough.gd"
const Solutions=preload("res://tests/five_day_state_smoke.gd")
const State=preload("res://scripts/campaign/five_day_state.gd")

class InterruptedState extends "res://scripts/campaign/five_day_state.gd":
    var fail_on:=0
    var attempts:=0
    var blocked:=""
    func save()->bool:
        attempts+=1
        if fail_on>0 and attempts==fail_on:
            var original:=path
            path=blocked+"/campaign.json"
            var result:=super.save()
            path=original
            return result
        return super.save()

func run()->void:
    create_timer(140).timeout.connect(func():printerr("MAIL PICKUP TIMEOUT");quit(2))
    var english:bool="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if english else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
    var channel:="user://qa/pickup-atomic-%d/"%Time.get_ticks_usec()
    host.core.save_path=channel+"exploration.json";host.preferences.path=channel+"prefs.json"
    host.preferences.values.language="en" if english else "zh";host.preferences.values.text_speed="instant"
    var journey:=InterruptedState.new();journey.path=channel+"campaign.json";journey.blocked=channel+"blocked"
    host.campaign.journey=journey
    host.core.new_game();verify(journey.new_journey(),"isolated fresh journey")
    FileAccess.open(journey.blocked,FileAccess.WRITE).store_string("not a directory")
    var first:Dictionary=journey.current_step()
    verify(journey.submit(journey.token(),Solutions.solve(first),str(first.place)).is_empty(),"valid completed Mossner handoff")
    journey.state.intro_seen=true
    host._post_office_room(0);verify(host.campaign.persist(),"persist morning fixture")
    await settle(.6)
    var handoff:Dictionary=journey.state.duplicate(true)
    for fail_index in [1,2]:
        journey.fail_on=0;journey.state=handoff.duplicate(true);verify(journey.save(),"restore isolated uncollected fixture")
        host._post_office_room(0);await settle(.4);await key(KEY_E)
        verify(is_instance_valid(host.modal) and host.modal.name=="DailyMailDesk","real desk opens before pickup fault")
        journey.attempts=0;journey.fail_on=fail_index
        var letter:=host.modal.get_node("DeskLetter_grandmother") as Control
        await click_at(letter.get_global_transform()*Vector2(69,120));await settle(.5)
        var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(journey.path))
        var committed:Dictionary=raw.events.grandmother
        verify(not committed.get("collected",false) or int(committed.step)>=2,"fault %d: raw disk never contains a half-committed pickup"%fail_index)
        var restored=State.new();restored.path=journey.path
        verify(restored.load_journey(),"disk checkpoint remains readable")
        var progress:Dictionary=restored.state.events.grandmother
        verify(not progress.get("collected",false) or int(progress.step)>=2,"fault %d: owned first envelope is never saved at pre-pickup step"%fail_index)
        verify(progress.get("collected",false) or int(progress.step)==1,"fault %d: uncollected first envelope does not advance"%fail_index)
        verify(journey.state.events.grandmother==progress,"memory and disk agree after interrupted pickup")
        await shot("pickup-failure-%d"%fail_index)
        if fail_index==1:
            verify(is_instance_valid(host.modal) and host.modal.name=="DailyMailDesk" and node("DeskLetter_grandmother")!=null,"first write failure keeps the envelope within reach")
            journey.fail_on=0
            letter=host.modal.get_node("DeskLetter_grandmother") as Control
            await click_at(letter.get_global_transform()*Vector2(69,120));await settle(.5)
            verify(journey.token()=="grandmother:2" and journey.state.events.grandmother.get("collected",false),"same envelope can retry and proceed to the opening")
        var owned_progress:Dictionary=journey.state.events.grandmother.duplicate(true)
        var owned_evidence:Dictionary=journey.state.evidence.duplicate(true)
        verify(journey.collect_mail("grandmother",["grandmother","mayor","offer"]),"duplicate stale pickup remains recoverable")
        verify(journey.state.events.grandmother==owned_progress and journey.state.evidence==owned_evidence,"duplicate pickup cannot unwrap or read the letter")
        journey.fail_on=0
        await key(KEY_ESCAPE)
        await key(KEY_ESCAPE);await click("SheetAction_2");await wait_ready()
        await resume_from_cover();await wait_ready()
        verify(journey.token()=="grandmother:2","continue stays at the unopened personal letter")
        verify(node("DeskLetter_grandmother")==null and node("DeskLetter_mayor")!=null and node("DeskLetter_offer")!=null,"remaining two letters stay on the counter")
        await key(KEY_B)
        var owned:=0
        for entry:Dictionary in host._bag_entries:
            if entry.get("id","")=="grandmother":owned+=1
        verify(owned==1,"one owned envelope in the bag after reload")
        await key(KEY_ESCAPE)
    for owned in [false,true]:
        journey.state=handoff.duplicate(true)
        journey.state.events.grandmother.collected=owned
        verify(journey.save(),"write historical interrupted pickup fixture")
        var legacy=State.new();legacy.path=journey.path
        verify(legacy.load_journey(),"historical pickup loads")
        verify(int(legacy.state.events.grandmother.step)==(2 if owned else 1),"only owned legacy envelopes advance to the intact seal")
        verify(legacy.state.evidence==handoff.evidence and legacy.state.journal==handoff.journal and legacy.state.flags==handoff.flags,"legacy repair does not reveal the contents or grant rewards")
        verify(legacy.state.events.mayor==handoff.events.mayor and legacy.state.events.offer==handoff.events.offer,"legacy repair preserves the other desk letters")
        var repaired:Dictionary=legacy.state.duplicate(true)
        verify(legacy.save() and legacy.load_journey(),"legacy repair can be saved and reloaded")
        verify(legacy.state==repaired,"legacy repair is idempotent")
    journey.state=handoff.duplicate(true)
    journey.state.events.grandmother.collected=true
    journey.state.events.grandmother.step=3
    journey.state.events.grandmother.choices["2"]={"seal_opened":true}
    verify(journey.save(),"write already opened letter fixture")
    var opened=State.new();opened.path=journey.path
    verify(opened.load_journey() and opened.state.events.grandmother==journey.state.events.grandmother,"already opened letters never return to the seal")
    var report:={"checks":checks,"failures":errors,"locale":host.preferences.values.language}
    FileAccess.open(evidence.path_join("result.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("MAIL_PICKUP_ATOMIC ",checks," checks / ",errors.size()," failures")
    host.sound.shutdown()
    var drain_deadline:=Time.get_ticks_msec()+1500
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<drain_deadline:
        await process_frame
    if host.sound.has_pending_playbacks():push_error("Audio still playing during teardown")
    host.queue_free();await process_frame;await process_frame;quit(0 if errors.is_empty() else 1)
