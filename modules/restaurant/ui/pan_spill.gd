extends RefCounted
## Projection of the existing runoff into the overhead drawing. The pan
## controller alone transfers the water, its pigment and any burner contact.
const TRAVEL := .40
const LIP := Vector2(314,223)
const LAND := Vector2(382,313)

var _previous := 0.0
var _epoch := -1
var _head := 0.0
var _tail := 0.0
var _volume := 0.0
var _settle := 0.0
var _landed := 0.0
var _tint := Color.WHITE

func reset(pot) -> void:
	_epoch = pot.runoff.ledger_epoch
	_previous = pot.overflow_water_ml
	_head = 0.0
	_tail = 0.0
	_volume = 0.0
	_settle = 0.0
	_landed = 0.0

func advance(pot, dt:float) -> void:
	if _epoch != pot.runoff.ledger_epoch or pot.overflow_water_ml < _previous:
		reset(pot)
	var amount:float = pot.overflow_water_ml - _previous
	_previous = pot.overflow_water_ml
	# Ignore the exponential drain's tiny numerical tail. A long frame
	# must still show the crest inside the rim before any drop lands.
	if amount > dt*.65:
		if _tail >= TRAVEL:
			_head = 0.0
			_volume = 0.0
			_landed = 0.0
		_tint = pot.rim_tint
		_volume += amount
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
