extends SceneTree

const Host = preload("res://scripts/rebuild/final_playable.gd")
var host
var output := ""
var day := 1
var fixture := ""
var language := "zh"
var checks := 0
var morning_only := false
var morning_all := false
var failed := false

func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):output=arg.trim_prefix("--qa-out=")
        if arg.begins_with("--qa-language="):language=arg.trim_prefix("--qa-language=")
        if arg.begins_with("--day="):day=int(arg.trim_prefix("--day="))
        if arg=="--morning-only":morning_only=true
        if arg=="--morning-all":morning_all=true
        if arg.begins_with("--save-fixture="):fixture=arg.trim_prefix("--save-fixture=")
    if language not in ["zh", "en"] or output.is_empty() or not OS.get_user_data_dir().contains("letter-office-qa") or DisplayServer.get_name()=="headless":
        quit(2)
        return
    run.call_deferred()

func check(ok:bool, why:String)->bool:
    checks+=1
    if not ok:
        failed=true
        push_error(why)
        quit(1)
    return ok

func settle(seconds:=.4)->void:
    await create_timer(seconds).timeout
    await process_frame

func click_at(position:Vector2)->void:
    var at:=root.get_final_transform()*position
    var move:=InputEventMouseMotion.new()
    move.position=at
    move.global_position=at
    Input.parse_input_event(move)
    await process_frame
    for down in [true,false]:
        var event:=InputEventMouseButton.new()
        event.position=at
        event.global_position=at
        event.button_index=MOUSE_BUTTON_LEFT
        event.pressed=down
        Input.parse_input_event(event)
        await process_frame

func kitchen_pointer(control:Control, local_point:Vector2, action:String, pressed:bool) -> void:
    var view = host.modal
    var projection:Transform2D = view.container.get_global_transform_with_canvas() * view.viewport.get_final_transform()
    var point := projection * control.get_global_transform_with_canvas() * local_point
    var event:InputEventMouse
    if action == "move":
        event = InputEventMouseMotion.new()
    else:
        var button := InputEventMouseButton.new()
        button.button_index = MOUSE_BUTTON_LEFT
        button.pressed = pressed
        event = button
    event.position = point
    event.global_position = point
    event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
    root.push_input(event, true)
    await process_frame

func press_kitchen(control:Control) -> void:
    var center := control.size * .5
    await kitchen_pointer(control,center,"move",false)
    await kitchen_pointer(control,center,"button",true)
    await kitchen_pointer(control,center,"button",false)
    await settle()

func draw_on_recipe(canvas:Control) -> void:
    var points := [Vector2(116,57),Vector2(123,47),Vector2(133,57),Vector2(142,62)]
    await kitchen_pointer(canvas,points[0],"move",false)
    await kitchen_pointer(canvas,points[0],"button",true)
    for point in points.slice(1):
        await kitchen_pointer(canvas,point,"move",true)
    await kitchen_pointer(canvas,points.back(),"button",false)

func photo(subject:String)->void:
    await settle(.28)
    await RenderingServer.frame_post_draw
    var filename:=output.path_join("day-%d-%s.png"%[day,subject])
    check(root.get_texture().get_image().save_png(filename)==OK,"capture "+filename)

