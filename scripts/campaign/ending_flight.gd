extends Control
## The letter, the bent paper and both passes over the coast share one
## set of hinges. Positions are in sheet units measured back from the nose.
const ART := preload("res://assets/authoring/ending_20261212/paper_plane.png")
const BACK := preload("res://assets/authoring/campaign_mail_20261204/cutouts/thanks_sheet.png")
const PAPER_UV := Rect2(224.0/1080,60.0/1080,628.0/1080,797.0/1080)
const DART := .41421356237 # tan(22.5 degrees)
const KEEL := .104
const NOSE := Vector2(1610,312)
const TABLE := Color(.19,.079,.025)
const INK := Color(.32,.235,.18)
var sheet:Texture2D
var bounds:Rect2
var seconds:=0.0
var last_pass:=false
var travel:=0.0
var width:=0.0
var depth:=0.0
var bank:=0.0
var yaw:=0.0
var heading:=0.0
var spine:=0.0
var unfold:=0.0
var lift:=0.0
var release:=0.0
var cast:=0.0

static func on_table(stock:Control,rect:Rect2)->void:
    # This is under the original paper. No filter or extra grain over the ink.
    stock.draw.connect(func():
        for i in range(6,0,-1):
            stock.draw_rect(Rect2(rect.position+Vector2(1,4),rect.size).grow(i*.85-1),Color(TABLE,.046))
        stock.draw_rect(Rect2(rect.position+Vector2(2,rect.size.y-.5),Vector2(rect.size.x-4,1.6)),Color("b59570")))

func _ready()->void:
    mouse_filter=MOUSE_FILTER_IGNORE
    texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func take_paper(paper:Control)->void:
    # A single in-memory crop of the player's own visible page. Retire the
    # private texture once the centre closes, before either flight.
    bounds=paper.area.get_global_transform()*paper.stock_rect
    if DisplayServer.get_name()!="headless":
        var viewport:=get_viewport()
        var image:=viewport.get_texture().get_image()
        if image and not image.is_empty():
            var rect:=Rect2i(viewport.get_final_transform()*bounds)
            rect=rect.intersection(Rect2i(Vector2i.ZERO,image.get_size()))
            if rect.has_area():
                var page:=image.get_region(rect)
                sheet=ImageTexture.create_from_image(page)
    width=bounds.size.x
    depth=bounds.size.y*.5

func pose(t:float)->void:
    seconds=t
    if t>=3.66:sheet=null
    queue_redraw()

func recede(amount:float)->void:
    last_pass=true
    travel=amount
    # Chapter replay deliberately never captures the private letter.
    if width<=0:
        width=560
        depth=220
    queue_redraw()

func _view(v:Vector3)->Vector2:
    v.x+=width*.5
    v=v.rotated(Vector3.RIGHT,bank).rotated(Vector3.UP,yaw)
    return Vector2(v.x,v.y)

func _wing_angle(side:float)->float:
    if side>0 or last_pass:return unfold
    return 1.422*smoothstep(3.66,4.16,seconds)

func _project(p:Vector2,side:float,wing:=true)->Vector2:
    var v:=Vector3(-p.x,side*p.y,0)
    if wing and unfold>0:
        v=v.rotated(Vector3(-1,side*KEEL,0).normalized(),side*_wing_angle(side))
    return _view(v.rotated(Vector3.RIGHT,side*spine))

func _flap(p:Vector2,side:float,slope:float,turn:float)->Vector2:
    var v:=Vector3(-p.x,side*p.y,0)
    var axis:=Vector3(-1,side*slope,0).normalized()
    return _view(v.rotated(axis,-side*PI*turn))

func _edge(a:Vector2,b:Vector2,amount:float,weight:=1.1)->void:
    if amount>.001:draw_line(a,b,Color(INK,amount),weight,true)

func _face(points:PackedVector2Array,uv:PackedVector2Array,tex:Texture2D,dye:Color)->void:
    if dye.a<=.001:return
    var twice_area:=0.0
    for i in range(1,points.size()-1):
        twice_area+=(points[i]-points[0]).cross(points[i+1]-points[0])
    if absf(twice_area)<.08:return
    draw_colored_polygon(points,dye,uv,tex)

func _paper(points:PackedVector2Array,pattern:PackedVector2Array,side:float,reverse:bool,shade:float)->void:
    var uv:=PackedVector2Array()
    var back:=reverse or sheet==null
    for p in pattern:
        var xy:=Vector2(1.0-p.x/width,.5+side*.5*p.y/depth)
        if back:xy=PAPER_UV.position+PAPER_UV.size*Vector2(1.0-xy.y,xy.x)
        uv.append(xy)
    var dye:=Color("f8ecdb") if back else Color.WHITE
    _face(points,uv,BACK if back else sheet,dye*Color(shade,shade,shade,1))

