extends Control
## The two empty cells belong at the left of the hand-drawn starting position.
const UI := preload("res://scripts/ui/paper_ui.gd")
const ATLAS := preload("res://assets/food_stash/stash_objects.png")
const ORIGIN := Vector2(568,135)
const CELL := 116.0
const START := [5,0,1,2,3,11,13,14,16,17,18]
const SIZES := [Vector2i(2,2),Vector2i(1,2),Vector2i.ONE,Vector2i.ONE,Vector2i(1,2),
    Vector2i(1,2),Vector2i.ONE,Vector2i.ONE,Vector2i.ONE,Vector2i.ONE,Vector2i(2,1)]
const SPRITES := [0,2,1,1,3,4,1,1,1,1,5]
const REGIONS := [Rect2(19,6,217,244), Rect2(262,8,244,239), Rect2(570,6,140,244),
    Rect2(88,262,80,244), Rect2(358,262,51,244), Rect2(518,339,244,89)]
const EVENT := "food_application"
const TOKEN := "food_application:2"
var campaign
var positions: Array = START.duplicate()
var pieces: Array[Button] = []
var held := -1
var press_position := Vector2.ZERO
var finished := false
var writing := false
var close_pending := false
var queued:Dictionary = {}
var committed_positions:Array
var committed_history:Array
var selected := -1
var landing:Dictionary = {}
var history:Array = []
var suggest:Button
var suggested_step:=Vector2i.ZERO
var guide:=SlideGuide.new()
var undo:Button
var reset:Button
var note:Control
var hint:Label
var goal:Label
var goal_text:String
var motion:Tween
var moving_art:TextureRect
var art_rest:Vector2
var pending_target := Vector2i.ZERO
const HISTORY_LIMIT := 64
const TRAY := Rect2(ORIGIN,Vector2(4,5)*CELL)
const GAP := Rect2(ORIGIN.x+CELL,ORIGIN.y+5*CELL,2*CELL,31)
const ARROWS := {KEY_LEFT:Vector2i.LEFT,KEY_RIGHT:Vector2i.RIGHT,KEY_UP:Vector2i.UP,KEY_DOWN:Vector2i.DOWN}

static func sprite(kind:int) -> AtlasTexture:
    var texture := AtlasTexture.new()
    texture.atlas = ATLAS
    texture.region = REGIONS[kind]
    texture.filter_clip = true
    return texture

static func cell_at(index:int) -> Vector2i:
    return Vector2i(index % 4, floori(index / 4.0))

static func legal(layout:Array, piece:int, cell:Vector2i) -> bool:
    var area := Rect2i(cell, SIZES[piece])
    if not Rect2i(0,0,4,5).encloses(area):return false
    for i in layout.size():
        if i != piece and area.intersects(Rect2i(cell_at(int(layout[i])), SIZES[i])):return false
    return true

static func valid_layout(value:Variant) -> bool:
    if not value is Array or value.size() != START.size():return false
    for item in value:
        if typeof(item) not in [TYPE_INT,TYPE_FLOAT] or item != int(item) or item < 0 or item > 19:return false
    for i in value.size():
        if not legal(value,i,cell_at(int(value[i]))):return false
    return true

