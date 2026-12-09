extends Node2D
## All four faces share the same five tear paths in the original stationery's coordinates.
const Mail = preload("res://scripts/campaign/authored_mail.gd")
const PAPER_SIZE := Vector2(600,380)
const GRIPS := [Vector2(520,89),Vector2(477,266),Vector2(280,337)]
const RESTING := [Vector2(877,108),Vector2(745,320),Vector2(491,451)]
const ANGLES := [.17,-.19,.075]
var targets: Array[Vector2] = []
var scraps: Array[Node2D] = []
var faces: Array[Polygon2D] = []
var original: Control

func configure(stock: Control) -> void:
    original = stock
    var bounds := Mail.stock_bounds(stock)
    position = stock.position + bounds.position
    scale = bounds.size / PAPER_SIZE
    var a := Vector2(438,0)
    var b := Vector2(451,118)
    var c := Vector2(304,263)
    var d := Vector2(151,380)
    var e := Vector2(600,202)
    var f := Vector2(400,380)
    var ab := tear([a,Vector2(423,24),Vector2(432,34),Vector2(424,52),Vector2(450,72),Vector2(444,93),b],1)
    var bc := tear([b,Vector2(427,137),Vector2(408,135),Vector2(402,152),Vector2(376,156),Vector2(352,184),Vector2(363,196),Vector2(339,205),Vector2(332,233),Vector2(309,239),c],2)
    var cd := tear([c,Vector2(287,277),Vector2(266,274),Vector2(252,303),Vector2(220,312),Vector2(215,333),Vector2(195,342),Vector2(185,338),d],3)
    var be := tear([b,Vector2(481,127),Vector2(489,148),Vector2(507,142),Vector2(520,165),Vector2(547,160),Vector2(565,184),e],4)
    var cf := tear([c,Vector2(315,286),Vector2(344,292),Vector2(339,313),Vector2(362,333),Vector2(374,331),Vector2(383,358),f],5)
    var contours := [
        PackedVector2Array([Vector2.ZERO]) + ab + rest(bc) + rest(cd) + PackedVector2Array([Vector2(0,380)]),
        ab + rest(be) + PackedVector2Array([Vector2(600,0)]),
        bc + rest(cf) + PackedVector2Array([PAPER_SIZE,e]) + rest(reversed(be)).slice(0,-1),
        cd + PackedVector2Array([f]) + rest(reversed(cf)).slice(0,-1)]
    var seams := [[ab,bc,cd],[ab,be],[bc,cf,be],[cd,cf]]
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
        for path: PackedVector2Array in seams[index]:
            var fibres := Line2D.new()
            fibres.points = path
            fibres.width = 2.8
            fibres.default_color = Color("ecdcc6")
            fibres.antialiased = true
            var fray := ShaderMaterial.new()
            fray.shader = preload("res://scripts/campaign/torn_envelope.gdshader")
            fibres.material = fray
            face.add_child(fibres)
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

func move_scrap(index: int, at: Vector2, seated: bool, held: bool) -> void:
    var scrap := scraps[index]
    scrap.position = (at-position)/scale
    scrap.rotation = 0.0 if seated or held else ANGLES[index]
    scrap.z_index = 4 if held else (0 if seated else 1)
    scrap.get_child(1).visible = not seated

func holds_point(index: int, desk_point: Vector2) -> bool:
    var face := faces[index]
    return Geometry2D.is_point_in_polygon(face.to_local(get_parent().get_global_transform()*desk_point),face.polygon)
