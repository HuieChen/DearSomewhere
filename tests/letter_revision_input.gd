extends "res://tests/five_day_playthrough.gd"
## The isolated start supplies a writable day-five desk. Every fold and revision
## thereafter uses the mounted game's input path, with real saves and reloads.
const Journey=preload("res://scripts/campaign/five_day_state.gd")

func handle(count:int)->bool:
    var work:=node("LetterHandling")
    await click("SequenceAction")
    if not verify(work.held and not work.tracking,"paper is held before operation "+str(count)):return false
    await click("SequenceTarget")
    for frame in 150:
        if not is_instance_valid(work) or not work.is_inside_tree():break
        await process_frame
    await settle(.15)
    return verify(is_instance_valid(host.modal) and host.modal.answer.get("actions",[]).size()==count,"hand operation %d"%count)

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if en else Vector2i(1600,900)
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
    host._post_office_room(0)
    await settle(.45)
    host.campaign._open_paper(j.current_step())
    await settle(.35)
    var editor:=node("LetterText") as TextEdit
    if not verify(editor!=null and editor.has_focus(),"write with Anne"):quit(1);return
    var message:="Dear Grandma,\n" if en else "外婆，\n"
    message+=("I took the long way home. The windows were open. " if en else "今天绕了远路回家。路过你的窗下，才发现这棵柠檬树长得这么高了。").repeat(8)
    message+="\n\n[Anne]  End." if en else "\n\n[Anne] 写在末尾。"
    editor.insert_text_at_caret(message)
    await click("Cutout_leaf")
    verify(editor.has_focus() and node("LetterCutout")!=null,"a cutout does not steal the writing position")
    editor.set_caret_line(1)
    editor.set_caret_column(3)
    editor.insert_text_at_caret("!")
    message=editor.text
    await click("CampaignFinish");await settle(.55)
    var proof:=node("OwnLetterProof")
    if not verify(is_instance_valid(proof) and proof.pages>=2,"a full letter has more than one readable page"):quit(1);return
    print("LAYOUT ",proof.ink.get_rect()," page lines ",proof.lines," total ",proof.ink.get_line_count()," page count ",proof.pages," actual ",proof.ink.get_visible_line_count())
    verify(proof.ink.text==message and not node("LetterCutout").visible,"all literal text retained, no art over first page")
    verify(proof.ink.get_parent().get_rect().size.x>proof.ink.size.x and proof.ink.get_visible_line_count()==proof.lines,"ink fits the real stock")
    verify(not node("ReviseLetter").get_global_rect().intersects(node("TurnDeskPhoto").get_global_rect()),"the pencil is clear of the print")
    verify(node("ReviseLetter").get_global_rect().encloses(node("PencilCaption").get_global_rect()),"caption stays inside the pencil hit area")
    await shot("first-page")
    await click("SequenceTarget");await settle(.3)
    await click("ProofNext")
    verify(proof.page==1 and not node("LetterHandling").held,"page after a missed fold")
    for label:Label in node("LetterHandling").find_children("OwnLetterInk","Label",true,false):
        verify(label.lines_skipped==proof.lines,"the two halves show the same lines")
    await key(KEY_PAGEUP)
    verify(proof.page==0,"keyboard back")
    var wheel:=InputEventMouseButton.new()
    wheel.pressed=true
    wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
    wheel.position=root.get_final_transform()*proof.get_global_transform_with_canvas()*proof.paper_rect.get_center()
    wheel.global_position=wheel.position
    Input.parse_input_event(wheel);await settle(.28)
    verify(proof.page==1,"scroll on the paper itself")
    await click("ProofPrevious")
    verify(proof.page==0,"the previous paper is reachable again")
    var limit:int=proof.pages
    for index in range(1,limit):
        await key(KEY_PAGEDOWN)
        verify(proof.ink.lines_skipped==proof.lines*index and proof.ink.get_visible_line_count()==mini(proof.lines,proof.ink.get_line_count()-proof.ink.lines_skipped),"no clipped or skipped lines on page "+str(index+1))
    verify(node("LetterCutout").visible and node("ProofNext").disabled,"the little leaf stays on the last page")
    await shot("last-page")
    await key(KEY_ESCAPE);await settle(.35)
    verify(not is_instance_valid(host.modal) and j.load_journey(),"close and reload before folding")
    host.campaign.open_current();await settle(.55)
    if not verify(node("OwnLetterProof")!=null,"same letter returns"):quit(1);return
    verify(node("OwnLetterProof").page==limit-1,"last viewed sheet is still on top")
    await click("ReviseLetter");await settle(.55)
    editor=node("LetterText")
    if not verify(editor!=null and editor.has_focus(),"pencil puts the letter under the caret again"):quit(1);return
    verify(editor.text==message and editor.get_caret_line()==1 and editor.get_caret_column()==4,"the last keystroke and cursor beat the autosave delay")
    verify(node("LetterCutout")!=null and node("BesideLetter").photo_id=="childhood_photo","the cutout and personal print stay")
    await shot("writing-again")
    editor.select_all()
    editor.insert_text_at_caret("I remember the window." if en else "我还记得那扇窗。")
    message=editor.text
    await click("CampaignFinish");await settle(.55)
    var short_page:=node("OwnLetterInk") as Label
    if not verify(short_page!=null and node("ProofNext")==null and short_page.text==message,"short letters take no extra step"):
        await shot("short-letter-interrupted")
        quit(1);return
    await shot("one-page")
    if not await handle(1):quit(1);return
    await shot("folded")
    node("ReviseLetter").grab_focus()
    await key(KEY_ENTER);await settle(.5)
    if not verify(node("LetterText")!=null and node("LetterText").text==message,"keyboard unfolds for revision"):quit(1);return
    await click("CampaignFinish");await settle(.6)
    if not await handle(1) or not await handle(2):quit(1);return
    await shot("in-pocket")
    var path:String=j.path
    j.path=path.path_join("blocked.json")
    await click("ReviseLetter")
    verify(node("LetterHandling")!=null and host.modal.answer.actions.size()==2 and not host.modal.notice.text.is_empty(),"a failed revision leaves the letter inside the open pocket")
    verify(saved.load_journey() and saved.work("somewhere").answer.actions.size()==2 and saved.state.events.somewhere.choices["0"].text==message,"committed envelope never changed on disk")
    j.path=path
    var edge:=node("UnsealedPaperEdge")
    if not verify(edge!=null,"the real top edge remains visible"):quit(1);return
    var start:=edge.get_global_transform_with_canvas()*(edge.size*.5)
    await slide_on_desk(start,start+Vector2(0,-16))
    if not verify(j.token()=="somewhere:1" and (edge.get_global_transform_with_canvas()*(edge.size*.5)).is_equal_approx(start),"a hesitant tug settles back"):quit(1);return
    await slide_on_desk(start,start+Vector2(0,-110));await settle(.6)
    if not verify(node("LetterText")!=null and saved.load_journey() and saved.token()=="somewhere:0" and saved.work("somewhere").answer.text==message,"retry takes the same sheet out"):quit(1);return
    verify(not saved.state.events.somewhere.work.has("1") and not saved.state.events.somewhere.choices.has("0"),"no stale fold or recipient choice")
    await click("Cutout_star")
    editor=node("LetterText")
    editor.insert_text_at_caret("  [*]")
    message=editor.text
    await click("CampaignFinish");await settle(.55)
    for i in 3:
        if not await handle(i+1):quit(1);return
    verify(node("ReviseLetter")==null and not j.revise_unsealed_letter(),"sealing is final")
    verify(j.state.events.somewhere.choices["0"].text==message and j.state.events.somewhere.choices["0"].cutout=="star","only the revised original is inside")
    verify(j.state.task_marks["5"].count("step:somewhere:0")==1,"one task mark despite repeated edits")
    verify(not node("SequenceTarget").get_global_rect().intersects(node("LoupeDock").get_global_rect()),"the address is clear of the magnifier")
    await shot("sealed")
    if not await handle(4):quit(1);return
    verify(node("UnsealedPaperEdge")==null and node("ReviseLetter")==null,"the addressed letter cannot be revised")
    await shot("addressed")
    await click("CampaignClose");await settle(.45)
    verify(j.load_journey() and not j.revise_unsealed_letter(),"the seal also holds after reload")
    print("LETTER_REVISION checks=%d failures=%d "%[checks,errors.size()],errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)
