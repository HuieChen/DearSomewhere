extends Node2D
## The face, the turned corners and the imprint share one sheet and one UV map.
const Trace=preload("res://scripts/campaign/envelope_trace.gd")
const LOWER_LEFT=0
const EDGE=Trace.CORNER_SIDE
const WARM=Color("fff3cd")
const PLUM=Color("93434e")
var sheet:Rect2
var paper:Texture2D
var uv:PackedVector2Array
var corners:Array[PackedVector2Array]=[]
var vertices:=PackedVector2Array()
var triangles:=PackedInt32Array()
var rim_count:int
var turns:Array[float]=[0.0,0.0,0.0]
var wrinkles:Array[float]=[1.0,1.0,1.0,1.0,1.0,1.0]
var start_wrinkles:Array[float]=[]
var index:=0
var origin:Vector2
var from_turn:float
var travel:=1.0
var stroke:Vector2
var engaged:=false
var hovering:=-1
var english:=false
var hint:Node2D
var invitation:Tween
var phase:=0.0
var trace:Trace

func setup(art:Control,saved:Dictionary,en:bool)->void:
    name="CreasedReturn"
    english=en
    var face:=art.get_child(0) as Polygon2D
    var v:=face.polygon
    sheet=Rect2(art.position+v[0],v[2]-v[0])
    paper=face.texture
    texture_filter=face.texture_filter
    for p in face.uv:uv.append(p/Vector2(paper.get_size()))
    face.hide()
    var a:=sheet.position
    var b:=sheet.end
    var foot:=Vector2(a.x,b.y)
    var right:=Vector2(b.x,a.y)
    # Uneven dog-ears. The original stamp is cut only by the first hinge.
    corners.append(PackedVector2Array([foot+Vector2(0,-EDGE),foot+Vector2(EDGE,0),foot]))
    corners.append(PackedVector2Array([right+Vector2(-241,0),right+Vector2(0,207),right]))
    corners.append(PackedVector2Array([a+Vector2(0,119),a+Vector2(142,0),a]))
    var loop:=PackedVector2Array([corners[2][1],corners[1][0],corners[1][1],b,
        corners[0][1],corners[0][0],corners[2][0]])
    for i in loop.size():
        var next:=loop[(i+1)%loop.size()]
        var count:=1 if i in [1,4,6] else ceili(loop[i].distance_to(next)/48.0)
        for j in count:vertices.append(loop[i].lerp(next,float(j)/count))
    rim_count=vertices.size()
    # Stable irregular facets follow the same valleys on each reopening.
    for row in 7:
        for col in 12:
            var p:=a+Vector2((col+.55)*sheet.size.x/12.0,(row+.5)*sheet.size.y/7.0)
            p+=Vector2(sin(13*row+col*7.0),cos(7*col+row*3.0))*14.0
            if not Geometry2D.is_point_in_polygon(p,loop):continue
            var near_edge:=false
            for edge in loop.size():
                if Geometry2D.get_closest_point_to_segment(p,loop[edge],loop[(edge+1)%loop.size()]).distance_to(p)<18:
                    near_edge=true
                    break
            if not near_edge:vertices.append(p)
    triangles=Geometry2D.triangulate_delaunay(vertices)
    if saved.get("corners") is Array and saved.corners.size()==3:
        for i in 3:turns[i]=clampf(float(saved.corners[i]),0,1)
        if saved.get("wrinkles") is Array and saved.wrinkles.size() in [3,6]:
            for i in wrinkles.size():wrinkles[i]=clampf(float(saved.wrinkles[i%saved.wrinkles.size()]),0,1)
    elif float(saved.get("fold",0))>0:
        # Resume an interrupted single-corner save on that same corner.
        turns=[clampf(float(saved.fold),0,1),1.0,1.0]
    trace=Trace.new()
    trace.position=a
    trace.size=sheet.size
    add_child(trace)
    trace.bent_corner=true
    trace.configure("returned",true,art,en)
    trace.name="ReturnedEnvelopeInk"
    hint=Node2D.new()
    hint.name="PaperGrip"
    add_child(hint)
    hint.draw.connect(_draw_hint)
    invite()

func open_paper()->bool:
    return turns.min()>=1.0

func flat()->bool:
    return open_paper() and wrinkles.max()<=0.0

func remaining()->int:
    for i in 3:
        if turns[i]<1.0:return i
    return -1

