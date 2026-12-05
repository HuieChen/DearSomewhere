extends "res://tests/five_day_playthrough.gd"
## Normal counter, bag, cancellation and permission routes with isolated saves.

func run()->void:
    var en := "--qa-language=en" in OS.get_cmdline_user_args()
    root.size = Vector2i(1600,900) if en else Vector2i(1280,720)
    root.content_scale_size = Vector2i(1600,900)
    DirAccess.make_dir_recursive_absolute(evidence)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    host.preferences.path = "user://qa/open-mail/options.json"
    host.preferences.set_value("language","en" if en else "zh")
    host.core.save_path = "user://qa/open-mail/exploration.json"
    host.core.new_game()
    var j = host.campaign.journey
    j.path = "user://qa/open-mail/journey.json"
    j.new_journey()
    host._post_office_room(0)
    for id: String in ["food_application","future_self","visible","solmere","last_letter","war_letter","cat_letter","old_quarrel"]:
        var item: Dictionary = j.event(id)
        var index := 0
        for i in item.steps.size():
            if item.steps[i].has("pull_sheet"):index=i;break
        j.state.day=item.day
        j.state.intro_seen=true
        j.state.briefings={str(item.day):true}
        j.state.selected=id
        j.state.events[id].collected=true
        j.state.events[id].step=index
        var step: Dictionary=item.steps[index]
        if step.has("when"):
            j.state.events[id].choices["2"]={"choice":step.when.value}
            j.state.flags[step.when.key]=step.when.value
        if not await travel(step.place):break
        host.campaign.open_current()
        await settle(.35)
        var pull = node("DrawOutLetter")
        if not verify(pull!=null,"actual sealed envelope for "+id):break
        verify(not pull.opened and not pull.sheet.visible,"sheet starts inside "+id)
        if id=="food_application":
            await shot("01-sealed")
            var grip:Vector2=pull.get_global_transform()*pull.grip()
            await slide_on_desk(grip,grip-Vector2(0,24))
            await settle(.3)
            verify(not pull.opened and not j.work(id).get("answer",{}).get("flap_open",false),"short drag leaves the seal at rest")
            await click_at(grip)
            await settle(.35)
            verify(pull.opened and pull.sheet.visible,"clicking the wax lifts the actual flap")
            await shot("02-open-flap")
            await key(KEY_ESCAPE)
            await wait_ready()
            await key(KEY_B)
            await settle(.35)
            if not await click("BagLettersTab"):break
            await settle(.4)
            pull=node("DrawOutLetter")
            if not verify(pull!=null and pull.opened,"bag resumes with the folded-back flap"):break
            await click_at(pull.get_global_transform()*pull.grip())
        elif id=="last_letter":
            pull.grab_focus()
            await key(KEY_ENTER)
            await settle(.35)
            verify(pull.opened,"keyboard lifts last letter's seal")
            await key(KEY_ENTER)
        else:
            var grip:Vector2=pull.get_global_transform()*pull.grip()
            await slide_on_desk(grip,grip-Vector2(0,126))
        await settle(.4)
        verify(node("DrawOutLetter")==null and j.work(id).get("answer",{}).get("extracted",false),"extracts "+id)
        if id in ["food_application","solmere"]:
            var words=node("DocumentInk") as RichTextLabel
            if verify(words!=null and words.visible and node("Authored_thanks_sheet")!=null,"supplied inside sheet visible "+id):
                if id=="food_application":
                    verify(("bread crusts" if en else "面包边若干") in words.text,"food request includes the original items")
                    verify(("asked ahead" if en else "它们提前申请了") in words.text,"scribe's note is on the sheet")
                    verify(words.get_content_height()<=words.size.y+2,"body fits in "+str(root.size))
                    await shot("03-open-request")
            await inspect_detail()
            verify(not node("CampaignFinish").disabled,"observed the opened insert")
        await key(KEY_ESCAPE)
        await wait_ready()
    for id: String in ["offer","mayor","blank","rae","cat_letter"]:
        var item: Dictionary=j.event(id)
        j.state.day=item.day
        j.state.selected=id
        j.state.events[id].step=0
        j.state.events[id].collected=true
        await travel("post_office")
        host.campaign.open_current()
        await settle(.22)
        verify(node("LoupeDock")!=null and node("DrawOutLetter")==null,"exterior only for "+id)
        await key(KEY_ESCAPE)
        await wait_ready()
    print("AUTHORISED_ENVELOPE checks=",checks," errors=",errors)
    host.sound.shutdown()
    quit(0 if errors.is_empty() else 1)
