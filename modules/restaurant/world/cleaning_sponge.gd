extends Node2D
## Constrained tabletop tool. Contact removes actual spill bodies and volume.
const Art = preload("res://modules/restaurant/assets/sprite_library.gd")

var world: Node2D
var active := false
var grab_offset := Vector2.ZERO
var absorbed_ml := 0.0
var absorbed_spill_ml := 0.0
var absorbed_spill_kg := 0.0
const CAPACITY_ML := 150.0
var compression:=0.0
var rinse_phase:=0.0
var stock_sponge:RigidBody2D
var last_stock_point:=Vector2.ZERO
var painted: Texture2D
var footprint := Rect2()

func _physics_process(dt: float) -> void:
	var squeeze:=move_toward(compression,1.0 if active else 0.0,dt*10.0)
	if squeeze!=compression:
		compression=squeeze
		queue_redraw()
	if not world.controls_enabled:
		stock_sponge=null
		return
	if world.pan.faucet_on and world.pan.faucet_art.can_rinse(position,Vector2(28,16)):
		var spill_drained := minf(absorbed_spill_ml,dt*35.0*world.pan.faucet_amount)
		var mass_drained := absorbed_spill_kg*spill_drained/maxf(absorbed_spill_ml,.000001)
		absorbed_spill_ml-=spill_drained
		absorbed_spill_kg-=mass_drained
		world.pan.residue.waste_kg+=mass_drained
		var drained:=_rinse(position,absorbed_ml,dt)
		if drained>0:
			absorbed_ml-=drained
			rinse_phase=fmod(rinse_phase+dt*4.0,1.0)
			queue_redraw()
	if not is_instance_valid(world._held) or world._held.get_meta("id","")!="sponge":
		stock_sponge=null
		return
	var body: RigidBody2D = world._held
	if not is_instance_valid(stock_sponge) or stock_sponge!=body:
		stock_sponge=body
		last_stock_point=body.position
	var water:=float(body.get_meta("sponge_water_ml",0.0))
	# A stored sponge can outlast a cleared worktop. Bring its water into the new ledger once.
	var runoff = world.pan.runoff
	if int(body.get_meta("sponge_ledger_epoch", -1)) != runoff.ledger_epoch:
		runoff.received_ml += water
		runoff.wiped_ml += water
		body.set_meta("sponge_ledger_epoch", runoff.ledger_epoch)
	var capacity := CAPACITY_ML * float(body.get_meta("source_fraction", 1.0))
	var spill_ml := float(body.get_meta("sponge_spill_ml",0.0))
	var spill_kg := float(body.get_meta("sponge_spill_kg",0.0))
	var collected:=_wipe_water(last_stock_point,body.position,maxf(0.0,capacity-water-spill_ml))
	var absorbed: Dictionary = world.absorb_spill_segment(last_stock_point,body.position,maxf(0.0,capacity-water-collected-spill_ml))
	spill_ml+=float(absorbed.ml)
	spill_kg+=float(absorbed.kg)
	last_stock_point=body.position
	water+=collected
	var drained:=_rinse(body.position,water,dt)
	var spill_drained := 0.0
	var kg_drained := 0.0
	if world.pan.faucet_on and world.pan.faucet_art.can_rinse(body.position,Vector2(28,16)):
		spill_drained=minf(spill_ml,dt*35.0*world.pan.faucet_amount)
		kg_drained=spill_kg*spill_drained/maxf(spill_ml,.000001)
		spill_ml-=spill_drained
		spill_kg-=kg_drained
		world.pan.residue.waste_kg+=kg_drained
	body.set_meta("sponge_spill_ml",spill_ml)
	body.set_meta("sponge_spill_kg",spill_kg)
	if collected>0 or drained>0 or float(absorbed.ml)>0.0 or spill_drained>0.0:
		water-=drained
		body.set_meta("sponge_water_ml",water)
		body.mass += (collected - drained) / 1000.0 + float(absorbed.kg)-kg_drained
		body.get_node("FoodArt").self_modulate=Color.WHITE.lerp(Color("ab9586"),clampf((water+spill_ml)/maxf(capacity,.000001),0,1))

func _rinse(point:Vector2,water:float,dt:float)->float:
	if water<=0 or not world.pan.faucet_on or not world.pan.faucet_art.can_rinse(point,Vector2(28,16)):return 0.0
	var drained:=minf(water,dt*80.0*world.pan.faucet_amount)
	world.pan.runoff.wiped_ml-=drained
	world.pan.runoff.drained_ml+=drained
	return drained

