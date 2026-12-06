extends "res://tests/five_day_playthrough.gd"
## Routed input and real controls; rereading cannot mutate a delivery checkpoint.
func run()->void:
    var args:=OS.get_cmdline_user_args()
    var native:= "--native" in args
    var english:= "--english" in args
    root.unfocusable=not native
    root.title="Dear Somewhere kept letter QA"
    root.size=Vector2i(1280,720)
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
    await click("KeptGrandmaLetter")
    if native:return
    var before:Dictionary=journey.state.duplicate(true)
    var saved:=FileAccess.get_file_as_bytes(journey.path)
    var stage:Node=host.stage
    var view:String=host.view
    verify(node("FirstLetterSeal")!=null and node("KeptLetterDocument")==null,"rereading begins with a sealed envelope, not its text")
    verify(node("PostalCounter")==null and node("CampaignPaper")==null,"no postal workbench is mounted over the current town")
    verify(host.core.state.location=="community_center" and stage==host.stage,"the current world scene stays mounted")
    await capture("sealed")
    await key(KEY_ESCAPE);await settle(.3)
    verify(node("MailRecords")!=null and node("KeptGrandmaLetter").has_focus(),"Esc returns the envelope to its place in the mail records")
    host._bag("grandmother",false,true);await settle()
    var kept_index:=-1
    for i in host._bag_entries.size():
        if host._bag_entries[i].get("kind","")=="kept_letter":kept_index=i
    verify(kept_index>=0,"the owned letter has a direct mailbag entry")
    if kept_index<0:quit(1);return
    host._bag_select_entry(kept_index,false)
    await click_at(host._bag_slots[host._bag_selected_index].get_global_rect().get_center())
    verify(node("FirstLetterSeal")!=null,"mailbag opens the same envelope viewer")
    var seal=node("FirstLetterSeal")
    host.preferences.set_value("language","zh" if english else "en")
    verify(node("FirstLetterSeal")==seal and seal.accessibility_name==("解开信绳" if english else "Unwind the envelope cord"),"language switch preserves the very same cord")
    host.preferences.set_value("language","en" if english else "zh")
    await unwind_cord(node("FirstLetterSeal"));await settle(.6)
    verify(node("FirstLetterSheet")!=null and node("KeptLetterDocument")==null,"unwinding exposes the insert, not immediate text")
    node("FirstLetterSheet").grab_focus();await key(KEY_ENTER);await settle(.6)
    verify(node("FirstLetterSheet")!=null and node("FirstLetterSheet").phase==1,"drawing out the sheet leaves it folded")
    node("FirstLetterSheet").grab_focus();await key(KEY_ENTER);await settle(.6)
    verify(node("KeptLetterDocument")!=null,"unfolding reveals the original letter")
    var first_text:String=node("KeptLetterDocument").text
    await key(KEY_RIGHT)
    verify(node("KeptLetterDocument").text!=first_text,"Right turns the page before GUI focus navigation")
    var current_text:String=node("KeptLetterDocument").text
    var letter:Dictionary=journey.event("grandmother").steps[3]
    host.preferences.set_value("language","zh" if english else "en")
    verify(node("KeptLetterDocument").text==str((letter.pages if english else letter.pages_en)[1]),"second page changes language without resealing or turning back")
    host.preferences.set_value("language","en" if english else "zh")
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
            if index==0:await click("KeptLetterNext")
            elif resolution==Vector2i(1280,720):await capture("reading-back")
        await click("KeptLetterPrevious")
    await click("KeptLetterClose");await settle(.3)
    verify(not is_instance_valid(host.modal) and host.stage==stage and host.view==view,"close returns to the same scene instance")
    verify(journey.state==before,"rereading leaves campaign progress and selection unchanged")
    verify(FileAccess.get_file_as_bytes(journey.path)==saved,"rereading does not rewrite the campaign save")
    host.campaign._reread_grandma();await settle()
    verify(node("FirstLetterSeal")!=null and node("KeptLetterDocument")==null,"a fresh reread starts with the envelope again")
    await key(KEY_ESCAPE);await settle(.3)
    await capture("returned-to-town")
    print("KEPT_LETTER checks=%d failures=%d"%[checks,errors.size()])
    for failure:String in errors:print(failure)
    host.sound.shutdown()
    quit(0 if errors.is_empty() else 1)

func capture(label:String)->void:
    var requested:=false
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):requested=true
    if not requested or DisplayServer.get_name()=="headless":return
    DirAccess.make_dir_recursive_absolute(evidence)
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(evidence+label+".png")
