extends "res://tests/mail_handoff_input.gd"
## Check the physical tag in both rooms, including the morning before the first delivery.
const CounterDesk = preload("res://scripts/sharing/desk.gd")

func run() -> void:
    if "letter-office-qa" not in OS.get_user_data_dir() or AudioServer.get_driver_name()!="Dummy" or not evidence.is_absolute_path():
        quit(2)
        return
    root.unfocusable = true
    root.mode = Window.MODE_WINDOWED
    root.content_scale_size = Vector2i(1600,900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    host.core.save_path = "user://qa/handoff/world.json"
    host.preferences.path = "user://qa/handoff/options.json"
    host.core.new_game()
    var j = host.campaign.journey
    j.path = slot
    verify(j.new_journey(),"isolated new game")
    j.state.intro_seen = true
    fresh = j.state.duplicate(true)
    for language in ["zh","en"]:
        host.preferences.values.language=language
        await _room("mayor",1,true)
        var before:Dictionary=j.state.duplicate(true)
        var captions:Array=["分享周告示","分享周托盘","寄件底单","下次寄送"] if language=="zh" else ["Sharing notice","Sharing tray","Postal receipt","Next post"]
        for width in [960,1280]:
            root.size=Vector2i(width,width*9/16)
            for side in 2:
                if host.post_office_room_index!=side:
                    if not await click("ToWorkroom" if side==1 else "ToCounter"):return
                    await settle(.55)
                verify(host.post_office_room_index==side,"real room behind tray")
                for i in 4:
                    # Only vary the read-only view state. No ledger fixture is saved.
                    j.state=before.duplicate(true)
                    j.state.events.mayor.done=i>0
                    if i==2:j.state.sharing_week.ledger["1"]={}
                    if i==3:
                        j.state.day=5
                        j.state.briefings["5"]=true
                    CounterDesk.mount(host.campaign,side)
                    await process_frame
                    await RenderingServer.frame_post_draw
                    var tab:=host.stage.get_node_or_null("SharingTray") as Button
                    if not verify(tab!=null,"tray mounted"):continue
                    var stock:=tab.get_child(1) as Control
                    var tag:=stock.get_child(1) as Label
                    var rect:=tag.get_global_rect()
                    var paper:=stock.get_global_rect()
                    var ink:=tag.get_theme_font("font").get_string_size(tag.text,HORIZONTAL_ALIGNMENT_LEFT,-1,tag.get_theme_font_size("font_size"))
                    var name:="%s-%s-%s-%s"%[language,width,side,i]
                    print(name," ",tag.text," ink ",ink," label ",rect," paper ",paper)
                    verify(tag.text==captions[i] and tag.text==tab.accessibility_name,name+" caption")
                    verify(paper.encloses(rect) and rect.get_center().distance_to(paper.get_center())<1.0,name+" on tag")
                    verify(ink.x<=rect.size.x and ink.y<=rect.size.y and tag.get_line_count()==1,name+" full line")
                    verify(tab.get_global_rect().encloses(paper) and tag.mouse_filter==Control.MOUSE_FILTER_IGNORE,name+" same target")
                    if side==1:
                        for target in ["WindowWritingChair","OpenPostalDesk","WindowWritingDesk","LetterOfficeSign","DeskMayaLetter","ParcelJob"]:
                            var control:=node(target) as Control
                            if is_instance_valid(control) and control.is_visible_in_tree():
                                verify(not tab.get_global_rect().intersects(control.get_global_rect()),name+" clear of "+target)
                        verify(not tab.get_global_rect().intersects(Rect2(644,693,198,113)) and not tab.get_global_rect().intersects(Rect2(1074,754,130,57)),name+" clear of both parcels")
                    if (side==0 and i==0) or (side==1 and i==2):
                        await shot(name)
        j.state=before
    print("COUNTER_TAG ",checks," errors ",errors)
    await retire_fixture()
    quit(0 if errors.is_empty() else 1)
