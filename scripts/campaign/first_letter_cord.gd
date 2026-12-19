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
    # The first pickup must stay on the brush stroke of the supplied tail.
    var control:=TAIL_CONTROL if start.is_equal_approx(TAIL_START) and tip.is_equal_approx(TAIL_END) else start+chord*.47+chord.orthogonal()*.108
    var points:=PackedVector2Array()
    # The paper cap hides the windings. Follow the shallow original ink curve
    # with one visible tail, throughout both turns.
    for i in range(SAMPLES+1):
        var t:=float(i)/SAMPLES
        points.append(start.lerp(control,t).lerp(control.lerp(tip,t),t))
    return points

# Two superposed turns follow the supplied ink at both sides. Only
# the ends are covered by the cardboard discs. The winding can be
# followed from either side of the overlapping tail.
static func _loop(width:float)->PackedVector2Array:
    var line:=PackedVector2Array()
    for i in 21:
        var t:=float(i)/20.0
        line.append(PIVOT+Vector2(width+6.0*sin(PI*t),240.0*t))
    for i in range(1,17):line.append(LOWER_STUD+Vector2.from_angle(PI*i/16.0)*width)
    for i in range(1,21):line.append(LOWER_STUD-Vector2(width,240.0*i/20.0))
    for i in range(1,17):line.append(PIVOT+Vector2.from_angle(PI+PI*i/16.0)*width)
    return line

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

static var inner_leg:=_loop(33.0)
static var outer_leg:=_loop(37.0)
# The tied end passes under the top disc to the centre rivet.
static var anchor:=PackedVector2Array([PIVOT,PIVOT+Vector2(0,-24)])
static var wrapped_length:=path_length(anchor)+anchor[-1].distance_to(inner_leg[0])+path_length(inner_leg)+path_length(outer_leg)+4.0+(TAIL_START-outer_leg[-1]).length()

static func fastened_path(unwound:float,reverse:bool=false)->PackedVector2Array:
    var path:=inner_leg.duplicate()
    var outer:=outer_leg.duplicate()
    if reverse:
        path.reverse()
        outer.reverse()
    path=anchor+path
    path.append_array(outer)
    path.append(TAIL_START)
    var left:=clampf(1.0-unwound/WOUND_ARC,0.0,1.0)
    return _remaining_leg(path,left)

# The freed cord follows the side from which it was lifted.
# Do not derive its bend from the direction of the chord. The chord turns
# through 180 degrees when the fingers cross the last point of contact.
static func _lay_thread(a:Vector2,b:Vector2,length:float,prior:PackedVector2Array,turn:float=0.0)->PackedVector2Array:
    var span:=a.distance_to(b)
    var step:=(b-a)/SAMPLES
    var points:=PackedVector2Array([a])
    for i in range(1,SAMPLES):points.append(a+step*i)
    points.append(b)
    if length<=span+.002:return points
    var move_a:=Vector2.ZERO
    var move_b:=Vector2.ZERO
    var carry:=0.0
    if prior.size()==points.size():
        move_a=a-prior[0]
        move_b=b-prior[-1]
        var motion:=move_a.length()+move_b.length()
        if motion<.0001 and absf(path_length(prior)-length)<.03:return prior.duplicate()
        carry=exp(-motion/maxf(14.0,(length-span)*.16))
    var center:=(a+b)*.5
    # The upper turn comes off on the left for one winding sense and
    # the right for the other. Leave the released coil on that side.
    var left:=turn>0.0
    var angle:=lerpf(-.52,-PI-.24,smoothstep(.12,2.30,turn)) if left else .30
    var rest:=Vector2.from_angle(angle)
    var blank:=(PIVOT+LOWER_STUD)*.5+Vector2(-345 if left else 345,92)
    var spread:=smoothstep(480.0,1280.0,length)
    var along:=rest.lerp(center.direction_to(blank),spread).normalized()
    if along.is_zero_approx():along=rest
    var side:=along.orthogonal()*(-1.0 if left else 1.0)
    # On the return run the last fastened leg comes down from the top
    # stud. Let the loose end leave sideways before turning upwards.
    # Without this extra room it doubles back into a tiny hook.
    var return_side:=(a.x-PIVOT.x)*(1.0 if left else -1.0)
    var along_run:=smoothstep(PIVOT.y-28.0,PIVOT.y+60.0,a.y)*(1.0-smoothstep(LOWER_STUD.y-56.0,LOWER_STUD.y+22.0,a.y))
    var room:=smoothstep(4.0,30.0,return_side)*along_run
    var offsets:=PackedVector2Array([Vector2.ZERO])
    # Friction carries material through consecutive frames. Only the fibres
    # near the hand and at the release point move with their respective end.
    for i in range(1,SAMPLES):
        var t:=i/float(SAMPLES)
        var phase:=TAU*t
        var bow:=along*(1.0-cos(phase))*.5+side*sin(phase)*.475
        var peel:=room*(1.0-smoothstep(0.0,.36,t))
        bow=bow.lerp(along*sin(phase)*.45+along*(1.0-cos(phase))*.30,peel)
        var at:=a.lerp(b,t)+bow*(length/PI)
        if carry>0.0:
            var old:=prior[i]+move_a*(1.0-smoothstep(0.0,.38,t))+move_b*smoothstep(.62,1.0,t)
            at=at.lerp(old,carry)
        offsets.append(at-points[i])
    offsets.append(Vector2.ZERO)
    var segments:=PackedVector2Array()
    for i in SAMPLES:segments.append(offsets[i+1]-offsets[i])
    _fit_bow(points,offsets,segments,length)
    _relax_kink(points,length)
    if prior.size()==points.size() and span<length*.97:
        # The hand may change sides faster than the length on the paper can
        # turn. Carry the old lay along first, then spread the turn locally.
        var travel:=.70*(move_a.length()+move_b.length())+2.0
        var drift:=points[SAMPLES>>1].distance_to(prior[SAMPLES>>1])
        if drift>travel:
            for i in range(1,SAMPLES):
                var old:=prior[i]+move_a.lerp(move_b,float(i)/SAMPLES)
                points[i]=old.lerp(points[i],travel/drift)
            _restore_length(points,length)
    # A waxed string resists a tight bend even if the hand moves slowly.
    # Spread the turn through neighbouring links, as in the original
    # lifted tail. Neither the contact point nor the grip may move.
    _distribute_turn(points,length)
    return points

