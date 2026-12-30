extends Node2D
## All four faces share the same five tear paths in the original stationery's coordinates.
const Mail = preload("res://scripts/campaign/authored_mail.gd")
const PAPER_SIZE := Vector2(600,380)
const GRIPS := [Vector2(431,16),Vector2(477,266),Vector2(280,337)]
const RESTING := [Vector2(704,32),Vector2(845,382),Vector2(491,451)]
const ANGLES := [.17,-.19,.075]
var targets: Array[Vector2] = []
var scraps: Array[Node2D] = []
var faces: Array[Polygon2D] = []
var original: Control
var _fibres: Array[Line2D] = []
var _sides: Array[Vector2i] = []
var _pieces: Array[Vector2] = []
var _rest: Array[Vector2] = []
var _joined: Array[int] = []
var _progress: Dictionary
var _desk: Rect2
const NO_EDGE := -2
const ENVELOPE := -1
var _edge := NO_EDGE
var _nearby := NO_EDGE
var _turn := 0.0

func configure(stock: Control) -> void:
    original = stock
    var bounds := Mail.stock_bounds(stock)
    position = stock.position + bounds.position
    scale = bounds.size / PAPER_SIZE
    var a := Vector2(237,0)
    var b := Vector2(267,117)
    var c := Vector2(304,263)
    var d := Vector2(151,380)
    var e := Vector2(600,145)
    var f := Vector2(400,380)
    var ab := tear([a,Vector2(228,20),Vector2(242,34),Vector2(231,49),Vector2(245,68),Vector2(239,82),Vector2(258,89),Vector2(252,103),b],1)
    var bc := tear([b,Vector2(288,131),Vector2(279,145),Vector2(301,152),Vector2(297,166),Vector2(323,180),Vector2(314,196),Vector2(332,207),Vector2(320,229),Vector2(324,239),c],2)
    var cd := tear([c,Vector2(287,277),Vector2(266,274),Vector2(252,303),Vector2(220,312),Vector2(215,333),Vector2(195,342),Vector2(185,338),d],3)
    var be := tear([b,Vector2(289,106),Vector2(293,92),Vector2(310,94),Vector2(321,68),Vector2(338,57),Vector2(335,47),Vector2(359,31),Vector2(371,39),Vector2(399,23),Vector2(414,32),Vector2(441,28),Vector2(458,45),Vector2(479,43),Vector2(505,68),Vector2(529,65),Vector2(554,97),Vector2(568,96),e],4)
    var cf := tear([c,Vector2(315,286),Vector2(344,292),Vector2(339,313),Vector2(362,333),Vector2(374,331),Vector2(383,358),f],5)
    var contours := [
        PackedVector2Array([Vector2.ZERO]) + ab + rest(bc) + rest(cd) + PackedVector2Array([Vector2(0,380)]),
        ab + rest(be) + PackedVector2Array([Vector2(600,0)]),
        bc + rest(cf) + PackedVector2Array([PAPER_SIZE,e]) + rest(reversed(be)).slice(0,-1),
        cd + PackedVector2Array([f]) + rest(reversed(cf)).slice(0,-1)]
    var seams := [[ab,bc,cd],[ab,be],[bc,cf,be],[cd,cf]]
    # Each tear has a matching cut on just one other sheet. The first
    # and last loose scraps only meet at a point, never along an edge.
    var neighbours := [[0,1,2],[ENVELOPE,1],[ENVELOPE,2,0],[ENVELOPE,1]]
    for index in contours.size():
        var pivot: Vector2 = Vector2.ZERO if index == 0 else GRIPS[index-1]
        var part := Node2D.new()
        add_child(part)
        var face := Polygon2D.new()
        face.position = -pivot
        face.polygon = contours[index]
        face.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
        part.add_child(face)
        # Clip the flowers, handwriting and original outside edge together.
        var print_face := stock.duplicate() as Control
        face.add_child(print_face)
        print_face.scale = Vector2.ONE / scale
        print_face.position = -bounds.position / scale
        for k in seams[index].size():
            var fibres := Line2D.new()
            fibres.points = seams[index][k]
            fibres.width = 2.8
            fibres.default_color = Color("ecdcc6")
            fibres.antialiased = true
            var fray := ShaderMaterial.new()
            fray.shader = preload("res://scripts/campaign/torn_envelope.gdshader")
            fibres.material = fray
            face.add_child(fibres)
            _fibres.append(fibres)
            _sides.append(Vector2i(index-1,neighbours[index][k]))
        if index == 0: continue
        var shadow := Polygon2D.new()
        shadow.polygon = face.polygon
        shadow.color = Color(.20,.12,.08,.28)
        shadow.position = -pivot + Vector2(3,5)
        shadow.z_index = -1
        part.add_child(shadow)
        scraps.append(part)
        faces.append(face)
        targets.append(position + pivot * scale)
    stock.hide()

