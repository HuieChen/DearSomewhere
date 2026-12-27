extends SceneTree
## Source-based acquisition, old-save migration, failure rollback and real UI input.
const State=preload("res://scripts/campaign/five_day_state.gd")
const Photos=preload("res://scripts/campaign/grandma_photos.gd")
const Solutions=preload("res://tests/five_day_state_smoke.gd")
const Host=preload("res://scripts/rebuild/final_playable.gd")
var checks:=0
var errors:Array[String]=[]
var folder:=""
var host:Control
var checkpoints:Dictionary={}
func _initialize():
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):folder=arg.trim_prefix("--qa-out=")
    if folder.is_empty() or not str(OS.get_cmdline_user_args()).contains("/qa/"):quit(2);return
    DirAccess.make_dir_recursive_absolute(folder)
    create_timer(150).timeout.connect(func():printerr("PHOTO QA TIMEOUT");quit(2))
    run.call_deferred()
func check(ok:bool,label:String):
    checks+=1
    if not ok:errors.append(label);printerr(label)
func click(id:String):
    var button:Control=host.modal.get_node_or_null("TalkPrompt") if id=="TalkPrompt" and is_instance_valid(host.modal) else root.find_child(id,true,false)
    if not check_node(button,id):return
    # push_input(..., true) takes viewport-local coordinates. Multiplying by
    # the window transform a second time missed narrow portrait controls.
    var point:Vector2=button.get_global_rect().get_center()
    var move:=InputEventMouseMotion.new();move.position=point;move.global_position=point;root.push_input(move,true)
    for down:bool in [true,false]:
        var e:=InputEventMouseButton.new();e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
        root.push_input(e,true);await process_frame
    await create_timer(.35).timeout
func check_node(node:Node,id:String)->bool:
    var ok:bool=is_instance_valid(node) and node is CanvasItem and node.is_visible_in_tree()
    check(ok,"visible "+id);return ok
func key(code:Key):
    for down:bool in [true,false]:
        var e:=InputEventKey.new();e.keycode=code;e.pressed=down;root.push_input(e,true);await process_frame
    await create_timer(.25).timeout
