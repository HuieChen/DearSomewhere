extends "res://tests/choice_branches.gd"
## The two translations use one set of passage IDs. Supply --qa-ink-preview
## in a graphical run for the actual quill, preview, keyboard and close path.
const MailJourney=preload("res://scripts/campaign/five_day_state.gd")
const ParcelWeek=preload("res://scripts/sharing/week.gd")

func _ink_start(j:MailJourney)->Dictionary:
    if not verify(j.new_journey(),"new isolated slot"):return {}
    var w:Dictionary=j.state.sharing_week
    for day in range(1,4):
        for piece:String in ParcelWeek.TASKS[day]:
            w.drafts[piece]=ParcelWeek.Boxes.solution(piece) if piece in ParcelWeek.Boxes.BOXES else ParcelWeek.Papers.solution(piece)
            w.done[piece]=true
        if not verify(ParcelWeek.seal(w,day) and ParcelWeek.receive(w,day),"signed batch "+str(day)):return {}
    j.state.day=4
    j.state.briefings={"4":true}
    j.state.intro_seen=true
    j.state.selected="old_quarrel"
    for dep:String in j.event("old_quarrel").after:
        j.state.events[dep].done=true
        j.state.events[dep].step=j.event(dep).steps.size()
    var letter:Dictionary=j.state.events.old_quarrel
    letter.collected=true
    letter.step=2
    if not verify(j.submit("old_quarrel:2",{"choice":"edit","extracted":true},"post_office").is_empty(),"Naonao gave permission"):return {}
    if not verify(j.load_journey() and j.token()=="old_quarrel:5" and j.may_extract(j.token()),"D4 checkpoint with three earlier receipts"):return {}
    return j.state.duplicate(true)

func _ink_rules(j:MailJourney,opening:Dictionary)->void:
    var step:Dictionary=j.current_step()
    for suffix:String in ["","_en"]:
        var phrases:Array=step["sentences"+suffix]
        var page_text:="\n".join(step["letter_pages"+suffix])
        verify(phrases.size()==24 and phrases.size()==step.tone.size(),"24 distinct passages "+suffix)
        for phrase:String in phrases:
            verify(page_text.count(phrase)==1,"passage present exactly once "+suffix)
    var cuts:=[]
    var warm:=[]
    for i in step.tone.size():
        if step.tone[i]=="anger":cuts.append(i)
        if step.tone[i]=="warm":warm.append(i)
    for invalid in [[0,0],[1.5],[24],[-1],["1"],null]:
        verify(not j.validate(step,{"strikes":invalid}).is_empty(),"malformed marks refused")
    var cases:=[
        [[],"whole"],[[0],"mixed"],[[3],"whole"],[[4,12,21],"whole"],
        [cuts,"warm"],[warm,"whole"],[range(24),"quiet"],
    ]
    # Keep exactly two passages. Each pair covers the same number of IDs.
    for keep in [[[1,15],"mixed"],[[4,15],"warm"],[[12,22],"warm"],[[1,9],"whole"],
            [[4,12],"quiet"],[[0,21],"quiet"],[[14,21],"whole"],[[8,22],"warm"]]:
        var removed:=[]
        for i in step.tone.size():
            if i not in keep[0]:removed.append(i)
        cases.append([removed,keep[1]])
    var memories:={"whole":["道个歉","apologise"],"warm":["情书","love letter"],"mixed":["聊聊","talk to Naonao"],"quiet":["收好信","put away"]}
    for sample in cases:
        j.state=opening.duplicate(true)
        var marks:Array=JSON.parse_string(JSON.stringify(sample[0]))
        var expected:String=sample[1]
        var label:=str(marks)+" -> "+expected
        verify(MailJourney.quarrel_reply(step,marks)==expected,"visible meaning "+label)
        var answer:={"strikes":marks,"ink_text":MailJourney.QUARREL_INK}
        if not verify(j.submit("old_quarrel:5",answer,"post_office").is_empty(),"file "+label):return
        marks.append(99)
        verify(99 not in j.state.flags.quarrel_strikes,"the pen cannot alter the filed letter")
        verify(not j.submit("old_quarrel:5",{},"post_office").is_empty(),"no duplicate filing")
        if not verify(j.load_journey() and j.token()=="old_quarrel:6","resume before sealing"):return
        var seal:={"actions":j.current_step().actions}
        if not verify(j.submit("old_quarrel:6",seal,"post_office").is_empty(),"seal once"):return
        if not verify(j.load_journey() and j.token()=="old_quarrel:7","handoff survives reload"):return
        verify(j.state.flags.quarrel_reply==expected and j.current_step().replies[expected].line_id=="old_quarrel:7/"+expected,"reply "+label)
        for en in [false,true]:
            verify(memories[expected][int(en)] in j.journal_note("old_quarrel",en),"journal "+label)
    for old in [{"strikes":[0,2],"ink_history":[[],[0]]},{"strikes":[0,19],"ink_history":[[],[0]]},
            {"ink_text":MailJourney.QUARREL_INK,"strikes":[2],"ink_history":[null]}]:
        j.state=opening.duplicate(true)
        j.state.events.old_quarrel.work["5"].answer=old
        if not verify(j.save(),"draft fixture"):return
        var digest:=FileAccess.get_sha256(j.path)
        if not verify(j.load_journey() and j.token()=="old_quarrel:5","restore draft"):return
        var draft:Dictionary=j.work("old_quarrel").answer
        if old.has("ink_text"):
            verify(draft.strikes.size()==1 and draft.strikes[0]==2 and not draft.has("ink_history"),"invalid undo isolated")
        elif 19 in old.strikes:
            verify(draft.strikes.size()==2 and draft.strikes[1]==19 and draft.ink_history.size()==2,"recognisable full draft")
        else:
            verify(draft.strikes.is_empty() and draft.previous_ink.size()==2 and not draft.has("ink_history"),"no undo across incompatible versions")
        verify(FileAccess.get_sha256(j.path)==digest,"load only reads")

