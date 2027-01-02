extends "res://tests/five_day_playthrough.gd"

const ReceiptWeek = preload("res://scripts/sharing/week.gd")

func put(id: String, cell: Vector2, rotated := false, regrab := false) -> void:
    var previous: Array = host.modal.answer.positions.get(id, [-1,-1,false])
    if bool(previous[2]) != rotated:
        await click("Pack_"+id)
        await click("PackRotate")
    var piece := node("Pack_"+id)
    var grip := piece.get_global_transform() * Vector2(18,14)
    var start := root.get_final_transform()*grip
    var grid := node("PackingBox")
    var target: Vector2 = root.get_final_transform()*(grid.get_global_transform()*(cell*host.modal.cell_size) + grip - piece.global_position)
    var press := InputEventMouseButton.new()
    press.button_index = MOUSE_BUTTON_LEFT
    press.pressed = true
    press.position = start
    press.global_position = start
    Input.parse_input_event(press)
    await process_frame
    var move := InputEventMouseMotion.new()
    move.position = target
    move.global_position = target
    move.button_mask = MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(move)
    await process_frame
    var release := press.duplicate() as InputEventMouseButton
    release.pressed = false
    release.position = target
    release.global_position = target
    Input.parse_input_event(release)
    if regrab:
        # A 40 ms timer can expire before a queued release at 24 fps.
        # Catch the new paper on its first input frame, while it is still moving.
        await process_frame
        var bouncing:=node("Pack_"+id)
        var motion:Tween=bouncing.get_meta("packing_motion") if bouncing.has_meta("packing_motion") else null
        verify(motion!=null and motion.is_running(),"the returning paper is moving when caught")
        var catch_point:=root.get_final_transform()*bouncing.get_global_rect().get_center()
        var retry:=press.duplicate() as InputEventMouseButton
        retry.global_position=catch_point
        retry.position=catch_point
        Input.parse_input_event(retry)
        await process_frame
        var drag:=move.duplicate() as InputEventMouseMotion
        drag.position=catch_point+Vector2(40,22)
        drag.global_position=drag.position
        Input.parse_input_event(drag)
        await settle(.22)
        verify(host.modal.drag_item==id,"the settling sheet can be picked up immediately")
        # The sheet is moving between the click and the input frame.
        # Check the point that was grabbed, not the centre in the previous frame.
        var held_point:Vector2=root.get_final_transform()*(bouncing.get_global_transform()*host.modal.drag_origin)
        verify(held_point.distance_to(drag.position)<1.0,"the old return animation does not pull the sheet out of the hand")
        host.modal.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
        retry=retry.duplicate() as InputEventMouseButton
        retry.pressed=false
        Input.parse_input_event(retry)
    await settle(.32)

func open_packing(day: int, id: String, index: int) -> bool:
    var j = host.campaign.journey
    # This fixture jumps to the requested morning. The newer postal save
    # also requires a sealed manifest from each earlier collection.
    if j.state.has("sharing_week"):
        var w:Dictionary=j.state.sharing_week
        for prior in range(1,day):
            if w.ledger.has(str(prior)):continue
            for piece:String in ReceiptWeek.TASKS[prior]:
                w.drafts[piece]=ReceiptWeek.Boxes.solution(piece) if piece in ReceiptWeek.Boxes.BOXES else ReceiptWeek.Papers.solution(piece)
                w.done[piece]=true
            if not verify(ReceiptWeek.seal(w,prior) and ReceiptWeek.receive(w,prior),"prior postal receipt "+str(prior)):return false
        if not verify(ReceiptWeek.valid(w,day),"valid postal history for packing"):return false
    j.state.day = day
    j.state.intro_seen = true
    j.state.selected = id
    j.state.briefings = {str(day):true}
    for dependency: String in j.event(id).get("after", []):
        j.state.events[dependency].step = j.event(dependency).steps.size()
        j.state.events[dependency].done = true
    j.state.events[id].step = index
    j.state.events[id].collected = true
    host._post_office_room(1)
    await wait_ready()
    return await open_current()