func run()->void:
    root.size=Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.unfocusable=true
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    var journey=host.campaign.journey
    host.preferences.values.language=language
    if morning_only or morning_all:
        var days := range(1,6) if morning_all else [day]
        for each:int in days:
            day=each
            if not restore_day(journey):return
            await exercise_morning(journey)
            if failed:return
        host._close_window_after_save()
        return
    if not restore_day(journey):return
    host._post_office_room(0)
    await settle(.6)
    var task_button = host.find_child("OpenTasks",true,false)
    var task_art := preload("res://scripts/campaign/task_slip.gd").texture("clipped")
    if not check(task_button != null and task_button.texture_normal == task_art and task_button.material == null,"task HUD shows the supplied red-clipped paper without a surface effect"):return
    await photo("task-hud")
    await click_at(task_button.get_global_rect().get_center())
    await settle()
    var task_sheet = host.modal.find_child("TaskSlip",true,false) if host.modal else null
    if not check(task_sheet != null and task_sheet.texture == task_art and task_sheet.material == null,"expanded task sheet also shows the supplied paper"):return
    await photo("tasks")
    host._close()
    await settle()
    var map_button=host.find_child("OpenMap",true,false)
    await click_at(map_button.get_global_rect().get_center())
    await settle(.7)
    if not check(host.modal!=null and host.modal.find_child("Map_post_office",true,false)!=null,"open map"):return
    var sheet = host.modal.find_child("Map_post_office",true,false).get_parent()
    var atlas := preload("res://scripts/rebuild/final_paper_map.gd").map_texture() as AtlasTexture
    if not check(sheet.material == null and atlas != null and atlas.region == sheet.SOURCE_REGION,"draw the exact supplied map crop without a surface effect"):return
    await photo("map")
    host._close()
    await settle()
    var rack=host.stage.get_node("PostOfficeInterior").postcard_rack
    await photo("rack")
    if not check(rack.cards.size()==9,"nine painted cards on the rack"):return
    for i in rack.cards.size():
        var record:Dictionary=rack.cards[i]
        var spot:Vector2=Vector2(record.probe_source_point[0],record.probe_source_point[1])*.625
        await click_at(spot)
        await settle(.36)
        if not check(host.modal!=null and host.modal.name=="PostcardInspection" and host.modal.card.id==record.id,"lift "+str(record.id)):return
        var original := host.modal.card_image as TextureRect
        var optics := original.material as ShaderMaterial
        var uniforms := optics.shader.get_shader_uniform_list()
        if not check(not rack.hotspots[i].has_node("VisiblePaper") and rack.patch.visible,"lifted card reveals the original wood patch"):return
        if not check(original.texture == host.modal.face and not uniforms.any(func(item):return item.name=="fibre_mask"),"the close-up has only alpha and sampling correction"):return
        if i==(day-1)*2:await photo("postcard")
        await click_at(host.modal.put_back.get_global_rect().get_center())
        await settle(.30)
        if not check(not is_instance_valid(host.modal) and rack.held_id.is_empty() and not rack.patch.visible,"return "+str(record.id)):return
    # Check each day's actual opening hours before entering the kitchen.
    host.core.state.minute=780
    journey.state.minute=780
    host.core.state.location="food_truck"
    host._world("food_truck")
    await settle(.8)
    if not check(host.campaign.can_enter_shop("food_truck"),"truck is open"):return
    host._begin_shop_escort("food_truck")
    for tick in 400:
        if host._shop_invited("food_truck"):break
        await process_frame
    if not check(host._shop_invited("food_truck"),"cook has admitted Anne"):return
    await host._open_food_truck_kitchen()
    await settle(.7)
    if not check(is_instance_valid(host.modal) and host.modal.name=="FoodTruckKitchen","enter truck"):return
    var kitchen=host.modal.kitchen
    var service:Control = kitchen.truck_room.open_service
    if kitchen._modal_kind == "intro": kitchen._practise()
    await settle()
    await press_kitchen(service)
    if not check(kitchen.session.phase != "prep","open the serving window"):return
    await settle(.6)
    if not check(not kitchen.truck_room.canvas.has_node("WindowPaperSurface"),"truck window keeps its supplied artwork"):return
    await photo("kitchen")
    var note = kitchen.truck_room.window_note
    var initial_pages := ceili(float(note.body.get_line_count()) / note.page_lines)
    for page in initial_pages:
        await press_kitchen(note)
    var guest:Dictionary = kitchen.session.current_customer
    if not check(kitchen._modal_kind=="guest_talk" and guest.get("preferences_known",false),"read the hanging order and ask the guest"):return
    kitchen._close_modal()
    await settle()
    await press_kitchen(note)
    if not check(note.body.lines_skipped>0 and not kitchen.modal.visible,"turn the guest's written order on the window"):return
    await photo("order")
    kitchen._show_cookbook()
    if not check(kitchen._modal_kind=="cookbook","cookbook"):return
    await photo("cookbook")
    kitchen._new_diy_recipe()
    await settle()
    await draw_on_recipe(kitchen._recipe_canvas)
    if not check(not kitchen._recipe_canvas.strokes.is_empty(),"pencil leaves ink on recipe stock"):return
    await photo("recipe-sheet")
    kitchen._close_modal()
    # Prepare a two-ingredient order through the kitchen model so that this
    # drawing and reading fixture can also exercise a populated guest archive.
    for ingredient in ["carrot","potato"]:
        if not check(kitchen.session.add_ingredient(ingredient),"prepare the guest review fixture"):return
    var evaluation:Dictionary = kitchen.session.serve()
    if not check(not evaluation.is_empty(),"the guest evaluates this order"):return
    var review_index:int = kitchen._record_feedback(evaluation)
    kitchen._show_letters()
    await settle()
    var fields:Array = kitchen.modal_body.find_children("*","TextEdit",true,false)
    if not check(fields.size()>0,"open the real guest reply sheet"):return
    var reply:TextEdit = fields.front()
    var rule := reply.get_theme_stylebox("normal") as StyleBoxFlat
    if not check(rule != null and not rule.draw_center,"guest reply writes on the same sheet"):return
    reply.grab_focus()
    var message := "Thank you. See you next time!" if language == "en" else "谢谢你，下次见！"
    reply.insert_text_at_caret(message)
    var save:Button
    for button:Button in kitchen.modal_body.find_children("*","Button",true,false):
        if button.text == ("Save this reply" if language == "en" else "保存这封回复"):
            save=button
            break
    if not check(is_instance_valid(save),"save action on the guest letter"):return
    # The long review may extend past the scroll window before its reply is focused.
    var scroll:ScrollContainer = kitchen.modal_body.find_children("*","ScrollContainer",true,false).front()
    scroll.ensure_control_visible(save)
    await settle()
    await press_kitchen(save)
    var archive = preload("res://modules/restaurant/storage/kitchen_archive.gd").read(kitchen._letters_path(),TYPE_ARRAY)
    if not check(archive.value[review_index].reply==message and reply.text==message,"guest reply persists to the kitchen archive"):return
    await photo("guest-notes")
    print("FIVE_DAY_PAPER day=",day," checks=",checks)
    host._close_window_after_save()