func configure(owner_campaign) -> void:
    campaign = owner_campaign
    var work:Dictionary = campaign.journey.work(EVENT)
    var previous:Variant = work.get("stash_layout",[])
    if valid_layout(previous):
        for index in positions.size():
            positions[index] = int(previous[index])
        var saved:Variant = work.get("stash_undo",[])
        if saved is Array:
            # A malformed entry ends the chain. Never discard a good current board.
            for i in range(saved.size()-1,maxi(-1,saved.size()-HISTORY_LIMIT-1),-1):
                if not valid_layout(saved[i]):break
                history.push_front(saved[i].map(func(cell):return int(cell)))
    committed_positions = positions
    committed_history = history
    var host = campaign.host
    var english:bool = host.preferences.values.language == "en"
    # Set the final width and face before shaping the title. An auto-wrapped
    # zero-width label otherwise retains its tall minimum size on small windows.
    var title := UI.paper_heading(self,host._tr("树下的面包边","The hidden bread bag"),Rect2(620,66,360,56),30)
    title.name = "StashTitle"
    title.autowrap_mode = TextServer.AUTOWRAP_OFF
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    note = UI.paper_leaf(self,Rect2(478,770,644,96))
    note.name = "StashNote"
    goal_text = host._tr("从下方的缺口取出面包袋","Slide the bread bag out through the bottom")
    goal = UI.paper_heading(note,goal_text,Rect2(18,8,608,42),24)
    goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint = UI.label(note,"",Rect2(15,49,614,34),20,UI.ACTION_INK)
    hint.name = "StashHint"
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    var names := ["Bread bag","Grey stone","Empty fry carton","Empty fry carton","Purple stone","Driftwood","Empty fry carton","Empty fry carton","Empty fry carton","Empty fry carton","Cut log"] if english else ["面包袋","青石","空薯条盒","空薯条盒","紫石","漂流木","空薯条盒","空薯条盒","空薯条盒","空薯条盒","短原木"]
    for i in START.size():
        var b := Button.new()
        b.name = "StashPiece%d" % i
        b.flat = true
        var focus := StyleBoxFlat.new()
        focus.draw_center = false
        focus.set_border_width_all(2)
        focus.border_color = Color("897257")
        focus.set_corner_radius_all(8)
        b.add_theme_stylebox_override("focus",focus)
        for style in ["normal","hover","pressed","hover_pressed"]:
            b.add_theme_stylebox_override(style,StyleBoxEmpty.new())
        b.mouse_default_cursor_shape = Control.CURSOR_DRAG
        UI.place(b,self,Rect2(_position(i),Vector2(SIZES[i]) * CELL))
        var art := TextureRect.new()
        art.name = "ObjectArt"
        art.texture = sprite(SPRITES[i])
        art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        art.stretch_mode = TextureRect.STRETCH_SCALE
        art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var margin := Vector2(9,8)
        if i == 5:margin.x = 20
        UI.place(art,b,Rect2(margin,b.size-margin*2))
        if i in [3,7,9]:art.flip_h = true
        b.accessibility_name = names[i]
        b.gui_input.connect(_piece_input.bind(i))
        b.focus_entered.connect(_focus_piece.bind(i))
        b.focus_exited.connect(_deselect)
        pieces.append(b)
    suggest = UI.paper_action(self,host._tr("提示一步","One hint"),Rect2(1088,500,160,56),_request_step)
    suggest.name = "StashOneHint"
    set_process(false)
    undo = UI.paper_action(self,host._tr("退一步","Undo"),Rect2(1088,577,160,56),_undo)
    undo.name = "StashUndo"
    undo.accessibility_name = host._tr("撤销上一步","Undo last move")
    reset = UI.paper_action(self,host._tr("重新摆放","Start over"),Rect2(1088,654,160,56),_reset)
    reset.name = "StashReset"
    for action:Button in [suggest,undo,reset]:
        action.add_theme_stylebox_override("disabled",UI.label_stock(Color("e2d6c5df"),UI.ACTION_INSET))
        action.add_theme_color_override("font_disabled_color",Color("736957"))
    var close := UI.paper_close(self,Rect2(995,65,54,53),_leave)
    close.name = "StashClose"
    close.accessibility_name = host._tr("离开藏食处","Leave the hiding place")
    pieces[0].grab_focus(true)
    _refresh()

func _request_step()->void:
    if finished or close_pending or held>=0 or is_processing():return
    _deselect()
    _settle_art()
    guide.begin(positions)
    hint.text=campaign.host._tr("让我想想……","Let me think…")
    set_process(true)