func interrupted_pickup(id: String, right_click := false, escape := false) -> void:
    var carried := node("Pack_"+id)
    var start := root.get_final_transform() * carried.get_global_rect().get_center()
    var press := InputEventMouseButton.new()
    press.button_index = MOUSE_BUTTON_LEFT
    press.pressed = true
    press.position = start
    press.global_position = start
    Input.parse_input_event(press)
    await process_frame
    var move := InputEventMouseMotion.new()
    move.position = start + Vector2(80, 40)
    move.global_position = move.position
    move.button_mask = MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(move)
    await process_frame
    verify(host.modal.moving_piece, "the held paper follows the pointer before the focus changes")
    if escape:
        var key:=InputEventKey.new()
        key.keycode=KEY_ESCAPE
        key.pressed=true
        Input.parse_input_event(key)
        await process_frame
        key=key.duplicate() as InputEventKey
        key.pressed=false
        Input.parse_input_event(key)
        await process_frame
        if not verify(is_instance_valid(host.modal) and node("PackingBox")!=null,"Esc releases the held piece before leaving the desk"):return
    elif right_click:
        var cancel := press.duplicate() as InputEventMouseButton
        cancel.button_index=MOUSE_BUTTON_RIGHT
        cancel.position=move.position
        cancel.global_position=move.position
        Input.parse_input_event(cancel)
        await process_frame
        cancel=cancel.duplicate() as InputEventMouseButton
        cancel.pressed=false
        Input.parse_input_event(cancel)
        await process_frame
    else:
        host.modal.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    verify(host.modal.drag_item.is_empty() and carried.position == carried.get_meta("resting_position"), "cancel returns the paper home, right click = "+str(right_click))
    press.pressed = false
    press.position = move.position
    press.global_position = move.position
    Input.parse_input_event(press)
    await settle()
    verify(not host.modal.answer.positions.has(id) and not node("PackUndo").visible, "a release after interruption changes neither the save nor history")
    verify(host.modal.selected_item=="" and not node("PackRotate").visible and not node("PackingFootprint").visible,"cancelling removes the selected tool, highlight and footprint")

func same_slot(id:String, cell:Vector2, turned:=false) -> void:
    var j=host.campaign.journey
    var valid:String=j.path
    var history:int=host.modal.packing_history.size()
    var before:Dictionary=host.modal.answer.positions.duplicate(true)
    # More than the drag threshold, less than half a cell. A failed disk
    # write here would mean a harmless nudge tried to checkpoint the game.
    j.path=valid+"/unwritable.json"
    await put(id,cell+Vector2(.2,.12),turned)
    j.path=valid
    verify(not node("CampaignNotice").visible and host.modal.last_save_notice=="","returning to the same slot requires no disk access")
    verify(host.modal.packing_history.size()==history and before==host.modal.answer.positions,"nudging a packed item does not cost an undo")

func do_sealing_action() -> void:
    await click("SequenceAction")
    await click("SequenceTarget")
    await settle(.28)

func verify_carton() -> void:
    var paper = host.modal
    var carton := node("SealingCartonContents")
    if not verify(carton != null, "the lid is beside the box that was just packed"):
        return
    var j = host.campaign.journey
    if paper.event_id=="portfolio":
        var print_view:=carton.find_child("PortfolioPrint",true,false) as TextureRect
        verify(print_view!=null and print_view.texture!=null and print_view.texture.resource_path=="res://assets/authoring/portfolio/morisot_1875.jpg","the same print stays on the folder before the lid closes")
    var prior := "1" if paper.event_id == "portfolio" else "2"
    var layout: Dictionary = j.event(paper.event_id).steps[int(prior)]
    var saved: Dictionary = j.state.events[paper.event_id].choices[prior].positions
    var pitch: float = carton.size.x / float(layout.columns)
    for item: Dictionary in layout.items:
        var piece := node("Packed_"+str(item.id))
        var cell: Array = saved[item.id]
        verify(piece != null and piece.position.is_equal_approx((Vector2(cell[0], cell[1]) + (Vector2.ONE*3.0/paper.cell_size if paper.event_id=="dog_gift" else Vector2.ZERO)) * pitch), "sealing shows the saved slot for "+str(item.id))
        if piece != null:
            var leaf := piece.get_child(0) as Control
            verify(is_equal_approx(leaf.rotation, PI*.5 if bool(cell[2]) else 0.0), "sealing preserves the rotation of "+str(item.id))

func verify_print(leaf: Control, caption: Label) -> void:
    var font := caption.get_theme_font("font")
    var font_size := caption.get_theme_font_size("font_size")
    var lines := caption.text.split("\n")
    for line: String in lines:
        verify(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x < caption.size.x, "the full line fits: "+line)
    verify(font.get_height(font_size) * lines.size() <= caption.size.y, "printed lines fit vertically")
    var printing: Rect2 = caption.get_transform() * Rect2(Vector2.ZERO, caption.size)
    verify(Rect2(Vector2.ZERO, leaf.size).grow(.1).encloses(printing), "rotated printing stays on its paper")

func verify_application_print() -> void:
    for id: String in ["cv", "portfolio", "attachments", "process_template", "contact_slip"]:
        var leaf := node("Pack_"+id).get_node("ApplicationDocument") as Control
        for child: Node in leaf.get_children():
            if child is Label:
                verify_print(leaf, child)

