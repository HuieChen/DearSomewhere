extends "res://tests/five_day_playthrough.gd"

const Kitchen=preload("res://scripts/campaign/kitchen_piece.gd")

func run()->void:
    var english:bool="--qa-language=en" in OS.get_cmdline_user_args()
    root.size=Vector2i(1600,900) if english else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if english else "zh"
    host.core.save_path="user://qa/object-art/legacy.json"
    host.core.new_game()
    var journey=host.campaign.journey
    journey.path="user://qa/object-art/mail.json"
    journey.new_journey()
    var story:Dictionary=journey.event("recipe")
    journey.state.day=story.day
    journey.state.briefings={str(story.day):true}
    journey.state.intro_seen=true
    journey.state.selected="recipe"
    journey.state.events.recipe.step=2
    journey.state.events.recipe.collected=true
    for prerequisite:String in story.get("after",[]):
        journey.state.events[prerequisite].done=true
        journey.state.events[prerequisite].step=journey.event(prerequisite).steps.size()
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
        host.campaign.open_current()
        await settle(.4)
        if node("ResidentInvitation")!=null:await answer_invitation("accept")
        if verify(node("Ingredient_0")!=null,"recipe worktop open"):
            await shot("04-preparation")
            for i in 3:
                var art:Texture2D=Kitchen.FoodArt.food(Kitchen.STOCK[i])
                verify(art!=null and art.get_width()>80 and art.get_image().detect_alpha()!=Image.ALPHA_NONE,"prepared ingredient cutout")
            await click("CookAction")
            for i in 3:
                var item=node("Ingredient_"+str(i))
                verify(item.get_child(0).chopped,"prepared ingredient "+str(i))
            await shot("05-chopped")
            await click("CookReset")
            verify(not node("Ingredient_0").get_child(0).chopped,"prep again restores the whole vegetables")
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

