extends "res://tests/five_day_playthrough.gd"

const Paper = preload("res://scripts/campaign/campaign_paper.gd")
var mix_capture:AudioEffectCapture
var mix_peak:=0.0
var mix_frames:=0
const VISITS := {
    2: ["tarot_damage", 1, "tarot_shop"],
    3: ["maya_fracture", 0, "bookstore"],
    4: ["rae", 1, "lookout"],
    5: ["performance", 1, "lookout"],
}

func click_at(point:Vector2)->void:
    var move:=InputEventMouseMotion.new()
    move.position=point
    move.global_position=point
    root.push_input(move,true)
    await process_frame
    for pressed:bool in [true,false]:
        var button:=InputEventMouseButton.new()
        button.position=point
        button.global_position=point
        button.button_index=MOUSE_BUTTON_LEFT
        button.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
        button.pressed=pressed
        root.push_input(button,true)
        await process_frame
    await settle()

func show_card(index:int) -> Control:
    var journey=host.campaign.journey
    journey.state.events.music_found.step=index
    var paper:=Paper.new()
    host.modal=paper
    host.add_child(paper)
    paper.size=Vector2(1600,900)
    paper.configure(host.campaign,journey.current_step())
    return paper

func check_visit(day:int,event_id:String,index:int,place:String)->void:
    host._close()
    var journey=host.campaign.journey
    journey.state.day=day
    for need:String in journey.event(event_id).get("after",[]):
        journey.state.events[need].done=true
        journey.state.events[need].step=journey.event(need).steps.size()
    journey.state.events[event_id].done=false
    journey.state.events[event_id].step=index
    journey.state.selected=event_id
    host.core.state.minute=740
    if place in host.SHOP_INTERIORS:host._shop_room(place)
    else:
        host.core.state.location=host.campaign._district(place)
        host._world(place)
        host.walker.foot.x=host.campaign._anchor(place)
    await settle(.5)
    var step:Dictionary=journey.current_step()
    if not verify(step.get("place")==place and host.campaign.at(place),"day %d at %s"%[day,place]):return
    host.campaign._show_next_step(step)
    await settle(.4)
    if not verify(not is_instance_valid(host.modal),"day %d waits for input at %s"%[day,place]):return
    if not await click("CampaignInteract"):return
    verify(is_instance_valid(host.modal) and host.modal.get("expected_token")=="%s:%d"%[event_id,index],
        "day %d opens the actual next task with input"%day)
    await shot("day-%d-visit"%day)

func _turn_claim(open:bool)->bool:
    if not await click("DayFiveMusicCardFold"):return false
    if not await wait_for_table_write("music card hinge"):return false
    var face:=node("Authored_music_open" if open else "Authored_music_folded")
    return verify(is_instance_valid(face) and host.modal.unfolded_music_card==open,
        "the saved hinge and visible face agree")

func _open_claim()->Paper:
    var claim:=Paper.new()
    host.modal=claim
    host.add_child(claim)
    claim.size=Vector2(1600,900)
    claim.configure(host.campaign,host.campaign.journey.current_step())
    return claim

