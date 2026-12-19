extends RefCounted
## One length of twine, measured in the supplied 1500 px photograph.
const PIVOT := Vector2(769,750)
const LOWER_STUD := Vector2(769,990)
const TAIL_START := Vector2(832,747)
const TAIL_CONTROL := Vector2(941,760)
const TAIL_END := Vector2(1046,824)
const WOUND_ARC := TAU*2.0
const SAMPLES := 32
const SPAN := 240.0
const TURN := 110.0
const TRACK := PI*TURN+SPAN
const INSIDE := 33.0
const OUTSIDE := 44.0

static func path_length(path:PackedVector2Array)->float:
    var length:=0.0
    for i in range(1,path.size()):length+=path[i].distance_to(path[i-1])
    return length

static func rest_point(point:Vector2)->Vector2:
    return point.clamp(Vector2(245,585),Vector2(1255,1217))

static func _start()->PackedVector2Array:
    var points:=PackedVector2Array()
    for i in SAMPLES+1:
        var t:=float(i)/SAMPLES
        points.append(TAIL_START.lerp(TAIL_CONTROL,t).lerp(TAIL_CONTROL.lerp(TAIL_END,t),t))
    return points

static var original:=_start()
static var free_length:=path_length(original)

# Advance contact with the hand. The two straight runs pay out one pixel
# per pixel of travel. At a button only the thread around its neck is freed.
# Working from the free end makes either direction a mirror in time.
static func _bearing(distance:float,r:float,back:bool)->Vector2:
    var at:=fposmod(-distance if back else distance,2.0*TRACK)
    if at<TRACK-SPAN:return PIVOT+Vector2.from_angle(-at/TURN)*r
    if at<TRACK:return LOWER_STUD+Vector2(-r,at-TRACK)
    if at<2.0*TRACK-SPAN:return LOWER_STUD+Vector2.from_angle(PI-(at-TRACK)/TURN)*r
    return PIVOT+Vector2(r,2.0*TRACK-at)

static func _seat(path:PackedVector2Array,r:float,progress:float,back:bool)->void:
    # Exact tangency samples on both ends of each straight. Ease the change
    # between turns beneath the top cap, where it cannot make a visible step.
    var start:=PIVOT+Vector2.RIGHT*r
    var edge:float=SPAN if back else TRACK-SPAN
    var distance:=progress*TRACK/PI
    path.append(start)
    for section in 4:
        var top:=2.0*TRACK-(section>>1)*TRACK
        if section%2:top-=TRACK-edge
        var bottom:=top-(edge if section%2 else TRACK-edge)
        if top<=distance:break
        var spans:=16 if (section%2==1)!=back else 1
        for i in range(1,spans+1):
            var next:=lerpf(top,bottom,float(i)/spans)
            var p:=_bearing(maxf(next,distance),r,back)
            if p.distance_squared_to(path[-1])>.00001:path.append(p)
            if next<=distance:return

static func fastened_path(paid:float,back:bool=false)->PackedVector2Array:
    var path:=PackedVector2Array([PIVOT])
    if paid>=WOUND_ARC:return path
    # A short return around the brass eyelet supplies the radius of a peel.
    path.append(PIVOT+Vector2(INSIDE*.5,-19.0))
    var lap:=maxf(0.0,paid-TAU)
    _seat(path,INSIDE,lap,back)
    if paid<TAU:
        _seat(path,OUTSIDE,paid,back)
        if paid<.22:path.append(path[-1]+(TAIL_START-PIVOT-Vector2.RIGHT*OUTSIDE)*(1.0-paid/.22))
    return path

static var wrapped_length:=path_length(fastened_path(0.0))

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