func _process(_delta:float)->void:
    if close_pending or finished or held>=0:
        set_process(false)
        return
    if not guide.advance():return
    set_process(false)
    var step:=guide.next()
    var index:=positions.find(step.x)
    if index<0:
        hint.text=campaign.host._tr("试试退一步，给袋子腾个空。","Try undoing a move to make room for the bag.")
        return
    var dir:=cell_at(step.y)-cell_at(step.x)
    pieces[index].grab_focus(true)
    _select(index)
    if dir not in landing.values():return
    suggested_step=dir
    var direction:int=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN].find(dir)
    hint.text=campaign.host._tr("试试把%s往%s挪一格。","Try sliding the %s one space %s.") % [
        pieces[index].accessibility_name.to_lower(),campaign.host._tr(["左","右","上","下"][direction],["left","right","up","down"][direction])]
    if GAP in landing and index==0:hint.text=campaign.host._tr("把面包袋往下滑出缺口。","Slide the bag out through the gap.")
    queue_redraw()

func _position(index:int) -> Vector2:
    return ORIGIN + Vector2(cell_at(int(positions[index]))) * CELL

func _draw() -> void:
    # A shallow wooden produce tray with its two middle front slats missing.
    var outer := PackedVector2Array([Vector2(538,70),Vector2(1057,64),Vector2(1063,721),Vector2(1043,744),Vector2(551,748),Vector2(535,723)])
    draw_colored_polygon(outer,Color("927356"))
    draw_colored_polygon(PackedVector2Array([Vector2(540,62),Vector2(1055,57),Vector2(1056,721),Vector2(541,726)]),Color("d4ab7a"))
    draw_rect(Rect2(ORIGIN-Vector2(3,4),Vector2(4,5)*CELL+Vector2(6,7)),Color("94785c"))
    draw_rect(Rect2(ORIGIN,Vector2(4,5)*CELL),Color("e9cfa1"))
    for row in range(1,5):
        var y := ORIGIN.y + row*CELL
        draw_line(Vector2(569,y+1),Vector2(1031,y-1),Color("d9bb8e"),2,true)
    draw_rect(GAP,Color("e5c697") if not landing.has(GAP) else Color("f7dda6"))
    draw_colored_polygon(PackedVector2Array([Vector2(785,730),Vector2(815,730),Vector2(800,741)]),Color("a77952"))

    if selected < 0:return
    var chosen := Rect2(_position(selected),pieces[selected].size).grow(-3)
    if suggested_step!=Vector2i.ZERO:
        var mark:=StyleBoxFlat.new()
        mark.bg_color=Color("fff2b894")
        mark.border_color=Color("a34c32")
        mark.set_border_width_all(3)
        mark.set_corner_radius_all(18)
        draw_style_box(mark,chosen)
    elif held < 0:draw_rect(chosen,Color("6d513625"),true)
    for rect:Rect2 in landing:
        if landing[rect] == suggested_step:
            var mid:=rect.get_center()
            var along:=Vector2(suggested_step)
            var side:=along.orthogonal()
            draw_circle(mid,20,Color("fff0bb"),true,-1,true)
            draw_arc(mid,19,0,TAU,36,Color("a34c32"),3,true)
            draw_line(mid-along*10,mid+along*9,UI.ACTION_INK,3.5,true)
            draw_polyline(PackedVector2Array([mid+side*8,mid+along*9,mid-side*8]),UI.ACTION_INK,3.5,true)
            continue
        if rect == GAP:continue
        draw_circle(rect.get_center(),12,Color("fff1c9"),true,-1,true)
        draw_circle(rect.get_center(),8,UI.ACTION_INK,true,-1,true)

func _refresh() -> void:
    suggest.disabled = finished
    undo.disabled = history.is_empty() or finished
    reset.disabled = positions == START or finished
    for action:Button in [suggest,undo,reset]:
        action.mouse_default_cursor_shape = CURSOR_ARROW if action.disabled else CURSOR_POINTING_HAND
    _deselect()

