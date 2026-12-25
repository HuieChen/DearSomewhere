extends Control
## The gift carton takes its cardboard, paper band and tag from the parcel
## painted on the left counter. The open paper lining belongs to the gift only.
const COUNTER := preload("res://assets/authoring/post_office_20261120/post_office_base_no_clock.png")
const DESIGN := Vector2(260,208)

# UV quads are inside the original faces, clear of the stack of books in front.
const FRONT := [Vector2(399,987),Vector2(487,1022),Vector2(486,1230),Vector2(398,1173)]
const SIDE := [Vector2(583,995),Vector2(604,987),Vector2(605,1003),Vector2(583,1011)]
const TOP := [Vector2(247,899),Vector2(330,875),Vector2(403,904),Vector2(322,930)]
const BAND := [Vector2(339,1000),Vector2(368,1012),Vector2(360,1134),Vector2(325,1113)]
const LABEL := [Vector2(676,1010),Vector2(716,995),Vector2(716,1081),Vector2(677,1096)]
const LEFT_FACE := [Vector2(8,61),Vector2(133,112),Vector2(130,205),Vector2(9,148)]
const RIGHT_FACE := [Vector2(133,112),Vector2(252,66),Vector2(252,160),Vector2(130,205)]
const COVER := [Vector2(8,61),Vector2(121,24),Vector2(252,66),Vector2(133,112)]
var packing_step := 3
var lid_only := false

static func place(parent:Control,rect:Rect2,step:=3,only_lid:=false)->Control:
    var carton := new()
    carton.name = "GiftCartonLid" if only_lid else "GiftCarton"
    carton.packing_step = step
    carton.lid_only = only_lid
    carton.mouse_filter = MOUSE_FILTER_IGNORE
    carton.texture_filter = TEXTURE_FILTER_LINEAR
    parent.add_child(carton)
    carton.position = rect.position
    carton.size = rect.size
    return carton

# The loose tag, band and open tray use the same painted faces as the sealed box.
static func painted_face(parent:Control,points:PackedVector2Array,pixels:PackedVector2Array)->void:
    var face:=Polygon2D.new()
    face.polygon=points
    face.uv=pixels
    face.texture=COUNTER
    parent.add_child(face)

static func swatch(parent:Control,rect:Rect2,pixels:PackedVector2Array)->void:
    var at:=rect.position
    painted_face(parent,[at,at+Vector2(rect.size.x,0),rect.end,at+Vector2(0,rect.size.y)],pixels)

static func packing_lid(parent: Control) -> void:
    var width := parent.size.x
    var height := parent.size.y - 11.0
    var corners := PackedVector2Array([Vector2(3,3), Vector2(width - 6,0), Vector2(width, height), Vector2(0,height)])
    painted_face(parent, [corners[3], corners[2], Vector2(width, parent.size.y), Vector2(2, parent.size.y)], FRONT)
    painted_face(parent, corners, TOP)
    painted_face(parent, [corners[1], corners[2], Vector2(width - 8, height - 3), Vector2(width - 13, 4)], SIDE)


static func packing_tray(parent:Control,open_lid:=false)->void:
    var w:=parent.size.x
    var h:=parent.size.y
    if open_lid:
        painted_face(parent,[Vector2(0,0),Vector2(w,0),Vector2(w-17,-37),Vector2(17,-37)],FRONT)
        painted_face(parent,[Vector2(8,-4),Vector2(w-8,-4),Vector2(w-19,-30),Vector2(19,-30)],TOP)
    swatch(parent,Rect2(Vector2.ZERO,parent.size),TOP)
    painted_face(parent,[Vector2.ZERO,Vector2(w,0),Vector2(w-7,8),Vector2(7,8)],FRONT)
    painted_face(parent,[Vector2(w,0),Vector2(w,h),Vector2(w-7,h-7),Vector2(w-7,8)],SIDE)
    painted_face(parent,[Vector2(0,h),Vector2(w,h),Vector2(w-7,h-7),Vector2(7,h-7)],FRONT)
    painted_face(parent,[Vector2.ZERO,Vector2(7,8),Vector2(7,h-7),Vector2(0,h)],SIDE)

# The folded paper sits under the two actual spacers. Keep the packing
# dimensions identical to the hit grid when the box moves to the lid view.
static func gift_lining(parent:Control)->void:
    var paper:=preload("res://scripts/ui/paper_ui.gd").paper_leaf(parent,Rect2(Vector2.ZERO,parent.size).grow(-7),Color("f4dfba"))
    paper.name="GiftTissue"
    var fibre:=TextureRect.new()
    fibre.name="GiftFibre"
    fibre.texture=preload("res://scripts/ui/paper_fibre.gd").MASK
    fibre.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    fibre.stretch_mode=TextureRect.STRETCH_TILE
    fibre.self_modulate.a=.38
    fibre.mouse_filter=Control.MOUSE_FILTER_IGNORE
    paper.add_child(fibre)
    fibre.position=Vector2(6,6)
    fibre.size=paper.size-Vector2(12,12)

static func gift_spacer(parent:Control,rect:Rect2)->void:
    packing_insert(parent,rect)
    # Fold the ends of the same kraft band around each raised insert.
    var across:=rect.size.x>rect.size.y
    var inside:=rect.grow(-4)
    var stripe:=inside
    if across:
        stripe.position.x+=inside.size.x*.28
        stripe.size.x=inside.size.x*.17
    else:
        stripe.position.y+=inside.size.y*.28
        stripe.size.y=inside.size.y*.17
    swatch(parent,stripe,BAND)

