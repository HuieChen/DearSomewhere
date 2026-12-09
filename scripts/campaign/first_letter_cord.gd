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
    var reach:=start.distance_to(held)
    var control:=start+tangent*minf(130.0,reach*.45)
    control.y+=minf(25.0,reach*.12)*slack
    var points:=PackedVector2Array()
    if grip!=null and held.distance_to(tip)>1.0:
        # The strand passes through the fingers without a corner. Both sides
        # share the tail's tangent; the actual grabbed fibre stays under hand.
        var tail:Vector2=(tip-held).normalized()
        var handle:=minf(held.distance_to(tip)*.45,reach*.3)
        for i in range(37):
            var t:=float(i)/36.0
            points.append(start.bezier_interpolate(control,held-tail*handle,held,t))
        _curve(points,held,held.lerp(tip,.5),tip,12)
    else:
        _curve(points,start,control,held,36)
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
    var mesh:=ribbon_mesh(path,atlas.get_size())
    var vertices:PackedVector2Array=mesh.vertices
    var uv:PackedVector2Array=mesh.uv
    for i in range(0,vertices.size()-2,2):
        canvas.draw_primitive(PackedVector2Array([vertices[i],vertices[i+1],vertices[i+3],vertices[i+2]]),PackedColorArray([tint]),PackedVector2Array([uv[i],uv[i+1],uv[i+3],uv[i+2]]),atlas)

static func ribbon_mesh(path:PackedVector2Array,atlas_size:Vector2)->Dictionary:
    var line:=PackedVector2Array()
    var lengths:=PackedFloat32Array([0.0])
    for point in path:
        if not line.is_empty() and point.distance_squared_to(line[-1])<.04:continue
        if not line.is_empty():lengths.append(lengths[-1]+point.distance_to(line[-1]))
        line.append(point)
    var vertices:=PackedVector2Array()
    var uv:=PackedVector2Array()
    if line.size()<2:return {"vertices":vertices,"uv":uv}
    for i in line.size():
        var before:Vector2=(line[i]-line[maxi(0,i-1)]).normalized()
        var after:Vector2=(line[mini(i+1,line.size()-1)]-line[i]).normalized()
        var direction:Vector2=(before+after).normalized()
        if direction.is_zero_approx():direction=after if not after.is_zero_approx() else before
        # Shared vertices close the join. Bounded normals avoid miter spikes
        # when the loose end doubles back beside a button.
        var normal:=direction.orthogonal()*10.0
        var t:float=lengths[i]/lengths[-1]
        var sample:=_source(t)
        var source_normal:Vector2=Vector2(109,13).lerp(Vector2(105,64),t).normalized().orthogonal()*10.0
        vertices.append_array(PackedVector2Array([line[i]-normal,line[i]+normal]))
        uv.append_array(PackedVector2Array([(sample-source_normal)/atlas_size,(sample+source_normal)/atlas_size]))
    return {"vertices":vertices,"uv":uv}

static func _source(t:float)->Vector2:
    var a:=Vector2(446,10)
    var b:=Vector2(555,23)
    var c:=Vector2(660,87)
    return a.lerp(b,t).lerp(b.lerp(c,t),t)
