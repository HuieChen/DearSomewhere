extends SceneTree
const Host=preload("res://scripts/rebuild/final_playable.gd")
var game:Control
var view:SubViewport
var checks:=0
var failures:Array[String]=[]
var measurements:Array=[]
var out:=""
var pointer:=Vector2(-1,-1)
func _initialize()->void:
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=").trim_suffix("/")+"/"
	if out.is_empty() or not OS.get_cmdline_user_args().has("--final-save=user://qa/map-response.json"):quit(2);return
	run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures.append(label);push_error(label)
func settle(seconds:float=.25)->void:await create_timer(seconds).timeout;await process_frame
func move(at:Vector2)->void:
	var event:=InputEventMouseMotion.new();event.position=at;event.global_position=at;event.relative=at-pointer;pointer=at
	view.push_input(event,true);await process_frame
func press(at:Vector2,down:bool)->void:
	var event:=InputEventMouseButton.new();event.position=at;event.global_position=at;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
	view.push_input(event,true);await process_frame
func key(code:Key,shift:=false)->void:
	for down:bool in [true,false]:
		var event:=InputEventKey.new();event.keycode=code;event.physical_keycode=code;event.pressed=down;event.shift_pressed=shift
		view.push_input(event,true);await process_frame
func check_white_pin(target:Control,label:String)->void:
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var pixels:=view.get_texture().get_image()
	for rise:float in [14.0,3.0]:
		var point:=Vector2i(target.get_global_transform()*(target.size*.5-Vector2(0,rise)))
		check(pixels.get_pixelv(point).is_equal_approx(Color.WHITE),label+" white pin at "+str(rise))

