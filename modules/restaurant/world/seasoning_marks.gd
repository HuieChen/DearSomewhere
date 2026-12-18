extends RefCounted
## Draw in the dish's own coordinates. The caller handles projection and
## stacking. All variations are repeatable, including on the served plate.

static func radius_for(id:String,ml:float,viscosity:float) -> float:
	# A mound builds up as well as out. Thin dressings mostly spread.
	match id:
		"ketchup": return minf(24.0,15.0*pow(ml,.35))
		"mayonnaise": return minf(23.0,14.5*pow(ml,.33))
		"mustard": return minf(20.0,12.0*pow(ml,.34))
		"chili_sauce": return minf(24.0,16.0*pow(ml,.39))
		"honey": return minf(21.0,12.0*pow(ml,.4))
		"sesame_oil","oil": return minf(22.0,16.0*sqrt(ml))
	return minf(24.0,lerpf(23.5,13.0,viscosity)*sqrt(ml))

static func grain(pad:CanvasItem,id:String,at:Vector2,size:float,angle:float,c:Color) -> void:
	var along := Vector2.from_angle(angle)*size
	var across := along.orthogonal()
	match id:
		"cumin":
			# Dried seed with one pale rib.
			along *= 1.94
			across *= .68
			pad.draw_colored_polygon(PackedVector2Array([at-along,at+across,at+along,at-across*.72]),c.darkened(.22))
			pad.draw_line(at-along*.65,at+along*.56,c.lightened(.25),size*.49,true)
		"salt","sugar","star_salt":
			var q := at+Vector2(.22,.42)*size
			pad.draw_colored_polygon(PackedVector2Array([q-along,q-across,q+along,q+across]),c.darkened(.32))
			pad.draw_colored_polygon(PackedVector2Array([at-along,at-across,at+along,at+across*.62]),c.lightened(.71))
		"pepper":
			pad.draw_colored_polygon(PackedVector2Array([at-along,at-across*.78,at+along*.8,at+across]),c.darkened(.32))
		_: pad.draw_circle(at,size,c,true,-1,true)

static func dust(pad:CanvasItem,id:String,p:Vector2,ml:float,tint:Color,seed_no:int,reach:float) -> void:
	var unit := 2.5
	var density := 30.0
	match id:
		"cumin": unit = 3.1; density = 17.0
		"pepper": unit = 2.48; density = 41.0
		"sugar": unit = 1.8; density = 49.0
		"curry": unit = 1.53; density = 78.0
		"salt","star_salt": unit = 3.12
	var count := clampi(ceili(ml*density),1,64)
	if id=="curry":
		pad.draw_circle(p,reach*.57,Color(tint,.34),true,-1,true)
	for j in count:
		# Existing grains stay still while more fall. Vary the reach and
		# angle independently of the number of particles in this pinch.
		var n := float(j+seed_no*41)
		var angle := 2.39996*n+.5*sin(n*9.31)
		var dist := sqrt(fposmod(n*.61803+.17,1.0))
		var at := p+Vector2.from_angle(angle)*dist*reach
		var scale := (1.22 if reach>15 else .91)+.27*sin(n*13.14)
		var color := tint.lightened(.06*(j%4))
		grain(pad,id,at,scale*unit,angle*5.3,color)

static func _arc(pad:CanvasItem,center:Vector2,r:float,start:float,span:float,color:Color,width:float) -> void:
	pad.draw_arc(center,r,start,start+span,11,color,width,true)

static func finish(pad:CanvasItem,id:String,p:Vector2,r:float,c:Color,phase:float) -> void:
	var bright := c.lightened(.53)
	match id:
		"chili_sauce":
			for j in 4:
				var t := phase+j*2.4
				var spot := p+Vector2.from_angle(t)*r*(.27+j*.12)
				var d := Vector2.from_angle(2*t)*r*.115
				pad.draw_line(spot-d,spot+d,Color("f4bb6b") if j%3==0 else c.darkened(.30),r*.14,true)
		"honey":
			_arc(pad,p,r*.73,3.26,.98,c.lightened(.56),r*.105)
			_arc(pad,p+Vector2(.04,-.08)*r,r*.4,5.72,2.85,c.lightened(.29),r*.088)
		"mayonnaise":
			# The last turn of a fold stays visible on the crown.
			var spiral := PackedVector2Array()
			for j in 20:
				var t := float(j)/19.0
				spiral.append(p+Vector2.from_angle(phase+t*5.3)*r*lerpf(.69,.09,t))
			pad.draw_polyline(spiral,c.lightened(.37),r*.16,true)
		"mustard":
			pad.draw_line(p-Vector2(.5,.33)*r,p+Vector2(.19,-.47)*r,bright,r*.15,true)
		_:
			_arc(pad,p,r*.66,3.56,.84,bright,r*.15)
			pad.draw_circle(p+Vector2(.06,-.64)*r,r*.085,bright,true,-1,true)

