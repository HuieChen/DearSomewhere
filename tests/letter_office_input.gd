extends "res://tests/outgoing_mail_input.gd"

# Focused, isolated day fixtures. The continuous journey uses this same
# chair after Star South's choice in tests/five_day_playthrough.gd.
const Light=preload("res://scripts/rebuild/room_light.gd")
var en:=false

func run()->void:
    if not OS.get_user_data_dir().contains("letter-office-qa"):
        quit(2)
        return
    root.unfocusable=true
    en="--english" in OS.get_cmdline_user_args()
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.content_scale_size=Vector2i(1600,900)
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if en else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    journey=host.campaign.journey
    journey.path="user://qa/office.json"
    verify(journey.new_journey(),"new journey")
    journey.state.intro_seen=true
    fresh=journey.state.duplicate(true)
    await office()
    if errors.is_empty():await reply()
    if errors.is_empty():await lamp()
    if is_instance_valid(host.modal):host._close()
    host.sound.shutdown()
    await settle(.5)
    host.queue_free()
    await process_frame
    await process_frame
    print("LETTER_OFFICE_RESULT ",checks," failures=",errors.size())
    quit(int(not errors.is_empty()))

func desk_click(id:String)->bool:
    var control:=node(id)
    if not verify(control!=null and control.is_visible_in_tree(),id+" on the desk"):return false
    await click_at(control.get_global_rect().get_center()*(1600.0/1440.0))
    await settle(.26)
    return true

func office()->void:
    var title:="Letter Office" if en else "书信事务所"
    for day in range(1,6):
        journey.state.day=day
        var before:String=journey.token()
        host._post_office_room(0)
        await wait_ready()
        if not verify(node("LetterOfficeSign")!=null and not node("LetterOfficeSign").is_visible_in_tree(),"no floating tag over the counter"):return
        if not await click("ToWorkroom"):return
        await settle(.36)
        var sign:=node("LetterOfficeSign") as Button
        if not verify(sign.is_visible_in_tree() and sign.text==title,"chair tag day "+str(day)):return
        for id:String in ["WindowWritingChair","WindowWritingDesk"]:
            verify(title in node(id).accessibility_name and not sign.get_global_rect().intersects(node(id).get_global_rect()),"chair and desk clear of tag")
        if day==1:
            await shot("right-room")
            var other:="zh" if en else "en"
            host.preferences.values.language=other
            host._apply_preference("language",other)
            await settle()
            if not verify(node("LetterOfficeSign").text!=title,"tag responds to language change"):return
            host.preferences.values.language="en" if en else "zh"
            host._apply_preference("language",host.preferences.values.language)
            await settle()
        if not await click(["WindowWritingChair","LetterOfficeSign","WindowWritingDesk","WindowWritingChair","LetterOfficeSign"][day-1]):return
        await settle(.5)
        if not verify(root.find_child("WritingWorkbench",true,false)!=null and node("DeskPen")!=null,"seated editor day "+str(day)):return
        if day in [1,5]:
            var desk=host.modal.desk
            verify(node("ResidentLetters").text==("Help write" if en else "代写委托"),"specific request label")
            var before_draft:String=JSON.stringify(desk.draft())
            if day==1:await shot("write-or-help")
            if not await desk_click("ResidentLetters"):return
            if day==1:await shot("request")
            if not await desk_click("TakeLetter"):return
            if not verify(desk.is_story_job() and is_instance_valid(desk.composer),"accept a commission from the same desk"):return
            if day==1:await shot("commission")
            if not await desk_click("PersonalLetter"):return
            verify(not desk.is_story_job() and JSON.stringify(desk.draft())==before_draft,"personal letter intact")
        await click("LeaveWorkshop")
        await settle(.3)
        if not verify(host.modal==null and host.post_office_room_index==1 and journey.token()==before,"no story skips at the chair day "+str(day)):return

func reply()->void:
    select_case("returned_mayor",3,false)
    var choice:Dictionary=journey.event("returned_mayor").steps[2].options[int(en)]
    journey.state.flags.mayor_reply=choice.id
    host._post_office_room(0)
    await wait_ready()
    verify(host.campaign.task_room()==1,"task points to right room")
    await shot("reply-at-counter")
    if not await click("OpenTasks"):return
    if not await click("TasksToRoom"):return
    await settle(.4)
    if not verify(host.modal==null and host.post_office_room_index==1 and journey.token()=="returned_mayor:3","the task opens the right room without writing"):return
    await shot("reply-at-chair")
    if not await click("OpenTasks"):return
    if not await click("TasksToSeat"):return
    if not verify(node("LetterOfficeTable")!=null,"the task's seat opens the actual sheet"):return
    await settle(.95)
    if not await click("CampaignClose"):return
    if not await click("ToCounter"):return
    await settle(.4)
    await key(KEY_E)
    await settle(.4)
    if not verify(host.post_office_room_index==1 and node("LetterOfficeTable")!=null,"E takes Anne to the chair"):return
    verify(node("PublicLetterSignoff").text==choice.get("label_en" if en else "label"),"retain Star South's actual choice")
    await shot("reply-ink")
    await settle(.9)
    await shot("reply-ready")
    if not await click("OtherLetters"):return
    await settle(.4)
    if not verify(root.find_child("WritingWorkbench",true,false)!=null and journey.token()=="returned_mayor:3","pending reply leaves personal and resident writing available"):return
    await click("LeaveWorkshop")
    await settle(.35)
    if not await click("LetterOfficeSign"):return
    await settle(.4)
    if not verify(node("SequenceAction")!=null,"return to the approved sheet"):return
    await click("SequenceAction")
    await click("SequenceTarget")
    await settle(.7)
    await click("CampaignClose")
    await settle(.45)
    if not verify(journey.load_journey() and journey.token()=="returned_mayor:3","reload before sealing"):return
    if not await click("WindowWritingDesk"):return
    await settle(.4)
    verify(host.modal.answer.get("actions",[]).size()==1 and node("ReplyQuill")==null,"inserted reply does not start over")
    await key(KEY_ESCAPE)
    await settle(.4)
    await replay("returned_mayor",3)

func lamp()->void:
    if DisplayServer.get_name()=="headless":return
    host.core.state.minute=720
    host._shop_room("bookstore")
    await settle(.65)
    await shot("bookshop")
    var painted:=node("AuthoredShopInterior") as TextureRect
    var crop:=SubViewport.new()
    crop.size=Vector2i(802,234)
    crop.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    root.add_child(crop)
    var fixture:=TextureRect.new()
    fixture.texture=painted.texture
    fixture.position=Vector2(-967,-85)
    fixture.size=Vector2(2560,1440)
    crop.add_child(fixture)
    var daylight:=Color.BLACK
    for frame:String in ["original","noon","night"]:
        if frame=="noon":fixture.material=painted.material
        if frame=="night":Light.set_minute(painted,1200,false)
        await process_frame
        await RenderingServer.frame_post_draw
        var image:=crop.get_texture().get_image()
        verify(image.save_png(evidence+"lamp-"+frame+".png")==OK,"native pendant render "+frame)
        var centre:=image.get_pixel(316,150)
        print("PENDANT ",frame," ",centre)
        if frame=="original":daylight=centre
        elif frame=="noon":verify(centre==daylight and centre.g>.9,"daylight keeps the artist's glass")
        else:verify(centre!=daylight and centre.r>centre.b,"lamp still warms up at night")
    crop.queue_free()
