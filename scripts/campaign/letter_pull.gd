extends Control
## The flap and pocket sample the same envelope the player picked up.
signal extracted
signal rustled
signal unsealed
signal paper_contact(cue:String)
const Mail = preload("res://scripts/campaign/authored_mail.gd")
const POCKET := Rect2(156,146,548,302)
var face: Control
var sheet: Control
var lining: Polygon2D
var flap: Polygon2D
var flap_inside: Polygon2D
var outside_uv: PackedVector2Array
var inside_uv: PackedVector2Array
var front: Polygon2D
var bounds: Rect2
var down_at: Vector2
var furthest := 0.0
var grip_rise := 0.0
# A short trail follows the hand. Passing it on the way down means the
# player is putting the sheet back, even if it is still high in the air.
const REVERSE_TRAVEL := 24.0
var pull_trail := 0.0
var progress := 0.0
var fold_position := 0.0
var opened := false
var dragging := false
var finishing := false
var english := false
var motion: Tween
var returning: Tween
var old_address:=false
var _wax_cover:=false
var _rest_y:=0.0
var outer_note:Label
var outer_words:Array=[]

var note_author: String = ""

func mark_cover(words:Array,author: String = "")->void:
    note_author=author
    if words.is_empty():return
    outer_words=words
    # Write on the fixed pocket, which remains in view as the flap rises.
    # Set the writing area before assigning text so a zero-width label never
    # grows to the height of a column of individual letters.
    outer_note=Label.new()
    outer_note.name="SenderInstruction"
    outer_note.mouse_filter=MOUSE_FILTER_IGNORE
    outer_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    outer_note.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    outer_note.add_theme_font_override("font",preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf"))
    outer_note.add_theme_font_size_override("font_size",27)
    outer_note.add_theme_color_override("font_color",Color("44362b"))
    var stock:=StyleBoxFlat.new()
    stock.bg_color=Color("efdebc")
    stock.set_corner_radius_all(2)
    stock.shadow_size=2
    stock.shadow_offset=Vector2(0,2)
    stock.shadow_color=Color("543a2738")
    outer_note.add_theme_stylebox_override("normal",stock)
    add_child(outer_note)
    _update_grip()

func mark_sheet(writer:String)->void:
    if is_instance_valid(sheet):
        preload("res://scripts/campaign/letter_ink.gd").margin_art(sheet,Mail.stock_bounds(sheet),writer,0)

func configure(envelope_role: String, sheet_role: String, en: bool, already_open := false, tint:=Color.WHITE, pocket:=POCKET) -> void:
    name = "DrawOutLetter"
    old_address=envelope_role=="war_closed"
    _wax_cover=envelope_role=="ordinary_closed"
    focus_mode = FOCUS_ALL
    english = en
    face = Mail.place(self,envelope_role,pocket,envelope_role=="rae_closed")
    _rest_y=face.position.y
    var surface := face.get_child(0)
    var texture: Texture2D
    var region: Rect2
    if surface is TextureRect:
        var crop: AtlasTexture = surface.texture
        texture = crop.atlas
        region = crop.region
    else:
        var polygon := surface as Polygon2D
        texture = polygon.texture
        region = Rect2(polygon.uv[0],Vector2.ZERO)
        for uv in polygon.uv:region = region.expand(uv)
    var fit := minf(pocket.size.x/region.size.x,pocket.size.y/region.size.y)
    bounds = Rect2(pocket.get_center()-region.size*fit*.5,region.size*fit)
    # Paper from below the seal supplies the interior. The moving flap retains
    # the original drawing and wax on its outer face.
    var outline := PackedVector2Array([Vector2(.015,.018),Vector2(.984,.018),Vector2(.984,.98),Vector2(.015,.98)])
    var stock := PackedVector2Array([Vector2(.10,.68),Vector2(.90,.68),Vector2(.90,.97),Vector2(.10,.97)])
    lining = _piece(texture,region,outline,stock)
    lining.modulate = Color(.73,.67,.60)
    var tongue := PackedVector2Array([Vector2(.015,.02),Vector2(.985,.02),Vector2(.62,.50),Vector2(.60,.62),Vector2(.47,.64),Vector2(.40,.51)])
    flap = _piece(texture,region,tongue,tongue)
    if envelope_role == "rae_closed":
        lining.modulate = Color.WHITE
        _inner_stock(lining, Color("c5aa90"))
        flap_inside = _inner_stock(flap, Color("e2cbb3"))
    else:
        # Keep the cut of the original flap. When the hinge passes upright,
        # show unprinted stock from below the seal, never the mirrored wax.
        outside_uv = flap.uv
        for point in tongue:
            var paper := Vector2(lerpf(.1,.9,point.x),.68+point.y*.43)
            inside_uv.append(region.position+region.size*paper)
    var paper_size := bounds.size*Vector2(.88,.85)
    if not sheet_role.is_empty():
        sheet = Mail.place(self,sheet_role,Rect2(Vector2.ZERO,paper_size))
        sheet.modulate=tint
    var lip := PackedVector2Array([Vector2(.015,.065),Vector2(.5,.23),Vector2(.985,.065),Vector2(.985,.98),Vector2(.015,.98)])
    var lip_uv := PackedVector2Array([Vector2(.03,.68),Vector2(.5,.72),Vector2(.97,.68),Vector2(.97,.97),Vector2(.03,.97)])
    if envelope_role=="rae_closed":
        lip[1]=Vector2(.5,.64)
        lip_uv=lip
    front = _piece(texture,region,lip,lip_uv)
    # The ordinary envelope's lip is unprinted stock. The wax and folds
    # belong above it until the flap swings behind the insert.
    # Above the lip while closing, behind the paper once lifted.
    if envelope_role=="rae_closed":
        var lower_ink:=face.find_child("RaeSignature",true,false).get_parent().duplicate() as Control
        lower_ink.get_node("RaeDedication").free()
        front.add_child(lower_ink)
        lower_ink.position=Vector2.ZERO
    move_child(face,-1)
    opened = already_open
    _pose(1.0 if opened else 0.0)
    _update_grip()
    mouse_entered.connect(_preview_edge.bind(true))
    mouse_exited.connect(_preview_edge.bind(false))
    focus_entered.connect(_preview_edge.bind(true))
    focus_exited.connect(_preview_edge.bind(false))

func _preview_edge(near:bool)->void:
    if opened or dragging or finishing or not is_instance_valid(sheet) or old_address:return
    # The hit area shrinks as the paper disappears. Crossing it must not
    # replace the return tween or swallow its landing contact.
    if returning and returning.is_valid() and returning.is_running():return
    if motion:motion.kill()
    motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_method(_pose,fold_position,.037 if near else 0.0,.15)

func show_period(period: int) -> void:
    var finish := Mail.period_finish(period, true)
    for piece: CanvasItem in [face.get_child(0), lining, flap, front]:
        piece.material = finish
    if is_instance_valid(sheet):
        sheet.get_child(0).material = Mail.period_finish(period)

func _piece(texture: Texture2D, region: Rect2, shape: PackedVector2Array, sampling: PackedVector2Array) -> Polygon2D:
    var pixels := PackedVector2Array()
    var uv := PackedVector2Array()
    for i in shape.size():
        pixels.append(bounds.size*shape[i])
        uv.append(region.position+region.size*sampling[i])
    var piece := Polygon2D.new()
    piece.position = bounds.position
    piece.polygon = pixels
    piece.uv = uv
    piece.texture = texture
    piece.antialiased = true
    Mail.filter_paper(piece)
    add_child(piece)
    return piece

func _inner_stock(piece: Polygon2D, tint: Color) -> Polygon2D:
    var stock := Polygon2D.new()
    stock.polygon = piece.polygon
    stock.color = tint
    stock.antialiased = true
    piece.add_child(stock)
    var fibre := Polygon2D.new()
    fibre.polygon = stock.polygon
    fibre.texture = Mail.Fibre.MASK
    fibre.uv = stock.polygon
    fibre.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
    stock.add_child(fibre)
    return stock

func _update_grip() -> void:
    mouse_default_cursor_shape = CURSOR_DRAG if opened else CURSOR_POINTING_HAND
    if opened:accessibility_name = "Draw out the letter" if english else "抽出信纸"
    else:accessibility_name = "Lift the envelope flap" if english else "揭开信封"
    if is_instance_valid(outer_note) and not note_author.is_empty():
        _handwritten_note()
        return
    if is_instance_valid(outer_note):
        var words:=str(outer_words[int(english)])
        var font:=outer_note.get_theme_font("font")
        var point_size:=22 if old_address else 27
        while point_size>18 and font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,point_size).x+28>bounds.size.x*.88:
            point_size-=1
        outer_note.add_theme_font_size_override("font_size",point_size)
        outer_note.text=words
        outer_note.size=Vector2(font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,point_size).x+28,font.get_height(point_size)+9)
        outer_note.position=(bounds.position+bounds.size*Vector2(.5,.79)-outer_note.size*.5).round()
        if not opened:
            accessibility_name=outer_note.text+" · "+accessibility_name

