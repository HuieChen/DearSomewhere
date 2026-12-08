extends "res://tests/five_day_playthrough.gd"
const Paper = preload("res://scripts/campaign/campaign_paper.gd")

func point_at(control: Control, local: Vector2) -> void:
    var event:=InputEventMouseMotion.new()
    event.position=root.get_final_transform()*control.get_global_transform()*local
    event.global_position=event.position
    Input.parse_input_event(event)
    await process_frame

func samples(at: Vector2) -> Color:
    var im:=root.get_texture().get_image()
    return im.get_pixelv(Vector2i(root.get_final_transform()*at))

func run() -> void:
    var english:bool="--english" in OS.get_cmdline_user_args()
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.content_scale_size=Vector2i(1600,900)
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new();host.allow_display_changes=false;root.add_child(host)
    var campaign=host.campaign
    var journey=campaign.journey
    host.core.save_path=evidence+"qa/world.json"
    journey.path=evidence+"qa/campaign.json"
    host.preferences.path=evidence+"qa/preferences.json"
    host.preferences.values.language="en" if english else "zh"
    host.core.new_game()
    verify(journey.new_journey(),"isolated new journey")
    journey.state.intro_seen=true
    journey.state.events.grandmother.step=1
    host._post_office_room(0)
    await settle(.5)
    var letter:=node("DeskLetter_grandmother")
    var lamp:=letter.get_node("InteractionLight") as Control
    var face:=letter.get_node("LetterFace") as Control
    var before:=lamp.global_position
    await point_at(letter,letter.size*Vector2(.5,.44))
    await settle(.3)
    verify(face.position.y<0 and lamp.global_position.distance_to(before) >=3,"counter light follows the raised projected face")
    verify((face.get_global_transform()*lamp.artwork_point).distance_to(lamp.global_position)<1,"projected light is on its material point")
    await shot("01-projected-paper")
    await key(KEY_M)
    var building:=node("Map_bookstore")
    if verify(building!=null,"open the real town map"):
        var map=building.get_parent()
        await key(KEY_TAB)
        building.grab_focus()
        await settle(.35)
        verify(map._focused_destination==building and map._keyboard_navigation,"keyboard selects the bookshop")
        await shot("02-map-pin")
        if DisplayServer.get_name()!="headless":
            var ink:=samples(building.get_global_rect().get_center()+Vector2(0,-14))
            verify(absf(ink.r-Color("524638").r)<.12 and absf(ink.g-Color("524638").g)<.12,"ink pin is rendered at the selected building")
        await key(KEY_ESCAPE)
        verify(host.view=="post_office_room","cancelling the map keeps the desk")
    journey.state.selected="offer"
    journey.state.events.grandmother.done=true
    for dep in journey.event("offer").get("after",[]):journey.state.events[dep].done=true
    journey.state.events.offer.collected=true
    var paper:=Paper.new()
    host.modal=paper;host.add_child(paper);paper.size=Vector2(1600,900)
    paper.configure(campaign,journey.current_step("offer"))
    await settle(.3)
    var dock:=node("LoupeDock")
    if verify(dock!=null,"the inspection uses the optical desk"):
        var desk=dock.get_parent()
        await click("LoupeDock")
        await point_at(desk,desk.mark.get_center())
        await settle(.16)
        verify(desk.lens.focus_marks.progress>0 and desk.lens.focus_marks.progress<1,"eligible detail gathers two focus marks while settling")
        verify(desk.lens.focus_marks.position.is_equal_approx(desk.lens.size*desk.Loupe.CENTER),"focus marks share the optical center")
        await shot("03-glass-settling")
        await point_at(desk,desk.inspect_rect.position+Vector2(2,2))
        await settle(.5)
        verify(not desk.found and desk.lens.focus_marks.progress<0,"leaving early or resting on blank wood records nothing")
        await point_at(desk,desk.mark.get_center())
        await settle(.55)
        verify(desk.found and desk.lens.focus_marks.progress<0,"steady observation records once and clears the guide")
    host._close()
    journey.state.events.offer.step=1
    host._shop_room("bookstore")
    await settle(.3)
    var person:=node("ShopResident")
    campaign._present_letter(journey.current_step("offer"),"Maya")
    var destination:=node("OfferToResident")
    verify(not destination.visible,"resident has no drop cue before taking the letter")
    await click("PresentEnvelope")
    verify(destination.visible and destination.has_focus(),"taking the envelope reveals the receiving spot for the keyboard")
    var anchor:=person.get_global_transform()* (person.size*Vector2(.5,.37))
    verify(destination.get_global_rect().has_point(anchor),"the active receiver is on Maya in the shop")
    await shot("04-offer-to-resident")
    await key(KEY_ESCAPE)
    verify(journey.token()=="offer:1","putting the letter away leaves delivery uncommitted")
    print("GUIDANCE_INPUT checks=%d failures=%d"%[checks,errors.size()])
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
