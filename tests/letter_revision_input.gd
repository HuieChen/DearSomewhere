extends "res://tests/five_day_playthrough.gd"
## The isolated start supplies a writable day-five desk. Every fold and revision
## thereafter uses the mounted game's input path, with real saves and reloads.
const Journey=preload("res://scripts/campaign/five_day_state.gd")

# Observe the frames that reach the draw, even while the input driver is
# awaiting a screenshot. The title stays on screen while the walk is built.
class SalutationWatch:
    var first_ink:=-1.0
    var comma:=-1.0
    var complete:=-1.0
    var cut:=-1.0
    var walk_entry:=-1.0
    var bridge:=-1.0
    var hold:=-1.0
    var intact:=true

    func sample(film)->void:
        if hold>=0 or not is_instance_valid(film) or not film.is_inside_tree():return
        if film.phase!="title" and film.phase!="credits":return
        if film.skipped:return
        var ink:float=film.salutation.cursor
        var alpha:float=film.cards.modulate.a
        if film.phase=="title":
            if ink>0 and first_ink<0:first_ink=film.clock
            if ink>=239.0/255.0 and comma<0:comma=film.clock
            if ink>=1.0 and complete<0:complete=film.clock
        if complete<0:return
        if not film.salutation.is_visible_in_tree() or ink<1.0 or alpha<=0:
            intact=false
            return
        if film.phase=="title":
            if alpha<1.0:intact=false
            return
        # The title clock stops at the cut. Anchor the continuing flight clock
        # on that frame so the two advances on the handoff are not counted twice.
        if walk_entry<0:
            cut=film.clock
            walk_entry=film.flight.air_seconds
            if alpha<1.0:intact=false
        if alpha<1.0:
            if film.flight.promenade<=0:intact=false
            bridge=film.flight.air_seconds-walk_entry
            hold=cut-complete+bridge