func _handwritten_note()->void:
    # Attach the written slip to the lower pocket. Lifting the flap leaves
    # the note fixed, and the whole envelope still accepts the same gesture.
    var stock:=preload("res://scripts/ui/paper_ui.gd").label_stock(Color("f4dcaa"),Vector2(10,3))
    var ink:=preload("res://scripts/rebuild/character_handwriting.gd").font_for(note_author,english)
    var words:=str(outer_words[int(english)])
    var point_size:=25
    var space:=bounds.size*Vector2(.92,.35)
    while point_size>15:
        var measured:=ink.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,point_size)
        if measured.x+22<=space.x and measured.y+10<=space.y:break
        point_size-=1
    outer_note.add_theme_font_override("font",ink)
    outer_note.add_theme_font_size_override("font_size",point_size)
    outer_note.add_theme_stylebox_override("normal",stock)
    outer_note.text=words
    outer_note.reset_size()
    outer_note.pivot_offset=outer_note.size*.5
    outer_note.position=(bounds.position+bounds.size*Vector2(.5,.796)-outer_note.pivot_offset).round()
    outer_note.rotation=-.018
    if not opened:accessibility_name=words+" · "+accessibility_name

func grip() -> Vector2:
    return bounds.get_center() if not opened else Vector2(bounds.get_center().x, bounds.position.y-25)

