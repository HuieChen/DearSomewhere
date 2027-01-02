extends "res://tests/five_day_playthrough.gd"
const Solutions=preload("res://tests/five_day_state_smoke.gd")
const Desk=preload("res://scripts/campaign/daily_mail_desk.gd")

func run()->void:
    var en:="--qa-language=en" in OS.get_cmdline_user_args()
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):evidence=arg.trim_prefix("--qa-out=").trim_suffix("/")+"/"
    root.unfocusable=true
    root.size=Vector2i(960,540) if en else Vector2i(1440,810)
    root.content_scale_size=Vector2i(1600,900)
    root.title="Dear Somewhere · attic reading"
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path=evidence+"exploration.json"
    host.preferences.path=evidence+"preferences.json"
    host.preferences.set_value("language","en" if en else "zh")
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var j=host.campaign.journey
    j.path=evidence+"campaign.json"
    j.new_journey()
    j.state.intro_seen=true
    verify(not j.available("future_self"),"first day has no future self envelope")
    advance_to("future_self:0")
    # The state-only setup bypasses the morning conversation.
    j.state.briefings={"1":true,"2":true,"3":true}
    # Resume the same way a player does so the completed counter handover
    # restores Grandma’s notebook even without the optional quit exercise.
    if not verify(j.save() and j.load_journey() and not j.recovered_backup and j.state.evidence.has("notebook"),"resume the day-three fixture with the counter notebook"):quit(1);return
    if not errors.is_empty():quit(1);return
    verify("future_self" not in Desk.BATCHES[2],"no personal papers on public sorting counter")
    host.campaign._build_loft()
    await settle(.6)
    verify(node("AtticMayaLetter")==null,"Maya letter absent before permission")
    await click("CampaignSleep")
    verify(int(j.state.day)==3,"bed blocks unfinished day")
    if node("ReadDialogue")!=null:
        await key(KEY_ESCAPE)
        await wait_ready()
    await click("AtticSelfLetters")
    verify(node("DrawOutLetter")!=null and node("KeptLetterDocument")==null,"pick up sealed envelope")
    await settle(.25)
    var cover=node("DrawOutLetter")
    verify(cover.face.is_visible_in_tree() and not cover.sheet.is_visible_in_tree(),
        "automatic focus preserves the closed wax seal and keeps the letter private")
    await shot("attic-wax-before-opening")
    await key(KEY_ESCAPE)
    verify(j.token()=="future_self:0","closing without reading grants no progress")
    await click("AtticSelfLetters")
    host.preferences.set_value("language","zh" if en else "en")
    host.preferences.set_value("language","en" if en else "zh")
    verify(node("AtticLetterObject").page==0,"changing language with the paper still sealed preserves the first page")
    await extract_sheet()
    await interrupt_read("AtticSelfLetters",en)
    if not errors.is_empty():quit(1);return
    if "--quit-bookmark" in OS.get_cmdline_user_args():
        await check_legacy_last_sheet()
        if not errors.is_empty():quit(1);return
    await read_attic_sheets()
    if not errors.is_empty():quit(1);return
    verify(j.token()=="future_self:1","all three manuscripts read")
    verify(not j.state.events.future_self.work.get("0",{}).has("reading_place"),"finished three letters clear the marker")
    await settle(.36)
    verify(node("CampaignPaper")!=null and node("SequenceAction")!=null,"Put away goes straight to the first fold")
    if node("CampaignPaper")!=null:
        await shot("fold-after-reading")
        await key(KEY_ESCAPE)
        await settle(.45)
        verify(node("CampaignPaper")==null and j.token()=="future_self:1" and not j.state.events.future_self.done,"cancel before folding leaves the letters on the loft desk")
    var before:Dictionary=j.state.duplicate(true)
    if await click("OpenTasks"):
        await settle(.36)
        for i in 4:
            if node("NextEvidence")!=null:break
            if node("NextTaskPage")==null or node("NextTaskPage").disabled:break
            await click("NextTaskPage")
        if await click("NextEvidence"):
            await settle(.35)
            verify(host.modal.get_meta("clue_level",0)==1 and j.state==before,"the attic offers a first clue without putting any sheets away")
            await shot("loft-first-clue")
        await key(KEY_ESCAPE)
        await settle(.35)
    await click("AtticSelfLetters")
    if not verify(node("CampaignPaper")!=null,"taking the envelope again lets Anne put the same sheets away"):quit(1);return
    for i in 3:
        await shot("put-back-"+str(i))
        await click("SequenceAction");await click("SequenceTarget");await settle(.55)
    if node("CampaignFinish")!=null:await click("CampaignFinish")
    verify(j.state.events.future_self.done,"three folded sheets returned to the envelope")
    while not j.day_complete() and errors.is_empty():solve_current()
    if not errors.is_empty():quit(1);return
    for i in j.catalog.nights[2].objects.size():j.inspect_attic(i,3)
    host.campaign._build_loft()
    var bed:=node("CampaignSleep")
    var down:=InputEventMouseButton.new()
    var pos:Vector2=root.get_final_transform()*bed.get_global_rect().get_center()
    down.position=pos;down.global_position=pos;down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true
    Input.parse_input_event(down);await process_frame
    var up:=down.duplicate() as InputEventMouseButton
    up.pressed=false;Input.parse_input_event(up)
    await process_frame
    verify(int(j.state.day)==3,"day still three when the bed is touched")
    var curtain=node("SceneTransition")
    for i in 180:
        if is_instance_valid(curtain) and curtain.coverage>=.999:break
        await process_frame
        curtain=node("SceneTransition")
    verify(curtain!=null and curtain.blackout and curtain.coverage>=.999,"opaque night covers scene before morning")
    await shot("bed-blackout")
    if DisplayServer.get_name()!="headless":
        var black:=root.get_texture().get_image()
        verify(black.get_pixel(50,50).v<.04 and black.get_pixel(black.get_width()/2,black.get_height()/2).v<.04,"native frame is black")
    await wait_ready()
    verify(int(j.state.day)==4 and host.view=="post_office_room" and host.post_office_room_index==0,"wake at the counter on day four")
    host._close()
    advance_to("maya_truth:0")
    host._post_office_room(1)
    await settle(.5)
    verify(node("DeskMayaLetter")==null,"desk letter absent before permission on day four")
    host.campaign._show_manuscript("maya_truth")
    verify(not is_instance_valid(host.modal),"permission cannot be bypassed")
    if not await open_current():quit(1);return
    for i in 35:
        if j.token()!="maya_truth:0":break
        await key(KEY_SPACE);await settle(.18)
    if not verify(j.token()=="maya_truth:letter","Maya grants permission in conversation"):quit(1);return
    verify(j.submit("maya_truth:1",{"seen":[0,1]},"bookstore")!="","cannot compare before reading")
    host.campaign._build_loft()
    await settle(.5)
    verify(node("AtticMayaLetter")==null,"no copy in the loft after permission")
    verify(j.submit(j.token(),{"read_sheets":["maya"]},"postal_loft")!="","wrong room cannot advance the manuscript")
    if not await travel("post_office"):quit(1);return
    if host.post_office_room_index==1:
        await click("ToCounter")
        await settle(.6)
    var envelope:=node("DeskMayaLetter") as Button
    if not verify(is_instance_valid(envelope) and not envelope.visible,"envelope absent from public sorting counter"):quit(1);return
    host.campaign._show_manuscript("maya_truth")
    verify(not is_instance_valid(host.modal),"left room cannot open the desk letter")
    await click("ToWorkroom")
    await settle(.6)
    await shot("maya-post-office-desk")
    await click("DeskMayaLetter")
    await key(KEY_ESCAPE)
    verify(j.token()=="maya_truth:letter" and envelope.visible,"cancel restores the same envelope with no reading credit")
    await click("DeskMayaLetter")
    if not verify(node("DrawOutLetter")!=null,"picked the letter rather than a nearby photo"):quit(1);return
    await extract_sheet()
    await interrupt_read("DeskMayaLetter",en)
    if not errors.is_empty():quit(1);return
    await read_attic_sheets()
    verify(j.token()=="maya_truth:1" and j.current_step().place=="bookstore","comparison follows the old letter")
    var saved=Solutions.State.new()
    saved.path=j.path
    verify(saved.load_journey() and saved.state.flags.get("maya_letter_read",false) and saved.token()=="maya_truth:1","permission and reading survive reload")
    verify(not saved.work("maya_truth").has("reading_place"),"finished letter clears the marker on disk")
    verify(not j.event("maya_private").steps.any(func(s:Dictionary):return s.has("manuscripts") or s.has("pages")),"outgoing private letter stays unreadable")
    advance_to("last_letter:0")
    if not errors.is_empty():quit(1);return
    host._post_office_room(1)
    await settle(.6)
    var task_before:String=j.token()
    if not await click("DeskMayaLetter"):quit(1);return
    await extract_sheet()
    await read_attic_sheets()
    verify(int(j.state.day)==5 and j.token()==task_before,"rereading at the desk on day five preserves the active delivery")
    verify_legacy_letters(saved)
    print("ATTIC_INPUT checks=",checks," failures=",errors.size())
    quit(0 if errors.is_empty() else 1)

