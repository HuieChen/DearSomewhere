extends Control
## The first two calls in kaiju_card.wav occupy 0.10–0.95 and 1.40–2.23 s.
## Time is printed along the leaf. The player never has to race the recording.
signal echoed
signal touched
signal retry(reason: String)
signal replay

const CALLS := [Vector2(.10, .95), Vector2(1.40, 2.23)]
const COUNT := 5
const PAPER := Color("fff3cc")
const INK := Color("234a61")
const CORAL := Color("af412d")
const PopUp = preload("res://scripts/campaign/music_pop_up.gd")

var source: AudioStreamPlayer
var leaf: PopUp
var cue: float
var holes: Array[Button] = []
var starts: Array[int] = []
var first := -1
var ready_to_echo := false
var resolved := false
var english := false
var _pulse := 0.0
var _playhead := -1.0
var _listen_only := false
var _again: Button

func mount(card: PopUp, player: AudioStreamPlayer, seconds: float, en: bool, listen_only: bool) -> void:
    leaf = card
    source = player
    english = en
    cue = seconds
    _listen_only = listen_only
    name = "CardEcho"
    mouse_filter = MOUSE_FILTER_IGNORE
    leaf.add_child(self)
    size = leaf.size
    for call_span: Vector2 in CALLS:
        starts.append(floori(call_span.x * COUNT / cue))
    if not listen_only:
        for i in COUNT:
            # The wave starts 13 units above the hole. Leave it available
            # for the loupe instead of turning a look into a mistimed note.
            var pad := _target("EchoHole" + str(i), _centre(i)+Vector2(0,10), Vector2(43,42))
            pad.accessibility_name = ("Hole %d of 5" if en else "第 %d 孔，共五孔") % (i+1)
            pad.pressed.connect(_tap.bind(i))
            holes.append(pad)
        for i in COUNT - 1:
            holes[i].focus_neighbor_right = holes[i].get_path_to(holes[i+1])
            holes[i+1].focus_neighbor_left = holes[i+1].get_path_to(holes[i])
        # Reuse the pair of music notes printed on the right leaf.
        _again = _target("EchoListen", _point(.71, -.23), Vector2(65, 65))
        _again.accessibility_name = "Replay the card" if en else "重听贺卡"
        _again.pressed.connect(func():
            first = -1
            replay.emit()
            queue_redraw())
        sync(false, false)
    _process(0.0)

func _target(id: String, centre: Vector2, extent: Vector2) -> Button:
    var target := Button.new()
    target.name = id
    target.position = centre - extent * .5
    target.size = extent
    target.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    var empty := StyleBoxEmpty.new()
    for style: String in ["normal","pressed","focus","hover","hover_pressed","disabled"]:
        target.add_theme_stylebox_override(style, empty)
    add_child(target)
    target.focus_entered.connect(queue_redraw)
    target.focus_exited.connect(queue_redraw)
    target.mouse_entered.connect(queue_redraw)
    target.mouse_exited.connect(queue_redraw)
    return target

# Open pose of music_pop_up.gd's right leaf. Never draw over a moving cover.
func _point(x: float, z: float) -> Vector2:
    return _printed(size,x,z)

static func print_bounds(extent:Vector2)->Rect2:
    var start:=_printed(extent,.14,.56)
    var end:=_printed(extent,.14+.184*(COUNT-1),.56)
    return Rect2(start,end-start).abs().grow_individual(17,33,17,-11)

static func _printed(extent:Vector2,x:float,z:float)->Vector2:
    var unit := minf(extent.x / 2.21, extent.y / 1.72)
    return extent * Vector2(.50, .71) + Vector2(x + .081*z, .66*z - .039*x) * (unit/(1.0 + .085*z))

func _centre(index: int) -> Vector2:
    return _point(.14 + .184 * index, .56)

func sync(listened: bool, matched: bool) -> void:
    ready_to_echo = listened
    resolved = matched
    for i in holes.size():
        var pad := holes[i]
        pad.disabled = not listened or matched
        pad.mouse_filter = MOUSE_FILTER_IGNORE if pad.disabled else MOUSE_FILTER_STOP
        if listened:
            var phase := ["袭来", "余响", "停顿", "袭来", "余响"]
            var phases_en := ["attack", "tail", "rest", "attack", "tail"]
            pad.accessibility_description = ("Roar: %s. Tap each onset, left to right. No timer." % phases_en[i]) if english else ("吼声%s。按顺序敲两次起音，不限时。" % phase[i])
    queue_redraw()

func _tap(i: int) -> void:
    if not ready_to_echo or resolved: return
    touched.emit()
    _pulse = .24
    if first < 0:
        first = i
    else:
        var previous := first
        first = -1
        if previous == starts[0] and i == starts[1]:
            echoed.emit()
        elif previous != starts[0]:
            retry.emit("start")
        else:
            # Keep the player's first correct onset. The replay button
            # remains an explicit way to clear both and start over.
            first=previous
            retry.emit("early" if i < starts[1] else "late")
    queue_redraw()

func _process(delta: float) -> void:
    visible = leaf.opening >= .999
    if not visible: return
    var now := minf(cue, source.get_playback_position()) if source.playing else -1.0
    if now == _playhead and _pulse <= 0.0: return
    _playhead = now
    _pulse = maxf(0.0, _pulse - delta)
    queue_redraw()

func _draw() -> void:
    # Two short contours show the two voices and the blank space between them.
    # Retaining their outlines gives silent and slower players the same evidence.
    var span := _centre(1) - _centre(0)
    var origin := _centre(0) - span * .5
    var fraction := clampf(_playhead / cue, 0, 1)
    for pair: Vector2 in CALLS:
        var contour := PackedVector2Array()
        var played := PackedVector2Array()
        for j in 25:
            var t := float(j) / 24.0
            var phase := lerpf(pair.x, pair.y, t) / cue
            if not ready_to_echo and phase > fraction: break
            var height := sin(PI*t) * (9.0 + 3.0*sin(PI*5*t))
            var point := origin + span * (COUNT * phase) - Vector2(0, 13 + height)
            contour.append(point)
            if phase <= fraction: played.append(point)
        if contour.size() > 1:
            draw_polyline(contour, PAPER, 5.5, true)
            draw_polyline(contour, INK, 2.5, true)
        if played.size() > 1:
            draw_polyline(played, CORAL, 2.8, true)
    for i in COUNT:
        var p := _centre(i)
        var active := _playhead >= 0 and _playhead < cue and floori(fraction * COUNT) == i and i != 2
        var stamped := first == i or (resolved and i in starts)
        var radius := 8.0 + (2.5 if active else 0.0) + (3.0*_pulse/.24 if stamped else 0.0)
        draw_circle(p, radius+2.0, PAPER, true, -1, true)
        draw_circle(p, radius, CORAL if stamped or active else INK, true, -1, true)
        if stamped:
            draw_line(p + Vector2(0, -1), p + Vector2(7, -13), PAPER, 3.0, true)
            draw_circle(p, 3.0, PAPER, true, -1, true)
        if not _listen_only and not holes[i].disabled and (holes[i].has_focus() or holes[i].is_hovered()):
            draw_arc(p, 14, 0, TAU, 32, INK, 2.6, true)
    if not _listen_only and (_again.has_focus() or _again.is_hovered()):
        draw_arc(_point(.71, -.23), 27, -.6, 3.2, 36, INK, 2.5, true)
