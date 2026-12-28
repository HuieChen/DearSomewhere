extends "res://tests/five_day_playthrough.gd"
const Tide=preload("res://modules/letter_office/atelier/tide.gd")

func desk_click(id:String)->bool:
    var button:=node(id)
    if not verify(is_instance_valid(button) and button.is_visible_in_tree(),"desk control "+id):return false
    await click_at(button.get_global_rect().get_center()*(1600.0/1440))
    return true

func verify_arrivals()->void:
    var opened:Array=[]
    var phrases:Dictionary={}
    var pieces:Dictionary={}
    for day_index in 5:
        var log:={"day":day_index+1,"opened":opened}
        var fresh:=Tide.list_mail(log,false)
        verify(fresh.size()==[1,2,3,3,3][day_index],"new mail on day %d"%(day_index+1))
        for index in fresh:
            var card:Dictionary=Tide.Letters.sea_letters[index]
            var english:=PackedStringArray()
            for fragment in card.fragment_list:english.append(fragment.word)
            var line:=" ".join(english)
            verify(not phrases.has(card.zh) and not phrases.has(line) and not opened.has(card.letter_id),"one arrival per letter")
            phrases[card.zh]=true
            phrases[line]=true
            for word in card.shareable_fragments:
                verify(not pieces.has(word) and line.split(" ").has(word),"unique clipping from letter "+word)
                pieces[word]=true
            opened.append(card.letter_id)
        verify(Tide.list_mail(log,false).is_empty() and Tide.list_mail(log,true).size()==opened.size(),"opened letters stay in the album")
    verify(pieces.size()==36 and phrases.size()==24,"complete sea collection")

# Render the earlier days with the same album control. Only the synthetic
# in-memory album has been read. Leave the fifth-day save unopened.
func check_earlier_days(en:bool)->void:
    var first:String=Tide.Letters.sea_letters[0].letter_id
    var stroke:={"ink":[[-7,-4],[0,-1],[8,4]],"at":[181,124],"zoom":1.0,"angle":0.0,"width":3,"color":"58372d"}
    var sheet:={"sea_source":first,"pages":[{"text":"   ","layers":[]},{"text":"","layers":[stroke]}]}
    var sample:={"active_letter":"own","draft":{"pages":[{"text":"Private"}]},"shelved":{first:sheet}}
    for today in range(1,5):
        var shore=preload("res://modules/letter_office/atelier/shore_mail.gd").new()
        shore.size=Vector2(1600,900)
        root.add_child(shore)
        var requested:Array=[]
        shore.compose_requested.connect(func(key):requested.append(key))
        shore.open("en" if en else "zh",today,shore.queue_free,false,null,sample)
        verify(shore.unread_count==Tide.ARRIVALS[today-1] and node("ResumeSeaReply")==null,"unopened progress on day %d"%today)
        var opened:=[]
        for id in Tide.ARRIVALS[today-1]:opened.append(Tide.Letters.sea_letters[id].letter_id)
        var latest:String=opened.back()
        if today>1:
            var clipping:={"id":"aic_25825","at":[125,236],"dims":[156,172],"zoom":1.0,"angle":0.0,"masks":[]}
            sample.shelved[latest]={"sea_source":latest,"pages":[{"text":"","layers":[clipping]}]}
        shore.log.opened=opened
        shore._find_drafts(sample)
        shore.list_bottles()
        verify(shore.writing_own==false and shore.replies.has(0),"second-page drawing counts, private text stays private")
        await process_frame
        await click_at(node("ToggleSeaArchive").get_global_rect().get_center())
        await settle(.25)
        verify(shore.opened and node("ResumeKept"+str(opened.size()-1))!=null,"label belongs to latest letter")
        await shot("kept-day%d"%today)
        if today>2:
            await click_at(node("SeaPrev").get_global_rect().get_center())
            await settle(.22)
        var tab:=node("ResumeKept0")
        if verify(tab!=null,"first reply can be found on the last spread"):
            await click_at(tab.get_global_rect().get_center())
            verify(requested==[first],"only this reply is opened")
        shore.queue_free()
        await process_frame
        if today>1:sample.shelved.erase(latest)
    verify(Tide.load_log().opened.is_empty(),"looking at the album cannot mark a bottle read")