func _painted(points:PackedVector2Array,pixels:PackedVector2Array,light:float,alpha:=1.0)->void:
    var uv:=PackedVector2Array()
    for p in pixels:uv.append(p/ART.get_size())
    _face(points,uv,ART,Color(light,light,light,alpha))

func _partition(side:float)->void:
    # The first corner folds onto the centre line. The second hinge bisects
    # the remaining angle. The trailing panel never loses its printed side.
    var o:=Vector2.ZERO
    var tail:=Vector2(width,0)
    var corner:=Vector2(width,depth)
    var ridge:=Vector2(minf(width,depth/DART),depth)
    var join:=Vector2(depth,depth)
    var b:=_project(o,side)
    var e:=_project(tail,side)
    var c:=_project(corner,side)
    var r:=_project(ridge,side)
    var first:=smoothstep(1.39,2.12,seconds-(.065 if side>0 else 0.0))
    var second:=smoothstep(2.16,3.01,seconds-(.05 if side>0 else 0.0))
    var light:=1.0-(.06 if side<0 else .025)*sin(lift*PI)
    _paper([b,e,c,r],[o,tail,corner,ridge],side,false,light)
    var j:=_flap(join,side,DART,second)
    var underside:=side*(r-b).cross(j-b)>0.0
    if not underside:
        _paper([b,r,j],[o,ridge,join],side,false,light-.11*sin(second*PI))
    if second<=0:
        var point:=Vector2(0,depth)
        var p:=_flap(point,side,1,first)
        _paper([b,j,p],[o,join,point],side,side*(j-b).cross(p-b)>0.0,light-.15*sin(first*PI))
        _edge(b,j,.30*first)
        _edge(j,p,.34*first)
    else:
        # The first flap crosses the new hinge. Its tip stays put while
        # its outside triangle rotates with the moving edge.
        var split:=Vector2(depth,depth*DART)
        var s:=_project(split,side)
        var stay:=_project(Vector2(depth,0),side)
        _paper([b,s,stay],[o,split,Vector2(depth,0)],side,true,light)
        if not underside:
            _paper([b,j,s],[o,join,split],side,true,light-.11*sin(second*PI))
            _edge(s,j,.31)
        else:
            _paper([b,r,j],[o,ridge,join],side,true,light-.11*sin(second*PI))
            _edge(j,r,.31)
        _edge(b,r,.28*second)
    if side>0:_edge(b,e,.09*second,.85)

func _meeting_point()->Vector2:
    # Intersection of the second folded edge with the wing-root crease.
    var foot:=Vector2(depth*sqrt(2.0),0)
    var ridge:=Vector2(minf(width,depth/DART),depth)
    return foot.lerp(ridge,KEEL*foot.x/(ridge.y-KEEL*(ridge.x-foot.x)))

func _body(side:float)->void:
    var tip:=_project(Vector2.ZERO,side)
    var keel:=_project(Vector2(width,0),side,false)
    var root:=_project(Vector2(width,KEEL*width),side,false)
    var folded:=smoothstep(.0,1.30,spine)
    var colour:=1.0-.21*folded
    var hidden:=face_turn(side,tip,keel,root,width*KEEL)
    var stock:=PackedVector2Array([Vector2.ZERO,Vector2(width,0),Vector2(width,KEEL*width)])
    var body:=PackedVector2Array([tip,keel,root])
    if hidden<1:
        _paper(body,stock,side,false,colour)
        var joint:=_meeting_point()
        var foot:=Vector2(depth*sqrt(2.0),0)
        _paper([tip,_project(foot,side,false),_project(joint,side,false)],[Vector2.ZERO,foot,joint],side,true,colour)
    if hidden>0:
        _painted(body,[Vector2(1606,320),Vector2(162,457),Vector2(174,491)],colour,hidden)
    _edge(keel,root,.61*folded)
    if side>0:_edge(keel,keel.lerp(tip,.94),.09+.24*folded)

func face_turn(side:float,a:Vector2,b:Vector2,c:Vector2,span:float)->float:
    # A folded face can project frontwards again on the bank out. After
    # the first turn it must never reveal the inside of the letter again.
    if last_pass or seconds>=(3.41 if side>0 else 3.61):return 1.0
    var fraction:=-side*(b-a).cross(c-a)/(width*span)
    return 1.0-smoothstep(.015,.14,fraction)