# The bight has two degrees of freedom: its side on the paper, and its
# depth. Moving the fingers changes the depth, never the length of twine.
# Use the previous bight normal when the ends approach or pass each other.
static func _bight(a:Vector2,b:Vector2,length:float,previous:PackedVector2Array,back:bool)->PackedVector2Array:
    var chord:=b-a
    var tight:=chord.length()/maxf(length,.001)
    var ring:=(1.0-smoothstep(.20,.73,tight))*lerpf(.32,1.0,smoothstep(190.0,550.0,length))
    var side:=1.0 if back else -1.0
    var direction:=chord.orthogonal().normalized()*side
    var at:=a-PIVOT
    var travel:float
    if at.y<0.0:travel=-at.angle()*TURN
    elif at.y>SPAN:travel=TRACK+(PI-(a-LOWER_STUD).angle())*TURN
    elif at.x<0.0:travel=TRACK-SPAN+at.y
    else:travel=-at.y
    var phase:=PI*(travel+.5*SPAN)/TRACK
    # The straight sides take less rotation than the crowns. Blend the
    # angular speeds across their junctions so a long loop doesn't whip.
    var axis:=Vector2.from_angle(-phase+.24*sin(2.0*phase))
    if direction.is_zero_approx():direction=axis
    direction=direction.slerp(axis,ring)
    # On the first pull the strand is already pointing to the right.
    # Keep the slack on that side until the line has peeled off the rim.
    var leaving:=maxf(smoothstep(0.0,13.0,a.distance_to(TAIL_START)),smoothstep(245.0,320.0,length))
    if leaving<1.0:direction=Vector2.from_angle(-.27).slerp(direction,leaving)
    # A downward pull past the lower cap stays on the unwinding side.
    if chord.y>0.0 and not back and at.x<0.0:
        direction=direction.slerp(Vector2.LEFT,smoothstep(100.0,215.0,chord.y)*(1.0-smoothstep(450.0,540.0,length)))
    var flat:=smoothstep(440.0,980.0,length)
    var stay:=0.0
    if previous.size()>=SAMPLES+1:
        var step:=maxf(previous[0].distance_to(a),previous[SAMPLES].distance_to(b))
        stay=1.0-smoothstep(0.0,6.0,step)
        var last:=previous[SAMPLES>>1]-(previous[0]+previous[SAMPLES])*.5
        # Recover the previous orientation before applying the desk aspect.
        last.x/=1.0+.20*flat
        last.y-=.055*flat*last.length()
        if last.length()>24.0:
            var turn:=last.angle_to(direction)
            # A fast sweep can cross a whole crown in a handful of packets.
            # Bound the lag as well as the angle turned per packet.
            var limit:=minf(1.2,46.0/last.length())
            if length>520.0:limit=maxf(limit,absf(turn)-1.02)
            direction=last.normalized().rotated(clampf(turn,-limit,limit))
    var tangent:=direction.orthogonal()*side
    # The two ends must fan out before turning back toward each other.
    if length<300.0 and tangent.dot(chord)>0.0:tangent*= -1.0
    var base:=PackedVector2Array()
    var offset:=PackedVector2Array()
    for i in SAMPLES+1:
        var t:=float(i)/SAMPLES
        var arch:=sin(PI*t)
        var depth:=arch*lerpf(1.0,arch,ring)
        base.append(a.lerp(b,t))
        # Lay the longer coil along the desk. Keep a little sag at the grip.
        var drift:=direction*depth+tangent*(.58*ring*sin(TAU*t))
        drift.x*=1.0+.20*flat
        drift.y+=.055*flat*depth
        if stay>0.0:
            var old:=previous[i]-previous[0].lerp(previous[SAMPLES],t)
            drift=drift.lerp(old*(3.0/maxf(length,.001)),stay)
        offset.append(drift)
    var points:=base.duplicate()
    var low:=0.0
    var high:=length*.55
    for pass_index in 19:
        var h:=(low+high)*.5
        for i in range(1,SAMPLES):points[i]=base[i]+h*offset[i]
        var error:=path_length(points)-length
        if absf(error)<.002:break
        if error>0.0:high=h
        else:low=h
    return points

