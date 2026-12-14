extends "res://tests/truck_sign_input.gd"
## Isolated mid-day street visit. The inherited test walks through the
## original paper tab, checks the door edges and reaches the working kitchen.
const Ink = preload("res://scripts/campaign/music_card_ink.gd")
const Card = preload("res://scripts/campaign/music_pop_up.gd")

class EdgeProof extends Node2D:
	func _draw() -> void:
		var before := preload("res://assets/authoring/music_card_20261208/performers.webp")
		var after := Ink.performers()
		draw_rect(Rect2(0,0,1600,900), Color("f5e7d4"))
		for i in 2:
			var base := float(i) * 800.0
			var sheet := before if i==0 else after
			draw_rect(Rect2(base+8,10,784,500),Color("43b9d7"))
			draw_texture_rect_region(sheet,Rect2(base+70,12,660,495),Rect2(160,80,120,90))
			draw_texture_rect_region(sheet,Rect2(base+40,524,720,360),Rect2(435,603,170,85))

func capture(tag: String) -> void:
	await super.capture(tag)
	if tag != "sign":
		return
	var road = host._street_road
	var post := road.world.get_node_or_null("TruckWildlifeSign") as Sprite2D
	check(is_instance_valid(post) and post.texture != null,"marker on the community road")
	if post == null or post.texture == null:
		return
	var foot := post.get_global_transform_with_canvas() * (post.offset + Vector2(611,1200))
	var cone: Vector2 = road.world.get_global_transform_with_canvas() * Vector2(11874,651)
	check(foot.distance_to(cone)<.5,"post touches cone")
	var center := post.get_global_transform_with_canvas() * (post.offset + Vector2(615,410))
	check(Rect2(0,0,1600,900).has_point(center),"arrival frames the marker")
	check(post.get_index() < host.walker.get_index(),"courier crosses in front")
	var entry: Button = host._shop_fronts.food_truck.door
	check(not entry.get_global_rect().has_point(center),"decorative paint outside doorway")
	var bubble := road.world.get_node_or_null("Resident_chef/ChefCatBubble") as Control
	if is_instance_valid(bubble) and bubble.is_visible_in_tree():
		var label := entry.get_node("TruckDoorSign") as Control
		check(not label.get_global_rect().grow(10.0).intersects(bubble.get_global_rect()),"chef and door stay separate")
		await aim(bubble.get_global_rect().get_center())
		check(root.gui_get_hovered_control()==bubble,"talking remains available")
	await aim(center)
	check(root.gui_get_hovered_control()!=entry, "decoration does not trigger kitchen")
	for minute in [540,720,1050,1200]:
		road.set_time_of_day(float(minute))
		check(post.modulate.is_equal_approx(host.walker.modulate),"period tint %d"%minute)
		if host.campaign.journey.state.day == 1:
			await super.capture("outside-%d"%minute)
	road.set_time_of_day(780.0)
	await aim(entry.get_node("TruckDoorSign").get_global_rect().get_center())
	if host.campaign.journey.state.day not in [1,5]:
		return
	var art := Ink.performers().get_image()
	var solo := Ink.raccoon().get_image()
	check(art.get_size()==Vector2i(605,974) and solo.get_size()==Vector2i(263,274),"original registration")
	check(art.has_mipmaps() and solo.has_mipmaps(),"mips regenerated after masking")
	check(art.get_pixel(259,148).a==0.0 and solo.get_pixel(254,142).a==0.0,"second stroke removed")
	check(art.get_pixel(239,150).a>.96 and solo.get_pixel(234,144).a>.96,"paw retained")
	check(art.get_pixel(517,650).a==0.0 and art.get_pixel(514,679).a>.90,"cloud removed from tail, green paint retained")
	check(art.get_pixel(253,752).a==0.0,"loose sky fleck removed")
	var overlay := CanvasLayer.new()
	overlay.layer=120
	root.add_child(overlay)
	var proof := EdgeProof.new()
	overlay.add_child(proof)
	await super.capture("ink-check")
	proof.queue_free()
	var leaf := Card.new()
	overlay.add_child(leaf)
	leaf.position=Vector2(96,86)
	leaf.size=Vector2(1408,788)
	leaf.set_open(true)
	await super.capture("inspection-open")
	leaf.opening=.77
	await super.capture("inspection-turn")
	leaf.set_open(false)
	leaf.set_open(true)
	await super.capture("inspection-reopen")
	overlay.queue_free()
	await process_frame