func _amount(p:Vector2)->float:
    var x:=clampf((p.x-sheet.position.x)/sheet.size.x*3.0-.5,0,2)
    var y:=smoothstep(.265,.735,(p.y-sheet.position.y)/sheet.size.y)
    var left:=int(x)
    var right:=mini(left+1,2)
    return lerpf(lerpf(wrinkles[left],wrinkles[right],x-left),
        lerpf(wrinkles[left+3],wrinkles[right+3],x-left),y)

func _buckled(p:Vector2)->Vector2:
    var v:=p-sheet.get_center()
    var strain:=_amount(p)
    if strain<=0:return p
    # The seal stiffens the middle. The free edges draw inward and buckle.
    var edge:=minf(1.0,(v*Vector2(.0035,.0058)).length())
    var noise:=Vector2(sin(p.y*.052+p.x*.027)+.45*sin(p.x*.092),cos(p.x*.045-p.y*.029)+.44*sin(p.y*.12))
    return p+(noise*8.25-v*Vector2(.095,.126))*edge*strain

func _ink_uv(p:Vector2)->Vector2:
    var f:Vector2=(p-sheet.position)/sheet.size
    return uv[0].lerp(uv[1],f.x).lerp(uv[3].lerp(uv[2],f.x),f.y)

func _hinge(i:int)->Vector2:
    return (_buckled(corners[i][0])+_buckled(corners[i][1]))*.5

func outward(i:int)->Vector2:
    var tangent:=(_buckled(corners[i][1])-_buckled(corners[i][0])).normalized()
    var n:=Vector2(-tangent.y,tangent.x)
    return n if (corners[i][2]-_hinge(i)).dot(n)>0 else -n

func _projection(i:int)->Transform2D:
    var n:=outward(i)
    var k:=2.0*(1.0-turns[i])
    var t:=Transform2D(Vector2.RIGHT-n*n.x*k,Vector2.DOWN-n*n.y*k,Vector2.ZERO)
    t.origin=_hinge(i)-t*_hinge(i)
    return t

func triangle(i:int)->PackedVector2Array:
    var pts:=PackedVector2Array()
    for p in corners[i]:pts.append(_buckled(p))
    return _projection(i)*pts

func grip(i:int)->Vector2:
    var tri:=triangle(i)
    return _hinge(i).lerp(tri[2],.70)

func landing(i:int)->Vector2:
    return _hinge(i).lerp(_buckled(corners[i][2]),.93)

func _sweep_height()->float:
    if maxf(wrinkles[0],maxf(wrinkles[1],wrinkles[2]))<=0:return .735
    if maxf(wrinkles[3],maxf(wrinkles[4],wrinkles[5]))<=0:return .265
    return .39

func sweep_start()->Vector2:
    var first:=0
    while first<2 and maxf(wrinkles[first],wrinkles[first+3])<=0:first+=1
    return sheet.position+sheet.size*Vector2(.11 if first==0 else (first+.5)/3.0-.15,_sweep_height())

func sweep_end()->Vector2:
    var last:=2
    while last>0 and maxf(wrinkles[last],wrinkles[last+3])<=0:last-=1
    return sheet.position+sheet.size*Vector2(.89 if last==2 else (last+.5)/3.0+.15,_sweep_height())

func home()->Vector2:
    return sweep_start() if open_paper() else grip(remaining())

func _outline()->PackedVector2Array:
    # Follow the actual tabletop silhouette, including the three restored tips.
    var edge:=PackedVector2Array()
    for j in rim_count:
        var v:=vertices[j]
        edge.append(_buckled(v))
        if v==corners[1][0]:edge.append(_buckled(corners[1][2]))
        elif v==corners[0][1]:edge.append(_buckled(corners[0][2]))
        elif v==corners[2][0]:edge.append(_buckled(corners[2][2]))
    return edge

func hit(p:Vector2)->int:
    if open_paper():return 3 if Geometry2D.is_point_in_polygon(p,_outline()) else -1
    for i in [2,1,0]:
        if turns[i]>=1:continue
        var tri:=triangle(i)
        if Geometry2D.is_point_in_polygon(p,tri):return i
        for j in 3:
            if Geometry2D.get_closest_point_to_segment(p,tri[j],tri[(j+1)%3]).distance_to(p)<19:return i
    return -1

func begin(p:Vector2)->bool:
    index=hit(p)
    if index<0:return false
    engaged=true
    origin=p
    stroke=p
    start_wrinkles=wrinkles.duplicate()
    if index<3:
        from_turn=turns[index]
        var k:=maxf(.1,absf(2*from_turn-1))
        travel=2*clampf(absf((p-_hinge(index)).dot(outward(index)))/k,43,154)
    if invitation and invitation.is_valid():invitation.kill()
    refresh()
    return true

