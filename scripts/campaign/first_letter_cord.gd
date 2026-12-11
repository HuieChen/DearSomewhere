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
const SAMPLES := 32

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
    var tail:=_tail_vector(unwound,bias)
    return _on_paper(contact(unwound)+tail)

static func _paid_out(unwound:float)->float:
    return minf(unwound,TAU)*RADIUS+maxf(unwound-TAU,0.0)*INNER_RADIUS

static func _tail_vector(unwound:float,bias:float)->Vector2:
    var original:=TAIL_END-TAIL_START
    return original.rotated(bias-unwound)*(1.0+_paid_out(unwound)*.115/original.length())

static func _on_paper(point:Vector2)->Vector2:
    # The loose end folds onto the paper before it can cut across the second
    # fastener. Ease into that limit so the tip never jumps to its far side.
    var lower:=maxf(0.0,point.y-864.0)
    point.y-=lower*lower/(lower+40.0)
    var upper:=maxf(0.0,590.0-point.y)
    point.y+=upper*upper/(upper+39.0)
    return point

static func resting_bias(unwound:float,current:float)->float:
    # Keep the free tip on the paper and clear of the lower fastener.
    for step in 37:
        for sign_value:float in [1.0,-1.0]:
            var angle:=current+sign_value*deg_to_rad(5.0*step)
            var tip:=tip_at(unwound,angle)
            if Rect2(235,575,1025,650).has_point(tip) and ((tip-LOWER_STUD)/Vector2(87,80)).length_squared()>1.0:
                return angle
    return current

static func loose_path(unwound:float,bias:float=0.0)->PackedVector2Array:
    return _curve(contact(unwound),tip_at(unwound,bias))

static func laid_down(lifted:PackedVector2Array)->PackedVector2Array:
    # Keep a reachable end where the player left it. Only tuck it back when
    # it would rest on the cap, outside the sheet, or across the lower stud.
    var ray:=lifted[-1]-PIVOT
    var tip:=PIVOT+ray.normalized()*maxf(ray.length(),106.0)
    tip.y=clampf(tip.y,575.0,904.0)
    return _curve(lifted[0],tip)

static func _curve(start:Vector2,tip:Vector2)->PackedVector2Array:
    var chord:=tip-start
    var control:=start+chord*.47-chord.orthogonal()*.108
    var points:=PackedVector2Array()
    # The paper cap hides the windings. Follow the shallow original ink curve
    # with one visible tail, throughout both turns.
    for i in range(SAMPLES+1):
        var t:=float(i)/SAMPLES
        points.append(start.lerp(control,t).lerp(control.lerp(tip,t),t))
    return points

static func held_path(original:PackedVector2Array,grip_index:int,target:Vector2,limit:float)->PackedVector2Array:
    # The paper only constrains a resting end. Rotate the exit on the stud
    # and fit the lifted section to the finger without curling it back on itself.
    var grip:=original[grip_index]-PIVOT
    var turn:=grip.angle_to(target)
    var held:=PIVOT+target.normalized()*clampf(target.length(),minf(RADIUS+6.0,limit),limit)
    var start:=PIVOT+(original[0]-PIVOT).rotated(turn)
    var span:=original[grip_index]-original[0]
    var angle:=span.angle_to(held-start)
    var ratio:=held.distance_to(start)/maxf(span.length(),.001)
    var path:=PackedVector2Array()
    for i in grip_index:
        path.append(start+(original[i]-original[0]).rotated(angle)*ratio)
    # Grabbing the middle must not shorten the remaining free tip.
    for i in range(grip_index,original.size()):
        path.append(held+(original[i]-original[grip_index]).rotated(turn))
    return path

static func draw_on(canvas:Control,atlas:Texture2D,paper:Texture2D,free:PackedVector2Array,slip:float,opacity:float)->void:
    if not atlas or opacity<=0.0:return
    var tint:=Color(1,1,1,opacity)
    _restore(canvas,paper,TAIL_START-Vector2(4,1),TAIL_CONTROL,TAIL_END,Vector2(0,-24),tint)
    tint.a*=1.0-slip
    # The remaining cord length sits underneath the solid paper cap. The
    # stock art already shows both fixed strands between the fastenings.
    if free.is_empty():return
    var painted:=free.duplicate()
    # The cap is narrower vertically than the winding radius. Start the ink
    # behind the cap so its edge always meets the strand as the exit rotates.
    painted.insert(0,PIVOT+(free[0]-PIVOT).normalized()*48.0)
    _ribbon(canvas,atlas,painted,tint)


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
