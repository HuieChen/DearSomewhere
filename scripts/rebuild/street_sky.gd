extends Node
## The street clock continues to run while the player bends the light.
## Only horizontal travel plays a note. The return is always silent.
const TUNE := [0, 4, 7, 9, 7, 4, 2, -3]
const DAY_WIDTH := 928.0
const START := 10.0
const KNOTS := [540.0, 720.0, 1050.0, 1200.0]
var road
var _mask: Image
var _held := false
var _dragging := false
var _anchor := Vector2.ZERO
var _previous_x := 0.0
var _phase := 0.0
var _target := 0.0
var _note := 0
var _elapsed := 0.0
var _released := 0.0
var _home := 0.0
var active := false

func bind(street: Control, audio: Node, sky: Image) -> void:
    road = street
    sound = audio
    set_process(false)
    set_process_input(false)
    _mask = sky
    if _mask and not _mask.is_empty():
        road.world.gui_input.connect(_on_gui)

func _available() -> bool:
    return road.is_visible_in_tree() and not road.photo_composition_active and (
        not road.can_interact.is_valid() or road.can_interact.call())

func _sky_at(local: Vector2) -> bool:
    if local.y > 340.0 or not Rect2(Vector2.ZERO, road.world.size).has_point(local): return false
    var uv: Vector2 = local / road.world.size
    # The cloud shader feathers out at the top of the painting.
    uv.y = maxf(uv.y, 0.0875)
    return _mask.get_pixelv(Vector2i(uv * Vector2(_mask.get_size()))).r > 0.46

func _on_gui(event: InputEvent) -> void:
    if not event is InputEventMouse: return
    if not _available():
        _finish()
        return
    var at: Vector2 = road.world.get_global_transform_with_canvas() * event.position
    if event is InputEventMouseMotion:
        if _held and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0: _release()
        road.world.mouse_default_cursor_shape = Control.CURSOR_HSIZE if _held or _sky_at(event.position) else Control.CURSOR_ARROW
        if not _held: return
        if not _dragging:
            var delta := (at - _anchor).abs()
            if delta.y > START and delta.y > delta.x:
                _release()
                return
            if delta.x < START: return
            if not active: _phase = _clock_phase()
            _target = _phase
            _dragging = true
            active = true
            _note = roundi(_target * 2.0)
            pluck(TUNE[posmod(_note, TUNE.size())])
        _target += (at.x - _previous_x) / DAY_WIDTH * 4.0
        _previous_x = at.x
        # Keep a small dead band on either side of a note boundary.
        if absf(_target * 2.0 - _note) >= 0.59:
            _note = roundi(_target * 2.0)
            pluck(TUNE[posmod(_note, TUNE.size())])
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.canceled or not event.pressed:
            if _held: _release()
        elif _sky_at(event.position):
            _held = true
            _previous_x = at.x
            _anchor = at
            set_process(true)
            set_process_input(true)

func _input(event: InputEvent) -> void:
    var cancel: bool = event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed: cancel = true
    if cancel:
        if _available(): get_viewport().set_input_as_handled()
        _release()

func _notification(what: int) -> void:
    if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_MOUSE_EXIT] and _held:
        _release()

func _release() -> void:
    _held = false
    _dragging = false
    road.world.mouse_default_cursor_shape = Control.CURSOR_ARROW
    set_process_input(false)
    if not active:
        set_process(false)
        return
    _elapsed = 0.0
    _released = _phase
    _home = _target + wrapf(_clock_phase() - _target, -2.0, 2.0)

func _finish() -> void:
    _release()
    if active:
        active = false
        road._paint_light(road.display_minute)
    set_process(false)

func _clock_phase() -> float:
    var minute: float = road.display_minute
    if minute < 360.0 or minute >= 1200.0: return 3.0
    if minute < 540.0: return 3.0 + inverse_lerp(360.0, 540.0, minute)
    for i in 3:
        if minute < KNOTS[i+1]: return i + inverse_lerp(KNOTS[i], KNOTS[i+1], minute)
    return 3.0

func _minute(value: float) -> float:
    var p := fposmod(value, 4.0)
    if p >= 3.0: return lerpf(360.0, 540.0, p-3.0)
    var i := floori(p)
    return lerpf(KNOTS[i], KNOTS[i+1], p-i)

func _process(dt: float) -> void:
    if not _available():
        _finish()
        return
    if not active: return
    if _dragging or (not _held and _elapsed < 0.2):
        _phase = lerpf(_phase, _target, 1.0-exp(-dt * 24.0))
        if not _held:
            _elapsed += dt
            _released = _phase
    elif not _held:
        _elapsed += dt
        if _elapsed >= 1.55:
            _finish()
            return
        # Keep the chosen direction even if the real clock crosses midnight
        # or passes the opposite side of the cycle while the light settles.
        _home += wrapf(_clock_phase() - _home, -2.0, 2.0)
        _phase = lerpf(_released, _home, smoothstep(0.32, 1.55, _elapsed))
    road._paint_light(_minute(_phase))

static var _tine: AudioStreamWAV
var sound
var _last := -100
var _voices: Array[AudioStreamPlayer] = []

static func tine() -> AudioStreamWAV:
    if _tine: return _tine
    const RATE := 22050
    const LENGTH := 17640
    var pcm := PackedByteArray()
    pcm.resize(LENGTH * 2)
    for i in LENGTH:
        var t := float(i) / RATE
        var phase := TAU * 523.251 * t
        var sample := (sin(phase) + .24*sin(phase*2.005)*exp(-9*t) + .13*sin(phase*4.2)*exp(-43*t))
        sample *= smoothstep(0, .003, t) * exp(-6.4*t) * smoothstep(0, .14, .8-t)
        pcm.encode_s16(i*2, roundi(20000 * sample))
    _tine = AudioStreamWAV.new()
    _tine.format = AudioStreamWAV.FORMAT_16_BITS
    _tine.mix_rate = RATE
    _tine.data = pcm
    return _tine

func pluck(semitones: int) -> void:
    if not is_instance_valid(sound) or sound.muted or sound.get_volumes().effects <= 0: return
    var now := Time.get_ticks_msec()
    if now - _last < 42: return
    _last = now
    var voice: AudioStreamPlayer
    for v in _voices:
        if not v.playing:
            voice = v
            break
    if not voice:
        if _voices.size() >= 5: return
        voice = AudioStreamPlayer.new()
        voice.bus = sound.SFX_BUS
        add_child(voice)
        _voices.append(voice)
        voice.stream = tine()
    voice.volume_db = -17.0
    voice.pitch_scale = pow(2.0, semitones / 12.0)
    voice.play()
    sound.cue_played.emit("sky_note", str(semitones))
