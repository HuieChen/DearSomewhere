extends "res://tests/five_day_playthrough.gd"

func run()->void:
    var english:bool="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if english else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    root.unfocusable=true
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    var j=host.campaign.journey
    j.path="user://qa/handwork.json"
    j.new_journey()
    j.state.intro_seen=true
    j.state.briefings={}
    var n:=0
    for token:String in ["mayor:0","rae:0","cici_forward:0","returned_mayor:0"]:
        host._close()
        var id:=token.get_slice(":",0)
        var story:Dictionary=j.event(id)
        j.state.day=int(story.day)
        j.state.briefings[str(int(story.day))]=true
        for dep in story.get("after",[]):
            j.state.events[dep].step=j.event(dep).steps.size()
            j.state.events[dep].done=true
        j.state.events[id].collected=true
        j.state.events[id].step=0
        j.state.selected=id
        if id=="mayor":
            # A save closed mid-brush must resume at the still-unexamined postmark.
            verify(j.remember(id,"answer",{"exterior":{"dust":[0.4,0.0],"done":[1]},"seen":[]}),"save old partial exterior")
        host._post_office_room(1)
        var paper=preload("res://scripts/campaign/campaign_paper.gd").new()
        host.modal=paper
        host.add_child(paper)
        paper.size=Vector2(1600,900)
        paper.configure(host.campaign,story.steps[0])
        await settle(.4)
        var work=node("SealedAddressWork")
        if id=="mayor":
            if not verify(work!=null and work.mode=="dust","partial historic address opens with the brush"):quit(1);return
            var dim:float=work.dust_amount[0]
            verify(is_equal_approx(dim,.4) and work.dust_amount[1]==0 and work.dust_amount.max()==1.0,"restore old brush coverage")
            verify(paper.find_child("CivicAddress",true,false)==null and paper.answer.seen.is_empty(),"recipient hidden before cleaning")
            var preview:=Control.new()
            root.add_child(preview)
            var face:Control=host.campaign.place_carried_exterior(preview,"mayor",Rect2(0,0,350,200))
            verify(face.find_child("CivicAddress",true,false)==null,"the carried envelope also hides the address")
            preview.queue_free()
            await shot("partial-civic-address")
            var frame:Transform2D=work.get_global_transform()
            await sweep_address(work,frame,work.dust_at(0)-Vector2(28,0),work.dust_at(2))
            verify(work.dust_amount[0]<dim and work.dust_amount.max()>0 and paper.find_child("CivicAddress",true,false)==null,"partial sweep keeps the name hidden")
            verify(paper.checkpoint_for_quit() and j.load_journey(),"save the partial sweep and reload")
            verify(is_equal_approx(float(j.work(id).answer.exterior.dust[0]),work.dust_amount[0]),"partial coverage survives reload")
            var marks:=str(j.work(id).answer.exterior.get("bristles",""))
            verify(not marks.is_empty() and Marshalls.base64_to_raw(marks)==work.dust_layer.residue,"exact brush edge survives reload")
            var carried_partial:Control=host.campaign.place_carried_exterior(paper,"mayor",Rect2(10,10,240,142))
            var partial_layer=carried_partial.find_child("EnvelopeDust",true,false)
            verify(partial_layer!=null and partial_layer.residue==work.dust_layer.residue and not carried_partial.has_node("CivicAddress"),"the bag remembers only the exposed strokes")
            carried_partial.queue_free()
            await solve_address()
            var address:=paper.find_child("CivicAddress",true,false) as Label
            if not verify(address!=null and address.text==("Star South" if english else "南星") and paper.answer.seen.is_empty(),"reveal the localised recipient before examining the paw"):quit(1);return
            var desk=paper.find_child("EvidenceDesk",true,false)
            verify(desk.trace.focus_material != null and desk.trace.focus_material.shader != null,"the loupe uses the inspection shader on the cleaned paper")
            await shot("civic-after")
            var clean_preview:=Control.new()
            root.add_child(clean_preview)
            var clean:Control=host.campaign.place_carried_exterior(clean_preview,"mayor",Rect2(0,0,350,200))
            var carried:=clean.find_child("CivicAddress",true,false) as Label
            verify(carried!=null and carried.text==address.text,"the cleaned name persists on the carried envelope")
            clean_preview.queue_free()
            await inspect_detail()
            verify(0 in paper.answer.seen,"examining the postmark records the clue")
            await shot("civic-postmark")
            n+=1
            continue
        if not verify(work!=null and not work.cue.visible and not paper.title_label.visible,"instruction-free exterior "+id):quit(1);return
        var mode:String=work.mode
        var trans:Transform2D=work.get_global_transform()
        await shot("before-"+work.mode)
        if work.mode=="pieces":
            verify(work.torn_mail.original.find_child("RaeDedication",true,false).text=="To my darling","dedication uses ordinary sentence case")
            verify(work.torn_mail.original.find_child("RaeDate",true,false).text=="Thursday","weekday keeps its initial capital")
            var preview:=Control.new()
            var cover:Control=host.campaign.place_carried_exterior(preview,"rae",Rect2(0,0,240,150))
            verify(cover.find_child("RaeSignature",true,false)==null,"the unexamined bag cannot reveal Jo")
            preview.free()
            verify(work.has_node("RaeFoldedSheet") and node("ReturnRaeEnclosure")==null,"the folded private enclosure lies beside the damaged envelope")
            var torn=work.torn_mail
            verify(torn.original.find_child("RaeSignature",true,false).text=="Jo","the signature matches Grandma’s manuscript")
            verify(node("RaeRepairDialogue")==null,"Anne does not recognise the signature before the repair")
            await verify_clipped_ink(torn.get_child(0),"RaeDedication")
            await verify_clipped_ink(torn.scraps[0],"RaeDedication")
            await verify_clipped_ink(torn.scraps[1],"RaeDedication")
            await verify_clipped_ink(torn.scraps[1],"RaeSignature")
            await verify_clipped_ink(torn.scraps[2],"RaeSignature")
            await slide_on_desk(trans*work.pieces[0],trans*work.piece_target(1))
            verify(work.progress.done.is_empty(),"a differently shaped edge does not fit")
            verify(work.pieces[0].is_equal_approx(torn.RESTING[0]),"a misplaced fragment slides back to its own spot")
            var fit:Vector2=work.piece_target(0)
            var approach:Vector2=fit+Vector2(17,0)
            work.take(work.pieces[0])
            work.move_to(approach)
            verify(work.progress.done.is_empty() and work.pieces[0].distance_to(fit)<approach.distance_to(fit),"the edge draws the held fragment in without committing")
            work.return_fragment()
            await settle(.25)
            verify(work.progress.done.is_empty() and work.pieces[0].is_equal_approx(torn.RESTING[0]),"cancelling does not commit a nearly aligned fragment")
            for i in [0,2,1]:
                await slide_on_desk(trans*work.pieces[i],trans*work.piece_target(i))
                verify(i in work.progress.done,"torn piece seats at its physical edge "+str(i))
                if i==2:
                    await shot("partial-pieces")
                    verify(node("RaeRepairDialogue")==null,"two joined pieces still leave the name incomplete")
                    host._close()
                    await process_frame
                    host.campaign._open_paper(story.steps[0])
                    paper=host.modal
                    work=node("SealedAddressWork")
                    trans=work.get_global_transform()
                    verify(work.progress.done==[0,2],"partially matched lettering survives reopening")
        elif work.mode=="mask":
            await slide_on_desk(trans*(work.mask_at+Vector2(35,31)),trans*(work.ORIGIN+Vector2(35,31)))
            await shot("broken-waves")
            await connect_waves(work)
        else:await unfold_return(work)
        await shot("after-"+mode)
        await settle(.9)
        verify(paper.answer.get("exterior_restored",false),"restored exterior saved "+id)
        if mode=="pieces":
            var preview:=Control.new()
            var cover:Control=host.campaign.place_carried_exterior(preview,"rae",Rect2(0,0,240,150))
            verify(cover.find_child("RaeSignature",true,false)!=null,"the restored bag envelope keeps Jo’s signature")
            preview.free()
            var dialogue:=node("RaeRepairDialogue")
            if not verify(dialogue!=null,"the repaired signature opens Anne’s normal dialogue"):quit(1);return
            await settle(.45)
            var copy:Array=story.steps[0].repair_reaction
            var locale:String=host.preferences.values.language
            verify(dialogue._spoken.get_parsed_text()==copy[0][locale],"Anne recognises Jo")
            await shot("anne-recognises-jo")
            await key(KEY_SPACE)
            await settle(.3)
            verify(dialogue._spoken.get_parsed_text()==copy[1][locale],"Anne wonders about darling after the divorce")
            await shot("anne-wonders-who")
            await key(KEY_SPACE)
            await settle(.45)
            var hand:=node("ReturnRaeEnclosure")
            if not verify(hand!=null and paper.answer.get("signature_reflected",false) and node("EvidenceDesk")==null,"the folded enclosure is next after Anne’s reaction"):quit(1);return
            await shot("folded-sheet")
            var grip:Vector2=hand.from_piece.get_global_rect().get_center()
            var mouth:Vector2=hand.to_piece.get_global_rect().get_center()
            await slide_on_desk(grip,grip+Vector2(390,0))
            verify(not paper.answer.get("enclosure_returned",false) and hand.from_piece.position.is_equal_approx(hand.base_position),"dropping away from the opening returns the sheet")
            host._close()
            await process_frame
            host.campaign._open_paper(story.steps[0])
            paper=host.modal
            hand=node("ReturnRaeEnclosure")
            if not verify(hand!=null and node("RaeRepairDialogue")==null,"return to the same folded sheet without repeating the repair or dialogue"):quit(1);return
            if english:
                hand.from_piece.grab_focus()
                await key(KEY_ENTER)
                await key(KEY_ENTER)
            else:
                await slide_on_desk(grip,mouth)
                var limit:=Time.get_ticks_msec()+900
                while is_instance_valid(hand) and Time.get_ticks_msec()<limit:
                    var stock:Rect2=hand._insert_paper_bounds()
                    var bottom:float=hand.from_piece.position.y+stock.end.y
                    if hand.from_piece.z_index==0 and bottom>hand.envelope_mouth.y+stock.size.y*.22:
                        await shot("sheet-entering")
                        break
                    await process_frame
            await settle(1.6)
            verify(node("EvidenceDesk")!=null and paper.answer.get("enclosure_returned",false),"the intact folded sheet is back inside before inspection")
            host._close()
            await process_frame
            host.campaign._open_paper(story.steps[0])
            verify(node("EvidenceDesk")!=null and node("ReturnRaeEnclosure")==null and node("RaeRepairDialogue")==null,"neither the enclosure nor the dialogue repeats on reopening")
        n+=1
    host._close()
    j.state.day=1
    j.state.evidence.attic_key="key"
    j.state.evidence.notebook="received"
    await wait_ready()
    host.campaign.open_attic()
    await wait_ready()
    await click("AtticFirstLetter")
    await settle(.45)
    if not verify(node("FirstLetterSeal")!=null,"the loft opens Anne’s letter before winding"):quit(1);return
    await unwind_cord(node("FirstLetterSeal"))
    await settle(.6)
    for i in 2:
        var sheet:=node("FirstLetterSheet")
        if not verify(sheet!=null,"the sheet can be lifted or unfolded"):quit(1);return
        sheet.grab_focus()
        await key(KEY_ENTER)
        await settle(.6)
    verify(node("KeptLetterDocument")!=null,"the first loose sheet is readable")
    await shot("loose-pages")
    var grip:Vector2=node("Leaf_0").get_global_rect().get_center()
    await slide_on_desk(grip,grip-Vector2(205,5))
    await settle(.4)
    verify(node("KeptLetterObject").page==1,"turn the loose page on the loft desk")
    await shot("turned-pages")
    host._close()
    host._post_office_room(1)
    await settle(.5)
    await click("WindowWritingChair")
    await settle(.4)
    if not verify(is_instance_valid(host.modal),"desk opens from the chair"):quit(1);return
    var desk=host.modal.desk
    var requests:=node("ResidentLetters")
    if not verify(is_instance_valid(requests),"resident letters in the current desk controls"):quit(1);return
    await click_at(requests.get_global_rect().get_center()*1600.0/1440.0)
    await settle(.45)
    verify(desk.modal.find_child("OfficeEnvelopes",true,false)!=null,"correspondence stack opens from the chair")
    await shot("office-envelopes")
    var exposed:Button=desk.modal.find_child("OfficeEnvelope_Theo",true,false)
    if verify(exposed!=null,"another envelope is reachable"):
        await click_at((exposed.get_global_transform()*Vector2(97,56))*1600.0/1440.0)
        await settle(.4)
        verify(str(desk.active_letter())!="Theo" and desk.request_index==1,"turning to Theo reads the request without accepting it")
        await shot("office-theo")
    print("HANDWORK ",n," exteriors, ",checks," checks, failures=",errors)
    if errors.is_empty():
        host._close_window_after_save()
    else:
        quit(1)

func verify_clipped_ink(part:Node,inscription:String)->void:
    if DisplayServer.get_name()=="headless":return
    var label:=part.find_child(inscription,true,false) as Label
    if not verify(is_instance_valid(label),"inscription follows the fragment: "+inscription):return
    await RenderingServer.frame_post_draw
    var with_ink:=root.get_texture().get_image()
    var to_pixels:=root.get_final_transform()*label.get_global_transform_with_canvas()
    var crop:=Rect2i(to_pixels*Rect2(Vector2.ZERO,label.size)).intersection(Rect2i(Vector2i.ZERO,with_ink.get_size()))
    label.hide()
    await RenderingServer.frame_post_draw
    var without_ink:=root.get_texture().get_image()
    label.show()
    var strokes:=0
    for row in range(crop.position.y,crop.end.y,2):
        for col in range(crop.position.x,crop.end.x,2):
            if without_ink.get_pixel(col,row).get_luminance()-with_ink.get_pixel(col,row).get_luminance()>.12:
                strokes+=1
    verify(strokes>=5,inscription+" carries visible ink on fragment "+str(part.get_index()))
