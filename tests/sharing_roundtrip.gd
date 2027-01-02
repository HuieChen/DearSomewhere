extends "res://tests/puzzles/folio_route.gd"
## Two continuous input routes. No chapter jumps, seeded parcels or edited saves.
## Use --qa-ask-residents --qa-postal-intake to take two parcels and defer one.
## Omit both for the counter-only route.

var _saw_first_night := false
var _slip_actions: Array = []

func run()->void:
    if not evidence.is_absolute_path() or evidence.contains("://") or DisplayServer.get_name()=="headless":
        quit(2)
        return
    # Use the insert puzzles with --qa-v5, otherwise follow the alternative
    # loupe route from the exterior. Both begin on the title screen.
    await run_campaign()

func check_finish()->void:
    var record:=FileAccess.open(evidence+"tray-actions.json",FileAccess.WRITE)
    if record:
        record.store_string(JSON.stringify(_slip_actions))
        record.close()
    await super.check_finish()

func post_sharing(day:int)->bool:
    if day==1 and _postcard_route and not _saw_first_night:
        _saw_first_night=true
        if not await _loft_before_post():return false
    return await super.post_sharing(day)

func _loft_before_post()->bool:
    if host.post_office_room_index==0:
        var room:Node=host.stage.get_node("PostOfficeInterior")
        await click_at(room.next_arrow.get_global_rect().get_center())
        await settle(.6)
    if not await click("AtticEntry"):return false
    await wait_ready()
    var journey=host.campaign.journey
    var loft:=node("PostalSecondFloor")
    for i in journey.catalog.nights[0].objects.size():
        if i in journey.state.attic.get("1",[]):continue
        if not await click("AtticObject_"+str(i)):return false
        if not await click("SheetAction_0"):return false
        await settle()
    await settle(1.2)
    var stair:=node("LoftDownstairs")
    var bed:=node("CampaignSleep")
    if not verify(journey.can_sleep() and host.campaign.sharing_due(),"the only unfinished business is at the post office"):return false
    if not verify(stair!=null and stair.has_focus() and bed!=null and bed.get("hint")==0.0,"the staircase, not the bed, is the evening cue"):return false
    await shot("intake-stairs")
    if not await click("CampaignSleep"):return false
    await settle(.7)
    if not verify(node("PostalSecondFloor")==loft and stair.has_focus() and not host.busy and journey.state.day==1,"trying to sleep neither teleports nor posts mail"):return false
    if not await click("LoftDownstairs"):return false
    await wait_ready()
    _route_log("UNSENT_NIGHT stairs")
    return verify(host.view=="post_office_room" and journey.state.day==1,"walk back down to the same evening")

func click(id:String)->bool:
    if id.begins_with("Sharing") or id.begins_with("Visit_") or id.begins_with("PackP") or id in ["OnTheRound","LeaveForLater","SealSharingParcel","PutAwayReceipt","KeepOrSendGift","AtticEntry","CampaignSleep","LoftDownstairs"]:
        _slip_actions.append([Time.get_ticks_usec(),int(host.campaign.journey.state.day),id])
    if id=="SharingTray":
        var tab:=node(id) as Button
        if not verify(tab!=null and tab.accessibility_name in host.campaign._tray_task(true),"the slip names the tray that can actually be used"):return false
        await shot("intake-counter-"+str(host.campaign.journey.state.day))
    if not await super.click(id):return false
    if id=="SharingTray":
        var day:=int(host.campaign.journey.state.day)
        var parcel:=node("OnTheRound")
        var expected:String=["","G03","","","G08"][day] if "--qa-postal-intake" in OS.get_cmdline_user_args() else ""
        var actual:String=parcel.get_meta("parcel","") if parcel else ""
        await shot("intake-home-"+str(day))
        if not verify(actual==expected,"the parcel in hand belongs to this round: "+str(day)):return false
        if parcel:
            if not await click("OnTheRound"):return false
            if not verify(is_instance_valid(host.modal) and host.modal.key==expected,"open that sender's note"):return false
            if not await click("BackToTray"):return false
        _route_log("TRAY_SOURCE day=%d received=%s"%[day,actual])
    elif id=="SharingEnclosures":
        await shot("intake-first-enclosure")
    elif id in ["PackP05","PackP08"]:
        await shot("intake-"+id)
    elif id=="SharingReady" and is_instance_valid(node("SharingDispatch")):
        await shot("intake-tied-"+str(host.campaign.journey.state.day))
    return true

func _check_postcard_reply(receipt:Dictionary,stack:Control)->bool:
    if not await super._check_postcard_reply(receipt,stack):return false
    if _postcard_route:return true
    var leaf:int=stack.current
    if not await click("SharingEnclosures"):return false
    var picture:=node("SharingDrawing") as TextureRect
    if not verify(is_instance_valid(picture) and picture.is_visible_in_tree(),"drawings without a postcard"):return false
    var first:=picture.texture as AtlasTexture
    var expected:=preload("res://scripts/sharing/art.gd").texture(receipt.attachments.front()) as AtlasTexture
    if not verify(first!=null and expected!=null and first.atlas==expected.atlas and first.region==expected.region,"without a card the original first drawing stays first"):return false
    if not await click("SharingEnclosureBack"):return false
    return verify(node("SharingGallery")==null and stack.current==leaf,"returning to the page without sending a personal gift")