func commit_characters(value:String)->void:
    for ch:String in value:
        var key_event:=InputEventKey.new()
        key_event.pressed=true
        key_event.unicode=ch.unicode_at(0)
        root.push_input(key_event,true)

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var initial:=root.size
    root.size=initial
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--proof-width="):
            var wide:=int(arg.get_slice("=",1))
            root.size=Vector2i(wide,roundi(wide*9.0/16))
    host=Host.new();host.allow_display_changes=false;root.add_child(host)
    var j=host.campaign.journey
    j.path="user://qa/pencil.json"
    var saved=Journey.new();saved.path=j.path
    host.preferences.values.language="en" if en else "zh"
    verify(j.new_journey(),"isolated slot")
    verify(not j.revise_unsealed_letter(),"the pencil never rewinds a customer's event")
    j.state.intro_seen=true
    j.state.day=5
    j.state.selected="somewhere"
    for prior in j.event("somewhere").after:
        j.state.events[prior].done=true
        j.state.events[prior].step=j.event(prior).steps.size()
    j.state.events.somewhere.collected=true
    preload("res://tests/after_case_fixture.gd").ready_for_draft(j)
    for id in ["childhood","departure","young","theo","rae","food_truck","maya"]:j.state.evidence[id+"_photo"]="test"
    var handoff:="--qa-photo-handoff" in OS.get_cmdline_user_args()
    var owns:="--qa-no-departure" not in OS.get_cmdline_user_args()
    if handoff:
        if owns:j.state.flags.writing_photo="departure_photo"
        else:j.state.evidence.erase("departure_photo")
    j.state.evidence.performance=true
    j.state.evidence.notebook=true
    j.state.flags.journal_clasp_released=true
    var legacy=Journey.new()
    legacy.path="user://qa/earlier.json"
    for at in [1,2]:
        legacy.state=j.state.duplicate(true)
        var old:Dictionary=legacy.state.events.somewhere
        old.step=at
        old.choices["0"]={"text":"曾经\nonce","recipient":"未来的自己","cutout":"star"}
        verify(legacy.save() and legacy.load_journey() and legacy.token()=="somewhere:0" and legacy.work("somewhere").answer==old.choices["0"],"unfinished v1 retains original choice and text")
    legacy.state=j.state.duplicate(true)
    legacy.path="user://qa/earlier.json/no-write.json"
    var blank:Dictionary={"text":"","recipient":"Myself","self_addressed":true}
    verify(not legacy.submit("somewhere:0",blank,"post_office").is_empty() and not legacy.state.finished and not legacy.state.has("flight_pending"),"save failure keeps the page editable")
    legacy.path="user://qa/retry.json"
    verify(legacy.submit("somewhere:0",blank,"post_office").is_empty() and legacy.load_journey() and legacy.state.finished and legacy.state.flight_pending,"local retry saves a blank letter to myself before playing")
    verify(not legacy.submit("somewhere:0",blank,"post_office").is_empty() and legacy.state.task_marks["5"].count("step:somewhere:0")==1,"duplicate submit rejected")
    host._post_office_room(0)
    await settle(.45)
    await host.campaign._open_paper(j.current_step())
    await settle(.35)
    var editor:=node("LetterText") as TextEdit
    if not verify(editor!=null,"stationery appears"):quit(1);return
    verify(editor.has_focus(),"can type immediately on a blank page")
    commit_characters("木舟 Café")
    await process_frame
    verify(editor.text=="木舟 Café","committed multi-script text reaches the active sheet")
    editor.select_all()
    commit_characters("水")
    await process_frame
    verify(editor.text=="水","committed text replaces selection")
    editor.select_all()
    await key(KEY_BACKSPACE)
    verify(editor.text.is_empty() and not host.modal.office.desk.has_content(),"clear via real key")
    var desk=host.modal.office.desk
    verify(desk.folio.visible and desk.session.context=="farewell","final sheet inside writing office")
    await click("ForMyself")
    verify(desk.draft().myself and editor.has_focus(),"self and caret")
    await click("ForGrandma")
    verify(desk.address.text==("Grandma" if en else "外婆"),"Grandma")
    await click("ForSomewhere")
    verify(desk.address.text=="Somewhere","Somewhere")
    await click("FinishWriting")
    verify(not desk.review and not j.state.finished,"blank sheet stays editable")
    await click("ForSomeone")
    var address:LineEdit=desk.address
    var message:="The sea was calm this morning.\nI came home the long way.\n\nAnne" if en else "今早的海面很平静。\n回来的时候，我绕了远路。\n\n安妮"
    var blank_letter:bool="--empty" in OS.get_cmdline_user_args()
    commit_characters("木".repeat(81))
    await settle(.14)
    verify(address.text.length()==81,"overlong address remains editable")
    await click("FinishWriting")
    verify(not desk.review,"long address stays on desk")
    verify(address.has_focus(),"return to the overlong address")
    address.select_all()
    commit_characters("Dear Lin," if en else "小林，")
    await settle(.12)
    verify(address.text==("Dear Lin," if en else "小林，"),"new addressee after overwrite")
    if blank_letter:
        desk.insert("aic_25825",Vector2(130,235))
    else:
        await click_at((desk.sheet_frame.position+Vector2(75,58))*(1600.0/1440))
        editor.insert_text_at_caret(message)
    await settle(1.05)
    verify(saved.load_journey() and saved.work("somewhere").get("answer",{}).get("text","@")==("" if blank_letter else message),"local draft reload")
    await click("ForMyself")
    await click("ForSomeone")
    for language in (["zh","en"] if en else ["en","zh"]):
        host.preferences.values.language=language
        host.modal.refresh_language()
        await settle(.45)
        desk=host.modal.office.desk
        editor=desk.editor
        address=desk.address
        verify(editor.text==("" if blank_letter else message) and address.text==("Dear Lin," if en else "小林，") and node("FinishWriting").text==("写好了" if language=="zh" else "Finish writing"),"live language change preserves the draft")
    if "--myself" in OS.get_cmdline_user_args():await click("ForMyself")
    var ready=node("ReadyToFold")
    if not verify(ready!=null and ready.prepared.has(ready.LOFT) and ready.prepared.has(ready.PRINTS+"childhood_photo.png"),"first views ready while editing"):
        quit(1)
        return
    var rapid_cutouts:bool="--qa-rapid-cutouts" in OS.get_cmdline_user_args()
    if rapid_cutouts:
        for x in [100,275]:desk.insert("aic_25825",Vector2(x,278))
        await click("SaveDraft")
        verify(saved.load_journey() and saved.work("somewhere").answer.workbench.pages[0].layers.size()>=2,"both clippings saved")
    await shot("writing")
    if "--qa-proof-retry" in OS.get_cmdline_user_args():
        var slot:String=j.path
        var last_good:=FileAccess.get_sha256(slot)
        var count:int=desk.leaf().layers.size()
        desk.insert("aic_25825",Vector2(179,338))
        verify(desk.leaf().layers.size()==count+1,"an unsaved clipping before the proof")
        j.path=slot+"/blocked.json"
        await click("FinishWriting")
        await wait_ready()
        verify(not desk.review and not desk.busy_save and not host.modal.locked and desk.leaf().layers.size()==count+1,"failed draft keeps the edit, no proof")
        verify(FileAccess.get_sha256(slot)==last_good,"failed preview leaves the last verified slot intact")
        j.path=slot
    await click("FinishWriting")
    await settle(.45)
    await shot("proof")
    if "--qa-proof-retry" in OS.get_cmdline_user_args():
        verify(saved.load_journey() and saved.work("somewhere").answer.workbench.pages[0].layers.size()==desk.leaf().layers.size(),"the retry restores the proof from disk with all layers")
    if not verify(desk.review and node("BesideLetter")!=null,"proof and keepsake before folding"):
        quit(1)
        return
    var selected:Texture2D=node("BesideLetter").art.texture
    var recording:AudioEffectRecord
    var tap:=AudioServer.get_bus_effect_count(0)
    if "--record-mix" in OS.get_cmdline_user_args():
        recording=AudioEffectRecord.new()
        recording.format=AudioStreamWAV.FORMAT_16_BITS
        AudioServer.add_bus_effect(0,recording)
        recording.set_recording_active(true)
    var finish_point:=node("CampaignFinish").get_global_rect().get_center()
    finish_point*=1600.0/1440
    await click("CampaignFinish")
    if "--skip" in OS.get_cmdline_user_args():
        await click_at(finish_point)
    # Keep the second tap immediate, then allow the draft and send transactions
    # to reach disk before asserting that exactly one reel has started.
    var sent_by:=Time.get_ticks_msec()+4000
    while not node("EndingReel") and Time.get_ticks_msec()<sent_by:
        await process_frame
    if "--skip" in OS.get_cmdline_user_args():
        verify(host.stage.find_children("EndingReel","",false,false).size()==1 and not node("EndingReel").paused,"double tap does not pause or create a second film")
    else:await settle(.12)
    var film=node("EndingReel")
    if not verify(film!=null and host.busy and j.state.finished,"flight committed"):quit(1);return
    verify(film==ready,"same assets retained through submission")
    if handoff:
        var print_id:=selected.get_instance_id()
        selected=null
        await _check_print_handoff(film,print_id,owns)
        return
    var quick:bool="--quick" in OS.get_cmdline_user_args()
    var normal:bool="--normal" in OS.get_cmdline_user_args()
    var skip:bool="--skip" in OS.get_cmdline_user_args()
    if skip:
        var levels:Dictionary=host.sound.get_volumes()
        host.sound.set_volumes(0.0,0.0,0.0)
        for bus in ["SolmereMusic",host.sound.SFX_BUS,"SolmereAmbience"]:
            verify(AudioServer.is_bus_mute(AudioServer.get_bus_index(bus)),"user volume respected "+bus)
        host.sound.set_volumes(levels.music,levels.effects,levels.ambience)
        film._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
        var held:float=film.clock
        await settle(.26)
        verify(film.away and film.clock==held,"window focus loss holds flight")
        film._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
        await settle(.21)
        verify(not film.away and film.clock>held,"flight continues on return")
    var snaps:=[1.25,1.87,2.32,2.82,3.47,4.1,5.49,6.31,7.22]
    var seen:={}
    var last:=Time.get_ticks_usec()
    var frames:=[]
    var since_readback:=0
    var opened:=false
    var before:=Time.get_ticks_msec()
    var cuts:=[]
    var last_index:=-1
    var closing_age:=0.0
    var saw_origins:=false
    var settled_credit:=0.0
    var next_credit:=6.0
    var whole:bool=false
    var air:bool=false
    var open_book:=false
    var final_line:=false
    var silent:=false
    var heartbeat:=0
    var interrupted_flight:=false
    var last_stage:=""
    var title:=SalutationWatch.new()
    var observe_title:=title.sample.bind(film)
    var measure_title:=normal and not skip
    var rendered:=DisplayServer.get_name()!="headless"
    if measure_title and rendered:RenderingServer.frame_pre_draw.connect(observe_title)
    while is_instance_valid(film) and host.busy and Time.get_ticks_msec()-before<370000:
        await process_frame
        if not is_instance_valid(film) or not film.is_inside_tree():break
        if film.away:
            print("QA_RETURN_TO_UNFOCUSABLE_WINDOW ",film.phase," ",film.clock)
            film._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
        if Time.get_ticks_msec()>=heartbeat:
            print("OBSERVE ",film.phase," ",film.clock," ",film.paused," ",film.away)
            heartbeat=Time.get_ticks_msec()+4000
        var now:=Time.get_ticks_usec()
        frames.append([film.phase,snappedf(film.clock,.01),float(now-last)*.001,since_readback])
        last=now
        since_readback+=1
        var snap:=""
        if last_stage!=film.phase:
            print("PHASE ",film.phase," ",Time.get_ticks_msec()-before)
            last_stage=film.phase
        if film.phase=="lift" and film.clock>=1.0 and not whole:
            whole=true
            verify(is_instance_valid(node("BesideLetter")) and node("BesideLetter").art.texture==selected and node("TurnDeskPhoto").modulate.a==1.0,"no change of photograph")
            verify(film.flight.visible and film.flight.sheet!=null and not film.desk.surface.visible,"captured letter rises")
        if film.phase in ["memories","title","credits"] and not skip and not film.flight.is_visible_in_tree():
            interrupted_flight=true
        if film.phase=="memories":
            if film.index!=last_index:
                last_index=film.index
                cuts.append([film.index,film.clock,film.plan[film.index][1],film.current.get_meta("planned_texture",false)])
                verify(film.current.get_meta("planned_texture",false),"art ready for shot "+str(film.index))
            if film.index==17 and not open_book:
                open_book=true
                verify(film.current.has_node("ReadNotebook"),"unlocked diary without puzzle controls")
            if film.clock>film.duration-3.15 and not final_line:
                final_line=true
                verify(film.flight.visible and film.flight.sheet==null and film.caption.modulate.a==0,"last subtitle clears before title")
            if film.clock>film.duration-1.36 and not air:
                air=true
                verify(film.flight.visible and film.flight.air_seconds>=film.duration-1.36 and host.stage.get_meta("score_gain")==0,"wind under the last glide")
                snap="quiet"
            if film.clock>film.duration-6 and film.clock<film.duration-4 and not silent:
                silent=true
                snap="last"
        if measure_title and not rendered:title.sample(film)
        if film.phase=="credits":
            closing_age+=minf(film.get_process_delta_time(),.1)
            # The credits phase includes preparing the walker and uncovering
            # the street. Measure the actual hold after both fades have finished.
            if not saw_origins and closing_age>=20.0 and not skip:
                var studio:=node("StudioCredit") as Label
                if studio and studio.modulate.a>=.999:
                    settled_credit+=minf(film.get_process_delta_time(),.1)
                var origins:=node("TownOrigins") as Label
                var roll:=node("ClosingCredits") as Control
                if settled_credit>=.8 and verify(origins!=null and studio!=null and roll!=null,"coastal credits mounted"):
                    saw_origins=true
                    verify(origins.text==("Most of the people you met in town\nwere based on members of our team." if en else "你在小镇遇见的大多数人，\n都以创作组成员为原型。"),"two localized lines name the character models")
                    verify(origins.get_line_count()==2 and origins.position.x+origins.size.x<=700 and origins.position.y+origins.size.y<studio.position.y,"clear of the walker and studio")
                    verify(roll.modulate.a<.01 and origins.modulate.a>.99 and studio.modulate.a>.99 and node("ClosingBlack").modulate.a<.01,"dedication readable after the roll")
                    snap="origins"
            if closing_age>=next_credit:
                snap="walk-%02d"%int(next_credit)
                next_credit+=9
        if film.phase=="lift":
            if snaps and film.clock>=snaps.front():snap="fold-%02d"%(10-snaps.size());snaps.pop_front()
        elif film.phase=="memories":
            if not opened and film.clock>1.4 and (skip or not normal):
                opened=true
                await key(KEY_ESCAPE)
                var stop:float=film.clock
                var stopped:float=film.flight.air_seconds
                await settle(.22)
                verify(film.paused and stop==film.clock and stopped==film.flight.air_seconds and host.sound.emotional_music.stream_paused and host.sound.music.stream_paused,"pause holds film and music")
                await shot("paused")
                await click("ReadingPace")
                verify(film.slow,"slower transport")
                await click("ReadingPace")
                if skip:
                    await click("SkipFilm")
                else:await click("ResumeReading")
                since_readback=0
            if quick:Engine.time_scale=5
            if film.line>=0 and film.caption.modulate.a>.96 and not seen.has(film.line):
                seen[film.line]=true
                verify(film.caption.get_line_count()<=2 and film.caption.size.x<=1344 and film.caption.get_global_rect().end.y<=837,"caption safe "+str(film.line))
                snap="line-%02d"%film.line
                if film.line==0:print("Rect ",film.caption.get_global_rect())
        elif film.phase=="title" and film.clock>3.1 and not seen.has("title"):
            verify(film.salutation.accessibility_name=="Dear Somewhere," and film.salutation.cursor==1.0 and film.salutation.contacts>=5,"complete salutation")
            seen.title=true
            snap="title"
        elif film.phase=="credits" and not seen.has("credits") and film.cards.modulate.a<.01:
            seen.credits=true
            snap="credits"
        if snap!="":
            print("SHOT ",snap," ",film.phase," ",film.clock)
            await shot(snap)
            since_readback=0
    if measure_title and rendered:RenderingServer.frame_pre_draw.disconnect(observe_title)
    if recording:
        recording.set_recording_active(false)
        var waveform=recording.get_recording()
        AudioServer.remove_bus_effect(0,tap)
        verify(waveform!=null and waveform.save_to_wav(evidence+"ending-mix.wav")==OK,"local game mix")
    Engine.time_scale=1
    var edit:=FileAccess.open(evidence+"shots.json",FileAccess.WRITE)
    edit.store_string(JSON.stringify(cuts))
    edit.close()
    var trace:=FileAccess.open(evidence+"frames.json",FileAccess.WRITE)
    trace.store_string(JSON.stringify(frames))
    trace.close()
    # Closing.play removes the shot before the asynchronous landing save completes.
    var landing_deadline:=Time.get_ticks_msec()+4000
    while host.busy and host.stage.get_meta("closing_finished",false) and Time.get_ticks_msec()<landing_deadline:
        await process_frame
    verify(not host.busy and host.stage.get_meta("closing_finished",false),"single return from credits")
    verify(saved.load_journey() and saved.state.finished and not saved.state.has("flight_pending"),"completion saved")
    if measure_title:
        var delay:=title.comma-title.first_ink
        verify(title.first_ink>0 and delay>=1.8 and delay<=2.05,"comma follows the salutation")
        verify(title.intact and title.bridge>0 and title.hold>=3.0 and title.hold<=4.0,"complete title holds until the first visible fade")
        print("SALUTATION delay=",delay," hold=",title.hold," bridge=",title.bridge," complete=",title.complete," cut=",title.cut," rendered=",rendered)
    if not skip:verify(not interrupted_flight,"plane visible through all cuts, title and credits")
    if not skip:verify(saw_origins,"production note before the final fade")
    if not skip:verify(seen.has("title") and seen.size()==(39 if en else 34) and cuts.size()==29 and final_line and air and open_book,"all subtitle cards and title")
    var filed:Dictionary=saved.state.events.somewhere.choices["0"]
    if rapid_cutouts:verify(filed.workbench.pages[0].layers.size()>=2,"send keeps the new decoration rather than the earlier draft")
    verify(filed.get("text","@")==("" if blank_letter else message),"exact body on disk")
    if "--myself" in OS.get_cmdline_user_args():
        verify(filed.get("self_addressed",false) and filed.get("address","@")=="","private alternate address not retained")
    else:
        verify(filed.get("recipient","@")==("Dear Lin," if en else "小林，"),"address exactly as written")
    if skip:
        var preserved:Dictionary=saved.state.events.somewhere.choices.duplicate(true)
        await key(KEY_ESCAPE)
        await wait_ready()
        await click("ContinueShift")
        await settle(.61)
        await shot("chapter-menu")
        await click("ReplayEnding")
        await settle(.61)
        verify(node("EndingReel")!=null and node("LetterText")==null,"replay does not redisplay player text")
        await key(KEY_ESCAPE)
        await click("SkipFilm")
        await wait_ready()
        verify(saved.load_journey() and saved.state.events.somewhere.choices==preserved and saved.state.task_marks["5"].count("step:somewhere:0")==1,"replay is read-only")
    print("FINAL LETTER ",checks," checks ",errors.size()," errors ",root.size)
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

