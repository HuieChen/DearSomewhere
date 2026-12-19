extends "res://tests/truck_counter_service_input.gd"
## Controlled impacts through the mounted kitchen and its live audio bus.
## Real basket and board gestures are covered separately by truck_egg_rim.
const FOOD=preload("res://modules/restaurant/world/food_body.gd")
const KINDS={"carrot":"root","onion":"crisp","mushroom":"mushroom","tomato":"juicy","cabbage":"leaf","chicken":"protein","tofu":"delicate"}

func visit(day:int,place:String,minute:int)->void:
	if day!=1:return
	tag="landings"
	host.campaign.journey.state.minute=minute
	host.core.state.minute=minute
	host.core.state.location=host.campaign._district(place)
	host._world(place)
	await create_timer(.4).timeout
	host.walker.foot=Vector2(float(host._shop_fronts[place].x),872)
	await wait_for_chef()
	key(KEY_E)
	await settle()
	var view:Control=host.modal
	if not verify(is_instance_valid(view) and view.name=="FoodTruckKitchen","kitchen mounted"):return
	var game=view.kitchen
	var w=game.world
	var mixer=w.audio
	await create_timer(.7).timeout
	verify(mixer.truck_mix and mixer.focused and not mixer.muted,"gameplay sound active")
	var player:AudioStreamPlayer=mixer.effects.pan_contact
	verify(player.bus==mixer.effects.chop_mushroom.bus,"landing follows the kitchen volume")
	var takes:Dictionary={}
	var part=FOOD.new()
	part.mass=.085
	part.position=w.pan.point(Vector2(810,590))
	part.linear_velocity=Vector2(0,270)
	part.set_meta("cut",true)
	var saved_temp:float=w.reactions.pan_c
	for food:String in KINDS:
		var definition:Dictionary=game._definition(food)
		verify(definition.get("id","")==food,"sample from the game: "+food)
		part.set_meta("definition",definition)
		part.set_meta("id",food)
		w.reactions.pan_c=23.0
		food_mix.clear_buffer()
		mixer.play_food_drop(part)
		verify(mixer.last_landing==food+":"+KINDS[food],"matching soft contact "+mixer.last_landing)
		verify(player.playing and is_instance_valid(player.stream),"attack heard by audio player "+food)
		if player.stream!=null:takes[player.stream.get_instance_id()]=true
		mixer.play_food_drop(part)
		verify(not mixer.effects.pan_heat.playing,"cold metal does not hiss")
		await create_timer(.37).timeout
		listen(food)
	verify(takes.size()==7,"seven distinct recordings")
	var last=mixer._last_effect.get("pan_contact",-1)
	mixer.muted=true
	mixer.play_food_drop(part)
	mixer.play_basket(part.get_meta("definition"),true)
	verify(mixer._last_effect.get("pan_contact",-2)==last and not mixer.effects.basket_contact.playing,"mute prevents contact sounds")
	mixer.muted=false
	w.reactions.pan_c=175.0
	part.set_meta("id","tomato")
	part.set_meta("definition",game._definition("tomato"))
	food_mix.clear_buffer()
	mixer.play_food_drop(part)
	verify(mixer.effects.pan_heat.playing and player.playing,"wet food meets hot metal")
	await create_timer(.45).timeout
	listen("hot-tomato")
	part.free()
	w.reactions.pan_c=saved_temp
	host._close()
	await settle()

