extends Control
## A keepsake tucked under a signed receipt. The same slips can be lifted
## out of Field notes. No private letter, answer, or unheard visit is read.
const UI := preload("res://scripts/ui/paper_ui.gd")
const View := preload("res://scripts/campaign/foldout_view.gd")
const Strips := preload("res://scripts/campaign/foldout_strips.gd")
const Print := preload("res://scripts/campaign/foldout_print.gd")
const Writing := preload("res://scripts/rebuild/character_handwriting.gd")
const KEY := "scenic_foldouts"

class Miniature extends Control:
    var photos: Array = []
    var item: Strips

    func _draw() -> void:
        if photos.is_empty(): return
        # The player can keep the few seconds between two colours, too.
        var n := item.order.size()
        for i in n:
            var left := roundf(size.x*i/n)
            var right := roundf(size.x*(i+1)/n)
            var box := Rect2(left, 0, right-left, size.y)
            var src := Rect2(View.PAGE.x*i/n, 0, View.PAGE.x/n, View.PAGE.y)
            View.paint(self, photos, box, src, View.light_at(item.light, i, n))

class Pocket extends Button:
    var host: Control
    var keys: Array
    var preview: Miniature
    var paper: Control
    var home: Vector2
    var lift := 0.0
    var holding := false
    var start: Vector2
    var pull := Vector2.ZERO
    var under := 0.0
    var signed_at := 0.0

    func display(photos: Array) -> void:
        if photos.is_empty(): return
        var saved: Variant = host.campaign.journey.state.get(KEY)
        preview.item = Strips.new(keys.back(), saved.get(keys.back()) if saved is Dictionary else null)
        preview.photos = photos
        preview.queue_redraw()
        get_node("FoldoutPocketCaption").position.y = 82

    func _release() -> void:
        holding = false
        mouse_default_cursor_shape = CURSOR_POINTING_HAND

    func _notification(what: int) -> void:
        if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]: _release()

    func _gui_input(event: InputEvent) -> void:
        if holding and (event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed)):
            _release()
            accept_event()
        elif event is InputEventMouseMotion and holding:
            var travel: Vector2 = event.global_position - start
            pull = Vector2(clampf(travel.x, -74, 0), clampf(travel.y*.32, -21, 21))
            mouse_default_cursor_shape = CURSOR_DRAG
            accept_event()
        elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
            accept_event()
            if event.canceled:
                _release()
                return
            if event.pressed:
                grab_focus()
                holding = true
                start = event.global_position
            elif holding:
                var delta: Vector2 = event.global_position - start
                var extracted := delta.x < -38 and absf(delta.y) < -delta.x
                var tap := Rect2(Vector2.ZERO, size).grow(6).has_point(event.position) and delta.x < 38 and absf(delta.y) < 42
                _release()
                if (tap or extracted) and get_viewport_rect().has_point(event.global_position):
                    pull = Vector2.ZERO
                    position = home
                    pressed.emit()

    func _process(dt: float) -> void:
        # A little of the print slips out when the stamp comes down. Once,
        # only on a fresh receipt. Nothing keeps waving in the notebook.
        if under > 0.0 and not holding:
            signed_at += dt
            under = 20.0 * (1.0 - smoothstep(.175, .37, signed_at))
        var wanted := 1.0 if is_hovered() or has_focus() else 0.0
        if not holding: pull = pull.move_toward(Vector2.ZERO, 600*dt)
        lift = move_toward(lift, wanted, dt*7.0)
        position = home + pull + Vector2(under - 9.0 * smoothstep(0, 1, lift), 0)
        rotation = -.075 + pull.x * .00065

static func _print(host: Control, key: String, ready_callback: Callable) -> void:
    var id := "FoldoutPrint_" + key.get_slice(":", 0)
    var developing := host.get_node_or_null(id) as Print
    if developing and not developing.is_queued_for_deletion():
        developing.developed.connect(ready_callback, CONNECT_ONE_SHOT)
        return
    var loader := Print.new()
    loader.name = id
    host.add_child(loader)
    loader.developed.connect(ready_callback, CONNECT_ONE_SHOT)
    loader.begin(key, Strips.PRINTS[key])

