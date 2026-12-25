extends SceneTree
const Host=preload("res://scripts/rebuild/final_playable.gd")
const Book=preload("res://scripts/campaign/grandma_notebook.gd")
var flips:=0
var errors:=0
var out:=""
func _initialize():
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
    if out.is_empty() or not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):quit(2);return
    run.call_deferred()
func check(ok:bool,label:String):
    print("CHECK ",ok," ",label)
    if not ok:errors+=1
func snap(label:String):
    await RenderingServer.frame_post_draw
    var im:=root.get_texture().get_image()
    im.resize(800,450,Image.INTERPOLATE_LANCZOS)
    im.save_jpg(out.path_join(label+".jpg"),.94)
func run():
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var h:=Host.new()
    h.allow_display_changes=false
    root.add_child(h)
    h.core.new_game()
    h.campaign.journey.new_journey()
    h.campaign.journey.state.day=5
    h.campaign.journey.state.evidence.notebook="notebook"
    h.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    h._post_office_room(1)
    Book.show_book(h)
    var b=h.modal.get_node("GrandmaNotebookReader")
    b._binding.hide()
    b._finish_opening()
    await create_timer(.4).timeout
    h.sound.cue_played.connect(func(kind:String,_sample:String):
        if kind in ["flip","journal_turn"]:flips+=1)
    await snap("01-open")
    check(b._previous.disabled and b._next.has_focus(),"keyboard reading starts on the next leaf, with the first boundary disabled")
    var page_key:=InputEventKey.new()
    page_key.pressed=true
    page_key.keycode=KEY_PAGEDOWN
    root.push_input(page_key,true)
    check(b._page==1,"Page Down turns one leaf")
    page_key=page_key.duplicate()
    page_key.keycode=KEY_PAGEUP
    root.push_input(page_key,true)
    check(b._page==0,"Page Up returns one leaf")
    await create_timer(.45).timeout
    flips=0
    b._turn(-1)
    check(flips==0 and b._page==0,"no flip or page change at the first leaf")
    var echo:=InputEventKey.new()
    echo.keycode=KEY_RIGHT
    echo.pressed=true
    echo.echo=true
    root.push_input(echo,true)
    check(b._page==0,"holding the key keeps the place")
    var crease:Vector2=b._next.get_global_rect().get_center()
    var tap:=InputEventMouseButton.new()
    tap.position=crease
    tap.button_index=MOUSE_BUTTON_LEFT
    tap.pressed=true
    root.push_input(tap,true)
    var pull:=InputEventMouseMotion.new()
    pull.button_mask=MOUSE_BUTTON_MASK_LEFT
    pull.position=crease-Vector2(54,33)
    root.push_input(pull,true)
    tap=tap.duplicate()
    tap.position=pull.position
    tap.pressed=false
    root.push_input(tap,true)
    check(b._returning and b._page==0 and flips==0,"short diagonal pull returns without changing the bookmark")
    page_key=page_key.duplicate()
    page_key.keycode=KEY_PAGEDOWN
    root.push_input(page_key,true)
    var first_ink=b._sheet.flat.find_child("JournalLeafContent",true,false)
    check(b._page==1 and first_ink.get_meta("entry_id")==Book.entry_at(0).id and flips==1,"interrupting a returning corner still starts on the original page")
    b._turn(-1)
    await create_timer(.45).timeout
    flips=0
    var recording:=AudioEffectRecord.new()
    var bus:=AudioServer.get_bus_index("SolmereFoley")
    var slot:=AudioServer.get_bus_effect_count(bus)
    AudioServer.add_bus_effect(bus,recording)
    recording.set_recording_active(true)
    b._open_page(1)
    check(flips==1,"one paper sound when the sheet starts moving")
    if b._turn_motion:
        b._turn_motion.pause()
        b._turn_motion.custom_step(.13)
    await snap("02-turn")
    var sheet=b._sheet
    check(sheet!=null and sheet.side==1 and sheet.recto!=sheet.verso,"two separate printed faces")
    if sheet:
        var hold:float=sheet.angle
        var upper:Vector2=sheet._offset(sheet._arc(PI*.5,0.),1.)
        var lower:Vector2=sheet._offset(sheet._arc(PI*.5,1.),1.)
        var centre:Vector2=sheet._offset(sheet._arc(PI*.5,.5),.5)
        check(upper.x-lower.x>80. and centre.x>60. and lower.y>300.,"corner leads while a bowed surface stays visible at the spine")
        for t in [.0,.15,.33,.5,.68,.87,1.]:
            var arc:Vector2=sheet._arc(PI*t,.8)
            var length:=0.
            var point:=Vector2.ZERO
            for i in sheet.COLS:
                var next:Vector2=sheet._offset(arc,float(i+1)/sheet.COLS)
                length+=point.distance_to(next)
                point=next
            check(absf(length-sheet.WIDTH)<.5,"material length at "+str(t))
            if "--leaf-frames" in OS.get_cmdline_user_args():
                sheet.bend(t)
                await snap("front-%03d"%roundi(100*t))
        sheet.bend(hold/PI)
    await create_timer(.85).timeout
    recording.set_recording_active(false)
    var audio:=recording.get_recording()
    check(audio!=null and audio.save_to_wav(out.path_join("page-turn.wav"))==OK,"capture the actual paper cue on the foley bus")
    AudioServer.remove_bus_effect(bus,slot)
    b._turn(-1)
    check(b._sheet!=null and b._sheet.side==-1,"the opposite edge lifts on reversal")
    if "--leaf-frames" in OS.get_cmdline_user_args():
        b._turn_motion.pause()
        for t in [.14,.39,.52,.74,.88]:
            b._sheet.bend(t)
            await snap("return-%03d"%roundi(100*t))
    b._turn(1)
    await create_timer(.45).timeout
    await snap("03-rest")
    check(b._page==1 and b._leaf.modulate.a==1.0,"rapid reversal settles on the requested page")
    b._open_page(11)
    await create_timer(.45).timeout
    var before:=flips
    b._turn(1)
    check(flips==before and b._page==11 and b._next.disabled,"no flip at the final leaf")
    b._turn(-1)
    h.preferences.set_value("language","zh" if h.preferences.values.language=="en" else "en")
    check(b._page==10,"a language switch preserves the page")
    h._dismiss_modal(true)
    await create_timer(.45).timeout
    check(not is_instance_valid(h.modal),"closing during a turn returns to the room")
    print("JOURNAL_TURN_ERRORS ",errors)
    if errors:
        quit(1)
    else:
        h._close_window_after_save()
