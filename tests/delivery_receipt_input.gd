extends "res://tests/five_day_playthrough.gd"
const Solutions=preload("res://tests/five_day_state_smoke.gd")
## Actual production receipt, real routed keys/clicks and isolated checkpoint saves.
## Close routes must acknowledge once even before the arrival animation finishes.

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    DirAccess.make_dir_recursive_absolute(evidence)
    for locale:String in ["zh","en"]:
        await run_locale(locale)
    print("DELIVERY_RECEIPT_INPUT checks=%d failures=%d"%[checks,errors.size()])
    FileAccess.open(evidence+"receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":errors}))
    quit(0 if errors.is_empty() else 1)

func run_locale(locale:String)->void:
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var prefix:="user://qa/receipt-input/"+str(Time.get_ticks_usec())+"/"
    host.core.save_path=prefix+"legacy.json"
    host.preferences.path=prefix+"preferences.json"
    host.preferences.values.language=locale
    host.preferences.values.text_speed="instant"
    var journey=host.campaign.journey
    journey.path=prefix+"campaign.json"
    if not verify(journey.new_journey(),"new isolated "+locale+" journey"):
        host.queue_free();await process_frame;return
    while journey.token()!="mayor:4":
        var step:Dictionary=journey.current_step()
        if not verify(journey.submit(journey.token(),Solutions.solve(step),step.place).is_empty(),"checkpoint step "+journey.token()):
            host.queue_free();await process_frame;return
    verify(journey.give_bone("mayor:4","community_center"),"bone is handed over separately")
    journey.state.intro_seen=true
    journey.state.briefings={"1":true}
    journey.state.view="world"
    journey.state.location="community_center"
    var checkpoint:Dictionary=journey.state.duplicate(true)
    var cues:Array[String]=[]
    host.sound.cue_played.connect(func(kind:String,_sample:String):
        if kind=="stamp":cues.append(kind))
    for method:String in ["keyboard_signature","cross","continue","escape"]:
        host._close()
        journey.state=checkpoint.duplicate(true)
        journey.path=prefix+method+".json"
        verify(journey.save() and host.campaign.resume(),"resume "+locale+" "+method)
        await wait_ready()
        cues.clear()
        if method=="keyboard_signature":
            host.campaign.open_current()
            await settle(.2)
            var choice:=node("Choice_paw") as Button
            if not verify(choice!=null,"keyboard signature choice exists"):
                continue
            choice.grab_focus()
            await key(KEY_ENTER)
            verify(node("DeliveryReceipt")!=null,"one Enter signs without also putting the receipt away")
            await key(KEY_ESCAPE)
        else:
            verify(host.campaign.complete("mayor:4",{"choice":"paw"},"community_center").is_empty(),"saved signing opens receipt "+method)
            if method=="continue":
                for window_size:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440)]:
                    root.size=window_size
                    await settle(.36)
                    var paper := node("DeliveryReceiptPaper")
                    var header := node("DeliveryHeading")
                    var close := node("CloseDeliveryReceipt")
                    var action := node("DeliveryContinue")
                    var printed := node("DeliveryNextStep") as RichTextLabel
                    var bounds := paper.get_global_rect()
                    verify(bounds.get_center().is_equal_approx(Vector2(800,450)) and paper.size.x<=730 and paper.size.y<=365,"a compact receipt is centered at "+locale+str(window_size))
                    verify(bounds.grow(-16).encloses(close.get_global_rect()) and bounds.grow(-16).encloses(action.get_global_rect()),"close and keep are inset from the paper edge")
                    verify(not header.get_global_rect().intersects(close.get_global_rect()) and not printed.get_global_rect().intersects(action.get_global_rect()) and printed.get_content_height() <= printed.size.y,"the receipt ink fits without crossing actions")
                    verify(node("DeliveredEnvelope").get_meta("authored_role")=="cici_closed" and node("NanxingPawPrint")!=null,"keep the authored pink envelope and paw")
                    await shot("receipt_"+locale+"_"+str(window_size.x))
                root.size=Vector2i(1280,720)
            # Deliberately act before the 190ms arrival/stamp, using production input.
            if method=="escape":await key(KEY_ESCAPE)
            else:await click("CloseDeliveryReceipt" if method=="cross" else "DeliveryContinue")
        await settle(.35)
        verify(cues.size()==1,"exactly one acknowledgement stamp after "+locale+" "+method)
        verify(node("DeliveryReceipt")==null,"receipt put away through "+method)
        verify(journey.token()=="offer:0" and journey.state.events.mayor.done and journey.bone_count()==1,"signing unlocks the next letter without another visit "+method)
        var restored=load("res://scripts/campaign/five_day_state.gd").new()
        restored.path=journey.path
        verify(restored.load_journey() and not restored.delivery_record("mayor:4").is_empty() and restored.token()=="offer:0" and restored.state.evidence.has("receipt"),"closed receipt survives fresh load "+method)
        verify(is_instance_valid(host.walker) and host.walker.manual_enabled,"walking resumes after "+method)
    await host._save_to_title()
    await settle(.2)
    await resume_from_cover()
    await wait_ready()
    verify(journey.token()=="offer:0" and node("DeliveryReceipt")==null,"Continue resumes the next letter without replaying delivery")
    var receipts:Dictionary={}
    var marks:Dictionary={}
    var history:String=host.campaign._letter_history(locale=="en",marks,receipts)
    verify(receipts.has("mayor") and not marks.has(-2) and history.contains("Star South" if locale=="en" else "南星"),"paw print is filed among completed deliveries")
    await key(KEY_B)
    verify(not host._bag_entries.any(func(entry:Dictionary)->bool:return entry.id=="mayor"),"no pending receipt in the bag")
    await key(KEY_ESCAPE)
    await settle(1.6)
    verify(host.campaign._task_summary().contains("red flyer" if locale=="en" else "红纸"),"the slip directs Anne to fresh mail")
    await shot("after-paw-"+locale)
    if await open_current():
        verify(node("LetterHandling")==null and node("ReceiptLens")==null and journey.token()=="offer:0" and journey.state.events.offer.collected,"the next item is the red flyer, not the signed receipt")
        verify(cues.size()==1 and node("DeliveryReceipt")==null,"no repeat celebration")
        await shot("next-flyer-"+locale)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
