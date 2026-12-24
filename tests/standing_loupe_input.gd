extends "res://tests/five_day_playthrough.gd"
## A player can examine the actual sorting surface before Mossner gives them mail.
func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.size=Vector2i(1280,720) if en else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var j=host.campaign.journey
    var prefix:="user://qa/standing-loupe/%s/"%Time.get_ticks_usec()
    host.core.save_path=prefix+"world.json"
    j.path=prefix+"mail.json"
    host.preferences.path=prefix+"preferences.json"
    host.preferences.values.language="en" if en else "zh"
    host.core.new_game()
    j.new_journey()
    j.state.intro_seen=true
    j.save()
    host._post_office_room(0)
    await settle(.35)
    var original:PackedByteArray=FileAccess.get_file_as_bytes(j.path)
    var room_tool:=node("CounterMagnifier")
    if not verify(room_tool!=null and room_tool.is_visible_in_tree(),"glass is on the wood before the first conversation"):
        quit(1);return
    var first_print:Texture2D=room_tool.get_node("LetterFace").get_child(0).texture
    var first_shape:PackedVector2Array=room_tool.footprint.duplicate()
    verify(int(j.state.events.grandmother.step)==0 and not j.state.events.grandmother.get("collected",false),"the mail on the counter has not been handed over")
    verify(room_tool.get_theme_stylebox("focus") is StyleBoxEmpty,"focused magnifier has no underline or backing")
    room_tool.grab_focus()
    await settle(.05)
    verify(room_tool.get_node("LetterFace").modulate.r>1.0,"keyboard focus is visible on the magnifier itself")
    room_tool.release_focus()
    verify(room_tool.get_node("LetterFace").modulate==Color.WHITE,"leaving focus restores the unmarked magnifier")
    verify(not room_tool._has_point(room_tool.size*Vector2(.93,.08)),"the wood outside the handle remains clickable")
    if DisplayServer.get_name()!="headless":await shot("before-handoff")
    await click("CounterMagnifier")
    var glass:=node("InspectionLoupe")
    if not verify(glass!=null and glass.visible and not j.state.events.offer.get("collected",false),"lift the glass before briefing without receiving a letter"):
        quit(1);return
    var place:=node("LoupeDock")
    var rest:=place.get_global_rect()
    await click_at(rest.get_center())
    verify(not glass.visible and place.modulate.a==1,"clicking the home position puts the tool back")
    await click("DeskClose")
    verify(node("CounterMagnifier").is_visible_in_tree() and node("OpeningMossnerBubble")!=null,"both the glass and Mossner remain available")
    verify(FileAccess.get_file_as_bytes(j.path)==original,"using the tool alone does not alter the campaign save")
    await click("ApproachSortingTable")
    verify(not node("InspectionLoupe").visible and node("LoupeDock").get_global_rect().is_equal_approx(rest),"approaching the wood leaves the glass at rest")
    await check_parked_loupe(node("LoupeDock"))
    await click("DeskClose")
    await click("ToWorkroom");await settle(.4)
    verify(not node("CounterMagnifier").is_visible_in_tree(),"the sorting tool belongs to the counter")
    await click("ToCounter");await settle(.4)
    verify(node("CounterMagnifier").is_visible_in_tree(),"the same tool is there on return")
    j.state.events.grandmother.step=1
    j.save()
    host.campaign.mount()
    await settle()
    var pile:=node("CounterMailPile")
    verify(pile.has_node("DeskLetter_grandmother"),"today's letters appear after the handover")
    if DisplayServer.get_name()!="headless":await shot("after-handoff")
    await click_at(Vector2(1178,791))
    place=node("LoupeDock")
    if not verify(place!=null,"the uncovered wood opens the sorting table"):quit(1);return
    verify(place.get_global_rect().is_equal_approx(rest),"letter pile does not move the tool")
    if DisplayServer.get_name()!="headless":await shot("mail-and-glass")
    var desk=place.get_parent()
    var handle:Vector2=rest.position+rest.size*Vector2(.85,.85)
    var target:=Vector2(701,409)
    await slide_on_desk(handle,target)
    var centre:Vector2=desk.lens.get_global_rect().position+desk.lens.size*desk.lens.CENTER
    verify(desk.lens.visible and not desk.carrying and centre.distance_to(target+rest.position+rest.size*desk.lens.CENTER-handle)<3,"the grip stays under the hand when a drag is released on the paper")
    verify(not j.state.events.offer.get("collected",false),"moving the glass never picks up the underlying mail")
    await slide_on_desk(target,handle)
    verify(not desk.lens.visible and place.modulate.a==1,"dragging the handle home sets the glass down")
    place.grab_focus()
    await key(KEY_ENTER);await key(KEY_LEFT)
    verify(desk.lens.visible and desk.carrying,"the same tool can be lifted and moved with the keyboard")
    await key(KEY_ESCAPE)
    var personal:Control=host.modal.get_node("DeskLetter_grandmother")
    await click_at(personal.get_global_transform()*Vector2(190,120))
    await settle(.65)
    if verify(node("FirstLetterSeal")!=null and node("LoupeDock")!=null,"the sealed letter and glass share the counter"):
        verify(node("LoupeDock").get_global_rect().is_equal_approx(rest),"the tool stays put while moving the letter")
        if DisplayServer.get_name()!="headless":await shot("sealed-mail-and-glass")
    host._close()
    for day in range(2,6):
        j.new_journey()
        j.state.day=day
        j.state.intro_seen=true
        j.state.briefings={str(day):true}
        await host._post_office_room(0,true)
        await wait_ready()
        var next:=node("CounterMagnifier")
        if not verify(next!=null and next.is_visible_in_tree(),"room magnifier on day "+str(day)):break
        verify(next.get_node("LetterFace").get_child(0).texture==first_print,"same print after the room is rebuilt")
        verify(next.footprint==first_shape and not next._has_point(next.size*Vector2(.93,.08)),"same handle and empty corner")
        await shot("counter-day-"+str(day))
        await click("CounterMagnifier")
        var lens:=node("InspectionLoupe")
        verify(is_instance_valid(lens) and lens.visible,"glass can still be lifted on day "+str(day))
        host._close()
    print("STANDING_LOUPE checks=%d failures=%d"%[checks,errors.size()])
    quit(1 if not errors.is_empty() else 0)