func restore_day(journey) -> bool:
    journey.path="user://campaign-%d.json"%day
    return check(DirAccess.copy_absolute(fixture,ProjectSettings.globalize_path(journey.path))==OK and journey.load_journey() and journey.select_chapter(day),"restore day "+str(day))

func exercise_morning(journey) -> void:
    const Desk = preload("res://scripts/campaign/daily_mail_desk.gd")
    var ids:Array = Desk.BATCHES[day-1]
    if day==1:
        if not check(journey.new_journey(),"start from a fresh first morning"):return
    var briefings:Dictionary=journey.state.get("briefings",{})
    briefings.erase(str(day))
    journey.state.briefings=briefings
    journey.state.intro_seen=true
    for id:String in ids:
        var progress:Dictionary=journey.state.events[id]
        progress.step=0
        progress.collected=false
        progress.done=false
    host.preferences.values.text_speed="instant"
    host._post_office_room(0)
    await settle(.55)
    var pile = host.stage.get_node("CounterMailPile")
    if not check(host.find_child("OpeningMossner",true,false)!=null and host.find_child("MossnerHoldingLetter",true,false)==null,"Mossner reaches the counter empty-handed"):return
    var positions:Dictionary={}
    for id:String in ids:
        var letter = pile.get_node_or_null("DeskLetter_"+id)
        if not check(letter!=null and letter.is_visible_in_tree(),"the morning mail is on the table: "+id):return
        positions[id]=letter.position
    await photo("morning")
    var bubble := host.find_child("OpeningMossnerBubble",true,false) as TextureButton
    if not check(bubble!=null and bubble.is_visible_in_tree() and not is_instance_valid(host.modal),"Mossner’s conversation is available in the room"):return
    await click_at(bubble.get_global_rect().get_center())
    await settle()
    if not check(host.modal!=null and host.modal.find_child("ReadDialogue",true,false)!=null,"start the day's actual conversation"):return
    await photo("briefing")
    for page in range(48):
        if host.modal==null or host.modal.find_child("ReadDialogue",true,false)==null:break
        var advance := host.modal.find_child(host.modal.advance_name,true,false) as Control
        if not check(advance!=null,"advance authored dialogue"):return
        await click_at(advance.get_global_rect().get_center())
        await settle(.15)
    if not check(host.campaign._morning_seen() and host.modal!=null and host.modal.name=="DailyMailDesk","finish the briefing and approach the same table"):return
    for id:String in ids:
        var letter = host.modal.get_node_or_null("DeskLetter_"+id)
        if not check(letter!=null and not letter.has_meta("arrival_tween") and not journey.state.events[id].collected,"letter rests on the table through the handoff: "+id):return
    await photo("counter-mail")
    host._close()
    await settle(.3)
    if not check(not bubble.is_visible_in_tree(),"the daily conversation retires after being heard"):return
    for id:String in ids:
        if not check(host.stage.get_node("CounterMailPile/DeskLetter_"+id).position==positions[id],"table placements stay stable: "+id):return
    print("DAILY_MOSSNER day=",day," checks=",checks)
