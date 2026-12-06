extends "res://tests/five_day_playthrough.gd"

const Guide := preload("res://scripts/ui/opening_tool_guide.gd")
const Paper := preload("res://scripts/campaign/campaign_paper.gd")
const Stock := preload("res://scripts/campaign/kitchen_piece.gd")
const Item := preload("res://scripts/ui/bag_item_view.gd")

func run() -> void:
    var english := "--english" in OS.get_cmdline_user_args()
    root.size = Vector2i(1280,720) if english else Vector2i(1600,900)
    root.content_scale_size = Vector2i(1600,900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    var channel := "user://qa/onboarding-%d/"%Time.get_ticks_usec()
    host.core.save_path = channel+"exploration.json"
    host.campaign.journey.path = channel+"campaign.json"
    host.preferences.path = channel+"preferences.json"
    host.core.new_game()
    var journey = host.campaign.journey
    if not verify(journey.new_journey(),"isolated save is writable"):quit(1);return
    host.preferences.values.language = "en" if english else "zh"
    host.preferences.values.text_speed = "instant"
    journey.state.intro_seen = true
    host._post_office_room(0)
    await settle(.5)
    verify(node("OpeningToolGuide")==null and node("ReadDialogue")==null,"arriving does not speak or start the tutorial")
    await click("OpeningMossnerBubble")
    for i in 12:
        if node("ReadDialogue")==null:break
        await click(host.modal.advance_name)
    if not verify(host.modal is Guide and journey.token()=="grandmother:1","Mossner opens the first visual lesson after the conversation"):quit(1);return
    await shot("opening-envelope")
    for index in Guide.STEPS.size():
        if not verify(host.modal is Guide and host.modal.index==index,"guide keeps a distinct lesson %d"%index):quit(1);return
        var body := node("GuideDialogue") as RichTextLabel
        verify(body!=null and body.get_content_height()<=body.size.y+1,"Mossner text fits for lesson %d"%index)
        if index==2:
            await click("GuideTry")
            verify(host.modal.name=="CampaignSatchel","bag lesson opens the real bag")
            await key(KEY_ESCAPE)
            verify(host.modal is Guide and host.modal.index==2,"closing the real bag returns to its lesson")
        if index==3:
            await shot("opening-map")
        await click("GuideNext")
    verify(host.modal.name=="DailyMailDesk" and journey.token()=="grandmother:1","last lesson returns to the real uncollected mail")
    var envelope := host.modal.get_node("DeskLetter_grandmother") as Button
    await settle(.15)
    var accent := envelope.get_node_or_null("InteractionAccent")
    verify(accent!=null,"physical mail has the shared feedback")
    var point := root.get_final_transform()*envelope.get_global_rect().get_center()
    var event := InputEventMouseMotion.new()
    event.position=point
    event.global_position=point
    Input.parse_input_event(event)
    await settle(.22)
    if accent:verify(accent.amount>.8 and envelope.get_node("LetterFace").position.y<0,"hover lifts the art without moving the button")
    await shot("mail-hover")
    await key(KEY_ESCAPE)
    journey.state.events.grandmother.step=3
    journey.state.events.grandmother.collected=true
    journey.state.selected="grandmother"
    host.campaign.open_current()
    await settle(.4)
    var reader := host.modal as Paper
    if not verify(reader!=null and node("CampaignDocument")!=null,"the first handwritten letter opens in its ordinary reader"):quit(1);return
    var turn := node("PageNext") as Button
    turn.pressed.emit()
    verify(reader.page==1 and reader.turning_page and node("ReadingLeaf").scale.x<1.0,"turn shows the sheet moving before settling")
    reader._page(-1)
    verify(reader.page==1,"fast reverse does not interrupt the moving sheet")
    await settle(.32)
    verify(node("ReadingLeaf").scale.is_equal_approx(Vector2.ONE) and not reader.turning_page,"turn settles in reading position")
    await click("PagePrevious")
    verify(reader.page==0,"both page directions remain usable")
    await shot("letter-after-turn")
    await key(KEY_ESCAPE)
    journey.state.evidence.ingredients=journey.event("recipe").steps[1].gives.ingredients
    host._bag_inspect_item({"id":"campaign:ingredients","label":"Ingredients","description":journey.state.evidence.ingredients})
    await settle(.35)
    var illustrated := node("IllustratedRecipe")
    if not verify(illustrated!=null,"actual bag detail opens the authored recipe image"):quit(1);return
    var roles:Array[String]=[]
    for child:Node in illustrated.get_children():
        if child is Stock:
            roles.append(child.role)
            verify(Stock.TruckArt.parts().has(child.role) and Stock.TruckArt.texture(child.role)!=null,
                "recipe asset comes from the restaurant source: "+child.role)
    verify(roles==["carrot","mushroom","zucchini"],"both bag labels and food point to the revised recipe")
    await shot("bag-ingredients")
    journey.state.events.recipe.work["2"]={"answer":{"ingredients":["甜菜","柠檬","罗勒"],"actions":[]}}
    journey.state.evidence.ingredients="配方对应甜菜、柠檬和罗勒。"
    verify(journey.save(),"old recipe fixture can be written")
    var migrated = load("res://scripts/campaign/five_day_state.gd").new()
    migrated.path=journey.path
    verify(migrated.load_journey() and migrated.state.events.recipe.work["2"].answer.ingredients==["胡萝卜","蘑菇","西葫芦"],
        "existing mid-recipe ingredient selection is retained")
    await key(KEY_ESCAPE)
    host.core.state.location="post_office"
    host._world("bookstore")
    await settle(.4)
    var actions := []
    for button:BaseButton in host.stage.find_children("*","BaseButton",true,false):
        actions.append(button.get("text"))
        actions.append(button.tooltip_text)
        actions.append(button.accessibility_name)
    var words := str(actions).to_lower()
    verify(not words.contains("挪开旧书") and not words.contains("move the old books"),"bookstore exposes no move-old-books action")
    await shot("bookstore")
    print("TACTILE_ONBOARDING ",checks," checks / ",errors.size()," failures")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