func _deselect() -> void:
    set_process(false)
    suggested_step = Vector2i.ZERO
    selected = -1
    pending_target = Vector2i.ZERO
    mouse_default_cursor_shape = CURSOR_ARROW
    landing.clear()
    hint.text = campaign.host._tr("拖动物件，或选中后点圆点移动。","Drag an object or select it and tap a dot.") if positions==START and not finished else ""
    queue_redraw()

func _focus_piece(index:int) -> void:
    if held < 0 and not finished:
        _select(index,true)

func _select(index:int,keyboard:=false) -> void:
    _deselect()
    selected = index
    var size_cells:Vector2i = SIZES[index]
    var start := cell_at(int(positions[index]))
    # A large object can move into a strip along one edge. Both halves of
    # that strip must respond, even though part of the object stays in place.
    for dir:Vector2i in ARROWS.values():
        for n in range(1,_travel(index,dir,5)+1):
            var offset := dir*n
            var dest := start+offset
            if index == 0 and dest == Vector2i(1,4):
                landing[GAP] = offset
                continue
            var edge := dest+Vector2i(maxi(dir.x,0)*(size_cells.x-1),maxi(dir.y,0)*(size_cells.y-1))
            var span := Vector2i(1,size_cells.y) if dir.x else Vector2i(size_cells.x,1)
            landing[Rect2(ORIGIN+Vector2(edge)*CELL,Vector2(span)*CELL)] = offset
    if landing.is_empty():
        hint.text = campaign.host._tr("这里挪不动，先给它腾点地方。","No room yet. Move another object first.")
    elif keyboard:
        hint.text = campaign.host._tr("Tab 换物件 · 方向键移动 · Ctrl+Z 撤销","Tab to choose · Arrows to slide · Ctrl+Z to undo")
    elif landing.has(GAP):
        hint.text = campaign.host._tr("往下滑，或点一下缺口。","Slide down or tap the gap.")
    else:
        hint.text = campaign.host._tr("可以挪到圆点处。","Click a dot to move.")

func _target_at(point:Vector2) -> Vector2i:
    for rect:Rect2 in landing:
        if rect.has_point(point):return landing[rect]
    return Vector2i.ZERO

# Buttons sit on the committed cells. The tray also receives presses on
# the part of an easing sprite still crossing a now-empty cell.
func _sliding_at(point:Vector2) -> int:
    if not motion or not motion.is_valid() or not motion.is_running() or not TRAY.has_point(point):return -1
    var piece := moving_art.get_parent() as Button
    if not moving_art.get_rect().has_point(point-piece.position):return -1
    return pieces.find(piece)

func _grip(index:int,point:Vector2) -> void:
    if _sliding_at(point)!=index:_settle_art()
    held = index
    press_position = point
    pieces[index].grab_focus(true)
    _select(index)

func _gui_input(event:InputEvent) -> void:
    if finished or close_pending:return
    if event is InputEventMouseMotion:
        if held >= 0:_drag_piece(held,event.position,false)
        elif _target_at(event.position)!=Vector2i.ZERO:mouse_default_cursor_shape = CURSOR_POINTING_HAND
        else:mouse_default_cursor_shape = CURSOR_DRAG if _sliding_at(event.position)>=0 else CURSOR_ARROW
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        accept_event()
        var offset := _target_at(event.position)
        if event.canceled:_cancel_grip()
        elif event.pressed:
            var sliding := _sliding_at(event.position)
            if sliding>=0 and (offset==Vector2i.ZERO or selected==sliding):
                _grip(sliding,event.position)
            pending_target = offset
        elif held >= 0:
            _drag_piece(held,event.position,true)
        elif pending_target == offset and offset != Vector2i.ZERO:
            _move(selected,offset.sign(),absi(offset.x)+absi(offset.y))
        else:_deselect()

func _leave() -> void:
    if finished or close_pending:return
    # Esc and the corner cross share one fence, including the paper's
    # fade-out. A second input must not start a job on a departing tray.
    close_pending = true
    if writing:
        _cancel_grip()
    else:
        campaign.host._dismiss_modal(true)

