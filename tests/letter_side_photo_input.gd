extends "res://tests/five_day_playthrough.gd"
const Print=preload("res://scripts/ui/kept_photo_view.gd")
const Photos=preload("res://scripts/campaign/grandma_photos.gd")
const Journey=preload("res://scripts/campaign/five_day_state.gd")

func desk(id:String,index:int,day:int)->void:
    var j=host.campaign.journey
    j.state.day=day
    j.state.selected=id
    if id=="somewhere":preload("res://tests/after_case_fixture.gd").ready_for_draft(j)
    for prior in j.event(id).get("after",[]):j.state.events[prior].done=true
    j.state.events[id].step=index
    j.state.events[id].collected=true
    j.state.events[id].done=false
    host.campaign._open_paper(j.current_step())
    await settle(.45)

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if en else Vector2i(1600,900)
    host=Host.new();host.allow_display_changes=false;root.add_child(host)
    var j=host.campaign.journey
    j.path="user://qa/desk-photographs.json"
    host.preferences.values.language="en" if en else "zh"
    verify(j.new_journey(),"isolated slot")
    j.state.intro_seen=true
    host._post_office_room(0)
    await settle(.5)
    verify(Photos.beside_letter(j.state)=="childhood_photo","old slot starts with the print Anne already owns")
    verify(not Photos.place_beside_letter(j,"last_photo"),"a photo left with Rae cannot be chosen")
    await desk("grandmother",3,1)
    if not verify(node("BesideLetter")!=null,"first read sets down a photograph"):quit(1);return
    verify(node("BesideLetter").photo_id=="childhood_photo" and node("NextDeskPhoto")==null,"the opening does not expose future prints")
    await shot("first-letter")
    await click("TurnDeskPhoto")
    await settle(.18)
    verify(node("DeskPhotoNote").visible and node("DeskPhotoNote").text==Photos.text("childhood_photo","note",en),"first print turns without losing the text")
    var on_desk=node("BesideLetter")
    for other in [not en,en]:
        host.preferences.set_value("language","en" if other else "zh")
        await settle(.1)
        var expected:=Photos.text("childhood_photo","note",other)
        verify(node("BesideLetter")==on_desk and on_desk.flipped and node("DeskPhotoNote").text==expected and node("TurnDeskPhoto").accessibility_name==expected,"turned print and accessible label follow the selected language")
    await click("PageNext")
    verify(node("BesideLetter").flipped and host.modal.page==1,"turning the page leaves the print where it was")
    host._close()
    await settle(.4)
    j.state.day=2
    j.state.evidence.departure_photo=Photos.info("departure_photo").note
    j.state.attic["2"]=[0]
    var viewer=Print.show_photo(host,"departure_photo")
    await settle(.5)
    await click_at(viewer.print_art.get_global_rect().get_center())
    await settle(.22)
    if not verify(node("KeepBesideLetter")!=null,"touching the print reveals the original note and the clip control"):quit(1);return
    await click("KeepBesideLetter")
    verify(viewer._clip.visible and Photos.beside_letter(j.state)=="departure_photo","choose the window photograph")
    await shot("chosen-back")
    await click("PhotoTurn")
    await settle(.25)
    await shot("chosen-front")
    await click("SheetAction_0")
    await settle(.45)
    var reloaded=Journey.new()
    reloaded.path=j.path
    verify(reloaded.load_journey() and Photos.beside_letter(reloaded.state)=="departure_photo","desk choice survives reload")
    j.state.day=5
    j.state.events.performance.step=1
    var pending:=func():return j.decide_last_photo("keep")
    viewer=Print.show_photo(host,"last_photo",Callable(),pending)
    await settle(.3)
    await click("PhotoTurn");await settle(.2);await click("KeepBesideLetter")
    verify(not j.state.evidence.has("last_photo") and Photos.beside_letter(j.state)=="departure_photo","pin alone does not claim a pending photo")
    await key(KEY_ESCAPE);await settle(.45)
    verify(not j.state.evidence.has("last_photo") and Photos.beside_letter(j.state)=="departure_photo","cancel keeps Rae's choice private")
    viewer=Print.show_photo(host,"last_photo",Callable(),pending)
    await settle(.3)
    await click("PhotoTurn");await settle(.2);await click("KeepBesideLetter")
    verify(viewer._pin_changed and viewer._clip.visible,"clip is actually on Rae's print before the failed save")
    var disk_path:String=j.path
    j.path=disk_path.path_join("blocked.json")
    await click("SheetAction_0")
    verify(is_instance_valid(viewer) and not j.state.evidence.has("last_photo") and Photos.beside_letter(j.state)=="departure_photo","failed photo save cannot replace the former print")
    j.path=disk_path
    await click("SheetAction_0");await settle(.45)
    verify(reloaded.load_journey() and Photos.beside_letter(reloaded.state)=="last_photo" and reloaded.state.evidence.has("last_photo"),"retry commits both print and desk to disk")
    j.state.evidence.performance="recording"
    await desk("somewhere",0,5)
    var edit=node("LetterText") as TextEdit
    if not verify(is_instance_valid(edit) and node("BesideLetter")!=null,"player has the returned photo on the writing table"):quit(1);return
    verify(edit.has_focus() and node("BesideLetter").photo_id=="last_photo","writing starts on my letter, beside my chosen print")
    verify(not node("TurnDeskPhoto").get_global_rect().intersects(edit.get_global_rect()),"no part of the letter is blocked")
    await shot("writing-with-photo")
    var original:="Dear Grandma,\nI found your photograph." if en else "外婆，\n我找到那张照片了。"
    edit.insert_text_at_caret(original)
    edit.set_caret_line(1)
    edit.set_caret_column(3)
    await settle(1.1)
    verify(host.modal.notice.modulate.a>.95,"short save acknowledgement")
    await settle(1.6)
    verify(host.modal.notice.modulate.a<.03,"save feedback makes room for the letter")
    await click("TurnDeskPhoto");await settle(.17)
    verify(node("DeskPhotoNote").visible and edit.has_focus(),"turning the print gives the caret back to the writer")
    await shot("own-letter-and-back")
    await click("NextDeskPhoto")
    verify(node("BesideLetter").photo_id=="childhood_photo" and edit.has_focus(),"desk cycles only through owned prints and returns the caret")
    await click("PreviousDeskPhoto")
    verify(node("BesideLetter").photo_id=="last_photo" and edit.text==original and edit.get_caret_column()==3,"swapping the print never writes on the draft")
    await click("CampaignClose");await settle(.6)
    await desk("somewhere",0,5)
    edit=node("LetterText")
    verify(edit.text==original and edit.get_caret_line()==1 and edit.get_caret_column()==3,"reopen my draft at my insertion point")
    verify(node("BesideLetter").photo_id=="last_photo","returning does not substitute another print")
    edit.insert_text_at_caret("X")
    await settle(2.6)
    j.path=disk_path.path_join("blocked.json")
    await click("CampaignClose");await settle(.4)
    verify(is_instance_valid(host.modal) and host.modal.notice.modulate.a>.99 and not host.modal.notice.text.is_empty(),"a failed save remains visible even after success has faded")
    j.path=disk_path
    await click("CampaignClose");await settle(.5)
    j.state.events.somewhere.choices["0"]={"text":original,"recipient":"外婆"}
    await desk("somewhere",1,5)
    await shot("fold-beside-photo")
    verify(node("BesideLetter").photo_id=="last_photo" and not node("LetterHandling").is_ancestor_of(node("BesideLetter")),"the original never enters the envelope")
    host._close();await settle(.4)
    viewer=Print.show_photo(host,"last_photo")
    await settle(.35);await click("PhotoTurn");await settle(.2);await click("KeepBesideLetter")
    verify(Photos.beside_letter(j.state).is_empty() and j.state.evidence.has("last_photo"),"clearing the desk keeps the print in Anne's collection")
    await click("SheetAction_0");await settle(.5)
    await desk("somewhere",0,5)
    verify(node("BesideLetter")==null and node("LetterText").text.contains("X"),"an intentionally empty desk and the draft both survive")
    print("BESIDE_LETTER checks=%d failures=%d "%[checks,errors.size()],errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)
