extends Node2D
## All vertices share a single orthographic pose, including the tape and
## the two handwritten labels. The post office backdrop remains untouched.
const ParcelArt=preload("res://scripts/campaign/gift_parcel.gd")
const Hand=preload("res://scripts/campaign/envelope_trace.gd").HAND
const Fibre=preload("res://scripts/ui/paper_fibre.gd")
const HALF_W:=83.0
const HALF_D:=63.0
const HEIGHT:=112.0
const DOWN:=.31
var front:Node2D
var side:Node2D
var left:Node2D
var lid:Node2D
var shadow:Polygon2D
var turned:=false
var rotation_tween:Tween
var angle:float
var body:Color

func setup(parent:Control,aisle:String,wing:String,bands:int,flipped:bool)->void:
    name="Parcel"
    parent.add_child(self)
    position=parent.size*.5+Vector2(0,-HEIGHT*.5)*minf(parent.size.x/218.0,parent.size.y/184.0)
    scale=Vector2.ONE*minf(parent.size.x/218.0,parent.size.y/184.0)
    body=Color.WHITE
    shadow=Polygon2D.new()
    shadow.color=Color("341b164f")
    shadow.antialiased=true
    add_child(shadow)
    front=_face("Shelf",166,112,body)
    side=_face("District",126,112,Color.WHITE)
    left=_face("Side",126,112,Color.WHITE)
    lid=_face("Lid",166,126,Color.WHITE)
    for face:Node2D in [front,left,side]:
        var width:=166.0 if face==front else 126.0
        _strip(face,Rect2(0,0,width,10),Color("72472833"))
        _strip(face,Rect2(0,10,width,2),Color("74492965"))
    _strip(lid,Rect2(0,62,166,2),Color("a07b506b"))
    _strip(lid,Rect2(0,48,166,30),Color("ffe9a8ac"))
    for pos in ([70] if bands==1 else [25,115]):
        _strip(lid,Rect2(pos,0,26,126),Color("f3cc7e"))
        _strip(front,Rect2(pos,0,26,33),Color("ffe6a1"))
    for panel:Node2D in [left,side]:
        _strip(panel,Rect2(48,0,30,33),Color("cca369"))
    # A little room between the cut and the gummed paper. These narrow
    # shadows and the fibre travel on the same planes as the cardboard.
    _strip(front,Rect2(1,HEIGHT-4,164,4),Color("96572433"))
    for face in [side,left]:
        _strip(face,Rect2(1,HEIGHT-4,124,4),Color("79432336"))
    _sticker(front,aisle,Rect2(29,40,108,50),30)
    _sticker(side,wing,Rect2(14,40,98,50),26)
    turned=flipped
    _pose(1.02 if turned else -.37)

func _strip(parent:Node2D,r:Rect2,ink:Color)->void:
    var face:=Polygon2D.new()
    face.antialiased=true
    face.color=ink
    face.polygon=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
    parent.add_child(face)

func _face(title:String,width:float,height:float,base:Color)->Node2D:
    var plane:=Node2D.new()
    plane.name=title
    add_child(plane)
    var board:=Rect2(0,0,width,height)
    # Reuse the exact three pieces of the painted parcel on the counter.
    var stock:=Polygon2D.new()
    stock.texture=ParcelArt.COUNTER
    stock.color=base
    stock.polygon=PackedVector2Array([Vector2.ZERO,Vector2(width,0),board.end,Vector2(0,height)])
    stock.uv=PackedVector2Array(ParcelArt.TOP if title=="Lid" else (ParcelArt.FRONT if title=="Shelf" else ParcelArt.SIDE))
    plane.add_child(stock)
    _grain(plane,board,.24)
    return plane

func _grain(panel:Node2D,box:Rect2,strength:float)->void:
    var paper:=Polygon2D.new()
    paper.texture=Fibre.MASK
    paper.texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
    paper.polygon=PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)])
    paper.uv=paper.polygon
    paper.color=Color(1,1,1,strength)
    panel.add_child(paper)

func _sticker(panel:Node2D,words:String,box:Rect2,points:int)->void:
    _strip(panel,Rect2(box.position+Vector2(-1,2),box.size),Color("6e46283b"))
    _strip(panel,box,Color("ffedc7"))
    _grain(panel,box,.96)
    if words.begins_with("·"):
        # Only the chipped end of the sticker is frayed.
        for cut in [8,15,25,29]:
            _strip(panel,Rect2(box.position+Vector2(-1,cut),Vector2(4+cut%6,1.5)),Color("c19967b8"))
    var ink:=Label.new()
    ink.position=box.position
    ink.size=box.size
    ink.text=words
    ink.mouse_filter=Control.MOUSE_FILTER_IGNORE
    ink.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    ink.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    ink.add_theme_font_override("font",Hand)
    ink.add_theme_font_size_override("font_size",points)
    ink.add_theme_color_override("font_color",Color("503826"))
    panel.add_child(ink)

func _pose(a:float)->void:
    angle=a
    var across:=Vector2(cos(a),sin(a)*DOWN)
    var towards:=Vector2(-sin(a),cos(a)*DOWN)
    var ll:=-HALF_W*across+HALF_D*towards
    var lr:=HALF_W*across+HALF_D*towards
    var ul:=-lr
    var ur:=-ll
    var shift:=Vector2(-3,HEIGHT+5)
    shadow.polygon=PackedVector2Array([ll+shift,lr+shift,ur+shift,ul+shift])
    front.transform=Transform2D(across,Vector2.DOWN,ll)
    lid.transform=Transform2D(across,towards,ul)
    side.visible=sin(a)>.001
    left.visible=sin(a)<-.001
    if side.visible:side.transform=Transform2D(-towards,Vector2.DOWN,lr)
    if left.visible:left.transform=Transform2D(towards,Vector2.DOWN,ul)

func turn()->void:
    turned=not turned
    if rotation_tween and rotation_tween.is_valid():rotation_tween.kill()
    rotation_tween=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    rotation_tween.tween_method(_pose,angle,1.02 if turned else -.37,.32)
