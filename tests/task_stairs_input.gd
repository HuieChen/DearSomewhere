extends "res://tests/round_guidance_input.gd"
## Test the directions offered on the actual slip at both ends of the stairs.
## Isolated checkpoints put the player near a transition. Only input traverses it.
func open_route(tag:String,expected:String)->bool:
    if not await click("OpenTasks"):return false
    await settle(.32)
    var button:=node(expected) as Button
    var choices:Array[String]=[]
    for id in ["TasksToMap","TasksToBag","TasksToRoom","TasksUpstairs","TasksDownstairs","TasksToInspect"]:
        if is_instance_valid(node(id)):choices.append(id)
    print("FOOTER ",tag," ",choices," ",host.campaign._task_summary())
    await shot(tag)
    if not verify(is_instance_valid(button) and choices==[expected],tag+" points to "+expected):
        await key(KEY_ESCAPE)
        return false
    if expected in ["TasksUpstairs","TasksDownstairs"]:
        var text:String=host._tr("上楼","Upstairs") if expected=="TasksUpstairs" else host._tr("下楼","Downstairs")
        var font:=button.get_theme_font("font")
        var width:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x
        verify(text in button.text and width<=button.size.x,tag+" legible action")
    return true

func enter_floor(tag:String,up:bool,cancel:bool=false)->void:
    var c=host.campaign
    var j=c.journey
    var token:String=j.token()
    var before:Dictionary=j.state.events.duplicate(true)
    var clues:Dictionary=j.state.evidence.duplicate(true)
    var id:="TasksUpstairs" if up else "TasksDownstairs"
    if not await open_route(tag,id):return
    if cancel:
        var more:=node("AskForSuitcase") as Button
        if verify(more!=null and more.is_visible_in_tree(),"optional suitcase hint stays folded "+tag):
            verify(not host.modal.has_meta("asked_suitcase"),"no automatic solution")
            await click("AskForSuitcase")
            var lines:=""
            for label:Label in host.modal.find_children("*","Label",true,false):
                if label.is_visible_in_tree():lines+=label.text
            verify(host._tr("手提箱","suitcase") in lines,"suitcase clue available")
            if not up:verify(host._tr("上楼","Upstairs") not in lines,"never direct the player upstairs when already in the loft")
            verify(not host.modal.has_meta("asked_route") and node(id)!=null,"asking about the case never answers the current route")
            await shot(tag+"-hint")
        var view:String=host.view
        await key(KEY_ESCAPE)
        await wait_ready()
        verify(view==host.view and j.token()==token and not is_instance_valid(host.modal),"cancel stays on original floor")
        if not await open_route(tag+"-again",id):return
        verify(node("AskForSuitcase")!=null,"closing the slip folds its optional clue")
    await click(id)
    await wait_ready()
    verify(host.view==("postal_loft" if up else "post_office_room"),tag+" correct room")
    if not up:verify(host.post_office_room_index==1,"down to workroom first")
    verify(not is_instance_valid(host.modal) and not host.busy,tag+" no map, bag or pending dialog")
    verify(j.state.events==before and j.state.evidence==clues and j.token()==token,tag+" stairs never complete a step or inspect a letter")
    await shot(tag+"-arrival")

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(960,540) if not "--wide" in OS.get_cmdline_user_args() else Vector2i(1920,1080)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.preferences.values.text_speed="instant"
    var c=host.campaign
    var j=c.journey
    j.path="user://qa/stairs.json"
    verify(j.new_journey(),"fresh isolated journey")
    j.state.intro_seen=true
    j.state.evidence.attic_key="阁楼钥匙"
    fresh=j.state.duplicate(true)
    setup_step("future_self",0)
    host._post_office_room(0)
    await wait_ready()
    if await open_route("start-at-counter","TasksToRoom"):
        await click("TasksToRoom")
        await settle(.92)
    verify(host.post_office_room_index==1,"workroom before upstairs")
    await enter_floor("future-letter",true,true)
    if host.view=="postal_loft":
        verify(is_instance_valid(node("AtticSelfLetters")),"the future letter is still on the desk")
        if await open_route("letter-on-desk","TasksToBag"):await key(KEY_ESCAPE)
    setup_step("blank",0,false)
    c._build_loft()
    await wait_ready()
    await enter_floor("back-for-mail",false,true)
    if host.view=="post_office_room" and await open_route("still-to-collect","TasksToRoom"):
        await click("TasksToRoom")
        await settle(.92)
        verify(host.post_office_room_index==0 and not j.state.events.blank.collected,"the letter still needs picking up")
    for day in range(1,5):
        j.state=fresh.duplicate(true)
        j.state.day=day
        host.core.state.day=day
        j.state.briefings={str(day):true}
        for item:Dictionary in j.catalog.events:
            if int(item.day)<=day:
                j.state.events[item.id].done=true
                j.state.events[item.id].step=item.steps.size()
        verify(j.day_complete(),"end of route %d"%day)
        host._post_office_room(1)
        await wait_ready()
        await enter_floor("evening-%d"%day,true)
        if host.view=="postal_loft":
            if await open_route("in-loft-%d"%day,"TasksToBag"):await key(KEY_ESCAPE)
            verify(j.state.day==day,"opening tasks did not sleep")
    setup_step("somewhere",0)
    host._post_office_room(1)
    await wait_ready()
    if await open_route("last-letter-at-desk","TasksToBag"):await key(KEY_ESCAPE)
    setup_step("music_home",0,false)
    host._post_office_room(1)
    await wait_ready()
    if await open_route("day-five-lookout","TasksToMap"):await key(KEY_ESCAPE)
    setup_step("mayor",1)
    host._post_office_room(0)
    await wait_ready()
    if await open_route("two-questions","TasksToMap"):
        if verify(node("AskForDirection")!=null and node("AskForSuitcase")!=null,"route and keepsake are separate"):
            await click("AskForDirection")
            verify(host.modal.has_meta("asked_route") and not host.modal.has_meta("asked_suitcase"),"directions do not give a suitcase solution")
            await shot("route-only")
        await key(KEY_ESCAPE)
    setup_step("future_self",0)
    j.state.evidence.erase("attic_key")
    host._post_office_room(1)
    await wait_ready()
    verify(node("AtticEntry")==null,"no painted stair action without key")
    await click("OpenTasks")
    verify(node("TasksUpstairs")==null,"no shortcut without key")
    verify(node("AskForSuitcase")==null,"no suitcase clue before the key")
    await key(KEY_ESCAPE)
    host.sound.shutdown()
    await settle(.38)
    host.queue_free()
    await process_frame
    await process_frame
    print("STAIR_ROUTES ",checks," errors ",errors)
    quit(0 if errors.is_empty() else 1)