func check_counter() -> void:
    var paper = host.modal
    var controls: Array[Control]=[node("CampaignClose"),node("PackingBox")]
    for id: String in ["CampaignNotice","PackingHint","PackRotate","PackReset","PackUndo","CampaignFinish"]:
        if node(id).visible:controls.append(node(id))
    verify(node("PackingHint").visible!=node("CampaignNotice").visible,"only one desk note is ever shown")
    for piece: Control in paper.pieces.values():
        verify(piece.scale.is_equal_approx(Vector2.ONE),piece.name+" has a single scale on and off the tray")
        if int(paper.answer.positions.get(piece.name.trim_prefix("Pack_"),[-1])[0])<0:
            controls.append(piece)
    for i: int in controls.size():
        var a:=controls[i]
        verify(Rect2(0,0,1600,900).encloses(a.get_global_rect()),a.name+" inside the canvas")
        for k: int in i:
            var b:=controls[k]
            verify(not a.get_global_rect().intersects(b.get_global_rect()),a.name+" clear of "+b.name)

func try_turns(ids: Array, photo: String) -> void:
    var j=host.campaign.journey
    var starts: Dictionary = host.modal.answer.positions.duplicate(true)
    var centres: Dictionary = {}
    for id: String in ids:
        var paper:=node("Pack_"+id)
        centres[id]=paper.get_global_rect().get_center()
        await click("Pack_"+id)
        await click("PackRotate")
        var centre:Vector2=centres[id]
        verify(centre.is_equal_approx(node("Pack_"+id).get_global_rect().get_center()),"turn in place: "+id)
        check_counter()
    if photo=="application-rotated":
        var mounted:=node("PortfolioPrint")
        verify(mounted!=null and is_equal_approx(mounted.get_parent().rotation,PI*.5),"printed study turns with the folder")
    await shot(photo)
    var before_undo: Dictionary=host.modal.answer.positions.duplicate(true)
    var valid_path:String=j.path
    var saved:=FileAccess.get_file_as_bytes(valid_path)
    j.path=valid_path+"/unwritable.json"
    await click("PackUndo")
    verify(node("CampaignNotice").visible and not node("PackingHint").visible,"failed undo gives an unobscured reason")
    verify(host.modal.answer.positions==before_undo and FileAccess.get_file_as_bytes(valid_path)==saved,"failed undo preserves both the view and the saved arrangement")
    j.path=valid_path
    for i: int in ids.size():
        if i==0:
            var undo:=InputEventKey.new()
            undo.keycode=KEY_Z
            undo.pressed=true
            undo.ctrl_pressed=true
            Input.parse_input_event(undo)
            await process_frame
            undo=undo.duplicate() as InputEventKey
            undo.pressed=false
            Input.parse_input_event(undo)
            await settle()
        else:await click("PackUndo")
        verify(host.modal.packing_history.size()==ids.size()-i-1,"undo backs out one turn per input")
    verify(not node("PackUndo").visible and not node("PackReset").visible and host.modal.answer.positions==starts,"undo returns to the untouched tray")
    verify(j.work(host.modal.event_id).answer.positions==starts,"undo persists the restored arrangement")

