extends SceneTree
## Verify every stocked object's pickup art, material and, when allowed, its actual cut surfaces.
const Art = preload("res://modules/restaurant/assets/sprite_library.gd")
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures.append(label)

func run() -> void:
	var game = preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"repository_path":"user://catalogue_surfaces/book.json"})
	root.add_child(game)
	await process_frame
	game._close_modal()
	var world = game.world
	world.audio.muted = true
	var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string("res://modules/restaurant/data/ingredients.json"))
	var strokes := 0
	var rejected := 0
	for item: Dictionary in catalog:
		var id: String = item.id
		var texture: Texture2D = Art.food(id)
		check(texture != null and texture.get_width() >= 8, id + " has a physical illustration")
		check(world.spawn_ingredient(item), id + " spawns in the hand")
		var body: RigidBody2D = world._held
		if body == null: continue
		check(body.mass>0.0 and body.get_node_or_null("FoodArt")!=null, id+" has a material body")
		body.position = world.cutting_board.rect().get_center()
		world.drop_held(false,false)
		var polygon: PackedVector2Array = body.get_meta("fragment_polygon")
		check(polygon.size()>=3, id+" has a supported silhouette")
		var permitted := not bool(body.get_meta("is_container",false)) and bool(item.get("cuttable",true))
		var mass := body.mass
		var halves: Array = world.split_food(body,Vector2.RIGHT)
		if permitted and halves.is_empty():
			# A natural opening between stalks or paper pieces can miss the first center line.
			for shift in [-9,9,-16,16]:
				halves = world.split_food(body,Vector2.DOWN,body.to_global(Vector2(0,shift)))
				if not halves.is_empty(): break
		check((halves.size()==2)==permitted,id+" obeys cuttable and container rules")
		if halves.size()==2:
			strokes += 1
			check(absf(halves[0].mass+halves[1].mass-mass)<.00001,id+" conserves mass across the cut")
			for part: RigidBody2D in halves:
				var art = part.get_node("FoodArt")
				var painted := false
				var empty := false
				for y in range(-66,67,3):
					for x in range(-66,67,3):
						var point := Vector2(x+.35,y+.35)
						if not Geometry2D.is_point_in_polygon(point,art.polygon):continue
						var alpha:float=Art.authored_alpha_at(id,point-art.art_offset)
						var hit:bool=world.food_hit(part,world.to_local(art.to_global(point)))
						if alpha>.65 and hit:painted=true
						if alpha<.01 and hit:empty=true
					if painted and empty:break
				check(painted,id+" painted slice can be picked up")
				check(not empty,id+" empty space in the cut silhouette stays clear")
		else: rejected += 1
		world.clear_workspace()
		await process_frame
		await process_frame
	print("CATALOG ",catalog.size()," cut=",strokes," whole or dispenser=",rejected)
	game.queue_free()
	await process_frame
	for failure in failures: push_error(failure)
	print("%s: catalogue materials and cut silhouettes, %d checks"%["PASS" if failures.is_empty() else "FAIL",checks])
	quit(0 if failures.is_empty() else 1)