static func _distribute_turn(line:PackedVector2Array,length:float)->void:
    # Share the sharp turn between adjacent links. Both endpoints stay
    # pinned. Distribute the residual error in proportion to material length.
    for iteration in 14:
        var link:=PackedVector2Array()
        var angles:=PackedFloat32Array()
        var peak:=0.0
        for i in SAMPLES:
            link.append(line[i+1]-line[i])
            if i>0:
                var turn:=link[i-1].angle_to(link[i])
                angles.append(turn)
                peak=maxf(peak,absf(turn))
        if peak<.36:return
        for i in angles.size():
            if absf(angles[i])<.18:continue
            link[i]=link[i].rotated(.27*angles[i])
            link[i+1]=link[i+1].rotated(-.27*angles[i])
        var error:=line[0]-line[-1]
        for segment in link:error+=segment
        for i in range(SAMPLES-1):
            line[i+1]=line[i]+link[i]-error*(link[i].length()/length)
        _restore_length(line,length)
    _relax_kink(line,length)

static func _fit_bow(points:PackedVector2Array,offset:PackedVector2Array,segments:PackedVector2Array,length:float)->void:
    var start:=points[0]
    var step:=(points[-1]-start)/segments.size()
    var low:=0.0
    var high:=8.0
    for iteration in 21:
        var scale:=(low+high)*.5
        var used:=0.0
        for segment in segments:used+=(step+segment*scale).length()
        if used<length:low=scale
        else:high=scale
    for i in range(1,segments.size()):
        points[i]=start+step*i+offset[i]*low

static func _loose_bend(start:Vector2,end:Vector2,length:float)->PackedVector2Array:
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
    return points

# Shorten a tight fold by spreading the bend across neighbouring fibres,
# then restore the material length without moving either end of the string.
static func _relax_kink(line:PackedVector2Array,length:float)->void:
    if not _has_fold(line):return
    var rest_arc:=_loose_bend(line[0],line[-1],length)
    # If the pull needs straightening, stay on the side already occupied by
    # the material. A fixed choice flips a whole loop as the end crosses it.
    var axis:=(line[-1]-line[0]).normalized().orthogonal()
    if (line[16]-line[0]).dot(axis)*(rest_arc[16]-line[0]).dot(axis)<0.0:
        for i in range(1,SAMPLES):
            rest_arc[i]-=2*axis*axis.dot(rest_arc[i]-line[0])
    for sweep in 10:
        if sweep>0 and not _has_fold(line):return
        if sweep==9:
            for i in range(1,SAMPLES):line[i]=rest_arc[i]
            return
        var before:=line[0]
        for i in range(1,SAMPLES):
            var pt:=line[i]
            line[i]=pt.lerp((before+line[i+1])*.5,.56)
            if sweep>=3:line[i]=line[i].lerp(rest_arc[i],.06*(sweep-2))
            before=pt
        _restore_length(line,length)

static func _has_fold(line:PackedVector2Array)->bool:
    for i in range(1,line.size()-1):
        var a:=line[i]-line[i-1]
        var b:=line[i+1]-line[i]
        if a.dot(b)<.82*a.length()*b.length():return true
    return false

