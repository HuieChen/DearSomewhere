extends "res://tests/five_day_playthrough.gd"
## Staged evenings, using the production loft, viewer, mail and input routing.
const Photos=preload("res://scripts/campaign/grandma_photos.gd")
const Loft=preload("res://scripts/campaign/postal_loft.gd")
var english:=false

func _evening(day:int)->void:
    var j=host.campaign.journey
    j.state.day=day
    j.state.intro_seen=true
    j.state.minute=1200
    j.state.evidence.attic_key="attic_key"
    j.state.evidence.notebook="notebook"
    j.state.get_or_add("briefings",{})
    for d in range(1,day+1):
        j.state.briefings[str(d)]=true
        if d<day:j.state.attic[str(d)]=[0,1]
    for item:Dictionary in j.catalog.events:
        if int(item.day)<=day and int(item.day)<5:
            j.state.events[item.id].done=true
            j.state.events[item.id].step=item.steps.size()
    Photos.restore_earned(j.state)
    host.campaign.sync_time()
    host.campaign._build_loft()
    await settle(.5)

func _print_on_page(id:String,clipped:bool)->void:
    var loft:=node("PostalSecondFloor")
    var photo:=loft.get_node_or_null("OpenAlbumPrint") as Polygon2D
    if not verify(is_instance_valid(photo),"visible page print "+id):return
    verify(photo.get_meta("photo_id")==id and photo.texture.resource_path==Photos.info(id).path,"original texture "+id)
    verify(photo.has_node("Wire/LetterPhotoClip")==clipped,"clip follows saved selection "+id)
    verify(photo.has_node("ContactShadow") and photo.polygon.size()==4,"grounded print "+id)
    var album:=node("JournalPhotographs")
    for point in photo.polygon:
        verify(album._has_point(photo.position+point-album.position),"inked corner hits the book")
    verify(album._has_point(Vector2(247,837)-album.position) and album._has_point(Vector2(437,756)-album.position),"painted magazine and both pages open the same collection")
    verify(not album._has_point(Vector2(498,729)-album.position) and not album._has_point(Vector2(478,806)-album.position),"the edges leave the rug and bed alone")
    verify(Photos.info(id).path in Loft.passage_images(host.campaign.journey),"cover is in the arrival prefetch")

func _window_print()->void:
    var j=host.campaign.journey
    _print_on_page("food_truck_photo",false)
    for commit in [false,true]:
        await click("AtticObject_0")
        await settle(.35)
        await click("PhotoTurn")
        await settle(.12)
        await click("KeepBesideLetter")
        verify(not j.state.evidence.has("departure_photo"),"turning and clipping don't collect the loose photograph")
        if not commit:
            await key(KEY_ESCAPE)
            await settle(.25)
            verify(not j.state.evidence.has("departure_photo") and j.next_evening_object()==0,"cancel leaves the photograph on the table")
            _print_on_page("food_truck_photo",false)
            continue
        var slot:String=j.path
        j.path=slot.path_join("blocked.json")
        await click("SheetAction_0")
        j.path=slot
        verify(node("KeptPhotoViewer")!=null and not j.state.evidence.has("departure_photo"),"failed save leaves the print in hand")
        _print_on_page("food_truck_photo",false)
        await click("SheetAction_0")
        await settle(.45)
        verify(j.next_evening_object()==1 and node("AtticObject_1").has_focus(),"the dates, not the album, are next")
        _print_on_page("departure_photo",true)
        await shot("02-window-print")

