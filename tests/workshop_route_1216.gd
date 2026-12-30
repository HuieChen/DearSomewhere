extends "res://tests/five_day_playthrough.gd"

func run()->void:
    if not OS.get_user_data_dir().contains("letter-office-qa"):
        push_error("Use an isolated letter-office-qa profile")
        quit(2)
        return
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/unified.json"
    j.new_journey()
    j.state.intro_seen=true
    var en:bool="--english" in OS.get_cmdline_user_args()
    if en:root.size=Vector2i(960,540)
    host._title()
    await settle(1.15)
    await shot("cover")
    for locale in (["zh","en"] if en else ["en","zh"]):
        host.preferences.values.language=locale
        host._apply_preference("language",locale)
        await settle(.12)
        verify(node("SeaMail")==null,"no sea mail badge on cover after language switch "+locale)
    verify_clean_cover()
    await click_at(Vector2(1408,131))
    verify(host.view=="title" and not is_instance_valid(host.modal),"former bottle site is just cover art")
    for day in 5:
        j.state.day=day+1
        j.state.briefings={str(day+1):true}
        j.state.selected=""
        host._post_office_room(1)
        await wait_ready()
        await settle(.5)
        if day==0:
            await shot("chair")
            await click("SeaMail")
            await settle(.32)
            await shot("beach")
            verify(host.modal.is_processing() and host.modal.clock>0.0,"bottles move when opened from the postal toolbar")
            verify(is_instance_valid(node("Drift0")),"first bottle in the office")
            await click("Drift0")
            await settle(.42)
            await click("BottleNext")
            await settle(.52)
            verify(host.modal.opener.phase==2 and node("SeaMail").get_meta("unread")==1,"uncorking alone is not reading")
            await click("ShoreClose")
            verify(is_instance_valid(node("Drift0")),"close tab cancels a half-open letter")
            await key(KEY_ESCAPE)
            verify(not is_instance_valid(host.modal) and node("SeaMail").get_meta("unread")==1,"looking at water does not read mail")
        var arrivals:=[1,2,4,7,10]
        var sea=node("SeaMail")
        var settings=node("OpenSettings")
        verify(sea.size==settings.size and sea.position.y==settings.position.y and sea.get_rect().end.x+8==settings.position.x,"bottles use the slot next to settings")
        verify(sea.nameplate_texture==settings.nameplate_texture and sea.caption_size==settings.caption_size and sea.caption==("Bottles" if en else "漂流瓶"),"same paper, font and locale")
        verify(sea.get_node(sea.focus_neighbor_right)==settings,"keyboard follows the toolbar")
        verify(node("SeaMail")!=null and node("SeaMail").get_meta("unread")==arrivals[day],"unread on day "+str(day+1))
        if day==1:
            await click("SeaMail")
            await shot("two")
            await click("Drift2")
            await open_incoming(true)
            await settle(.2)
            await shot("letter3")
            await key(KEY_ESCAPE)
            await key(KEY_ESCAPE)
            verify(not is_instance_valid(host.modal) and node("SeaMail").get_meta("unread")==1,"second tide reaches town HUD")
        elif day==4:
            await click("SeaMail")
            await shot("many")
            var near_hull=node("Drift11").get_node("GlassAndSurf")
            var far_hull=node("Drift10").get_node("GlassAndSurf")
            var gap:Vector2=near_hull.global_position-far_hull.global_position
            verify(near_hull.front.shader==node("ShoreBreak").material.shader and far_hull.front.shader==near_hull.front.shader,"incoming glass uses moving shore for foreground waves")
            var motion:=0.0
            for tick in 7:
                await settle(.2)
                motion=maxf(motion,gap.distance_to(near_hull.global_position-far_hull.global_position))
            await shot("many2")
            print("SEA MOTION ",motion," clock ",host.modal.clock)
            verify(motion>2,"incoming bottles bob independently")
            await click("SeaNext")
            verify(is_instance_valid(node("Drift8")),"more than three arrivals")
            await click("SeaPrev")
            await click("ToggleSeaArchive")
            await settle(.28)
            await shot("album")
            await click("KeptLetter2")
            await settle(.32)
            await click("KeptNext")
            await settle(.28)
            verify(host.modal.reading==0 and host.modal.unread_count==10,"next kept sheet preserves unread")
            await shot("turnkept")
            await click("KeptPrevious")
            await settle(.28)
            await click("ReturnToTide")
            verify(host.modal.opened and node("KeptLetter2").has_focus(),"return to the same letter")
            await click("ShoreClose")
            await settle(.24)
            verify(node("SeaMail").has_focus(),"sea mail returns to the same toolbar slot")
        await click("WindowWritingChair")
        await settle(.4)
        if not verify(is_instance_valid(host.modal),"mounted day "+str(day+1)):quit(1);return
        var d=host.modal.desk
        verify(host.modal.context=="personal_compose" and is_instance_valid(d.folio),"personal day "+str(day+1))
        verify(not is_instance_valid(d.composer) and not is_instance_valid(d.tape_work) and d.stocks.is_empty(),"one active editor")
        var sea_button:Button=node("DeskSeaMail")
        verify(sea_button.size.x>=120 and sea_button.size.y>=112 and sea_button.position.y+sea_button.size.y<=126,
            "sea mail has a bigger button clear of the candle on day "+str(day+1))
        if day==0:
            await shot("personal")
            await press("DeskSeaMail")
            verify(is_instance_valid(node("Drift0")) and d.coast.audio==d.audio,"desk shore reuses audio")
            await key(KEY_ESCAPE)
            verify(not is_instance_valid(d.coast) and d.folio.closed,"return from shore to untouched sheet")
            await check_quill(d)
            await press("move")
            await tap(Vector2(1024,543))
            verify(d.front.tool=="type" and d.editor.has_focus(),"quill focuses writing")
            await tap(Vector2(1325,466))
            verify(is_instance_valid(d.modal) and is_instance_valid(node("Postage0")),"envelope opens postage")
            await key(KEY_ESCAPE)
            await settle(.18)
            verify(not is_instance_valid(d.modal) and d.draft().get("postage","")=="","leave blank stamp slot")
            await press("StationeryDrawer")
            await shot("stock")
            await press("Supply_cream")
            verify(not is_instance_valid(d.modal),"replace stock without a drawer")
            verify(d.folio.closed,"material book starts closed")
            await tap(Vector2(268,355))
            await settle(.33)
            verify(not d.folio.closed,"open mint cover")
            for k in 4:
                await tap(Vector2(506,246+k*66))
                verify(d.folio.section==k,"tab "+str(k))
                await shot("spread"+str(k))
            d.folio.turn(d.folio.picture_spreads())
            await settle(.4)
            await shot("extracts")
            await tap(Vector2(506,378))
            await drag(Vector2(448,610),Vector2(315,610))
            await settle(.3)
            verify(d.folio.spread==1,"page corner to Kandinsky")
            await shot("circles")
            await tap(Vector2(506,312))
            var magazine:=await print_center(d.folio,"aic_13606")
            if magazine==Vector2.INF:quit(1);return
            await tap(magazine)
            verify(d.front.item().get("id","")=="aic_13606","magazine on sheet")
            await press("Undo")
            await tap(Vector2(506,246))
            await edit(d)
            if not verify(not d.leaf().layers.is_empty(),"placed material available for cutting"):quit(1);return
            await more_cuts(d)
            var total:=0
            for section in d.folio.SETS:
                verify(section.size()%6==0,"complete print spread")
                total+=section.size()
            verify(total>=600,"200+ illustrated pages")
            await press("Typeface")
            await shot("typefaces")
            await press("SelectFace1")
            await settle(.2)
            verify(d.editor.has_focus() and d.leaf().face==1,"typeface and direct focus")
            await press("Stamps")
            var seen:Dictionary={}
            for section in 6:
                for n in 12:
                    var stamp_id:String=node("Postage"+str(n)).get_meta("postage_id")
                    verify(not stamp_id.begins_with("noto_") and not seen.has(stamp_id) and d.Post.texture(stamp_id)!=null,"collectible print "+stamp_id)
                    seen[stamp_id]=true
                await shot("stamps"+str(section+1))
                await press("NextStamps")
            verify(seen.size()==72 and d.Post.texture("noto_1f430")!=null,"six sheets and a legible legacy rabbit")
            await press("PrevStamps")
            await press("Postage0")
            verify(d.draft().get("postage","")=="cma_139866","new botanical plate attached")
            await press("Undo")
            await press("Stamps")
            await press("Postage0")
            verify(d.draft().get("postage","")=="post_1","first historical issue placed")
            await press("Undo")
            verify(d.draft().get("postage","")=="","stamp undo")
            await press("Redo")
            await shot("posted")
            verify(d.folio.texture("ph_piano-keys")==null and d.folio.texture("watercolor_1_0")==null,"no retired art")
            await tap(Vector2(506,246))
            await tap(Vector2(91,490))
            verify(d.front.item().get("id","").begins_with("cma_"),"museum clipping")
            await press("DeskPen")
            await shot("written")
            await press("CampaignFinish")
            verify(node("Bottle")!=null and node("Envelope")!=null and node("Keep")!=null,"letter has three visible destinations")
            await shot("review")
            await press("Export")
            await settle(.6)
            await press("Envelope")
            await settle(.3)
            await shot("fold")
            verify(is_instance_valid(d.packing),"envelope")
            await key(KEY_ESCAPE);await settle(.45)
            if not is_instance_valid(host.modal):quit(1);return
            await press("Envelope")
            await settle(.3)
            for k in 3:
                await key(KEY_ENTER)
                await settle(.54)
            verify(d.packing.postage_id=="post_1","postage carried into wax")
            verify(d.packing.stage=="WAX_SEAL" and d.packing.working.phase=="MATCH" and not d.packing.working.candle,"match first")
            verify(d.packing.working.wick_light()==0.0,"unlit wick leaves paper in natural light")
            await shot("match")
            await drag(Vector2(451,636),Vector2(160,461))
            verify(not d.packing.working.candle,"unstruck match does not light candle")
            await path_drag([Vector2(450,635),Vector2(400,635),Vector2(365,635),Vector2(310,635),Vector2(245,547),Vector2(160,461)])
            await settle(.4)
            verify(d.packing.working.candle and d.packing.working.phase=="PELLETS","mouse strike and light wick")
            verify(d.packing.working.wick_light()>.8,"after a strike the light reaches the wood")
            await shot("flame")
            var spoon=d.packing.working
            if en:
                await key(KEY_ENTER)
            else:
                await drag(spoon.grain_at(2),spoon.spoon,"wax-carry")
                verify(spoon.grain_index==2,"picked the right-hand pellet")
            await settle(.51)
            await shot("wax-cold")
            verify(spoon.pellets and spoon.heat==0,"cold wax waits for the candle")
            await drag(spoon.spoon,Vector2(156,458))
            verify(spoon.bowl_above_flame() and spoon.spoon.y+109<spoon.WICK.y-75,"spoon stays on flame tip")
            await shot("melting")
            await settle(.82)
            await shot("wax-half")
            var handle:=Vector2(285,0)
            await drag(spoon.spoon+handle,Vector2(459,227)+handle)
            var paused_heat:float=spoon.heat
            await settle(.37)
            verify(paused_heat>0 and paused_heat<1 and is_equal_approx(paused_heat,spoon.heat),"no extra melting off the flame")
            var restored=spoon.get_script().new(d.packing)
            restored.restore(spoon.serialize())
            verify(restored.wick_light()>.9,"restore a steady flame without a second ignition")
            verify(is_equal_approx(restored.heat,paused_heat) and restored.grain_index==spoon.grain_index,"a half-melted pellet survives a save")
            await shot("wax-paused")
            await drag(spoon.spoon+handle,Vector2(160,338)+handle)
            verify(spoon.bowl_above_flame(),"handle puts the bowl back over the flame")
            await settle(.56)
            await shot("wax-nearly")
            for tick in 60:
                if d.packing.working.phase=="POUR":break
                await settle(.1)
            if is_instance_valid(d.packing):
                print("WAX ",d.packing.stage," ",d.packing.working.phase)
                await shot("wax")
                await key(KEY_ENTER)
                for tick in 45:
                    if d.packing.working.phase=="STAMP":break
                    await settle(.1)
            if is_instance_valid(d.packing):
                await settle(.45)
                await shot("stamp")
                var hold:=InputEventKey.new()
                hold.keycode=KEY_ENTER;hold.pressed=true
                Input.parse_input_event(hold)
                await settle(1.25)
                var up:=hold.duplicate()
                up.pressed=false
                Input.parse_input_event(up)
                await settle(2.35)
            verify(not is_instance_valid(d.packing) and d.state.get("archive",[]).size()==1,"fold, insert, seal and file")
            if is_instance_valid(d.packing):d.step_back()
            await press("Bottle")
            await settle(.4)
            await shot("flat")
            await drag(Vector2(1034,514),Vector2(1034,478))
            await settle(.3)
            verify(d.bottle.phase==0 and d.bottle.progress<.01,"release short roll")
            for k in 3:
                if k==0:await drag(Vector2(1034,515),Vector2(1034,281))
                if k==1:await drag(Vector2(1041,332),Vector2(572,332))
                if k==2:await drag(Vector2(1123,516),Vector2(996,335))
                await settle(.86)
                verify(d.bottle.phase==k+1,"bottle gesture "+str(k))
                await shot("bottle"+str(k))
            await press("BottleNext")
            verify(d.state.get("archive",[]).size()>0,"bottle kept")
            await press("Bottle")
            await settle(.45)
            for i in 3:
                await press("BottleNext")
                await settle(1)
            verify(d.bottle.cork_seated and d.audio.last_clip=="cork_close","glass cork closure")
            await press("BottleSea")
            await settle(.75)
            await shot("shore")
            await settle(.65)
            await shot("swell")
            verify(is_instance_valid(node("ShoreBreak")) and d.bottle.floating.front.shader==node("ShoreBreak").material.shader,"outgoing glass uses moving shore for foreground waves")
            await press("ShoreLetters")
            verify(is_instance_valid(node("Drift0")),"can receive at launching spot")
            await key(KEY_ESCAPE)
            verify(d.bottle.at_sea and d.bottle.cork_seated and not d.bottle.released,"unsent bottle kept while checking tide")
            await drag(Vector2(703,533),Vector2(710,502))
            verify(not d.bottle.released,"short movement keeps the bottle")
            await press("ShoreBack")
            verify(not d.bottle.at_sea and not is_instance_valid(d.bottle.floating),"return to dry desk with bottle")
            await press("BottleSea")
            await settle(.55)
            await drag(Vector2(709,521),Vector2(744,393))
            await shot("waves")
            var previous_at:Vector2=d.bottle.floating.position
            var previous_size:float=d.bottle.floating.scale.x
            var lifted:=false
            var settled:=false
            var bend:=0.0
            for sample in 48:
                await settle(.10)
                var at:Vector2=d.bottle.floating.position
                lifted=lifted or at.y<previous_at.y-.2
                settled=settled or at.y>previous_at.y+.2
                bend=maxf(bend,absf(at.x-lerpf(702,939,d.bottle.distance)))
                verify(d.bottle.floating.scale.x<=previous_size+.001,"glass never pops forward")
                previous_size=d.bottle.floating.scale.x
                previous_at=at
                if sample in [3,10,16,23]:await shot("drift-"+str(sample))
            verify(lifted and settled and bend>24 and previous_size<.12,"bottle rides across a wave and recedes")
            await shot("adrift")
            verify(d.bottle.distance>=1.0,"bottle at sea")
            verify(d.state.archive.back().meta.get("adrift",false),"archived at sea")
            var before_read:=JSON.stringify(d.draft())
            verify(node("DeskSeaMail").get_meta("unread")==1,"outgoing bottle not counted as incoming")
            await press("ShoreLetters")
            await shot("receive")
            var blocked:=ProjectSettings.globalize_path("user://solmere_sea_mail.json.tmp")
            verify(DirAccess.make_dir_absolute(blocked)==OK,"isolate a tide log write failure")
            await press("Drift0")
            await open_incoming(false)
            verify(node("DeskSeaMail").get_meta("unread")==1,"unsaved reading stays unread")
            await press("ReturnToTide")
            verify(DirAccess.remove_absolute(blocked)==OK,"clear the isolated obstruction")
            await press("Drift0")
            await settle(.44)
            await shot("uncork")
            await drag(Vector2(941,340),Vector2(963,340))
            await settle(.32)
            verify(d.coast.opener.phase==3 and d.coast.opener.cork_seated,"return a short cork pull")
            await drag(Vector2(941,340),Vector2(1056,340))
            await settle(.3)
            await shot("drawout")
            var prepared=d.coast.card
            for attempt in 2:
                await drag(Vector2(610,340),Vector2(688,340))
                await settle(.18)
                verify(d.coast.card==prepared and d.coast.opener.phase==2 and d.coast.content.find_children("RolledEdge*","",true,false).size()==1,"short pull reuses the single scroll")
            verify(d.coast.opener.phase==2 and d.audio.last_clip=="cork_pop","physical cork release")
            await drag(Vector2(684,340),Vector2(1143,340))
            await settle(.28)
            await shot("unroll")
            verify(d.coast.opener.phase==1 and node("DeskSeaMail").get_meta("unread")==1,"rolled is unread")
            await drag(Vector2(1027,336),Vector2(1027,676),"opening")
            await settle(.3)
            await shot("received")
            verify(d.coast.hulls.size()==1 and d.coast.hulls[0].name=="UncorkedBottle" and d.coast.hulls[0].front.shader==d.coast.water.material.shader,"empty bottle remains in the same water")
            verify(is_instance_valid(node("SeaLetter")) and node("DeskSeaMail").get_meta("unread")==0,"read one bottle, clear one badge")
            var open_sheet:Control=node("SeaLetter")
            verify(open_sheet.scale.x>1.05 and open_sheet.position.y>18 and open_sheet.position.y+open_sheet.size.y*open_sheet.scale.y<694,"readable letter with air above and below")
            await press("ReturnToTide")
            await shot("empty")
            await press("ToggleSeaArchive")
            await shot("kept")
            await press("KeptLetter0")
            await settle(.32)
            verify(node("SeaLetter")!=null and node("IncomingBottle")==null and node("ReturnToTide")!=null,"read the saved sheet without resealing it")
            verify(node("DeskSeaMail").get_meta("unread")==0,"reread does not decrement count twice")
            await key(KEY_ESCAPE)
            await key(KEY_ESCAPE)
            verify(not is_instance_valid(d.coast) and d.bottle.released and JSON.stringify(d.draft())==before_read,"return to launch without touching private writing")
            await press("ShoreDone")
            await press("Edit")
            await press("Mail")
            await shot("mailbox")
            if d.state.get("archive",[]).size()>=2:
                await press("Read0")
                await shot("seal")
                verify(is_instance_valid(d.open_mail) and not d.ui.visible,"letter stays hidden behind the seal")
                if DisplayServer.get_name()!="headless":
                    var frame:Image=root.get_texture().get_image()
                    # Compare adjacent areas of desk just above the unopened envelope.
                    var row:=int(frame.get_height()*.21)
                    var wood:=frame.get_pixel(int(frame.get_width()*.34),row)
                    var above:=frame.get_pixel(int(frame.get_width()*.48),row)
                    verify(absf(wood.r-above.r)<.09,"unopened letter casts no loose page shadow")
                    var spare:=frame.get_pixel(int(frame.get_width()*.80),int(frame.get_height()*.54))
                    verify(absf(spare.r-wood.r)<.14,"no second envelope on the desk")
                await key(KEY_ESCAPE)
                verify(is_instance_valid(node("PrivateMailbox")) and not d.reading,"cancel unsealing returns to the mailbox")
                await press("Read0")
                await press("Unseal")
                await settle(.5)
                verify(d.ui.visible and d.reading and not is_instance_valid(d.open_mail),"unsealing reveals the archived letter")
                await press("Edit")
                await press("Mail")
            await press("Read"+str(d.state.archive.size()-1))
            await settle(.4)
            for k in 4:
                await press("BottleNext")
                await settle(.86)
                if k==0:verify(d.audio.last_clip=="cork_pop","recorded cork withdrawal")
            verify(d.reading and d.review and not is_instance_valid(d.bottle),"read")
            await press("Reply")
            verify(not d.reading and d.draft().has("reply_to"),"reply")
            var long_text:="风从海边吹来。Letters at sea. ".repeat(22)+"\n\n"+"Somewhere ".repeat(45)
            d.editor.insert_text_at_caret(long_text)
            await settle(.4)
            var joined:=""
            for piece in d.work().pages:joined+=piece.text
            verify(joined==long_text and d.work().pages.size()>1,"automatic pages, no lost text")
            verify(d.answer().text==long_text,"no new breaks in sent text")
            d.page_change(1,true)
            verify(d.answer().text==long_text+"\n","manual sheet retains its break")
            d.undo()
            d.undo()
            d.editor.insert_text_at_caret("Private reply")
            await settle(.2)
        else:
            verify(d.leaf().text=="Private reply","reply restored")
            if day==1:
                await press("CampaignFinish")
                await press("Bottle")
                await settle(.35)
                for step in 3:
                    await press("BottleNext")
                    await settle(.93)
                await press("BottleSea")
                await press("ShorePush")
                verify(d.bottle.released,"press to release with no swipe")
                await settle(4.85)
                await press("ShoreDone")
                await press("Edit")
            if day==4:
                await press("ResidentLetters")
                verify(not is_instance_valid(node("OfficeEnvelope_sea")),"no duplicate sea route among commissions")
                await press("TakeLetter")
                await settle(.3)
                verify(d.is_story_job() and is_instance_valid(d.composer) and is_instance_valid(d.tape_work),"commission tools available")
                await press("PersonalLetter")
                await settle(.3)
                verify(d.leaf().text=="Private reply" and not is_instance_valid(d.composer),"restore private desk after commission")
                var private_draft:=JSON.stringify(d.draft())
                d._find_reply("STILL")
                await settle(.24)
                verify(d.folio.section==5 and not d.folio.closed and JSON.stringify(d.draft())==private_draft,"resident clipping stays in folio")
                await press("DeskSeaMail")
                await press("Drift11")
                await open_incoming(false)
                await press("SeaScrap2")
                await settle(.4)
                verify(d.active_letter()==d.Letters.sea_letters[11].letter_id and d.draft().get("shared_word")=="SEA","keep a sea clipping")
                verify(d.leaf().layers.size()==1 and d.folio.eligible(d.leaf().layers[0].id),"sea scrap in current editor")
                await press("PersonalLetter")
                await settle(.34)
                verify(d.leaf().text=="Private reply","keep private draft separate")
                verify(d.state.shelved.get(d.Letters.sea_letters[11].letter_id,{}).get("shared_word","")=="SEA","sea reply remains on its own sheet")
        host.modal.request_close()
        await settle(.45)
    host._shop_room("bookstore")
    await settle(.6)
    host.stage.get_node("BookshopCounter").pressed.emit()
    await settle(.45)
    host.modal.go("mail",{"body":"From Maya"})
    await settle(.5)
    verify(host.modal.workshop.desk.leaf().text=="From Maya","bookshop route")
    await shot("shop")
    host.modal.workshop.leave()
    await settle(.35)
    verify(not host.modal.lib.data.outbox.is_empty(),"bookshop outbox")
    host._close()
    await settle(.6)
    var personal:=FileAccess.get_sha256("user://postal_writing_desk.json")
    j.state.day=5
    j.state.selected="somewhere"
    preload("res://tests/after_case_fixture.gd").ready_for_draft(j)
    j.state.evidence.performance="recording"
    j.state.briefings={"5":true}
    for dependency:String in j.event("somewhere").get("after",[]):
        j.state.events[dependency].done=true
        j.state.events[dependency].step=j.event(dependency).steps.size()
    host._post_office_room(1)
    await wait_ready()
    await settle(1)
    print("ROUTE ",j.token()," ",host.view," ",host.post_office_room_index)
    await click("OpenPostalDesk")
    await settle(2)
    print("MOUNT ",host.modal.get_path()," ",host.modal.get_script().resource_path)
    await shot("ending")
    verify(host.modal.name=="CampaignPaper" and node("LetterText")!=null and host.modal.office.desk.folio.visible,"shared campaign desk")
    await click("ForGrandma")
    node("LetterText").insert_text_at_caret("Dear Grandma, I will keep walking.")
    await settle(.35)
    await click("FinishWriting")
    await shot("ending-review")
    await click("CampaignFinish")
    await settle(1.55)
    await shot("plane")
    verify(host.view=="ending_still" and j.state.get("flight_pending",false),"flight launched")
    var retry:bool="--qa-landing-retry" in OS.get_cmdline_user_args()
    var temp_path:=ProjectSettings.globalize_path(j.path+".tmp")
    var sent:=FileAccess.get_sha256(j.path)
    if retry:verify(DirAccess.make_dir_absolute(temp_path)==OK,"block only the temporary file")
    verify(FileAccess.get_sha256("user://postal_writing_desk.json")==personal,"no cross-write")
    await settle(2.8)
    await key(KEY_ESCAPE)
    await settle(.4)
    await key(KEY_S)
    await settle(3)
    await shot("landing")
    if retry:
        await wait_ready()
        verify(not host.busy and host.view=="ending_still" and node("SaveFailureNotice")!=null,"landing error visible")
        verify(j.state.get("flight_pending",false) and FileAccess.get_sha256(j.path)==sent,"sent letter unchanged")
        await shot("landing-retry")
        var message:=node("LandingMessage") as Label
        if is_instance_valid(message):print("LANDING_MESSAGE ",message.get_global_rect()," ",message.get_visible_line_count()," ",message.is_visible_in_tree())
        verify(message!=null and message.is_visible_in_tree() and message.get_visible_line_count()==1 and message.get_parent().get_global_rect().encloses(message.get_global_rect()),"landing notice fits the paper")
        if DisplayServer.get_name()!="headless" and is_instance_valid(message):
            var frame:=root.get_texture().get_image()
            var scale_px:=Vector2(frame.get_size())/Vector2(1600,900)
            var box:=Rect2i(Rect2(Vector2(467,350)*scale_px,Vector2(666,95)*scale_px))
            var pixels:=0
            for y in range(box.position.y,box.end.y):
                for x in range(box.position.x,box.end.x):
                    if frame.get_pixel(x,y).get_luminance()<.54:pixels+=1
            verify(pixels>60,"visible explanatory ink above retry buttons")
        verify(DirAccess.remove_absolute(temp_path)==OK,"allow saving again")
    if retry and en:await click("RetryLanding")
    else:await key(KEY_ENTER)
    if retry:
        var deadline:=Time.get_ticks_msec()+8000
        while (host.view!="title" or host.busy) and Time.get_ticks_msec()<deadline:await process_frame
        verify(not host.busy and host.view=="title" and node("NewShift")!=null,"retry opens a playable title within eight real seconds")
    await settle(1)
    await settle(1.2)
    verify(host.view=="title" and j.state.finished and not j.state.get("flight_pending",false),"returned to title")
    if retry:
        var saved=load("res://scripts/campaign/five_day_state.gd").new()
        saved.path=j.path
        verify(saved.load_journey() and saved.state.finished and not saved.state.get("flight_pending",false),"completion survived restart")
        verify(node("SaveFailureNotice")==null and node("EndingReel")==null,"clean title after retry")
    verify_clean_cover()
    await shot("title")
    print("STATE ",host.view," ",j.token()," ",j.state.finished)
    print("DONE ",checks," ",errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

func verify_clean_cover()->void:
    verify(node("SeaMail")==null and get_nodes_in_group("SeaMailBadges").is_empty(),"cover has no bottle button or unread badge")
    var start:=node("NewShift")
    var leave:=node("QuitGame")
    if not verify(is_instance_valid(start) and is_instance_valid(leave),"original title buttons remain"):return
    verify(start.get_node(start.focus_previous)==leave and leave.get_node(leave.focus_next)==start,"focus wraps between start and exit")

func open_incoming(outside:bool)->void:
    await settle(.45)
    for step in 3:
        if outside:await click("BottleNext")
        else:await press("BottleNext")
        await settle(.84 if step==2 else .51)
    verify(is_instance_valid(node("ReturnToTide")) and node("SeaLetter").is_visible_in_tree(),"fully unrolled letter")

func tap(at:Vector2)->void:
    await click_at(at*1600/1440)

func press(id:String)->void:
    var b=node(id)
    if not verify(is_instance_valid(b) and b.is_visible_in_tree(),"visible "+id):return
    await tap(b.get_global_rect().get_center())

func drag(a:Vector2,b:Vector2,capture:="")->void:
    for i in 12:
        var e:InputEventMouse
        if i==0 or i==11:
            e=InputEventMouseButton.new()
            e.button_index=MOUSE_BUTTON_LEFT
            e.pressed=i==0
        else:e=InputEventMouseMotion.new()
        e.button_mask=0 if i==11 else 1
        e.position=root.get_final_transform()*(a.lerp(b,minf(i*.1,1))*1600/1440)
        e.global_position=e.position
        Input.parse_input_event(e)
        await process_frame
        if i==5 and not capture.is_empty():
            await shot(capture)
        if i==5 and capture=="opening":
            verify(node("SeaLetter").visible and node("SeaLetter").clip_contents,"paper follows hand halfway down")
            verify(absf(node("SeaLetter").lip.position.y-508)<5,"bottom of roll stays under the pointer")
            verify(node("DeskSeaMail").get_meta("unread")==1,"half-unrolled paper stays unread")
    await settle(.22)

func rapid_click(at:Vector2)->void:
    var p:=root.get_final_transform()*(at*1600/1440)
    var move:=InputEventMouseMotion.new()
    move.position=p;move.global_position=p
    Input.parse_input_event(move)
    for down in [true,false]:
        var edge:=InputEventMouseButton.new()
        edge.button_index=MOUSE_BUTTON_LEFT
        edge.pressed=down
        edge.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
        edge.position=p;edge.global_position=p
        Input.parse_input_event(edge)
        await process_frame

func keystroke(code:Key,letter:String)->void:
    for down in [true,false]:
        var event:=InputEventKey.new()
        event.keycode=code
        event.unicode=letter.unicode_at(0)
        event.pressed=down
        Input.parse_input_event(event)
        await process_frame

func interrupt_quill(d,escape:bool)->void:
    var start:=root.get_final_transform()*(Vector2(1024,543)*1600/1440)
    var end:=root.get_final_transform()*(Vector2(810,469)*1600/1440)
    var down:=InputEventMouseButton.new()
    down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true;down.button_mask=1
    down.position=start;down.global_position=start
    Input.parse_input_event(down)
    await process_frame
    var move:=InputEventMouseMotion.new()
    move.button_mask=1;move.position=end;move.global_position=end
    Input.parse_input_event(move)
    await process_frame
    verify(d.quill.held and d.quill.offset.length()>50,"quill follows a fast stroke")
    if escape:
        await shot("quill")
        await key(KEY_ESCAPE)
    else:
        d.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    var up:=down.duplicate() as InputEventMouseButton
    up.position=end;up.global_position=end;up.pressed=false;up.button_mask=0
    Input.parse_input_event(up)
    await process_frame
    verify(is_instance_valid(d) and not d.quill.held and d.front.tool=="move" and d.quill.offset==Vector2.ZERO,"interrupted pen returns without writing")

func check_quill(d)->void:
    var plus:Rect2=node("NewPage").get_global_rect()
    verify(plus.position.y>=d.PAGE.end.y+20 and plus.end.y<=810,"page button clear of paper and desk edge")
    verify(not node("DeskPen").get_global_rect().intersects(plus),"pen clear of page button")
    await press("move")
    await tap(Vector2(993,430))
    verify(d.front.tool=="move","clear corner beside feather is not a writing shortcut")
    await drag(Vector2(1024,543),Vector2(1098,109))
    verify(d.front.tool=="move" and not d.quill.held,"release off paper cancels")
    await interrupt_quill(d,true)
    await interrupt_quill(d,false)
    await tap(Vector2(1154,503))
    verify(d.address.has_focus(),"address focus before pen")
    var before:=Engine.get_process_frames()
    await rapid_click(Vector2(1005,648))
    await keystroke(KEY_A,"a")
    print("QUILL entry frames ",Engine.get_process_frames()-before)
    verify(d.leaf().text=="a" and d.address.text=="" and d.editor.has_focus(),"nib to first key on next frame")
    await press("move")
    await drag(Vector2(1052,473),Vector2(604,177))
    await keystroke(KEY_B,"b")
    verify(d.leaf().text=="ba","feather to first character")
    await rapid_click(plus.get_center())
    await keystroke(KEY_C,"c")
    verify(d.page_index()==1 and d.leaf().text=="c","type immediately on added page")
    verify(plus==node("NewPage").get_global_rect(),"add control stays put after first sheet")
    await shot("second")
    await rapid_click(node("PreviousPage").get_global_rect().get_center())
    await keystroke(KEY_D,"d")
    verify(d.leaf().text=="bad" and d.work().pages[1].text=="c","switch back and write on the right page")
    await rapid_click(node("NextPage").get_global_rect().get_center())
    verify(d.page_index()==1 and d.leaf().text=="c" and d.editor.has_focus(),"next page remains writable")
    for i in 8:
        if d.history.is_empty():break
        d.undo()
    verify(d.work().pages.size()==1 and d.leaf().text=="","undo writing and adding pages")
    await settle(.15)

func print_center(book,id:String)->Vector2:
    # The simulation clock can outrun real JPEG decoding under --fixed-fps.
    # Pick only a painted tile and require its own input mask to agree.
    var started:=Time.get_ticks_msec()
    while Time.get_ticks_msec()-started<3000:
        await RenderingServer.frame_post_draw
        for tile:Dictionary in book.tiles:
            if tile.id!=id:continue
            var local:Vector2=tile.pose.origin
            if not verify(book.hit(local)==id,"displayed print is interactive "+id):return Vector2.INF
            print("PRINT_READY ",id," ms=",Time.get_ticks_msec()-started," waiting=",book.waiting.size())
            return book.get_global_transform()*local
    verify(false,"missing print "+id+" in section "+str(book.section))
    return Vector2.INF

func edit(d)->void:
    await press("type")
    verify(d.editor.has_focus(),"writing without second click")
    var letter:=InputEventKey.new()
    letter.keycode=KEY_D;letter.unicode=68;letter.pressed=true
    Input.parse_input_event(letter)
    await process_frame
    var release:=letter.duplicate()
    release.pressed=false
    Input.parse_input_event(release)
    await settle(.15)
    verify(d.leaf().text=="D","real keystroke after Write")
    d.editor.insert_text_at_caret("ear Sea,\n今天有燕子飞过窗前。")
    await settle(.2)
    verify(d.leaf().text.begins_with("Dear"),"text")
    var clipping:=await print_center(d.folio,"aic_25825")
    if clipping==Vector2.INF:return
    await drag(clipping,Vector2(773,421))
    await shot("placed")
    if not verify(d.front.selected==0 and d.front.item().get("id","")=="aic_25825","real drag"):return
    await press("right")
    await press("larger")
    await press("cut")
    verify(d.front.tool=="box","cut starts framing without a second tool click")
    await shot("cut-armed")
    await tap(Vector2(773,421))
    verify(not d.front.pending.is_empty() and d.front.item().masks.is_empty() and not d.status.visible,"tap previews a reversible crop")
    await shot("cut-tap")
    await press("Cancel")
    verify(d.front.pending.is_empty() and d.front.item().masks.is_empty(),"back out of preview without an edit")
    await press("cut")
    await drag(Vector2(724,362),Vector2(820,487))
    await shot("cut")
    await press("Inside")
    verify(d.leaf().layers[0].masks.size()==1,"cut committed")
    await press("Undo")
    verify(d.leaf().layers[0].masks.is_empty(),"undo")
    await press("Redo")
    verify(d.leaf().layers[0].masks.size()==1,"redo")
    await press("ink")
    await drag(Vector2(681,539),Vector2(837,586))
    verify(d.leaf().layers.size()==2,"pen")
    await shot("art")
    await press("NewPage")
    await press("type")
    d.editor.insert_text_at_caret("Anne")
    await settle(.2)
    await press("PreviousPage")
    verify(d.work().pages.size()==2 and d.leaf().text.begins_with("Dear"),"two pages")

func more_cuts(d)->void:
    await press("move")
    await tap(Vector2(773,421))
    await press("cut")
    await press("free")
    # Return to exactly the same pixel. A closing edge is implicit.
    await path_drag([Vector2(746,399),Vector2(800,399),Vector2(800,445),Vector2(746,445),Vector2(746,399)])
    await settle(.3)
    await press("Outside")
    verify(d.leaf().layers[0].masks.size()==2,"reverse free cut")
    var paper:Dictionary=d.leaf().layers[0]
    verify(not d.front.touched_paper(paper,Vector2(-8,0),Vector2(8,0)),"a stroke inside the hole misses the print")
    var loop:=PackedVector2Array()
    for i in 501:loop.append(Vector2.from_angle(TAU*i/500.0)*100)
    var ring:PackedVector2Array=d.front.outline(loop,1.0)
    verify(ring.size()<=384 and ring.size()>=24 and Geometry2D.is_point_in_polygon(Vector2(0,98),ring),"slow curved cut stays round and fits the save")
    await shot("hole")
    await press("Undo")
    for tool in ["line","tear"]:
        await tap(Vector2(773,421))
        await press("cut")
        await press(tool)
        if tool=="line":
            await drag(Vector2(748,428),Vector2(799,415))
        else:
            await drag(Vector2(646,428),Vector2(898,415))
        await press("Both")
        verify(d.leaf().layers.size()==3,"two pieces "+tool)
        await shot(tool)
        await press("Undo")
    await press("type")


func path_drag(points:Array)->void:
    for i in points.size()+1:
        var e:InputEventMouse
        if i==0 or i==points.size():
            e=InputEventMouseButton.new()
            e.button_index=MOUSE_BUTTON_LEFT
            e.pressed=i==0
        else:e=InputEventMouseMotion.new()
        e.position=root.get_final_transform()*(points[mini(i,points.size()-1)]*1600/1440)
        e.global_position=e.position
        e.button_mask=0 if i==points.size() else 1
        Input.parse_input_event(e)
        await process_frame
        await settle(.07)