static func pool(pad:CanvasItem,id:String,p:Vector2,r:float,c:Color,phase:float) -> void:
	var oil := id in ["sesame_oil","oil"]
	var clear := id in ["vinegar","tea","perfume"]
	var rim := PackedVector2Array()
	for j in 24:
		var a := TAU*j/24.0
		var edge := 1.0+(.04 if oil else .088)*sin(3*a+phase)+.035*cos(5*a)
		rim.append(p+Vector2(cos(a),.91*sin(a))*r*edge)
	pad.draw_colored_polygon(rim,Color(c,.50 if clear else (.61 if oil else .82)))
	pad.draw_polyline(rim.slice(2,10),Color(c.darkened(.28),.68),r*.086,true)
	pad.draw_polyline(rim.slice(14,18),Color(c.lightened(.63),.84),r*.108,true)
	if oil and r>5.0:
		for j in 2:
			var at := p+Vector2.from_angle(phase+float(j)*.69)*r*1.29
			var size := r*(.20-j*.075)
			pad.draw_circle(at,size,Color(c,.79),true,-1,true)
			pad.draw_circle(at-Vector2(.22,.26)*size,size*.37,c.lightened(.65),true,-1,true)

static func _paste(pad:CanvasItem,id:String,points:PackedVector2Array,radii:PackedFloat32Array,c:Color) -> void:
	# Join adjacent deposits below their crowns. A brisk squeeze leaves
	# a narrow waist; lingering piles up sauce locally, with a curved lip.
	var height := .43 if id=="mayonnaise" else (.18 if id=="honey" else .32)
	var base := c.darkened(.19)
	var steps := PackedVector2Array()
	var widths := PackedFloat32Array()
	for i in points.size():
		var r := radii[i]
		if i>0:
			var a := points[i-1]
			var b := points[i]
			var distance := a.distance_to(b)
			# OS events can coalesce a whole squeeze into two samples. Stretch
			# the deposited paste between them, thinning faster at low doses.
			# Only a fast fling across most of the dish pinches it off.
			var total := radii[i-1]+r
			var reach := minf(470.0,total*37.0) if id=="honey" else minf(398.0,total*27.0)
			var tear := distance > reach
			if tear:
				var tangent := (b-a).normalized()
				for j in range(1,6):
					var t := j/5.0
					steps.append(a+tangent*t*radii[i-1]*2.15+tangent.orthogonal()*sin(t*2.8)*1.2)
					widths.append(lerpf(radii[i-1],.4,t))
				steps.append(a.lerp(b,.28))
				widths.append(0.0)
				steps.append(a.lerp(b,.41))
				widths.append(minf(3.8,r*.44))
				steps.append(b)
				widths.append(0.0)
			var pieces := 1 if tear else clampi(ceili(distance/5.0),1,64)
			var stretch := distance/maxf(1.0,total)
			var pull := smoothstep(.84,2.4,stretch)
			var thin := smoothstep(2.4,7.5,stretch)
			for j in range(1,pieces):
				var t := float(j)/pieces
				var waist := sin(PI*t)
				var neck := 1.0-pull*waist*.68
				# Paste catches on the plate in little folds before drawing
				# out to a tail. Keep the endpoint mounds at the sampled sizes.
				var pool_a := 1.0-smoothstep(.0,.26,t)
				var pool_b := smoothstep(.92,1.0,t)
				var beads: float = pow(.5+.5*sin(t*17.5+i*.51),3.0)
				var tail := .17+.69*pool_a+.76*pool_b+.42*beads*(1.0-t*.48)
				var w := lerpf(radii[i-1],r,t)*lerpf(neck,tail,thin)
				var bend := waist*minf(3.0,distance*.045)*sin(i*2.2)
				bend += thin*waist*minf(6.0,distance*.042)*sin(10.0*t+i*.46)
				steps.append(a.lerp(b,t)+(b-a).normalized().orthogonal()*bend)
				widths.append(w)
		steps.append(points[i])
		widths.append(r)
	# Draw the entire foot first, then merge the raised bodies. No rings
	# between successive samples and no dark seams at a tight corner.
	for layer in 2:
		var prev := Vector2.ZERO
		var prev_r := 0.0
		for i in steps.size():
			var r := widths[i]
			if r<=0.0:
				prev_r = 0.0
				continue
			var at := steps[i]+Vector2(0,.12 if layer==0 else -height*.55)*r
			var w := r*(1.0 if layer==0 else .95)
			var tone := base if layer==0 else c
			if prev_r>0 and prev.distance_squared_to(at)>.05:
				var normal := (at-prev).normalized().orthogonal()
				if prev.distance_to(at)>minf(w,prev_r)*.38:
					pad.draw_colored_polygon(PackedVector2Array([prev+normal*prev_r,at+normal*w,at-normal*w,prev-normal*prev_r]),tone)
			pad.draw_circle(at,w,tone,true,-1,true)
			prev = at
			prev_r = w
	var last := Vector2.INF
	for i in points.size():
		var r := radii[i]
		var p := points[i]-Vector2(0,height*.55)*r
		if r<4.0 or (last.is_finite() and last.distance_to(p)<maxf(23.0,2.8*r)): continue
		if i>0 and i<points.size()-1 and r<maxf(radii[i-1],radii[i+1]): continue
		finish(pad,id,p,r,c,i*2.4+.8)
		last = p

