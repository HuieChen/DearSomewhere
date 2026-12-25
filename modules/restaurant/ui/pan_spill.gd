extends RefCounted
## Projection of the existing runoff into the overhead drawing. The pan
## controller alone transfers the water, its pigment and any burner contact.
const TRAVEL := .40
const LIP := Vector2(314,223)
const LAND := Vector2(382,313)

# The food truck can keep pouring after the pan fills. Use one bounded
# stream, separate from the water meter, even during a very long hold.
var seasoning_ml:=0.0
var _seasoning_tint:=Color.WHITE
var _seasoning_time:=0.0
var _previous := 0.0
var _epoch := -1
var _head := 0.0
var _tail := 0.0
var _volume := 0.0
var _settle := 0.0
var _landed := 0.0
var _spread := 0.0
var _tint := Color.WHITE

func reset(pot,standing := 0.0) -> void:
	seasoning_ml=0.0
	_seasoning_time=0.0
	_spread = standing
	_epoch = pot.runoff.ledger_epoch
	_previous = pot.overflow_water_ml
	_head = 0.0
	_tail = 0.0
	_volume = 0.0
	_settle = 0.0
	_landed = 0.0

func add_seasoning(ml:float,tint:Color)->void:
	if ml<=0.0:return
	_seasoning_tint=_seasoning_tint.lerp(tint,ml/(seasoning_ml+ml))
	_seasoning_tint.a=1.0
	seasoning_ml+=ml
	_seasoning_time=.23

func advance(pot, dt:float,full_flow := false) -> void:
	if _epoch != pot.runoff.ledger_epoch or pot.overflow_water_ml < _previous:
		reset(pot)
	var amount:float = pot.overflow_water_ml - _previous
	_previous = pot.overflow_water_ml
	# Ignore the exponential drain's tiny numerical tail. A long frame
	# must still show the crest inside the rim before any drop lands.
	var sauce:=minf(seasoning_ml,dt*maxf(90.0,seasoning_ml*8.0))
	seasoning_ml-=sauce
	_seasoning_time=maxf(0.0,_seasoning_time-dt)
	if amount > dt*.65 or full_flow or sauce>0 or _seasoning_time>0:
		if _tail >= TRAVEL:
			_head = 0.0
			_volume = 0.0
			_landed = 0.0
		_tint = _seasoning_tint if sauce>0 or _seasoning_time>0 else pot.rim_tint
		_volume = minf(96.0,_volume+amount+sauce)
		_tail = 0.0
		_settle = 0.0
	elif _volume>0.0:
		_tail = minf(TRAVEL,_tail+dt)
		if _tail>=TRAVEL:
			_settle += dt
			if _settle>1.65: _volume = 0.0
	if _volume>0.0:
		_head = minf(TRAVEL,_head+minf(dt,.065))
		if _head>=TRAVEL: _landed += dt

func _at(t:float) -> Vector2:
	# First cross the surface and its painted rim. Then accelerate down
	# the outside wall to the hob, well clear of the dial and handle.
	if t<.42: return Vector2(268,190).lerp(LIP,t/.42)
	var u := (t-.42)/.58
	return LIP.lerp(LAND,u) - Vector2(0,51*u*(1.0-u))

