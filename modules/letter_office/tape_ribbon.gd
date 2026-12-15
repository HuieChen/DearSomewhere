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
	if track[-1].distance_squared_to(p)<1.0:return
	# Pulling back along the last fold takes tape up. A genuine corner or
	# a loop that approaches the start from another direction stays put.
	while track.size()>1:
		var end:=track[-1]
		var before:=track[-2]
		var back:=(before-end).normalized()
		var travel:=p-end
		if travel.dot(back)<=0 or absf(travel.cross(back))>4.0:break
		if travel.dot(back)<end.distance_to(before)-1.0:
			track[-1]=p
			return
		track.remove_at(track.size()-1)
	if p.distance_to(track[-1])<1.0:return
	if track.size()>1 and p.distance_to(track[-1])<3.0:
		track[-1]=p
	else:
		track.append(p)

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
		var start:=p.move_toward(prev,minf(TURN,p.distance_to(prev)*.49))
		var end:=p.move_toward(following,minf(TURN,p.distance_to(following)*.49))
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

static func tail(roll:Vector2,contact:Vector2,grip:Vector2=Vector2.INF)->PackedVector2Array:
	var points:=PackedVector2Array()
	var middle:=roll.lerp(contact,.5)
	var offset:=Vector2.DOWN*minf(10.0,roll.distance_to(contact)*.07)
	if grip.is_finite():offset=(grip-middle).limit_length(44.0)
	var run:=roll-contact
	var bend:=Vector2(clampf(run.x*.35,-34,34),run.y*.10)
	var start:=roll-bend+offset
	var end:=contact+bend+offset
	for i in 13:
		var t:=i/12.0
		points.append(roll.bezier_interpolate(start,end,contact,t))
	return points

static func paint(canvas:CanvasItem,points:PackedVector2Array,zoom:=1.0,free:=false)->void:
	if points.size()<2:return
	var edge:=PackedVector2Array()
	var hem:=PackedVector2Array()
	var loop:=points.size()>3 and points[0].is_equal_approx(points[-1])
	for i in points.size():
		var prev:=points[i-1] if i>0 else (points[-2] if loop else points[0])
		var following:=points[i+1] if i+1<points.size() else (points[1] if loop else points[-1])
		var normal:=(following-prev).normalized().orthogonal()*(WIDTH-1)*.5*zoom
		edge.append(points[i]+normal)
		hem.append(points[i]-normal)
	# A single translucent pass leaves the print legible. The two rims
	# follow the tangents, including at the join of a closed loop.
	canvas.draw_polyline(points,Color("ecd39acc") if free else Color("d1ad665f"),WIDTH*zoom,true)
	canvas.draw_polyline(edge,Color("fff3cf94"),1.05*zoom,true)
	canvas.draw_polyline(hem,Color("966d3755"),1.0*zoom,true)