static func _dressing(pad:CanvasItem,id:String,points:PackedVector2Array,radii:PackedFloat32Array,c:Color) -> void:
	# Let overlapping drops share one meniscus. Do not overprint a
	# translucent rim for each sample of the very same puddle.
	var i := 0
	while i<points.size():
		var p := points[i]
		var r := radii[i]
		var j := i+1
		while j<points.size() and points[j-1].distance_to(points[j])<(radii[j-1]+radii[j])*.90:
			j+=1
		if j==i+1:
			pool(pad,id,p,r,c,i*2.4)
		else:
			var hue := c.lightened(.24 if id=="vinegar" else .045)
			for k in range(i,j):
				var at := points[k]
				var size := radii[k]*(.96+.06*sin(k*1.64))
				pad.draw_circle(at,size,hue,true,-1,true)
				if id in ["oil","sesame_oil"] and k%3==1:
					var bead := at+Vector2(.13,1.32 if k%2==0 else -1.32)*size
					pad.draw_circle(bead,size*.23,Color(c,.76),true,-1,true)
					pad.draw_circle(bead-Vector2(.06,.04)*size,size*.09,c.lightened(.62),true,-1,true)
				if k>i:
					var a := points[k-1]
					var d := (at-a).normalized().orthogonal()
					var w := radii[k-1]*.95
					if a.distance_to(at)>.2:
						pad.draw_colored_polygon(PackedVector2Array([a+d*w,at+d*size,at-d*size,a-d*w]),hue)
			_arc(pad,points[i],radii[i]*.8,2.94,1.34,hue.lightened(.44),radii[i]*.115)
			var end := points[j-1]
			var width := radii[j-1]
			_arc(pad,end,width*.88,-.96,1.16,hue.darkened(.22),width*.13)
			_arc(pad,end,width*.71,4.11,.68,hue.lightened(.52),width*.11)
		i=j

static func paint(pad:CanvasItem,stroke:Dictionary) -> void:
	var id := str(stroke.get("id","ketchup"))
	var c := Color.from_string(str(stroke.get("color","d96143")),Color("d96143"))
	var viscosity := clampf(float(stroke.get("viscosity",.65)),0.0,1.0)
	var points := PackedVector2Array()
	var radii := PackedFloat32Array()
	var doses:Array = stroke.get("deposits",[])
	var locations:Array = stroke.get("points",[])
	var dry:bool = stroke.get("kind","")=="powder"
	var thick:bool = stroke.get("kind","squeeze")=="squeeze" or id in ["honey","yogurt"]
	for i in locations.size():
		var uv:Array = locations[i]
		var p := Vector2(uv[0],uv[1])*320.0
		var ml := maxf(.0,float(doses[i])) if doses.size()==locations.size() else .35
		if ml<=0.0: continue
		var limit := maxf(.0,320.0-p.length())
		if limit<.5: continue
		if dry:
			dust(pad,id,p,ml,c,i,minf(20.0,limit*.78))
			continue
		var r := radius_for(id,ml,viscosity) if doses.size()==locations.size() else float(stroke.get("width",12.0))*.5
		r = minf(r,limit*(.66 if id in ["oil","sesame_oil"] else .78))
		points.append(p)
		radii.append(r)
	if points.is_empty(): return
	if thick: _paste(pad,id,points,radii,c)
	else: _dressing(pad,id,points,radii,c)