func application() -> void:
    var j = host.campaign.journey
    if not verify(await open_packing(1, "portfolio", 1), "application carton opens on day one"):return
    verify_application_print()
    var sample:=node("PortfolioPrint") as TextureRect
    if verify(sample!=null and sample.texture!=null,"the portfolio holds a print"):
        verify(sample.texture.resource_path=="res://assets/authoring/portfolio/morisot_1875.jpg","Morisot print on the folder")
        verify(sample.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_CENTERED and is_equal_approx(sample.size.aspect(),sample.texture.get_size().aspect()),"full composition with even margins")
    var english:bool=host.preferences.values.language=="en"
    verify(host.campaign.map_letter_note()==("Pack Saturday’s application at the post office." if english else "回邮局，把晓六的求职材料装好。"),"the map names the job and destination")
    verify(node("PackingHint").text==("Pick a document, then click an empty spot in the box." if english else "选一份材料，再点盒内空位。"),"packing explains both clicks")
    for id:String in ["cv","contact_slip"]:
        var leaf:=node("Pack_"+id).get_node("ApplicationDocument") as Control
        var printed:="Saturday" if english else ("周晓六" if id=="cv" else "晓六")
        var found:=false
        for label:Node in leaf.get_children():
            if label is Label and label.text==printed:found=true
        verify(found,id+" carries the applicant’s name")
    await shot("application-open")
    check_counter()
    await interrupted_pickup("cv")
    await interrupted_pickup("cv",true)
    await interrupted_pickup("cv",false,true)
    var original_grid:=node("PackingBox").get_instance_id()
    var original_print:=node("PortfolioPrint").get_instance_id()
    await try_turns(["cv","attachments","process_template","portfolio"],"application-rotated")
    await click("Pack_cv")
    verify(("Rotate" if english else "旋转") in node("PackingHint").text,"selected document shows placement and rotation")
    var box:=node("PackingBox")
    var edge:=InputEventMouseMotion.new()
    edge.position=root.get_final_transform()*(box.get_global_rect().end-Vector2(10,10))
    edge.global_position=edge.position
    Input.parse_input_event(edge)
    await settle(.15)
    var guide:=node("PackingFootprint")
    verify(guide.visible and box.get_global_rect().grow(.1).encloses(guide.get_global_rect()),"a placement over the lip never puts a mark on a button")
    verify(not guide.get("blocked").is_empty(),"the catching edge is marked before dropping")
    await shot("application-edge")
    await put("cv",Vector2(0,0),false,true)
    verify(not host.modal.answer.positions.has("cv"),"the lining rejects a placement that used to fit")
    verify("内衬" in node("PackingHint").text or "lining" in node("PackingHint").text,"the failed fit identifies the cardboard")
    await click("Pack_cv")
    var grid := node("PackingBox")
    await click_at(grid.get_global_transform() * (Vector2(1.5,.5) * host.modal.cell_size))
    verify(host.modal.answer.positions.get("cv",[])==[1,0,false],"clicking the piece and an empty slot still places the paper")
    await same_slot("cv",Vector2(1,0))
    node("Pack_cv").grab_focus()
    await key(KEY_ENTER)
    verify(node("PackingBox").has_focus() and host.modal.keyboard_cell==Vector2i(1,0),"keyboard pickup starts at the actual slot")
    await key(KEY_LEFT)
    await key(KEY_ENTER)
    verify(node("PackingBox").has_focus() and not node("PackingFootprint").get("blocked").is_empty() and host.modal.answer.positions.cv==[1,0,false],"a blocked keyboard drop retains focus and the saved position")
    await key(KEY_RIGHT)
    await key(KEY_ENTER)
    verify(host.modal.answer.positions.cv==[1,0,false] and host.modal.packing_history.size()==1,"the same paper can be restored with just the arrow and Enter")
    verify(node("PackingBox").get_instance_id()==original_grid and node("PortfolioPrint").get_instance_id()==original_print,"turn, undo, reject, re-grab and place preserve the same box and folder")
    await put("portfolio",Vector2(3,0))
    await put("contact_slip",Vector2(2,3))
    verify(host.modal.answer.positions.contact_slip==[2,3,false],"the card fits but blocks the bottom strip")
    verify(host.modal.finish_button.disabled,"an incomplete arrangement cannot close")
    await key(KEY_ESCAPE)
    await wait_ready()
    if not verify(await open_current(),"the partial box reopens"):return
    verify(host.modal.answer.positions.contact_slip==[2,3,false],"reopening keeps the player's placement")
    await put("contact_slip",Vector2(0,0))
    await put("attachments",Vector2(2,3),true)
    await put("process_template",Vector2(4,3))
    verify(host.modal.answer.positions.attachments==[2,3,true],"the turned papers fit in the narrow strip")
    verify(is_equal_approx(node("Pack_attachments").get_node("ApplicationDocument").rotation,PI*.5),"the print rotates with the paper")
    var packed_box := node("PackingBox")
    var move := InputEventMouseMotion.new()
    move.position = root.get_final_transform() * (packed_box.get_global_transform() * (Vector2(.5,1.5) * host.modal.cell_size))
    move.global_position = move.position
    Input.parse_input_event(move)
    await settle(.1)
    verify(not node("PackingFootprint").visible,"a successful drop clears the guide while the pointer passes over the packed box")
    verify_application_print()
    check_counter()
    verify(node("PackingHint").text==("Packed" if english else "装箱完成"),"packing instruction clears when the papers fit")
    var hint:=node("PackingHint")
    var tick_count:=hint.draw.get_connections().size()
    await click("PackUndo")
    verify(not hint.get_meta("packed",false) and not node("CampaignFinish").visible,"undo hides the completion mark and the lid action")
    await put("process_template",Vector2(4,3))
    verify(hint.get_meta("packed",false) and hint.draw.get_connections().size()==tick_count,"the second complete box draws one tick")
    await shot("application-packed")
    var carton:Node=host.stage.get_node_or_null("CounterMailPile/CounterWork_portfolio")
    await click("CampaignFinish")
    verify(j.token()=="portfolio:2","the application advances straight to closing its lid")
    verify_carton()
    verify(is_instance_valid(carton) and carton==host.stage.get_node_or_null("CounterMailPile/CounterWork_portfolio"),"fitting the lid keeps the original portfolio box")
    await shot("application-lid")
    await do_sealing_action()
    verify(host.modal.answer.actions==["封口"], "closing the lid saves the first step without refolding the material")
    await key(KEY_ESCAPE)
    await wait_ready()
    var saved_work: Dictionary = j.work("portfolio").get("answer", {})
    verify(saved_work.actions==["封口"], "leaving the desk preserves the closed box")
    saved_work.actions = ["合上文件夹", "放进外封", "封口"]
    verify(j.remember("portfolio", "answer", saved_work), "an older closed box is written to the isolated save")
    if not await open_current():return
    verify(host.modal.answer.actions==["封口"] and node("SequenceAction")!=null, "an older save also resumes with the stamp after closing the lid")
    verify(not node("StampCorners").visible and node("SequenceAction").size.x < 100.0, "the stamp picks up at its own paper and leaves the desk free of an idle marker")
    await click("SequenceAction")
    verify(node("StampCorners").visible, "picking up the stamp reveals its corner marks on the closed box")
    var good_path: String = j.path
    var saved_bytes := FileAccess.get_file_as_bytes(good_path)
    j.path = good_path + "/blocked.json"
    await click("SequenceTarget")
    await settle(.28)
    verify(j.token()=="portfolio:2" and host.modal.answer.actions==["封口"] and node("SequenceAction")!=null, "failed preparation save leaves the stamp available for another try")
    verify(FileAccess.get_file_as_bytes(good_path)==saved_bytes, "the failed stamp attempt preserves saved progress")
    await shot("application-stamp-retry")
    j.path = good_path
    await do_sealing_action()
    verify(j.token()=="portfolio:2" and host.modal.answer.actions==["封口", "贴邮票"], "the retry seals and stamps the carton before dispatch")
    await do_sealing_action()
    verify(j.state.events.portfolio.done and j.state.events.portfolio.choices["2"].get("dispatched",false), "setting down the carton dispatches it")
    if is_instance_valid(host.modal):await key(KEY_ESCAPE)