static func tuck(host: Control, paper: Control, keys: Array, fresh := false) -> void:
    if keys.is_empty() or not Strips.PRINTS.has(keys.back()): return
    var tab := Pocket.new()
    tab.name = "FoldoutPocket"
    tab.host = host
    tab.keys = keys.duplicate()
    tab.paper = paper
    tab.home = Vector2(-160, 128 if keys.size() > 1 or paper.size.y > 400 else 105)
    if fresh: tab.under = 20.0
    UI.place(tab, paper, Rect2(tab.home + Vector2(tab.under, 0), Vector2(188, 128)))
    paper.move_child(tab, 0)
    tab.flat = false
    tab.button_mask = 0 # Handle the pull and tap once. Keep native ui_accept.
    tab.focus_exited.connect(tab._release)
    tab.rotation = -.075
    tab.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    tab.set_meta("owns_interaction_feedback", true)
    var words: String = host._tr("风景折页", "Foldout")
    tab.accessibility_name = words
    for tag in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
        tab.add_theme_stylebox_override(tag, UI.label_stock(Color("fff6dd") if tag == "normal" else Color.WHITE, Vector2.ZERO))
    tab.preview = Miniature.new()
    tab.preview.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(tab.preview, tab, Rect2(14, 13, 140, 67))
    var title := UI.label(tab, words, Rect2(10, 46, 145, 36), 23)
    title.name = "FoldoutPocketCaption"
    UI.contain_caption(title)
    title.size = Vector2(145, 36)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _print(host, keys.back(), tab.display)
    tab.pressed.connect(func():
        if not paper.is_visible_in_tree() or not is_instance_valid(host.modal): return
        var album = load("res://scripts/campaign/receipt_foldout.gd").new()
        album.open(tab))

var tab: Pocket
var paper: Control
var page: View
var heading: Label
var hint: Label
var again: Button
var status: Label
var current := -1
var active_key := ""
var progress := {}
var changed := false
var _prior: Variant
var _page_changed := false
var _replaying := false
var _pending_key := ""
var _editions := {}
var _leaving := false
var _entrance: Tween
var _host: Control
var _error := false

func open(origin: Pocket) -> void:
    tab = origin
    _host = tab.host
    name = "ReceiptFoldout"
    set_meta("owns_interaction_feedback", true)
    UI.place(self, _host.modal, Rect2(0, 0, 1600, 900))
    mouse_filter = MOUSE_FILTER_STOP
    _prior = _host.campaign.journey.state.get(KEY)
    if _prior is Dictionary: progress = _prior.duplicate(true)
    tab.paper.hide()
    paper = UI.stationery(self, Rect2(164, 82, 1272, 736))
    paper.pivot_offset = Vector2(75, paper.size.y * .5)
    paper.name = "PrintedFoldout"
    page = View.new()
    UI.place(page, paper, Rect2(60, 65, 1152, 552))
    page.touched.connect(_edited)
    page.joined.connect(_caption)
    var back := UI.tool_close(paper, Vector2(1211, -6), _close)
    back.name = "FoldoutReturn"
    back.accessibility_name = _host._tr("收起折页", "Put away")
    heading = UI.label(paper, "", Rect2(68, 639, 425, 58), 31)
    heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    heading.add_theme_font_override("font", Writing.font_for("Anne", _host.preferences.values.language == "en"))
    hint = UI.label(paper, "", Rect2(477, 639, 318, 58), 23, Color("805c47"))
    hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    again = UI.ink_action(paper, _host._tr("重新拼", "Shuffle"), Rect2(833, 639, 156, 58), _shuffle)
    again.name = "FoldoutShuffle"
    status = UI.label(paper, "", Rect2(130, 284, 1012, 108), 27)
    status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    if tab.keys.size() > 1:
        for direction in [-1, 1]:
            var previous: bool = direction == -1
            var arrow := UI.ink_action(paper, "◀" if previous else "▶", Rect2(1036 if previous else 1136, 637, 76, 62), _turn.bind(direction))
            arrow.name = "FoldoutPrevious" if previous else "FoldoutNext"
            arrow.accessibility_name = _host._tr("上一张","Previous") if previous else _host._tr("下一张","Next")
    _host.sound.play("flip", -3)
    _show(tab.keys.size()-1)
    paper.scale = Vector2(.78,.93)
    paper.modulate.a = .25
    _entrance = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    _entrance.tween_property(paper, "scale", Vector2.ONE, .23)
    _entrance.tween_property(paper, "modulate:a", 1.0, .15)

func _show(index: int) -> void:
    _error = false
    current = index
    # While one roll is developing, keep only the last requested page.
    # A fast flick through five tabs must not decode five panoramas at once.
    if not _pending_key.is_empty(): return
    _pending_key = tab.keys[index]
    again.hide()
    if active_key.is_empty():
        page.hide()
        hint.hide()
        status.text = Strips.PRINTS[_pending_key][3 if _host.preferences.values.language == "en" else 2]
        status.show()
    else:
        page.mouse_filter = MOUSE_FILTER_IGNORE
        page.focus_mode = FOCUS_NONE
        page.modulate.a = .7
    paper.get_node("FoldoutReturn").grab_focus()
    _print(_host, _pending_key, _show_print.bind(_pending_key))

