extends SceneTree

const Host = preload("res://scripts/rebuild/final_playable.gd")
const Arrival = preload("res://scripts/rebuild/street_arrival.gd")
const ROADS = [
	["post_office","chess_stall","bookstore"],
	["tarot_shop","record_store","statue"],
	["community_center","grocery","market","food_truck"],
	["residential","lookout","bus_stop"]
]
var host: Control
var out := ""
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): out=arg.trim_prefix("--qa-out=")
	if out.is_empty() or not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
		quit(2)
		return
	call_deferred("run")

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error(label)

func run() -> void:
	root.unfocusable=true
	root.size=Vector2i(960,540)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	host=current_scene as Host
	host.allow_display_changes=false
	host.core.new_game()
	host.campaign.journey.new_journey()
	var journey=host.campaign.journey
	journey.state.intro_seen=true
	for day in range(1,6):
		journey.state.day=day
		journey.state.minute=[590,720,810,1030,1150][day-1]
		host.preferences.values.language="en" if day%2==0 else "zh"
		var visits:=0
		for destinations: Array in ROADS:
			host.core.state.location=destinations[0]
			host._world(destinations[0])
			await process_frame
			var road=host._street_road
			for id: String in destinations:
				host.core.state.location=id
				Arrival.place(road,id)
				road.camera_director.frame_foot(road.courier.foot.x,road.world.size.x,true)
				road.world.position.x=-road.camera_director.scroll
				await process_frame
				await RenderingServer.frame_post_draw
				var prefix: String = "day %d %s "%[day,id]
				verify(road.art.texture!=null and road.art.is_visible_in_tree() and road.art.mouse_filter==Control.MOUSE_FILTER_IGNORE,prefix+"street paint leaves input available")
				verify(road.art.z_index<road.courier.z_index and road.courier.is_visible_in_tree(),prefix+"Anne in front of the street painting")
				var foot: Vector2 = road.world.get_global_transform_with_canvas()*road.courier.foot
				verify(foot.x>=0 and foot.x<=1601 and foot.y>0 and foot.y<=901,prefix+"walkway in frame")
				if id=="chess_stall":
					var guest=road.world.get_node("ChessVisitor")
					verify(not guest.figure.z_as_relative and guest.figure.z_index<road.courier.z_index and road.courier.z_index<guest.z_index,prefix+"visitor on back line, bubble on front line")
				if day==1 or id=="chess_stall":
					root.get_texture().get_image().save_jpg(out.path_join("day%d-%s.jpg"%[day,id]),.83)
				visits+=1
		print("LANDMARK_DAY ",day," visits=",visits," errors=",failures.size())
	print("LANDMARK_DEPTH ",checks," checks, ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)