func verify_legacy_letters(saved:RefCounted)->void:
    saved.path=evidence+"legacy-attic-fixture.json"
    saved.state.events.future_self.step=1
    saved.state.events.future_self.done=false
    saved.state.events.future_self.collected=true
    saved.state.events.future_self.choices={"0":{"seen":[0,1,2]}}
    saved.state.flags.erase("maya_letter_permission")
    saved.state.flags.erase("maya_letter_read")
    saved.state.events.maya_truth.step=1
    saved.state.selected="maya_truth"
    if not verify(saved.save() and saved.load_journey(),"load a legacy in-flight letter"):return
    verify(saved.state.events.future_self.step==0 and not saved.state.events.future_self.has("collected"),"old counter summary becomes an unread loft manuscript")
    verify(saved.token()=="maya_truth:permission" and saved.current_step().place=="bookstore","old refusal needs new consent")
    verify(saved.submit(saved.token(),{"heard":true},"bookstore").is_empty() and saved.token()=="maya_truth:letter","legacy journey resumes at the authorized envelope")
    saved.state.events.maya_truth.step=3
    saved.state.events.maya_truth.done=true
    saved.state.flags.erase("maya_letter_permission")
    verify(saved.allow_archived_maya_letter() and saved.state.events.maya_truth.done,"older completed story can give permission without replaying the event")

