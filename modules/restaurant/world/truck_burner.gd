extends Node2D
## Fixed to the painted stove, never to the movable pan. Two flat colours,
## bounded flicker, and actual liquid contacts drive this small gas ring.
const CENTER := Vector2(1017.0+354.0*.5,681.0+142.0*95.0/273.0)
const CONTACT := Rect2(1068,709,236,52)
const AIM := Rect2(1055,490,263,320)
var world: Node2D
var wet_seconds := 0.0
var charred := false
var smoke := 0.0
var smoke_age := 0.0
var water_contact_ml := 0.0
var fuel_pool: Dictionary = {}
var fuel_mass_kg := 0.0
var extinguish_puff := 0.0
var _previous: Dictionary = {}
var _screen: ColorRect
var _smoke_ink: Node2D
var _snapshot: BackBufferCopy
var flame: Node2D
var displayed_power := 0.0

func lit() -> bool:
	return world.cooking and wet_seconds <= 0.0 and not charred

func flame_height() -> float:
	return 3.0+31.0*displayed_power*displayed_power if lit() else 0.0

func can_aim(point: Vector2) -> bool:
	return AIM.has_point(point) and not world.pan.on_stove()

func surface_y() -> float:
	return CENTER.y + 10.0

func _ready() -> void:
	name = "TruckGasBurner"
	z_index = 2
	flame = Node2D.new()
	flame.name = "GasFlame"
	add_child(flame)
	flame.draw.connect(_draw_flame)
	flame.visible = lit()
	# Finish the scene composite first, then sample that exact rendered frame.
	var layer := CanvasLayer.new()
	# Above held objects (layer 2) and material effects (layer 3), so the
	# same truck treatment also covers a bottle still in Anne's hand.
	layer.layer = 4
	add_child(layer)
	_snapshot = BackBufferCopy.new()
	_snapshot.copy_mode=BackBufferCopy.COPY_MODE_DISABLED
	layer.add_child(_snapshot)
	_screen = ColorRect.new()
	_screen.size = Vector2(1600,946)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://modules/restaurant/assets/charred_truck.gdshader")
	_screen.material = ink
	layer.add_child(_screen)
	_smoke_ink = Node2D.new()
	layer.add_child(_smoke_ink)
	_smoke_ink.draw.connect(_draw_smoke)
	_screen.hide()

func _process(dt: float) -> void:
	if not lit():
		displayed_power = 0.0
	elif world.simulation_running:
		displayed_power = lerpf(displayed_power,world.burner_watts()/2600.0,1.0-exp(-dt*17.0))
	flame.visible = lit() or (charred and smoke_age<1.1)
	flame.queue_redraw()
	_screen.visible = charred
	_snapshot.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT if charred else BackBufferCopy.COPY_MODE_DISABLED
	_screen.material.set_shader_parameter("amount", minf(1.0,smoke_age*5.0) if charred else 0.0)
	_smoke_ink.queue_redraw()

func _physics_process(dt: float) -> void:
	if not world.simulation_running: return
	wet_seconds = maxf(0.0,wet_seconds-dt)
	extinguish_puff = maxf(0.0,extinguish_puff-dt*1.8)
	if charred:
		smoke_age += dt
		smoke = move_toward(smoke,1.0 if smoke_age<4.5 else .35,dt*.8)
	for body: Node in world._foods.get_children():
		if not body is RigidBody2D or body.is_queued_for_deletion() or body==world._held or body.get_meta("is_container",false) or body.get_meta("plated",false): continue
		var id := body.get_instance_id()
		var before: Vector2 = _previous.get(id,body.position)
		_previous[id] = body.position
		if not body.get_meta("burner_pour",false) or not body.has_meta("liquid_state"): continue
		if body.get_meta("enrolled",false) or world.pan.on_stove():
			# The moving pan can intercept a portion which was already in flight.
			body.set_meta("burner_pour",false)
			body.collision_mask=1
			continue
		var on_ring: bool = body.position.x>=CONTACT.position.x and body.position.x<=CONTACT.end.x
		var landing_y: float = surface_y() if on_ring else 736.0
		if before.y>landing_y or body.position.y<landing_y-2.0: continue
		var liquid: Dictionary = body.get_meta("liquid_state")
		var volume := float(liquid.get("volume_ml",0.0))
		if volume<=.00001: continue
		var fats := 0.0
		for oil in ["oil","olive_oil","sesame_oil","butter"]: fats+=float(liquid.get("composition_ml",{}).get(oil,0.0))
		# Land first; a pouring gesture itself never grants the achievement.
		body.freeze=true
		body.position.y=landing_y
		body.set_meta("burner_pour",false)
		body.set_meta("overflow",true)
		body.set_meta("container_location","worktop")
		world._refresh_spill_art(body)
		if on_ring and fats>=.5 and lit():
			fuel_mass_kg += body.mass
			preload("res://modules/restaurant/domain/sauce_state.gd").merge_into(fuel_pool,liquid,0.0)
			body.queue_free()
			charred=true
			smoke_age=0.0
			world.audio.play_effect("hot_drop",.7)
			world.interaction.emit("truck_charred", "")
	for id in _previous.keys():
		if not is_instance_id_valid(id): _previous.erase(id)

