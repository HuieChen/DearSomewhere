extends SceneTree
## Deterministic comparison of all stock entries. For rendered service use
## truck_counter_service_input.gd with SHOP_QA_HOLD set to 1.
var errors: Array[String] = []
var total := 0

func _initialize() -> void:
	var patch := OS.get_environment("SHOP_QA_PATCH")
	if not patch.is_empty() and not ProjectSettings.load_resource_pack(patch,true):
		quit(3)
		return
	create_timer(48).timeout.connect(func(): quit(8))
	run.call_deferred()

func check(ok:bool, name:String) -> void:
	total += 1
	if not ok:
		errors.append(name)
		printerr("FAIL ",name)

func run() -> void:
	var model = load("res://modules/restaurant/domain/ingredient_behavior.gd")
	var engine = load("res://modules/restaurant/domain/food_thermal.gd")
	var catalog:Array = JSON.parse_string(FileAccess.get_file_as_string("res://modules/restaurant/data/ingredients.json"))
	var raw:={}
	var cooked:={}
	var snapshot = load("res://modules/restaurant/domain/food_snapshot.gd")
	var results := {}
	var inert := 0
	var pour := 0
	for d in catalog:
		var id:String = d.id
		var profile:Dictionary = model.for_id(id)
		if id in engine.INERT:
			inert+=1
			check(profile.is_empty() and not engine.profile(d).edible,"inert "+id)
			continue
		if d.has("dispense_mode"):
			pour+=1
			check(profile.is_empty() and d.dispense_mass>0,"pour "+id)
			continue
		if profile.is_empty():
			check(false,"missing "+id)
			continue
		var mass:float = d.mass*.5
		var s:Dictionary = engine.make_state(d,mass,.5)
		var salty:Dictionary=s.duplicate(true)
		for i in 150:
			model.rest(s,id,1./30.,false)
			model.rest(salty,id,1./30.,true)
		var dew := float(s.get("beads_kg",0.))
		check(dew>=0 and dew<=s.water_kg and dew<=float(salty.get("beads_kg",0)) and s.water_kg==salty.water_kg,"rest "+id)
		raw[id]=s.duplicate(true)
		var part:Dictionary = engine.split_state(s,.37)
		check(absf(float(part.get("beads_kg",0))-dew*.37)<.000001,"split "+id)
		var shed := 0.
		for i in 900:
			var live:float = mass-shed-s.evaporated_kg
			engine.advance(s,d,1./30.,153.,96.,false,live,58.)
			shed+=float(model.drain(s,mass-shed-float(s.evaporated_kg),1./30.))
		check(snapshot.thermal_valid(s),"presentation preserves "+id)
		var malformed:Dictionary = s.duplicate(true)
		malformed.released_kg=-.1
		check(not snapshot.thermal_valid(malformed),"reject negative release "+id)
		cooked[id]=s
		var shape:Vector2 = engine.shape(s,d)
		check(shape.is_finite() and shape.x>0 and shape.y>0 and s.water_kg>=0 and s.liquid_kg+s.evaporated_kg+shed<=mass+.000001,"retained "+id)
		check(absf(s.water_kg+s.evaporated_kg+shed-mass*engine.profile(d).water)<.000001,"water "+id)
		results[id]={"rest":dew/mass,"shed":shed/mass,"liquid":s.liquid_kg/mass,"shape":str(shape),"pattern":profile.pattern}
	check(results.zucchini.liquid>.2 and results.apple.liquid<results.zucchini.liquid,"different cooking times for fibres and apple flesh")
	check(results.size()==63 and pour==19 and inert==26,"stock coverage")
	check(results.tomato.rest>results.carrot.rest and results.tomato.liquid>.1,"tomato softens without forced stirring")
	check(results.mushroom.shed>results.carrot.shed and results.mushroom.liquid==0,"mushroom shrinks without melting")
	check(results.butter.liquid>.5 and results.cheese.liquid>0 and results.carrot.liquid==0,"phase boundaries")
	var out := OS.get_environment("SHOP_QA_DIR")
	if not out.is_empty():
		if DisplayServer.get_name()!="headless":
			await sheet(catalog,raw,false,out)
			await sheet(catalog,cooked,true,out)
		FileAccess.open(out+"/reactions.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("INGREDIENTS ",results.size()," ",pour," ",inert," checks=",total," issues=",errors)
	quit(0 if errors.is_empty() else 1)

func sheet(catalog:Array,states:Dictionary,hot:bool,out:String) -> void:
	var art = load("res://modules/restaurant/world/food_fragment.gd")
	var lib = load("res://modules/restaurant/assets/sprite_library.gd")
	var engine = load("res://modules/restaurant/domain/food_thermal.gd")
	var panel:=ColorRect.new()
	root.size=Vector2i(1280,720)
	panel.size=Vector2(1600,900)
	panel.color=Color("f4deb6")
	root.add_child(panel)
	var n:=0
	for d in catalog:
		var id:String=d.id
		if not states.has(id): continue
		var hull:PackedVector2Array=lib.body_outline(lib.art_id(d))
		var clip:=Geometry2D.intersect_polygons(hull,PackedVector2Array([Vector2(-160,-160),Vector2(160,-160),Vector2(160,0),Vector2(-160,0)]))
		if clip.is_empty():
			print("No upper section ",id)
			continue
		var part=art.new()
		part.definition=d
		part.thermal=states[id]
		part.polygon=clip[0]
		part.position=Vector2(86+(n%9)*177,67+floorf(n/9.0)*127)
		var extent := Rect2(hull[0],Vector2.ZERO)
		for v in hull: extent=extent.expand(v)
		var factor := minf(2.1, minf(126./extent.size.x,110./extent.size.y))
		part.scale=engine.shape(part.thermal,d)*factor
		panel.add_child(part)
		var title:=Label.new()
		title.text=d.name if OS.get_environment("SHOP_QA_LANG")!="en" else id.trim_prefix("bell_pepper_")
		title.modulate=Color("472f20")
		title.add_theme_font_size_override("font_size",17)
		title.position=part.position+Vector2(-72,30)
		title.size=Vector2(144,21)
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		panel.add_child(title)
		n+=1
	check(n==63,"render full stock")
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+("/pan.png" if hot else "/cuts.png"))
	panel.queue_free()
	await process_frame
