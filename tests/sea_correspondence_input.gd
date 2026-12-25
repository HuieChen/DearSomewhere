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

func run()->void:
    if not OS.get_user_data_dir().contains("workshop-qa"):quit(2);return
    verify_arrivals()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new();host.allow_display_changes=false;root.add_child(host)
    var j=host.campaign.journey
    j.path="user://qa/bottle.json"
    var en:bool="--english" in OS.get_cmdline_user_args()
    host.preferences.values.language="en" if en else "zh"
    verify(j.new_journey(),"isolated campaign")
    j.state.intro_seen=true
    j.state.day=5
    host._post_office_room(0)
    await settle(.85)
    host._open_sea_mail()
    await settle(.55)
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
    await shot("kept")
    if not await desk_click("ReplySeaBottle"):quit(1);return
    verify(not desk.draft().get("sea_source","").is_empty() and desk.editor.text=="","new linked reply")
    var source:String=desk.draft().get("sea_source","")
    verify(desk.state.shelved.get("sea_personal",{}).get("pages",[{}])[0].get("text","")=="For the tide.","keeps independent letter")
    var line:="I saved you the seat across the aisle." if en else "靠过道的座位留给我吧，我带了两只橘子。"
    desk.editor.insert_text_at_caret(line)
    await settle(.5)
    # Come back through a different door. The word belongs on this same sheet.
    if not await desk_click("DeskSeaMail"):quit(1);return
    await settle(.35)
    if not await desk_click("ToggleSeaArchive"):quit(1);return
    if not await desk_click("KeptLetter11"):quit(1);return
    await settle(.65)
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
    if not await desk_click("ShorePush"):quit(1);return
    await settle(1.5)
    await shot("drift")
    verify(desk.bottle.released and desk.state.archive.back().work.sea_source==source,"bottle released and linked")
    var book=JSON.parse_string(FileAccess.get_file_as_string(desk.SAVE))
    verify(book.archive.back().work.pages[0].text==line and book.shelved.sea_personal.pages[0].text=="For the tide.","both on disk")
    await settle(3.45)
    if not await desk_click("ShoreDone"):quit(1);return
    await settle(.35)
    if not await desk_click("DeskSeaMail"):quit(1);return
    if not await desk_click("WriteSeaBottle"):quit(1);return
    verify(desk.active_letter()=="sea_personal" and desk.editor.text=="For the tide.","resume own bottle after reply")
    await desk_click("CampaignFinish")
    await settle(.4)
    for phase in 4:
        if not await desk_click("BottleNext"):quit(1);return
        await settle(.85)
    verify(desk.state.archive.size()==2 and desk.state.archive.back().work.sea_source=="","own bottle packed separately")
    await desk_click("DeskSeaMail")
    await desk_click("WriteSeaBottle")
    verify(desk.editor.text.is_empty() and desk.active_letter()=="sea_personal","fresh paper after sealing")
    print("SEA LETTERS ",checks," checks ",errors)
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
