extends SceneTree
var host
var elapsed:=0.0
var out:="D:/Codex-build-cache/cooking-1206/qa"
var inputs:Array=[]
func _initialize():
	if not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):quit(2);return
	run.call_deferred()
func run():
	root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	host=load("res://scripts/rebuild/final_playable.gd").new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
	host.core.new_game();host.campaign.journey.new_journey();host.campaign.journey.state.intro_seen=true
	host.core.state.location="food_truck";host._world("food_truck")
	await create_timer(.4).timeout
	root.title="Dear Somewhere - Cooking Integration QA"
	host._chef_conversation(0)
	var timer:=Timer.new();timer.wait_time=2;timer.timeout.connect(record);root.add_child(timer);timer.start()
func record():
	var data:Dictionary={"utc":Time.get_datetime_string_from_system(),"location":host.core.state.location,"physics":Engine.physics_ticks_per_second}
	if is_instance_valid(host.modal):
		data.modal=str(host.modal.name)
		if host.modal.name=="FoodTruckKitchen":
			var k=host.modal.kitchen
			data.merge({"mouse":str(k.world.get_global_mouse_position()),"focus":k.world._focus,"knife_held":k.world._knife_held,"knife_handle":str(k.world._knife_handle_rect())})
			data.merge({"phase":k.session.phase,"panel":k._modal_kind if k.modal.visible else "", "foods":k.world._foods.get_child_count(),"held":is_instance_valid(k.world._held),"heating":k.session.heating,"served":k.session.served,"dish":k.session.dish,"pan":str(k.world.pan.rigid.position)})
	var f:=FileAccess.open(out+"/native-state.json",FileAccess.WRITE);f.store_string(JSON.stringify(data,"  "));f.close()
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out+"/native-current.png")