static func _restore_length(line:PackedVector2Array,length:float)->void:
    var step:=(line[-1]-line[0])/SAMPLES
    var offsets:=PackedVector2Array([Vector2.ZERO])
    var segments:=PackedVector2Array()
    for i in range(1,SAMPLES+1):
        offsets.append(line[i]-line[0]-step*i)
        segments.append(offsets[-1]-offsets[-2])
    _fit_bow(line,offsets,segments,length)

# A pull bows the exposed bridge from the nearest stud. Pay for that
# curve by straightening the hidden part under that same disc. Never
# rotate or refit the slack already lying on the paper to round a corner.
static func _seat_pull(wrap:PackedVector2Array,fibre:PackedVector2Array)->void:
    if wrap.size()<4 or fibre.size()<2:return
    var at:=wrap[-1]
    var clearance:=minf(at.distance_to(PIVOT),at.distance_to(LOWER_STUD))
    if clearance<=51.0:return
    var pin:=wrap.size()-2
    while pin>0 and minf(wrap[pin].distance_to(PIVOT),wrap[pin].distance_to(LOWER_STUD))>40.0:
        pin-=1
    var center:=PIVOT if wrap[pin].distance_to(PIVOT)<41.0 else LOWER_STUD
    var entry:=pin
    while entry>0 and wrap[entry-1].distance_to(center)<48.0:entry-=1
    if entry+1>=pin:return
    var a:=wrap[pin]
    var run:=a.distance_to(at)
    var pull:=at.direction_to(fibre[1])
    if pull.is_zero_approx() or run<1.0:return
    var section:=wrap.slice(entry,pin+1)
    var budget:=path_length(wrap.slice(entry))
    var room:=budget-section[0].distance_to(a)-run
    var turn:=a.direction_to(at).angle_to(pull)
    if absf(turn)<.12 or room<1.0:return
    # A tangent arc has a real bend radius even on a nearly reversed
    # pull. A cubic with opposed handles can pinch into a sharp V here.
    var sign_turn:=signf(turn)
    var radial:=pull.orthogonal()*sign_turn
    var radius:=minf(minf(18.0,run*.36),room*.26)*smoothstep(51.0,72.0,clearance)
    if radius<.25:return
    var hub:=at-radial*radius
    var first:=(a-hub).angle()+sign_turn*acos(radius/a.distance_to(hub))
    var sweep:=fposmod(sign_turn*(radial.angle()-first),TAU)
    var steps:=maxi(2,ceili(sweep/.16))
    var bend:=PackedVector2Array([a])
    for i in steps:
        bend.append(hub+Vector2.from_angle(first+sign_turn*sweep*i/steps)*radius)
    bend.append(at)
    var target:=budget-path_length(bend)
    if target<section[0].distance_to(a):return
    var offset:=PackedVector2Array([Vector2.ZERO])
    var segments:=PackedVector2Array()
    for i in range(1,section.size()):
        offset.append(section[i]-section[0].lerp(a,i/float(section.size()-1)))
        segments.append(offset[-1]-offset[-2])
    _fit_bow(section,offset,segments,target)
    wrap.resize(entry)
    wrap.append_array(section)
    wrap.append_array(bend.slice(1))

static func draw_fastening(canvas:Control,atlas:Texture2D,paper:Texture2D,fastened:PackedVector2Array,opacity:float,thread_alpha:=1.0)->void:
    var tint:=Color(1,1,1,opacity)
    _restore(canvas,paper,TAIL_START-Vector2(4,1),TAIL_CONTROL,TAIL_END,Vector2(0,-24),tint)
    _restore(canvas,paper,Vector2(737,795),Vector2(731,873),Vector2(738,942),Vector2(-19,0),tint)
    _restore(canvas,paper,Vector2(800,795),Vector2(817,870),Vector2(805,942),Vector2(21,0),tint)
    # The original photo contains the cord. Leave the clean paper patches
    # opaque even when the player asks to release the remaining turns.
    if fastened.size()>1 and thread_alpha>0.0:
        _ribbon(canvas,atlas,fastened,Color(1,1,1,opacity*thread_alpha),false)

static var free_length:=path_length(loose_path(0.0))

# Retain the centreline already lying on the paper when the same cord is
# gripped at a different fibre. The split is by material distance, not index.
static func resample_grip(path:PackedVector2Array,distal:float)->PackedVector2Array:
    var held:=maxf(0.0,path_length(path)-distal)
    var points:=PackedVector2Array([path[0]])
    var j:=1
    var before:=0.0
    var part:=path[0].distance_to(path[1])
    for i in range(1,SAMPLES+1):
        var at:=held*i/SAMPLES
        while j+1<path.size() and before+part<at:
            before+=part
            j+=1
            part=path[j-1].distance_to(path[j])
        points.append(path[j-1].lerp(path[j],clampf((at-before)/maxf(.0001,part),0.0,1.0)))
    return points

