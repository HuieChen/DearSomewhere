extends "res://tests/inspection_desk_input.gd"
## Load the JSON actually written by the journey. A retired gesture must never
## turn into an observation, a forwarding entry or a second conversation.
const ReceiptWeek = preload("res://scripts/sharing/week.gd")

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var prefix:="user://qa/letter-return-%d/"%Time.get_ticks_usec()
    host.core.save_path=prefix+"world.json"
    host.preferences.path=prefix+"prefs.json"
    host.preferences.values.language="en" if en else "zh"
    host.preferences.values.text_speed="instant"
    var j=host.campaign.journey
    j.path=prefix+"start.json"
    j.new_journey()
    host._post_office_room(1)
    await settle(.5)
    await resume_letter("cici_forward","mask",{"exterior":{"mask":[130,85],"done":[]}},prefix)
    await resume_letter("cici_forward","wave",{"exterior":{"mask":[165,107],"registered":true,"strips":[1,0,-1,0]}},prefix)
    await resume_letter("cici_forward","ledger",{"exterior_restored":true,"case_verified":true,"leaf":{"word":"PIER"}},prefix)
    await resume_letter("cici_forward","address",{"exterior_restored":true,"seen":[0]},prefix)
    await resume_letter("old_quarrel","unread",{},prefix)
    await resume_letter("old_quarrel","read",{"seen":[0]},prefix)
    await resume_letter("rae","pause",{"exterior":{"done":[2]}},prefix)
    await resume_letter("rae","pieces",{"exterior":{"done":[2],"loose_scraps":[[50,75]]}},prefix)
    await resume_letter("rae","signature",{"exterior_restored":true,"signature_reflected":true},prefix)
    await resume_letter("rae","returned",{"exterior_restored":true,"signature_reflected":true,"enclosure_returned":true},prefix)
    await retire_fixture()
    print("LETTER_RETURN checks=",checks," failures=",errors)
    quit(0 if errors.is_empty() else 1)

func resume_letter(id:String,stage:String,old:Dictionary,prefix:String)->void:
    host._close()
    await process_frame
    var j=host.campaign.journey
    j.path=prefix+stage+".json"
    if not verify(j.new_journey(),stage+" isolated slot"):return
    var story:Dictionary=j.event(id)
    j.state.day=int(story.day)
    # The fixture jumps days. Supply the same receipts a real new journey
    # has already collected, otherwise validation restores the previous day.
    if j.state.has("sharing_week"):
        var w:Dictionary=j.state.sharing_week
        for prior in range(1,int(story.day)):
            for piece:String in ReceiptWeek.TASKS[prior]:
                w.drafts[piece]=ReceiptWeek.Boxes.solution(piece) if piece in ReceiptWeek.Boxes.BOXES else ReceiptWeek.Papers.solution(piece)
                w.done[piece]=true
            if not verify(ReceiptWeek.seal(w,prior) and ReceiptWeek.receive(w,prior),stage+" postal receipt "+str(prior)):return
    j.state.intro_seen=true
    j.state.briefings={str(int(story.day)):true}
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
    old.page=0
    old.seen=old.get("seen",[])
    if not verify(j.token()==id+":0" and j.remember(id,"answer",old) and j.load_journey() and not j.recovered_backup and j.token()==id+":0" and j.work(id).get("answer",{}).has("seen"),stage+" read primary slot"):return
    var paper:=await _mount_inspection()
    paper.open_pending_insert()
    await settle(.2)
    verify(node("SealedAddressWork")==null and node("HistoricFold")==null and node("EvidenceFolio")==null,stage+" no overlay on return")
    verify(paper.answer.seen.size()==old.seen.size(),stage+" observations unchanged")
    verify(paper.answer.get("case_verified",false)==old.get("case_verified",false),stage+" register unchanged")
    if id=="cici_forward":
        var note:=node("ForwardingMark") as Label
        if not verify(note!=null and node("OldAddress")!=null and node("LoupeDock")!=null,stage+" real envelope"):return
        verify(not paper.answer.has("exterior"),stage+" retired controls discarded")
        verify(note.is_visible_in_tree()==(stage in ["ledger","address"]),stage+" visible only after earned")
        if stage=="ledger":verify(note.text=="PIER · 47","correct prior register entry")
        if stage=="address":verify(note.text=="CICI","correct old inscription")
        if stage=="wave":
            await inspect_detail()
            await settle(.4)
            verify(note.is_visible_in_tree() and note.text=="CICI" and 0 in paper.answer.seen,"glass reads the original lettering")
            verify(not paper.answer.get("case_verified",false),"no fabricated forwarding entry")
            verify(j.load_journey() and not j.recovered_backup and not j.work(id).answer.has("exterior") and 0 in j.work(id).answer.seen,"only the observation persists")
    elif id=="old_quarrel":
        if not verify(node("HistoricPostmark")!=null and node("LoupeDock")!=null,stage+" original complete postmark"):return
        await shot(stage)
        verify(node("EvidenceDesk").found==(stage=="read"),stage+" prior reading")
        if stage=="unread":
            await inspect_detail()
            await settle(.4)
            verify(0 in paper.answer.seen,"postmark readable immediately")
    else:
        verify((node("RaeRepairDialogue")!=null)==(stage in ["pieces","pause"]),stage+" only unheard dialogue")
        verify((node("ReturnRaeEnclosure")!=null)==(stage=="signature"),stage+" only unreturned private sheet")
        verify((node("EvidenceDesk")!=null)==(stage=="returned"),stage+" resume notebook")
        if stage=="pause":
            verify(not node("CampaignClose").is_visible_in_tree() and node("CloseDialogue").is_visible_in_tree(),"a single close action")
            await key(KEY_SPACE)
            await settle(.3)
            await key(KEY_ESCAPE)
            await wait_ready()
            if not verify(host.modal==null and j.load_journey() and not j.recovered_backup,"closing Anne's thought puts the letter away"):return
            var paused:Dictionary=j.work(id).answer
            verify(int(paused.get("signature_page",0))==1 and not paused.get("signature_reflected",false) and paused.seen.is_empty(),"unfinished line is not a finding")
            paper=await _mount_inspection()
            await settle(.35)
            var text:String=story.steps[0].repair_reaction[1][host.preferences.values.language]
            verify(node("RaeRepairDialogue")!=null and node("RaeRepairDialogue")._spoken.get_parsed_text()==text,"resume the second line")
            await key(KEY_SPACE)
            await settle(.5)
            verify(node("ReturnRaeEnclosure")!=null and node("CampaignClose").is_visible_in_tree() and not paper.answer.has("signature_page"),"finish the line once")
        if stage=="pieces":
            if not verify(node("RaeSignature")!=null and node("RaeSignature").text=="Jo","intact inscription"):return
            await key(KEY_SPACE)
            await settle(.3)
            await key(KEY_SPACE)
            await settle(.45)
            verify(j.load_journey() and j.work(id).answer.get("signature_reflected",false) and not j.work(id).answer.has("exterior"),"only the conversation persists")
            verify(node("ReturnRaeEnclosure")!=null and j.work(id).answer.seen.is_empty(),"no notebook reward from seeing Jo")
    print("LETTER_RETURN ",stage," ",paper.answer)
