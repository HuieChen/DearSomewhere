extends "res://tests/five_day_playthrough.gd"

const Paper = preload("res://scripts/campaign/campaign_paper.gd")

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

func run() -> void:
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var width:=1920 if OS.get_environment("CARD_TEST_LANG")=="en" else 1280
    root.size=Vector2i(width,width*9/16)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if OS.get_environment("CARD_TEST_LANG")=="en" else "zh"
    var journey=host.campaign.journey
    var saved: String="user://qa/music-%d/campaign.json"%Time.get_ticks_usec()
    journey.path=saved
    verify(journey.new_journey(),"create isolated save")
    journey.state.events.xanni.done=true
    journey.state.selected="music_found"
    host.core.new_game()
    host.core.state.location="chess_stall"
    host._world("chess_stall")
    await settle(.35)
    var street=show_card(0)
    verify(street.unfolded_music_card and street.card_player.playing,"audible open card is discovered")
    verify(street.card_player.stream is AudioStreamMP3 and street.card_player.stream.get_length()>200.0,"the card plays the complete licensed jazz recording")
    await settle(.5)
    verify(street.card_player.get_playback_position()>.2,"the recording advances in engine")
    var mechanism:=node("Authored_music_open")
    await settle(.3)
    verify(is_equal_approx(mechanism.opening,1.0),"first lift reaches its open pose")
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
    street=show_card(0)
    verify(node("Authored_music_folded")!=null and not street.card_player.playing,"street revisit restores folded artwork and silence")
    street.request_close()
    await settle()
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
    await shot("card-folded")
    await inspect_detail()
    verify(not paper.finish_button.disabled,"both physical sides observed")
    paper.request_close()
    await settle()
    paper=show_card(1)
    verify(paper.page==1 and not paper.card_player.playing and node("Authored_music_folded")!=null,"return to the last examined side")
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
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    print("MUSICAL_CARD checks=",checks," failures=",errors.size())
    quit(0 if errors.is_empty() else 1)
