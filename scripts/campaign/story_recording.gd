extends Control

const UI := preload("res://scripts/ui/paper_ui.gd")
const Art := preload("res://scripts/campaign/campaign_art.gd")
const LISTEN_GAIN := -2.0
const SILENCE := -60.0

var player: AudioStreamPlayer
var button: Button
var progress: ProgressBar
var sound: Node
var locale: String
var wants_playback := false
var at_end := false
var paused_at := 0.0
var motion: Tween

func configure(feedback: Node, language: String) -> void:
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
    UI.place(button,self,Rect2(0,0,size.x,48))
    button.pressed.connect(_toggle)
    button.disabled = player.stream == null
    _refresh_button()

    progress = ProgressBar.new()
    progress.name = "RecordingProgress"
    progress.show_percentage = false
    progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
    progress.max_value = player.stream.get_length() if player.stream else 1.0
    var track:=UI.style(Color("ddcaac"),Color.TRANSPARENT,5)
    var played:=UI.style(Color("6d9581"),Color.TRANSPARENT,5)
    for box:StyleBoxFlat in [track,played]:
        box.set_border_width_all(0)
        box.content_margin_left=0
        box.content_margin_right=0
        box.content_margin_top=0
        box.content_margin_bottom=0
    progress.add_theme_stylebox_override("background",track)
    progress.add_theme_stylebox_override("fill",played)
    UI.place(progress,self,Rect2(4,59,size.x-8,8))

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
    if player.stream == null:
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
    if player == null or not player.playing:
        return
    button.disabled = true
    wants_playback = false
    await _ramp_to(SILENCE,0.14).finished
    player.stop()
    paused_at = 0.0
    button.disabled = false
    progress.value = 0.0
    _refresh_button()

func _finished() -> void:
    paused_at = 0.0
    wants_playback = false
    at_end = true
    progress.value = progress.max_value
    _refresh_button()

func _process(_delta: float) -> void:
    if player != null and player.playing:
        progress.value = player.get_playback_position()