func draw_on(canvas:CanvasItem, center:Vector2) -> void:
	if _volume <= 0.0: return
	var flow := sqrt(clampf(_volume/52.0,0.0,1.0))
	var water := Color("8cb5b2").lerp(_tint,smoothstep(.15,.8,_tint.a))
	var light := Color("fff5d9")
	if _head>=TRAVEL:
		# The footprint starts only when the leading edge has arrived.
		var swell := smoothstep(0.0,.18,_landed)
		var size := (6.0+flow*26.0)*swell
		var fade := 1.0-smoothstep(.38,1.65,_settle)
		canvas.draw_set_transform(center+LAND,.12,Vector2(1.28,.64))
		canvas.draw_circle(Vector2.ZERO,size,Color(water,.52*fade),true,-1,true)
		if size>5.0:
			canvas.draw_arc(Vector2.ZERO,size-3,2.94,4.55,14,Color(light,.66*fade),2.6,true)
		canvas.draw_set_transform(Vector2.ZERO)
	if _head-_tail<.001: return
	# A sheet gathering across the curved rim narrows as it falls.
	# Use the same lateral axis along the bend so the banks never cross.
	var side := Vector2(.58,-.815)
	var edge := PackedVector2Array()
	var shades := PackedColorArray()
	var gleam := PackedVector2Array()
	edge.resize(34)
	shades.resize(34)
	for i in 17:
		var u := i/16.0
		var t := lerpf(_tail,_head,u)/TRAVEL
		var tip := sqrt(1.0-smoothstep(.81,1.0,u)*.995)
		var width := (4.0+flow*7.0)*(1.0+2.45*(1.0-smoothstep(.12,.52,t)))
		width *= tip*sqrt(smoothstep(0,.18,u)+.001)
		var at := center+_at(t)
		var paint := Color(water,lerpf(.12,.79,smoothstep(.04,.48,t)))
		edge[i] = at+side*width
		edge[33-i] = at-side*width*(.83+.17*sin(t*10))
		shades[i] = paint
		shades[33-i] = paint
		if t>.32 and t<.86: gleam.append(at+side*width*.54)
	canvas.draw_polygon(edge,shades)
	if gleam.size()>1: canvas.draw_polyline(gleam,Color(light,.61),2.6,true)
	if _head<TRAVEL:
		canvas.draw_circle(center+_at(_head/TRAVEL)-Vector2(3,3),2.6,Color(light,.73),true,-1,true)

# The tabletop is fed by the end of the stream. The small footprint and
# the wider sheet share a centre, with the skillet drawn over both.
func spread_to(fill:float,dt:float) -> void:
	if fill<=_spread:
		_spread = fill
	elif _landed>0:
		_spread = minf(fill,_spread+minf(dt,.065)*.48)

func pool_radius() -> float:
	# Give the leading edge time to spread after reaching the hob, even
	# when a long frame has already added a large amount to the ledger.
	return 1590.0*pow(_spread,.84)

func _shore(angle:float,time:float) -> float:
	return 1.0+.047*sin(angle*5+time*1.2)+.025*cos(angle*9-time*.9)+.014*sin(angle*17+time*1.9)

func draw_pool(canvas:CanvasItem,center:Vector2,time:float) -> void:
	var radius := pool_radius()
	if radius<1: return
	var origin := center+LAND
	var stretch := Vector2(1.16,.85)
	var wash := Color("72b3b2").lerp(_tint,.26*smoothstep(.16,.8,_tint.a))
	var sheen := Color("fff4d9")
	var bank := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 144:
		var angle := TAU*i/144.0
		var v := Vector2.from_angle(angle)*stretch
		var r := radius*_shore(angle,time)
		bank.append(origin+v*r)
		inner.append(origin+v*maxf(r*.6,r-10-5*sin(angle*8-time)))
	var strength := smoothstep(0,19,radius)
	canvas.draw_colored_polygon(bank,Color(wash,.38*strength))
	canvas.draw_colored_polygon(inner,Color(wash,.28*strength))
	bank.append(bank[0])
	canvas.draw_polyline(bank,Color("508f90",.42*strength),3.4,true)
	for i in [5,39,55,82,111,128]:
		canvas.draw_polyline(bank.slice(i,i+8),Color(sheen,.76*strength),4.6,true)
	# Short reflections stay behind the advancing bank.
	for i in 42:
		var phase := time*1.43+i*2.4
		var p := Vector2(fposmod(i*387.0,1600)+sin(phase)*6,fposmod(i*173.0,900)+cos(phase)*4)
		var offset := (p-origin)/stretch
		var edge := radius*_shore(offset.angle(),time)-offset.length()
		if edge<40: continue
		var alpha := smoothstep(40,76,edge)*(.22+.11*cos(phase))
		var streak := Vector2(12+5*sin(phase),1)
		canvas.draw_line(p-streak,p+streak,Color(sheen,alpha),3.5,true)
		if i%3==0:
			canvas.draw_line(p+Vector2(-4,8),p+Vector2(5,9),Color(sheen,alpha*.84),2.8,true)
