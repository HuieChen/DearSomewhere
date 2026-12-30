extends "res://tests/dialogue_return_matrix.gd"
## Replay all unsigned deliveries and all four combinations of draft edits.
## Keep the conversation anchor independent of the currently held envelope.
func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    en_locale="en" if english else "zh"
    root.size=Vector2i(1280,720) if english else Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/ordering/world.json"
    host.preferences.path="user://qa/ordering/preferences.json"
    host.preferences.values.language=en_locale
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path="user://qa/ordering/campaign.json"
    if "--qa-cover-draft" in OS.get_cmdline_user_args():
        await cover_revision()
    else:
        for mask:int in 4:
            if errors.is_empty():await cover(mask)
        for route:Array in [[1,2,3],[1,3,2],[2,1,3],[2,3,1],[3,1,2],[3,2,1]]:
            if errors.is_empty():await delivery_order(route)
    print("CHOICE_ORDERS ",checks," checks ",errors.size()," failures")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

func cover(mask:int)->void:
    print("COVER ",mask)
    await start_route("cover_letter",1,5)
    var place:String=journey.step_place()
    if place!="post_office":await visit(place)
    host.preferences.set_value("language",en_locale)
    await launch(false,-1)
    var marks:Array=[]
    for index in 2:
        if (mask & (1<<index))==0:continue
        var stroke:=node("Sentence_"+str(index))
        if not verify(is_instance_valid(stroke),"draft sentence available"):return
        stroke.grab_focus()
        await key(KEY_ENTER)
        marks.append(index)
    await key(KEY_ESCAPE)
    await settle(.45)
    if not verify(journey.load_journey() and journey.token()=="cover_letter:1","draft stays unsigned"):return
    host.preferences.set_value("language","zh" if english else "en")
    await launch(false,-1)
    for index in 2:
        verify(node("Sentence_"+str(index)).marked==(index in marks),"same edits after translation "+str(index))
    await click("CampaignFinish")
    await settle(.45)
    if not verify(journey.load_journey() and journey.token()=="cover_letter:2","still needs his approval"):return
    var retained:Array=journey.state.flags.cover_edits
    verify(retained.map(func(n):return int(n))==marks,"no new edits when submitting")
    host._close()
    await visit(journey.step_place())
    await launch(false,-1)
    if not verify(node("CampaignConversation")!=null,"approval begins"):return
    await key(KEY_ESCAPE)
    await settle(.45)
    host.preferences.set_value("language",en_locale)
    await launch(false,-1)
    if not verify(node("CampaignConversation")!=null and node("Sentence_0")==null,"review does not ask for more edits"):return
    await finish_speech()
    await settle(.4)
    verify(journey.load_journey() and journey.token()=="cover_letter:3" and journey.state.flags.cover_edits==retained,"outgoing slot after approval")

func delivery_order(route:Array)->void:
    var day:=3 if route.find(1)<route.find(3) else 5
    print("ORDER ",route," day ",day)
    await start_route("anonymous",0,day)
    var other:="zh" if english else "en"
    for number:int in route:
        host._close()
        var token:="anonymous:"+str(number)
        if not verify(journey.sort_unsigned(number) and journey.load_journey() and journey.token()==token,"select "+token):return
        var before:Array=journey.unsigned_remaining()
        var expected:String=journey.current_step().speaker
        host.preferences.set_value("language",en_locale)
        host.campaign.sync_time()
        await visit(journey.step_place())
        await launch(false,-1)
        var panel:=node("CampaignConversation")
        if not verify(panel!=null,"receive "+token):return
        var pages:Dictionary=panel.get_node("DialogueSkim").pages
        if number==2:
            var blue:String=journey.event("anonymous").steps[2].turns.back().zh
            verify(pages.zh.any(func(page):return blue.left(4) in page.text)==(3 in before),"chef only mentions an undelivered letter")
        var entry:Dictionary=pages[en_locale][0]
        var match_index:=translated_page(pages[other],entry)
        if not verify(match_index>=0,"same passage exists after switch"):return
        await key(KEY_ESCAPE)
        await settle(.4)
        for pending:int in before:
            if pending!=number:
                verify(journey.sort_unsigned(pending) and journey.load_journey(),"switch envelope after leaving "+token)
                break
        host.preferences.set_value("language",other)
        if not verify(journey.sort_unsigned(number) and journey.load_journey() and journey.unsigned_remaining()==before,"only pending envelopes restored"):return
        await launch(false,-1)
        if not verify(node("CampaignConversation")!=null and node("SpokenLine").get_parsed_text()==pages[other][match_index].text and journey.current_step().speaker==expected,"right person and line "+token):return
        await finish_speech()
        await settle(.4)
        if not verify(journey.load_journey() and journey.unsigned_remaining().size()==before.size()-1 and number not in journey.unsigned_remaining(),"exactly one signature "+token):return
    verify(journey.state.events.anonymous.done,"all three delivered in "+str(route))

