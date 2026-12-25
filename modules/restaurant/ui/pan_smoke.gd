extends Node2D
## Smoke in the fixed cooking view. The old burner spill detector belongs
## to the movable kitchen. This view has no exposed burner or cleanup desk.
const SOOT = preload("res://modules/restaurant/assets/charred_truck.gdshader")
const ALARM_DOSE := 4.5
var lens
var game
var exposure := 0.0
var oil_ml := 0.0
var alarm_count := 0
var strength := 0.0
var _faces := {}
var _wisps := {}
var _alarm_sources := {}
var _clock := 0.0
var _cooldown := 0.0
var _bells := 0
var _next_bell := 0.0
var _charcoal := ColorRect.new()
var _copy := BackBufferCopy.new()

func _ready() -> void:
	name = "PanSmoke"
	lens = get_parent()
	game = lens.game
	z_index = 5
	_copy.copy_mode = BackBufferCopy.COPY_MODE_DISABLED
	add_child(_copy)
	_charcoal.name = "SmokedKitchen"
	_charcoal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_charcoal.size = lens.size
	var ink := ShaderMaterial.new()
	ink.shader = SOOT
	_charcoal.material = ink
	_charcoal.hide()
	add_child(_charcoal)
	lens.visibility_changed.connect(_reset)

func _reset() -> void:
	_step = 0.0
	_faces.clear()
	_wisps.clear()
	_alarm_sources.clear()
	_bells = 0
	strength = 0.0
	exposure = 0.0
	_cooldown = 0.0
	_copy.copy_mode = BackBufferCopy.COPY_MODE_DISABLED
	_charcoal.hide()
	queue_redraw()

var _step := 0.0

func _physics_process(delta:float) -> void:
	if not lens.visible or not game.world.simulation_running or game.modal.visible: return
	var w = game.world
	_step += delta
	if _step<1.0/30.0: return
	var dt := _step
	_step = 0.0
	_clock += dt
	_cooldown = maxf(0,_cooldown-dt)
	var dry:bool = w.pan.water_ml<30.0 and not w.lid.covered
	var hot:bool = dry and w.truck_burner.lit() and w.reactions.pan_c>165
	oil_ml = w.material_play.hot_oil
	var worst := 0.0
	var smoke := 0.0
	var live := {}
	_wisps.clear()
	for key in lens.pieces:
		var record:Dictionary = lens.pieces[key]
		# A consumed drop may be freed in physics one tick before the
		# close-up rebuilds its list. Validate before typed assignment.
		if not is_instance_valid(record.body): continue
		var food:RigidBody2D = record.body
		if food.is_queued_for_deletion() or not food.get_meta("enrolled",false): continue
		if food.has_meta("liquid_state") or food.get_meta("plated",false): continue
		var state:Dictionary = food.get_meta("thermal",{})
		if state.is_empty(): continue
		var side := int(state.get("contact_face",0))
		var face_c := float(state.faces_c[side])
		var scorch := maxf(float(state.char[0]),float(state.char[1]))
		var contact:Dictionary = _faces.get(key,{"side":side,"seconds":0.0,"dose":0.0})
		live[key] = true
		if side!=contact.side:
			contact = {"side":side,"seconds":0.0,"dose":0.0}
		# Follow the real face change at the apex, not a spatula click.
		var unattended:bool = hot and food.get_meta("on_hot_metal",false) and (face_c>123 or float(state.char[side])>.015) and not food.turning
		if unattended:
			contact.seconds += dt
		else:
			contact.seconds = maxf(0,contact.seconds-dt*2)
		var oil_risk := smoothstep(15,32,oil_ml)
		var dwell := smoothstep(2.0,5.0,contact.seconds)
		var hot_metal := smoothstep(165,205,w.reactions.pan_c)
		# With no oil, wait for a genuinely charred contact face. Heat
		# alone, steam, or a flipped piece should never earn this.
		var dry_burn:bool = game.session.heat_level=="high" and float(state.char[side])>preload("res://modules/restaurant/domain/food_thermal.gd").SCORCH_AT
		var risk:=1.0 if dry_burn else oil_risk
		if unattended and risk>0 and contact.seconds>2:
			contact.dose += dt*risk*dwell*(.45+.55*hot_metal)
		else:
			contact.dose = maxf(0,contact.dose-dt*1.8)
		_faces[key] = contact
		worst = maxf(worst,contact.dose)
		var browned := smoothstep(.48,.95,float(state.brown[side]))
		var residual := smoothstep(95,160,face_c) if dry else 0.0
		var burnt := smoothstep(.003,.16,scorch)*smoothstep(38,86,maxf(state.faces_c[0],state.faces_c[1])) if dry else 0.0
		var amount := maxf(burnt,maxf(browned*.27,contact.dose/ALARM_DOSE)*residual)
		if _alarm_sources.has(key): amount = maxf(amount,smoothstep(.55,4.7,_cooldown))
		if amount>.02:
			_wisps[key] = {"at":record.art.position,"amount":amount}
			smoke = maxf(smoke,amount)
	for key in _faces.keys():
		if not live.has(key): _faces.erase(key)
	exposure = worst
	if _cooldown<=0: _alarm_sources.clear()
	if _cooldown<=0 and exposure>=ALARM_DOSE:
		_trip()
	# The smoke thins after the flame goes out. The original burnt sides stay
	# burnt, and the same food can still be turned, plated or set aside.
	strength = move_toward(strength,maxf(smoke,smoothstep(1.2,4.3,_cooldown)),dt*1.6)
	_charcoal.visible = _cooldown>1.2
	_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT if _charcoal.visible else BackBufferCopy.COPY_MODE_DISABLED
	if _charcoal.visible:
		_charcoal.material.set_shader_parameter("amount",smoothstep(1.2,4.3,_cooldown))
	if _bells>0 and _clock>=_next_bell:
		w.audio.play_effect("bell",.80,1.32 if _bells!=2 else 1.15)
		_next_bell = _clock+.34
		_bells -= 1
	queue_redraw()