func solve_current()->void:
    var j=host.campaign.journey
    if j.token()=="war_letter:0":
        if not verify(j.collect_mail("war_letter",["war_letter","cici_forward","blank"]),"pick up the old letter"):return
        return
    var step:Dictionary=j.current_step()
    if j.token()=="food_application:2" and not j.work("food_application").get("stash_recovered",false):
        if not verify(j.remember("food_application","stash_recovered",true),"prepare Arthur’s recovered bread bag"):return
    if step.get("handoff_item","")=="bone" and not j.bone_given():j.give_bone(j.token(),step.place)
    var token:String=j.token()
    var answer:=Solutions.solve(step)
    if token=="returned_mayor:0":answer.return_disposition="signed_return"
    var error:String=j.submit(token,answer,step.place)
    verify(error.is_empty(),"prepare prior event %s: %s"%[token,error])

func advance_to(token:String)->void:
    var j=host.campaign.journey
    for i in 150:
        if j.token()==token:return
        if j.day_complete():
            for k in j.catalog.nights[int(j.state.day)-1].objects.size():j.inspect_attic(k)
            if not verify(j.sleep(),"prepare next day"):return
        else:solve_current()
        if not errors.is_empty():return
    verify(false,"reach "+token)

# Close on page two with one control, then retrieve with another. The folded
# preview must use the same page as the stack. No story evidence is awarded.
func interrupt_read(entry:String,en:bool)->void:
    var j=host.campaign.journey
    var expected:String=j.token()
    var folded:=node("FirstLetterSheet")
    if not verify(folded!=null,"folded sheet for "+entry):return
    await click_at(folded.get_global_transform()*folded.FOLDED.get_center())
    await settle(.45)
    var viewer=node("AtticLetterObject")
    if not verify(viewer.pages.size()>1,"multi-page original "+entry):return
    if entry=="AtticSelfLetters":await key(KEY_RIGHT)
    else:await click("KeptLetterNext")
    await wait_for_sheet(viewer.stack)
    var excerpt:String=node("KeptLetterDocument").text
    verify(viewer.page==1,"reach page two")
    await shot(entry+"-before")
    if "--quit-bookmark" in OS.get_cmdline_user_args():
        await check_window_checkpoint(viewer,expected,en)
        if not errors.is_empty():return
    if entry=="AtticSelfLetters":await key(KEY_ESCAPE)
    else:await click("KeptLetterClose")
    await settle(.36)
    verify(node("SaveFailureNotice")==null,"no stale write error after putting the letter away")
    var saved=Solutions.State.new()
    saved.path=j.path
    if not verify(saved.load_journey() and saved.token()==expected,"interruption grants no credit"):return
    var place=saved.work(saved.current_id()).get("reading_place",{})
    if not verify(place.get("paragraph",0)>0 and place.get("gathered",["bad"]).is_empty(),"position saved independently"):return
    await click(entry)
    if not verify(node("FirstLetterSheet")!=null and node("KeptLetterDocument")==null,"pickup stays folded"):return
    var preview:=node("WrittenLetterInk") as RichTextLabel
    if not verify(preview!=null and preview.text==excerpt,"fold reveals the saved page"):return
    var preview_size:=preview.get_theme_font_size("normal_font_size")
    var preview_ink:=preview.get_theme_color("default_color")
    await shot(entry+"-folded")
    await key(KEY_ENTER)
    await settle(.46)
    viewer=node("AtticLetterObject")
    if not verify(viewer.page==1 and node("KeptLetterDocument").text==excerpt,"reopen on same paragraph"):return
    var unfolded:=node("KeptLetterDocument") as RichTextLabel
    verify(preview_size==unfolded.get_theme_font_size("normal_font_size") and preview_ink==unfolded.get_theme_color("default_color"),"ink matches when the fold settles")
    await shot(entry+"-after")
    host.preferences.set_value("language","zh" if en else "en")
    await settle(.3)
    var translated:String=viewer.MANUSCRIPTS.data[viewer.manuscripts[0]]["zh" if en else "en"][int(place.paragraph)]
    verify(translated in node("KeptLetterDocument").text,"translation still includes the anchored paragraph")
    host.preferences.set_value("language","en" if en else "zh")
    await settle(.3)
    verify(viewer.page==1 and node("KeptLetterDocument").text==excerpt,"switching back does not drift")
    while viewer.page>0:
        var before:int=viewer.page
        await click("KeptLetterPrevious")
        await wait_for_sheet(viewer.stack)
        if not verify(viewer.page==before-1,"reverse turn from interrupted reading"):return
    await key(KEY_ESCAPE)
    await settle(.4)
    await click(entry)
    verify(node("FirstLetterSheet")!=null and node("AtticLetterObject").page==0,"a deliberate return to page one replaces the old position")