func shot(label:String):
    if DisplayServer.get_name()=="headless" or "--no-shots" in OS.get_cmdline_user_args():return
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(folder.path_join(label+".png"))
func state_checks():
    var journey=State.new();journey.path=folder.path_join("qa/state.json")
    check(journey.new_journey(),"new isolated journey")
    check(Photos.owned(journey.state)==["childhood_photo"],"only the carried childhood photo at opening")
    check(not journey.inspect_attic(0,2),"no early attic photo")
    check(not journey.decide_last_photo("keep"),"no early final portrait")
    var guard:=0
    while not journey.state.finished and guard<160:
        guard+=1
        if journey.day_complete():
            var day:int=journey.state.day
            checkpoints[day]=journey.state.duplicate(true)
            check(journey.attic_unlocked_day()==day,"today’s room unlocks after rounds %d"%day)
            check(not journey.inspect_attic(0,day+1),"future room objects blocked %d"%day)
            for index in journey.catalog.nights[day-1].objects.size():
                if day==2 and index==0:check(not journey.state.evidence.has("departure_photo"),"departure photo remains hidden until found")
                check(journey.inspect_attic(index),"inspect tonight’s object %d:%d"%[day,index])
            if day==2:check(journey.state.evidence.has("departure_photo"),"physical attic discovery earns departure photo")
            check(journey.sleep(),"only bed changes day")
            check(journey.attic_unlocked_day()==day,"prior evenings stay open next morning")
            continue
        if journey.token()=="war_letter:0":
            check(journey.collect_mail("war_letter",["war_letter","cici_forward","blank"]),"pick up the old letter")
            continue
        var id:String=journey.current_id();var token:String=journey.token();var step:Dictionary=journey.current_step()
        if token=="food_application:2":
            check(journey.remember(id,"stash_recovered",true),"the state fixture recovers the bread bag before Arthur can accept the handoff")
        if token in ["music_found:2","recipe:3","maya_fracture:1","theo:4","rae:2"]:
            for photo:String in step.gives:
                if Photos.has(photo):check(not journey.state.evidence.has(photo),"not awarded before conversation "+photo)
        if step.get("handoff_item","")=="bone":journey.give_bone(token,step.place)
        var answer:Dictionary=Solutions.solve(step)
        if token=="returned_mayor:0":answer.return_disposition="signed_return"
        if token=="old_quarrel:2" and answer.get("choice")=="edit":answer.extracted=true
        var reason:String=journey.submit(token,answer,step.place)
        check(reason.is_empty(),"valid source route "+token+" "+reason)
        if not reason.is_empty():return null
        for photo:String in step.get("gives",{}):
            if Photos.has(photo):check(journey.state.evidence.has(photo),"committed acquisition "+photo)
        if token=="performance:0":
            check(journey.last_photo_available() and not journey.state.evidence.has("last_photo"),"Rae offers without forcing acceptance")
            check(journey.decide_last_photo("later") and not journey.state.evidence.has("last_photo"),"later does not silently collect")
            check(journey.decide_last_photo("rae") and not journey.state.evidence.has("last_photo"),"leaving with Rae is respected")
            var before:Dictionary=journey.state.duplicate(true);var good:String=journey.path
            var blocker:=folder.path_join("blocked");FileAccess.open(blocker,FileAccess.WRITE).store_string("not a folder")
            journey.path=blocker+"/save.json"
            check(not journey.decide_last_photo("keep") and journey.state==before,"failed portrait save retains offer and ownership")
            journey.path=good
            check(journey.decide_last_photo("keep"),"can accept later without replaying the delivery")
    check(journey.state.finished,"five days still reach the ending")
    check(Photos.owned(journey.state).size()==9,"eight supplied prints plus existing Xanni photo")
    checkpoints[6]=journey.state.duplicate(true)
    var old:Dictionary=checkpoints[2].duplicate(true)
    for photo:String in ["childhood_photo","young_photo","food_truck_photo","maya_photo","departure_photo"]:old.evidence.erase(photo)
    journey.state=old;journey.save()
    var reloaded=State.new();reloaded.path=journey.path
    check(reloaded.load_journey(),"pre-photo save loads")
    check(reloaded.state.evidence.has("young_photo") and reloaded.state.evidence.has("food_truck_photo"),"earned missing gifts restored from committed steps")
    check(not reloaded.state.evidence.has("maya_photo") and not reloaded.state.evidence.has("departure_photo"),"migration does not grant future or unfound prints")
    var deferred:Dictionary=checkpoints[4].duplicate(true)
    deferred.day=5;deferred.events.performance.step=1;deferred.evidence.erase("last_photo")
    journey.state=deferred
    check(journey.decide_last_photo("later"),"old save can postpone final portrait")
    check(reloaded.load_journey() and not reloaded.state.evidence.has("last_photo"),"postponed portrait is not granted on reload")
    check(reloaded.decide_last_photo("keep"),"old save can claim the postponed portrait")
    var claimed=State.new();claimed.path=journey.path
    check(claimed.load_journey() and Photos.owned(claimed.state).count("last_photo")==1,"claim survives reload exactly once")
    var earned_count:int=Photos.owned(claimed.state).size()
    check(claimed.decide_last_photo("keep") and Photos.owned(claimed.state).size()==earned_count,"repeat accept never duplicates portrait")
    return journey