func gift() -> void:
    var j = host.campaign.journey
    if not verify(await open_packing(5,"dog_gift",2),"the gift carton opens on day five"):return
    check_counter()
    await shot("gift-open")
    verify(host.modal.pieces.size()==6 and node("FoldedCushion")!=null and node("GiftTissue")!=null,"a lined carton and five actual gifts")
    var rope:=node("KnottedRope") as TextureRect
    verify(rope!=null and rope.texture!=null and rope.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_CENTERED,"the knotted rope keeps its aspect")
    if rope!=null and rope.texture!=null:
        var toy:Image=rope.texture.get_image()
        verify(toy.get_width()>toy.get_height()*4,"the rope is the low, wide cut of the atlas")
        for point:Vector2i in [Vector2i(200,130),Vector2i(586,180),Vector2i(970,130)]:
            var paint:=toy.get_pixelv(point)
            verify(paint.a>.97 and paint.r>paint.g and paint.g>paint.b and paint.s<.58,"the flax knots and braid stay inside the crop")
        for at:Vector2i in [Vector2i(300,130),Vector2i(850,130)]:
            var thread:=toy.get_pixelv(at)
            verify(thread.a>.97 and thread.g>thread.r and thread.s<.28,"muted green bindings are visible at both ends")
    verify(node("BeefTreats")!=null,"the treat is a closed packet")
    verify(node("BeefTreats").find_children("*","Label",true,false).is_empty(),"no loose text below the packet")
    verify(not node("Pack_treat").accessibility_name.is_empty() and not node("BeefTreats").accessibility_name.is_empty(),"packet remains named for keyboard and screen reader users")
    verify("球" not in node("PackingHint").text and "ball" not in node("PackingHint").text,"the opening states the goal without giving the arrangement")
    await interrupted_pickup("knot",true)
    await interrupted_pickup("treat")
    await interrupted_pickup("frame",false,true)
    var original_photo:=node("GlazedPhotograph").get_instance_id()
    await try_turns(["bone","frame","knot","treat","pad"],"gift-rotated")
    await put("frame",Vector2(4,0),true)
    await same_slot("frame",Vector2(4,0),true)
    verify(node("CampaignFinish").visible,"an exposed frame can be tested right now")
    var single:Dictionary=host.modal.answer.positions.duplicate(true)
    await click("CampaignFinish")
    verify(j.token()=="dog_gift:2" and host.modal.answer.positions==single and ("滑" in node("CampaignNotice").text or "slides" in node("CampaignNotice").text),"a first trial shows the actual loose piece")
    # Theme colours are in sRGB. Luminance needs linear RGB.
    var trial_ink:Color=node("CampaignNotice").get_theme_color("font_color")
    verify(trial_ink.a>=.95 and trial_ink.srgb_to_linear().get_luminance()<.12,"trial feedback uses dark ink on the cream slip")
    await shot("early-shake")
    await click("CampaignFinish")
    verify("球" in node("CampaignNotice").text or "ball" in node("CampaignNotice").text,"a repeat trial offers a precise clue")
    await put("toy",Vector2(2,1))
    await click("CampaignFinish")
    verify(j.token()=="dog_gift:2" and ("滚" in node("CampaignNotice").text or "rolls" in node("CampaignNotice").text),"the ball needs its own support")
    await put("knot",Vector2(1,0))
    await click("CampaignFinish")
    verify(j.token()=="dog_gift:2" and ("稳了" in node("CampaignNotice").text or "snug" in node("CampaignNotice").text),"a steady but incomplete box never posts")
    verify(node("CampaignNotice").get_theme_color("font_color")==trial_ink,"the steady cue keeps the same dark ink")
    await shot("early-snug")
    await put("bone",Vector2(0,3))
    var packed_pair:Dictionary=host.modal.answer.positions.duplicate(true)
    await put("bone",Vector2(1,0))
    verify(host.modal.answer.positions.bone==[1,0,false] and host.modal.answer.positions.knot==[0,3,false],"dragging one whole equal-sized piece over the other exchanges both")
    await shot("swap")
    await click("CampaignFinish")
    verify("骨头" in node("CampaignNotice").text or "bone" in node("CampaignNotice").text,"swapping the hard bone against the frame causes a real scrape")
    await click("PackUndo")
    verify(host.modal.answer.positions==packed_pair,"one undo restores both gifts")
    verify(node("GlazedPhotograph").get_instance_id()==original_photo,"the original photo stays under glass while the box is shaken, swapped and undone")
    await click("PackReset")
    await put("knot",Vector2(0,1),true)
    verify(int(host.modal.answer.positions.get("knot",[-1])[0])==-1,"a turned rope cannot pass through the spacer")
    await put("knot",Vector2(1,0))
    await put("treat",Vector2(2,0))
    verify(int(host.modal.answer.positions.get("treat",[-1])[0])==-1,"the packet cannot hide under the rope")
    await put("treat",Vector2(4,0))
    await put("bone",Vector2(1,3))
    await put("toy",Vector2(1,1))
    await put("frame",Vector2(3,1))
    var before: Dictionary = host.modal.answer.positions.duplicate(true)
    await click("CampaignFinish")
    verify(j.token()=="dog_gift:2" and host.modal.answer.positions==before,"scraping leaves saved placements alone")
    verify("骨头" in node("CampaignNotice").text or "bone" in node("CampaignNotice").text,"the shake identifies hard contact")
    await put("bone",Vector2(0,3))
    await click("CampaignFinish")
    verify(j.token()=="dog_gift:2" and ("转" in node("CampaignNotice").text or "turn" in node("CampaignNotice").text),"the ball by itself can leave the frame free to turn")
    check_counter()
    await shot("gift-turns")
    var pivot: Dictionary=host.modal.answer.positions.duplicate(true)
    await click("PackReset")
    verify(host.modal.answer.positions.is_empty() and not node("CampaignFinish").visible,"emptying a box clears its closing action")
    await click("PackUndo")
    verify(host.modal.answer.positions==pivot and node("CampaignFinish").visible,"undo restores every placement after accidental unpack")
    await click("PackReset")
    await put("bone",Vector2(0,3))
    await put("toy",Vector2(1,0))
    await put("frame",Vector2(3,0))
    await put("knot",Vector2(3,2))
    verify(node("CampaignFinish").visible,"test the partial carton without sending it")
    await click("CampaignFinish")
    verify(j.token()=="dog_gift:2" and not j.state.events.dog_gift.choices.has("2"),"all six pieces are required to finish")
    await put("treat",Vector2(3,3))
    await click("CampaignFinish")
    verify(j.token()=="dog_gift:2" and ("滚" in node("CampaignNotice").text or "rolls" in node("CampaignNotice").text),"a corner cannot hold a rolling ball")
    await shot("gift-ball-rolls")
    await click("PackReset")
    await put("frame",Vector2(1,0))
    await put("toy",Vector2(4,1))
    await put("knot",Vector2(1,2))
    await put("pad",Vector2(4,0))
    await put("bone",Vector2(0,3))
    await put("treat",Vector2(3,3))
    await click("CampaignFinish")
    verify(j.token()=="dog_gift:2" and ("漏" in node("CampaignNotice").text or "gap" in node("CampaignNotice").text),"a flush but broken cradle is not secure")
    await shot("gift-gap")
    await click("PackReset")
    await put("knot",Vector2(1,0))
    await put("treat",Vector2(3,3))
    await put("bone",Vector2(0,3))
    await put("toy",Vector2(1,1))
    await put("frame",Vector2(4,0),true)
    await click("CampaignFinish")
    verify(j.token()=="dog_gift:2" and ("滑" in node("CampaignNotice").text or "slides" in node("CampaignNotice").text),"an isolated frame still slides")
    await put("toy",Vector2(2,1))
    var pad:=node("Pack_pad")
    var grip:=root.get_final_transform()*pad.get_global_transform()*Vector2(42,18)
    var down:=InputEventMouseButton.new()
    down.button_index=MOUSE_BUTTON_LEFT
    down.pressed=true
    down.position=grip
    down.global_position=grip
    Input.parse_input_event(down)
    await settle(.08)
    var wheel:=down.duplicate() as InputEventMouseButton
    wheel.button_index=MOUSE_BUTTON_WHEEL_UP
    wheel.button_mask=MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(wheel)
    await settle(.08)
    verify(pad.size.y>pad.size.x and (root.get_final_transform()*pad.get_global_transform()*Vector2(39,42)).distance_to(grip)<1,"wheel turns around the actual pickup point")
    var target:=root.get_final_transform()*node("PackingBox").get_global_transform()*Vector2(105,108)
    var move:=InputEventMouseMotion.new()
    move.button_mask=MOUSE_BUTTON_MASK_LEFT
    move.position=target
    move.global_position=target
    Input.parse_input_event(move)
    await settle(.1)
    verify(node("PackingFootprint").visible and node("PackingFootprint").blocked.is_empty(),"vertical pad fits before release")
    await shot("gift-tuck")
    down.pressed=false
    down.position=target
    down.global_position=target
    Input.parse_input_event(down)
    await settle(.45)
    verify(host.modal.answer.positions.get("pad")==[1,1,true],"rotated cushion tucks under the rope")
    await key(KEY_ESCAPE)
    await wait_ready()
    if not await open_current():return
    verify(host.modal.answer.positions.toy==[2,1,false],"rearrangement survives leaving the desk")
    verify(host.modal.answer.positions.knot==[1,0,false] and host.modal.answer.positions.treat==[3,3,false],"new gifts keep their positions on return")
    var frame := node("Pack_frame")
    var photo:=frame.find_child("GlazedPhotograph",true,false) as Control
    verify(is_instance_valid(photo) and photo.is_visible_in_tree(),"the chosen photograph is under glass")
    verify(frame.find_children("*","Label",true,false).all(func(line):return line.text not in ["在院子里","在书桌旁","In the garden","By the desk"]),"the frame carries the picture, not the caption")
    if is_instance_valid(photo):
        verify(is_equal_approx(photo.size.aspect(),1.5) or absf(photo.size.aspect()-1.5)<.11,"the frame keeps its proportions")
    verify(not node("PackUndo").visible,"reopening never undoes an earlier session")
    check_counter()
    await shot("gift-protected")
    await click("CampaignFinish")
    await settle(.25)
    verify(j.token()=="dog_gift:3","a supported frame advances to the sealing sequence")
    verify_carton()
    verify(node("Packed_knot")!=null and node("Packed_treat")!=null and node("Packed_pad")!=null and node("GiftTissue")!=null,"same five gifts, cushion and spacers before sealing")
    verify(node("Packed_treat").find_children("*","Label",true,false).is_empty(),"the sealed packet has no floating caption")
    await shot("gift-lid")
    await do_sealing_action()
    await do_sealing_action()
    await do_sealing_action()
    verify(j.token()=="dog_gift:3", "closing, banding and tagging prepares the original gift")
    var pile:Node=host.stage.get_node("CounterMailPile")
    var glass:Node=pile.get_node("CounterMagnifier")
    var music:=pile.get_node("DeskLetter_music_home") as Button
    var print_before:Texture2D=music.get_node("LetterFace").get_child(0).texture
    await do_sealing_action()
    verify(j.token()=="dog_gift:4", "the parcel is posted before the tracking conversation")
    verify(is_instance_valid(glass) and host.stage.get_node("CounterMailPile/CounterMagnifier")==glass,"the magnifier stays on the counter")
    verify(is_instance_valid(music) and music.get_node("LetterFace").get_child(0).texture==print_before,"the unopened music card keeps its painted face")
    if is_instance_valid(music):
        verify((music.position+music.pivot_offset).is_equal_approx(Vector2(726,720)) and music._has_point(music.pivot_offset) and not music._has_point(Vector2(-20,-20)),"the remaining card and its hit area return together")
        verify(not pile.has_node("CounterWork_dog_gift") and glass.counter==pile.get_node("ApproachSortingTable"),"the empty parcel slot no longer takes keyboard feedback")
        if host.post_office_room_index==1:
            await click("ToCounter")
            await settle(.6)
        verify(music.is_visible_in_tree() and glass.is_visible_in_tree(),"the unclaimed card and loupe can be reached after dispatch")
        await shot("after-gift-dispatch")
    var english: bool = host.preferences.values.language=="en"
    var notes: Array = host.campaign._observed_facts("dog_gift",english)
    verify(notes.any(func(line:String):return "ball braces the frame" in line or "胶球抵着相框" in line),"the journal records the chosen photo and packing")