func run()->void:
	DirAccess.make_dir_recursive_absolute(out);root.unfocusable=true;Engine.max_fps=60
	view=SubViewport.new();view.size=Vector2i(1600,900);view.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(view);view.notify_mouse_entered()
	game=Host.new();game.allow_display_changes=false;view.add_child(game);game.size=Vector2(1600,900)
	game.core.new_game();game.campaign.journey.new_journey();game._post_office_room();await settle()
	for locale:String in ["zh","en"]:
		game.preferences.set_value("language",locale)
		for day:int in range(1,6):
			game.campaign.journey.state.day=day
			game._map();await settle()
			var map:Control=game.modal.find_child("Map_post_office",true,false).get_parent()
			var prefix:=locale+" day "+str(day)
			var target:Button=map.get_node("Map_community_center")
			var at:=target.get_global_rect().get_center()
			await move(Vector2(20,20));await settle(.7)
			var started:=Time.get_ticks_usec()
			await move(at)
			check(map._caption_target==target and map._caption.modulate.a>=.9,prefix+" name and pin visible in first input frame")
			while (map._caption_target!=target or map._caption.modulate.a<.9) and Time.get_ticks_usec()-started<1500000:await process_frame
			measurements.append({"locale":locale,"day":day,"first_hover_ms":(Time.get_ticks_usec()-started)/1000.0})
			await check_white_pin(target,prefix+" hover")
			var next:Button=map.get_node("Map_grocery")
			at=next.get_global_rect().get_center()
			await move(at)
			check(map._caption_target==next and map._caption.modulate.a>=.9,prefix+" moving directly to another building does not keep old name")
			for i:int in 8:await move(at+Vector2(6 if i%2==0 else -6,0))
			check(map._caption_target==next and map._caption.modulate.a>=.9,prefix+" small continuous pointer motion does not postpone feedback")
			await press(at,true)
			check(map._caption_target==next and map._caption.modulate.a>=.9,prefix+" held press keeps its label visible")
			await move(Vector2(20,20));await press(Vector2(20,20),false)
			check(not game.busy and is_instance_valid(game.modal),prefix+" release outside cancels travel")
			check(game.core.state.location=="post_office",prefix+" canceled selection leaves location intact")
			game._close();await process_frame
	# Cold and warm actual travel, not a direct call to a fake destination handler.
	game._map();await settle()
	var responsive:Control=game.modal.find_child("Map_post_office",true,false).get_parent()
	for locale:String in ["zh","en"]:
		game.preferences.set_value("language",locale)
		for dimensions:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440)]:
			view.size=dimensions;game.scale=Vector2(dimensions)/Vector2(1600,900)
			await settle(.05)
			for entry:Array in responsive.SOURCE_HOTSPOTS:
				var destination:String=entry[0]
				var button:Button=responsive.get_node("Map_"+destination)
				await move(button.get_global_rect().get_center())
				check(responsive._caption_target==button,locale+str(dimensions.x)+" immediate target "+destination)
				check(responsive._caption.text==responsive.DESTINATION_NAMES[destination][1 if locale=="en" else 0],locale+str(dimensions.x)+" exact name "+destination)
				check(responsive._caption.modulate.a==(0.0 if destination=="post_office" else 1.0),locale+str(dimensions.x)+" readable opacity "+destination)
				check(Rect2(Vector2.ZERO,Vector2(dimensions)).encloses(responsive._caption.get_global_rect()),locale+str(dimensions.x)+" label stays in window "+destination)
			if DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				view.get_texture().get_image().save_png(out+locale+"-"+str(dimensions.x)+".png")
			var post:Button=responsive.get_node("Map_post_office")
			var community:Button=responsive.get_node("Map_community_center")
			var at:=community.get_global_rect().get_center()
			await move(at);post.grab_focus();await process_frame
			check(responsive._caption_target==community,"programmatic focus preserves pointer label "+locale+str(dimensions.x))
			await key(KEY_TAB)
			check(responsive._caption_target==responsive.get_node("Map_chess_stall") and responsive._caption.modulate.a==1.0,"Tab feedback is immediate "+locale+str(dimensions.x))
			await check_white_pin(responsive.get_node("Map_chess_stall"),locale+" keyboard "+str(dimensions.x))
			await move(at+Vector2(2,0))
			check(responsive._caption_target==community and responsive._caption.modulate.a==1.0,"small pointer motion restores label after Tab "+locale+str(dimensions.x))
			post.grab_focus();await key(KEY_TAB,true)
			check(responsive._caption.modulate.a==0.0,"close focus clears destination "+locale+str(dimensions.x))
	game._close();view.size=Vector2i(1600,900);game.scale=Vector2.ONE;await settle(.1)
	game.campaign.journey.state.day=1
	var visits:Array=[] if OS.get_cmdline_user_args().has("--map-only") else ["community_center","market"]
	for destination:String in visits:
		game._map();await settle()
		var map:Control=game.modal.find_child("Map_post_office",true,false).get_parent()
		var button:Button=map.get_node("Map_"+destination)
		var at:=button.get_global_rect().get_center()
		await move(at);await press(at,true)
		var before:int=int(game.get_meta("completed_scene_changes",0))
		var minute:int=game.core.state.minute
		var started:=Time.get_ticks_usec()
		await press(at,false)
		check(game.busy,"travel accepts "+destination+" release immediately")
		if is_instance_valid(map):check(map._caption_target==button and map._caption.modulate.a>=.9,"selected destination remains visible during cold preparation "+destination)
		# Moving while the street loads must not repaint a different name.
		if is_instance_valid(map) and map.is_inside_tree():
			await move(map.get_node("Map_grocery").get_global_rect().get_center())
			if is_instance_valid(map) and map.is_inside_tree():
				check(map._active_destination()==button and map._caption_target==button and map._departing,"accepted stop survives pointer drift "+destination)
		# Rapid repeated input must not schedule a second trip.
		await press(at,true);await press(at,false)
		var deadline:=Time.get_ticks_msec()+30000
		while game.busy and Time.get_ticks_msec()<deadline:await process_frame
		measurements.append({"destination":destination,"arrival_ms":(Time.get_ticks_usec()-started)/1000.0})
		check(not game.busy,"travel completes "+destination)
		check(game.campaign.at(destination),"arrived at selected landmark "+destination)
		check(int(game.get_meta("completed_scene_changes",0))==before+1,"rapid input commits one trip "+destination)
		check(game.core.state.minute==minute,"map does not silently advance time "+destination)
	game.sound.shutdown();await settle(.4);game.queue_free();await process_frame;view.queue_free();await process_frame
	FileAccess.open(out+"receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures,"measurements":measurements,"method":"Actual packaged production host, SubViewport pointer/key input, normal clock. Day-specific map entry checks, not five full playthroughs."},"  "))
	print("MAP_RESPONSE ",checks," checks / ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