func _show_print(photos: Array, key: String) -> void:
    if _leaving or _pending_key != key: return
    _pending_key = ""
    if tab.keys[current] != key:
        _show(current)
        return
    _page_changed = false
    _replaying = false
    active_key = key
    var plate: Array = Strips.PRINTS[key]
    var en: bool = _host.preferences.values.language == "en"
    var recorded: Dictionary = _host.campaign.journey.delivery_record(key)
    var signer := str(recorded.get("recipient_en" if en else "recipient",""))
    if key == "music_home:2": signer = "Siri"
    heading.text = "%s   ·   %s" % [plate[3 if en else 2], signer]
    if photos.is_empty():
        page.hide()
        hint.hide()
        status.show()
        status.text = _host._tr("折页没能展开。收起后再试一次吧。", "Couldn't open this print. Put it away and try again.")
        return
    status.hide()
    page.load_print(Strips.new(key, progress.get(key)), photos, _host.sound)
    page.mouse_filter = MOUSE_FILTER_STOP
    page.focus_mode = FOCUS_ALL
    page.modulate.a = 1.0
    page.show()
    page.grab_focus()
    page._key_mode = false
    _caption()

func _caption() -> void:
    var solved := page.print_data.whole()
    if solved: _replaying = false
    again.visible = solved or _replaying
    again.text = _host._tr("还原", "Restore") if _replaying else _host._tr("重新拼", "Shuffle")
    hint.show()
    hint.text = _host._tr("左右轻拨", "Slide to change the light") if solved else _host._tr("对调两片", "Switch two pieces")
    page.accessibility_name = heading.text + " " + hint.text

func _edited() -> void:
    if _leaving or not _pending_key.is_empty(): return
    if _error:
        _error = false
        _caption()
    if _replaying: return
    changed = true
    _page_changed = true
    _remember()

func _remember() -> void:
    if not page.visible or not _page_changed or _replaying: return
    # Stage committed moves in the same in-memory journey that the normal
    # window close saves. No disk writes while moving a strip or sliding.
    progress[active_key] = page.print_data.snapshot()
    _host.campaign.journey.state[KEY] = progress

func _turn(step: int) -> void:
    if _leaving: return
    _remember()
    _host.sound.play("sheet_turn", -5)
    _show(posmod(current + step, tab.keys.size()))

func _shuffle() -> void:
    if _leaving or not page.visible or not _pending_key.is_empty(): return
    _error = false
    if _replaying:
        _replaying = false
        page.load_print(Strips.new(active_key, progress[active_key]), page.pictures, _host.sound)
    elif page.print_data.whole():
        # A replay is a working copy until it is solved. A stray shuffle
        # or Escape must never cost the player the hour they kept.
        progress[active_key] = page.print_data.snapshot()
        _replaying = true
        page.print_data.edition = _editions.get(active_key, page.print_data.edition)
        page.print_data.recut()
        _editions[active_key] = page.print_data.edition
        page.load_print(page.print_data, page.pictures, _host.sound)
    else: return
    page.grab_focus()
    _host.sound.play("flip", -5)
    _caption()

func _input(event: InputEvent) -> void:
    if _leaving:
        get_viewport().set_input_as_handled()
        return
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        if page.visible and (page.down >= 0 or page.picked >= 0):
            page.cancel()
        else: _close()

func _close() -> void:
    if _leaving: return
    _remember()
    if changed:
        var journey = _host.campaign.journey
        if not journey.save():
            if not _error:
                _error = true
                hint.show()
                hint.text = _host._tr("没存下，再关一次放弃", "Not saved. Close to discard.")
                return
            if _prior == null: journey.state.erase(KEY)
            else: journey.state[KEY] = _prior
        elif active_key == tab.keys.back() and page.visible:
            tab.display(page.pictures)
    _leaving = true
    _host.sound.play("paper", -4)
    if _entrance: _entrance.kill()
    var finish := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    finish.tween_property(paper, "scale", Vector2(.93, .96), .12)
    finish.tween_property(paper, "modulate:a", 0.0, .12)
    finish.chain().tween_callback(func():
        tab.paper.show()
        tab.grab_focus()
        queue_free())