func water_landed(amount: float, x: float) -> void:
	if not is_finite(amount) or amount<=0.0 or x<CONTACT.position.x or x>CONTACT.end.x: return
	# Called only on impact by the existing finite-volume runoff transport.
	water_contact_ml+=amount
	var was_lit := lit()
	# Further drops keep the ring wet, even after the first drop put it out.
	wet_seconds=2.5
	if not was_lit:return
	extinguish_puff=1.0
	world.set_cooking(false)
	world.audio.play_effect("wet_drop",.7)
	world.interaction.emit("burner_extinguished", "")

func clear_charcoal() -> void:
	charred=false
	smoke=0.0
	smoke_age=0.0
	# Fuel remains accounted for as cleaning waste, never turned back into oil.
	world.pan.residue.waste_kg+=fuel_mass_kg
	fuel_mass_kg=0.0
	fuel_pool.clear()
	_previous.clear()
	_screen.hide()
	_snapshot.copy_mode=BackBufferCopy.COPY_MODE_DISABLED

func _draw_flame() -> void:
	var height := flame_height()
	var flare := charred and smoke_age<1.1
	if flare:height=46.0*sin(clampf(smoke_age/1.1,0,1)*PI)
	if height<=0.0: return
	var power := 1.0 if flare else displayed_power
	var t: float = world._time
	# Across the rear arc first, then back along the near edge. The nearer
	# ports overlap the roots behind them without filling the iron cap.
	for i in 20:
		var angle := PI+TAU*(i+.5)/20.0
		var ray := Vector2.from_angle(angle)
		var front := (ray.y+1.0)*.5
		var base := CENTER+ray*Vector2(43.0,8.6)
		var breath := .5*sin(8.3*t+angle*3.0)+.5*sin(12.7*t-i*1.91)
		var spread := 5.0+27.0*power*power
		var lift := height*(.83+.12*front+.12*breath)
		var tip := base+ray*Vector2(spread,spread*.29)+Vector2(2.4*power*breath,-lift)
		var bend := Vector2(ray.x*spread*.35+breath*power*1.8,2.0*power)
		var half_width := (2.4+3.0*power)*lerpf(.76,1.0,front)
		var outer := Color("ed9a51") if flare else Color("387fbe").lerp(Color("539bd0"),front)
		var core := Color("ffdda0") if flare else Color("94e1df")
		_draw_jet(base,tip,bend,half_width,outer)
		_draw_jet(base,base.lerp(tip,.49),bend*.36,half_width*.62,core)

func _draw_jet(base: Vector2, tip: Vector2, bend: Vector2, width: float, color: Color) -> void:
	var axis := tip-base
	if axis.length_squared()<1.0:return
	var across := axis.normalized().orthogonal()*width
	var points := PackedVector2Array()
	for side in [1.0,-1.0]:
		for j in 7:
			var u := float(j if side>0 else 6-j)/7.0
			var spine := base+axis*u+bend*(4.0*u*(1.0-u))
			var radius := (1.0-u)*(.64+.68*sin(u*PI))
			points.append(spine+across*radius*float(side))
		if side>0:points.append(tip)
	flame.draw_colored_polygon(points,color)

func _draw_smoke() -> void:
	# Broad two-tone puffs, no noisy particles, scene shake or cabinet distortion.
	if smoke>.005:
		for i in 17:
			var rise := fmod(smoke_age*.15+float(i)/17.0,1.0)
			var at := CENTER+Vector2(sin(i*2.7+rise*3)*rise*240,-rise*790)
			var radius := 18.0+rise*85.0
			var alpha := smoke*smoothstep(0.0,.10,rise)*(1.0-smoothstep(.76,1.0,rise))*.95
			_smoke_ink.draw_circle(at,radius,Color("45433f",alpha),true,-1.0,true)
			_smoke_ink.draw_circle(at+Vector2(-radius*.22,-radius*.22),radius*.74,Color("66645e",alpha*.65),true,-1.0,true)
	if extinguish_puff>.005:
		for i in 5:
			var age := 1.0-extinguish_puff
			_smoke_ink.draw_circle(CENTER+Vector2((i-2)*14, -age*70),5+age*13,Color("d4ded5",extinguish_puff*.65),true,-1.0,true)
