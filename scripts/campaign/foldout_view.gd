extends Control
## A pull on two cut strips exchanges them. Once their edges meet they lift
## together. When the last seam closes, the same pull tips the whole print.
signal joined
signal touched
const Strips := preload("res://scripts/campaign/foldout_strips.gd")
const Comb := preload("res://scripts/campaign/foldout_comb.gd")
const PAGE := Vector2(1152, 552)
const CUT := 6.0
var print_data: Strips
var pictures: Array = []
var comb := Comb.new()
var current := -1
var picked := -1
var hovering := -1
var down := -1
var start := Vector2.ZERO
var dragging := false
var shift := Vector2.ZERO
var _offsets := {}
var _movement := 0.0
var _sweep := -1.0
var _sweep_origin := 0.0
var _key_mode := false
var _heard := -1
var _lifts := {}

func _ready() -> void:
    name = "ScenicStrips"
    focus_mode = FOCUS_ALL
    mouse_filter = MOUSE_FILTER_STOP
    set_meta("owns_interaction_feedback", true)
    add_child(comb)
    mouse_exited.connect(func(): hovering = -1)
    focus_exited.connect(cancel)
    focus_entered.connect(func():
        if current < 0: current = 0
        _key_mode = true
        queue_redraw())

func load_print(data: Strips, photos: Array, audio) -> void:
    cancel()
    _offsets.clear()
    _lifts.clear()
    _movement = 0
    _sweep = -1
    current = roundi(data.light * (data.order.size()-1) / 3.0) if data.whole() else 0
    hovering = -1
    _key_mode = false
    print_data = data
    pictures = photos
    comb.sound = audio
    mouse_default_cursor_shape = CURSOR_HSIZE if data.whole() else CURSOR_POINTING_HAND
    queue_redraw()

func cancel() -> void:
    down = -1
    picked = -1
    dragging = false
    shift = Vector2.ZERO
    _heard = -1
    _key_mode = false
    if print_data: mouse_default_cursor_shape = CURSOR_HSIZE if print_data.whole() else CURSOR_POINTING_HAND
    queue_redraw()

func _notification(what: int) -> void:
    if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
        hovering = -1
        cancel()

func _slot(x: float) -> int:
    return clampi(floori(x / size.x * print_data.order.size()), 0, print_data.order.size()-1)

func _sound(slot: int) -> void:
    comb.pluck(Strips.PRINTS[print_data.token][5][print_data.order[slot]])

func _tip(x: float) -> void:
    _sweep = -1
    print_data.light = 3.0 * clampf(x / size.x, 0.0, 1.0)
    var slot := _slot(x)
    current = roundi(print_data.light * (print_data.order.size()-1) / 3.0)
    if _heard != slot:
        _heard = slot
        _sound(slot)
    touched.emit()
    queue_redraw()

func _exchange(a: int, b: int) -> void:
    var old := print_data.order.duplicate()
    var before := print_data.groups()
    picked = -1
    if not print_data.exchange(a, b):
        queue_redraw()
        return
    var span := size.x / old.size()
    _offsets.clear()
    for slot in old.size():
        var strip: int = old[slot]
        var delta_x := (slot - print_data.order.find(strip)) * span
        var held: bool = strip in before[a]
        _offsets[strip] = Vector2(delta_x, 0) + (shift if held else Vector2.ZERO)
    _movement = 1.0
    _lifts.clear()
    comb.sound.play("letter_slide", -6)
    if print_data.whole():
        _sweep = 0.0
        _sweep_origin = print_data.light
        _heard = -1
        mouse_default_cursor_shape = CURSOR_HSIZE
        joined.emit()
    elif print_data.groups().size() < before.size():
        for i in range(1, old.size()):
            var piece: int = print_data.order[i]
            if piece == print_data.order[i-1]+1 and old.find(piece-1)+1 != old.find(piece):
                _sound(i)
                break
    touched.emit()
    queue_redraw()

func _choose(slot: int) -> void:
    var group := print_data.group_at(slot)
    if picked == -1:
        picked = group
        _sound(slot)
    else:
        _exchange(picked, group)
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    if pictures.is_empty(): return
    if event is InputEventKey:
        if event.pressed and event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_HOME, KEY_END]:
            accept_event()
            if down != -1: return
            _key_mode = true
            var n := print_data.order.size()
            match event.keycode:
                KEY_LEFT, KEY_RIGHT, KEY_HOME, KEY_END:
                    var direction := -1 if event.keycode == KEY_LEFT else 1
                    if print_data.whole():
                        var position_in_score := print_data.light * (n-1) / 3.0
                        current = floori(position_in_score+.0001)+1 if direction > 0 else ceili(position_in_score-.0001)-1
                    else:
                        var group := print_data.group_at(current)
                        while print_data.group_at(current) == group: current += direction
                    current = clampi(current, 0, n-1)
                    if event.keycode == KEY_HOME: current = 0
                    if event.keycode == KEY_END: current = n-1
                    if print_data.whole(): _tip(current * size.x / (n-1))
                _:
                    if not event.echo:
                        if print_data.whole(): _sound(current)
                        else: _choose(current)
            queue_redraw()
        return
    if event is InputEventMouseMotion:
        if _key_mode: queue_redraw()
        _key_mode = false
        hovering = _slot(event.position.x) if Rect2(Vector2.ZERO, size).has_point(event.position) else -1
        if down < 0: return
        if print_data.whole():
            _tip(event.position.x)
        else:
            var distance: Vector2 = event.position - start
            if distance.length() > 8: dragging = true
            if dragging:
                var run: Array = print_data.groups()[down]
                var left := print_data.order.find(run.front()) * size.x / print_data.order.size()
                var width := run.size() * size.x / print_data.order.size()
                shift = Vector2(clampf(distance.x, -left-22, size.x-left-width+22), clampf(distance.y*.24, -32, 16)-13)
                mouse_default_cursor_shape = CURSOR_DRAG
                queue_redraw()
        accept_event()
    if not event is InputEventMouseButton: return
    if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
        cancel()
        accept_event()
        return
    if event.button_index != MOUSE_BUTTON_LEFT: return
    accept_event()
    if event.canceled:
        cancel()
        return
    var slot := _slot(event.position.x)
    if event.pressed:
        grab_focus()
        _key_mode = false
        current = slot
        down = print_data.group_at(slot)
        start = event.position
        _heard = -1
        if print_data.whole(): _tip(event.position.x)
        queue_redraw()
        return
    if down < 0: return
    if print_data.whole():
        _tip(event.position.x)
    elif not Rect2(Vector2.ZERO, size).grow(8).has_point(event.position):
        picked = -1
    elif print_data.group_at(slot) == down:
        if start.distance_to(event.position) <= 20: _choose(slot)
    elif dragging or start.distance_to(event.position) > 8:
        _exchange(down, print_data.group_at(slot))
    else:
        _choose(slot)
    down = -1
    dragging = false
    shift = Vector2.ZERO
    mouse_default_cursor_shape = CURSOR_HSIZE if print_data.whole() else CURSOR_POINTING_HAND
    queue_redraw()

