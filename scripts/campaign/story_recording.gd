extends Control

const UI := preload("res://scripts/ui/paper_ui.gd")
const Art := preload("res://scripts/campaign/campaign_art.gd")
const LISTEN_GAIN := -2.0
const SILENCE := -60.0

var player: AudioStreamPlayer
var button: Button
var progress: Tape
var scrubbing := false
var resume_after_seek := false
var sound: Node
var locale: String
var wants_playback := false
var at_end := false
var paused_at := 0.0
var motion: Tween

func configure_copy(feedback:Node, language:String, title:String, detail:String)->void:
    # The toolbar already prepared the recorder. Keep the full image,
    # including the transparent margins used to position it on the sleeve.
    var recorder:=preload("res://scripts/rebuild/authored_quickbar.gd").artwork("recorder") as AtlasTexture
    var icon:=UI.texture(self,"",Rect2(4,12,144,126))
    if recorder!=null:icon.texture=recorder.atlas
    icon.name="RecordingArtwork"
    var column_width:=size.x-178
    UI.label(self,title,Rect2(166,5,column_width,38),25,Color("59483a"))
    UI.label(self,detail,Rect2(166,49,column_width,32),19,Color("705b46"))
    configure(feedback,language,Rect2(166,86,column_width,48))

func configure(feedback: Node, language: String, controls:=Rect2()) -> void:
    sound = feedback
    locale = language
    player = AudioStreamPlayer.new()
    player.stream = load(str(Art.get_binding("performance_audio"))) as AudioStream
    player.bus = AudioFeedback.MUSIC_BUS
    player.volume_db = SILENCE
    player.finished.connect(_finished)
    add_child(player)

    button = Button.new()
    button.name = "ListenToggle"
    UI.apply_button_style(button)
    UI.apply_stationery_action(button,true)
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    if controls.size == Vector2.ZERO:
        controls=Rect2(0,0,size.x,48)
    var button_width:=minf(153.0,controls.size.x*.62)
    UI.place(button,self,Rect2(controls.position,Vector2(button_width,47)))
    button.pressed.connect(_toggle)
    button.disabled = player.stream == null
    _refresh_button()

    progress = Tape.new()
    progress.name = "RecordingProgress"
    progress.max_value = player.stream.get_length() if player.stream else 1.0
    progress.accessibility_name = _tr("录音位置","Recording position")
    progress.focus_mode = FOCUS_ALL if player.stream else FOCUS_NONE
    progress.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    progress.mouse_filter = MOUSE_FILTER_STOP if player.stream else MOUSE_FILTER_IGNORE
    UI.place(progress,self,Rect2(controls.position+Vector2(button_width+16,0),Vector2(controls.size.x-button_width-20,47)))
    progress.gui_input.connect(_seek_input)
    progress.focus_entered.connect(progress.queue_redraw)
    progress.focus_exited.connect(_release)
    get_window().focus_exited.connect(_release)

class Tape extends Range:
    # Stereo peak in 96 equal spans of the supplied performance excerpt.
    # WAV SHA256 fca15162983d65062a70ee41418b2c798ce01efb11998fa03c8d88e672beae8a
    const HEIGHTS:=[36, 47, 55, 45, 35, 55, 51, 28, 55, 43, 36, 90, 61, 46, 44, 54, 33, 93, 53, 44, 59, 55, 48, 34, 79, 39, 54, 58, 41, 67, 95, 48, 51, 51, 53, 66, 51, 25, 35, 49, 37, 46, 72, 34, 62, 40, 36, 31, 87, 43, 57, 45, 36, 54, 59, 49, 77, 53, 51, 86, 57, 46, 45, 54, 35, 74, 54, 44, 53, 45, 42, 34, 87, 32, 56, 59, 44, 61, 100, 45, 50, 58, 46, 70, 48, 25, 38, 53, 38, 41, 73, 33, 55, 28, 12, 3]
    func _draw()->void:
        var y:=size.y*.5
        var end:=ratio*size.x
        var step_x:=size.x/HEIGHTS.size()
        for i in HEIGHTS.size():
            var h:=1.2+float(HEIGHTS[i])*.15
            var x:=(i+.5)*step_x
            draw_line(Vector2(x,y-h),Vector2(x,y+h),Color("34685e") if x<=end else Color("997254"),maxf(1.0,step_x*.6),true)
        draw_line(Vector2(end,3),Vector2(end,size.y-3),Color("813d33"),2.5,true)
        if has_focus():draw_line(Vector2(0,size.y-1),Vector2(size.x,size.y-1),Color("34685e"),1.6)