# Call the same guard as the window close notification, without quitting the
# fixture. Read the primary file before Escape can save a second time.
func check_window_checkpoint(reader:Control,expected:String,en:bool)->void:
    var j=host.campaign.journey
    var original_path:String=j.path
    var anchor:int=reader.paragraph_anchor
    var sheet:String=reader.manuscripts[reader.sheet_index]
    var blocked:=original_path+"/blocked.json"
    if not verify(FileAccess.file_exists(original_path),"isolated file exists for write failure"):return
    var prior:Dictionary=j.state.duplicate(true)
    j.path=blocked
    verify(not host._prepare_quit() and j.state==prior and node("SaveFailureNotice")!=null,"failed window checkpoint cannot change the active letter or advance the story")
    host._clear_save_problem()
    await key(KEY_ESCAPE)
    var stayed:bool=is_instance_valid(reader) and reader.is_inside_tree() and node("SaveFailureNotice")!=null and j.state==prior
    j.path=original_path
    if not verify(stayed and j.token()==expected,"failed put-away leaves the reader open to retry"):return
    reader.stack.turn(-1)
    if not verify(reader.stack.lifted and reader.stack.current==0 and reader.page==1,"turn starts with the last visible paragraph still bookmarked"):return
    host.preferences.set_value("language","zh" if en else "en")
    await settle(.28)
    var saved=Solutions.State.new()
    saved.path=original_path
    if not verify(host._prepare_quit() and saved.load_journey() and not saved.recovered_backup,"direct close saves the current manuscript"):return
    var mark:Dictionary=saved.work(saved.current_id()).get("reading_place",{})
    verify(saved.token()==expected and mark.get("sheet")==sheet and mark.get("paragraph")==anchor,"window checkpoint keeps the paragraph across languages without reading credit")
    host.preferences.set_value("language","en" if en else "zh")
    await settle(.28)
    reader.stack.turn(-1)
    if not verify(reader.stack.lifted and host._prepare_quit() and saved.load_journey() and not saved.recovered_backup,"checkpoint during a moving page"):return
    verify(saved.token()==expected and saved.work(saved.current_id()).get("reading_place")==mark,"closing in flight preserves the last settled marker")
    reader.stack.turn(1)
    await wait_for_sheet(reader.stack)
    await wait_for_sheet(reader.stack)
    if not verify(not reader.stack.lifted and reader.page==1 and reader.paragraph_anchor==anchor,"quick reversal keeps the original paragraph"):return
    if expected!="maya_truth:letter":return
    while reader.page+1<reader.pages.size():
        var at:int=reader.page
        if not await click("KeptLetterNext"):return
        await wait_for_sheet(reader.stack)
        if not verify(reader.page==at+1,"turn to Maya's last sheet"):return
    reader.stack.turn(-1)
    reader._finish_sheet()
    if not verify(reader.stack.lifted and not host.busy and j.token()==expected,"a moving last page cannot be submitted"):return
    reader.stack.turn(1)
    await wait_for_sheet(reader.stack)
    await wait_for_sheet(reader.stack)
    j.path=blocked
    await click("AtticFinishSheet")
    await wait_ready()
    j.path=original_path
    if not verify(is_instance_valid(reader) and reader.is_inside_tree() and node("SaveFailureNotice")!=null and j.token()==expected,"failed final submit grants no credit"):return
    if not verify(host._prepare_quit() and saved.load_journey() and not saved.recovered_backup,"retry the last page checkpoint"):return
    mark=saved.work(saved.current_id()).get("reading_place",{})
    verify(mark.get("gathered")==[] and mark.get("paragraph")==reader.paragraph_anchor and not saved.state.flags.get("maya_letter_read",false),"unfinished final sheet stays in hand")
    while reader.page>1:
        var at:int=reader.page
        if not await click("KeptLetterPrevious"):return
        await wait_for_sheet(reader.stack)
        if not verify(reader.page==at-1,"back to the bookmarked excerpt"):return