func tear(knots: Array, seed_value: int) -> PackedVector2Array:
    var points := PackedVector2Array([knots[0]])
    for i in range(1,knots.size()):
        var start: Vector2 = knots[i-1]
        var end: Vector2 = knots[i]
        var side := start.direction_to(end).orthogonal()
        var steps := ceili(start.distance_to(end)/3.4)
        for j in range(1,steps):
            var grain := sin(seed_value*17.0+i*12.6+j*7.1)*1.35 + sin(i*31.9+j*2.2)*.65
            points.append(start.lerp(end,float(j)/steps)+side*grain)
        points.append(end)
    return points

func rest(path: PackedVector2Array) -> PackedVector2Array:
    return path.slice(1)

func reversed(path: PackedVector2Array) -> PackedVector2Array:
    var copy := path.duplicate()
    copy.reverse()
    return copy

# There are three loose scraps, so at most one group can exist off the
# envelope. Only actually seated scraps count towards the story checkpoint.
func arrange(pieces: Array[Vector2], progress: Dictionary, desk_size: Vector2) -> void:
    _progress = progress
    _desk = Rect2(Vector2.ZERO,desk_size).grow(-8.0)
    _pieces = pieces
    _pieces.assign(RESTING)
    var seated: Array = []
    for value in progress.done:
        if value is int or value is float:
            var i := int(value)
            if i >= 0 and i < scraps.size() and i not in seated:
                seated.append(i)
                _pieces[i] = targets[i]
    progress.done = seated
    var loose: Variant = progress.get("loose_scraps",[])
    if loose is Array:
        for item: Variant in loose:
            if not item is Array or item.size()!=4:continue
            if not (item[0] is int or item[0] is float):continue
            var i := int(item[0])
            if i<0 or i>=scraps.size() or i in seated or i in _joined:continue
            if not (item[1] is int or item[1] is float) or not (item[2] is int or item[2] is float):continue
            var at := Vector2(item[1],item[2])
            if not at.is_finite() or not _desk.has_point(at):continue
            _pieces[i] = at
            if item[3] is bool and item[3]:_joined.append(i)
    if _joined.size()<2 or 1 not in _joined or not _fits(1,_pieces[1]):
        _joined.clear()
    else:
        # Reconstruct the whole group from one anchor after JSON rounding.
        shift_group(1,_pieces[1])
    _rest.assign(_pieces)

func together(a: int, b: int) -> bool:
    return a == b or (a in _joined and b in _joined)

func last_place(index: int) -> Vector2:
    return _rest[index]

func shift_group(index: int, at: Vector2) -> void:
    for i in scraps.size():
        if together(index,i):
            _pieces[i] = at + (targets[i] - targets[index])

func clear_pull() -> void:
    _edge = NO_EDGE
    _nearby = NO_EDGE
    _turn = 0.0

func _aligned_with(index: int, other: int) -> Vector2:
    if other == ENVELOPE:return targets[index]
    return _pieces[other] + (targets[index] - targets[other])

func _fits(index: int, at: Vector2) -> bool:
    for i in scraps.size():
        if not together(index,i):continue
        var pivot := at + (targets[i] - targets[index])
        if not _desk.has_point(pivot) or Mail.RAE_ENCLOSURE.has_point(pivot):return false
    return true

