extends RefCounted
## Pixel coordinates on Grandma's supplied 1500 x 1500 closed envelope.
const PIVOT := Vector2(769,750)
const LOWER_STUD := Vector2(769,990)
const TAIL_START := Vector2(832,747)
const TAIL_CONTROL := Vector2(941,760)
const TAIL_END := Vector2(1046,824)
const EXIT := -0.0475831 # Direction from the upper stud to the painted tail.
const WOUND_ARC := TAU-1.22
const ENTRY := EXIT-WOUND_ARC
const RADIUS := 63.0

static func contact(unwound:float)->Vector2:
    var angle:=clampf(unwound,0.0,WOUND_ARC)
    var spoke:=TAIL_START-PIVOT
    var rotated:=spoke.rotated(-angle)
    return PIVOT+Vector2(rotated.x,rotated.y*.85)+Vector2(0,spoke.y*.15)

static func rest_tip(unwound:float)->Vector2:
    var contact_point:=contact(unwound)
    var tip:=contact_point+(TAIL_END-TAIL_START).rotated(-unwound)
    # A released end stays on the paper and outside the second paper face.
    if ((tip-LOWER_STUD)/Vector2(85,78)).length_squared()<1.0:
        tip.x=LOWER_STUD.x+85.0 if tip.x>=LOWER_STUD.x else LOWER_STUD.x-85.0
    return tip.clamp(Vector2(236,585),Vector2(1264,1217))

static func loose_path(tip:Vector2,unwound:float,slack:float=0.0,grip:Variant=null)->PackedVector2Array:
    var start:=contact(unwound)
    var held:Vector2=tip if grip==null else Vector2(grip)
    var tangent:=(TAIL_CONTROL-TAIL_START).normalized().rotated(-unwound)
    var reach:=start.distance_to(held)
    var control:=start+tangent*minf(TAIL_CONTROL.distance_to(TAIL_START),reach*.55)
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
    # While tied the supplied image is the complete drawing, including both
    # straight strands and the free end emerging from the upper button.
    if is_zero_approx(unwound) and tip.is_equal_approx(TAIL_END) and grip==null and is_zero_approx(slip):
        return
    # Only the free end lifts. The doubled cord between the studs stays seated
    # beneath both paper faces until the flap opens.
    _restore(canvas,paper,TAIL_START,TAIL_CONTROL,TAIL_END,Vector2(0,-24),tint)
    var path:=loose_path(tip,unwound,released_slack,grip)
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