func run()->void:
    if not OS.get_user_data_dir().contains("workshop-qa"):quit(2);return
    verify_arrivals()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var en:bool="--english" in OS.get_cmdline_user_args()
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--proof-width="):
            var wide:=int(arg.get_slice("=",1))
            root.mode=Window.MODE_WINDOWED
            root.size=Vector2i(wide,roundi(wide*9.0/16))
            await process_frame
            verify(root.size.x==wide,"actual window width")
    await check_earlier_days(en)
    host=Host.new();host.allow_display_changes=false;root.add_child(host)
    var j=host.campaign.journey
    j.path="user://qa/bottle.json"
    host.preferences.values.language="en" if en else "zh"
    verify(j.new_journey(),"isolated campaign")
    j.state.intro_seen=true
    j.state.day=5
    host._post_office_room(0)
    await settle(.85)
    host._open_sea_mail()
    await settle(.55)
    var first_label:String=node("WriteSeaBottle").text
    verify(node("ResumeSeaReply")==null,"no shortcut before the first reply")
    await shot("sea")
    if not await click("WriteSeaBottle"):quit(1);return
    await settle(.35)
    if not verify(root.find_child("WritingWorkbench",true,false)!=null,"shore opens shared desk"):quit(1);return
    var desk=host.modal.desk
    verify(desk.active_letter()=="sea_personal","separate outgoing letter")
    desk.editor.insert_text_at_caret("For the tide.")
    await desk_click("DeskSeaMail")
    await settle(.3)
    if not verify(is_instance_valid(desk.coast),"desk opens shore"):quit(1);return
    verify(node("WriteSeaBottle").text!=first_label and node("ResumeSeaReply")==null,"original draft distinguished from replies")
    if not await desk_click("Drift11"):quit(1);return
    await settle(.45)
    for step in 3:
        if not await desk_click("BottleNext"):quit(1);return
        await settle(.94 if step==2 else .56)
    verify(Tide.list_mail(desk.coast.log,true)==[11] and node("ReplySeaBottle")!=null,"just unrolled has a reply")
    await shot("unrolled")
    if not await desk_click("ReturnToTide"):quit(1);return
    if not await desk_click("ToggleSeaArchive"):quit(1);return
    if not await desk_click("KeptLetter11"):quit(1);return
    await settle(.65)
    var reply_label:String=node("ReplySeaBottle").text
    await shot("kept")
    if not await desk_click("ReplySeaBottle"):quit(1);return
    verify(not desk.draft().get("sea_source","").is_empty() and desk.editor.text=="","new linked reply")
    var source:String=desk.draft().get("sea_source","")
    verify(desk.state.shelved.get("sea_personal",{}).get("pages",[{}])[0].get("text","")=="For the tide.","keeps independent letter")
    await desk_click("DeskSeaMail")
    verify(node("ResumeSeaReply")==null,"a default address alone isn't a pending letter")
    await desk_click("ToggleSeaArchive")
    await desk_click("KeptLetter11")
    await settle(.46)
    await desk_click("ReplySeaBottle")
    var line:="I saved you the seat across the aisle." if en else "靠过道的座位留给我吧，我带了两只橘子。"
    desk.editor.insert_text_at_caret(line)
    await settle(.5)
    # Quickbar shoreline reads the closed desk file, not the last live buffer.
    if not await click("LeaveWorkshop"):quit(1);return
    await settle(.6)
    host._open_sea_mail()
    await settle(.46)
    await shot("drafts")
    if not await click("ResumeSeaReply"):quit(1);return
    await settle(.48)
    desk=host.modal.desk
    verify(desk.active_letter()==source and desk.editor.text==line and desk.editor.has_focus(),"shore directly resumes the saved reply")
    await desk_click("DeskSeaMail")
    await desk_click("ToggleSeaArchive")
    await settle(.35)
    await shot("album")
    if not await desk_click("ResumeKept11"):quit(1);return
    verify(desk.editor.text==line,"draft tab on the correct letter")
    # Come back through a different door. The word belongs on this same sheet.
    if not await desk_click("DeskSeaMail"):quit(1);return
    await settle(.35)
    if not await desk_click("ToggleSeaArchive"):quit(1);return
    if not await desk_click("KeptLetter11"):quit(1);return
    await settle(.65)
    verify(node("ReplySeaBottle").text!=reply_label,"open letter shows the unfinished reply")
    if not await desk_click("SeaScrap2"):quit(1);return
    await settle(.4)
    verify(desk.active_letter()==source and desk.editor.text==line and desk.leaf().layers.size()==1 and desk.draft().shared_word=="SEA","reply and borrowed word share one sheet")
    var piece:Dictionary=desk.leaf().layers.back()
    var lines:int=desk.editor.get_line_wrap_count(0)+1
    verify(piece.at[1]-piece.dims[1]*.5>desk.editor.position.y+lines*desk.editor.get_line_height(),"borrowing a word keeps the last line readable")
    if node("Deselect")!=null:await desk_click("Deselect")
    await settle(.25)
    await shot("reply")
    await desk_click("CampaignFinish")
    await settle(.35)
    for i in 3:
        if not await desk_click("BottleNext"):quit(1);return
        await settle(.85)
    await shot("glass")
    if not await desk_click("BottleSea"):quit(1);return
    await settle(.6)
    if not await desk_click("ShoreLetters"):quit(1);return
    verify(node("WriteSeaBottle")==null and node("ResumeSeaReply")==null,"reading cannot displace a corked bottle")
    await click("LeaveWorkshop")
    await settle(.2)
    verify(desk.bottle.at_sea and not desk.bottle.released and desk.editor.text==line,"unsent bottle returns intact")
    if not await desk_click("ShorePush"):quit(1);return
    await settle(1.5)
    await shot("drift")
    verify(desk.bottle.released and desk.state.archive.back().work.sea_source==source,"bottle released and linked")
    var book=JSON.parse_string(FileAccess.get_file_as_string(desk.SAVE))
    verify(book.archive.back().work.pages[0].text==line and book.shelved.sea_personal.pages[0].text=="For the tide.","both on disk")
    await settle(3.45)
    if not await desk_click("ShoreLetters"):quit(1);return
    await settle(.35)
    await shot("after-launch")
    verify(node("ResumeSeaReply")==null and node("WriteSeaBottle").text!=first_label,"sent reply disappears and original letter stays")
    if not await desk_click("WriteSeaBottle"):quit(1);return
    verify(not is_instance_valid(desk.bottle) and desk.ui.visible and desk.active_letter()=="sea_personal" and desk.editor.text=="For the tide.","resume own bottle from the water after reply")
    await desk_click("CampaignFinish")
    await settle(.4)
    for phase in 4:
        if not await desk_click("BottleNext"):quit(1);return
        await settle(.85)
    verify(desk.state.archive.size()==2 and desk.state.archive.back().work.sea_source=="","own bottle packed separately")
    await desk_click("DeskSeaMail")
    verify(node("WriteSeaBottle").text==first_label and node("ResumeSeaReply")==null,"neither sent bottle offered again")
    await desk_click("WriteSeaBottle")
    verify(desk.editor.text.is_empty() and desk.active_letter()=="sea_personal","fresh paper after sealing")
    print("SEA LETTERS ",checks," checks ",errors)
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