func _input(event:InputEvent) -> void:
    if event.is_action_pressed("ui_cancel") and held < 0 and pending_target == Vector2i.ZERO:
        _leave()
        get_viewport().set_input_as_handled()
        return
    if finished or close_pending:
        # The bag has been saved. Keep the outgoing tray in charge until
        # the conversation takes over, including rapid Escape and clicks.
        if event is InputEventKey or event is InputEventMouseButton:get_viewport().set_input_as_handled()
        return
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
        _cancel_grip()
        get_viewport().set_input_as_handled()
    if event is InputEventKey and event.pressed:
        if event.is_action_pressed("ui_cancel") and (held >= 0 or pending_target != Vector2i.ZERO):
            _cancel_grip()
            get_viewport().set_input_as_handled()
        elif event.is_command_or_control_pressed() and event.keycode == KEY_Z and not event.shift_pressed:
            if not event.echo:
                if held >= 0 or pending_target!=Vector2i.ZERO:_cancel_grip()
                else:_undo()
            get_viewport().set_input_as_handled()

func _piece_input(event:InputEvent,index:int) -> void:
    if finished:return
    if event is InputEventKey and event.pressed and ARROWS.has(event.keycode):
        pieces[index].accept_event()
        if held < 0 and pending_target==Vector2i.ZERO:
            var before:int = positions[index]
            _move(index,ARROWS[event.keycode],1)
            if not finished and positions[index]!=before:_select(index,true)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        pieces[index].accept_event()
        if event.canceled:
            _cancel_grip()
        elif event.pressed:
            _grip(index,pieces[index].position+event.position)
        elif held == index:
            _drag_piece(index,pieces[index].position+event.position,true)
    elif event is InputEventMouseMotion and held == index:
        pieces[index].accept_event()
        _drag_piece(index,pieces[index].position+event.position,false)

func _drag_piece(index:int,point:Vector2,release:bool) -> void:
    var distance := point-press_position
    # A grip at the hem may reach the opening with a short or diagonal pull.
    # Only the actual opening can finish a drop on the wooden rim.
    var at_rim := index==0 and landing.has(GAP) and point.y>=GAP.position.y
    var through := at_rim and distance.y>=8.0 and absf(point.x-GAP.get_center().x)<=GAP.size.x*.5
    var dir := Vector2i.DOWN if through else _axis(distance)
    var travel := absf(distance.dot(Vector2(dir)))
    if not release:
        # Finish the old axis before previewing a turn. Otherwise its remaining
        # offset could carry the picture across an occupied diagonal cell.
        if motion:
            if travel<8.0 and motion.is_valid() and motion.is_running():return
            _settle_art()
        var limit := _travel(index,dir,5)
        pieces[index].position = _position(index)+Vector2(dir)*minf(travel,limit*CELL)
        return
    held = -1
    var tap := pending_target
    pending_target = Vector2i.ZERO
    # A keyboard move can leave a legal dot under the sliding picture.
    # A click still follows the dot. A drag follows the picture.
    if tap!=Vector2i.ZERO and travel<CELL*.22 and _target_at(point)==tap:
        _move(index,tap.sign(),absi(tap.x)+absi(tap.y))
    elif through:
        var exit_step:Vector2i = landing[GAP]
        pieces[index].position.x = _position(index).x
        _move(index,Vector2i.DOWN,exit_step.y)
    elif not TRAY.grow(36).has_point(point):
        _cancel_grip(index)
    elif at_rim or travel < CELL*.22:
        if at_rim:
            _settle_art()
            _slide_art_to_cell(index)
        pieces[index].position = _position(index)
        _select(index)
    else:
        _move(index,dir,maxi(1,roundi(travel/CELL)))

func _cancel_grip(index:int=-1) -> void:
    if index < 0:index = held
    if index >= 0:
        _settle_art()
        pieces[index].position = _position(index)
    held = -1
    _deselect()

func _notification(what:int) -> void:
    if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and is_instance_valid(hint) and not finished:
        _cancel_grip()

