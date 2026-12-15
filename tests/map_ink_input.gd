extends "res://tests/letter_trail_input.gd"
## The map should also stay clear for a returning player with five finished days.
func _check_history()->void:
    var prior:=OS.get_environment("MAP_PRIOR_QA")
    if prior.is_empty():return
    var j=host.campaign.journey
    if not verify(DirAccess.copy_absolute(prior,j.path)==OK and j.load_journey() and j.state.finished,"load the isolated completed save"):return
    for d:int in [4,1,3,2,5]:
        if not verify(j.select_chapter(d) and j.load_journey() and j.state.day==d,"reopen day "+str(d)):return
        var before:Dictionary=j.state.duplicate(true)
        host._map()
        await settle(.36)
        _clean_map("day "+str(d))
        verify(node("PostmarkStack")==null and node("TurnPostmarks")==null,"no souvenir sheet "+str(d))
        await shot("day-map-"+str(d))
        if d==5:
            await click("Map_bookstore")
            await wait_ready()
            verify(host.view=="world" and host.campaign.at("bookstore"),"a click travels immediately after the last delivery")
            host._post_office_room(0)
        else:
            await click("ClosePaperMap")
            await wait_ready()
            verify(j.state==before,"opening a map leaves the checkpoint untouched "+str(d))
    await wait_ready()
