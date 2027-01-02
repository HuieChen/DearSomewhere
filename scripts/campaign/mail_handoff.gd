extends Control
## A sheet is already saved when it leaves the hand. The next input can
## interrupt the gesture at any point, including on the first drawn frame.
const Mail = preload("res://scripts/campaign/authored_mail.gd")
const DURATION := .42
var _host: Control
var _landing: Control
var _start: Vector2
var _end: Vector2
var _age := 0.0
var _receipt := false
var _caption: Label
var _language: String
var _slide := false
var _counter: Control

func _attach(game: Control, destination: String, from: Vector2) -> bool:
    var bar := game.stage.get_node_or_null("AuthoredQuickbar") as Control
    if _counter: bar = _counter
    if bar == null: return false
    _landing = _caption if _counter else (bar.get_node_or_null(destination) as Control)
    if _landing == null or not _landing.visible: return false
    _host = game
    _language = game.preferences.values.language
    var previous := bar.get_node_or_null("ReturningPost")
    if previous != null:
        previous.cancel()
    name = "ReturningPost"
    mouse_filter = MOUSE_FILTER_IGNORE
    mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED
    focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED
    bar.add_child(self)
    # Pass under the actual satchel / docket. Never move either hit area.
    if not _counter: bar.move_child(self, 0)
    var local := bar.get_global_transform().affine_inverse()
    _start = local * from
    _end = local * _landing.get_global_rect().get_center()
    if not _receipt and not _counter: _end.y += 10
    position = _start
    return true

func tuck(game: Control, id: String, caption: Label, origin: Vector2, counter: Control, face: Control) -> void:
    _counter = counter
    _caption = caption
    if not _attach(game, "OpenBag", origin):
        queue_free()
        return
    if not game.preferences.values.get("reduced_motion", false):
        var role := Mail.sealed_for(id)
        # The opened letter owns the original print. Never decode a new
        # scan or disclose the writing underneath a sealed envelope for FX.
        if face != null:
            # Carry the exact sealed face, including its written label, off
            # the counter. The stationary button is never part of this prop.
            face.reparent(self, false)
            face.position = -face.size * .5
        elif role == "music_folded" or ResourceLoader.has_cached(Mail.stock_path(role)):
            var stock := Mail.envelope_size(role)
            Mail.place(self, role, Rect2(-stock*.5, stock), false, _language == "en")
        else:
            return
        _slide = true
        _pose(0.0)
    if _slide:
        caption.modulate.a = 0.0

func file(game: Control, sheet: Control) -> void:
    _receipt = true
    if game.preferences.values.get("reduced_motion", false) or not _attach(game, "OpenTasks", sheet.get_global_rect().get_center()):
        queue_free()
        return
    # Keep the actual signature. Leave the two buttons and their focus
    # behind in the closing modal, even for an immediate Esc before stamping.
    for child in sheet.get_children():
        if child is BaseButton:
            child.hide()
            child.reparent(sheet.get_parent(), false)
    sheet.reparent(self, false)
    sheet.name = "SignedCopy"
    sheet.position = -sheet.size * .5
    _slide = true
    _pose(0.0)

func _pose(t: float) -> void:
    var travel := smoothstep(.035, 1.0, t)
    var bend := sin(PI * travel)
    # Come up to the satchel from below its flap, without crossing the
    # recorder or camera. Keep the bend for a receipt and for counter mail.
    var arc := Vector2(34,-68) if _receipt or _counter else Vector2(-56,64)
    position = _start.lerp(_end, travel) + arc * bend
    rotation = -.15 * bend + .055 * travel
    var tucked := smoothstep(0.0, 1.0, t)
    scale = Vector2.ONE * lerpf(1.0, .16 if _receipt else .13, tucked)
    modulate.a = 1.0 - smoothstep(.68, .96, t)

func _process(delta: float) -> void:
    if not is_instance_valid(_landing) or _host.busy or _host.modal != _counter or _host.preferences.values.language != _language:
        cancel()
        return
    _age += delta
    if _slide:
        var t := minf(1.0, _age / DURATION)
        _pose(t)
        if is_instance_valid(_caption): _caption.modulate.a = smoothstep(.16, .63, t)
        if t >= 1.0:
            for child in get_children(): child.queue_free()
            _slide = false
    if not _slide and not is_instance_valid(_caption): queue_free()

func cancel() -> void:
    hide()
    if is_instance_valid(_caption):
        _caption.hide()
        _caption.queue_free()
    name = "SpentPost"
    queue_free()
