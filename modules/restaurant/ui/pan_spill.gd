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
	if _tail>=_head: return
	var width := 6.0+flow*12.0
	var path := PackedVector2Array()
	for i in 17:
		path.append(center+_at(lerpf(_tail,_head,i/16.0)/TRAVEL))
	canvas.draw_polyline(path,Color(water,.78),width,true)
	for tip in [path[0],path[-1]]:
		canvas.draw_circle(tip,width*.5,Color(water,.78),true,-1,true)
	canvas.draw_set_transform(Vector2(width*.18,-width*.18))
	canvas.draw_polyline(path,Color(light,.69),width*.16,true)
	canvas.draw_set_transform(Vector2.ZERO)
