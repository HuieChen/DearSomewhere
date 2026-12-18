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

static func rest_point(tip:Vector2)->Vector2:
    # Both caps are on the envelope. The loose end lies on top of them.
    # Only bring back a tip that would be out of reach beyond the paper.
    return tip.clamp(Vector2(245,585),Vector2(1255,1217))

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

# Trace the two dark legs on the supplied photograph. They meet underneath
# the lower stud, so the free end can peel one leg and then the other.
static func _bridge(left:bool)->PackedVector2Array:
    var leg:=PackedVector2Array()
    var start:=Vector2(737,798) if left else Vector2(805,939)
    var middle:=Vector2(732,872) if left else Vector2(816,869)
    var end:=Vector2(738,939) if left else Vector2(800,798)
    leg.append(Vector2(738,757) if left else LOWER_STUD)
    for i in 21:
        var t:=i/20.0
        leg.append(start.lerp(middle,t).lerp(middle.lerp(end,t),t))
    if not left:leg.append(Vector2(807,767))
    leg.append(LOWER_STUD if left else TAIL_START)
    return leg

static func path_length(path:PackedVector2Array)->float:
    var length:=0.0
    for i in range(1,path.size()):length+=path[i].distance_to(path[i-1])
    return length

static func _remaining_leg(leg:PackedVector2Array,fraction:float)->PackedVector2Array:
    var kept:=PackedVector2Array([leg[0]])
    var remaining:=path_length(leg)*fraction
    for i in range(1,leg.size()):
        var span:=leg[i-1].distance_to(leg[i])
        if remaining>=span:
            kept.append(leg[i])
            remaining-=span
        else:
            if remaining>.001:kept.append(leg[i-1].lerp(leg[i],remaining/span))
            break
    return kept

static var inner_leg:=_bridge(true)
static var outer_leg:=_bridge(false)
static var wrapped_length:=path_length(inner_leg)+path_length(outer_leg)

static func fastened_path(unwound:float)->PackedVector2Array:
    var path:=_remaining_leg(inner_leg,wound_angle(1,unwound)/TAU)
    if unwound<TAU:
        var outer:=_remaining_leg(outer_leg,wound_angle(0,unwound)/TAU)
        outer.remove_at(0)
        path.append_array(outer)
    return path

static func _loose_bend(start:Vector2,end:Vector2,length:float,prior:=PackedVector2Array())->PackedVector2Array:
    # An open arc of equal links. Solve the chord of the rendered polygon,
    # not its ideal circle, so the ink cannot stretch or switch sides.
    var chord:=end-start
    var span:=chord.length()
    var points:=PackedVector2Array([start])
    if length<=span+.002:
        for i in range(1,SAMPLES+1):points.append(start.lerp(end,float(i)/SAMPLES))
        return points
    var low:=0.0
    var high:=PI
    for iteration in 20:
        var half:=(low+high)*.5
        if length*sin(half)>span*SAMPLES*sin(half/SAMPLES):low=half
        else:high=half
    var link:=Vector2.from_angle(chord.angle()+low*(1.0-1.0/SAMPLES))*(length/SAMPLES)
    for i in range(1,SAMPLES):
        points.append(points[-1]+link)
        link=link.rotated(-2.0*low/SAMPLES)
    points.append(end)
    if span<length*.35 and prior.size()==points.size():
        _steady_loop(points,prior,length)
    return points

