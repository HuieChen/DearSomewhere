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

func sample_luma(frame: Image, world: Control, source: Vector2, radius := 1) -> float:
	var logical := world.get_global_transform_with_canvas() * (source * 1.5)
	var pixel := Vector2i(logical * Vector2(frame.get_size()) / Vector2(1600,900))
	if not Rect2i(Vector2i.ZERO, frame.get_size()).grow(-radius).has_point(pixel):
		check(false,"sample outside the arrival frame %s"%source)
		return 0.0
	var total := 0.0
	for x in range(pixel.x-radius,pixel.x+radius+1):
		for y in range(pixel.y-radius,pixel.y+radius+1):
			total += frame.get_pixel(x,y).get_luminance()
	return total / pow(2 * radius + 1, 2)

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
	var grass: Vector2 = road.world.get_global_transform_with_canvas() * (Vector2(7696,518)*1.5)
	check(foot.distance_to(grass)<.5,"post rooted in grass between the short stake and the stump")
	var center := post.get_global_transform_with_canvas() * (post.offset + Vector2(615,328))
	check(Rect2(0,0,1600,900).has_point(center),"arrival frames the marker")
	check(post not in road.ambient_figures,"street paint independent of actor tint")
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
	var levels := {}
	var strip := Image.create(4*304,244,false,Image.FORMAT_RGB8)
	for minute in [540,720,1050,1125,1200,1890]:
		road.set_time_of_day(float(minute))
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		var board := sample_luma(shot,road.world,Vector2(7696,422),17)
		var left := sample_luma(shot,road.world,Vector2(7676,515))
		var right := sample_luma(shot,road.world,Vector2(7716,515))
		var base := sample_luma(shot,road.world,Vector2(7696,518))
		check(base+.06<maxf(left,right),"base sits in a contact shadow %d"%minute)
		levels[minute]=board
		print("VERGE ",minute," face=",board," left=",left," right=",right)
		check(foot.distance_to(post.get_global_transform_with_canvas() * (post.offset + Vector2(611,1200)))<.5,"steady across light change %d"%minute)
		if minute==540:check(left>right+.025,"morning shadow falls right")
		if minute==1050:check(right>left+.025,"sunset shadow falls left")
		if minute==1200:check(absf(right-left)<.025,"night has no long shadow")
		if host.campaign.journey.state.day == 1:
			shot.save_png(out.path_join("outside-%d.png"%minute))
			var panel := [540,720,1050,1200].find(minute)
			if panel >= 0:
				shot.convert(Image.FORMAT_RGB8)
				strip.blit_rect(shot,Rect2i(0,342,304,244),Vector2i(panel*304,0))
	check(levels[1200]<levels[720]*.70 and levels[1200]>.16,"readable subdued board at night")
	check(absf(levels[1125]-lerpf(levels[1050],levels[1200],.5))<.025,"gradual dusk")
	check(absf(levels[1890]-lerpf(levels[1200],levels[540],.5))<.025,"next morning from cumulative minutes")
	road.set_time_of_day(780.0)
	if host.campaign.journey.state.day == 1:
		strip.save_png(out.path_join("verge.png"))
		var start: Vector2 = host.walker.foot
		for point in [Vector2(11544,872),Vector2(11360,872),start]:
			host.walker.walk_to(point)
			var until := Time.get_ticks_msec()+4500
			while host.walker.walking and Time.get_ticks_msec()<until:
				await process_frame
			await create_timer(.52).timeout
			check(host.walker.foot.distance_to(point)<2,"walker passes the sign and returns %s"%point)
			await super.capture("walk-%d"%int(point.x))
		await create_timer(.6).timeout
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