# A folded quilt with a turned hem and a running stitch. Keep the same
# drawing under the pointer and inside the scaled sealing view.
static func soft_pad(parent:Control,rect:Rect2)->Control:
    var cloth:=Control.new()
    cloth.name="FoldedCushion"
    parent.add_child(cloth)
    cloth.size=rect.size
    cloth.draw.connect(func():
        var w:=cloth.size.x
        var h:=cloth.size.y
        for i in 3:
            var seam:=StyleBoxFlat.new()
            seam.set_corner_radius_all(10)
            seam.bg_color=[Color("546d6b"),Color("a5c1af"),Color("7da69b")][i]
            cloth.draw_style_box(seam,Rect2(1,10-i*4,w-2,h-11))
        for x in [13,w-19]:
            cloth.draw_rect(Rect2(x,3,6,h-13),Color("e5dcad"))
            cloth.draw_rect(Rect2(x, h-10,6,6),Color("b3b592"))
        for y in [9,h-18]:
            cloth.draw_dashed_line(Vector2(24,y),Vector2(w-24,y),Color("d4e1c1"),1.7,4)
        for x in [w*.32,w*.5,w*.68]:
            cloth.draw_circle(Vector2(x,h*.43),3,Color("628b81"))
            cloth.draw_circle(Vector2(x,h*.43+2),1.5,Color("c2d1ad"))
    )
    return cloth

static func dog_treat(parent:Control,rect:Rect2,english:bool)->Control:
    const Paper=preload("res://scripts/ui/paper_ui.gd")
    # A printed beef motif on a closed packet, never a loose piece of meat.
    var pouch:=Paper.paper_leaf(parent,rect.grow(-1),Color("eaa965"))
    pouch.name="BeefTreats"
    pouch.accessibility_name="Jerky" if english else "肉干"
    var w:=pouch.size.x
    var h:=pouch.size.y
    swatch(pouch,Rect2(3,3,w-6,h*.09),FRONT)
    swatch(pouch,Rect2(3,h*.86,w-6,h*.09),FRONT)
    var cut:=Paper.texture(pouch,"",Rect2(w*.18,h*.21,w*.64,h*.58))
    cut.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    cut.texture=preload("res://modules/restaurant/assets/prepared_food/beef.png")
    return pouch

static func packing_insert(parent: Control, rect: Rect2) -> void:
    # Use the same painted cardboard as the walls, with a visible folded edge.
    var face := Rect2(rect.position + Vector2(2, 2), rect.size - Vector2(4, 4))
    swatch(parent, face, SIDE)
    var top := Rect2(face.position, face.size - Vector2(5, 8))
    swatch(parent, top, FRONT)
    var fold := Line2D.new()
    fold.width = 2.0
    fold.default_color = Color("f0d5a2", 0.56)
    fold.points = PackedVector2Array([top.position + Vector2(2, 2), Vector2(top.end.x - 2, top.position.y + 2)])
    parent.add_child(fold)


# A separate foreground lip hides the contents at the front of the box.
# Picking an object up lifts it back over this edge.
static func packing_front(parent:Control)->void:
    var w:=parent.size.x
    var h:=parent.size.y
    var rim:=Control.new()
    rim.name="BoxFrontWall"
    rim.mouse_filter=MOUSE_FILTER_IGNORE
    rim.z_index=3
    parent.add_child(rim)
    painted_face(rim,[Vector2(0,h-3),Vector2(w,h-3),Vector2(w,h+14),Vector2(0,h+14)],FRONT)
    painted_face(rim,[Vector2(w-3,1),Vector2(w,0),Vector2(w,h+14),Vector2(w-3,h-3)],SIDE)

func _face(points:PackedVector2Array,pixels:PackedVector2Array)->void:
    var uv := PackedVector2Array()
    for pixel in pixels:uv.append(pixel/COUNTER.get_size())
    draw_polygon(points,PackedColorArray([Color.WHITE]),uv,COUNTER)

func _draw()->void:
    var fit := minf(size.x/DESIGN.x,size.y/DESIGN.y)
    var offset := (size-DESIGN*fit)*.5
    if lid_only:offset.y += 33*fit
    draw_set_transform(offset,0,Vector2.ONE*fit)
    if not lid_only:
        _face(LEFT_FACE,FRONT)
        _face(RIGHT_FACE,SIDE)
    if packing_step==0 and not lid_only:
        draw_colored_polygon(COVER,Color("a4773e"))
        draw_colored_polygon(PackedVector2Array([Vector2(17,62),Vector2(121,29),Vector2(242,66),Vector2(133,106)]),Color("674c34"))
        return
    _face(COVER,TOP)
    if lid_only:
        _face([Vector2(8,61),Vector2(133,112),Vector2(133,118),Vector2(8,67)],FRONT)
        _face([Vector2(133,112),Vector2(252,66),Vector2(252,72),Vector2(133,118)],SIDE)
    if packing_step>=2:
        _face([Vector2(56,80),Vector2(169,39),Vector2(192,47),Vector2(79,90)],BAND)
        _face([Vector2(56,80),Vector2(79,90),Vector2(77,181),Vector2(55,170)],BAND)
    if packing_step>=3:
        _face([Vector2(166,110),Vector2(215,91),Vector2(215,119),Vector2(166,138)],LABEL)
