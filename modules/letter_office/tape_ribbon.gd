extends RefCounted
## One centreline for the player's hand, the knife and the mounted paper.
## Lengths below are in letter coordinates. Width does not depend on sample rate.
const WIDTH:=17.0
const JITTER:=3.1
const TURN:=29.0

static func feed(track:PackedVector2Array,p:Vector2)->void:
	if track.is_empty():
		track.append(p)
		return
	# Pulling back along the last fold takes tape up. A genuine corner or
	# a loop that approaches the start from another direction stays put.
	while track.size()>1:
		var end:=track[-1]
		var before:=track[-2]
		var travel:=p-end
		var distance:=travel.length()
		if distance<1.0:return
		var back:=(before-end).normalized()
		var along:=travel.dot(back)
		var threshold:=distance*.65
		# Merge small forward steps only while the tip is near its anchor.
		# A turn needs its own point, even at a slow mouse speed.
		if distance<3.0 and end.distance_squared_to(before)<9.0 and along < -threshold:
			track[-1]=p
			return
		if along<threshold or absf(travel.cross(back))>5.0:break
		if along<end.distance_to(before)-1.0:
			track[-1]=p
			return
		track.remove_at(track.size()-1)
	if p.distance_squared_to(track[-1])>=1.0:track.append(p)

static func _corners(points:PackedVector2Array)->PackedVector2Array:
	if points.size()<3:return points
	var spans:Array[Vector2i]=[Vector2i(0,points.size()-1)]
	var result:=PackedVector2Array([points[0]])
	while not spans.is_empty():
		var span:Vector2i=spans.pop_back()
		var first:=points[span.x]
		var last:=points[span.y]
		var split:=-1
		var error:=JITTER*JITTER
		for i in range(span.x+1,span.y):
			var closest:=Geometry2D.get_closest_point_to_segment(points[i],first,last)
			var distance:=points[i].distance_squared_to(closest)
			if distance>error:
				split=i
				error=distance
		if split>=0:
			spans.append(Vector2i(split,span.y))
			spans.append(Vector2i(span.x,split))
		elif result[-1].distance_to(last)>.2:result.append(last)
	return result

static func relax(raw:PackedVector2Array)->PackedVector2Array:
	var pts:=_corners(raw)
	if pts.size()<3:return pts
	var loop:=pts.size()>=5 and pts[0].distance_to(pts[-1])<WIDTH*.55
	if loop:pts.remove_at(pts.size()-1)
	var result:=PackedVector2Array()
	for i in pts.size():
		var p:=pts[i]
		if not loop and (i==0 or i==pts.size()-1):
			result.append(p)
			continue
		var prev:=pts[i-1]
		var following:=pts[(i+1)%pts.size()]
		var angle:=absf(prev.direction_to(p).angle_to(p.direction_to(following)))
		var radius:=TURN+14*smoothstep(.65,1.9,angle)
		var start:=p.move_toward(prev,minf(radius,p.distance_to(prev)*.49))
		var end:=p.move_toward(following,minf(radius,p.distance_to(following)*.49))
		for step in 9:
			var t:=step/8.0
			var point:=start.lerp(p,t).lerp(p.lerp(end,t),t)
			if result.is_empty() or result[-1].distance_to(point)>.35:result.append(point)
	if loop:result.append(result[0])
	return result

static func from_roll(points:PackedVector2Array,roll:Vector2)->PackedVector2Array:
	if points.size()<2:return points
	if points.size()>3 and points[0].is_equal_approx(points[-1]):
		var nearest:=0
		for i in range(1,points.size()-1):
			if points[i].distance_squared_to(roll)<points[nearest].distance_squared_to(roll):nearest=i
		if nearest>0:
			var cycle:=points.slice(nearest)
			cycle.append_array(points.slice(1,nearest+1))
			return cycle
	elif points[-1].distance_squared_to(roll)<points[0].distance_squared_to(roll):
		var ordered:=points.duplicate()
		ordered.reverse()
		return ordered
	return points