func _at_the_desk()->void:
    var j=host.campaign.journey
    var loft:=node("PostalSecondFloor")
    var photo:=loft.get_node("KeptPhoto_rae_photo") as Polygon2D
    var slip:=node("PillowSlip")
    if not verify(is_instance_valid(slip) and slip.is_visible_in_tree(),"fourth night has an uncollected pillow tab"):return
    var slip_home:=slip.get_global_transform()
    await click("AtticObject_0")
    await settle(.4)
    await click("SheetAction_0")
    await settle(.9)
    verify(j.next_evening_object()==1 and not j.can_sleep(),"Rae is put back before looking beside her")
    await shot("04-photograph-returned")
    await click_at(Vector2(1194,390))
    await settle(.34)
    var reflection:=node("AtticReflection") as RichTextLabel
    var item:Dictionary=j.catalog.nights[3].objects[1]
    verify(reflection!=null and reflection.get_parsed_text()==(item.text_en if english else item.text),"original reflection preserved")
    verify(loft.scale.is_equal_approx(Vector2.ONE*1.85) and not node("LoftDownstairs").visible,"only the room comes closer")
    verify(not slip.is_visible_in_tree() and not node("CampaignSleep").is_visible_in_tree(),"neither the pillow tab nor the bed responds in the close-up")
    verify(not node("AtticObject_1").cue.is_visible_in_tree() and not node("PersonalStationery").is_visible_in_tree(),"no glints or tooltips on the room behind the dialogue")
    verify(not node("SheetAction_0").has_node("InteractionAccent"),"no focus wash floats above the empty space")
    verify(photo.is_visible_in_tree() and Rect2(0,0,1600,600).has_point(photo.global_position),"the face-up print stays beside the empty place")
    verify(photo.get_node("ContactShadow").is_visible_in_tree() and not photo.get_node("ObjectEdge").is_visible_in_tree(),"the shadow stays but the cue doesn't")
    verify(loft.get_node("AnneStationeryArt").is_visible_in_tree() and loft.get_node("KeptPhoto_young_photo").is_visible_in_tree(),"the rest of the desk is undisturbed")
    await shot("04-wood-beside-rae")
    await click("ReturnAtticObject")
    await settle(1.15)
    verify(j.can_sleep() and node("CampaignSleep").has_focus(),"returning the thought restores the bed focus")
    verify(loft.scale==Vector2.ONE and loft.position==Vector2.ZERO and node("LoftDownstairs").visible,"normal close restores the room")
    verify(slip.is_visible_in_tree() and slip.get_global_transform().is_equal_approx(slip_home),"normal close returns the tab to the original pillow")
    # Close on the first frame of a second visit. No stale tween may pull
    # the next interaction away from the player's pointer.
    node("AtticObject_1").pressed.emit()
    await process_frame
    verify(not slip.is_visible_in_tree(),"the tab leaves before the first zoom frame")
    await key(KEY_ESCAPE)
    await settle(.45)
    verify(not is_instance_valid(host.modal) and loft.scale==Vector2.ONE and loft.position==Vector2.ZERO,"early Escape cancels the zoom")
    verify(j.state.attic["4"].size()==2 and j.can_sleep(),"repeat inspection adds no new mark")
    verify(slip.is_visible_in_tree() and slip.get_global_transform().is_equal_approx(slip_home),"early cancellation restores the tab without drift")
    verify(node("PersonalStationery").visible and node("AtticObject_1").visible and photo.get_node("ObjectEdge").is_visible_in_tree(),"wide-view targets and print edges return")
    await shot("04-back-in-the-room")
    await click("PillowSlip")
    verify(node("PillowSlip")==null and "Rest" in Loft.KeepsakeWords.read(j).words and int(j.state.day)==4,"returned tab can be picked up without sleeping")
    await click_at(Vector2(1194,390))
    await settle(.2)
    verify(node("LoftObjectView")!=null,"the bare wood can be revisited after collecting the tab")
    await click("CloseAtticObject")
    verify(node("PillowSlip")==null and not is_instance_valid(host.modal),"closing never recreates a collected tab")

func run()->void:
    english="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if english else Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    var j=host.campaign.journey
    host.core.save_path=evidence+"qa/loft-world.json"
    host.preferences.path=evidence+"qa/loft-preferences.json"
    host.preferences.values.language="en" if english else "zh"
    j.path=evidence+"qa/loft-journey.json"
    host.core.new_game()
    verify(j.new_journey(),"new isolated slot")
    var empty:Dictionary=j.state.duplicate(true)
    empty.flags.writing_photo="last_photo"
    verify(Loft._album_print(empty).is_empty(),"an unearned or missing preference cannot reveal a later print")
    await _evening(1)
    _print_on_page("xanni_photo",false)
    await shot("01-early-album")
    await click_at(Vector2(437,756))
    verify(node("KeptPhotoCollection")!=null and node("CollectedPhoto_maya_photo")==null,"right-hand page opens only earned photos")
    await key(KEY_ESCAPE)
    await settle(.25)
    verify(j.next_evening_object()==0 and not j.state.flags.has("writing_photo"),"opening the album never changes tonight's task")
    await _evening(2)
    await _window_print()
    await _evening(3)
    _print_on_page("departure_photo",true)
    await click_at(Vector2(326,774))
    await click("CollectedPhoto_theo_photo")
    await settle(.25)
    await click("PhotoTurn")
    await settle(.12)
    await click("KeepBesideLetter")
    await click("SheetAction_0")
    await settle(.3)
    await click("PhotoCollectionBack")
    await settle(.4)
    _print_on_page("theo_photo",true)
    await shot("03-portrait-on-the-page")
    var desk:=node("PostalSecondFloor")
    await click("AtticFirstLetter")
    await settle(.6)
    verify(node("FirstLetterSeal")!=null and desk.scale.x>2.6,"the real lamplit desk under Grandma's envelope")
    await shot("03-grandma")
    await key(KEY_ESCAPE)
    await settle(.55)
    verify(desk.scale==Vector2.ONE and desk.position==Vector2.ZERO and node("AtticFirstLetter").is_visible_in_tree(),"same loft after rereading")
    await _evening(4)
    await _at_the_desk()
    j.state.flags.last_photo_choice="rae"
    await _evening(5)
    _print_on_page("theo_photo",true)
    verify(node("CampaignSleep")==null and not j.state.evidence.has("last_photo"),"Rae keeps her print, no fifth bedtime")
    await shot("05-remembered-choice")
    print("LOFT_KEEPSAKES checks=%d failures=%d "%[checks,errors.size()],errors)
    host.sound.shutdown()
    host.queue_free()
    for i in 5:await process_frame
    quit(0 if errors.is_empty() else 1)
