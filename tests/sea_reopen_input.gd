extends "res://tests/sea_correspondence_input.gd"
## A fresh workbench for each visit. Only the isolated files carry the drafts.
const Workshop=preload("res://modules/letter_office/workshop_host.gd")
const PostalDesk=preload("res://modules/letter_office/postal_desk.gd")
const PRIVATE="On the morning train."
const BOTTLE="Two swallows."
const REPLY="I know that pier."
var locale:="zh"

func visit()->Control:
    var room:=Workshop.new()
    room.set_meta("off_duty",true)
    root.add_child(room)
    room.closed.connect(room.queue_free)
    room.open("seated",locale,5,true)
    await settle(.58)
    verify(room.desk.active_letter()=="own" and room.desk.editor.text==PRIVATE,"the chair returns to the private letter")
    return room

func leave_desk(room:Control)->bool:
    await click_at(node("LeaveWorkshop").get_global_rect().get_center())
    await settle(.2)
    return verify(not is_instance_valid(room),"desk closed, next visit reads the saved file")

func check_file(source:String,with_reply:bool)->bool:
    var disk:=PostalDesk.read_saved_desk()
    var slots:Dictionary=disk.get("shelved",{})
    verify(disk.get("active_letter")=="Theo" and disk.draft.typed_body=="Theo draft","the next shift still owns the commission")
    verify(slots.own.pages[0].text==PRIVATE,"personal text not replaced by sea mail")
    if not verify(slots.has("sea_personal") and slots.sea_personal.pages[0].text==BOTTLE,"own bottle survives a cold desk reopen"):return false
    if with_reply:
        if not verify(slots.has(source) and slots[source].sea_source==source and slots[source].pages[0].text==REPLY,"a reply stays with its original bottle"):return false
    verify(disk.get("archive",[]).is_empty() and disk.sent.is_empty(),"no premature sending or delivery")
    return true

func retry_scrap(desk,source:String)->bool:
    if not await desk_click("DeskSeaMail") or not await desk_click("ToggleSeaArchive"):return false
    if not await desk_click("KeptLetter0"):return false
    await settle(.65)
    var marks:=[]
    desk.keepsake_action.connect(func(_word,origin):
        if origin=="sea_scrap":marks.append(origin))
    var digest:=FileAccess.get_sha256(PostalDesk.SAVE)
    var blocker:=ProjectSettings.globalize_path(PostalDesk.SAVE+".tmp")
    if not verify(not digest.is_empty() and DirAccess.make_dir_absolute(blocker)==OK,"interrupt saving a paper scrap"):return false
    var clicked:=await desk_click("SeaScrap2")
    if not verify(DirAccess.remove_absolute(blocker)==OK,"remove isolated blocker") or not clicked:return false
    if not verify(desk.active_letter()==source and desk.editor.text==REPLY and desk.leaf().layers.size()==1,"the borrowed word and the existing reply remain together"):return false
    verify(desk.status.visible and desk.status.text.contains(desk.t("保存","save")) and desk.changed_since_save,"picking up the pen leaves the failure visible")
    verify(marks.is_empty() and FileAccess.get_sha256(PostalDesk.SAVE)==digest,"failed clipping save does not award or overwrite")
    await shot("scrap-retry")
    if not await desk_click("SaveDraft") or not await desk_click("SaveDraft"):return false
    var disk:=PostalDesk.read_saved_desk()
    return verify(marks==["sea_scrap"] and disk.shelved[source].get("shared_word","")=="SWALLOWS" and disk.shelved[source].pages[0].layers.size()==1,"a successful retry stores and credits the cutout just once")