## The arch meets the stuck end along its tangent. Pull at the actual pinch,
## with zero displacement at both ends and no kink where the fingers land.
static func tail(roll:Vector2,contact:Vector2,tangent:=Vector2.ZERO,pinch:=Vector2.INF,pull:=Vector2.ZERO)->PackedVector2Array:
	var points:=PackedVector2Array()
	var span:=roll.distance_to(contact)
	var along:=roll.direction_to(contact)
	var turn:=clampf(along.angle_to(tangent),-1.46,1.46) if tangent!=Vector2.ZERO else 0.0
	var start:=roll+along.rotated(clampf(along.angle_to(Vector2.LEFT),-.58,.58))*span*.32
	var end:=contact-along.rotated(turn)*minf(62,span*.34)
	var grip:=.5
	var nearest:=INF
	for i in 33:
		var t:=i/32.0
		var p:=roll.bezier_interpolate(start,end,contact,t)
		points.append(p)
		if pinch.is_finite() and i>0 and i<32 and p.distance_squared_to(pinch)<nearest:
			nearest=p.distance_squared_to(pinch)
			grip=t
	if pinch.is_finite() and pull!=Vector2.ZERO:
		var strain:=pull.limit_length(minf(38,span*minf(grip,1-grip)*.8))
		for i in range(1,32):
			var t:=i/32.0
			var f:=t/grip if t<grip else (1.0-t)/(1.0-grip)
			points[i]+=strain*smoothstep(0.0,1.0,f)
	return points

# A few uneven fibres across the torn end. The small offsets are fixed so
# neither rotating the clipping nor opening the letter again changes its edge.
static func _end(canvas:CanvasItem,p:Vector2,outward:Vector2,zoom:float,tint:Color)->void:
	if outward==Vector2.ZERO:return
	var n:=outward.orthogonal()*WIDTH*.5*zoom
	var teeth:=PackedVector2Array([p-n])
	for offset:Vector2 in [Vector2(-1,.4),Vector2(-.72,1.7),Vector2(-.50,.5),Vector2(-.24,1.4),Vector2(.1,.65),Vector2(.25,2.0),Vector2(.55,1.1),Vector2(.83,2.35),Vector2(1,1.7)]:
		teeth.append(p+n*offset.x+outward*offset.y*zoom)
	teeth.append(p+n)
	canvas.draw_colored_polygon(teeth,tint)

static func paint(canvas:CanvasItem,points:PackedVector2Array,zoom:=1.0,free:=false,press:=0.0,opacity:=1.0)->void:
	if points.size()<2:return
	var edge:=PackedVector2Array()
	var hem:=PackedVector2Array()
	var loop:=points.size()>3 and points[0].is_equal_approx(points[-1])
	var tint:=Color("edcf91d6") if free else Color("d3ae6780")
	tint.a*=opacity
	# One pass over the paper. Dense mouse events must not darken the adhesive.
	# A constant-width mesh avoids long mitres on a very tight return.
	var vertices:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for i in points.size():
		var prev:=points[i-1] if i>0 else (points[-2] if loop else points[0])
		var following:=points[i+1] if i+1<points.size() else (points[1] if loop else points[-1])
		var direction:=prev.direction_to(points[i])+points[i].direction_to(following)
		if direction.length_squared()<.0001:direction=prev.direction_to(points[i])
		var normal:=direction.normalized().orthogonal()*WIDTH*.5*zoom
		var upper:=points[i]+normal
		var lower:=points[i]-normal
		edge.append(upper)
		hem.append(lower)
		vertices.append(upper)
		vertices.append(lower)
		if i>0:
			var k:=i*2
			indices.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))
	if free:
		var shadow:=PackedVector2Array()
		for i in points.size():
			shadow.append(points[i]+Vector2(-1,4)*zoom*sin(PI*i/(points.size()-1)))
		canvas.draw_polyline(shadow,Color("6135173a"),WIDTH*zoom,true)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,vertices,PackedColorArray([tint]))
	# The two long edges pick up the same light as the cream stationery.
	var reverse:=not loop and (points[-1]-points[0]).dot(Vector2(1,.35))<0
	canvas.draw_polyline(hem if reverse else edge,Color(Color("fff4ce"),.51*opacity),.96*zoom,true)
	canvas.draw_polyline(edge if reverse else hem,Color(Color("946839"),.38*opacity),1.04*zoom,true)
	if not loop and not free:
		_end(canvas,points[0],points[1].direction_to(points[0]),zoom,tint)
		var outward:=points[-2].direction_to(points[-1])
		_end(canvas,points[-1],outward,zoom,tint)
		if press>0.0 and outward!=Vector2.ZERO:
			var tip:=points[-1]-outward*(1.0+2.5*press)*zoom
			var n:=outward.orthogonal()*(WIDTH-1)*.5*zoom
			canvas.draw_line(tip-n,tip+n,Color(1,.95,.79,press*.35),zoom*(2.0+3.0*press),true)
