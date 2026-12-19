extends "res://tests/five_day_playthrough.gd"
## Routed input and real controls; rereading cannot mutate a delivery checkpoint.
func run()->void:
    var args:=OS.get_cmdline_user_args()
    var native:= "--native" in args
    var english:= "--english" in args
    root.unfocusable=not native
    root.title="Dear Somewhere kept letter QA"
    root.size=Vector2i(1280,720)
    if "--qa-small" in OS.get_cmdline_user_args():root.size=Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new();host.allow_display_changes=false;root.add_child(host)
    host.size=Vector2(1600,900)
    var prefix:="user://qa/kept-letter/%s/"%Time.get_ticks_usec()
    host.core.save_path=prefix+"legacy.json"
    host.campaign.journey.path=prefix+"campaign.json"
    host.preferences.path=prefix+"preferences.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    await settle(.4)
    host.core.new_game()
    var journey=host.campaign.journey
    journey.new_journey()
    journey.state.intro_seen=true
    journey.state.events.grandmother.collected=true
    journey.state.events.grandmother.done=true
    journey.state.events.grandmother.step=4
    journey.state.evidence.notebook="外婆的笔记本"
    journey.state.location="community_center"
    journey.save()
    host.core.state.location="community_center"
    host._world("community_center")
    await settle(.4)
    host.campaign.show_mail_records()
    verify(node("KeptGrandmaLetter")==null,"field notes never contain the personal letter")
    host._close()
    host._bag("",false,true)
    verify(node("BagKept_grandmother")==null,"the loft keeps the first letter")
    host._close()
    journey.state.evidence.attic_key="key"
    host.campaign._build_loft();await settle(.3)
    await click("AtticFirstLetter")
    if native:return
    var before:Dictionary=journey.state.duplicate(true)
    var saved:=FileAccess.get_file_as_bytes(journey.path)
    var stage:Node=host.stage
    var view:String=host.view
    verify(node("FirstLetterSeal")!=null and node("KeptLetterFrame")==null,"only the actual tied envelope comes forward")
    await capture("sealed")
    await key(KEY_ESCAPE);await settle(.3)
    verify(not is_instance_valid(host.modal) and host.stage==stage,"Esc puts the envelope on the same attic desk")
    await click("AtticFirstLetter")
    var seal=node("FirstLetterSeal")
    host.preferences.set_value("language","zh" if english else "en")
    verify(node("FirstLetterSeal")==seal and seal.accessibility_name==("解开信绳" if english else "Unwind the envelope cord"),"language switch preserves the very same cord")
    var release:=node("UntieForMe") as Button
    verify(release!=null and release.text==("直接解开" if english else "Untie for me"),"the same button follows a language change")
    host.preferences.set_value("language","en" if english else "zh")
    if "--qa-untie" in args:
        await click("UntieForMe")
    else:
        await unwind_cord(node("FirstLetterSeal"))
    await settle(.6)
    verify(node("UntieForMe")==null,"release tab put away after opening")
    verify(node("FirstLetterSheet")!=null and node("KeptLetterDocument")==null,"unwinding exposes the insert, not immediate text")
    var insert=node("FirstLetterSheet")
    verify(insert.has_focus(),"the displayed insert owns keyboard focus")
    if english:
        await key(KEY_ENTER)
    else:
        var edge:Vector2=insert.get_global_transform()*insert._visible_insert().get_center()
        await slide_on_desk(edge,edge-Vector2(0,180))
    await settle(.6)
    verify(node("FirstLetterSheet")!=null and node("FirstLetterSheet").phase==1,"drawing out the sheet leaves it folded")
    var folded=node("FirstLetterSheet")
    var face:Rect2=folded.get_global_transform()*folded.OPEN
    verify(folded.has_focus(),"the folded sheet owns keyboard focus")
    if english:
        await key(KEY_ENTER)
    else:
        var crease:Vector2=folded.get_global_transform()*folded.FOLDED.get_center()
        await slide_on_desk(crease,crease+Vector2(0,180))
    await settle(.6)
    verify(node("KeptLetterDocument")!=null,"unfolding reveals the original letter")
    var opened:Rect2=node("Leaf_0").get_global_rect()
    verify(face.position.distance_to(opened.position)<1 and face.size.distance_to(opened.size)<1,"the ink and paper land without a scale or position jump")
    var first_text:String=node("KeptLetterDocument").text
    var grip:Vector2=node("Leaf_0").get_global_rect().get_center()
    await slide_on_desk(grip,grip-Vector2(205,5))
    verify(node("KeptLetterDocument").text!=first_text,"moving the top sheet reveals the next original page")
    var current_text:String=node("KeptLetterDocument").text
    var letter:Dictionary=journey.event("grandmother").steps[3]
    await click("TurnDeskPhoto");await settle(.28)
    var print_on_desk=node("BesideLetter")
    var inscription:String=node("DeskPhotoNote").text
    verify(print_on_desk.flipped and node("DeskPhotoNote").is_visible_in_tree(),"the second sheet leaves the print reachable")
    host.preferences.set_value("language","zh" if english else "en")
    verify(node("BesideLetter")==print_on_desk and node("DeskPhotoNote").visible and node("DeskPhotoNote").text!=inscription,"the same turned print stays translated beside the page")
    verify(node("KeptLetterDocument").text==str((letter.pages if english else letter.pages_en)[1]),"second page changes language without resealing or turning back")
    host.preferences.set_value("language","en" if english else "zh")
    verify(node("DeskPhotoNote").visible and node("DeskPhotoNote").text==inscription,"restoring language restores the handwritten note")
    verify(node("KeptLetterDocument").text==current_text,"returning to the original language restores its exact wording")
    await key(KEY_LEFT)
    verify(node("KeptLetterDocument").text==first_text,"Left returns to the first page")
    await capture("reading-front")
    for resolution in [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]:
        root.size=resolution;await settle(.2)
        for index in 2:
            var doc:=node("KeptLetterDocument") as RichTextLabel
            var original:Dictionary=journey.event("grandmother").steps[3]
            var pages:Array=original.get("pages_en",original.pages) if english else original.pages
            verify(doc.text==str(pages[index]),"original page text preserved "+str(resolution)+" page "+str(index))
            verify(doc.get_content_height()<=doc.size.y,"all text fits without scrolling "+str(resolution)+" page "+str(index))
            if index==0:
                await key(KEY_RIGHT)
                await settle(.34)
            elif resolution==Vector2i(1280,720):await capture("reading-back")
        await key(KEY_LEFT)
    await click("KeptLetterClose");await settle(.3)
    verify(not is_instance_valid(host.modal) and host.stage==stage and host.view==view,"close returns to the same scene instance")
    verify(journey.state==before,"rereading leaves campaign progress and selection unchanged")
    verify(FileAccess.get_file_as_bytes(journey.path)==saved,"rereading does not rewrite the campaign save")
    await click("AtticFirstLetter");await settle()
    verify(node("FirstLetterSeal")!=null and node("KeptLetterDocument")==null,"a fresh reread starts with the envelope again")
    await key(KEY_ESCAPE);await settle(.3)
    await capture("returned-to-town")
    print("KEPT_LETTER checks=%d failures=%d"%[checks,errors.size()])
    for failure:String in errors:print(failure)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

func capture(label:String)->void:
    var requested:=false
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):requested=true
    if not requested or DisplayServer.get_name()=="headless":return
    DirAccess.make_dir_recursive_absolute(evidence)
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(evidence+label+".png")
