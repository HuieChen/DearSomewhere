extends Node2D
## Constrained tabletop tool. Contact removes actual spill bodies and volume.
const Art = preload("res://modules/restaurant/assets/sprite_library.gd")

var world: Node2D
var active := false
var grab_offset := Vector2.ZERO
var absorbed_ml := 0.0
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
	if active:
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
	var collected:=_wipe_water(last_stock_point,body.position,capacity-water)
	_wipe_stains(last_stock_point,body.position)
	last_stock_point=body.position
	water+=collected
	var drained:=_rinse(body.position,water,dt)
	if collected>0 or drained>0:
		water-=drained
		body.set_meta("sponge_water_ml",water)
		body.mass += (collected - drained) / 1000.0
		body.get_node("FoodArt").self_modulate=Color.WHITE.lerp(Color("ab9586"),clampf(water/capacity,0,1))

func _rinse(point:Vector2,water:float,dt:float)->float:
	if water<=0 or not world.pan.faucet_on or not world.pan.faucet_art.can_rinse(point,Vector2(28,16)):return 0.0
	var drained:=minf(water,dt*80.0*world.pan.faucet_amount)
	world.pan.runoff.wiped_ml-=drained
	world.pan.runoff.drained_ml+=drained
	return drained

func _ready() -> void:
	position = Vector2(372, 750)
	z_index = 43
	painted = Art.food("sponge")
	if painted:
		footprint = Art.fit(painted, Vector2(0, -1), Vector2(56, 32))

func _draw() -> void:
	paint(self)

func paint(target: Node2D) -> void:
	if painted:
		var ink := Color.WHITE.darkened(absorbed_ml / CAPACITY_ML * .25 + compression * .08)
		var visible := Rect2(footprint.position + Vector2(0, 2 * compression), footprint.size)
		target.draw_texture_rect(painted, visible, false, ink)
	if active and absorbed_ml>1.0:
		for i in 3:
			var phase:=fmod(rinse_phase+i*.37,1.0)
			target.draw_circle(Vector2(-16+i*15,12+phase*4),1.0+minf(absorbed_ml/50.0,1.4),Color("91bdc9"))

func _input(event: InputEvent) -> void:
	if not world.controls_enabled: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = world.get_global_transform_with_canvas().affine_inverse() * event.position
		if not event.pressed and active:
			_move_over_surface(point)
			release_tool()
			get_viewport().set_input_as_handled()
		elif event.pressed and footprint.grow(3).has_point(point - position) and not is_instance_valid(world._held) and not world._knife_held and not world.has_active_utensil() and not world.pan.active:
			active = true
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
	absorbed_ml+=_wipe_water(before,position,CAPACITY_ML-absorbed_ml)
	_wipe_stains(before,position)
	queue_redraw()

func _wipe_stains(before:Vector2,after:Vector2)->void:
	if before.is_equal_approx(after):return
	for body in world._foods.get_children():
		if body.is_queued_for_deletion() or not body.get_meta("overflow", false): continue
		var nearest := Geometry2D.get_closest_point_to_segment(body.position, before, after)
		if nearest.distance_to(body.position) < 35: world._wipe_spill_at(body.position, true)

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
	world.held_changed.emit("")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT: release_tool()
