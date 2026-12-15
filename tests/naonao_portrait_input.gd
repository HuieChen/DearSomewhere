extends "res://tests/truck_counter_service_input.gd"
## Separate story, chess and service checkpoints on a disposable save.
## Only the guest is selected here, not the result of cooking an order.
var portrait:Texture2D
var person:String
var art_key:String

func check_talk(talk:Control,label:String)->void:
	if not verify(is_instance_valid(talk),label+" dialogue"):return
	await create_timer(1.25).timeout
	verify(talk._right_art==art_key,label+" uses supplied art")
	var right:TextureRect=talk._right_portrait
	if not verify(is_instance_valid(right),label+" on stage"):return
	verify(right.texture==portrait and right.is_visible_in_tree(),label+" same source and visible")
	verify(right.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_CENTERED,label+" proportions")
	await snap(label)

func visit(day:int,place:String,minute:int)->void:
	tag="naonao"
	var cast=load("res://scripts/rebuild/supplied_character_art.gd")
	var guests=load("res://modules/restaurant/domain/truck_guests.gd")
	art_key=cast.portrait_key("闹闹")
	person="Naonao" if lang=="en" else "闹闹"
	verify(art_key=="cast/naonao_portrait.png" and art_key==cast.portrait_key("Naonao"),"speaker aliases")
	verify(guests.portrait("naonao")==art_key,"guest mapping")
	portrait=guests.texture("naonao")
	if not verify(portrait!=null and portrait.get_height()>1150,"original figure present"):return
	verify(guests.texture("naonao",true)==portrait,"waiting guest art")
	var j=host.campaign.journey
	var original:Dictionary=j.state.duplicate(true)
	j.state.day=4
	host.core.state.minute=743
	j.state.minute=743
	host.core.state.location="chess_stall"
	host._world("chess_stall")
	host.walker.foot.x=host.campaign._anchor("chess_stall")
	await settle()
	var visitor=host._street_road.world.get_node_or_null("ChessVisitor")
	if not verify(is_instance_valid(visitor) and visitor.guest=="Naonao","scheduled chess visit"):return
	verify(visitor.figure.texture!=portrait and visitor.figure.texture.get_height()==799,"street keeps the original small sprite")
	await snap("street")
	visitor.invite()
	await check_talk(host.modal,"invite")
	if not is_instance_valid(host.modal):return
	host.modal.finish()
	await settle()
	await create_timer(.4).timeout
	j.state.selected="old_quarrel"
	j.state.events.old_quarrel.collected=true
	j.state.events.old_quarrel.step=1
	var letter:Dictionary=j.event("old_quarrel").steps[1]
	verify(letter.speaker=="闹闹","fourth day authored conversation")
	host.campaign._start_conversation(letter)
	await check_talk(host.modal,"letter")
	verify(visitor.figure.self_modulate.a<.01,"no second Naonao behind the letter dialogue")
	if not is_instance_valid(host.modal):return
	host.modal.set_line_immediately("Anne","…")
	host.modal.set_line_immediately(person,"…")
	verify(host.modal._right_portrait.texture==portrait,"return after speaker change")
	host._close()
	await process_frame
	verify(visitor.figure.self_modulate.a>.99,"street character returns on close")
	j.state=original
	j.state.day=day
	j.state.minute=minute
	host.core.state.minute=minute
	host.core.state.location=host.campaign._district(place)
	host._world(place)
	await create_timer(.3).timeout
	host.walker.foot=Vector2(float(host._shop_fronts[place].x),872)
	host._refresh_shop_fronts()
	key(KEY_E)
	await settle()
	var view:Control=host.modal
	if not verify(is_instance_valid(view) and view.name=="FoodTruckKitchen","kitchen mounted"):return
	var game=view.kitchen
	var flow=game.service
	if not await wait_stage(flow,"order"):return
	if not await finish_line(view,"order") or not await wait_stage(flow,"ready"):return
	var found:Array=game.session.customers.filter(func(guest):return guest.id=="naonao")
	if not verify(not found.is_empty(),"regular guest exists"):return
	var guest:Dictionary=found[0].duplicate(true)
	game.session.current_customer=guest
	flow._arrive()
	if not await wait_stage(flow,"order"):return
	await check_talk(game.modal.get_node_or_null("GuestConversation"),"order")
	if not await finish_line(view,"order") or not await wait_stage(flow,"ready"):return
	await create_timer(.4).timeout
	var window=game.truck_room.window_guest
	verify(window.texture==portrait and window.is_visible_in_tree() and window.modulate.a>.9,"portrait returns behind the sill")
	verify(absf(window.size.aspect()-portrait.get_size().aspect())<.002,"window proportions")
	var covered:float=(631.-window.position.y)/window.size.y
	verify(covered>.43 and covered<.55,"sill masks lower body")
	await snap("window")
	flow.served({"customer_id":guest.id,"customer":guest.name,"feedback":guest.past_story})
	await check_talk(game.modal.get_node_or_null("GuestConversation"),"feedback")
	await finish_line(view,"feedback")
