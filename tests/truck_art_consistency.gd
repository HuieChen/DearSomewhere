extends "res://tests/truck_counter_service_input.gd"
## Same street, service and input as the regular truck test. The art-specific
## route visits the second cupboard page before unpacking the selected items.
const Pictures := preload("res://modules/restaurant/assets/sprite_library.gd")
const OBJECTS := {
	"baseball_bat": Vector2(378,397), "computer_mouse": Vector2(360,394),
	"perfume": Vector2(297,400), "doll": Vector2(396,426),
	"lipstick": Vector2(164,416), "rubber_duck": Vector2(396,387)
}

func check_art() -> void:
	for id: String in OBJECTS:
		var tex := Pictures.food(id)
		if not verify(tex != null and tex.get_size() == OBJECTS[id], "prepared cutout " + id): continue
		verify(tex == Pictures.food(id), "same object on return " + id)
		var hull := Pictures.body_outline(id)
		var bounds := Pictures.support_rect(id)
		var fit := Pictures.fit(tex,Vector2.ZERO,Vector2(78,78))
		var mask := BitMap.new()
		mask.create_from_image_alpha(tex.get_image(),0.15)
		var material := false
		var outside := false
		var valid := hull.size() >= 3
		for y in range(0,mask.get_size().y,13):
			for x in range(0,mask.get_size().x,13):
				var p := fit.position + (Vector2(x,y) + Vector2(.5,.5)) * fit.size / tex.get_size()
				var present := mask.get_bit(x,y)
				var body := p * Pictures.physical_art_scale(id)
				valid = valid and (Pictures.authored_alpha_at(id,body) > .15) == present
				if present:
					material = true
					valid = valid and bounds.grow(.1).has_point(p)
				else: outside = true
		verify(valid and material and outside, "paint and picking share a silhouette " + id)
	for index: int in Pictures.TABLEWARE:
		var tool := Pictures.gear(index)
		if not verify(tool != null, "tableware %d" % index): continue
		var pixels := tool.get_image()
		verify(pixels.get_size() == Pictures.TABLEWARE[index][1], "tool footprint %d" % index)
		verify(pixels.get_pixel(0,0).a < .10 and pixels.get_pixelv(pixels.get_size()/2).a > .7, "clear edge and solid centre %d" % index)
		if index == 4:
			verify(pixels.get_pixel(74,32).a < .1 and pixels.get_pixel(74,64).a < .1, "slotted wooden blade")

func visit(day:int,place:String,minute:int) -> void:
	tag = "%d-objects-%s" % [day,lang]
	host.campaign.journey.state.day = day
	host.campaign.journey.state.minute = minute
	host.core.state.minute = minute
	host.core.state.location = host.campaign._district(place)
	host._world(place)
	await create_timer(.30).timeout
	host.walker.foot = Vector2(float(host._shop_fronts[place].x),872)
	host._refresh_shop_fronts()
	key(KEY_E)
	await settle()
	var view:Control = host.modal
	if not verify(is_instance_valid(view) and view.name == "FoodTruckKitchen","kitchen mounted"): return
	var game = view.kitchen
	var flow = game.service
	if not await wait_stage(flow,"order"): return
	await create_timer(.74).timeout
	if not await finish_line(view,"order") or not await wait_stage(flow,"ready"): return
	await click(flow.start,view)
	if not await wait_stage(flow,"basket"): return
	var basket = flow.basket
	verify("fish" not in basket.groups[0] and "salmon" not in basket.groups[0], "no retired fish in stock")
	await click(basket.tabs[1],view)
	await click(basket.right,view)
	await create_timer(.22).timeout
	await snap("cupboard")
	check_art()
	var i := 0
	for id: String in OBJECTS:
		if id == "perfume":
			verify(game.world.get_dispense_mode(game._definition(id)) == "pour" and not basket.slots.has_node(id), "a pour bottle stays out of the dry basket")
			continue
		var button := basket.slots.get_node_or_null(id) as Button
		if not verify(is_instance_valid(button), "visible on shelf " + id): return
		verify(button.get_node("Art").texture == Pictures.food(id), "shelf uses prepared " + id)
		await click(button,view)
		await create_timer(.18).timeout
		if not verify(id in basket.selected, "pick " + id): return
		verify(basket.slots.get_node(id+"/Art").texture == Pictures.food(id), "basket uses prepared " + id)
		i += 1
		if i == 3 or i == 5:
			await snap("basket-%s" % i)
			for selected: String in basket.selected.duplicate():
				await click(basket.slots.get_node(selected),view)
				await create_timer(.15).timeout
			verify(basket.selected.is_empty(), "restore the shelf")
	var plate = game.world.plate
	verify(plate.hits(plate.center) and not plate.hits(plate.hit_rect().position), "pick plate rim correctly")
	key(KEY_ESCAPE)
	await create_timer(.32).timeout
	if not verify(game.modal.visible and game._modal_kind == "pause", "pause from cupboard"): return
	var close:Button = game.modal_body.find_child("EndShift",true,false)
	if not verify(is_instance_valid(close) and close.is_visible_in_tree(),"exit shift"): return
	await click(close,view)
	await create_timer(.28).timeout
	if not verify(game._modal_kind == "result","end shift recap"): return
	await click(view.get_node("CloseCooking"))
	await settle()
	verify(host.view == "world" and not is_instance_valid(host.modal),"street restored")
	var days := OS.get_environment("SHOP_QA_DAYS")
	var route := [1,2,3,4,5] if days.is_empty() else [4,5,1,2,3].filter(func(d):return str(d) in days)
	if day == route.back():
		host.sound.shutdown()
		await create_timer(.45).timeout
