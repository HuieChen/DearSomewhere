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
    var previous:Variant = campaign.journey.work(EVENT).get("stash_layout",[])
    if valid_layout(previous):positions = previous.duplicate()
    var host = campaign.host
    var english:bool = host.preferences.values.language == "en"
    var title := UI.label(self,host._tr("树下的面包边","The hidden bread bag"),Rect2(520,64,560,52),32,Color("554436"))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var help := UI.label(self,host._tr("挪开杂物，把面包袋从下方缺口拖出来。","Slide the bread bag out through the gap below."),Rect2(471,777,658,35),23,Color("fff4d8"))
    help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    help.add_theme_color_override("font_outline_color",Color("494034"))
    help.add_theme_constant_override("outline_size",5)
    var key_hint := UI.label(self,host._tr("Tab 选物件 · 方向键移动","Tab to choose · Arrow keys to slide"),Rect2(500,813,600,32),18,Color("fff4d8"))
    key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    key_hint.add_theme_color_override("font_outline_color",Color("494034"))
    key_hint.add_theme_constant_override("outline_size",4)
    var names := ["Bread bag","Grey stone","Empty fry carton","Empty fry carton","Purple stone","Driftwood","Empty fry carton","Empty fry carton","Empty fry carton","Empty fry carton","Wood offcut"] if english else ["面包袋","青石","空薯条盒","空薯条盒","紫石","漂流木","空薯条盒","空薯条盒","空薯条盒","空薯条盒","短木板"]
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
        art.texture = sprite(SPRITES[i])
        art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        art.stretch_mode = TextureRect.STRETCH_SCALE
        art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var margin := Vector2(9,8)
        if i == 5:margin.x = 27
        UI.place(art,b,Rect2(margin,b.size-margin*2))
        if i in [3,7,9]:art.flip_h = true
        b.accessibility_name = names[i]
        b.gui_input.connect(_piece_input.bind(i))
        pieces.append(b)
    var reset := UI.paper_action(self,host._tr("重新摆放","Start over"),Rect2(1083,661,155,51),_reset)
    reset.name = "StashReset"
    var close := UI.paper_close(self,Rect2(995,65,54,53),host._dismiss_modal.bind(true))
    close.name = "StashClose"
    close.accessibility_name = host._tr("离开藏食处","Leave the hiding place")
    pieces[0].grab_focus(true)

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
    for col in range(1,4):
        for row in range(5):
            var p := ORIGIN+Vector2(col,row)*CELL
            draw_line(p+Vector2(0,10),p+Vector2(0,CELL-9),Color("e1c397"),1.5,true)
    for n in 4:
        var x := 553.0+n*158
        draw_line(Vector2(x,122),Vector2(x+24,121),Color("bd966c"),2,true)
    var gap := Rect2(ORIGIN.x+CELL,ORIGIN.y+5*CELL,2*CELL,31)
    draw_rect(gap,Color("e5c697"))
    draw_colored_polygon(PackedVector2Array([Vector2(785,730),Vector2(815,730),Vector2(800,741)]),Color("a77952"))

func _piece_input(event:InputEvent,index:int) -> void:
    if finished:return
    if event is InputEventKey and event.pressed:
        var directions := {KEY_LEFT:Vector2i.LEFT,KEY_RIGHT:Vector2i.RIGHT,KEY_UP:Vector2i.UP,KEY_DOWN:Vector2i.DOWN}
        if directions.has(event.keycode):
            pieces[index].accept_event()
            if held < 0:_move(index,directions[event.keycode],1)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        pieces[index].accept_event()
        if event.pressed:
            held = index
            press_position = (pieces[index].position + event.position)
            pieces[index].grab_focus(true)
        elif held == index:
            var distance:Vector2 = (pieces[index].position + event.position)-press_position
            held = -1
            pieces[index].position = _position(index)
            if distance.length() >= CELL*.22:
                var dir := _axis(distance)
                _move(index,dir,maxi(1,roundi(absf(distance.dot(Vector2(dir)))/CELL)))
    elif event is InputEventMouseMotion and held == index:
        var distance:Vector2 = (pieces[index].position + event.position)-press_position
        var dir := _axis(distance)
        var limit := _travel(index,dir,5)
        pieces[index].position = _position(index)+Vector2(dir)*minf(absf(distance.dot(Vector2(dir))),limit*CELL)

func _notification(what:int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT and held >= 0:
        pieces[held].position = _position(held)
        held = -1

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
    if finished or campaign.journey.token()!=TOKEN:return
    var amount := _travel(index,dir,requested)
    if amount == 0:return
    var dest := cell_at(int(positions[index]))+dir*amount
    if index==0 and dest==Vector2i(1,4):
        if not _save("stash_recovered",true):return
        finished = true
        campaign.host.sound.play("letter_slide")
        var tween := create_tween()
        tween.tween_property(pieces[0],"position",ORIGIN+Vector2(dest)*CELL+Vector2(0,32),.32).set_trans(Tween.TRANS_SINE)
        tween.tween_property(pieces[0],"modulate:a",0.0,.18)
        tween.tween_callback(campaign._after_food_stash)
        return
    var next := positions.duplicate()
    next[index] = dest.x+4*dest.y
    if not _save("stash_layout",next):return
    positions = next
    pieces[index].position = _position(index)
    campaign.host.sound.play("letter_slide" if SPRITES[index] in [0,1] else "chess_wood")

func _save(key:String,value:Variant) -> bool:
    if campaign.journey.remember(EVENT,key,value):return true
    campaign.host._show_save_problem(campaign.localized_error(campaign.journey.last_error))
    return false

func _reset() -> void:
    if finished or not _save("stash_layout",START):return
    held = -1
    positions = START.duplicate()
    for i in pieces.size():pieces[i].position = _position(i)
    pieces[0].grab_focus(true)
