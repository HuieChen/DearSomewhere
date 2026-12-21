extends "res://tests/five_day_playthrough.gd"

const Photos=preload("res://scripts/campaign/grandma_photos.gd")

func run()->void:
    var english:bool="--qa-language=en" in OS.get_cmdline_user_args()
    root.size=Vector2i(1600,900) if english else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    host.core.save_path="user://qa/object-art/legacy.json"
    host.core.new_game()
    var journey=host.campaign.journey
    journey.path="user://qa/object-art/mail.json"
    journey.new_journey()
    var story:Dictionary=journey.event("recipe")
    journey.state.day=story.day
    journey.state.briefings={str(int(story.day)):true}
    journey.state.intro_seen=true
    journey.state.selected="recipe"
    journey.state.events.recipe.step=3
    journey.state.events.recipe.collected=true
    host.core.state.day=story.day
    for earlier:Dictionary in journey.catalog.events:
        if earlier.id=="recipe":break
        journey.state.events[earlier.id].done=true
        journey.state.events[earlier.id].step=earlier.steps.size()
    journey.state.minute=journey.progress_minute()
    host.core.state.minute=journey.state.minute
    journey.state.evidence.attic_key="阁楼钥匙"
    host._post_office_room(0)
    verify(not journey.state.evidence.has("ingredients"),"there is no separate shopping errand")
    if await bag_object("campaign:attic_key"):
        var key_art=node("InspectedLoftKey") as TextureRect
        verify(key_art!=null and key_art.texture.resource_path.ends_with("attic_key.png"),"key inspection shows the painted brass key")
        await shot("03-key")
        await key(KEY_ESCAPE)
        await wait_ready()
    if await travel("food_truck"):
        host.campaign.open_current(false,true)
        await settle(.4)
        verify(node("CampaignConversation")!=null and not journey.state.evidence.has("food_truck_photo"),"Xianyu still holds the photograph")
        for page in 12:
            if node("KeptPhotoViewer")!=null:break
            if not await click("AdvanceDialogue"):break
        var art:=node("KeptPhoto_food_truck_photo") as TextureRect
        if verify(art!=null and art.texture!=null and art.texture.resource_path.ends_with("food_truck_photo.png"),"Xianyu hands over the painted food truck print"):
            verify(absf(art.size.aspect()-art.texture.get_size().aspect())<.001,"the print has its original proportions")
            await shot("04-photo-front")
            await click("PhotoTurn")
            await settle(.4)
            var note:=node("PhotoProvenance") as RichTextLabel
            verify(note!=null and note.get_parsed_text()==Photos.text("food_truck_photo","note",english),"the reverse uses the current language")
            var pin:=node("KeepBesideLetter") as Button
            if verify(pin!=null,"the print can be kept beside the letter"):
                var target:=pin.get_rect()
                for clipped:bool in [false,true]:
                    var ink:=pin.get_theme_font("font").get_string_size(pin.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pin.get_theme_font_size("font"))
                    var room:=pin.size.x-pin.get_theme_stylebox("normal").get_minimum_size().x
                    print("PIN_FIT ",pin.text," ",ink.x," / ",room)
                    verify(ink.x<=room and pin.get_rect()==target and Rect2(Vector2.ZERO,pin.get_parent().size).encloses(target),"both full captions stay on the print with a stable target")
                    verify((node("LetterPhotoClip") as Control).visible==clipped,"clip follows the photo choice")
                    await shot("06-clipped" if clipped else "05-photo-back")
                    if not await click("KeepBesideLetter"):break
                    await settle(.15)
            await click("SheetAction_0")
            await settle(.4)
            if verify(node("ResidentInvitation")!=null and host.modal.get_meta("occasion","")=="after_trial","the photograph comes before the optional invitation"):
                await answer_invitation("later")
                await wait_ready()
                await settle(1.35)
                var slip:=node("OpenTasks")
                var expected:="tarot" if english else "塔罗"
                print("PHOTO_NEXT ",journey.token()," ",host.campaign.task_hud_text)
                var displayed:=""
                if is_instance_valid(slip):
                    for row:Label in slip.rows:
                        if row.visible:displayed+=row.text
                verify(journey.token()=="tarot_damage:0" and expected in displayed.to_lower(),"the completed chef task gives way to the next stop")
                await shot("07-next-stop")
                verify(not is_instance_valid(host.modal) and journey.state.evidence.has("food_truck_photo") and journey.available("tarot_damage"),"declining keeps the photograph and lets Anne continue to Xia")
    print("ILLUSTRATED_OBJECTS checks=",checks," errors=",errors)
    host.sound.shutdown()
    quit(0 if errors.is_empty() else 1)

func bag_object(id:String)->bool:
    if is_instance_valid(host.modal):
        await key(KEY_ESCAPE)
        await wait_ready()
    await key(KEY_B)
    await settle(.4)
    for i in host._bag_entries.size():
        if host._bag_entries[i].get("id","")!=id:continue
        var slot:Control=host._bag_slots[i]
        slot.grab_focus()
        node("BagItemScroll").ensure_control_visible(slot)
        await settle(.2)
        await click_at(slot.get_global_rect().get_center())
        return verify(is_instance_valid(host.modal) and host.modal.name=="BagItemInspection","opened the inventory item "+id)
    return verify(false,"inventory contains "+id)