# Actual pointer strokes and keyboard changes on the fifth day's two clauses.
# Operate only on this test's own save and never on the player's profile.
func cover_revision()->void:
    await start_route("cover_letter",1,5)
    await visit(journey.step_place())
    await launch(false,-1)
    var page=host.modal
    if not verify(node("Sentence_0")!=null,"cover letter is editable"):return
    var line=node("Sentence_0")
    var start:Vector2=line.global_position+Vector2(0,line.size.y*.5)
    var span:Vector2=line.text_span()
    var left:=start+Vector2(span.x,0)
    var right:=start+Vector2(span.y,0)
    await slide_on_desk(left,left.lerp(right,.5))
    verify(not line.marked and page.answer.strikes.is_empty(),"short stroke leaves the clause alone")
    await slide_on_desk(left,right)
    verify(line.marked and page.answer.strikes==[0],"cross out on the original clause")
    if not verify(await page.wait_for_pending_save(),"first stroke saved"):return
    var retained:=FileAccess.get_file_as_bytes(journey.path)
    # Make the temporary slot unwritable without touching either verified copy.
    var blocked:=ProjectSettings.globalize_path(journey.path+".tmp")
    if not verify(DirAccess.make_dir_absolute(blocked)==OK,"test owns the temporary slot"):return
    await slide_on_desk(right,left)
    await page.wait_for_pending_save()
    verify(line.marked and page.answer.strikes==[0] and not page.last_save_notice.is_empty(),"failure restores the last visible reading")
    verify(retained==FileAccess.get_file_as_bytes(journey.path),"previous draft survives failure")
    if not verify(DirAccess.remove_absolute(blocked)==OK,"remove the empty test folder"):return
    await slide_on_desk(right,left)
    verify(not line.marked and page.answer.strikes.is_empty(),"the same return stroke works after retry")
    await key(KEY_ESCAPE)
    await settle(.75)
    if not verify(not is_instance_valid(host.modal) and journey.load_journey() and journey.token()=="cover_letter:1","closing waits and leaves the letter unsigned"):return
    await launch(false,-1)
    page=host.modal
    line=node("Sentence_0")
    if not verify(is_instance_valid(line) and not line.marked,"saved restoration survives reopening"):return
    line.grab_focus()
    await key(KEY_ENTER)
    verify(line.marked,"keyboard crossing visible")
    await key(KEY_ENTER)
    verify(not line.marked,"second keyboard stroke restores")
    var other=node("Sentence_1")
    other.grab_focus()
    await key(KEY_ENTER)
    verify(other.marked and not line.marked,"different clause crossed")
    if not verify(await page.wait_for_pending_save(),"last stroke saved before rejection test"):return
    retained=FileAccess.get_file_as_bytes(journey.path)
    if not verify(DirAccess.make_dir_absolute(blocked)==OK,"block the temporary slot for confirmation"):return
    await click("CampaignFinish")
    await settle(.35)
    var editable:bool=host.modal==page and is_instance_valid(page) and not page.locked
    verify(editable and other.marked and not page.notice.text.is_empty(),"failed confirmation leaves the edited draft available")
    verify(journey.token()=="cover_letter:1" and retained==FileAccess.get_file_as_bytes(journey.path),"approval waits for a verified draft")
    if not verify(DirAccess.remove_absolute(blocked)==OK,"release the temporary slot"):return
    await click("CampaignFinish")
    await settle(1.0)
    if not verify(journey.load_journey() and journey.token()=="cover_letter:2","finish after the final edit, still awaiting approval"):return
    verify(journey.state.flags.cover_edits.map(func(n):return int(n))==[1],"confirmation keeps only the last wording")