func exchange_drafts(room:Control,source:String)->void:
    var desk=room.desk
    if not await desk_click("CampaignFinish") or not await desk_click("NewLetter"):return
    if not verify(desk.state.archive.size()==1 and desk.state.archive[0].kind=="draft","original personal draft kept"):return
    var second:="Rain on the platform."
    desk.editor.insert_text_at_caret(second)
    await settle(.4)
    if not await retry_scrap(desk,source):return
    if not await desk_click("Mail"):return
    var before:Dictionary=desk.state.duplicate(true)
    var digest:=FileAccess.get_sha256(PostalDesk.SAVE)
    var blocker:=ProjectSettings.globalize_path(PostalDesk.SAVE+".tmp")
    if not verify(not digest.is_empty() and DirAccess.make_dir_absolute(blocker)==OK,"block switching to the first draft"):return
    var clicked:=await desk_click("Read0")
    if not verify(DirAccess.remove_absolute(blocker)==OK,"unblock draft writes") or not clicked:return
    if not verify(desk.state==before and desk.editor.text==REPLY and not desk.reading and desk.status.visible,"failed switch keeps the live reply and the original shelf"):return
    verify(FileAccess.get_sha256(PostalDesk.SAVE)==digest,"failed switch leaves the file alone")
    if not await desk_click("Mail") or not await desk_click("Read0"):return
    if not verify(desk.active_letter()=="own" and desk.editor.text==PRIVATE and not desk.draft().has("sea_source"),"retry restores private paper on its own desk"):return
    if not verify(desk.state.archive.size()==2 and desk.state.archive[1].work.pages[0].text==second,"only the displaced personal draft is added"):return
    desk.editor.insert_text_at_caret(" Again.")
    await settle(.4)
    if not await leave_desk(room):return
    var disk:=PostalDesk.read_saved_desk()
    if not verify(disk.active_letter=="Theo" and disk.shelved.own.pages[0].text==PRIVATE+" Again.","edited personal paper under suspended commission"):return
    verify(disk.archive[0].work.pages[0].text==PRIVATE and disk.archive[1].work.pages[0].text==second,"editing cannot mutate the two archived drafts")
    verify(disk.shelved[source].pages[0].text==REPLY and disk.shelved[source].pages[0].layers.size()==1 and disk.shelved.sea_personal.pages[0].text==BOTTLE,"both sea letters and the clipping intact after replacing personal paper")

func probe()->void:
    var source:String=Tide.Letters.sea_letters[0].letter_id
    if not verify(Tide.write_log({"day":5,"opened":[source]}),"seed one previously opened letter"):return
    var f:=FileAccess.open(PostalDesk.SAVE,FileAccess.WRITE)
    if not verify(f!=null,"new isolated workbench file"):return
    f.store_string(JSON.stringify({"active_letter":"Theo","draft":{"typed_body":"Theo draft"},"sent":[],"shelved":{"own":{"typed_body":PRIVATE}}}))
    f.close()
    var room:=await visit()
    if not await desk_click("DeskSeaMail") or not await desk_click("WriteSeaBottle"):return
    room.desk.editor.insert_text_at_caret(BOTTLE)
    await settle(.4)
    if not await desk_click("CampaignFinish") or not await desk_click("BottleBack"):return
    await settle(.35)
    if not await leave_desk(room) or not check_file(source,false):return

    room=await visit()
    if not await desk_click("DeskSeaMail") or not await desk_click("ToggleSeaArchive"):return
    if not await desk_click("KeptLetter0"):return
    await settle(.52)
    if not await desk_click("ReplySeaBottle"):return
    room.desk.editor.insert_text_at_caret(REPLY)
    await settle(.4)
    if not await leave_desk(room) or not check_file(source,true):return

    room=await visit()
    if not await desk_click("DeskSeaMail"):return
    verify(room.desk.coast.writing_own and room.desk.coast.replies==[0],"both drafts offered after returning")
    await shot("two-drafts")
    if not await desk_click("ResumeSeaReply"):return
    verify(room.desk.editor.text==REPLY and room.desk.active_letter()==source,"resume the reply")
    if not await desk_click("DeskSeaMail") or not await desk_click("WriteSeaBottle"):return
    verify(room.desk.editor.text==BOTTLE and room.desk.active_letter()=="sea_personal","resume the independent bottle")
    if not await desk_click("PersonalLetter"):return
    verify(room.desk.editor.text==PRIVATE,"personal letter is still separate")
    if not await leave_desk(room):return
    if not check_file(source,true):return
    room=await visit()
    await exchange_drafts(room,source)
    verify(Tide.load_log().opened==[source],"visiting the desk did not open other mail")

func run()->void:
    if not OS.get_user_data_dir().contains("workshop-qa") or FileAccess.file_exists(Tide.SAVE) or FileAccess.file_exists(PostalDesk.SAVE):
        quit(2);return
    locale="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if locale=="en" else Vector2i(1280,720)
    await process_frame
    await probe()
    await process_frame
    print("SEA REOPEN ",root.size," checks=",checks," errors=",errors)
    quit(0 if errors.is_empty() else 1)