func _trip() -> void:
	alarm_count += 1
	_cooldown = 6.0
	_bells = 3
	_next_bell = _clock+.13
	for key in _faces:
		if _faces[key].dose>=ALARM_DOSE*.8: _alarm_sources[key] = true
	_faces.clear()
	game._change_heat("off")
	game.world.audio.play_effect("hot_drop",.65)
	# Same archive, guarded write, pending retry and bilingual achievement
	# as the free kitchen. No unavailable "clear counter" action here.
	if game._persist_achievements(false,"charred_kitchen"):
		lens.note("烟太大，已关火","Smoke! Heat off.")
	else:
		lens.note("成就待保存","Save pending")

func _draw() -> void:
	if strength<.012: return
	var sources := 0
	for key in _wisps:
		if sources>=6: break
		sources += 1
		var point:Vector2 = _wisps[key].at
		var density := minf(strength,_wisps[key].amount)
		# Overlap two low-contrast plumes. Wind travels up the column, so
		# adjacent wisps curl together without marching in lockstep.
		for layer in 2:
			var seed := float(key%17)*.73 + layer*2.9
			for i in 22:
				var rise := fposmod(_clock*(.43+.047*layer)+(i+seed)/22.0,1.0)
				var wave := _clock*1.7-rise*7.2+seed
				var drift := Vector2(sin(wave)*(6.0+18*rise)+12*cos(.86*_clock-rise*4.7)+7*layer,-rise*(189+21*layer))
				var radius := (6.0+rise*36.0)*(1+.18*sin(wave*1.63))
				var alpha := sin(PI*rise)*density*lerpf(.058,.098,density)
				draw_circle(point+drift,radius*1.4,Color(.21,.18,.15,alpha*.52),true,-1,true)
				draw_circle(point+drift,radius,Color(.065,.056,.052,alpha),true,-1,true)
				draw_circle(point+drift-Vector2(radius*.32,3),radius*.68,Color(.55,.53,.51,alpha*(.56-.44*density)),true,-1,true)