func run() -> void:
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var english:="--english" in OS.get_cmdline_user_args() or OS.get_environment("CARD_TEST_LANG")=="en"
    var width:=1920 if english else 1280
    root.size=Vector2i(width,width*9/16)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    if OS.get_cmdline_user_args().has("--check-mix-peak"):
        mix_capture=AudioEffectCapture.new()
        AudioServer.add_bus_effect(0,mix_capture)
        process_frame.connect(measure_mix_peak)
    host.preferences.values.language="en" if english else "zh"
    var journey=host.campaign.journey
    var saved: String="user://qa/music-%d/campaign.json"%Time.get_ticks_usec()
    journey.path=saved
    host.core.save_path=saved.get_base_dir()+"/world.json"
    host.preferences.path=saved.get_base_dir()+"/preferences.json"
    verify(journey.new_journey(),"create isolated save")
    host.core.new_game()
    # Each unrelated street visit can run cold to keep its textures separate
    # from the full, two-checkpoint card replay.
    for arg:String in OS.get_cmdline_user_args():
        if not arg.begins_with("--visit-day="):continue
        var day := int(arg.trim_prefix("--visit-day="))
        if not VISITS.has(day):
            quit(2)
            return
        var visit: Array = VISITS[day]
        await check_visit(day,visit[0],visit[1],visit[2])
        await report("CAMPAIGN_VISIT day=%d " % day)
        return
    journey.state.events.xanni.step=journey.event("xanni").steps.size()
    journey.state.events.xanni.done=true
    journey.state.briefings={"1":true}
    journey.state.selected="music_found"
    host.core.state.location="chess_stall"
    host._world("chess_stall")
    await settle(.35)
    var anchor:float=host.campaign._anchor("chess_stall")
    host.walker.foot.x=anchor+1450
    await settle(.85)
    verify(not host.campaign.music.playing,"the card is silent beyond the hearing radius")
    host.walker.foot.x=anchor+610
    await settle(.45)
    var far_gain:float=host.campaign.street_music_gain
    verify(not host.campaign.interact_here(true),"hearing alone never starts a walk or reveals the card")
    verify(far_gain>0.0 and host.campaign.music.playing,"audible kaiju cue at a distance")
    verify(is_equal_approx(host.campaign.music.volume_db,linear_to_db(far_gain)+2.0),"street cue is two decibels louder without changing rolloff")
    host.walker.foot.x=anchor+196
    await settle(.55)
    verify(host.campaign._short_task(host.campaign._task_summary())==host._tr("拾起地上的贺卡","Pick up the card"),"the slip and E agree at the edge of the chess stop")
    verify(host.campaign.street_music_gain>far_gain*2.0,"the sound grows with proximity")
    verify(not host.campaign.interact_here(),"cannot pick up the card from out of reach")
    host.campaign._show_next_step(journey.current_step())
    await settle(.2)
    verify(not is_instance_valid(host.modal),"a street follow-up waits for the real object")
    verify(journey.validate(journey.current_step(),{"found":true})!="","the campaign rejects a pickup without the sound evidence")
    host.walker.foot.x=anchor-62
    await settle(.35)
    verify(is_instance_valid(node("DroppedMusicCard")),"the supplied cover is on the pavement")
    await shot("ground-before-pickup")
    var ground:=node("DroppedMusicCard")
    var button:=node("CampaignInteract") as Button
    button.grab_focus()
    await settle(.18)
    verify(ground.edge_lift>.95,"keyboard focus lifts the free paper edge")
    button.release_focus()
    host.walker.foot.x=anchor-212
    await settle(.35)
    button=node("CampaignInteract") as Button
    var point:=button.get_global_rect().get_center()
    var move:=InputEventMouseMotion.new()
    move.position=point
    root.push_input(move,true)
    await settle(.20)
    verify(ground.edge_lift>.95,"hover exposes the paper edge")
    await shot("ground-hover")
    var press:=InputEventMouseButton.new()
    press.position=point
    press.button_index=MOUSE_BUTTON_LEFT
    press.button_mask=MOUSE_BUTTON_MASK_LEFT
    press.pressed=true
    root.push_input(press,true)
    await settle(.18)
    verify(ground.edge_lift<.05 and not ground.lifting,"press lays the paper edge flat")
    press.pressed=false
    press.button_mask=0
    root.push_input(press,true)
    await process_frame
    verify(not is_instance_valid(host.modal),"a distant click starts the approach")
    var deadline:=Time.get_ticks_msec()+5000
    while not is_instance_valid(host.modal) and Time.get_ticks_msec()<deadline:await process_frame
    verify(absf(host.walker.foot.x-anchor)>20.0 and absf(host.walker.foot.x-anchor)<102.0,"Anne stops beside the paper")
    var street:Control=host.modal
    if not verify(is_instance_valid(street) and node("MusicCardFold")!=null,"clicking the ground card opens the held card"):
        quit(1)
        return
    verify(street.finish_button.disabled and not street.unfolded_music_card and not host.campaign.music.playing,
        "pickup stops the street sound and the closed card waits for a hand")
    var mechanism:=node("Authored_music_folded")
    var fold:=node("MusicCardFold") as Button
    fold.grab_focus()
    verify(fold.get_theme_stylebox("focus") is StyleBoxEmpty and mechanism.modulate.r>1.0,"focus follows card ink without a rectangle")
    verify(not street.finish_button.visible,"no premature collection prompt")
    await shot("roadside-focus")
    await click("MusicCardFold")
    verify(street.unfolded_music_card and street.card_player.playing and street.finish_button.disabled,
        "opening the card doesn't collect it before the roar")
    verify(street.card_player.stream is AudioStreamWAV and is_equal_approx(street.card_player.stream.get_length(),8.0),
        "the card plays the eight-second Monster Battle Sounds excerpt")
    # The audio mixer runs in wall time even with --fixed-fps.
    var deadline_ms:=Time.get_ticks_msec()+1300
    while street.card_player.playing and street.card_player.get_playback_position()<=.2 and Time.get_ticks_msec()<deadline_ms:
        await process_frame
    print("PARTIAL_CUE_SECONDS ",street.card_player.get_playback_position())
    verify(street.card_player.playing and street.card_player.get_playback_position()>.2,"the short cue advances in engine")
    verify(street.finish_button.disabled,"a partial cue does not count")
    await click("MusicCardFold")
    verify(street.finish_button.disabled and not street.answer.has("card_listened"),"closing early leaves the sound unrecorded")
    await click("MusicCardFold")
    await wait_for_card_cue("CampaignFinish")
    verify(street.finish_button.visible and not street.finish_button.disabled and street.answer.get("card_listened",false),"the heard roar unlocks the pickup")
    verify(is_equal_approx(mechanism.opening,1.0),"first lift reaches its open pose")
    verify(node("CardEcho")!=null and node("EchoHole0")==null and street.notice.text.is_empty(),
        "day one plays the same contours, with no answer text or test")
    await shot("roadside-open")
    await click("MusicCardFold")
    verify(not street.unfolded_music_card and not street.card_player.playing,"closing the original card stops playback")
    verify(mechanism.opening > 0.0 and mechanism.opening < 1.0,"closing passes through a partial fold")
    await shot("roadside-half")
    await settle(.5)
    verify(is_equal_approx(mechanism.opening,0.0),"closing recovers the same drawn cover")
    await shot("roadside-folded")
    street.request_close()
    await settle()
    verify(is_instance_valid(node("DroppedMusicCard")) and node("DroppedMusicCard").is_visible_in_tree(),"cancel restores the card on the street")
    host.walker.foot.x=anchor-245
    await settle(.15)
    await key(KEY_E)
    var approach_limit:=Time.get_ticks_msec()+5000
    while not is_instance_valid(host.modal) and Time.get_ticks_msec()<approach_limit:await process_frame
    verify(absf(host.walker.foot.x-anchor)<host.campaign.CARD_PICKUP_DISTANCE,"E walks into reach before the restored card opens")
    street=host.modal
    if not verify(is_instance_valid(street) and node("MusicCardFold")!=null,"E picks up the restored card"):
        quit(1)
        return
    verify(node("Authored_music_folded")!=null and not street.card_player.playing,"street revisit restores folded artwork and silence")
    await click("CampaignFinish")
    verify(int(journey.state.events.music_found.step)==1 and journey.state.evidence.has("music_card"),
        "picking up on day one records and advances the same object")
    verify(not host.campaign.music.playing and node("DroppedMusicCard")==null,"street emitter and discarded prop are removed")
    var paper=show_card(1)
    verify(node("Authored_music_open")!=null and paper.card_player.playing,"counter opens on the same original stock")
    var open_width:float=node("Authored_music_open").size.x
    await shot("card-open")
    var blocker:=FileAccess.open(saved.get_base_dir()+"/block",FileAccess.WRITE)
    blocker.close()
    journey.path=saved.get_base_dir()+"/block/campaign.json"
    var checkpoint: String=FileAccess.get_sha256(saved)
    await click("PageNext")
    verify(paper.page==0 and node("Authored_music_open")!=null and paper.card_player.playing,"failed turn preserves visible page and playing hinge")
    await inspect_detail()
    verify(paper.answer.seen.is_empty() and paper.finish_button.disabled and not paper.notice.text.is_empty(),"failed observation keeps a retryable error and no finding")
    verify(FileAccess.get_sha256(saved)==checkpoint and journey.work("music_found").get("answer",{}).get("seen",[]).is_empty(),"no uncommitted finding in memory or on disk")
    journey.path=saved
    await inspect_detail()
    verify(0 in paper.answer.seen,"the same observation can be retried")
    await click("PageNext")
    await settle(.45)
    verify(node("Authored_music_folded")!=null and paper.page==1 and not paper.card_player.playing,"back of the real folded envelope is silent")
    verify(paper.notice.text.is_empty(),"retry clears the storage warning")
    verify(is_equal_approx(open_width,node("Authored_music_folded").size.x),"folding preserves the card width")
    var closed_face:=node("Authored_music_folded")
    var ink_box:Rect2=closed_face.get_global_transform()*closed_face.closed_bounds()
    verify(ink_box.size.x>275 and ink_box.end.y+6<=node("PagePrevious").get_global_rect().position.y,"the larger painted cover clears its hinge tab")
    await shot("card-folded")
    await inspect_detail()
    verify(not paper.finish_button.disabled,"both physical sides observed")
    paper.request_close()
    await settle()
    paper=show_card(1)
    verify(paper.page==1 and not paper.card_player.playing and node("Authored_music_folded")!=null,"return to the last examined side")
    verify(is_equal_approx(paper.card_player.volume_db,-11.0),"counter card playback gains two decibels")
    paper.request_close()
    await settle()
    var current_token:String=journey.token()
    journey.state.evidence.music_card=host._tr("路边捡到一张会响的贺卡，未写收件人。","A musical card found by the road, with no one named on it.")
    host._bag("campaign:music_card",false,true)
    await settle()
    var slot:Button=host._bag_slots[host._bag_selected_index]
    slot.grab_focus()
    await key(KEY_ENTER)
    verify(is_instance_valid(node("KeptCardFold")),"mailbag opens the actual carried card")
    var carried_card:=node("Authored_music_folded")
    await click("KeptCardFold")
    await settle(.55)
    verify(is_equal_approx(carried_card.opening,1.0) and host.modal._music.playing,"mailbag uses the same moving card and licensed track")
    await shot("mailbag-open")
    await click("KeptCardFold")
    await settle(.35)
    verify(is_equal_approx(carried_card.opening,0.0) and not host.modal._music.playing,"mailbag folds back to the silent cover")
    verify(journey.token()==current_token,"reopening the card from the bag does not advance the story")
    await key(KEY_ESCAPE)
    verify(host.modal.name=="CampaignSatchel","Esc restores the same mailbag")
    for day in [2,3,4]:
        journey.state.day=day
        host._bag("campaign:music_card",false,true)
        await settle()
        var item:Button=host._bag_slots[host._bag_selected_index]
        item.grab_focus()
        await key(KEY_ENTER)
        await click("KeptCardFold")
        var bag_view:Control=host.modal
        verify(is_instance_valid(bag_view) and bag_view._music.playing and bag_view._music.stream==host.campaign.MUSIC_CARD_TRACK,"same bag card on day %d"%day)
        verify(is_equal_approx(bag_view._music.volume_db,-16.0),"bag replay gains two decibels on day %d"%day)
        await key(KEY_ESCAPE)
        verify(host.modal.name=="CampaignSatchel","day %d returns to the bag"%day)
    host._close()
    journey.state.day=5
    journey.state.briefings["5"]=true
    journey.state.events.dog_gift.step=journey.event("dog_gift").steps.size()
    journey.state.events.dog_gift.done=true
    journey.state.selected="music_home"
    var event:Dictionary=journey.event("music_home")
    var sender:Dictionary=event.steps[0]
    verify(sender.turns.any(func(turn:Dictionary)->bool:
        return turn.speaker==sender.speaker and turn.zh.contains("海鸥") and turn.en.contains("Gull")),
        "the sender explains who dropped the card")
    journey.state.events.music_home.step=1
    verify(journey.remember("music_home", "answer", {"card_listened":true,"card_match":"horns_then_roar"}),
        "set up a pending match from the previous recording")
    var claim:=_open_claim()
    verify(node("Authored_music_folded")!=null and not claim.card_player.playing,"day five starts with the same closed card")
    verify(not claim.answer.has("card_listened") and not claim.answer.has("card_match"),
        "an unfinished match from the previous recording requires listening again")
    if not await _turn_claim(true):
        await report("MUSICAL_CARD ")
        return
    await settle(.68)
    verify(node("Authored_music_open")!=null and claim.card_player.stream==host.campaign.MUSIC_CARD_TRACK and claim.card_player.playing,
        "day five manually unfolds the same card and plays the same sound")
    verify(is_equal_approx(claim.card_player.volume_db,-11.0),"final sound comparison uses the same gain as the counter")
    await inspect_detail()
    verify(0 in claim.answer.seen and claim.finish_button.disabled,"reading the waveform is not a match")
    verify(not node("EvidenceDesk").lens.visible,"the glass clears the notes after the inspection")
    await wait_for_card_cue("EchoHole0")
    if not await _turn_claim(false):
        await report("MUSICAL_CARD ")
        return
    verify(node("EchoHole0")==null and claim.finish_button.disabled,"closing an inspected card leaves the match open")
    if not await _turn_claim(true):
        await report("MUSICAL_CARD ")
        return
    await settle(.76)
    await wait_for_card_cue("EchoHole0")
    var hint:String=claim.notice.text
    verify(("hole" if english else "小孔") in hint and ("wave" if english else "声纹") in hint,
        "a returning player can find the holes from the print even without sound")
    var hole:=node("EchoHole0") as Button
    if not verify(is_instance_valid(hole) and not hole.disabled and claim.finish_button.disabled,"reopening gives the action, not the answer"):
        await report("MUSICAL_CARD ")
        return
    claim.request_close()
    await settle(.3)
    if not verify(not is_instance_valid(claim),"leave the table mid-comparison"):
        await report("MUSICAL_CARD ")
        return
    if not verify(journey.load_journey() and not journey.recovered_backup and journey.token()=="music_home:1",
            "resume the same unfinished card from the primary save"):
        await report("MUSICAL_CARD ")
        return
    claim=_open_claim()
    await settle(.4)
    hole=node("EchoHole0") as Button
    if not verify(claim.notice.text==hint and 0 in claim.answer.seen and is_instance_valid(hole)
            and not hole.disabled and claim.finish_button.disabled,
            "opening the saved card keeps the clue and the next playable action"):
        await report("MUSICAL_CARD ")
        return
    await shot("unmatched-card")
    var audio_save: String=FileAccess.get_sha256(saved)
    verify(node("CardMatch_single_roar")==null and node("CardMatch_roars_with_pauses")==null,
        "no written answers remain on the desk")
    var echo := claim.find_child("CardEcho",true,false)
    if not verify(is_instance_valid(echo) and echo.starts==[0,3] and echo.holes.size()==5,
            "the original two onsets line up with the five holes"):
        await report("MUSICAL_CARD ")
        return
    for call_index in echo.CALLS.size():
        var onset:float=echo.CALLS[call_index].x * echo.holes.size() / echo.cue - .5
        verify(absf(onset-echo.starts[call_index])<.5,"the hole nearest each printed onset is also the playable answer")
    var attempts:Array[String]=[]
    echo.retry.connect(func(reason:String):attempts.append(reason))
    for i in echo.holes.size():
        var wave:Vector2=echo.get_global_transform()*(echo._centre(i)-Vector2(0,19))
        verify(not echo.holes[i].get_global_rect().has_point(wave),"inspecting the wave cannot play hole "+str(i))
    await click("EchoHole0")
    await click("EchoHole1")
    verify(attempts==["early"],"both presses reach the holes after looking through the glass")
    await shot("kept-first")
    verify(claim.finish_button.disabled and not claim.answer.has("card_match") and FileAccess.get_sha256(saved)==audio_save,
        "ignoring the breath replays the recording without changing the save")
    verify(echo.first==0 and not node("EchoHole3").disabled,"an early second note keeps the correct first tap")
    await click("EchoListen")
    verify(echo.first==-1,"a deliberate replay clears the kept note")
    await click("EchoHole2")
    await click("EchoHole3")
    verify(("wave" if english else "声纹") in claim.notice.text,"retry can be understood with the sound off")
    verify(echo.first==-1 and claim.finish_button.disabled and FileAccess.get_sha256(saved)==audio_save,
        "the second onset alone cannot solve the card")
    await click("EchoHole0")
    await click("EchoListen")
    verify(echo.first==-1 and claim.card_player.playing and FileAccess.get_sha256(saved)==audio_save,
        "the original printed notes replay the same voice and reset a partial attempt")
    journey.path=saved.get_base_dir()+"/block/campaign.json"
    await click("EchoHole0")
    await click("EchoHole3")
    await wait_for_table_write("rejected card match")
    verify(claim.finish_button.disabled and not claim.answer.has("card_match") and not claim.notice.text.is_empty()
        and not node("EchoHole0").disabled and FileAccess.get_sha256(saved)==audio_save,
        "a failed save leaves the holes playable without writing a match")
    journey.path=saved
    var previous_gain:float=claim.card_player.volume_db
    claim.card_player.volume_db=-80.0
    node("EchoHole0").grab_focus()
    await key(KEY_ENTER)
    verify(echo.first==0 and claim.finish_button.disabled,"a single keyboard tap cannot pass")
    await settle(1.6)
    verify(echo.first==0,"the heard interval is spatial and has no time limit")
    node("EchoHole3").grab_focus()
    await key(KEY_ENTER)
    await wait_for_table_write("keyboard card match")
    claim.card_player.volume_db=previous_gain
    verify(claim.answer.get("card_match")=="roars_with_pauses" and not claim.finish_button.disabled
        and journey.work("music_home").answer.get("card_match")=="roars_with_pauses",
        "keyboard-only replay survives a long pause, with the card silent")
    if not await _turn_claim(false):
        await report("MUSICAL_CARD ")
        return
    verify(node("EchoHole0")==null and not claim.card_player.playing and not claim.finish_button.disabled,
        "folding removes every hole and keeps the match")
    if not await _turn_claim(true):
        await report("MUSICAL_CARD ")
        return
    await settle(.76)
    hole=node("EchoHole0") as Button
    verify(is_instance_valid(hole) and hole.disabled and not claim.finish_button.disabled,
        "reopening keeps the player's echo without requiring another performance")
    await shot("day-five-card")
    claim.request_close()
    await settle()
    journey.state.events.music_home.step=2
    host._world("chess_stall")
    host.walker.foot.x=anchor
    await settle(.65)
    verify(event.steps[2].speaker=="小浣熊" and is_instance_valid(host.campaign.supplied_actor),
        "the raccoon waits by the chess corner")
    host.campaign.open_current()
    await settle(.3)
    verify(is_instance_valid(node("PresentEnvelope")) and host.modal.name=="ShowCarriedLetter","card is offered through the physical handoff")
    await shot("day-five-return")
    await click("PresentEnvelope")
    await click("OfferToResident")
    await settle(.35)
    if node("TalkPrompt")!=null:await click("TalkPrompt")
    verify(is_instance_valid(node("AdvanceDialogue")),"the recipient speaks only after the conversation cue")
    var replay:Array=host.modal.find_children("*","AudioStreamPlayer",true,false).filter(
        func(player:AudioStreamPlayer)->bool:return player.stream==host.campaign.MUSIC_CARD_TRACK)
    verify(replay.size()==1 and is_equal_approx(replay[0].volume_db,-11.0),"the raccoon's playback uses the same increased gain")
    for turn in 20:
        if journey.token()!="music_home:2":break
        await key(KEY_SPACE)
        await settle(.15)
    var delivery:Dictionary=journey.delivery_record("music_home:2")
    verify(journey.state.events.music_home.done and delivery.get("recipient")=="小浣熊",
        "the raccoon receives the card and the delivery is saved")
    var chess_visitor=node("ChessVisitor")
    var in_arms:bool=is_instance_valid(chess_visitor) and chess_visitor.guest=="resident" and chess_visitor.figure.is_visible_in_tree()
    var on_ground:bool=is_instance_valid(node("RaccoonAtChess")) and node("RaccoonAtChess").is_visible_in_tree()
    verify(in_arms!=on_ground,"exactly one Siri stays visible when the receipt appears")
    verify(host._collect_bag_entries().all(func(item:Dictionary):return item.id!="campaign:music_card"),
        "a delivered card no longer remains in the bag")
    await shot("day-five-receipt")
    await report("MUSICAL_CARD ")

func measure_mix_peak()->void:
    var frames:=mix_capture.get_frames_available()
    if frames==0:return
    for sample:Vector2 in mix_capture.get_buffer(frames):
        mix_peak=maxf(mix_peak,maxf(absf(sample.x),absf(sample.y)))
    mix_frames+=frames

func report(label: String) -> void:
    if mix_capture!=null:
        verify(mix_frames>0 and mix_peak>0.0 and mix_peak<1.0,"captured Master mix has audio and no clipped samples")
        print("CARD_MASTER_PEAK ",linear_to_db(mix_peak)," dBFS, frames=",mix_frames)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    print(label,"checks=",checks," failures=",errors.size())
    quit(0 if errors.is_empty() else 1)
