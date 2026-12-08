extends RefCounted
## The original thread pixels peel around the lower paper button.
const PATCH := Rect2(720, 737, 334, 212)
const PIVOT := Vector2(769,990)
const ENTRY := -PI*.5+.61
const EXIT := -PI*.5-.61+TAU
const WOUND_ARC := EXIT - ENTRY
# The winding must be outside the paper cap, not hidden under its 66px face.
const RADIUS := 79.0

static func contact(unwound:float)->Vector2:
    return PIVOT+Vector2.from_angle(maxf(ENTRY,EXIT-unwound))*RADIUS

static func rest_tip(unwound:float)->Vector2:
    var angle:=maxf(ENTRY,EXIT-unwound)
    return contact(unwound)+Vector2.from_angle(angle+PI*.5)*175.0

static func loose_path(tip:Vector2,unwound:float,slack:float=0.0,grip:Variant=null)->PackedVector2Array:
    var start:=contact(unwound)
    var held:Vector2=tip if grip==null else Vector2(grip)
    var tangent:=Vector2.from_angle(maxf(ENTRY,EXIT-unwound)+PI*.5)
    var control:=start+tangent*minf(130.0,start.distance_to(held)*.45)
    control.y+=minf(25.0,start.distance_to(held)*.12)*slack
    var points:=PackedVector2Array()
    _curve(points,start,control,held,36)
    if grip!=null:_curve(points,held,held.lerp(tip,.5),tip,12)
    return points

static func draw_on(canvas:Control,atlas:Texture2D,paper:Texture2D,tip:Vector2,unwound:float,slip:float,opacity:float,released_slack:float,grip:Variant=null)->void:
    if not atlas or opacity<=0.0:return
    var tint:=Color(1,1,1,opacity)
    # Restore narrow strips from the adjacent original paper, including the
    # antialiasing outside the extracted cord mask. Source artwork stays intact.
    _restore(canvas,paper,Vector2(737,797),Vector2(731,856),Vector2(737,949),Vector2(-24,0),tint)
    _restore(canvas,paper,Vector2(800,794),Vector2(818,868),Vector2(804,949),Vector2(24,0),tint)
    _restore(canvas,paper,Vector2(832,747),Vector2(941,760),Vector2(1046,824),Vector2(0,-24),tint)
    var path:=PackedVector2Array()
    var entry:=PIVOT+Vector2.from_angle(ENTRY)*RADIUS
    _curve(path,Vector2(800,794),Vector2(818,873),entry,16)
    var exit_angle:=maxf(ENTRY,EXIT-unwound)
    for i in range(1,49):
        path.append(PIVOT+Vector2.from_angle(lerpf(ENTRY,exit_angle,float(i)/48.0))*RADIUS)
    path.append_array(loose_path(tip,unwound,released_slack,grip))
    if slip>0:
        for i in path.size():path[i]+=Vector2(60,-100)*slip*float(i)/path.size()
        tint.a*=1.0-slip
    _ribbon(canvas,atlas,path,tint)

static func _restore(canvas:Control,paper:Texture2D,a:Vector2,b:Vector2,c:Vector2,offset:Vector2,tint:Color)->void:
    var points:=PackedVector2Array()
    var uvs:=PackedVector2Array()
    for side in [-1.0,1.0]:
        for i in range(33):
            var t:=float(i if side<0 else 32-i)/32.0
            var center:=a.lerp(b,t).lerp(b.lerp(c,t),t)
            var normal:Vector2=(b-a).lerp(c-b,t).normalized().orthogonal()
            var point:Vector2=center+normal*10.0*side
            points.append(point)
            uvs.append((point+offset)/paper.get_size())
    canvas.draw_polygon(points,PackedColorArray([tint]),uvs,paper)

static func _curve(path:PackedVector2Array,a:Vector2,b:Vector2,c:Vector2,count:int)->void:
    for i in range(count+1):
        var t:=float(i)/count
        path.append(a.lerp(b,t).lerp(b.lerp(c,t),t))

static func _ribbon(canvas:Control,atlas:Texture2D,path:PackedVector2Array,tint:Color)->void:
    for i in range(1,path.size()):
        var a:=path[i-1]
        var b:=path[i]
        if a.distance_squared_to(b)<.01:continue
        var normal:Vector2=(b-a).normalized().orthogonal()*10.0
        var t0:=float(i-1)/(path.size()-1)
        var t1:=float(i)/(path.size()-1)
        var source_a:=_source(t0)
        var source_b:=_source(t1)
        var source_normal:Vector2=(source_b-source_a).normalized().orthogonal()*10.0
        var points:=PackedVector2Array([a-normal,a+normal,b+normal,b-normal])
        var uv:=PackedVector2Array([(source_a-source_normal)/atlas.get_size(),(source_a+source_normal)/atlas.get_size(),(source_b+source_normal)/atlas.get_size(),(source_b-source_normal)/atlas.get_size()])
        canvas.draw_primitive(points,PackedColorArray([tint]),uv,atlas)

static func _source(t:float)->Vector2:
    var a:=Vector2(446,10)
    var b:=Vector2(555,23)
    var c:=Vector2(660,87)
    return a.lerp(b,t).lerp(b.lerp(c,t),t)