func follow(p:Vector2)->void:
    if index<3:
        turns[index]=clampf(from_turn+(p-origin).dot(outward(index))/travel,0,1)
    else:
        # Integrate actual paper contact. A fast pass counts even at low FPS.
        var count:=clampi(ceili(stroke.distance_to(p)/9.0),1,256)
        var length:=stroke.distance_to(p)/count
        var edge:=_outline()
        for n in count:
            var q:=stroke.lerp(p,(n+.5)/count)
            if not Geometry2D.is_point_in_polygon(q,edge):continue
            for i in wrinkles.size():
                var x:=sheet.position.x+sheet.size.x*(i%3+.5)/3.0
                var y:=sheet.position.y+sheet.size.y*(.265 if i<3 else .735)
                var pressure:=(1.0-smoothstep(62.0,156.0,absf(x-q.x)))*(1.0-smoothstep(94.0,197.0,absf(y-q.y)))
                wrinkles[i]=maxf(0,wrinkles[i]-pressure*length/107.0)
    stroke=p
    refresh()

func rewind()->void:
    if index<3:turns[index]=from_turn
    wrinkles=start_wrinkles.duplicate()
    stroke=origin
    refresh()

func finish(commit:bool)->void:
    if not engaged:return
    if not commit:rewind()
    elif index<3:
        if turns[index]>=.78:turns[index]=1.0
        elif absf(turns[index]-.5)<.08:turns[index]=.4 if turns[index]<.5 else .6
    else:
        for i in wrinkles.size():
            if wrinkles[i]<.14:wrinkles[i]=0
    engaged=false
    hovering=-1
    invite()

func save_into(data:Dictionary)->void:
    data.corners=turns.duplicate()
    data.wrinkles=wrinkles.duplicate()
    data.fold=turns[0]

func refresh()->void:
    queue_redraw()
    hint.queue_redraw()

func invite()->void:
    refresh()
    if flat():return
    if invitation and invitation.is_valid():invitation.kill()
    phase=0.0
    invitation=hint.create_tween().set_loops(3)
    invitation.tween_interval(.26)
    invitation.tween_method(func(t:float):
        phase=t
        hint.queue_redraw(),0.0,1.0,1.10)
    invitation.tween_interval(.42)

func _draw_hint()->void:
    if flat():
        if engaged and index==3:
            var contact:=stroke.clamp(sheet.position+Vector2(17,17),sheet.end-Vector2(17,17))
            hint.draw_circle(contact,13,WARM,false,6,true)
            hint.draw_circle(contact,13,PLUM,false,2,true)
            hint.draw_circle(contact,4,PLUM,true,-1,true)
        return
    if (not engaged and open_paper()) or (engaged and index==3):
        if engaged:
            if Geometry2D.is_point_in_polygon(stroke,_outline()):hint.draw_arc(stroke,25,.32,2.89,20,Color(PLUM,.44),3,true)
            return
        var a:=sweep_start()
        var b:=sweep_end()
        var tip:Vector2=(a+Vector2(28,0)).lerp(b,smoothstep(.0,1.0,phase))
        var c:=Color(PLUM,.75)
        hint.draw_line(tip-Vector2(20,0),tip,c,3,true)
        hint.draw_polyline(PackedVector2Array([tip-Vector2(11,10),tip,tip-Vector2(11,-10)]),c,3,true)
        hint.draw_circle(tip-Vector2(28,0),6,WARM,true,-1,true)
        hint.draw_circle(tip-Vector2(28,0),6,PLUM,false,2,true)
        return
    var i:=index if engaged else (hovering if hovering>=0 and hovering<3 else remaining())
    var begin_at:=grip(i)
    var end:=landing(i)
    var n:=outward(i)
    if not engaged:
        hint.draw_circle(begin_at,10,WARM,false,5,true)
        hint.draw_circle(begin_at,10,PLUM,false,2.4,true)
    if (end-begin_at).dot(n)<24:return
    if not engaged and phase<1:
        var dot:Vector2=(begin_at+n*10).lerp(end,smoothstep(.0,1.0,phase))
        hint.draw_circle(dot,6,Color(PLUM,sin(PI*phase)),true,-1,true)
        hint.draw_circle(dot,4,Color(WARM,sin(PI*phase)),true,-1,true)
    var cross:=Vector2(-n.y,n.x)
    hint.draw_line(end-n*27,end,WARM,3.5,true)
    hint.draw_polyline(PackedVector2Array([end-(n+cross)*10,end,end-(n-cross)*10]),WARM,3.5,true)