func _has_point(point: Vector2) -> bool:
    if not opened and bounds.has_point(point):return true
    # A canceled draw can still have a visible edge above the closing flap.
    if not is_instance_valid(sheet) or not sheet.visible:return false
    # The pocket is in front of the insert. Only paper visible above its lip can be picked up.
    if Geometry2D.is_point_in_polygon(front.get_transform().affine_inverse()*point,front.polygon):return false
    var surface := sheet.get_child(0)
    var on_sheet := sheet.get_transform().affine_inverse()*point
    if surface is Polygon2D and Geometry2D.is_point_in_polygon(on_sheet,surface.polygon):return true
    if surface is TextureRect:
        var paper_size: Vector2 = surface.texture.get_size()
        var scale_to_fit := minf(sheet.size.x/paper_size.x,sheet.size.y/paper_size.y)
        var drawn := paper_size*scale_to_fit
        if Rect2((sheet.size-drawn)*.5,drawn).has_point(on_sheet):return true
    return false

func set_language(en:bool) -> void:
    english=en
    _update_grip()

func _stroke_distance()->float:
    return maxf(1.0,sheet.size.y-30) if is_instance_valid(sheet) else 144.0

func _pose(value: float) -> void:
    if not inside_uv.is_empty() and (fold_position >= .5) != (value >= .5):
        flap.uv = inside_uv if value >= .5 else outside_uv
    fold_position = value
    var hinge := clampf(value,0.0,1.0)
    progress = maxf(value-1.0,0.0)
    # Keyboard focus previews a closed letter as soon as the viewer opens.
    # Lift the original face a few pixels without hiding its red seal.
    face.visible = value < (.04 if _wax_cover else .005)
    if _wax_cover and face.visible:face.position.y=_rest_y-hinge*70.0
    lining.visible = not face.visible
    flap.visible = lining.visible
    front.visible = lining.visible
    var open_height := .40 if is_instance_valid(flap_inside) else .82
    flap.z_index=1 if hinge<.5 else 0
    flap.scale.y = cos(hinge*PI)*lerpf(1.0,open_height,hinge)
    if is_instance_valid(flap_inside):
        flap_inside.visible = hinge >= .5
    flap.position.y = bounds.position.y + bounds.size.y * .03 * hinge
    flap.modulate = Color.WHITE.darkened(.12*sin(hinge*PI))
    if is_instance_valid(sheet):
        sheet.visible = value >= .5
        sheet.position = Vector2(bounds.get_center().x-sheet.size.x*.5,bounds.position.y-47*smoothstep(.5,1.0,hinge)-_stroke_distance()*progress)
        sheet.rotation = -.035*progress

