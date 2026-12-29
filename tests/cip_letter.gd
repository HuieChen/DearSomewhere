extends "res://tests/choice_branches.gd"

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    english="--english" in OS.get_cmdline_user_args()
    en_locale="en" if english else "zh"
    root.size=Vector2i(1280,720) if english else Vector2i(1920,1080)
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/cip/world.json"
    host.preferences.path="user://qa/cip/preferences.json"
    host.preferences.values.language=en_locale
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path="user://qa/cip/campaign.json"
    await start_route("old_quarrel",2,4)
    await decide("edit","quarrel_route")
    await approach_step()
    await settle(.5)
    if verify(node("Sentence_0")!=null,"opening sheet"):
        await shot("ink-"+en_locale)
        await click("Sentence_0")
        verify(0 in host.modal.answer.strikes,"edit by tap")
        await click("InkNext")
        await shot("next-"+en_locale)
        await key(KEY_ESCAPE)
        await settle(.45)
        verify(journey.load_journey(),"restore edit")
        await approach_step()
        verify(0 in host.modal.answer.strikes and host.modal.answer.get("ink_anchor",0)>0,"marks and bookmark")
        await click("InkUndo")
        verify(host.modal.answer.strikes.is_empty(),"undo after reload")
        var step:Dictionary=journey.current_step()
        var mask:=[]
        for i in step.tone.size():
            if step.tone[i]=="anger":mask.append(i)
        verify(journey.quarrel_reply(step,[])=="whole","no deletion")
        verify(journey.quarrel_reply(step,[0])=="mixed","partial")
        verify(journey.quarrel_reply(step,mask)=="warm","warmth")
        verify(host.modal._revise_ink(range(step.tone.size())),"blank")
        await click("CampaignFinish")
        verify(host.modal.reviewing_ink and journey.token()=="old_quarrel:5","blank stays reversible")
        await shot("blank-"+en_locale)
        await click("InkUndo")
        verify(host.modal._revise_ink(mask),"edit")
        await click("InkPreview")
        await click("CampaignFinish")
        await settle(.5)
        verify(journey.load_journey() and journey.state.flags.get("quarrel_reply")=="warm","commit")
        if journey.token()=="old_quarrel:6":
            await approach_step()
            await operate(journey,journey.current_step(),journey.token(),en_locale,"edit")
            await settle(.7)
            if journey.token()=="old_quarrel:7":await follow("handoff-"+en_locale,"什么时候","When did")
            verify(journey.state.events.old_quarrel.done,"handed to Xanni")
    host._close()
    var intro:=preload("res://scripts/ui/opening_cinematic.gd").new()
    intro.locale=en_locale
    host.add_child(intro)
    intro.size=Vector2(1600,900)
    intro.modulate.a=1
    intro._backdrop.show()
    intro.z_index=220
    intro._closing_title=true
    intro._skip_button.show()
    intro._write_anne()
    await settle(1.6)
    verify(intro._anne_ink.visible_characters>0,"ink starts without input")
    await shot("nib-"+en_locale)
    await key(KEY_SPACE)
    var frozen:=intro._anne_ink.visible_characters
    await settle(.4)
    verify(intro._anne_ink.visible_characters==frozen,"hold to read")
    await key(KEY_SPACE)
    await slide_on_desk(Vector2(410,329),Vector2(969,339))
    verify(intro._anne_ink.visible_characters>frozen+7 and intro._anne_ink.visible_characters<intro._anne_ink.text.length(),"hand moves ink without skipping")
    await key(KEY_ENTER)
    await settle(.35)
    print("INK ",intro._anne_ink.visible_characters," / ",intro._anne_ink.text.length()," ",intro._anne_ink.get_line_count()," ",intro._anne_ink.get_line_height()," ",intro._anne_ink.size)
    verify(intro._anne_ink.visible_characters==intro._anne_ink.text.length(),"reveal full letter")
    await shot("anne-"+en_locale)
    var ink:Label=intro._anne_ink
    verify(ink.get_visible_line_count()>=ink.get_line_count(),"Anne full text fits")
    intro._request_skip()
    await settle(.2)
    print("CIP LETTER ",checks," checks ",errors)
    await retire_fixture()
    quit(0 if errors.is_empty() else 1)