func _axis(delta:Vector2) -> Vector2i:
    if absf(delta.x)>absf(delta.y):return Vector2i(int(signf(delta.x)),0)
    return Vector2i(0,int(signf(delta.y)))

func _travel(index:int,dir:Vector2i,requested:int) -> int:
    if dir == Vector2i.ZERO:return 0
    var start := cell_at(int(positions[index]))
    for n in range(1,requested+1):
        var dest := start+dir*n
        if index==0 and dir==Vector2i.DOWN and dest==Vector2i(1,4):return n
        if not legal(positions,index,dest):return n-1
    return requested

func _move(index:int,dir:Vector2i,requested:int) -> void:
    if finished or close_pending or campaign.journey.token()!=TOKEN:return
    _settle_art()
    var amount := _travel(index,dir,requested)
    if amount == 0:
        pieces[index].position = _position(index)
        _select(index)
        if not landing.is_empty() and not landing.has(GAP):
            hint.text = campaign.host._tr("这边过不去，往圆点那边挪。","That way’s blocked. Move toward a dot.")
        return
    var dest := cell_at(int(positions[index]))+dir*amount
    if index==0 and dest==Vector2i(1,4):
        finished = true
        _refresh()
        _queue_save({"stash_layout":positions,"stash_recovered":true,"stash_undo":[]})
        return
    var next := positions.duplicate()
    next[index] = dest.x+4*dest.y
    if _commit(next):
        campaign.host.sound.play("letter_slide" if SPRITES[index] in [0,1] else "chess_wood")
    else:_cancel_grip(index)

# A re-grip of the same object can finish easing under the pointer.
# Seat the old picture before starting another slide.
func _settle_art() -> void:
    if motion:
        if motion.is_valid():motion.kill()
        moving_art.position = art_rest
        motion = null

func _slide_art_to_cell(index:int) -> void:
    var offset := pieces[index].position-_position(index)
    if offset.is_zero_approx():return
    moving_art = pieces[index].get_node("ObjectArt") as TextureRect
    art_rest = moving_art.position
    moving_art.position += offset
    motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_property(moving_art,"position",art_rest,.11)

func _commit(next:Array,rewind:=false) -> bool:
    var stack := history.duplicate()
    if rewind:stack.pop_back()
    else:
        stack.append(positions)
        if stack.size()>HISTORY_LIMIT:stack.pop_front()
    if campaign.journey.token()!=TOKEN or close_pending:return false
    _settle_art()
    positions = next
    history = stack
    var moved:Array[int] = []
    for i in pieces.size():
        if pieces[i].position != _position(i):moved.append(i)
    if moved.size() == 1:_slide_art_to_cell(moved[0])
    for i in moved:pieces[i].position = _position(i)
    _refresh()
    _queue_save({"stash_layout":positions,"stash_undo":history})
    return true

# Render the gesture immediately. Each move allocates a new layout and stack,
# so a single pending snapshot can include even the fastest sequence of keys.
# Never let the bag leave or the tray close ahead of the verified snapshot.
func _queue_save(fields:Dictionary) -> void:
    queued = fields
    if writing:return
    writing = true
    var host = campaign.host
    host.busy = true
    var saved := true
    while not queued.is_empty():
        var current := queued
        queued = {}
        saved = await campaign.journey.remember_stash(get_tree(),current)
        if not is_inside_tree():return
        if not saved:
            queued = {}
            break
        committed_positions = current.stash_layout
        committed_history = current.stash_undo
    writing = false
    host.busy = false
    if not saved:
        host._window_close_deferred = false
        close_pending = false
        finished = false
        _settle_art()
        _cancel_grip()
        positions = committed_positions
        history = committed_history
        for i in pieces.size():pieces[i].position = _position(i)
        _refresh()
        goal.text = host._tr("没能保存，请再试一次。","Couldn’t save. Try that move again.")
        return
    goal.text = goal_text
    if host._window_close_deferred:
        host._close_window_after_save.call_deferred()
    if finished:
        note.hide()
        host.sound.play("letter_slide")
        var tween := create_tween()
        tween.tween_property(pieces[0],"position",ORIGIN+Vector2(1,4)*CELL+Vector2(0,32),.32).set_trans(Tween.TRANS_SINE)
        tween.tween_property(pieces[0],"modulate:a",0.0,.18)
        tween.tween_callback(campaign._after_food_stash)
    elif close_pending:
        host._dismiss_modal(true)