# A close can arrive during the shake, before verification or after it.
# Deny the first write, then retry the same arrangement without moving a piece.
func gift_filing() -> void:
    var j = host.campaign.journey
    j.state.flags.dog_photo="desk"
    if not verify(await open_packing(5,"dog_gift",2),"open the gift before testing filing"):return
    var carton:Node=host.stage.get_node_or_null("CounterMailPile/CounterWork_dog_gift")
    var sheet:Control=host.modal
    var layout:={"bone":[0,3,false],"toy":[2,1,false],"frame":[4,0,true],
        "knot":[1,0,false],"treat":[3,3,false],"pad":[1,1,true]}
    sheet.answer.positions=layout.duplicate(true)
    sheet._sync_packing()
    if not verify(sheet._persist(),"save the unsealed gift"):return
    await settle()
    var slot:String=j.path
    var previous:=FileAccess.get_file_as_bytes(slot)
    var button:=node("CampaignFinish")
    var center:=button.get_global_rect().get_center()
    var box:=node("PackingBox")
    var resting:=box.position
    j.path=slot+"/blocked"
    click_at(center)
    for i in 10:
        await process_frame
        if sheet.locked:break
    var during_shake:bool=sheet.locked and host.busy and j.token()=="dog_gift:2"
    if not verify(during_shake,"the whole shake is protected"):return
    host._close_window_after_save()
    verify(host._window_close_deferred and not host._window_close_pending,"wait before leaving")
    sheet._submit()
    await settle(.055)
    verify(box.position.distance_to(resting)>.1 and j.token()=="dog_gift:2","the carton moves while input is disabled")
    var deadline:=Time.get_ticks_msec()+4000
    while host.busy and Time.get_ticks_msec()<deadline:await process_frame
    j.path=slot
    verify(not host.busy and not host._window_close_deferred and not sheet.locked,"failed write cancels close and unlocks")
    verify(j.token()=="dog_gift:2" and box.position.is_equal_approx(resting) and sheet.answer.positions==layout,"all six pieces stay in place")
    verify(FileAccess.get_file_as_bytes(slot)==previous,"no partial save on failure")
    var retry:String=host._tr("没能保存，请再试一次。","Couldn’t save. Try again.")
    verify(sheet.notice.is_visible_in_tree() and sheet.notice.text==retry,"visible retry message")
    await shot("filing-retry")
    await click("CampaignFinish")
    deadline=Time.get_ticks_msec()+4000
    while host.busy and Time.get_ticks_msec()<deadline:await process_frame
    await settle()
    verify(j.token()=="dog_gift:3" and node("Packed_pad")!=null,"retry advances once to the packed box")
    verify(is_instance_valid(carton) and host.stage.get_node_or_null("CounterMailPile/CounterWork_dog_gift")==carton,"the same box stays on the counter")
    var restored=j.get_script().new()
    restored.path=slot
    if verify(restored.load_journey() and restored.token()=="dog_gift:3","fresh restore starts at sealing"):
        # Godot reads numeric JSON coordinates back as floats.
        var expected:Dictionary=JSON.parse_string(JSON.stringify(layout))
        verify(restored.state.events.dog_gift.choices["2"].positions==expected,"saved photo, rotation and cushion survive")
    await shot("filing-restored")
    for action in 3:await do_sealing_action()
    var sealed:=FileAccess.get_file_as_bytes(slot)
    j.path=slot+"/blocked"
    await do_sealing_action()
    deadline=Time.get_ticks_msec()+4000
    while host.busy and Time.get_ticks_msec()<deadline:await process_frame
    j.path=slot
    await settle()
    verify(j.token()=="dog_gift:3" and not host.modal.locked and not host.modal.answer.has("dispatched"),"a failed dispatch gives back the box")
    verify(FileAccess.get_file_as_bytes(slot)==sealed and node("SequenceAction")!=null,"the last gesture remains available")
    verify(host.modal.notice.is_visible_in_tree() and host.modal.notice.text==retry,"visible retry on dispatch")
    await shot("dispatch-retry")
    await do_sealing_action()
    deadline=Time.get_ticks_msec()+4000
    while host.busy and Time.get_ticks_msec()<deadline:await process_frame
    verify(j.token()=="dog_gift:4","a second handoff succeeds")
    verify(restored.load_journey() and restored.token()=="dog_gift:4" and restored.state.events.dog_gift.choices["3"].dispatched,"dispatch is durable")

func run() -> void:
    if not OS.get_user_data_dir().contains("gift"):
        quit(2)
        return
    root.mode=Window.MODE_WINDOWED
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(1024,768) if "--english" in OS.get_cmdline_user_args() else Vector2i(1280,720)
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--proof-width="):
            var width:=arg.trim_prefix("--proof-width=").to_int()
            root.size=Vector2i(width,roundi(width*9.0/16.0))
    root.unfocusable=true
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.campaign.journey.path="user://qa/gift-carton.json"
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    verify(host.campaign.journey.new_journey(),"isolated packing save opens")
    if "--qa-gift-filing" in OS.get_cmdline_user_args():
        await gift_filing()
    else:
        await application()
        await gift()
    host.sound.shutdown()
    var deadline:=Time.get_ticks_msec()+1500
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:
        await process_frame
    verify(not host.sound.has_pending_playbacks(),"packing audio retires before the test exits")
    host.queue_free()
    await process_frame
    await process_frame
    print("GIFT_STABILITY checks=",checks," failures=",errors)
    quit(0 if errors.is_empty() else 1)