func _height(p:Vector2)->float:
    var q:=p-sheet.get_center()
    return _amount(p)*smoothstep(30.0,135.0,q.length())*(sin(q.x*.053+q.y*.041)*9.5+cos(q.y*.075-q.x*.018)*6+sin(q.x*.029-q.y*.022)*6)

func _skin(a:Vector2,b:Vector2,c:Vector2,p:Vector2,q:Vector2,r:Vector2,shade:Color)->void:
    if absf((q-p).cross(r-p))<.025:return
    draw_polygon(PackedVector2Array([p,q,r]),PackedColorArray([shade]),
        PackedVector2Array([_ink_uv(a),_ink_uv(b),_ink_uv(c)]),paper)

func _draw()->void:
    if corners.is_empty():return
    var points:=PackedVector2Array()
    var heights:=PackedFloat32Array()
    var shadow:=PackedVector2Array()
    for p in vertices:
        points.append(_buckled(p))
        heights.append(_height(p))
    for i in rim_count:
        shadow.append(points[i]+Vector2(3,4+_amount(vertices[i])*7))
    if not flat():
        draw_colored_polygon(shadow,Color("421a2042"))
    for i in range(0,triangles.size(),3):
        var a:=triangles[i]
        var b:=triangles[i+1]
        var c:=triangles[i+2]
        var u:=points[b]-points[a]
        var v:=points[c]-points[a]
        var normal:=Vector3(u.x,u.y,heights[b]-heights[a]).cross(Vector3(v.x,v.y,heights[c]-heights[a])).normalized()
        if normal.z<0:normal=-normal
        var light:=clampf((normal.x*.62+normal.y*.78)*.107,-.03,.071)
        var tint:=Color(1.0-light*.65,1.0-light,1.0-light*.89)
        _skin(vertices[a],vertices[b],vertices[c],points[a],points[b],points[c],tint)
    _ridges()
    # Both halves of the address use exactly the same two crease endpoints.
    # Even with the rim drawn inward, the half on the body cannot float off.
    var seam:=corners[LOWER_LEFT]
    var fixed:=_buckled(seam[0])
    var axis:=sheet.get_center()
    var native:=Transform2D(seam[1]-seam[0],axis-seam[0],seam[0])
    var body:=Transform2D(_buckled(seam[1])-fixed,axis-fixed,fixed)
    draw_set_transform_matrix(body*native.affine_inverse())
    Trace.print_corner(self,seam[2],false,english)
    draw_set_transform_matrix(Transform2D.IDENTITY)
    for i in 3:
        var rest:=corners[i]
        var tri:=triangle(i)
        var f:=turns[i]
        var tip:=tri[2]
        var crease:=_hinge(i)
        var along:Vector2=tri[1]-tri[0]
        if f<1 and absf(f-.5)>.006:
            var lift:=sin(PI*f)
            var advance:=Vector2(6,8+lift*19)
            var cast:=PackedVector2Array([tri[0],tri[1],tip+advance])
            draw_colored_polygon(cast,Color(.29,.094,.15,.20*(1.0-f)))
            draw_line(tri[1],tip+advance*.35,Color(.37,.12,.18,.16*(1.0-f)),6,true)
        var back:=f<.50
        var depth:=_amount(rest[2])
        var strength:=maxf(depth*.70,1.0-f)
        var shade:=Color.WHITE.lerp(Color("efa2ae") if back else Color("e9bcc4"),.62*strength)
        var mid:=crease.lerp(tip,.42)
        var centre:=rest[0].lerp(rest[1],.5).lerp(rest[2],.42)
        var tri4:=tri
        if absf(f-.5)>.006:
            for j in 3:
                var next:=(j+1)%3
                var tint:=shade
                if j==1:tint=shade.lerp(Color("c77c89"),strength*.17)
                if j==2:tint=shade.lerp(Color("fff0e7"),strength*.31)
                _skin(rest[j],rest[next],centre,tri4[j],tri4[next],mid,tint)
            if f<1:
                draw_polyline(PackedVector2Array([tri[0],tip,tri[1]]),Color(1.0,.94,.86,.92),2.4,true)
                draw_line(tip,mid,Color(1.0,.94,.89,.66),1.7,true)
        if i==LOWER_LEFT and f>.53:
            var rest_basis:=Transform2D(rest[1]-rest[0],rest[2]-rest[0],rest[0])
            var posed:=Transform2D(along,tip-tri[0],tri[0])
            draw_set_transform_matrix(posed*rest_basis.affine_inverse())
            Trace.print_corner(self,rest[2],true,english)
            draw_set_transform_matrix(Transform2D.IDENTITY)
        draw_line(tri[0],tri[1],Color(.60,.26,.34,.13+.33*strength),1.7,true)