func _gui_input(event: InputEvent) -> void:
    if finishing:return
    if event.is_action_pressed("ui_accept") and not event.is_echo():
        if not dragging:_settle(true,opened)
        accept_event()
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.canceled:
            _cancel_drag()
        elif event.pressed:
            if motion:motion.kill()
            down_at = event.position
            furthest = 0.0
            pull_trail = 0.0
            # Regrabbing a returning insert keeps the point under the finger.
            grip_rise = progress*_stroke_distance()
            if not opened:grip_rise+=minf(fold_position,1.0)*62.0
            dragging = true
            grab_focus()
            if not opened:_pose(maxf(fold_position,.045))
        elif dragging:
            dragging = false
            # A drag back to the start is a cancellation, never a tap.
            # A fast swipe can arrive as a down/up pair with no motion.
            var tap := grip_rise<6 and maxf(furthest,down_at.distance_to(event.position))<6
            # A caught insert can already be above the threshold. Pushing it
            # back must not count as a new upward pull.
            var travel_y: float = down_at.y-event.position.y
            var rise := grip_rise+travel_y
            var forward := travel_y>=6 and travel_y>pull_trail
            var take_out := opened if tap else forward and rise>=92
            var lift := not opened and (tap or (forward and rise>=48))
            _settle(lift,take_out)
            if not lift and not take_out and furthest >= 9 and absf(fold_position-float(opened)) > .04:
                motion.tween_callback(func():paper_contact.emit("paper_stop"))
        accept_event()
    elif event is InputEventMouseMotion and dragging:
        if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
            _cancel_drag()
            accept_event()
            return
        var travel := down_at.distance_to(event.position)
        if furthest < 9.0 and travel >= 9.0 and (progress > 0 or down_at.y > event.position.y):
            paper_contact.emit("paper_touch")
        furthest = maxf(furthest,travel)
        var travel_y: float = down_at.y-event.position.y
        pull_trail=clampf(pull_trail,travel_y-REVERSE_TRAVEL,travel_y+REVERSE_TRAVEL)
        var rise := maxf(grip_rise+travel_y,0)
        # Beyond the hinge, the insert follows the same physical distance
        # whether the flap lifted on this stroke or on the preceding tap.
        var hinge:=1.0 if opened else minf(rise/62.0,1.0)
        var paper_travel:=rise if opened else maxf(rise-62.0,0.0)
        var value:=hinge+paper_travel/_stroke_distance()
        _pose(clampf(value,0.0,2.0))
        accept_event()

func _settle(lift: bool, take_out: bool) -> void:
    if motion:motion.kill()
    var opening_flap:=lift and not opened
    if opening_flap:
        opened = true
        unsealed.emit()
        # Saving the lifted flap can fail. The owner rebuilds from its checkpoint.
        if not is_inside_tree():return
        _update_grip()
    # A partial pull on an open envelope returns the insert. It is still
    # reachable throughout the return, even above the flap's lift threshold.
    finishing = opening_flap or take_out
    if take_out:rustled.emit()
    var target := 2.0 if take_out else 1.0 if opened else 0.0
    var distance := absf(target-fold_position)
    var duration := clampf(.12+.145*distance,.12,.32)
    motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    if not finishing:returning=motion
    motion.tween_method(_pose,fold_position,target,duration)
    motion.tween_callback(func():
        finishing = false
        if take_out:extracted.emit())

func _cancel_drag() -> void:
    if not dragging:return
    dragging = false
    _settle(false,false)

func _notification(what: int) -> void:
    if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
        _cancel_drag()