func _undo() -> void:
    if finished or held >= 0 or history.is_empty():return
    if _commit(history.back(),true):
        hint.text = campaign.host._tr("已退回上一步","Last move undone")

func _reset() -> void:
    if finished or held >= 0 or positions == START:return
    if _commit(START.duplicate()):
        pieces[0].grab_focus(true)
        hint.text = campaign.host._tr("已重新摆放，可以退一步恢复","Board reset. Undo to restore your moves.")

# Find a single legal slide from the actual tray, including restored games.
# Three bits per occupied origin encode only the shape. Interchangeable
# cartons and uprights therefore share a search state, never a save ID.
class SlideGuide:
    const SHAPES:=[Vector2i.ZERO,Vector2i.ONE,Vector2i(1,2),Vector2i(2,1),Vector2i(2,2)]
    var edges:Array[Array]=[]
    var masks:Array[int]=[]
    var start:=0
    var queue:Array[int]=[]
    var cursor:=0
    var previous:Dictionary[int,int]={}
    var path:Dictionary[int,int]={}

    func _prepare()->void:
        for shape in SHAPES:
            for cell in 20:
                var at:=Vector2i(cell%4,cell>>2)
                var mask:=0
                for y in shape.y:
                    for x in shape.x:mask|=1<<(cell+x+4*y)
                masks.append(mask)
                var options:Array[Vector2i]=[]
                for dir:Vector2i in ARROWS.values():
                    if not Rect2i(0,0,4,5).encloses(Rect2i(at+dir,shape)):continue
                    var offset:=dir.x+dir.y*4
                    var moved:=(mask<<offset) if offset>0 else (mask>>(-offset))
                    options.append(Vector2i(cell+offset,moved & ~mask))
                edges.append(options)

    func begin(layout:Array)->void:
        if edges.is_empty():_prepare()
        start=0
        for i in layout.size():start|=SHAPES.find(SIZES[i])<<(3*int(layout[i]))
        queue.clear()
        previous.clear()
        cursor=0
        if not path.has(start):
            previous[start]=0
            queue.append(start)

    func advance()->bool:
        # The tray remains interactive; any selection cancels this request.
        var until:=Time.get_ticks_usec()+2200
        while cursor<queue.size():
            var board:=queue[cursor]
            cursor+=1
            if ((board>>(13*3))&7)==4:
                path[board]=board ^ (4<<(13*3)) ^ (4<<(17*3))
                while board!=start:
                    var parent:=previous[board]
                    path[parent]=board
                    board=parent
                queue.clear()
                previous.clear()
                return true
            var occupied:=0
            for cell in 20:
                var tag:=(board>>(cell*3))&7
                if tag:occupied|=masks[tag*20+cell]
            for cell in 20:
                var tag:=(board>>(cell*3))&7
                if not tag:continue
                for edge:Vector2i in edges[tag*20+cell]:
                    if occupied & edge.y:continue
                    var dest:=board ^ (tag<<(3*cell)) ^ (tag<<(3*edge.x))
                    if previous.has(dest):continue
                    previous[dest]=board
                    queue.append(dest)
            if Time.get_ticks_usec()>=until:return false
        return true

    func next()->Vector2i:
        var step:=Vector2i(-1,-1)
        if not path.has(start):return step
        var dest:=path[start]
        for cell in 20:
            var mask:=7<<(3*cell)
            if not ((dest ^ start)&mask):continue
            if start & mask:step.x=cell
            else:step.y=cell
        return step