func _panel(side:float)->void:
    var nose:=Vector2.ZERO
    var hinge:=Vector2(width,width*KEEL)
    var rear:=Vector2(width,depth)
    var ridge:=Vector2(minf(width,depth/DART),depth)
    var a:=_project(nose,side)
    var b:=_project(hinge,side)
    var c:=_project(rear,side)
    var d:=_project(ridge,side)
    var points:=PackedVector2Array([a,b,c,d])
    var light:=.97-.095*maxf(0,side*sin(bank))-.095*sin(spine-_wing_angle(side))
    # At the edge-on pose, the writing is between the two leaves. Map
    # each *separate* face to its brushwork inside the source outline.
    var back:=face_turn(side,a,b,c,depth-width*KEEL)
    if back<1:
        _paper(points,[nose,hinge,rear,ridge],side,false,light)
        var cross:=_meeting_point()
        var hit:=_project(cross,side)
        _paper([a,d,hit],[nose,ridge,cross],side,true,light)
        _edge(hit,d,.29*(1-back))
    if back>0:
        if side<0:
            _painted(points,[NOSE,Vector2(163,443),Vector2(338,234),Vector2(511,246)],light,back)
        else:
            _painted(points,[Vector2(1610,331),Vector2(180,500),Vector2(252,707),Vector2(443,650)],light,back)
    # Leave the tapered tip in the paper colour. When the aircraft is
    # edge-on, four ink contours would otherwise darken its whole nose.
    _edge(a.lerp(d,.034),d,.49)
    _edge(c,d,.58)
    _edge(b,c,.52)
    _edge(b,b.lerp(a,.934),.42,1.25)

func _shadow()->void:
    if cast<=0:return
    var edges:=PackedVector2Array()
    var taper:=smoothstep(1.39,2.12,seconds)+smoothstep(2.16,3.04,seconds)*(1.0/DART-1.0)
    var high:=smoothstep(.62,1.61,seconds)+.35*release
    var offset:=Vector2(1,4)+Vector2(9,27)*high+Vector2(-45,52)*release
    for s:float in [-1.0,1.0]:
        var mid:=_project(Vector2(depth*taper,depth),s)
        var end:=_project(Vector2(width,depth),s)
        edges.append(end if s<0 else mid)
        edges.append(mid if s<0 else end)
        if s<0:edges.append(_project(Vector2.ZERO,s))
    var hull:=Geometry2D.convex_hull(edges)
    if hull.size()<4:return
    hull.resize(hull.size()-1)
    for i in range(6,0,-1):
        var outline:=PackedVector2Array()
        for p in hull:
            outline.append(p+offset+p.normalized()*float(i)*lerpf(1.05,4.4,high))
        draw_colored_polygon(outline,Color(TABLE,.046*cast*(1.0-.37*high)))

func _airframe()->void:
    var near:=1.0 if bank>=0 else -1.0
    _body(-near)
    _body(near)
    _panel(-near)
    _panel(near)

func projection()->Transform2D:
    if last_pass:
        var u:=travel
        var from:=Vector2(-262,475)
        var p:=Vector2(410,-38)
        var q:=Vector2(950,562)
        var end:=Vector2(1670,169)
        var at:=from.bezier_interpolate(p,q,end,u)
        var velocity:=from.bezier_derivative(p,q,end,u)
        heading=velocity.angle()
        bank=.89*cos(6.15*u+.26)
        yaw=.48*sin(PI*u)
        spine=1.535
        unfold=1.422
        return Transform2D(heading,Vector2.ONE*(428.0*pow(1-u,2.12)+42.0)/width,0,at)
    lift=smoothstep(.62,1.51,seconds)
    var close:=smoothstep(3.05,3.54,seconds)
    var wings:=smoothstep(3.455,4.04,seconds)
    spine=1.535*close
    unfold=1.422*wings
    release=clampf((seconds-4.02)/2.84,0,1)
    var u:=release
    # Ease the throw into the glide. Perspective depends on travel,
    # never on a separate scale clock while the nose is stationary.
    var t:=u*u*(2.0-u)
    var start:=Vector2(775,380)
    var p:=Vector2(1098,425)
    # Keep the nose and both wingtips within the glass as they leave
    # the frame, clear of the telephone and the right-hand jamb.
    var q:=Vector2(985,107)
    var end:=Vector2(1265,-138)
    var at:=bounds.get_center().lerp(start,lift)
    if u>0:at=start.bezier_interpolate(p,q,end,t)
    heading=start.bezier_derivative(p,q,end,t).angle()*smoothstep(0,.18,u)
    # Roll through the centre while the first leaf opens. The second
    # leaf reaches edge-on later, without both vanishing at once.
    bank=.13*lift+.21*smoothstep(2.97,3.32,seconds)-.50*smoothstep(3.42,3.685,seconds)
    bank+=.89*smoothstep(3.695,4.35,seconds)
    bank+=.31*smoothstep(.04,.34,u)-1.41*smoothstep(.34,.74,u)+.69*smoothstep(.74,1.0,u)
    yaw=.09*lift+.08*close+.53*sin(PI*t)
    cast=1.0-smoothstep(.05,.57,u)
    var scale_factor:=1+.035*sin(lift*PI)-.065*close-.70*smoothstep(0.0,1.0,t)
    return Transform2D(heading+.024*sin(lift*PI),Vector2.ONE*scale_factor,0,at)

func _draw()->void:
    if width<=0:return
    draw_set_transform_matrix(projection())
    if last_pass:
        _airframe()
        return
    _shadow()
    if seconds<3.05:
        _partition(-1.0)
        _partition(1.0)
    else:
        _airframe()