func _seek_input(event:InputEvent)->void:
    if not player.stream or button.disabled:return
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if event.pressed and not event.canceled:
            progress.grab_focus()
            _begin_seek()
        if scrubbing:
            if not event.canceled:_preview(progress.max_value*event.position.x/progress.size.x)
            if not event.pressed or event.canceled:_release()
        progress.accept_event()
    elif event is InputEventMouseMotion and scrubbing:
        _preview(progress.max_value*event.position.x/progress.size.x)
    elif event is InputEventKey and event.pressed and progress.has_focus():
        var t:=progress.value
        match event.keycode:
            KEY_LEFT:t-=1
            KEY_RIGHT:t+=1
            KEY_HOME:t=0
            KEY_END:t=progress.max_value
            KEY_SPACE,KEY_ENTER:
                if not event.echo:_toggle()
                progress.accept_event()
                return
            _:return
        _begin_seek()
        _preview(t)
        _release()
        progress.accept_event()

func _begin_seek()->void:
    if scrubbing:return
    scrubbing=true
    resume_after_seek=wants_playback
    if motion and motion.is_valid():motion.kill()
    if player.playing:_ramp_to(SILENCE,.05)

func _preview(t:float)->void:
    progress.value=clampf(t,0,progress.max_value-.06)
    progress.queue_redraw()

func _release()->void:
    progress.queue_redraw()
    if not scrubbing:return
    scrubbing=false
    if motion and motion.is_valid():motion.kill()
    paused_at=progress.value
    at_end=false
    var resume:=resume_after_seek
    wants_playback=resume
    # A single play at release avoids a burst of restarts during the drag.
    if resume:
        player.volume_db=SILENCE
        player.play(paused_at)
        _ramp_to(LISTEN_GAIN,.10)
    else:player.stop()
    _refresh_button()

func _tr(zh: String, en: String) -> String:
    return en if locale == "en" else zh

func _refresh_button() -> void:
    if wants_playback:
        button.text = _tr("暂停","Pause")
    elif at_end:
        button.text = _tr("再听一遍","Listen again")
    elif paused_at > 0.0 or player.playing:
        button.text = _tr("接着听","Resume")
    else:
        button.text = _tr("播放","Play")

func _toggle() -> void:
    if player.stream == null or scrubbing:
        return
    if wants_playback:
        wants_playback = false
        sound.play("story_tape_pause")
        _ramp_to(SILENCE,0.14).finished.connect(func():
            if not wants_playback and player.playing:
                paused_at = player.get_playback_position()
                player.stop()
                progress.value = paused_at
                _refresh_button())
    else:
        wants_playback = true
        at_end = false
        sound.play("story_tape_play")
        sound.focus_story_recording(player)
        if not player.playing:
            player.volume_db = SILENCE
            player.play(paused_at)
        _ramp_to(LISTEN_GAIN,0.42)
    _refresh_button()

func _ramp_to(level: float, seconds: float) -> Tween:
    if motion != null and motion.is_valid():
        motion.kill()
    motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_property(player,"volume_db",level,seconds)
    return motion

func silence() -> void:
    scrubbing=false
    resume_after_seek=false
    if player == null or not player.playing:
        return
    button.disabled = true
    wants_playback = false
    await _ramp_to(SILENCE,0.14).finished
    player.stop()
    paused_at = 0.0
    button.disabled = false
    progress.value = 0.0
    progress.queue_redraw()
    _refresh_button()

func _finished() -> void:
    if scrubbing:return
    paused_at = 0.0
    wants_playback = false
    at_end = true
    progress.value = progress.max_value
    progress.queue_redraw()
    _refresh_button()

func _process(_delta: float) -> void:
    if not scrubbing and player != null and player.playing:
        progress.value = player.get_playback_position()
        progress.queue_redraw()