func check_parked_loupe(place: Control) -> void:
    var desk = place.get_parent()
    var glass: Control = desk.lens
    var rim_center: Vector2 = glass.size * glass.CENTER
    var edge: Vector2 = Vector2(desk.inspect_rect.position.x + 148, desk.inspect_rect.end.y - 28)
    var to_scene: Transform2D = desk.get_global_transform()
    await slide_on_desk(to_scene * (desk.tray_rect.position + rim_center), to_scene * edge)
    verify(glass.visible and not desk.carrying, "glass rests at the lower edge of the inspection surface")
    var blank := glass.position + glass.size * Vector2(.94,.10)
    await click_at(to_scene * blank)
    verify(not desk.carrying, "wood visible through a transparent corner does not lift the glass")
    var handle := glass.position + glass.size * Vector2(.87,.87)
    verify(not desk.inspect_rect.has_point(handle), "the handle extends over bare wood")
    await click_at(to_scene * handle)
    verify(glass.visible and desk.carrying, "the exposed handle lifts the parked magnifier")
    var delta := Vector2(-57,-84)
    var move := InputEventMouseMotion.new()
    move.position = root.get_final_transform() * (to_scene * (handle + delta))
    move.global_position = move.position
    Input.parse_input_event(move)
    await settle(.15)
    verify((glass.position + rim_center).distance_to(edge + delta) < 2.0, "the same point on the handle stays under the pointer")
    await click_at(to_scene * (handle + delta))
    verify(glass.visible and not desk.carrying, "second click sets the glass down again")
    var parked := glass.position
    place.grab_focus()
    await key(KEY_ENTER)
    verify(desk.carrying and glass.position.distance_to(parked) < 2.0, "keyboard resumes at the mark under the parked glass")
    await key(KEY_ESCAPE)
    verify(not glass.visible and place.modulate.a == 1.0, "Escape returns the glass to its place on the desk")
