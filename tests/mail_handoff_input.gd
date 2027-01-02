extends "res://tests/round_guidance_input.gd"
## Short, input-driven regressions. The uninterrupted five-day run is separate.
const Solve = preload("res://tests/five_day_state_smoke.gd")
const Print = preload("res://scripts/campaign/authored_mail.gd")
const State = preload("res://scripts/campaign/five_day_state.gd")
var heard: Array[String] = []
var en := false
var slot := "user://qa/handoff/round.json"

func run() -> void:
    if "letter-office-qa" not in OS.get_user_data_dir():
        quit(2)
        return
    root.unfocusable = true
    en = "--english" in OS.get_cmdline_user_args()
    root.mode = Window.MODE_WINDOWED
    root.content_scale_size = Vector2i(1600,900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size = Vector2i(960,540) if en else Vector2i(1280,720)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    host.preferences.values.language = "en" if en else "zh"
    host.preferences.values.text_speed = "instant"
    host.core.save_path = "user://qa/handoff/world.json"
    host.preferences.path = "user://qa/handoff/options.json"
    host.core.new_game()
    var j = host.campaign.journey
    j.path = slot
    verify(j.new_journey(),"fresh private slot")
    j.state.intro_seen = true
    fresh = j.state.duplicate(true)
    host.sound.cue_played.connect(func(cue:String,_sample:String):heard.append(cue))
    await _early_flyer()
    await _sealed_packet()
    await _later_mornings()
    await _signed()
    await _five_days()
    print("HANDOFF ",checks," errors ",errors)
    await retire_fixture()
    quit(0 if errors.is_empty() else 1)

func _room(id:String, index:int, collected:bool) -> void:
    host._close()
    host.campaign.journey.path = slot
    setup_step(id,index,collected)
    var j = host.campaign.journey
    j.state.events.grandmother.done = true
    j.state.events.grandmother.step = 4
    j.state.erase("private_opening")
    j.state.minute = 600
    host._post_office_room(0)
    await wait_ready()
    await settle(.35)
    verify(j.save(),"checkpoint "+id)
    heard.clear()

func _chosen() -> String:
    if host._bag_selected_index < 0 or host._bag_selected_index >= host._bag_entries.size():return ""
    return host._bag_entries[host._bag_selected_index].id

func _early_flyer() -> void:
    await _room("mayor",1,true)
    var j = host.campaign.journey
    var flyer := host.stage.get_node_or_null("CounterMailPile/DeskLetter_offer") as Button
    if not verify(flyer!=null,"flyer on wood"):return
    await click_at(flyer.get_global_transform()*(flyer.size*.5))
    var desk:Control = host.modal
    if not verify(is_instance_valid(desk) and desk.name=="DailyMailDesk","select the envelope at a distance"):return
    verify(root.gui_get_focus_owner()==desk.get_node("DeskLetter_offer"),"same envelope under Enter")
    await key(KEY_ENTER)
    await settle(.6)
    if not verify(is_instance_valid(host.modal) and host.modal.name=="CampaignPaper","Enter takes it once"):return
    if node("EvidenceFolio"):await key(KEY_ESCAPE)
    await key(KEY_ESCAPE)
    verify(node("SetAsideMail")!=null and node("FiledInBag")==null and not j.work("offer").get("pocketed",false),"putting it down never checks an address")
    verify(not heard.has("task_check") and host.campaign.mailbag_note("offer").is_empty(),"no pencil check or invented evidence for an uninspected exterior")
    await shot("01-aside")
    await key(KEY_B)
    await settle(.25)
    if not verify(_chosen()=="offer" and j.token()=="mayor:1","bag opens to the flyer without selecting a new appointment"):return
    verify(node("SetAsideMail")==null and node("ReturningPost")==null,"bag interrupts the transition immediately")
    await key(KEY_ENTER)
    await settle(.4)
    if node("EvidenceFolio"):await key(KEY_ESCAPE)
    if not verify(node("CampaignPaper")!=null and host.modal.waiting_mail,"continue the unfinished exterior from its slot"):return
    await inspect_detail()
    if not await click("CampaignFinish"):return
    await settle(.35)
    verify(_chosen()=="offer" and node("FiledInBag")==null and j.work("offer").get("pocketed",false),"back to the bag in place")
    verify(not host.campaign.mailbag_note("offer").is_empty(),"the mark is legible without taking the flyer out again")
    await shot("02-evidence")
    await key(KEY_ESCAPE)
    await _room("mayor",1,true)
    heard.clear()
    if not await check_early_flyer():return
    verify(heard.count("letter_slide")==1,"one storage cue")
    await key(KEY_B)
    await settle(.25)
    verify(_chosen()=="offer","most recent mail wins over the route")
    var saved = State.new()
    saved.path = slot
    verify(saved.load_journey() and saved.token()=="mayor:1" and not saved.state.events.offer.done,"reopen preserves appointment")
    await key(KEY_ESCAPE)

func _sealed_packet() -> void:
    await _room("returned_mayor",0,false)
    var j = host.campaign.journey
    var start:String = j.token()
    host.campaign.approach_sorting_counter("food_application")
    await settle(.35)
    var desk:Control = host.modal
    var item := desk.get_node_or_null("DeskLetter_food_application") as Button
    var other := desk.get_node_or_null("DeskLetter_cat_letter") as Button
    if not verify(item!=null and other!=null and root.gui_get_focus_owner()==item,"second morning, chosen sealed application"):return
    var before := other.get_global_transform()
    await shot("03-pile")
    var hash_before:=FileAccess.get_sha256(slot)
    j.path = slot+"/blocked.json"
    await key(KEY_ENTER)
    await settle(.6)
    j.path = slot
    verify(host.modal==desk and item.is_inside_tree() and not item.picked_up and not j.state.events.food_application.get("collected",false),"failed save puts the original back")
    verify(hash_before==FileAccess.get_sha256(slot) and not heard.has("letter_slide") and node("FiledInBag")==null,"failed write stays silent about success")
    host._clear_save_problem()
    item.grab_focus()
    var actual_face:=item.get_node("LetterFace")
    heard.clear()
    await key(KEY_ENTER)
    verify(node("ReturningPost")!=null and actual_face.get_parent()==node("ReturningPost"),"the same sheet leaves the wood, including any writing")
    await settle(.055)
    await shot("04-packet")
    await settle(.58)
    if not verify(host.modal==desk and is_instance_valid(other) and not desk.has_node("DeskLetter_food_application"),"no counter replacement for sealed mail"):return
    verify(other.get_global_transform().is_equal_approx(before) and root.gui_get_focus_owner()==other,"nearest remaining item keeps its place and inherits focus")
    verify(j.token()==start and j.state.events.food_application.collected and j.state.events.food_application.choices.is_empty(),"no invented clue or changed route")
    verify(heard.count("paper_touch")==1 and heard.count("letter_slide")==1 and not heard.has("paper_stop"),"lift and stow, no rejection sound")
    verify(node("FiledInBag")!=null,"receipt stays in the current view")
    await shot("05-remaining")
    await key(KEY_B)
    await settle(.25)
    verify(_chosen()=="food_application","open B directly at the counter without closing it first")
    await shot("06-packet-bag")

func _later_mornings() -> void:
    var j=host.campaign.journey
    for pair:Array in [["war_letter","blank"],["visible","old_quarrel"],["solmere","music_home"]]:
        var first:String=pair[0]
        var other:String=pair[1]
        await _room(first,0,false)
        var before:String=j.token()
        var minute:int=j.state.minute
        var distant:=host.stage.get_node_or_null("CounterMailPile/DeskLetter_"+other) as Control
        if not verify(distant!=null,other+" in this day's batch"):return
        await click_at(distant.get_global_transform()*(distant.size*.5))
        var desk:Control=host.modal
        if not verify(is_instance_valid(desk) and root.gui_get_focus_owner()==desk.get_node_or_null("DeskLetter_"+other),other+" leads to the same sheet"):return
        await key(KEY_ENTER)
        await settle(.45)
        if other=="music_home":
            verify(host.modal==desk and node("FiledInBag")!=null and heard.count("letter_slide")==1,"card stays sealed until the lookout")
        else:
            if not verify(node("CampaignPaper")!=null and host.modal.waiting_mail,other+" can only check outside"):return
            if node("EvidenceFolio"):await key(KEY_ESCAPE)
            await key(KEY_ESCAPE)
            verify(node("SetAsideMail")!=null and node("FiledInBag")==null and not heard.has("letter_slide"),other+" no early success")
        await shot("later-"+other)
        await key(KEY_B)
        await settle(.25)
        verify(_chosen()==other and j.token()==before and j.state.minute==minute,other+" stays within easy reach without time travel")
        verify(j.state.events[other].collected and j.state.events[other].choices.is_empty() and not j.work(other).get("pocketed",false),other+" nothing written on the player's behalf")
        await key(KEY_ESCAPE)

func _signed() -> void:
    host._close()
    var j = host.campaign.journey
    j.path = slot
    if not verify(j.new_journey(),"fresh signature checkpoint"):return
    for index in 12:
        if j.token()=="mayor:4":break
        var step:Dictionary = j.current_step()
        if not verify(j.submit(j.token(),Solve.solve(step),step.place).is_empty(),"approach signature "+j.token()):return
    if not verify(j.give_bone("mayor:4","community_center"),"hand over one bone"):return
    j.state.intro_seen = true
    j.state.briefings = {"1":true}
    j.state.view = "world"
    j.state.location = "community_center"
    if not verify(j.save() and host.campaign.resume(),"return to the community centre"):return
    await wait_ready()
    heard.clear()
    if not verify(host.campaign.complete("mayor:4",{"choice":"paw"},"community_center").is_empty(),"paw signed"):return
    await settle(.43)
    await shot("07-receipt")
    if not await click("DeliveryContinue"):return
    verify(host.modal==null and host.walker.manual_enabled and node("DeliveryReceipt")==null,"control returns on the same input")
    verify(node("ReturningPost")!=null and node("SignedCopy")!=null and node("DeliveryContinue")==null,"only ink and stock travel with the receipt")
    await shot("08-file")
    await settle(.55)
    verify(node("ReturningPost")==null and heard.count("stamp")==1 and not j.delivery_record("mayor:4").is_empty(),"one stamp and one record")
    await shot("09-route")
    var reviewed:Dictionary=j.state.duplicate(true)
    var readback:=preload("res://scripts/campaign/delivery_receipt.gd").new()
    var overlay:Control=host._overlay(false)
    overlay.add_child(readback)
    readback.size=Vector2(1600,900)
    readback.configure(host,j.delivery_record("mayor:4"),1)
    readback.acknowledged.connect(func():host._close())
    heard.clear()
    if not await click("CloseDeliveryReceipt"):return
    verify(host.modal==null and node("ReturningPost")==null and not heard.has("stamp") and j.state==reviewed,"a filed copy cannot issue a second receipt")

func _five_days() -> void:
    var c = host.campaign
    var j = c.journey
    var days:Dictionary = {}
    for token:String in c.BAG_CHECKS:
        var id:=token.get_slice(":",0)
        var day:int = j.event(id).day
        days[day] = true
        var role:=Print.sealed_for(id)
        # Stand in for the already open sheet in this presentation-only pass.
        var paper:=Print.place(host.stage,role,Rect2(480,310,540,302))
        var before:Dictionary = j.state.duplicate(true)
        var bag:=node("OpenBag")
        var rect:=bag.get_global_rect()
        c.mail_kept(id)
        var motion:=node("ReturningPost")
        if not verify(motion!=null and motion.get_child_count()>0,token+" uses the actual stock"):return
        paper.queue_free()
        var first:=motion.position.distance_to(rect.get_center())
        await settle(.13)
        if not verify(is_instance_valid(motion),token+" gesture"):return
        verify(motion.position.distance_to(rect.get_center())<first and motion.mouse_behavior_recursive==Control.MOUSE_BEHAVIOR_DISABLED,token+" travels without a hit target")
        if id in ["mayor","blank","music_home"]:await shot("10-"+id)
        await settle(.12)
        if is_instance_valid(motion) and motion.get_child_count()>0:
            var mail:Control=motion.get_child(0)
            for target:String in ["OpenCamera","OpenRecorder"]:
                verify(not node(target).get_global_rect().intersects(mail.get_global_rect()),token+" stays below "+target)
        await settle(.29)
        verify(rect==bag.get_global_rect() and j.state==before and node("FiledInBag")!=null,token+" unchanged save, hitbox and visible caption")
    verify(days.size()==5,"all five days have their own material")
    host.preferences.values.reduced_motion = true
    heard.clear()
    c.mail_kept("offer")
    await settle(.16)
    var slip:=node("FiledInBag") as Label
    verify(slip!=null and slip.modulate.a==1 and node("ReturningPost").get_child_count()==0 and heard.count("letter_slide")==1,"reduced motion keeps a static acknowledgement")
    await shot("11-still")
    await key(KEY_B)
    await settle(.2)
    verify(node("FiledInBag")==null and node("ReturningPost")==null,"another action immediately clears the acknowledgement")
