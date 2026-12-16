extends "res://tests/resident_mail_guidance.gd"

var samples:=0
var duplicate:=false

func count_siri()->void:
    var guest=node("ChessVisitor")
    var floor_siri=node("RaccoonAtChess")
    var face=node("chess_raccoon")
    var copies:=0
    if is_instance_valid(guest) and guest.guest=="resident" and is_instance_valid(guest.figure) and guest.figure.is_visible_in_tree():copies+=1
    if is_instance_valid(floor_siri) and floor_siri.is_visible_in_tree():copies+=1
    if is_instance_valid(face) and face.is_visible_in_tree():copies+=1
    if copies>1 and not duplicate:
        duplicate=true
        print("SIRI_DUPLICATE ",samples," ",guest.guest," ",host.modal)
    samples+=1

func run()->void:
    en="--english" in OS.get_cmdline_user_args()
    var lang:="en" if en else "zh"
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    await settle()
    host.core.save_path="user://qa/siri/core.json"
    host.preferences.path="user://qa/siri/prefs.json"
    host.preferences.values.language=lang
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/siri/journey.json"
    verify(j.new_journey(),"isolated saves")
    j.state.intro_seen=true
    # Cancel once in each street arrangement, then sign. Completing the task
    # advances story time, so use the live roster for the receipt.
    for visit in 3:
        var moment:=600 if visit==0 else 860
        stage_event("music_home",2)
        j.state.events.dog_gift.done=true
        j.state.minute=moment
        host.core.state.minute=moment
        host.core.state.location="chess_stall"
        host._world("chess_stall")
        host.walker.foot.x=host.campaign._anchor("chess_stall")
        await settle(.85)
        var guest=node("ChessVisitor")
        var floor_siri=node("RaccoonAtChess")
        var tag:=lang+"-"+str(moment)+("-cancel" if visit==1 else "")
        if not verify(is_instance_valid(guest) and is_instance_valid(floor_siri),"chess street "+tag):break
        verify(floor_siri.texture==preload("res://scripts/rebuild/authored_cast.gd").scene_texture("Siri"),"market figure at the chess stall "+tag)
        verify(is_equal_approx(floor_siri.size.aspect(),floor_siri.texture.get_size().aspect()),"natural proportions "+tag)
        verify(guest.guest==("resident") if moment==860 else guest.guest!="resident","Arthur's shift "+tag)
        verify(floor_siri.is_visible_in_tree()==(moment==600) and guest.figure.is_visible_in_tree(),"one before opening "+tag)
        if floor_siri.is_visible_in_tree():
            verify(floor_siri.get_rect().end.x+90<host.walker.foot.x,"clear of Anne at the delivery mark "+tag)
            verify(host.campaign.target.get_rect().is_equal_approx(floor_siri.get_rect()),"hit area follows Siri "+tag)
        RenderingServer.frame_post_draw.connect(count_siri)
        await shot(tag+"-street")
        host.campaign.open_current()
        await settle(.4)
        if not await click("PresentEnvelope"):break
        if not await click("OfferToResident"):break
        await settle(.4)
        if node("TalkPrompt")!=null:await click("TalkPrompt")
        await settle(.65)
        if not verify(node("AdvanceDialogue")!=null,"real handoff opens birthday talk "+tag):break
        var last:=""
        for page in 10:
            var face=node("chess_raccoon")
            if not verify(is_instance_valid(face) and face.is_visible_in_tree() and face.modulate.a>.1,"Siri is visible "+tag):break
            verify(face.texture==preload("res://scripts/campaign/music_card_ink.gd").raccoon(),"card cutout only while talking "+tag)
            var ink=node("SpokenLine")
            var label=node("Speaker").text
            verify(not floor_siri.is_visible_in_tree() and (guest.guest!="resident" or not guest.figure.is_visible_in_tree()),"only the close-up "+tag)
            verify(face.get_global_rect().end.y<ink.get_global_rect().position.y,"face above paper "+tag)
            verify(ink.get_content_height()<=ink.size.y+1,"no scroll "+tag)
            print("BIRTHDAY ",tag," ",page," ",label," ",ink.get_parsed_text())
            await shot(tag+"-"+str(page))
            last=ink.get_parsed_text()
            if int(host.modal.get_meta("campaign_page",0))+1>=host.modal.get_node("DialogueSkim").pages[lang].size():break
            await key(KEY_SPACE)
            await settle(.3)
        verify(("again" if en else "再开一次") in last,"Siri wants another turn "+tag)
        if visit<2:
            await key(KEY_ESCAPE)
            await settle(.6)
            verify(j.token()=="music_home:2" and not is_instance_valid(node("chess_raccoon")) and guest.figure.is_visible_in_tree() and floor_siri.is_visible_in_tree()==(moment==600),"cancel restores single animal at "+tag)
        else:
            await key(KEY_SPACE)
            await settle(.86)
            verify(j.state.events.music_home.done,"signed for the card")
            var expected:String=host.campaign.chess_guest()
            var in_arms:bool=guest.guest=="resident" and guest.figure.is_visible_in_tree()
            var on_ground:bool=is_instance_valid(floor_siri) and floor_siri.is_visible_in_tree()
            print("RECEIPT minute=",j.state.minute," visitor=",guest.guest," roster=",expected," in_arms=",in_arms," on_ground=",on_ground)
            verify(guest.guest==expected and is_instance_valid(node("DeliveryAcknowledgement")),"scheduled visitor under the receipt")
            verify(not is_instance_valid(node("chess_raccoon")) and in_arms!=on_ground,"exactly one Siri on receipt")
            await shot(tag+"-receipt")
            if not await click("CloseDeliveryReceipt"):break
            await settle(.65)
            verify(not is_instance_valid(node("DeliveryAcknowledgement")) and guest.guest==expected and guest.figure.is_visible_in_tree(),"scheduled guest visible after putting away the receipt")
        await shot(tag+"-after")
        RenderingServer.frame_post_draw.disconnect(count_siri)
        host._close()
    if RenderingServer.frame_post_draw.is_connected(count_siri):RenderingServer.frame_post_draw.disconnect(count_siri)
    verify(samples>0 and not duplicate,"no overlapping Siri frames")
    print("SIRI_VOICES ",lang," sampled=",samples," checks=",checks," failures=",errors.size())
    if errors.is_empty():host._close_window_after_save()
    else:quit(1)