func _process(dt: float) -> void:
    if not visible or pictures.is_empty(): return
    if _movement > 0.0:
        _movement = maxf(0, _movement - dt / .19)
        queue_redraw()
    if _sweep >= 0:
        _sweep += dt
        if _sweep > .2:
            # Siri's pop-up monster stops for breath. After the four notes
            # from day one, leave a little air before the answering phrase.
            var elapsed := _sweep-.2
            if print_data.token == "music_home:2":
                elapsed -= clampf(elapsed-.792, 0, .18)
            var travel := minf(1.0, elapsed / 1.65)
            print_data.light = lerpf(_sweep_origin, 3.0, smoothstep(0, 1, travel))
            current = roundi(print_data.light * (print_data.order.size()-1) / 3.0)
            var i := _slot(travel*size.x)
            if i != _heard:
                _heard = i
                _sound(i)
            if travel >= 1.0:
                _sweep = -1
                touched.emit()
            queue_redraw()
    if print_data.whole(): return
    for group in print_data.groups().size():
        var aim := 0.0
        if group == print_data.group_at(current if _key_mode else hovering): aim = 5.0
        if group == picked or group == down: aim = 14.0
        if dragging and group == down: aim = 0
        var old: float = _lifts.get(group, 0.0)
        if aim != old:
            _lifts[group] = move_toward(old, aim, 126*dt)
            queue_redraw()

static func light_at(amount: float, index: int, count: int, strength := 1.0) -> float:
    var fraction := (index+.5) / count
    var bend := .84 * sin(PI * amount / 3.0)
    return clampf(amount + bend*strength*(.5 - fraction), 0.0, 3.0)

static func paint(surface: CanvasItem, photos: Array, leaf: Rect2, src: Rect2, amount: float) -> void:
    var phase := mini(2, int(amount))
    surface.draw_texture_rect_region(photos[phase], leaf, src)
    if amount > phase:
        surface.draw_texture_rect_region(photos[phase+1], leaf, src, Color(1,1,1,amount-phase))

func _draw() -> void:
    if pictures.is_empty(): return
    var complete := print_data.whole()
    var span := size.x / print_data.order.size()
    var top := down if down >= 0 else picked
    var runs := print_data.groups()
    var z := range(runs.size())
    if top >= 0 and top < runs.size():
        z.erase(top)
        z.append(top)
    for group: int in z:
        var run: Array = runs[group]
        var first := print_data.order.find(run.front())
        var lift: float = _lifts.get(group, 0.0)
        var offset := Vector2(0, -lift)
        if dragging and down == group: offset = shift
        for part in run.size():
            var index: int = run[part]
            var x := (first+part)*span
            var at := Vector2(x, 0) + offset
            if _movement > 0: at += _offsets[index] * pow(_movement, 3)
            var leaf := Rect2(at, Vector2(span+.15, size.y))
            if not complete:
                if part == 0:
                    leaf.position.x += CUT
                    leaf.size.x -= CUT
                if part == run.size()-1: leaf.size.x -= CUT
                var depth := 4.0 + lift*.35 + (9 if dragging and down == group else 0)
                draw_rect(Rect2(leaf.position + Vector2(2, depth), leaf.size), Color(.20,.11,.06,.2))
            var src := Rect2(index*span, 0, span, PAGE.y)
            var amount := print_data.light
            if complete:
                # Light travels across the folds in order, in both directions.
                var strength := 1.0
                if _sweep >= 0 and _sweep_origin > 0.0:
                    strength = smoothstep(0.0, .7, _sweep)
                amount = light_at(amount, index, print_data.order.size(), strength)
            paint(self, pictures, leaf, src, amount)
            if not complete:
                draw_rect(leaf, Color(.23,.09,.04,.06 if part%2 else .015))
            if part > 0:
                draw_line(leaf.position, leaf.position+Vector2(0,size.y), Color(.22,.11,.04,.07 if complete else .16), 2)
                draw_line(leaf.position+Vector2(2,0), leaf.position+Vector2(2,size.y), Color(1,.96,.8,.14), 1)
        if _key_mode and has_focus() and print_data.group_at(current) == group:
            var focus := Rect2(first*span,0,span*run.size(),size.y)
            if complete: focus = Rect2(current*span, 0, span, size.y)
            focus.position += offset
            draw_line(focus.position + Vector2(10,focus.size.y+7), focus.end + Vector2(-10,7), Color("875e3f"), 3)