func _ink_preview(opening:Dictionary,folder:String)->void:
    root.unfocusable=true
    root.size=Vector2i(1280,720) if english else Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path=folder+"world.json"
    host.preferences.path=folder+"preferences.json"
    host.preferences.values.language=en_locale
    host.core.new_game()
    journey=host.campaign.journey
    journey.path=folder+"desk.json"
    journey.state=opening.duplicate(true)
    if not verify(journey.save() and journey.load_journey(),"open saved edit"):return
    await approach_step()
    if not await click("Sentence_0"):return
    await host.modal.wait_for_pending_save()
    var pen_line=node("Sentence_0")
    if not verify(pen_line.marked and pen_line.text.is_empty(),"covered line unreadable"):return
    var span:Vector2=pen_line.text_span()
    var left:Vector2=pen_line.global_position+Vector2(span.x,0)
    await shot("ink-edit-"+en_locale)
    if not await click("InkPreview"):return
    var preview:=node("PreviewInk_0_1")
    if not verify(preview!=null and preview.is_visible_in_tree(),"preview contains ink"):return
    verify(preview.global_position.distance_to(left)<1 and absf(preview.size.x-(span.y-span.x))<1,"same place and width")
    verify(preview.mouse_filter==Control.MOUSE_FILTER_IGNORE and node("Sentence_0")==null,"no dead input or hidden words")
    await shot("ink-read-"+en_locale)
    if not await click("InkUndo"):return
    await host.modal.wait_for_pending_save()
    verify(node("PreviewInk_0_1")==null and node("Sentence_0").text==journey.current_step().get("sentences_en" if english else "sentences")[0],"restore printed passage")
    node("Sentence_0").grab_focus()
    await key(KEY_ENTER)
    await key(KEY_ESCAPE)
    await settle(.6)
    if not verify(journey.load_journey() and journey.token()=="old_quarrel:5","escape keeps draft only"):return
    var restored:Dictionary=journey.work("old_quarrel").answer
    verify(restored.strikes.size()==1 and restored.strikes[0]==0 and not journey.state.flags.has("quarrel_reply"),"no premature reply")

func run()->void:
    english="--english" in OS.get_cmdline_user_args()
    en_locale="en" if english else "zh"
    var folder:="user://qa/quarrel-visibility/%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()]
    var j:=MailJourney.new()
    j.path=folder+"letter.json"
    var opening:=_ink_start(j)
    if not opening.is_empty():_ink_rules(j,opening)
    if errors.is_empty() and "--qa-ink-preview" in OS.get_cmdline_user_args():
        if verify("--final-save=user://qa/" in str(OS.get_cmdline_user_args()),"require isolated host save"):
            DirAccess.make_dir_recursive_absolute(evidence)
            await _ink_preview(opening,folder)
            await retire_fixture()
    print("QUARREL_VISIBILITY ",en_locale," checks=",checks," failures=",errors.size())
    quit(int(not errors.is_empty()))