# A real strand starts to roll before it leaves the post. Curve the last
# part of the taut side into its new tangent. Give back the small difference
# in arc length under the upper cap rather than stretching the visible cord.
static func _peel(seat:PackedVector2Array,line:PackedVector2Array)->void:
    if seat.size()<4 or line.size()<2:return
    var end:=seat[-1]
    var axis:=end-seat[-2]
    if axis.length()<30.0 or absf(axis.x)>.1:return
    var reach:=smoothstep(30.0,55.0,axis.length())*30.0
    if reach<1.0:return
    var out:=line[1]-end
    var angle:=clampf(axis.angle_to(out),-1.35,1.35)
    if absf(angle)<.04:return
    var heading:=axis.normalized()
    var start:=end-heading*reach
    var first:=start+heading*(reach*.49)
    var last:=end-heading.rotated(angle)*(reach*.30)
    seat[-1]=start
    var excess:=-reach
    for i in range(1,11):
        var pt:=start.bezier_interpolate(first,last,end,i*.1)
        excess+=pt.distance_to(seat[-1])
        seat.append(pt)
    var half:=.5*PIVOT.distance_to(seat[2])
    var radius:=PIVOT.distance_to(seat[1])-.5*excess
    seat[1]=PIVOT+Vector2(half,-sqrt(maxf(0.0,radius*radius-half*half)))

static func feed(seat:PackedVector2Array,goal:Vector2,tail:PackedVector2Array,previous:=PackedVector2Array(),back:bool=false)->PackedVector2Array:
    var origin:=seat[-1]
    var budget:=wrapped_length+free_length-path_length(seat)
    var extra:=path_length(tail)
    var reach:=maxf(0.0,budget-extra)
    if extra<.001 and budget<=free_length+.002:
        goal=PIVOT+(goal-PIVOT).limit_length(PIVOT.distance_to(TAIL_END))
    var finger:=origin+(goal-origin).limit_length(reach)
    if absf(budget-free_length)<.002 and extra<.001 and finger.distance_to(TAIL_END)<.03:
        return original.duplicate()
    var held_before:=previous
    if tail.size()<2 and previous.size()>SAMPLES+1:
        held_before=resample_grip(previous,0.0)
    var path:=_bight(origin,finger,reach,held_before,back)
    _peel(seat,path)
    # The section on the far side of a pinch has its own material length.
    # Follow each previous link, without revolving the tail around the grip.
    var trailing:=previous.size()==SAMPLES+tail.size()
    var ratio:=minf(1.0,budget/maxf(extra,.001))
    var heading:=Vector2.ZERO
    for i in range(1,tail.size()):
        var link:=tail[i]-tail[i-1]
        var to:=previous[SAMPLES+i] if trailing else tail[i]
        if i==1:
            heading=(previous[SAMPLES+1]-previous[SAMPLES]).normalized() if trailing else link.normalized()
        var step:=to-path[-1]
        if step.length_squared()>.001:heading=heading.rotated(clampf(heading.angle_to(step),-.34,.34))
        path.append(path[-1]+heading*link.length()*ratio)
    return path

# The following routines sample the three photographed layers of the seal.
static func draw_fastening(canvas:Control,atlas:Texture2D,paper:Texture2D,fastened:PackedVector2Array,opacity:float,thread_alpha:=1.0)->void:
    var tint:=Color(1,1,1,opacity)
    _restore(canvas,paper,TAIL_START-Vector2(4,1),TAIL_CONTROL,TAIL_END,Vector2(0,-24),tint)
    _restore(canvas,paper,Vector2(737,795),Vector2(731,873),Vector2(738,942),Vector2(-19,0),tint)
    _restore(canvas,paper,Vector2(800,795),Vector2(817,870),Vector2(805,942),Vector2(21,0),tint)
    # The original photo contains the cord. Leave the clean paper patches
    # opaque even when the player asks to release the remaining turns.
    if fastened.size()>1 and thread_alpha>0.0:
        _ribbon(canvas,atlas,fastened,Color(1,1,1,opacity*thread_alpha),false)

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
    if shown.size()<2:return
    var shade:=Transform2D(0,Vector2(1.25,2.7))*shown
    canvas.draw_polyline(shade,Color(.24,.13,.06,.17*opacity),6.0,true)
    _ribbon(canvas,atlas,shown,Color(1,1,1,opacity),true)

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
