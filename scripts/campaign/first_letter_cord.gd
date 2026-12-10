extends RefCounted
## Pixel coordinates on Grandma's supplied 1500 x 1500 closed envelope.
const PIVOT := Vector2(769,750)
const LOWER_STUD := Vector2(769,990)
const TAIL_START := Vector2(832,747)
const TAIL_CONTROL := Vector2(941,760)
const TAIL_END := Vector2(1046,824)
const WOUND_ARC := 2.0 * TAU
const RADIUS := 63.071388 # Distance between the painted upper stud and its exit.
const INNER_RADIUS := 59.0

static func wound_angle(turn:int,unwound:float)->float:
    return TAU-clampf(unwound-turn*TAU,0.0,TAU)

static func _on_rim(radius:float,angle:float)->Vector2:
    if radius==RADIUS:return PIVOT+(TAIL_START-PIVOT).rotated(angle)
    var spoke:=(TAIL_START-PIVOT).normalized()*radius
    return TAIL_START-spoke+spoke.rotated(angle)

static func contact(unwound:float)->Vector2:
    var turn:=0 if unwound<TAU else 1
    return _on_rim(RADIUS if turn==0 else INNER_RADIUS,wound_angle(turn,unwound))

static func tip_at(unwound:float,bias:float=0.0)->Vector2:
    return contact(unwound)+(TAIL_END-TAIL_START).rotated(bias-unwound)

static func resting_bias(unwound:float,current:float)->float:
    # Rotate the unchanged tail just far enough to park it clear of the caps
    # and paper edge. It never stretches, including during the short settle.
    for step in 37:
        for sign_value:float in [1.0,-1.0]:
            var angle:=current+sign_value*deg_to_rad(5.0*step)
            var tip:=tip_at(unwound,angle)
            if Rect2(235,575,1025,650).has_point(tip) and ((tip-LOWER_STUD)/Vector2(87,80)).length_squared()>1.0:
                return angle
    return current

static func loose_path(unwound:float,bias:float=0.0)->PackedVector2Array:
    var start:=contact(unwound)
    var control:=start+(TAIL_CONTROL-TAIL_START).rotated(bias-unwound)
    var points:=PackedVector2Array()
    _curve(points,start,control,tip_at(unwound,bias),36)
    return points

static func _released_bight(turn:int,length:float)->PackedVector2Array:
    # The newly freed material lies back on the paper. Divide the smooth,
    # closed curve by its measured length before feeding cord into it.
    var bottom:=Vector2(78,130) if turn==0 else Vector2(22,151)
    var side:=Vector2(48,-10) if turn==0 else Vector2(43,4)
    var shape:=PackedVector2Array()
    for i in 33:
        var t:=i/16.0
        if i<=16:
            shape.append(Vector2.ZERO.bezier_interpolate(side,bottom+side*.75,bottom,t))
        else:
            shape.append(bottom.bezier_interpolate(bottom-side*.75,-side*.45,Vector2.ZERO,t-1.0))
    var perimeter:=0.0
    for i in range(1,shape.size()):perimeter+=shape[i-1].distance_to(shape[i])
    for i in shape.size():shape[i]=TAIL_START+shape[i]*(length/perimeter)
    return shape

static func fastening_path(unwound:float,bias:float=0.0)->PackedVector2Array:
    var path:=PackedVector2Array()
    for turn in 2:
        var radius:=RADIUS if turn==0 else INNER_RADIUS
        var paid_out:=(TAU-wound_angle(turn,unwound))*radius
        if paid_out>.001:path.append_array(_released_bight(turn,paid_out))
    # Both wraps meet under the paper button. The outer one pays out first.
    for turn:int in [1,0]:
        var angle:=wound_angle(turn,unwound)
        if angle<=0.0:continue
        var steps:=maxi(1,ceili(angle*12.0))
        for i in range(steps+1):
            path.append(_on_rim(RADIUS if turn==0 else INNER_RADIUS,angle*i/steps))
    path.append_array(loose_path(unwound,bias))
    return path

static func draw_on(canvas:Control,atlas:Texture2D,paper:Texture2D,unwound:float,bias:float,slip:float,opacity:float)->void:
    if not atlas or opacity<=0.0:return
    var tint:=Color(1,1,1,opacity)
    _restore(canvas,paper,TAIL_START,TAIL_CONTROL,TAIL_END,Vector2(0,-24),tint)
    tint.a*=1.0-slip
    _ribbon(canvas,atlas,fastening_path(unwound,bias),tint)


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