# Creases converge in a few crushed patches, avoiding the wax. Each stroke
# tapers at the paper and loses relief where the palm has already passed.
const RIDGES=[
    [0.235,0.054, 0.315,0.228, 0.264,0.449, 0.98],
    [0.310,0.228, 0.413,0.164, 0.499,0.060, 0.80],
    [0.415,0.161, 0.459,0.278, 0.574,0.345, 0.92],
    [0.465,0.278, 0.434,0.370, 0.399,0.498, 0.60],
    [0.578,0.069, 0.603,0.229, 0.571,0.346, 1.12],
    [0.573,0.343, 0.672,0.285, 0.774,0.298, 0.53],
    [0.022,0.394, 0.150,0.434, 0.241,0.404, 1.00],
    [0.106,0.185, 0.163,0.314, 0.150,0.435, 0.62],
    [0.15,0.435, 0.201,0.510, 0.216,0.602, 0.85],
    [0.201,0.510, 0.266,0.445, 0.388,0.450, 0.58],
    [0.268,0.765, 0.332,0.664, 0.392,0.552, 0.67],
    [0.321,0.964, 0.425,0.837, 0.457,0.736, 1.05],
    [0.356,0.712, 0.425,0.837, 0.577,0.877, 0.62],
    [0.458,0.738, 0.540,0.757, 0.618,0.688, 0.74],
    [0.551,0.976, 0.577,0.877, 0.640,0.829, 0.84],
    [0.635,0.815, 0.621,0.679, 0.646,0.558, 0.76],
    [0.658,0.506, 0.764,0.564, 0.850,0.547, 0.93],
    [0.769,0.568, 0.803,0.635, 0.860,0.668, 0.67],
    [0.876,0.838, 0.859,0.667, 0.966,0.612, 1.13],
    [0.721,0.971, 0.855,0.851, 0.974,0.895, 1.0],
    [0.973,0.699, 0.944,0.775, 0.855,0.851, 0.56]
]

func _crease_band(a:Vector2,m:Vector2,b:Vector2,width:float,c:Color,weight:float)->void:
    # A highlight and its attached soft shadow lie on opposite sides of a ridge.
    var dirs:=[(m-a).normalized(),(b-a).normalized(),(b-m).normalized()]
    var points:=[a,m,b]
    var outside:=PackedVector2Array()
    var tint:=PackedColorArray()
    for k in 3:
        var normal:Vector2=dirs[k].orthogonal()
        var amount:=_amount(points[k])
        var falloff:=1.0 if k==1 else .16
        outside.append(points[k]+normal*width*falloff*amount)
        tint.append(Color(c,c.a*amount*weight*falloff))
    for k in 2:
        var q:=PackedVector2Array([points[k],points[k+1],outside[k+1],outside[k]])
        var fade:=Color(c,0.0)
        if q[1].distance_squared_to(q[2])>.01:
            draw_polygon(PackedVector2Array([q[0],q[1],q[2]]),PackedColorArray([tint[k],tint[k+1],fade]))
        if q[0].distance_squared_to(q[3])>.01:
            draw_polygon(PackedVector2Array([q[0],q[2],q[3]]),PackedColorArray([tint[k],fade,fade]))

func _ridges()->void:
    if wrinkles.max()<=.001:return
    for r:Array in RIDGES:
        var a:=_buckled(sheet.position+sheet.size*Vector2(r[0],r[1]))
        var m:=_buckled(sheet.position+sheet.size*Vector2(r[2],r[3]))
        var b:=_buckled(sheet.position+sheet.size*Vector2(r[4],r[5]))
        var width:=16.0*float(r[6])
        if (b-a).orthogonal().dot(Vector2(-.4,-.9))<0:width=-width
        _crease_band(a,m,b,width,Color(1,.99,.92,.74),r[6])
        _crease_band(a,m,b,-width*1.5,Color(.54,.20,.28,.18),r[6])
        _crease_band(a,m,b,-width*.23,Color(.52,.16,.23,.14),r[6])

