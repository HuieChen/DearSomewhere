extends "res://tests/recipe_trial_input.gd"
## Full input route, with presentation checks at the actual served stage.
const Sprites = preload("res://modules/restaurant/assets/sprite_library.gd")

func shot(label: String) -> void:
    if label == "cut-on-board":
        var origin := center("Ingredient_0")
        var destination := center("CookAction")
        await motion(origin,0)
        await mouse(origin,MOUSE_BUTTON_LEFT,true)
        var cancelled := InputEventMouseButton.new()
        cancelled.position = root.get_final_transform()*destination
        cancelled.global_position = cancelled.position
        cancelled.button_index = MOUSE_BUTTON_LEFT
        cancelled.pressed = false
        cancelled.canceled = true
        Input.parse_input_event(cancelled)
        await settle()
        verify(action_count()==1 and host.modal.answer.ingredients.size()==3,
            "a cancelled fast release over the pan keeps the cut batch on the board")
        await motion(origin,0)
        await mouse(origin,MOUSE_BUTTON_LEFT,true)
        await mouse(origin,MOUSE_BUTTON_RIGHT,true)
        await mouse(destination,MOUSE_BUTTON_LEFT,false)
        await mouse(destination,MOUSE_BUTTON_RIGHT,false)
        await settle()
        verify(action_count()==1 and host.modal.answer.ingredients.size()==3,
            "right-click cancellation cannot commit a pending fast transfer")
    if label == "served-to-bowl" or label == "taste-and-correct":
        await process_frame
        await process_frame
        verify(node("TrialTastingSurface")!=null and node("TrialTastingSurface").visible,
            "serving opens the independent wood-surface shot without the normal window behind the plate")
        var plate := node("TrialPlate") as KitchenPiece
        var ceramic := plate.plate_surface()
        var original := Sprites.gear(1).get_size()
        verify(is_equal_approx(ceramic.size.x/ceramic.size.y,original.x/original.y),
            "the tasting plate preserves the original ceramic aspect ratio")
        var visible_plate := Rect2(plate.global_position+ceramic.position,ceramic.size)
        verify(visible_plate.size.y >= 630 and Rect2(0,0,1600,900).encloses(visible_plate),
            "the entire plate uses the available height without cropping its rim")
        verify(not visible_plate.intersects(node("CampaignFinish").get_global_rect())
            and not visible_plate.intersects(node("CookReset").get_global_rect())
            and not visible_plate.intersects(node("CampaignClose").get_global_rect()),
            "tasting, reset and close remain outside the serving")
        var note := node("TrialNote") as Control
        if note != null:
            verify(not visible_plate.intersects(note.get_global_rect()),
                "wrong-batch clues leave the enlarged plate clear")
        verify(plate._cooked_faces.size()==9 and plate.dish_ingredients.size()==3,
            "the same three ingredients remain nine served pieces")
        var profiles := {}
        for face: TextureRect in plate._cooked_faces:
            var paint := face.material as ShaderMaterial
            verify(face.visible and face.size.x>0 and paint.get_shader_parameter("cooked")==1.0,
                "each serving carries the cooked material rather than a raw slice tint")
            profiles[int(paint.get_shader_parameter("food_profile"))] = true
        if label == "served-to-bowl":
            verify(profiles.size()==3,"carrot, mushroom and squash retain different cooking appearances")
        var large := plate._portion_rect(ceramic,0,0)
        var small := plate._portion_rect(Rect2(ceramic.position*.5,ceramic.size*.5),0,0)
        verify(large.size.is_equal_approx(small.size*2),
            "changing only the plate shot magnifies food and vessel together")
    await super.shot(label)

func slide_on_desk(from: Vector2, to: Vector2) -> void:
    var source := node("Ingredient_0" if action_count()==1 else "CookLadle")
    if action_count() in [1,3] and source!=null and source.get_global_rect().has_point(from):
        # Real Windows regression: no intermediate motion, release elsewhere
        # in the next frame. Invalid drops and save failure are inherited.
        await motion(from,0)
        await mouse(from,MOUSE_BUTTON_LEFT,true)
        await mouse(to,MOUSE_BUTTON_LEFT,false)
        await settle()
        return
    await super.slide_on_desk(from,to)