# Read only the instance ID across the transition. Holding a Texture2D in
# the test would prevent us from seeing it fall out of the engine cache.
func _check_print_handoff(film,print_id:int,owns:bool)->void:
    var until:=Time.get_ticks_msec()+65000
    var seen:=[]
    var path:String=film.PRINTS+"departure_photo.png"
    verify(film.plan.size()==29 and (film.plan[2][1]==path)==owns,"the actual collection determines the third shot")
    while is_instance_valid(film) and film.index<3 and Time.get_ticks_msec()<until:
        await process_frame
        if not is_instance_valid(film):break
        if film.away:film._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
        if film.phase!="memories" or film.index in seen:continue
        seen.append(film.index)
        verify(film.flight.is_visible_in_tree() and film.current.get_meta("planned_texture",false),"continuous flight over shot "+str(film.index))
        if film.index==1:
            verify(not is_instance_valid(film.desk),"writing desk retired")
            verify(film.prepared.has(path)==owns,"only a held, collected photo passes to the reel")
        if film.index==2:
            var image:=film.current.get_child(0) as TextureRect
            verify(is_instance_valid(image) and image.texture.resource_path==film.plan[2][1],"original source and framing")
            if owns:verify(image.texture.get_instance_id()==print_id,"the original writing-desk texture, without a second request")
            else:verify(image.texture.resource_path.ends_with("residential_noon.png"),"no photograph invented")
    if verify(is_instance_valid(film) and seen==[0,1,2,3],"three consecutive memory transitions"):
        verify(not film.prepared.has(path),"the print leaves the lookahead after its shot")
        await key(KEY_ESCAPE)
        await key(KEY_S)
        await wait_ready()
        await settle(.6)
        await wait_ready()
        verify(host.view=="title","leaving the reel returns to the title")
    print("FAREWELL_PRINT checks=%d failures=%d"%[checks,errors.size()])
    host.queue_free()
    for i in 8:await process_frame
    quit(0 if errors.is_empty() else 1)