func follow(index: int, desired: Vector2, radius: float) -> bool:
    var previous := _edge
    clear_pull()
    var nearest := radius
    var near_turn := 3.0*radius
    for other in range(ENVELOPE,scraps.size()):
        if other >= 0:
            if other in _progress.done or together(index,other):continue
            if not together(index,1) and not together(other,1):continue
        var fit := _aligned_with(index,other)
        var distance := desired.distance_to(fit)
        if distance >= near_turn and distance >= nearest:continue
        if other >= 0 and not _fits(index,fit):continue
        if other >= 0 and distance < near_turn:
            # The two angled ends can look aligned while their grips are
            # still far apart. Let the far edge straighten first. Nothing
            # follows the hand until it crosses the smaller contact radius.
            _nearby = other
            _turn = 1.0-smoothstep(radius,3.0*radius,distance)
            near_turn = distance
        if distance >= nearest:continue
        _edge = other
        nearest = distance
    if _edge != NO_EDGE:
        var pull := 1.0-smoothstep(6.0,radius,nearest)
        desired = desired.lerp(_aligned_with(index,_edge),pull)
    shift_group(index,desired)
    return _edge != NO_EDGE and _edge != previous

func _can_park(index: int) -> bool:
    if not _fits(index,_pieces[index]):return false
    # A mismatched scrap on the envelope slips back. On the bare desk a
    # player may set it aside, as long as the other grips remain reachable.
    var outside := false
    for i in scraps.size():
        if not together(index,i):continue
        if not Mail.RAE_ENVELOPE.has_point(_pieces[i]):outside = true
        for other in scraps.size():
            if other in _progress.done or together(index,other):continue
            var grip: Vector2 = (_pieces[other]-_pieces[i])/scale + GRIPS[i]
            if Geometry2D.is_point_in_polygon(grip,faces[i].polygon) or holds_point(other,_pieces[i]):return false
    return outside

func set_down(index: int, radius: float) -> bool:
    if _pieces[index].distance_to(targets[index]) < radius:
        shift_group(index,targets[index])
        for i in scraps.size():
            if together(index,i) and i not in _progress.done:_progress.done.append(i)
        if index in _joined:_joined.clear()
    elif _edge >= 0:
        shift_group(index,_aligned_with(index,_edge))
        for i in [index,_edge]:
            if i not in _joined:_joined.append(i)
    elif not _can_park(index):
        return false
    clear_pull()
    _rest.assign(_pieces)
    var loose := []
    for i in scraps.size():
        if i in _progress.done:continue
        if i in _joined or not _pieces[i].is_equal_approx(RESTING[i]):
            loose.append([i,_pieces[i].x,_pieces[i].y,i in _joined])
    if loose.is_empty():_progress.erase("loose_scraps")
    else:_progress.loose_scraps=loose
    return true

func display(held: int) -> void:
    for i in scraps.size():
        var lifted := held>=0 and together(i,held)
        move_scrap(i,_pieces[i],i in _progress.done,lifted)
    # Remove both frayed edges to expose the original ink right across a
    # join. The remaining cuts still show which parts can meet the envelope.
    for k in _fibres.size():
        var pair := _sides[k]
        var fixed_a: bool = pair.x == ENVELOPE or pair.x in _progress.done
        var fixed_b: bool = pair.y == ENVELOPE or pair.y in _progress.done
        _fibres[k].visible = not ((fixed_a and fixed_b) or together(pair.x,pair.y))

func move_scrap(index: int, at: Vector2, seated: bool, held: bool) -> void:
    var scrap := scraps[index]
    scrap.position = (at-position)/scale
    var flat := seated or held or index in _joined or not _rest[index].is_equal_approx(RESTING[index])
    scrap.rotation = 0.0 if flat else ANGLES[index]*(1.0-_turn if index==_nearby else 1.0)
    scrap.z_index = 4 if held else (0 if seated else 1)
    var shadow := scrap.get_child(1) as Polygon2D
    shadow.visible = not seated
    shadow.position = faces[index].position + (Vector2(7,10) if held else Vector2(3,5))

func holds_point(index: int, desk_point: Vector2) -> bool:
    var face := faces[index]
    return Geometry2D.is_point_in_polygon(face.to_local(get_parent().get_global_transform()*desk_point),face.polygon)
