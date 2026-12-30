extends "res://tests/five_day_playthrough.gd"
const Words=preload("res://scripts/campaign/heirloom_words.gd")
const Exterior=preload("res://scripts/campaign/sealed_address_work.gd")
const Paper=preload("res://scripts/campaign/campaign_paper.gd")

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(960,540) if "--small-window" in OS.get_cmdline_user_args() else (Vector2i(1280,720) if en else Vector2i(1600,900))
    root.content_scale_size=Vector2i(1600,900)
    root.unfocusable=true
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var path:="user://qa/heirloom/"+str(Time.get_ticks_usec())+"/"
    host.core.save_path=path+"legacy.json"
    host.preferences.path=path+"prefs.json"
    host.preferences.values.language="en" if en else "zh"
    var j=host.campaign.journey
    j.path=path+"journey.json"
    j.new_journey()
    host._post_office_room(1)
    await settle(.5)
    var entry:=node("OpenHeirloom")
    verify(entry!=null and not entry.visible,"no suitcase icon before it is picked up")
    verify(Words.earn(host.campaign,"Wander","walk"),"keep the first slip before seeing the case")
    await settle(.25)
    verify(not node("EarnedWords").is_visible_in_tree() and not host.campaign.has_meta("arriving_word_slips"),"no ledger or slip animation before discovery")
    j.state.evidence.attic_key="key"
    j.state.loft_spread=[{"id":"childhood_photo","box":false}]
    Words.reconcile(j)
    verify(j.save() and j.load_journey() and not Words.collected(j),"key and reloading alone cannot discover a case")
    host.campaign.open_attic()
    await settle(1)
    if not verify(node("LoftKeepsakeCase")!=null,"the actual suitcase waits in the loft"):quit(1);return
    verify(not node("OpenHeirloom").visible and not node("EarnedWords").visible,"entering the room doesn't reveal shortcuts")
    verify(node("SortPrints")==null and node("JournalPhotographs")!=null and j.state.loft_spread.size()==1,"old arrangements stay inert and the real album remains")
    await shot("loft-before-pickup")
    var saved_path:String=j.path
    j.path=saved_path.path_join("blocked.json")
    await click("LoftKeepsakeCase")
    verify(not Words.collected(j) and node("LoftKeepsakeCase").visible and not node("OpenHeirloom").visible,"failed pickup save leaves the painted case in reach")
    j.path=saved_path
    await click("LoftKeepsakeCase")
    await settle(.5)
    verify(node("KeepsakeCase")!=null,"touching the real case opens it in place")
    await key(KEY_ESCAPE)
    await settle(.3)
    entry=node("OpenHeirloom")
    verify(Words.collected(j) and entry.is_visible_in_tree() and node("LoftKeepsakeCase")!=null,"the case remains in the loft with a toolbar shortcut")
    verify(entry.position.x<node("OpenSettings").position.x and entry.size==node("OpenCamera").size,"the outlined suitcase shares the tool row")
    var resumed=preload("res://scripts/campaign/five_day_state.gd").new()
    resumed.path=j.path
    verify(resumed.load_journey() and Words.collected(resumed),"the acquired suitcase survives a reload")
    verify(node("EarnedWords").is_visible_in_tree() and node("EarnedWordWander")!=null,"earlier slips visible after discovery")
    await shot("loft-keepsake-toolbar")
    host._post_office_room(1)
    await settle(.5)
    await click("OpenHeirloom")
    var box=host.modal.get_child(-1)
    verify(node("KeepsakeCase")!=null and node("LetterWheel1")==null,"full suitcase first")
    await shot("keepsake-exterior")
    await click("LookAtKeepsakeLock")
    verify(node("LockLuggageTag")==null,"unexamined luggage tag doesn't reveal its inscription at the lock")
    await key(KEY_ESCAPE)
    await click("ReadCaseTag")
    verify(resumed.load_journey() and Words.read(resumed).get("tag_read",false),"reading the tag saves the discovery")
    verify(box.message.text.contains("SOME…") and not box.message.text.contains(Words.PASSWORD),"worn luggage tag supplies only the start")
    await click("LookAtKeepsakeLock")
    verify(node("LockLuggageTag")!=null and node("LockLuggageTag").is_visible_in_tree(),"physically read luggage tag lies beside the latch")
    verify(box.message.text.contains("…HERE") and not box.message.text.contains(Words.PASSWORD),"latch carries the other half of the clue")
    verify(box.page.find_children("LetterWheel*","Label",true,false).size()==9,"nine passive windows display the initials")
    verify(box.page.find_children("LetterWheel*","Button",true,false).is_empty(),"the lock has no adjustable wheel controls")
    verify(box.page.find_children("WordStrip*","Button",true,false).size()==9,"nine vertical word strips")
    await click("KeepsakeLatch")
    verify(not Words.read(j).open,"incomplete combination stays locked")
    await key(KEY_ESCAPE)
    verify(node("KeepsakeCase")!=null,"leave the lock close-up and return to the suitcase")
    await key(KEY_ESCAPE)
    verify(not Words.earn(host.campaign,"Exhale"),"coast cannot unlock on day one")
    for i in Words.WORDS.size():
        j.state.day=Words.DAYS[i]
        if Words.WORDS[i]=="Observe":
            await click("OpenHeirloom")
            await click("InspectCaseMark")
            var move:=InputEventMouseMotion.new()
            move.position=root.get_final_transform()*Vector2(695,588)
            move.global_position=move.position
            Input.parse_input_event(move)
            await settle(.8)
            if not verify("Observe" in Words.read(j).words,"optical observation of the painted lemon sticker"):
                print("LENS ",host.modal.get_child(-1).lens.position," ",host.modal.get_child(-1).lens.size," ",host.modal.get_child(-1).look_time)
                quit(1);return
            await key(KEY_ESCAPE)
        else:verify(Words.earn(host.campaign,Words.WORDS[i]),"saved "+str(Words.WORDS[i]))
    host.campaign.remove_meta("arriving_word_slips")
    await settle(.3)
    var ledger:=node("EarnedWords")
    verify(ledger!=null and ledger.is_visible_in_tree(),"earned words remain available")
    verify(not ledger.get_rect().intersects(node("OpenTasks").get_rect()),"word list does not cover the task slip")
    verify(ledger.find_children("EarnedWord*","Label",true,false).size()==9,"one visible entry for each earned word")
    for word:String in Words.WORDS:
        verify(node("EarnedWord"+word).text==word,"word can be read after its arrival "+word)
        var found_word:=node("EarnedWord"+word) as Label
        verify(found_word.size.y<=34 and found_word.get_theme_font("font").get_height(found_word.get_theme_font_size("font_size"))<=found_word.size.y+.5,"word ink fits one strip "+word)
    await shot("nine-words-in-room")
    host.campaign.open_attic()
    await wait_ready()
    verify(node("LoftKeepsakeCase")!=null,"collected case is still present when revisiting the loft")
    await click("LoftKeepsakeCase")
    if not verify(node("KeepsakeCase")!=null,"old acquired case still opens from the room"):quit(1);return
    await key(KEY_ESCAPE)
    await click("OpenHeirloom")
    await click("LookAtKeepsakeLock")
    var observation:int=Words.read(j).order.find("Observe")
    var slip=node("WordStrip"+str(observation+1))
    # Wander was collected on a real walk before the first suitcase visit.
    # Eat above deliberately has no source, like a slip from an older save.
    var notes:=Words.read(j)
    verify(notes.order[0]=="Wander" and notes.origins.Wander.source=="walk" and notes.origins.Wander.day==1,"the first walk retains its own date")
    var no_date=node("WordStrip"+str(notes.order.find("Eat")+1))
    if not verify(no_date!=null and no_date.text=="Eat" and not notes.origins.has("Eat"),"old slip supplied without a date"):quit(1);return
    var before:Array=Words.read(j).order.duplicate()
    await click_at(slip.get_global_rect().get_center())
    var ink:PackedStringArray=Words.back_of(Words.read(j),"Observe",en)
    verify(ink[0]==("Day 2" if en else "第 2 天") and ("sticker" if en else "贴纸") in ink[1],"slip preserves the day and the observed object")
    verify(slip.reverse.visible and ink[1] in slip.accessibility_name and Words.read(j).order==before,"reading a strip leaves the order untouched")
    for line in ["SlipDate","SlipOrigin"]:
        var label:=slip.reverse.find_child(line,true,false) as Label
        print(line," ",label.get_rect()," / ",slip.size," ",label.get_visible_line_count()," / ",label.get_line_count())
        verify(label!=null and label.get_visible_line_count()==label.get_line_count() and label.get_line_count()>0 and Rect2(Vector2.ZERO,slip.size).encloses(label.get_rect()),"print fits on the word strip "+line)
    await shot("slip-memory-at-lock")
    await click_at(no_date.get_global_rect().get_center())
    verify(not slip.reverse.visible and no_date.reverse.visible and Words.back_of(Words.read(j),no_date.text,en)[0]=="","undated legacy slip does not invent a date or origin")
    await key(KEY_ENTER)
    verify(not no_date.reverse.visible,"Enter turns the same slip face up")
    verify(Words.earn(host.campaign,"Observe","show_program") and Words.read(j).origins.Observe.source=="case_mark","later observations leave the first find intact")
    verify(resumed.load_journey() and Words.back_of(Words.read(resumed),"Observe",en)==ink,"exact day and origin survive reloading")
    await shot("nine-before")
    await click("KeepsakeLatch")
    verify(not Words.read(j).open,"all words alone do not open the box")
    var original_order:Array=Words.read(j).order.duplicate()
    var left:Control=node("LetterWheel1")
    var right:Control=node("WordStrip2")
    var first:Control=node("WordStrip1")
    verify(left.mouse_filter==Control.MOUSE_FILTER_IGNORE and left.focus_mode==Control.FOCUS_NONE,"the letters cannot capture the pointer or keyboard")
    await click_at(left.get_global_rect().get_center())
    await slide_on_desk(left.get_global_rect().get_center(),node("LetterWheel2").get_global_rect().get_center())
    await slide_on_desk(first.get_global_rect().get_center(),left.get_global_rect().get_center())
    await click_at(first.get_global_rect().get_center())
    await click_at(right.get_global_rect().get_center())
    verify(Words.read(j).order==original_order,"clicks, dragging a letter and dropping outside the strips leave the combination unchanged")
    var solution:=["Sign","Observe","Make","Eat","Wander","Hear","Exchange","Rest","Exhale"]
    for i in 9:
        var source:int=Words.read(j).order.find(solution[i])
        if source!=i:
            var start:Vector2=node("WordStrip"+str(source+1)).get_global_rect().get_center()
            var end:Vector2=node("WordStrip"+str(i+1)).get_global_rect().get_center()
            await slide_on_desk(start,end)
            var order:Array=Words.read(j).order
            var shown:=""
            for k in 9:shown+=node("LetterWheel"+str(k+1)).text
            if not verify(order[i]==solution[i] and shown==Words.initials(Words.read(j)),"moving a magnetic strip changes the corresponding initials"):quit(1);return
            if i==0:await shot("first-strip-moved")
    if not verify(Words.initials(Words.read(j))=="SOMEWHERE","player arranged every initial"):quit(1);return
    var restored=load("res://scripts/campaign/five_day_state.gd").new()
    restored.path=j.path
    verify(restored.load_journey() and Words.initials(Words.read(restored))=="SOMEWHERE","saved order survives reload")
    await shot("nine-letter-lock")
    await click("KeepsakeLatch")
    verify(Words.read(j).open and node("BoxLetter4")!=null,"latch reveals four originals")
    var case_art:=node("OpenCase") as TextureRect
    verify(case_art.texture.resource_path=="res://assets/authoring/heirloom/suitcase.png" and case_art.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_CENTERED,"unlocked case keeps the supplied suitcase and its painted proportions")
    var occupied:Array[Rect2]=[case_art.get_global_rect(),node("BoxRecord").get_global_rect()]
    for i in 4:
        var cover:=node("BoxLetter"+str(i+1))
        var envelope:=cover.get_global_rect()
        var caption:=cover.find_child("AgeLabel",true,false) as Label
        verify(caption!=null and caption.get_visible_line_count()==caption.get_line_count() and Rect2(Vector2.ZERO,caption.get_parent().size).encloses(caption.get_rect()),"age stays within the tag "+str(i))
        for other:Rect2 in occupied:verify(not envelope.intersects(other),"letters lie separately beside the unlocked suitcase")
        occupied.append(envelope)
    await click("RevisitKeepsakeLock")
    var solved_order:Array=Words.read(j).order.duplicate()
    var kept=node("WordStrip2")
    await click_at(kept.get_global_rect().get_center())
    verify(kept.reverse.visible and not node("KeepsakeLatch").visible,"unlocked strips can still be turned over")
    await slide_on_desk(kept.get_global_rect().get_center(),node("WordStrip5").get_global_rect().get_center())
    verify(Words.read(j).order==solved_order and Words.read(j).open,"revisiting cannot undo the solved lock")
    await key(KEY_ESCAPE)
    verify(node("BoxLetter1")!=null and node("RevisitKeepsakeLock").has_focus(),"Escape returns focus to the physical lock beside the letters")
    await shot("open-case")
    for i in 4:
        await click("BoxLetter"+str(i+1))
        verify(host.modal.name=="BoxLetterReader","box letter enters physical reader "+str(i+1))
        await extract_sheet()
        if i<3:
            var folded:=node("FirstLetterSheet")
            if not verify(folded!=null,"original folded sheet "+str(i)):quit(1);return
            await click_at(folded.get_global_transform()*folded.FOLDED.get_center())
            await settle(.4)
        if not verify(node("KeptLetterDocument")!=null,"original text on the physical sheet "+str(i)):quit(1);return
        var reader=host.modal.get_child(-1)
        var read_pages:=PackedStringArray()
        for leaf in reader.pages.size():
            var document:=node("KeptLetterDocument") as RichTextLabel
            read_pages.append(document.text)
            if leaf+1<reader.pages.size():
                await click("KeptLetterNext")
                await settle(.4)
        if i<3:
            var authored:Array=reader.MANUSCRIPTS.data[reader.manuscripts[0]]["en" if en else "zh"]
            verify(reader._period()==i and "\n\n".join(read_pages)=="\n\n".join(authored),"age and full original match "+str(i))
        else:verify(read_pages.size()==reader.pages.size() and read_pages.size()>0,"Anne’s final letter read")
        await click("KeptLetterClose")
        await settle(.35)
    await click("BoxRecord")
    verify(Words.read(j).disc,"lift and pack the record")
    var hint:=node("HeirloomRecordHint") as Label
    verify(hint!=null and hint.visible and "Xanni" in hint.text,"the unlocked box reminds the player who can play the record")
    var xanni_lines:Array=j.event("xanni").steps[0].turns
    verify(xanni_lines.any(func(turn:Dictionary):return turn.speaker=="Xanni" and "有唱机" in turn.zh and "play it here" in turn.en),"Xanni offers the record player during the earlier conversation")
    await key(KEY_ESCAPE)
    host.core.state.minute=1200
    verify(host.campaign.can_enter_shop("record_store"),"Xanni opens for the inherited record after closing time")
    host._shop_room("record_store")
    await settle(.5)
    await click("PlayKeepsakeRecord")
    await click("PutRecordOnPlatter")
    await click("ListenToggle")
    var audio=host.modal.get_child(-1).audio
    print("INHERITED ",audio.player.playing," ",audio.player.stream.resource_path)
    verify(audio.player.playing and audio.player.stream.resource_path==preload("res://scripts/ui/audio_feedback.gd").TOWN_GUITAR and audio.player.stream.get_length()>0.0,"inherited record plays the supplied gameplay recording at the record store")
    await key(KEY_ESCAPE)
    host._post_office_room(1)
    for token:String in Exterior.KINDS:
        host._close()
        var id:=token.get_slice(":",0)
        var story:Dictionary=j.event(id)
        j.state.day=int(story.day)
        for dep in story.get("after",[]):j.state.events[dep].done=true
        j.state.events[id].step=0
        j.state.selected=id
        var paper:=Paper.new()
        host.modal=paper
        host.add_child(paper)
        paper.size=Vector2(1600,900)
        paper.configure(host.campaign,story.steps[0])
        await settle(.4)
        verify(node("SealedAddressWork")!=null and not node("CampaignFinish").visible,"sealed exterior "+token)
        await shot("exterior-"+str(Exterior.KINDS[token]))
        await solve_address()
        verify(paper.answer.get("exterior_restored",false) and node("LoupeDock")!=null,"address saved, ordinary inspection accessible "+token)
    print("HEIRLOOM checks=",checks," failures=",errors.size()," ",errors)
    if errors.is_empty():
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:
        quit(1)
