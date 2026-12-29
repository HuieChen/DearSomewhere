extends "res://tests/choice_branches.gd"
const Notes=preload("res://scripts/campaign/letter_clues.gd")

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(1280,720) if "--english" in OS.get_cmdline_user_args() else Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    english="--english" in OS.get_cmdline_user_args()
    en_locale="en" if english else "zh"
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/cip/clue-world.json"
    host.preferences.path="user://qa/cip/clue-prefs.json"
    host.preferences.values.language=en_locale
    journey=host.campaign.journey
    journey.path="user://qa/cip/clue-journey.json"
    host.core.new_game()
    journey.new_journey()
    for token:String in Notes.LEAVES:
        var id:=token.get_slice(":",0)
        var index:=int(token.get_slice(":",1))
        var event:Dictionary=journey.event(id)
        verify(event.steps.size()>index,"step exists "+token)
        var row:Array=Notes.LEAVES[token]
        verify(row.size()==4 and row.all(func(pair:Array):return pair.size()==2 and pair[0]!="" and pair[1]!=""),"four bilingual clues")
        for language in ["zh","en"]:
            for n in 6:
                var line:=Notes.line(row,n,language=="en")
                verify(host.campaign.TaskSlip._row_text(line+"  ›",language).size()<=2,"bounded spread "+token+" "+line)
        if token not in ["theo:2","radio:2","dog_gift:2","future_self:1","mayor:4"]:continue
        await start_route(id,index,int(event.day))
        await wait_ready()
        var before:Dictionary=journey.state.duplicate(true)
        host.campaign.TaskSlip.open(host.campaign)
        await settle(.32)
        for level in [0,1,2,3,5,4]:
            for page in 4:
                if node("NextEvidence")!=null:break
                if node("NextTaskPage")==null or node("NextTaskPage").disabled:break
                await click("NextTaskPage")
            if not verify(node("NextEvidence")!=null,"can ask "+token+" "+str(level)):break
            verify(host.modal.get_meta("clue_level",0)==level,"next clue or explanation confirmation")
            if token=="theo:2" and level in [1,5,4]:await shot("clue-"+str(level)+"-"+en_locale)
            await click("NextEvidence")
            await settle(.12)
        verify(journey.state==before,"no stamp, witness or delivery from help "+token)
        await key(KEY_ESCAPE)
        await settle(.32)
        if not errors.is_empty():break
    print("CIP EVIDENCE ",checks," ",errors)
    await retire_fixture()
    quit(int(not errors.is_empty()))
