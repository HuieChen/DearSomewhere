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
    for id: String in ["food_application","visible","solmere","last_letter","war_letter","old_quarrel"]:
        var item: Dictionary = j.event(id)
        var index := 0
        for i in item.steps.size():
            if item.steps[i].has("pull_sheet"):index=i;break
        j.state.day=item.day
        j.state.intro_seen=true
        j.state.briefings={str(item.day):true}
        j.state.selected=id
        j.state.events[id].done=false
        for required:String in item.get("after",[]):
            j.state.events[required].done=true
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
        if id in ["visible","last_letter","war_letter"]:
            var permission:=node("SenderInstruction") as Label
            verify(permission!=null and permission.is_visible_in_tree() and not permission.text.is_empty(),"sender or recipient is visible before lifting the flap: "+id)
        if id=="war_letter":
            var instruction:=node("SenderInstruction") as Label
            if not verify(instruction!=null and "Mossner" in instruction.text and node("ObjectTabW")==null,"the original paper has a handwritten instruction"):quit(1);return
            verify(pull.bounds.encloses(instruction.get_rect()) and not instruction.get_rect().has_point(pull.grip()),"the slip stays below the wax")
            await shot("irene-on-the-envelope")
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
            var pocket:Vector2=pull.get_global_transform()*(pull.bounds.position+pull.bounds.size*Vector2(.5,.85))
            await click_at(pocket)
            await slide_on_desk(pocket,pocket-Vector2(0,122))
            if not verify(node("DrawOutLetter")==pull and not j.work(id).get("answer",{}).get("extracted",false),"tapping or dragging the fixed pocket leaves the insert inside"):break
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
                else:
                    verify(words.get_content_height()<=words.size.y+2,"thanks text stays on the larger paper")
                    await shot("04-thanks")
            await inspect_detail()
            verify(not node("CampaignFinish").disabled,"observed the opened insert")
        await key(KEY_ESCAPE)
        await wait_ready()
    for id: String in ["offer","mayor","blank","rae","cat_letter"]:
        var item: Dictionary=j.event(id)
        j.state.day=item.day
        j.state.briefings={str(item.day):true}
        j.state.selected=id
        j.state.events[id].done=false
        for required:String in item.get("after",[]):
            j.state.events[required].done=true
        j.state.events[id].step=0
        j.state.events[id].collected=true
        await travel("post_office")
        host.campaign.open_current()
        await settle(.22)
        var exterior := node("LoupeDock")!=null or node("SealedAddressWork")!=null
        verify(exterior and node("DrawOutLetter")==null,"exterior only for "+id)
        await key(KEY_ESCAPE)
        await wait_ready()
    await check_kept_letters()
    print("AUTHORISED_ENVELOPE checks=",checks," errors=",errors)
    host.sound.shutdown()
    quit(0 if errors.is_empty() else 1)

func check_kept_letters()->void:
    var journey = host.campaign.journey
    journey.state.day=5
    journey.state.events.grandmother.done=true
    journey.state.events.last_letter.done=true
    journey.state.evidence.notebook="kept"
    journey.state.evidence.attic_key="kept"
    journey.state.flags.last_letter_place="bag"
    journey.state.selected="cat_letter"
    journey.remember("cat_letter","answer",{"seen":[0],"page":0})
    host.campaign._build_loft()
    await settle(.3)
    var before:Dictionary=journey.state.duplicate(true)
    if not await click("AtticFirstLetter"):return
    var cord=node("FirstLetterSeal")
    if not verify(cord!=null and node("KeptLetterDocument")==null,"attic starts with Grandma's own tied envelope"):return
    verify(node("PostalCounter")==null,"kept mail stays in the current scene")
    await unwind_cord(cord)
    await settle(.6)
    for i in 2:
        var sheet=node("FirstLetterSheet")
        if not verify(is_instance_valid(sheet),"kept first letter handling "+str(i)):return
        sheet.grab_focus()
        await key(KEY_ENTER)
        await settle(.55)
    if not verify(node("KeptLetterDocument")!=null,"open Grandma's kept letter"):return
    await shot("05-first-letter-from-attic")
    await key(KEY_RIGHT)
    verify(node("KeptLetterDocument")!=null and node("KeptLetterObject").get("page")==1,"turn the kept first letter over")
    await key(KEY_ESCAPE)
    await wait_ready()
    verify(journey.state==before,"rereading and turning the sheet leave the current journey untouched")
    await key(KEY_B)
    await settle(.35)
    if not await take_from_bag("BagKept_last_letter"):return
    if not await read_kept_last():return
    verify(journey.state==before,"the last letter in the bag does not change the active job")
    if not verify(node("CampaignSatchel")!=null and node("BagKept_last_letter")!=null,"closing the kept letter returns to the original bag"):return
    await key(KEY_ESCAPE)
    await wait_ready()
    journey.state.flags.last_letter_place="attic"
    await key(KEY_B)
    await settle(.35)
    verify(node("CampaignSatchel")!=null and node("BagKept_last_letter")==null,"the attic copy is absent from the mailbag")
    await key(KEY_ESCAPE)
    await wait_ready()
    await click("LoftDownstairs")
    await wait_ready()
    host.campaign.open_attic()
    await wait_ready()
    before=journey.state.duplicate(true)
    await shot("06-attic-letter")
    if not await click("AtticKeptLetter"):return
    if not await read_kept_last():return
    verify(journey.state==before and host.view=="postal_loft","reading upstairs returns to the same room and job")

func read_kept_last()->bool:
    var pull=node("DrawOutLetter")
    if not verify(pull!=null and not pull.opened,"last letter begins closed in its chosen place"):return false
    await click_at(pull.get_global_transform()*pull.grip())
    await settle(.32)
    await click_at(pull.get_global_transform()*pull.grip())
    await settle(.38)
    var document=node("KeptLetterDocument") as RichTextLabel
    if not verify(document!=null,"read the actual last letter"):return false
    verify(document.get_content_height()<=document.size.y+2,"last letter fits the original paper")
    await key(KEY_RIGHT)
    await key(KEY_RIGHT)
    await shot("04-kept-last-letter")
    await key(KEY_ESCAPE)
    await wait_ready()
    return true

func take_from_bag(id:String)->bool:
    var slot:=node(id)
    if not verify(slot!=null,"letter in the bag: "+id):return false
    var pocket:=node("BagItemScroll") as ScrollContainer
    slot.grab_focus()
    pocket.ensure_control_visible(slot)
    await settle(.22)
    return await click(id)