static func feed(fastened:PackedVector2Array,goal:Vector2,tail:PackedVector2Array,prior:=PackedVector2Array(),reverse:bool=false)->PackedVector2Array:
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
    var last_fibre:=prior
    var trailing:=tail.size()>1 and prior.size()==SAMPLES+tail.size()
    if trailing:
        prior=prior.slice(0,SAMPLES+1)
    elif prior.size()>1 and (tail.size()>1 or prior.size()!=SAMPLES+1):
        prior=resample_grip(prior,distal)
    var turn:=paid*(WOUND_ARC/wrapped_length)*(-1.0 if reverse else 1.0)
    var fibre:=_lay_thread(start,held,reach,prior,turn)
    _seat_pull(fastened,fibre)
    # Beyond a pinch, each link trails the one in front of it. Rotating a
    # rigid tail by the full hand angle makes the tip whip across the seal.
    var direction:=Vector2.ZERO
    for i in range(1,tail.size()):
        var link:=tail[i]-tail[i-1]
        var previous:=last_fibre[SAMPLES+i] if trailing else tail[i]
        var to_last:=previous-fibre[-1]
        if i==1:
            # The hand can swivel at the pinch, but cannot wind the entire
            # free end rigidly around it. Damp the swivel over the first links.
            var tangent:=last_fibre[SAMPLES+1]-last_fibre[SAMPLES] if trailing else link
            direction=tangent.normalized()
        if not to_last.is_zero_approx():
            var limit:=.48 if i==1 else .29
            direction=direction.rotated(clampf(direction.angle_to(to_last),-limit,limit))
        if direction.is_zero_approx():direction=link.normalized()
        fibre.append(fibre[-1]+direction*link.length())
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
    if opacity<=0.0:return
    var shown:=visible_tip(fibres)
    var tint:=Color(1,1,1,opacity)
    _ribbon(canvas,atlas,shown,tint,true)
    # The held tip can pass over material lying on the paper. Give the
    # upper fibre its own soft edge at the crossing instead of a black knot.
    for i in range(shown.size()-1,2,-1):
        var start:=shown[i-1]
        var end:=shown[i]
        for j in range(1,i-1):
            var crossing=Geometry2D.segment_intersects_segment(start,end,shown[j-1],shown[j])
            if crossing==null:continue
            var a:Vector2=crossing.move_toward(start,10.0)
            var b:Vector2=crossing.move_toward(end,10.0)
            if a.distance_to(b)<3.0:continue
            canvas.draw_line(a,b,Color(.82,.67,.46,.66*opacity),10.5,true)
            _ribbon(canvas,atlas,PackedVector2Array([a,b]),tint,false)
            return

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

static func _ribbon(canvas:Control,atlas:Texture2D,path:PackedVector2Array,tint:Color,loose:bool)->void:
    if path.size()<2:return
    # Round the short straight facets at a tight bend without moving either
    # end. The simulation and picking still share the same fibre positions.
    var rounded:=PackedVector2Array([path[0]])
    for i in range(1,path.size()-1):
        var v:=path[i]
        var incoming:=v-path[i-1]
        var outgoing:=path[i+1]-v
        if absf(incoming.angle_to(outgoing))<.11:
            rounded.append(v)
            continue
        var reach:=minf(9.0,.46*minf(incoming.length(),outgoing.length()))
        var a:=v-incoming.normalized()*reach
        var b:=v+outgoing.normalized()*reach
        rounded.append(a)
        rounded.append(v.lerp((a+b)*.5,.5))
        rounded.append(b)
    rounded.append(path[-1])
    path=rounded
    # The atlas has a transparent fringe at both ends. Keep a continuous
    # dark core across the splice, with the original fibre laid above it.
    var ink:=Color("372718")
    ink.a=tint.a*.88
    canvas.draw_polyline(path,ink,4.2,true)
    canvas.draw_circle(path[0],2.55,ink,true,-1.0,true)
    canvas.draw_circle(path[-1],2.55,ink,true,-1.0,true)
    var mesh:=ribbon_mesh(path,atlas.get_size(),loose)
    var vertices:PackedVector2Array=mesh.vertices
    var uv:PackedVector2Array=mesh.uv
    for i in range(0,vertices.size()-2,2):
        canvas.draw_primitive(PackedVector2Array([vertices[i],vertices[i+1],vertices[i+3],vertices[i+2]]),PackedColorArray([tint]),PackedVector2Array([uv[i],uv[i+1],uv[i+3],uv[i+2]]),atlas)

static func ribbon_mesh(path:PackedVector2Array,atlas_size:Vector2,loose:bool=true)->Dictionary:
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
        # Sample the middle of the ink at a join. Only the real free tip tapers.
        var t:float=lerpf(.12,.976 if loose else .86,lengths[i]/lengths[-1])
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