func run():
    if state_checks()==null:
        quit(1)
        return
    root.unfocusable=true;root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.title="Dear Somewhere · Photo and attic QA"
    host=Host.new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
    host.core.save_path=folder.path_join("qa/ui.json");host.campaign.journey.path=folder.path_join("qa/ui_campaign.json");host.preferences.path=folder.path_join("qa/preferences.json")
    host.preferences.values.text_speed="instant"
    host.core.new_game();host.campaign.journey.new_journey();host.campaign.journey.state.intro_seen=true
    host._post_office_room(1)
    await create_timer(.4).timeout
    for locale:String in ["zh","en"]:
        host.preferences.values.language=locale
        for id:String in Photos.all():
            host.campaign.journey.state.evidence[id]=Photos.info(id).note
            var original:String=host.campaign.journey.token()
            host._bag("campaign:"+id,false,true)
            await create_timer(.2).timeout
            var selected:Dictionary=host._bag_entries[host._bag_selected_index]
            check(selected.description==Photos.text(id,"note",locale=="en"),"bag caption uses current language, including existing saves "+locale+id)
            host._bag_open_selected();await create_timer(.3).timeout
            check(host.modal.name=="KeptPhotoViewer","dedicated print "+locale+id)
            check(host.modal.find_child("PostalCounter",true,false)==null,"photo does not teleport to postal desk")
            var print_art:TextureRect=host.modal.find_child("KeptPhoto_*",true,false)
            check(print_art!=null and print_art.texture!=null,"original photograph bound "+id)
            if print_art!=null and print_art.texture!=null:
                check(absf(print_art.size.aspect()-print_art.texture.get_size().aspect())<.001,"no portrait/landscape distortion "+id)
            check(host.modal.find_children("*","Button",true,false).size()==2,"only turn and put away in photo viewer "+id)
            check(host.modal.find_child("SheetAction_0",true,false).text==host._tr("放回照片","Put it away"),"consistent put-away wording")
            await shot(locale+"_"+id+"_front")
            await click("PhotoTurn")
            var note:RichTextLabel=host.modal.find_child("PhotoProvenance",true,false)
            check(note!=null and note.get_parsed_text()==Photos.text(id,"note",locale=="en"),"only the selected language's handwritten caption on reverse "+locale+id)
            if note!=null:
                check(not note.get_parsed_text().contains(Photos.text(id,"note",locale!="en")),"no opposite-language caption "+locale+id)
                check(note.get_parent()==host.modal.print_art,"caption belongs to the physical photo "+locale+id)
                var hand=preload("res://scripts/campaign/first_letter_sheet.gd")
                check(note.get_theme_font("normal_font")== (hand.EN_HAND if locale=="en" else hand.ZH_HAND),"selected language uses its handwriting font "+locale+id)
            if note!=null:check(note.get_content_height()<=note.size.y+1,"reverse fits "+locale+id)
            await shot(locale+"_"+id+"_back")
            await key(KEY_ESCAPE)
            check(host.modal.name=="CampaignSatchel" and str(host._bag_entries[host._bag_selected_index].id)=="campaign:"+id,"Esc returns to selected bag print")
            check(host.campaign.journey.token()==original,"rereading never advances story")
    for resolution:Vector2i in [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]:
        root.size=resolution
        host.campaign._build_loft();await create_timer(.2).timeout
        await click("JournalPhotographs")
        check(host.modal.name=="KeptPhotoCollection","the print stack opens collected photos")
        await click("CollectedPhoto_theo_photo");await click("PhotoTurn")
        var reverse:RichTextLabel=host.modal.find_child("PhotoProvenance",true,false)
        check(reverse!=null and reverse.get_content_height()<=reverse.size.y+1,"portrait reverse fits at "+str(resolution))
        await click("SheetAction_0")
        check(host.modal.name=="KeptPhotoCollection","put away returns to the records' photographs")
        await click("PhotoCollectionBack")
        check(not is_instance_valid(host.modal) and host.view=="postal_loft","back from the collection returns to the loft")
        await click("JournalPhotographs");await key(KEY_ESCAPE)
        check(not is_instance_valid(host.modal) and host.view=="postal_loft","Escape returns to the loft")
        await click("JournalPhotographs");await click("ClosePhotoCollection")
        check(not is_instance_valid(host.modal) and host.view=="postal_loft","closing the collection returns to the loft")
        await click("JournalPhotographs");await click("CollectedPhoto_theo_photo");await click("PhotoTurn")
        check(host.modal.flipped,"a print can be revisited and turned after returning to records")
        await click("SheetAction_0")
    root.size=Vector2i(1280,720)
    host._close();host.campaign.journey.state=checkpoints[2].duplicate(true);host.campaign.journey.save();host.campaign._build_loft();await create_timer(.3).timeout
    await shot("attic_day2")
    check(root.find_child("AtticPast_1_0",true,false)!=null,"day one object persists on day two")
    check(root.find_child("AtticPast_3_0",true,false)==null,"future room does not leak")
    var desktop_photo := root.find_child("KeptPhoto_young_photo",true,false) as Polygon2D
    var desktop_hit := root.find_child("AtticPast_1_0",true,false) as Button
    if is_instance_valid(desktop_photo) and is_instance_valid(desktop_hit):
        var corners := desktop_photo.polygon
        var rest := desktop_photo.position
        check(corners.size()==4 and corners[0].x<corners[3].x and corners[1].y<corners[2].y,"photo follows the desk plane")
        var center := desktop_hit.get_global_rect().get_center()
        var pointer := InputEventMouseMotion.new()
        pointer.position=center
        pointer.global_position=center
        root.push_input(pointer,true)
        await create_timer(.18).timeout
        check(desktop_photo.position.is_equal_approx(rest-Vector2(0,5)) and desktop_hit.get_node_or_null("InteractionAccent")==null,"hover lifts the same print slightly off its desk plane")
        for pressed in [true,false]:
            var event := InputEventMouseButton.new()
            event.position=center
            event.global_position=center
            event.button_index=MOUSE_BUTTON_LEFT
            event.pressed=pressed
            root.push_input(event,true)
            await process_frame
        await create_timer(.07).timeout
        check(desktop_photo.position.y<rest.y-6 and desktop_photo.scale.is_equal_approx(Vector2.ONE),"one click lifts the projected photo at the same scale")
        await create_timer(.31).timeout
        check(is_instance_valid(host.modal) and host.modal.photo_id=="young_photo" and not desktop_photo.visible,"the lift opens the original print")
        await key(KEY_ESCAPE)
        var returned := root.find_child("KeptPhoto_young_photo",true,false) as Polygon2D
        check(is_instance_valid(returned) and returned.visible and returned.position==rest and returned.scale==Vector2.ONE,"cancel returns the print to the surface")
    else:
        check(false,"the desk photograph and its hit target exist")
    await click("AtticObject_0")
    check(root.find_child("MoveOldBook",true,false)==null and root.find_child("PhotoTurn",true,false)!=null,
        "departure photo opens directly with its two photo actions")
    await key(KEY_ESCAPE)
    check(not host.campaign.journey.state.evidence.has("departure_photo"),"cancelled discovery does not collect")
    await click("AtticObject_0");await shot("attic_photo_open")
    await click("PhotoTurn");await click("SheetAction_0")
    check(host.campaign.journey.state.evidence.has("departure_photo"),"discovered photo saved by physical action")
    var loaded=State.new();loaded.path=host.campaign.journey.path;check(loaded.load_journey() and loaded.state.evidence.has("departure_photo"),"attic pickup survives reload")
    await key(KEY_B);check(host.modal.name=="CampaignSatchel","bag shortcut works upstairs")
    host._bag("campaign:departure_photo",false,true);host._bag_open_selected();await create_timer(.2).timeout
    check(host.modal.name=="KeptPhotoViewer" and host.modal.photo_id=="departure_photo","put-away attic photo is available in the bag")
    await click("SheetAction_0")
    check(host.modal.name=="CampaignSatchel","put-away returns to selected bag entry")
    for locale:String in ["zh","en"]:
        host.preferences.values.language=locale
        host.campaign.journey.state=checkpoints[4].duplicate(true)
        host.campaign.journey.state.day=5;host.campaign.journey.state.events.performance.step=1
        host.campaign.journey.state.evidence.erase("last_photo")
        for choice:String in ["later","rae","keep"]:
            host.campaign.offer_last_photo()
            var ready_until:=Time.get_ticks_msec()+5000
            while host.modal._entering and Time.get_ticks_msec()<ready_until:await process_frame
            await process_frame
            await click("LastPhotoOfferContinue")
            check(host.modal._showing_choices,"invitation opens replies "+locale+choice)
            await click("Choice_"+choice)
            if choice!="keep":check(not host.campaign.journey.state.evidence.has("last_photo"),"invitation respects "+locale+choice)
            else:
                check(host.modal.name=="KeptPhotoViewer" and host.modal.find_children("*","Button",true,false).size()==2,"accepted portrait uses two-action viewer")
                await click("PhotoTurn");await click("SheetAction_0")
                check(host.campaign.journey.state.evidence.has("last_photo"),"put-away final portrait enters bag "+locale)
                var again=State.new();again.path=host.campaign.journey.path
                check(again.load_journey() and Photos.owned(again.state).count("last_photo")==1,"final portrait reload exactly once "+locale)
    host.campaign.journey.state=checkpoints[6].duplicate(true)
    host.campaign.journey.state.evidence.erase("last_photo")
    host.campaign.journey.state.minute=1195 # Rae is present in the evening.
    # Start an unanswered invitation on the actual street, with Rae visible.
    # A talk bubble is never created for a speaker in a different room.
    host.campaign.journey.state.flags.erase("last_photo_choice")
    host.core.state.location="lookout"
    host.core.state.minute=1195
    host._world("lookout")
    await create_timer(.8).timeout
    host.campaign.intercept_actor("lookout")
    check(is_instance_valid(host.modal) and host.modal.name=="ResidentDialogueCue","revisit offers Rae bubble before conversation")
    await process_frame
    await process_frame
    await click("TalkPrompt")
    check(is_instance_valid(host.modal) and host.modal.name=="LastPhotoInvitation","Rae bubble reopens the unclaimed portrait offer")
    host._close();host.queue_free();await process_frame;await process_frame
    var report:={"checks":checks,"failures":errors.size(),"errors":errors,"display":DisplayServer.get_name()}
    FileAccess.open(folder.path_join("result.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("GRANDMA_PHOTOS "+JSON.stringify(report));quit(0 if errors.is_empty() else 1)
