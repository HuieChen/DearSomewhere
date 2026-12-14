extends "res://tests/five_day_playthrough.gd"
## A reader interested in the object puzzles. Do not let even a long press
## deliver mail, answer a question, skip into a different activity or save twice.
var skimmed:={}
var by_day:={}
var spoken_pages:=0
var mouse_used:=0
var held_secs:=0.0

func hold_event(mouse:bool,point:Vector2,down:bool)->void:
    if mouse:
        var tap:=InputEventMouseButton.new()
        tap.position=point
        tap.global_position=point
        tap.pressed=down
        tap.button_index=MOUSE_BUTTON_LEFT
        Input.parse_input_event(tap)
    else:
        var space:=InputEventKey.new()
        space.keycode=KEY_SPACE
        space.physical_keycode=KEY_SPACE
        space.pressed=down
        Input.parse_input_event(space)
    await process_frame

func key(code:Key)->void:
    var skim:=root.find_child("DialogueSkim",true,false)
    if code!=KEY_SPACE or not is_instance_valid(skim) or not is_instance_valid(host.modal):
        await super.key(code)
        return
    var panel:Control=host.modal
    var journey=host.campaign.journey
    var token:String=journey.token()
    var ident:=panel.get_instance_id()
    if skimmed.has(ident) or panel!=skim.dialogue or panel._closing or panel._locked:
        await super.key(code)
        return
    skimmed[ident]=token
    var day:=int(journey.state.day)
    var before:=int(panel.get_meta("campaign_page"))
    var total:int=skim.pages[panel.locale].size()
    var use_mouse:=skimmed.size()%2==0
    var point:Vector2=root.get_final_transform()*skim.arrow.get_global_rect().get_center()
    if use_mouse:
        var cursor:=InputEventMouseMotion.new()
        cursor.position=point
        cursor.global_position=point
        Input.parse_input_event(cursor)
        await process_frame
        mouse_used+=1
    await hold_event(use_mouse,point,true)
    var duration:=.8+maxi(0,total-1-before)*.37
    held_secs+=duration
    await settle(duration)
    await hold_event(use_mouse,point,false)
    await settle(.12)
    if not verify(is_instance_valid(panel) and host.modal==panel and journey.token()==token and not panel._closing,"holding never sends or answers at "+token):return
    var reached:=int(panel.get_meta("campaign_page"))
    if reached>before:
        by_day[day]=int(by_day.get(day,0))+1
        spoken_pages+=reached-before
    if reached<total-1:print("PARTIAL_SKIM ",token," ",before,"->",reached,"/",total," ",use_mouse)
    if not by_day.has(-day) and reached>before:
        await shot("skim-%d"%day)
        by_day[-day]=true
    # After a hold, let the outer player examine the current line and optional question.
    await process_frame

func check_inserts()->void:
    print("QUICK_READER ",skimmed.size()," different holds, ",mouse_used," mouse, ",spoken_pages," pages ",by_day,", ",held_secs," s held")
    for day in range(1,6):
        verify(by_day.has(day),"skimmed on day "+str(day))
