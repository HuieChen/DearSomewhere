extends "res://tests/five_day_playthrough.gd"

const Journey = preload("res://scripts/campaign/five_day_state.gd")
const KitchenPiece = preload("res://scripts/campaign/kitchen_piece.gd")

var foley: Array[AudioStream] = []

func run() -> void:
    if evidence.is_empty():
        quit(2)
        return
    var english := "--english" in OS.get_cmdline_user_args()
    root.size = Vector2i(960,540) if english else Vector2i(1280,720)
    root.content_scale_size = Vector2i(1600,900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    host.preferences.values.language = "en" if english else "zh"
    var folder := "user://qa/trial-kitchen-%d/" % Time.get_ticks_usec()
    host.core.save_path = folder + "world.json"
    host.core.new_game()
    var journey = host.campaign.journey
    journey.path = folder + "journey.json"
    verify(journey.new_journey(),"trial has an isolated save")
    journey.state.intro_seen = true
    journey.state.day = 2
    journey.state.selected = "recipe"
    for earlier: String in journey.event("recipe").get("after",[]):
        journey.state.events[earlier].step = journey.event(earlier).steps.size()
        journey.state.events[earlier].done = true
    journey.state.events.recipe.step = 2
    journey.state.events.recipe.collected = true
    journey.state.evidence.ingredients = true
    journey.state.minute = 740
    host.core.state.minute = 740
    host.core.state.location = "food_truck"
    host._world("food_truck")
    await open_trial()
    if not verify(journey.token()=="recipe:2" and node("CookAction")!=null,"the second-day trial opens at the actual counter"):
        report()
        return
    verify((node("CookAction") as Button).disabled,"knife stays inactive until an ingredient is chosen")
    verify(node("CookActionTag")==null and not node("CampaignNotice").visible,"there is no empty banner or unavailable action")
    var note := node("TrialNote").get_global_rect()
    verify(not note.intersects(node("CampaignClose").get_global_rect()) and not note.intersects(node("Ingredient_4").get_global_rect()),"the recipe leaves the close tab and all food clear")
    await motion(center("Ingredient_1"),0)
    await settle(.14)
    verify(node("Ingredient_1").get_node("StockName").visible and not node("Ingredient_0").get_node("StockName").visible,"only the hovered food carries a name")
    await shot("pick-three")
    node("Ingredient_0").grab_focus()
    await key(KEY_SHIFT)
    verify(node("Ingredient_0").get_node("StockName").visible and not node("Ingredient_1").get_node("StockName").visible,"keyboard focus replaces the hover name")
    await motion(local_on_counter(Vector2(520,410)),0)
    await settle(.14)
    verify(not node("Ingredient_0").get_node("StockName").visible,"returning to the pointer clears the stale keyboard name")
    var raw := node("Ingredient_0").get_child(0) as Control
    var origin := center("Ingredient_0")
    var outside_board := local_on_counter(Vector2(49,145))
    await motion(origin,0)
    await mouse(origin,MOUSE_BUTTON_LEFT,true)
    await motion(outside_board,MOUSE_BUTTON_MASK_LEFT,outside_board-origin)
    verify(not raw.visible,"a carried ingredient leaves its original spot on the counter")
    await mouse(outside_board,MOUSE_BUTTON_LEFT,false)
    await settle(.2)
    verify(raw.visible and host.modal.answer.get("ingredients",[]).is_empty(),
        "an unaccepted drop returns the same ingredient to the counter")
    await slide_on_desk(center("Ingredient_0"),local_on_counter(Vector2(191,290)))
    await click("Ingredient_1")
    await click("Ingredient_2")
    verify(host.modal.answer.ingredients.size()==3,"the real board accepts food and the original selection still works by click")
    await chop_trial(false)
    verify(action_count()==0,"moving the blade across empty counter does not cut")
    await chop_trial(true)
    verify(action_count()==0 and node("Ingredient_0").get_child(0).chopped
        and not node("Ingredient_1").get_child(0).chopped,"a real blade stroke cuts only the food it passes through")
    await chop_trial(true)
    verify(action_count()==0 and node("Ingredient_1").get_child(0).chopped
        and not node("Ingredient_2").get_child(0).chopped,"chopping the second ingredient keeps the last one whole")
    await chop_trial(true)
    if not verify(action_count()==1,"cutting the whole batch starts transfer to the pan"):
        report()
        return
    var slices := node("Ingredient_0").get_child(0) as KitchenPiece
    verify(slices.chopped,"the selected food shows cut pieces on the board")
    await shot("cut-on-board")
    await slide_on_desk(center("Ingredient_0"),local_on_counter(Vector2(443,135)))
    verify(action_count()==1 and slices.visible,"dropping outside the pan restores the same pieces")
    var live_path: String = journey.path
    journey.path = live_path.path_join("blocked.json")
    await slide_on_desk(center("Ingredient_0"),center("CookAction"))
    verify(action_count()==1 and node("Ingredient_0").get_child(0).visible,"a failed save leaves the chopped portion on the board")
    journey.path = live_path
    await slide_on_desk(center("Ingredient_0"),center("CookAction"))
    if not verify(action_count()==2 and filled_vessel("pan") and not filled_vessel("bowl"),"dragging the pieces into the pan adds the actual serving"):
        report()
        return
    verify(node("TrialBurner")!=null and node("TrialBoard")==null and node("TrialNote")==null and node("Ingredient_0")==null,
        "the stove stage keeps the active heat source and clears prep materials and hit targets")
    verify(not node("StirSpoon").keyboard_focus,
        "after a mouse drop the spoon target carries no keyboard outline")
    await shot("ingredients-in-pan")
    await click("CampaignClose")
    await settle(.35)
    var saved := Journey.new()
    saved.path = live_path
    verify(saved.load_journey() and saved.work("recipe").get("answer",{}).get("actions",[]).size()==2,"the same pan contents persist through closing")
    await open_trial()
    verify(action_count()==2 and filled_vessel("pan"),"returning restores the stage ready to stir")
    var spoon := center("StirSpoon")
    var outside := local_on_counter(Vector2(1040,47))
    await slide_on_desk(spoon,outside)
    verify(action_count()==2,"a stroke outside the pan puts the spoon back")
    await test_empty_rim_sweep()
    verify(action_count()==2,"a long stroke through the empty corner of the pan rectangle does not stir")
    await test_empty_pan_side()
    verify(action_count()==2,"moving through the empty side of the pan does not cook the batch")
    await test_stir(true)
    verify(action_count()==2,"a cancelled stir does not advance")
    await test_stir(false)
    verify(action_count()==3 and filled_vessel("pan"),"moving the spoon around the pan stirs the dish")
    if not verify(node("CookLadle")!=null,"the same ladle is available to serve"):
        report()
        return
    await slide_on_desk(center("CookLadle"),outside)
    verify(action_count()==3 and filled_vessel("pan"),"putting the ladle back keeps the serving in the pan")
    await slide_on_desk(center("CookLadle"),center("CookAction"))
    verify(action_count()==4 and filled_vessel("bowl") and not filled_vessel("pan"),"moving the ladle from pan to bowl serves the food")
    var button := node("CampaignFinish").get_global_rect()
    verify(not button.intersects(node("TasteBowl").get_global_rect()) and not button.intersects(node("CookReset").get_global_rect()),"the tasting tag leaves the meal uncovered")
    verify(is_equal_approx(button.position.y,node("CookReset").get_global_rect().position.y),"both actions share a baseline")
    verify(node("TrialPlate").get_global_rect().size.x >= 560 and node("TrialBurner")==null
        and node("TrialSkillet")==null and node("TrialBoard")==null and node("TrialNote")==null and node("Ingredient_0")==null,
        "the tasting view centers a full-sized plate and drops the finished station controls")
    await shot("served-to-bowl")
    var chop: AudioStream = KitchenPiece.SOUNDS[0]
    verify(foley == [chop,chop,chop,KitchenPiece.SOUNDS[1],KitchenPiece.SOUNDS[2],KitchenPiece.SOUNDS[3]],
        "each cut sounds once, followed by transfer, stirring and serving")
    await click("CookReset")
    verify(action_count()==0 and host.modal.answer.ingredients.size()==3,"preparing again keeps the selected vegetables")
    # Make a different batch from the market clues. The stove itself must not
    # tell the player the answer before the taste, or advance on a bad batch.
    await click("Ingredient_2")
    await click("Ingredient_3")
    for index in range(4):
        var tag := node("CookActionTag") as Button
        verify(tag!=null and not tag.get_global_rect().intersects(node("CookAction").get_global_rect()),"paper action leaves its object clear")
        await click("CookActionTag")
        verify(action_count()==index+1,"the paper tag advances just one step")
    verify(host.modal.tasted_batch.is_empty(),"no matching clues are disclosed while preparing")
    await click("TasteBowl")
    verify(journey.token()=="recipe:2" and filled_vessel("bowl") and node("CampaignNotice").visible,"tasting a wrong batch leaves it available to change")
    verify(host.modal.tasted_batch.size()==3 and host.modal.tasted_batch.has("土豆"),"taste remembers this batch only")
    verify(node("RecipeClue_0").get_theme_color("font_color")==node("RecipeClue_1").get_theme_color("font_color") and node("RecipeClue_0").get_theme_color("font_color")!=node("RecipeClue_2").get_theme_color("font_color"),"only the two matches are marked")
    await shot("taste-and-correct")
    await click("CookReset")
    await click("Ingredient_3")
    await click("Ingredient_2")
    verify(action_count()==0 and host.modal.answer.ingredients.size()==3,"the player can swap food without leaving")
    for index in range(4):
        var tool := node("CookAction") as Button
        if not verify(is_instance_valid(tool),"keyboard action remains present"):
            report()
            return
        tool.grab_focus()
        await key(KEY_SPACE)
        await settle(.22)
        verify(action_count()==index+1,"keyboard performs stage %d exactly once"%(index+1))
    verify(filled_vessel("bowl"),"the keyboard route reaches the same plated result")
    await click("CookReset")
    for index in range(4):
        await click("CookAction")
        verify(action_count()==index+1,"clicking performs stage %d exactly once"%(index+1))
    verify(filled_vessel("bowl"),"the click route reaches the same plated result")
    await click("TasteBowl" if english else "CampaignFinish")
    verify(journey.token()=="recipe:3","tasting advances the original second-day dialogue")
    report()

func open_trial() -> void:
    host.campaign._open_paper(host.campaign.journey.current_step())
    host.modal.child_entered_tree.connect(func(child: Node):
        if child is AudioStreamPlayer:foley.append(child.stream))
    await settle(.40)

func action_count() -> int:
    return host.modal.answer.get("actions",[]).size()

func filled_vessel(role: String) -> bool:
    for piece: Node in host.modal.area.get_children():
        if piece is KitchenPiece and piece.role==role:
            return piece.filled
    return false

func center(id: String) -> Vector2:
    return node(id).get_global_rect().get_center()

func local_on_counter(point: Vector2) -> Vector2:
    return host.modal.area.get_global_transform_with_canvas()*point

func chop_trial(over_food: bool) -> void:
    var knife := node("TrialKnife")
    var pointer := knife.get_global_transform_with_canvas()
    var origin := center("TrialKnife")
    var footprint: Rect2 = knife.cut_targets[0]
    var grip_offset: Vector2 = knife.size*.5-knife.utensil.knife_tip()
    var center_of_cut: Vector2 = footprint.get_center() if over_food else footprint.get_center()+Vector2(0,140)
    await motion(origin,0)
    await mouse(origin,MOUSE_BUTTON_LEFT,true)
    var clear_y := footprint.position.y-36.0 if over_food else center_of_cut.y-45.0
    if over_food:
        for target: Rect2 in knife.cut_targets:
            clear_y = minf(clear_y,target.position.y-28.0)
    var tip: Vector2 = knife.utensil.knife_tip()
    await motion(pointer*(Vector2(tip.x,clear_y)+grip_offset),MOUSE_BUTTON_MASK_LEFT)
    await motion(pointer*(Vector2(center_of_cut.x,clear_y)+grip_offset),MOUSE_BUTTON_MASK_LEFT)
    for y in [-45.0,-23.0,0.0,23.0,45.0]:
        var position: Vector2 = pointer*(center_of_cut+Vector2(0,y)+grip_offset)
        await motion(position,MOUSE_BUTTON_MASK_LEFT)
    await mouse(pointer*(center_of_cut+Vector2(0,45)+grip_offset),MOUSE_BUTTON_LEFT,false)
    await settle(.25)

func test_empty_rim_sweep() -> void:
    var stir := node("StirSpoon")
    var origin := center("StirSpoon")
    var opening: Rect2 = stir.pan_mouth
    var offset: Vector2 = stir.size*.5-stir.utensil.spoon_bowl()
    var pointer := stir.get_global_transform_with_canvas()
    var edge: Vector2 = pointer*(opening.position+opening.size*Vector2(.83,.02)+offset)
    var end: Vector2 = pointer*(opening.position+opening.size*Vector2(.67,.02)+offset)
    await motion(origin,0)
    await mouse(origin,MOUSE_BUTTON_LEFT,true)
    await motion(edge,MOUSE_BUTTON_MASK_LEFT)
    await motion(end,MOUSE_BUTTON_MASK_LEFT)
    await mouse(end,MOUSE_BUTTON_LEFT,false)
    await settle(.2)

func test_empty_pan_side() -> void:
    var stir := node("StirSpoon")
    var origin := center("StirSpoon")
    var opening: Rect2 = stir.pan_mouth
    var offset: Vector2 = stir.size*.5-stir.utensil.spoon_bowl()
    var transform := stir.get_global_transform_with_canvas()
    var left: Vector2 = transform*(opening.position+opening.size*Vector2(.18,.31)+offset)
    var right: Vector2 = transform*(opening.position+opening.size*Vector2(.19,.70)+offset)
    await motion(origin,0)
    await mouse(origin,MOUSE_BUTTON_LEFT,true)
    await motion(left,MOUSE_BUTTON_MASK_LEFT)
    var before: float = stir.distance
    var previous: Array = stir.pan.stirred_offsets.duplicate()
    for point: Vector2 in [right,left,right,left]:
        await motion(point,MOUSE_BUTTON_MASK_LEFT)
    verify(is_equal_approx(stir.distance,before) and stir.pan.stirred_offsets==previous,
        "the spoon can cross unoccupied skillet surface without moving the food")
    await mouse(left,MOUSE_BUTTON_RIGHT,true)
    await mouse(left,MOUSE_BUTTON_RIGHT,false)
    await mouse(left,MOUSE_BUTTON_LEFT,false)
    await settle(.25)

func test_stir(cancel: bool) -> void:
    var start := center("StirSpoon")
    var tool := node("CookAction") as Button
    tool.grab_focus()
    await motion(start,0)
    await mouse(start,MOUSE_BUTTON_LEFT,true)
    verify(not tool.has_focus() and is_zero_approx(tool.self_modulate.a)
        and tool.get_meta("owns_interaction_feedback",false),
        "the held spoon leaves no rectangular focus or hover tint behind")
    var stir := node("StirSpoon")
    var mouth: Rect2 = stir.pan_mouth
    var pan := stir.pan as KitchenPiece
    var anchor: Vector2 = stir.size*.5-stir.utensil.spoon_bowl()
    var pointer := stir.get_global_transform_with_canvas()
    var points := [Vector2(.60,.49),Vector2(.52,.34),Vector2(.40,.50),Vector2(.42,.68),Vector2(.55,.64)]
    for point: Vector2 in points:
        await motion(pointer*(mouth.position+mouth.size*point+anchor),MOUSE_BUTTON_MASK_LEFT)
    var movement := pan.stirred_offsets
    var motion_offsets := movement.filter(func(value: Vector2):return value.length()>0.2)
    verify(movement.size()==9 and not motion_offsets.is_empty(),
        "the cut portions move beneath the spoon during contact")
    verify(not motion_offsets.is_empty() and movement.any(func(value: Vector2):return not value.is_equal_approx(motion_offsets[0])),
        "the spoon moves slices independently instead of translating the whole batch")
    var last: Vector2 = pointer*(mouth.position+mouth.size*points[-1]+anchor)
    if cancel:
        await mouse(last,MOUSE_BUTTON_RIGHT,true)
        await mouse(last,MOUSE_BUTTON_RIGHT,false)
    else:
        await shot("spoon-stroke")
    await mouse(last,MOUSE_BUTTON_LEFT,false)
    await settle(.32)
    if cancel:
        verify(pan.stirred_offsets.all(func(offset: Vector2):return offset.is_zero_approx()),
            "cancelling a stroke settles the same portion back in the pan")

func motion(point: Vector2, mask: int, delta := Vector2.ZERO) -> void:
    var event := InputEventMouseMotion.new()
    event.position = root.get_final_transform()*point
    event.global_position = event.position
    event.relative = event.position - root.get_final_transform()*(point-delta)
    event.button_mask = mask
    Input.parse_input_event(event)
    await process_frame

func mouse(point: Vector2, button: MouseButton, down: bool) -> void:
    var event := InputEventMouseButton.new()
    event.position = root.get_final_transform()*point
    event.global_position = event.position
    event.button_index = button
    event.pressed = down
    Input.parse_input_event(event)
    await process_frame

func report() -> void:
    print("RECIPE_TRIAL_INPUT checks=%d failures=%d"%[checks,errors.size()])
    if is_instance_valid(host):host.sound.shutdown()
    quit(0 if errors.is_empty() else 1)