func resting_position() -> Vector2:
	return Vector2(320, 691) if world.backdrop_context.get("food_truck",false) else Vector2(372, 750)

func _ready() -> void:
	position = resting_position()
	_sync_counter_depth()
	painted = Art.food("sponge")
	if painted:
		footprint = Art.fit(painted, Vector2(0, -1), Vector2(56, 32))

func _draw() -> void:
	paint(self)

func paint(target: Node2D) -> void:
	if painted:
		var ink := Color.WHITE.darkened((absorbed_ml + absorbed_spill_ml) / CAPACITY_ML * .25 + compression * .08)
		var visible := Rect2(footprint.position + Vector2(0, 2 * compression), footprint.size)
		target.draw_texture_rect(painted, visible, false, ink)
	if active and absorbed_ml>1.0:
		for i in 3:
			var phase:=fmod(rinse_phase+i*.37,1.0)
			target.draw_circle(Vector2(-16+i*15,12+phase*4),1.0+minf(absorbed_ml/50.0,1.4),Color("91bdc9"))

# The narrow strip behind the sink is usable even with a pan in the basin.
# Parked tools stay below the vessel. Only a held tool passes over its rim.
func _sync_counter_depth() -> void:
	var at_sink: bool = world.backdrop_context.get("food_truck",false) and world.pan.faucet_art.BASIN_RECT.grow(45).has_point(position)
	z_index = 3 if at_sink and not active else 43

func _behind_pan(point: Vector2) -> bool:
	return z_index == 3 and preload("res://modules/restaurant/world/pan_geometry.gd").painted_at(world.pan.local_point(point))

func _input(event: InputEvent) -> void:
	if not world.controls_enabled: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = world.get_global_transform_with_canvas().affine_inverse() * event.position
		if not event.pressed and active:
			_move_over_surface(point)
			release_tool()
			get_viewport().set_input_as_handled()
		elif event.pressed and footprint.grow(3).has_point(point - position) and not is_instance_valid(world._held) and not world._knife_held and not world.has_active_utensil() and not world.pan.active and not _behind_pan(point):
			active = true
			_sync_counter_depth()
			grab_offset = position-point
			world.audio.play_effect("wipe",.24)
			world.held_changed.emit("清洁海绵")
			world.focus_changed.emit("清洁海绵", "按住拖过台面的水渍或调料，松手放下")
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and active:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			release_tool()
			return
		var point: Vector2 = world.get_global_transform_with_canvas().affine_inverse() * event.position
		_move_over_surface(point)
		get_viewport().set_input_as_handled()

func _move_over_surface(point: Vector2) -> void:
	var before := position
	position = (point+grab_offset).clamp(Vector2(32,550),Vector2(1560,766))
	if position.distance_to(before) < 0.5: return
	var steps := maxi(1,ceili(position.distance_to(before)/12.0))
	for step in steps:
		var contact := before.lerp(position,(step+0.5)/steps)
		var taken: float = world.pan.runoff.wipe(contact,minf(12.0,maxf(0.0,CAPACITY_ML-absorbed_ml-absorbed_spill_ml)))
		absorbed_ml += taken
		if taken>0.01: world.audio.play_effect("wipe",0.45)
	var absorbed: Dictionary = world.absorb_spill_segment(before, position, maxf(0.0, CAPACITY_ML-absorbed_ml-absorbed_spill_ml))
	absorbed_spill_ml += float(absorbed.ml)
	absorbed_spill_kg += float(absorbed.kg)
	if float(absorbed.ml) > 0.01: world.audio.play_effect("wipe", 0.45)
	queue_redraw()

func _wipe_water(before:Vector2,after:Vector2,capacity:float)->float:
	if capacity<=0 or before.is_equal_approx(after):return 0.0
	var steps := maxi(1,ceili(after.distance_to(before)/12.0))
	var collected:=0.0
	for step in steps:
		var contact := before.lerp(after,(step+0.5)/steps)
		collected+=world.pan.runoff.wipe(contact,minf(12.0,capacity-collected))
		if collected>=capacity:break
	if collected>.01: world.audio.play_effect("wipe",clampf(collected/16,.28,.72))
	return collected

func release_tool() -> void:
	if not active: return
	active = false
	_sync_counter_depth()
	if _behind_pan(position): position = resting_position()
	world.held_changed.emit("")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT: release_tool()
