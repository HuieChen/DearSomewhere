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

# While the hand unwinds the envelope it takes up twine between the
# fingers. Only the piece from the stud to that pinch is under tension.
# A little camber is enough to keep a cotton thread from looking rigid.
static func _held(root:Vector2,finger:Vector2,reach:float,back:bool)->PackedVector2Array:
    var span:=finger-root
    var d:=span.length()
    var normal:=span.orthogonal().normalized()*(-1.0 if back else 1.0)
    var bow:=minf(8.0,d*.06)
    # Limit the arc by the material actually available on a taut pull.
    bow=minf(bow,sqrt(maxf(0.0,(reach-d)*d*.36)))
    var path:=PackedVector2Array()
    for i in SAMPLES+1:
        var t:=float(i)/SAMPLES
        path.append(root.lerp(finger,t)+normal*(4.0*bow*t*(1.0-t)))
    path[SAMPLES]=finger
    return path

# Keep the lengths of the links in the plane of the hanging thread. Round
# the turn over the fingers, then let the tail fall. The last direction
# damps lateral motion instead of spinning the tail once around each stud.
static func _drop(path:PackedVector2Array,slack:float,previous:PackedVector2Array,back:bool)->void:
    if slack<=.001:return
    var finger:=path[SAMPLES]
    var heading:=(finger-path[SAMPLES-1]).normalized()
    if heading.is_zero_approx():heading=Vector2.DOWN
    var side:=clampf((finger.x-PIVOT.x)/145.0,-1.0,1.0)
    var drift:=side*.67
    if previous.size()>SAMPLES+14:
        var old:=(previous[SAMPLES+14]-previous[SAMPLES+13]).normalized()
        var dx:=finger.x-previous[SAMPLES].x
        drift=lerpf(old.x,drift,.35)-clampf(dx*.003,-.18,.18)
    # Near the lower eyelet let the resting tail fall on the same side of
    # the rivet as the winding, even when the hand crossed it diagonally.
    var clearance:=1.0-smoothstep(46.0,94.0,finger.distance_to(LOWER_STUD))
    drift=lerpf(drift,clampf((finger.x-PIVOT.x)/26.0,-1.0,1.0),clearance)
    var fall:=Vector2(clampf(drift,-1.0,1.0),1.0).normalized()
    var turn:=heading.angle_to(fall)
    if absf(turn)>PI-.0001:turn=absf(turn)*(-1.0 if back else 1.0)
    var passed:=0.0
    var aim:=heading
    while passed<slack:
        var step:=minf(5.0 if passed<75.0 else 18.0,slack-passed)
        var next:=passed+step
        var middle:=.5*(passed+next)
        if passed<75.0:
            aim=heading.rotated(turn*smoothstep(0.0,64.0,middle))
        else:
            aim=fall.rotated((.32*side+.14)*smoothstep(75.0,265.0,middle))
        path.append(path[-1]+aim*step)
        passed=next

# The portion hanging over the hand turns out of the picture plane.
# Integrate the projected length along the tail, never along the taut
# portion on the envelope. Drawing and pointer picking use this same path.
static func projected(path:PackedVector2Array)->PackedVector2Array:
    if path.size()<=SAMPLES+1:return path.duplicate()
    var shown:=path.slice(0,SAMPLES+1)
    var distance:=0.0
    var along:=0.0
    # When viewed edge-on the bend crossing the finger is foreshortened,
    # so passing through vertical never swaps a whole loop left to right.
    var edge:=1.0
    if path.size()>=SAMPLES+14:
        var lead:=path[SAMPLES]-path[SAMPLES-1]
        var tail:=path[SAMPLES+13]-path[SAMPLES+12]
        var facing:=smoothstep(-1.0,.12,lead.normalized().dot(tail.normalized()))
        edge=lerpf(1.0,facing,smoothstep(14.0,24.0,path.size()-SAMPLES))
    for i in range(SAMPLES+1,path.size()):
        var span:=path[i]-path[i-1]
        distance+=span.length()
        var projected_length:=lerpf(17.0*atan(distance/17.0),110.0*atan(distance/110.0),edge)
        shown.append(shown[-1]+span.normalized()*(projected_length-along))
        along=projected_length
    return shown

# When picking a different fibre, retain the entire visible shape at first.
# Match positions by distance along each side of the new grip. The folds
# ease out with travel, not on a timer while the mouse is sitting still.
static func transfer(shown:PackedVector2Array,fold:PackedVector2Array,begin:int,end:int,weight:float)->void:
    if fold.is_empty() or end<=begin:return
    var span:=path_length(shown.slice(begin,end+1))
    var scale:=path_length(fold)/maxf(span,.001)
    var j:=1
    var distance:=0.0
    var last:=shown[begin]
    var offset:=shown[SAMPLES]-(fold[-1] if end==SAMPLES else fold[0])
    for i in range(begin,end+1):
        distance+=last.distance_to(shown[i])*scale
        last=shown[i]
        while j<fold.size() and distance>fold[j-1].distance_to(fold[j]):
            distance-=fold[j-1].distance_to(fold[j])
            j+=1
        if i==SAMPLES or i==0:continue
        var at:=fold[j-1].move_toward(fold[j],distance) if j<fold.size() else fold[-1]
        shown[i]=last.lerp(at+offset*(1.0 if begin==SAMPLES else float(i)/SAMPLES),weight)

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
    var angle:=clampf(axis.angle_to(out),-2.80,2.80)
    if absf(angle)<.04:return
    # Roll over the end of the straight run. In the reverse direction
    # the hand can be nearly beside the remaining wrap. A circular return
    # keeps a small bend radius even at this very shallow approach.
    var heading:=axis.normalized()
    var lateral:=heading.rotated(PI*.5)
    var radius:=reach*.17
    var signed_radius:=radius if angle>0.0 else -radius
    var centre:=end+heading.rotated(angle+PI*.5)*signed_radius
    var base:=centre-lateral*signed_radius
    var start:=end-heading*reach
    seat[-1]=start
    var excess:=-reach
    for i in range(1,11):
        var pt:=start.bezier_interpolate(start+heading*reach*.38,base-heading*reach*.38,base,i*.1)
        excess+=pt.distance_to(seat[-1])
        seat.append(pt)
    for i in range(1,13):
        var pt:=centre-lateral.rotated(angle*i/12.0)*signed_radius if i<12 else end
        excess+=pt.distance_to(seat[-1])
        seat.append(pt)
    var half:=.5*PIVOT.distance_to(seat[2])
    var reserve:=PIVOT.distance_to(seat[1])-.5*excess
    seat[1]=PIVOT+Vector2(half,-sqrt(maxf(0.0,reserve*reserve-half*half)))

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
    var path:=_held(origin,finger,reach,back)
    _peel(seat,path)
    _drop(path,maxf(0.0,budget-path_length(path)),previous,back)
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
        if outer>=SAMPLES and fibres.size()>SAMPLES:
            # A free end laid on the button still lies above the paper disc.
            return fibres.slice(SAMPLES-3)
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
