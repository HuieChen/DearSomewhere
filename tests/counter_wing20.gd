extends "res://tests/round_guidance_input.gd"
## Start from a validated right-room checkpoint, then use viewport input only.
var opened := 0
var at_counter := false

func observe_panel(panel: Node) -> void:
    if panel.name != &"CampaignConversation":return
    opened += 1
    var room = node("PostOfficeInterior")
    var actor := node("OpeningMossner")
    at_counter = room != null and room.room_index == 0 and not room.transitioning and host.post_office_room_index == 0 and host.SpeechArt.painted(actor)

func checkpoint(id: String) -> bool:
    var j = host.campaign.journey
    j.state = fresh.duplicate(true)
    var day := int(j.event(id).day)
    j.state.day = day
    host.core.state.day = day
    j.state.briefings = {}
    for d in range(1,day+1):j.state.briefings[str(d)] = true
    # A done flag by itself fails the production save reader. Commit the
    # immediately preceding action through submit(), including both card faces.
    var start := "music_found" if day == 1 else "cover_letter"
    for entry: Dictionary in j.catalog.events:
        if entry.id == start:break
        if entry.get("optional",false):continue
        var prior: Dictionary = j.state.events[entry.id]
        prior.step = entry.steps.size()
        prior.done = true
    j.state.selected = start
    if day == 1:
        if not verify(j.submit("music_found:0",{"found":true,"card_listened":true},"chess_stall").is_empty(),"pick up the music card"):return false
        if not verify(j.submit("music_found:1",{"seen":[0,1]},"post_office").is_empty(),"inspect both faces"):return false
    else:
        j.state.events.cover_letter.step = 3
        var actions: Array = j.event(start).steps[3].actions
        if not verify(j.submit("cover_letter:3",{"actions":actions,"dispatched":true},"post_office").is_empty(),"dispatch Saturday's application"):return false
    j.state.room = 1
    if not verify(j.save() and j.load_journey() and not j.recovered_backup,id+" valid right-room save"):return false
    host.campaign.sync_time()
    var token := "music_found:2" if day == 1 else "last_letter:0"
    var proof: bool = j.state.events.music_found.choices["1"].seen == [0,1] if day == 1 else j.state.events.cover_letter.choices["3"].dispatched
    return verify(proof and j.token()==token and j.state.room==1 and host.campaign._morning_seen() and host.campaign.counter_conversation_pending(),token+" return, not morning briefing")

func press_again(keyboard: bool, point: Vector2) -> void:
    if not keyboard:
        var motion := InputEventMouseMotion.new()
        motion.position = point
        motion.global_position = point
        root.push_input(motion,true)
    for down: bool in [true,false]:
        if keyboard:
            var k := InputEventKey.new()
            k.keycode = KEY_E
            k.physical_keycode = KEY_E
            k.pressed = down
            root.push_input(k,true)
        else:
            var b := InputEventMouseButton.new()
            b.position = point
            b.global_position = point
            b.button_index = MOUSE_BUTTON_LEFT
            b.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
            b.pressed = down
            root.push_input(b,true)

func check_wing(id: String, keyboard: bool) -> void:
    var tag := id + ("-key" if keyboard else "-tray")
    if not checkpoint(id):return
    var j = host.campaign.journey
    var token: String = j.token()
    var first: Dictionary = host.campaign._dialogue_pages(j.current_step().turns,host.preferences.values.language)[0]
    await host.campaign.begin_arrival()
    await wait_ready()
    var room = node("PostOfficeInterior")
    var tray := node("OpenPostalDesk")
    var cue := node("OpeningMossnerBubble")
    var actor := node("OpeningMossner")
    if not verify(room!=null and room.room_index==1 and tray!=null and tray.is_visible_in_tree() and actor!=null and cue!=null and not actor.is_visible_in_tree() and not cue.is_visible_in_tree(),tag+" empty workroom"):return
    var point := tray.get_global_rect().get_center()
    await check_pointer(tray,point)
    await shot(tag+"-right")
    opened = 0
    at_counter = false
    press_again(keyboard,point)
    await process_frame
    if not verify(room.transitioning and not is_instance_valid(host.modal) and opened==0,tag+" moves before opening"):return
    press_again(keyboard,point)
    await settle(.95)
    var panel = node("CampaignConversation")
    if not verify(opened==1 and at_counter and panel!=null and host.modal==panel,tag+" opens once after the left counter is visible"):return
    verify(panel._scene_actors.has(actor) and not cue.is_visible_in_tree(),tag+" same Mossner, no duplicate prompt")
    verify(panel.get_meta("campaign_page",-1)==0 and panel._authored_text==first.text and panel._speaker=="Mossner",tag+" first sentence retained")
    verify(j.token()==token and not j.state.events[id].done,tag+" unchanged task")
    await shot(tag+"-left")
    await key(KEY_ESCAPE)
    await wait_ready()
    verify(not is_instance_valid(host.modal) and actor.is_visible_in_tree() and cue.is_visible_in_tree(),tag+" cancel restores the counter")
    verify(j.load_journey() and not j.recovered_backup and j.token()==token and not j.state.events[id].done,tag+" no accidental progress saved")

func run() -> void:
    var english := "--english" in OS.get_cmdline_user_args()
    root.unfocusable = true
    root.size = Vector2i(960,540) if english else Vector2i(1280,720)
    root.content_scale_size = Vector2i(1600,900)
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    var slot := "user://qa/wing20/"+str(Time.get_ticks_usec())+"/"
    host.core.save_path = slot+"world.json"
    host.preferences.path = slot+"prefs.json"
    host.preferences.values.language = "en" if english else "zh"
    host.preferences.values.text_speed = "instant"
    host.core.new_game()
    var j = host.campaign.journey
    j.path = slot+"journey.json"
    if not verify(j.new_journey(),"isolated save"):quit(1);return
    fresh = j.state.duplicate(true)
    fresh.intro_seen = true
    host.child_entered_tree.connect(observe_panel)
    for id: String in ["music_found","last_letter"]:
        for keyboard: bool in [false,true]:
            await check_wing(id,keyboard)
            if is_instance_valid(host.modal):host._close()
            await settle(.35)
    print("COUNTER_WING ",host.preferences.values.language," checks=",checks," failures=",errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)