# A failed final click in older saves could count the last sheet twice on retry.
# Exercise that save separately, then go back to reading all three from page one.
func check_legacy_last_sheet()->void:
    var j=host.campaign.journey
    var original_path:String=j.path
    var reader=node("AtticLetterObject")
    var ids:Array=reader.manuscripts.duplicate()
    var anchor:int=reader.MANUSCRIPTS.data[ids.back()].zh.size()-1
    await key(KEY_ESCAPE)
    await settle(.4)
    j.path=evidence+"legacy-final-sheet.json"
    var fixture_path:String=j.path
    var legacy:={"sheet":ids.back(),"paragraph":anchor,"gathered":ids.duplicate()}
    if not verify(j.remember("future_self","reading_place",legacy) and j.load_journey() and not j.recovered_backup,"load old failed submission from its own file"):return
    if not await click("AtticSelfLetters"):return
    reader=node("AtticLetterObject")
    var folded:=node("FirstLetterSheet")
    if not verify(folded!=null and reader.sheet_index==2 and reader.read_sheets==ids.slice(0,2) and reader.paragraph_anchor==anchor,"old save leaves the last sheet folded with two gathered"):return
    await click_at(folded.get_global_transform()*folded.FOLDED.get_center())
    await settle(.45)
    j.path=fixture_path+"/blocked.json"
    await click("AtticFinishSheet")
    await wait_ready()
    j.path=fixture_path
    if not verify(node("SaveFailureNotice")!=null and j.token()=="future_self:0" and reader.read_sheets==ids.slice(0,2),"third sheet still in hand after another failed submission"):return
    await key(KEY_ESCAPE)
    await settle(.4)
    if not verify(j.load_journey() and not j.recovered_backup and j.work("future_self").get("reading_place",{}).get("gathered")==ids.slice(0,2),"cancel writes only the two completed sheets"):return
    if not await click("AtticSelfLetters"):return
    folded=node("FirstLetterSheet")
    if not verify(folded!=null and node("AtticLetterObject").paragraph_anchor==anchor,"retry at the last paragraph"):return
    await click_at(folded.get_global_transform()*folded.FOLDED.get_center())
    await settle(.45)
    if not await click("AtticFinishSheet"):return
    await wait_ready()
    await settle(.4)
    var saved=Solutions.State.new()
    saved.path=fixture_path
    if not verify(saved.load_journey() and not saved.recovered_backup and saved.token()=="future_self:1","retry commits the first fold exactly once"):return
    var event:Dictionary=saved.state.events.future_self
    verify(event.choices.get("0",{}).get("read_sheets")==ids and not event.work.get("0",{}).has("reading_place"),"all three letters recorded in order with no stale marker")
    await key(KEY_ESCAPE)
    await settle(.4)
    j.path=original_path
    if not verify(j.load_journey() and not j.recovered_backup and j.token()=="future_self:0","original three-sheet route remains independent"):return
    await click("AtticSelfLetters")
