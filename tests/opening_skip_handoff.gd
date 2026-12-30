extends "res://tests/five_day_playthrough.gd"
## Skip during the paper dissolve, the bookshop page turn or either side of the loft.
func run()->void:
    var english:="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.set_value("language","en" if english else "zh")
    host.preferences.set_value("text_speed","fast")
    await settle(.65)
    if not await click("NewShift"):quit(1);return
    await settle(.5)
    var journey=host.campaign.journey
    for token in ["grandmother:2","grandmother:3"]:
        if not verify(host.view=="private_letter" and journey.token()==token,"personal mail before skip "+token):quit(1);return
        await operate(journey,journey.current_step(),token,"en" if english else "zh","edit")
        if not errors.is_empty():quit(1);return
        if token=="grandmother:2":await settle(.45)
    var entering:="--loft-in" in OS.get_cmdline_user_args()
    var leaving:="--loft-out" in OS.get_cmdline_user_args()
    var deadline:=Time.get_ticks_msec()+(65000 if entering or leaving else 22000)
    var film:Control
    var first:=""
    var shop_turn:="--bookshop" in OS.get_cmdline_user_args()
    while Time.get_ticks_msec()<deadline:
        await process_frame
        film=node("OpeningCinematic")
        if not is_instance_valid(film):continue
        if entering or leaving:
            var alpha:float=film._loft_scene.modulate.a
            if alpha>.15 and alpha<.85 and film._loft_scene.visible and (film._video.paused==entering):
                first=film._copy.text
                break
            continue
        if not shop_turn:
            var blank:=node("BeforeFirstWord")
            if blank and blank.modulate.a<.4 and blank.modulate.a>.01 and film._skip_button.visible:break
            continue
        if film._copy.text!=(film.EN_LINES if english else film.ZH_LINES)[0][0]:continue
        if film._copy.modulate.a>=.99:first=film._copy.text
        if first!="" and film._copy.modulate.a<.99:break
    if not verify(is_instance_valid(film) and Time.get_ticks_msec()<deadline,"reach the chosen skip window"):quit(1);return
    if entering or leaving:
        verify(film._roll.modulate.a>.94,"skip during a live loft dissolve")
    elif not shop_turn:
        verify(film._copy.text.is_empty() and film._roll.modulate.a<.01,"skip before the first bookshop line")
    else:
        verify(not first.is_empty(),"skip on the bookshop page turn")
    var count:=[0]
    film.completed.connect(func():count[0]+=1)
    if english:
        var at:Vector2=film._skip_button.get_global_rect().get_center()
        for down in [true,false]:
            var click_event:=InputEventMouseButton.new()
            click_event.position=at
            click_event.global_position=at
            click_event.button_index=MOUSE_BUTTON_LEFT
            click_event.pressed=down
            root.push_input(click_event,true)
    else:
        var escape:=InputEventKey.new()
        escape.keycode=KEY_ESCAPE
        escape.pressed=true
        root.push_input(escape,true)
        escape=escape.duplicate()
        escape.pressed=false
        root.push_input(escape,true)
    verify(film._skip_requested,"the real skip control accepted the input")
    var stale:=false
    var fading:=false
    var overlap:=false
    var score:AudioStreamPlayer=film._music
    if (entering or leaving) and film._reading_music.volume_linear>score.volume_linear:score=film._reading_music
    var start_volume:float=score.volume_linear
    var initial_ink:float=film._copy.modulate.a
    var wrote:=false
    deadline=Time.get_ticks_msec()+18000
    while is_instance_valid(film) and Time.get_ticks_msec()<deadline:
        if not wrote and film._pen_ready and is_instance_valid(film._anne_ink) and film._anne_ink.visible_characters>=12:
            wrote=true
            verify(film._anne_ink.text==(film.ANNE_EN if english else film.ANNE_ZH.replace("想念。外婆","想念。\n外婆")),"skip preserves Anne’s own words")
            await key(KEY_ESCAPE)
            continue
        if film.visible:
            stale=stale or film._copy.text!=first or film._copy.modulate.a>initial_ink+.01
            overlap=overlap or host.sound.music.playing
            fading=fading or (score.volume_linear<start_volume*.65 and score.volume_linear>start_volume*.1)
        await process_frame
    verify(wrote and host.view=="post_office_gate","one skip reaches Anne and her own skip reveals the street")
    verify(not stale and count[0]==1,"no late words or second transition under the loading sheet")
    print("HANDOFF opening=",start_volume," overlap=",overlap," fade=",fading," next=",host.sound.music.playing," volume=",host.sound.music.volume_linear," stream=",host.sound.music.stream.resource_path if host.sound.music.stream else "-")
    verify(not overlap and fading and host.sound.music.playing,"recorded intro fades before the office guitar")
    verify(is_instance_valid(node("OpeningMossnerBubble")) and not is_instance_valid(node("CampaignConversation")),"Mossner waits for a click after skipping")
    verify(host.sound.music.stream.resource_path.ends_with("/Guitar.wav") and host.sound.music.volume_linear>.001,"audible supplied guitar")
    verify(host.sound._score_request()=="welcome","arrival only")
    host.sound.set_opening_active(false)
    verify(host.sound._score_request()=="welcome","repeat teardown never cuts the cue")
    host.sound.set_location("post_office_door",540,false)
    host.sound.set_location("post_office",545,true)
    verify(host.sound._score_request().is_empty(),"no second intro returning indoors")
    print("OPENING_SKIP checks=%d failures=%d"%[checks,errors.size()])
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)