static func _steady_loop(points:PackedVector2Array,prior:PackedVector2Array,length:float)->void:
    # At a nearly closed loop the chord may rotate by half a turn in one
    # pixel. Keep the bend following the previous ink, leaving both ends
    # exactly where the fastener and the hand put them.
    var start:=points[0]
    var end:=points[-1]
    var old_bend:=prior[SAMPLES>>1]-(prior[0]+prior[-1])*.5
    var bend:=points[SAMPLES>>1]-(start+end)*.5
    var travel:=start.distance_to(prior[0])+end.distance_to(prior[-1])
    # Bound the sweep by hand travel, independent of mouse packet rate.
    var limit:=12.0*travel/length
    var swing:=old_bend.angle_to(bend)
    if absf(swing)<=limit or old_bend.is_zero_approx():return
    var correction:=clampf(swing,-limit,limit)-swing
    correction*=1.0-smoothstep(.16,.35,start.distance_to(end)/length)
    # Rotate only the offsets from the chord. Solve for one common scale
    # so that the resulting ink still uses exactly the paid-out length.
    var step:=(end-start)/SAMPLES
    var offsets:=PackedVector2Array()
    for i in SAMPLES:
        offsets.append((points[i+1]-points[i]-step).rotated(correction))
    var low:=0.0
    var high:=2.0
    for iteration in 17:
        var scale:=(low+high)*.5
        var used:=0.0
        for offset in offsets:used+=(step+offset*scale).length()
        if used<length:low=scale
        else:high=scale
    for i in range(1,SAMPLES):
        points[i]=points[i-1]+step+offsets[i-1]*low

static func draw_fastening(canvas:Control,atlas:Texture2D,paper:Texture2D,fastened:PackedVector2Array,opacity:float)->void:
    var tint:=Color(1,1,1,opacity)
    _restore(canvas,paper,TAIL_START-Vector2(4,1),TAIL_CONTROL,TAIL_END,Vector2(0,-24),tint)
    _restore(canvas,paper,Vector2(737,795),Vector2(731,873),Vector2(738,942),Vector2(-19,0),tint)
    _restore(canvas,paper,Vector2(800,795),Vector2(817,870),Vector2(805,942),Vector2(21,0),tint)
    if fastened.size()>1:_ribbon(canvas,atlas,fastened,tint)

static var free_length:=path_length(loose_path(0.0))

static func feed(fastened:PackedVector2Array,goal:Vector2,tail:PackedVector2Array,spin:float,prior:=PackedVector2Array())->PackedVector2Array:
    # Reserve the material beyond the fingers first. Only the remaining
    # length between the last wrap and the fingers limits the grip.
    var start:=fastened[-1]
    var paid:=maxf(0.0,wrapped_length-path_length(fastened))
    var total:=free_length+paid
    var distal:=path_length(tail)
    if distal>total:
        tail=_remaining_leg(tail,total/distal)
        distal=path_length(tail)
    var reach:=maxf(0.0,total-distal)
    var held:=start+(goal-start).limit_length(reach)
    # A straight pull on the tied end stops at the original painted tip.
    if paid<.002 and distal<.001 and (goal-PIVOT).length()>(TAIL_END-PIVOT).length():
        held=start+(PIVOT+(goal-PIVOT).limit_length((TAIL_END-PIVOT).length())-start).limit_length(reach)
    # A mid-strand grip has a second, free section beyond the fingers.
    if tail.size()>1:
        prior=prior.slice(0,SAMPLES+1) if prior.size()==SAMPLES+tail.size() else PackedVector2Array()
    var fibre:=_loose_bend(start,held,reach,prior)
    for i in range(1,tail.size()):
        fibre.append(held+(tail[i]-tail[0]).rotated(spin))
    return fibre

static func visible_tip(fibres:PackedVector2Array)->PackedVector2Array:
    # Only the attachment is behind the paper button. The lifted end may
    # pass over either button while the player is holding it.
    for stud:Vector2 in [PIVOT,LOWER_STUD]:
        var radius:=Vector2(61,56)
        if ((fibres[0]-stud)/radius).length_squared()>=1.0:continue
        var outer:=1
        while outer<fibres.size() and ((fibres[outer]-stud)/radius).length_squared()<1.0:outer+=1
        if outer<fibres.size():
            var inside:=fibres[outer-1]
            var outside:=fibres[outer]
            for _iteration in 7:
                var mid:=(inside+outside)*.5
                if ((mid-stud)/radius).length_squared()<1.0:inside=mid
                else:outside=mid
            fibres=fibres.slice(outer)
            fibres.insert(0,outside)
        break
    return fibres

static func draw_loose(canvas:Control,atlas:Texture2D,fibres:PackedVector2Array,opacity:float)->void:
    if opacity>0.0:_ribbon(canvas,atlas,visible_tip(fibres),Color(1,1,1,opacity))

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
    if path.size()<2:return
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
