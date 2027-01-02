extends Control
## Final-production flow. The previous GameSession and its save remain separate.
## Scene art is loaded from assets; code supplies only interaction and paper UI.
const Coast=preload("res://modules/letter_office/atelier/tide.gd")
const Core = preload("res://scripts/rebuild/final_case_state.gd")
const PhysicalArt = preload("res://scripts/rebuild/physical_art.gd")
const SpeechArt = preload("res://scripts/rebuild/authored_dialogue_art.gd")
const DraftStore = preload("res://scripts/rebuild/resolution_draft_store.gd")
const PaperMap = preload("res://scripts/rebuild/final_paper_map.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
const PaperPresentation = preload("res://scripts/ui/paper_presentation.gd")
const Walker = preload("res://scripts/rebuild/final_walker.gd")
const Sound = preload("res://scripts/ui/audio_feedback.gd")
const Workbench = preload("res://scripts/rebuild/mail_workbench.gd")
const PostalDesk = preload("res://scripts/rebuild/postal_desk.gd")
const PostOfficeInterior = preload("res://scripts/rebuild/post_office_layout_review.gd")
const ResolutionSlip = preload("res://scripts/rebuild/resolution_slip.gd")
const SceneDialogue = preload("res://scripts/rebuild/scene_dialogue.gd")
const Preferences = preload("res://scripts/ui/game_preferences.gd")
const SettingsPage = preload("res://scripts/ui/coastal_settings.gd")
const AuthoredCast = preload("res://scripts/rebuild/authored_cast.gd")
const SuppliedCast = preload("res://scripts/rebuild/supplied_character_art.gd")
const FieldCamera = preload("res://scripts/ui/field_camera.gd")
const CoverPaperButton = preload("res://scripts/ui/cover_paper_button.gd")
const BagMail = preload("res://scripts/campaign/authored_mail.gd")
const BagCampaignArt = preload("res://scripts/campaign/campaign_art.gd")
const BagFirstSeal = preload("res://scripts/campaign/first_letter_seal.gd")
const BagReceipt = preload("res://scripts/campaign/delivery_receipt.gd")
const AuthoredQuickbar = preload("res://scripts/rebuild/authored_quickbar.gd")
const BAG_PREVIEW := Rect2(698, 346, 204, 208)
const CampaignBoneTrade = preload("res://scripts/campaign/campaign_bone_trade.gd")
const LOCATIONS = ["post_office","community_center","bus_stop","lookout","residential","chess_stall","tarot_shop"]
const NAMES = {"post_office":"邮局","community_center":"社区中心","bus_stop":"公交站","lookout":"观景台","residential":"海阶居民楼","chess_stall":"树下棋摊","tarot_shop":"塔罗店"}
const PEOPLE = {"post_office":[],"community_center":["june_arlen","community_clerk"],"bus_stop":["chenyuan"],"lookout":["mira_vale"],"residential":["elsie_moran"],"chess_stall":["chenyuan"],"tarot_shop":[]}
const PERSON_ART = {"mira_vale":"CHAR_mira","june_arlen":"CHAR_june","chenyuan":"CHAR_chenyuan","elsie_moran":"CHAR_elsie","community_clerk":"CHAR_clerk"}
const DISPOSITION = {"deliver":"当面交付","delegate":"委托顺路交付","forward":"转至批准收信格","repair_and_reenter":"修复后重新入邮路","return_to_sender":"退回寄件人","hold_for_verification":"留待核实","unresolved_with_note":"记录未送原因","archive_review":"送交档案复核","file_officially":"归入正式档案","keep_at_desk":"留在 Desk B","supervisor_next_shift":"交下一班主管"}

var core: Node
var campaign:Node
var sound: Node
var stage: Control
var layer: Control
var walker: Control
var modal: Control:
	set(value):
		modal=value
		if is_instance_valid(sound):sound.focus_surface(value)
		if is_instance_valid(modal):
			modal.z_index=maxi(100,modal.z_index)
var status: Label
var _street_road:Control
# On Godot 4.7.2, native dependencies first opened recursively by a
# threaded GDScript load leave zero-reference objects at shutdown. Keep
# these small shared resources in the main-thread host. The two large
# script trees are still compiled on demand, off the input path.
const _STREET_MATERIALS := [
	preload("res://scripts/rebuild/street_atmosphere.gdshader"),
	preload("res://scripts/rebuild/fountain_water_only.gdshader"),
	preload("res://scripts/rebuild/truck_wildlife_sign.gdshader"),
]
const _KITCHEN_MATERIALS := [
	preload("res://modules/restaurant/assets/paper/ivory_fibers.png"),
	preload("res://modules/restaurant/assets/supplementary/faucet.png"),
	preload("res://modules/restaurant/assets/cooking_surface.gdshader"),
	preload("res://modules/restaurant/assets/oil_fire.gdshader"),
	preload("res://modules/restaurant/assets/pan_front.gdshader"),
	preload("res://modules/restaurant/assets/room_light.gdshader"),
	preload("res://modules/restaurant/world/gas_jets.gdshader"),
	preload("res://modules/restaurant/assets/charred_truck.gdshader"),
	preload("res://assets/audio/foley/door_open_soft.wav"),
	preload("res://assets/audio/foley/wood_piece.wav"),
	preload("res://assets/audio/foley/door_open.wav"),
	preload("res://assets/audio/foley/door_close_soft.wav"),
	preload("res://assets/audio/foley/tool_metal.wav"),
]
const STREET_SCENE_SCRIPT := "res://scripts/rebuild/coastal_road.gd"
var _street_scene_script:Script
var _first_atmosphere:ShaderMaterial
var _street_loading := false
var _preparing_gate:=false
signal gate_prepared
var _first_office_exit:=true
var _passage_images:Array[String]=[]
const TRUCK_IMPL := "res://modules/restaurant/restaurant.gd"
const TRUCK_SCRIPT := "res://scripts/campaign/food_truck_cooking.gd"
var _truck_script:GDScript
var _truck_loading := false
var _truck_opening := false
var _truck_entry_id := 0
const ChessVisitor:=preload("res://scripts/chess_corner/visitor.gd")
var corner_practice:Dictionary={}
var _shop_fronts:Dictionary={}
var clock: Label
var carried := ""
const Bookshop=preload("res://scripts/bookshop/room.gd")
var view := "title"
# Keep just the small preview made by the camera. It belongs to this
# journey, not to a letter, an album sleeve, or the outgoing mail export.
var _last_sky_print:Texture2D
var _last_sky_path:=""
var _sky_job:=-1
var _observation:Control
var _observation_hidden:Array=[]
var busy := false
var plan: Dictionary = {}
var actors: Control
var _world_before_dialogue := true
var _settings: Dictionary = {"volume":0.85}
var _tray_opened := false
var _briefing_pending := false
var _footer_shade: ColorRect
var _footer_timer: Timer
var _resolution_drafts: Dictionary = {}
var _desk_surface: Control
var post_office_room_index := 0
var _conversation_person := ""
var preferences:Node
var preferences_path := "user://final_v2/preferences_v1.json"
var _window_close_pending := false
var _next_output_check := 0
var _window_close_deferred := false
var allow_display_changes := true
var _display_apply_queued:=false
var _closeup_hidden_residents:Array[WeakRef]=[]
var _camera_hidden_ui:Array[WeakRef]=[]
var _photo_composition:RefCounted
var _bag_photos_visible:=false
# A detour into the bag can include a letter, a photograph or the map.
# Keep only the note's position, never the old Control or a saved decision.
var _bag_note_bookmark:Dictionary={}
var _photo_place_filter:=""
var _photo_favorites_only:=false
var _bag_photo_scroll:=0
var _bag_entries:Array[Dictionary]=[]
var _bag_slots:Array[Button]=[]
var _bag_selected_index:=0
var _bag_anchor:=""
var _bag_title_label:Label
var _bag_note_label:Label
var _bag_photo_texture_cache:Dictionary={}
var _photo_thumbnails:Dictionary={}
var _photo_thumbnail_order:Array[String]=[]
var _title_action_pending:=false
var _modal_dismissing_id:=0
var _modal_input_shield:Control
var _opening_passage:Control
var _morning_actor:TextureRect
var _morning_bubble:TextureButton
var _morning_hit:TextureButton

func _ready() -> void:
	get_tree().auto_accept_quit=false
	var th:=Theme.new()
	th.default_font=load("res://assets/fonts/DearRounded.tres")
	th.default_font_size=22
	UI.theme_writing_controls(th)
	th.set_stylebox("panel","TooltipPanel",UI.label_stock(Color("fff1dc"),Vector2(19,8)))
	th.set_color("font_color","TooltipLabel",Color("59473a"))
	th.set_font_size("font_size","TooltipLabel",18)
	theme=th
	core=Core.new()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--final-save="): core.save_path=arg.trim_prefix("--final-save=")
	add_child(core)
	core.save_failed.connect(func(message:String): _show_save_problem(_tr("没能保存进度。先留在这里，稍后再试。","Couldn’t save your progress. You can stay here and try again."),message))
	sound=Sound.new()
	sound.settings_path="user://final_v2/audio_settings.cfg"
	add_child(sound)
	preferences=Preferences.new()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--preferences="):preferences_path=arg.trim_prefix("--preferences=")
	if preferences_path=="user://final_v2/preferences_v1.json" and core.save_path.contains("/qa/"):preferences_path=core.save_path.get_base_dir()+"/preferences.json"
	preferences.path=preferences_path;add_child(preferences);preferences.load_settings()
	if not preferences.loaded:
		var old:Dictionary=sound.get_volumes();preferences.values.music=old.music;preferences.values.sfx=old.effects;preferences.values.ambience=old.ambience
		if sound.muted:preferences.values.master=0.0
	# Old hidden mute becomes the visible master control, without an invisible second mute.
	sound.set_muted(false)
	preferences.changed.connect(_apply_preference)
	_apply_audio_preferences()
	if preferences.loaded:_apply_display_preferences()
	campaign=preload("res://scripts/campaign/five_day_campaign.gd").new()
	add_child(campaign);campaign.setup(self)
	add_child(preload("res://scripts/ui/interaction_feedback.gd").new())
	preload("res://scripts/ui/scene_passage.gd").prepare_frames()
	_warming_arrival=true
	_title()
	_warm_arrival_art()
	add_child(preload("res://scripts/ui/modal_focus.gd").new())
	add_child(preload("res://scripts/ui/background_frame_budget.gd").new())

var _warming_arrival:=false
var _priming_intro:=false

func _warm_arrival_art()->void:
	# Submit the cover first. Defer unrelated decoding to successive
	# frames, keeping the existing early Skip and Resume fence active.
	await get_tree().process_frame
	if not is_inside_tree():return
	await get_tree().process_frame
	if not is_inside_tree():return
	preload("res://scripts/rebuild/authored_dialogue_art.gd").prepare_first_conversation()
	await get_tree().process_frame
	if not is_inside_tree():return
	preload("res://scripts/campaign/campaign_art.gd").prepare_first_letter()
	preload("res://scripts/campaign/task_slip.gd").prepare_clipped()
	await get_tree().process_frame
	if not is_inside_tree():return
	# The cover lift already uploads one seal layer per frame. Yield
	# only the optional toolbar uploads, never the press or the letter.
	await AuthoredQuickbar.prepare_first_room(self,func():return _priming_intro or _title_action_pending)
	if not is_inside_tree():return
	await get_tree().process_frame
	if not is_inside_tree():return
	if preferences.values.language=="zh":
		preload("res://scripts/rebuild/character_handwriting.gd").font_for("外婆",false)
	# Resolve one original at a time while the title or movie is on screen.
	await preload("res://scripts/rebuild/authored_dialogue_art.gd").upload_first_conversation(self)
	# Prepare the private seal while the cover is visible.
	const FirstMail=preload("res://scripts/campaign/campaign_art.gd")
	if not is_inside_tree():return
	await get_tree().process_frame
	if not is_inside_tree():return
	while FirstMail.Bitmap.preparing(FirstMail.get_binding("grandmother_closed")):
		await get_tree().process_frame
		if not is_inside_tree():return
	FirstMail.texture("grandmother_closed")
	_warming_arrival=false
	if not is_inside_tree():return
	await get_tree().process_frame
	if is_inside_tree():PaperMap.prepare_map(self)

func _exit_tree()->void:
	preload("res://scripts/ui/opening_cinematic.gd").finish_reel_read()
	if _sky_job>=0:
		WorkerThreadPool.wait_for_task_completion(_sky_job)
		_sky_job=-1
	for pending in _passage_images:
		ResourceLoader.load_threaded_get(pending)
	_passage_images.clear()
	if _street_loading:
		ResourceLoader.load_threaded_get(STREET_SCENE_SCRIPT)
		_street_loading=false
	if _truck_loading:
		ResourceLoader.load_threaded_get(TRUCK_IMPL)
		_truck_loading=false
	preload("res://scripts/ui/scene_passage.gd").finish_preparation()
	Walker.finish_preparation()
	preload("res://scripts/ui/street_sea_recording.gd").finish()
	preload("res://scripts/rebuild/authored_bitmap.gd").finish_pending()

func _tr(zh:String,en:String) -> String:
	return en if is_instance_valid(preferences) and preferences.values.language=="en" else zh
func _refresh_audio_output() -> void:
	if not is_instance_valid(preferences) or _window_close_pending or not is_inside_tree():return
	# Follow Windows for Default. Recheck a specific device after reconnecting
	# without changing the system mixer or a volume slider.
	_next_output_check=Time.get_ticks_msec()+4000
	var device:String=preferences.values.output_device
	if device!="Default" and device not in AudioServer.get_output_device_list():device="Default"
	if AudioServer.output_device!=device:AudioServer.output_device=device

func _apply_audio_preferences(refresh_output:=true) -> void:
	if refresh_output:_refresh_audio_output()
	var index:=AudioServer.get_bus_index("Master");var master:float=preferences.values.master
	AudioServer.set_bus_volume_db(index,linear_to_db(maxf(master,0.0001)));AudioServer.set_bus_mute(index,master<=0.0)
	sound.set_volumes(preferences.values.music,preferences.values.sfx,preferences.values.get("ambience",preferences.values.sfx))
func _apply_preference(key:String,_value:Variant) -> void:
	if key=="language":
		if is_inside_tree():Coast.refresh_badges(get_tree(),str(_value))
		if is_instance_valid(_observation):_observation.refresh_language(str(_value))
		if is_instance_valid(_street_road):_street_road.locale=str(_value)
		if campaign!=null:campaign.refresh_stage_language()
		if view in SHOP_INTERIORS and is_instance_valid(stage):_refresh_shop_language()
		if view=="bookstore" and is_instance_valid(stage):Bookshop.refresh_language(self)
		_refresh_language_dialogue()
	if key in ["output_device","master","music","sfx","ambience"]:_apply_audio_preferences(key=="output_device")
	elif key=="sensitivity":
		if is_instance_valid(modal) and modal.get("interaction_sensitivity") != null:modal.interaction_sensitivity=float(_value)
	elif key in ["display_mode","resolution"]:
		# Native decoration/viewport changes must happen after the current GUI release
		# and dropdown teardown, rather than invalidating that input traversal midway.
		if not _display_apply_queued:
			_display_apply_queued=true;_flush_display_preferences.call_deferred()
	elif key=="language" and view=="title":
		_refresh_cover_language()

func _refresh_cover_language()->void:
	if not is_instance_valid(stage):return
	var names:Dictionary={"NewShift":["开始","Start"],"ContinueShift":["章节","Chapter"],"StayALittleLonger":["再待一会儿","Stay a While"],"OpenSettings":["设置","Settings"],"QuitGame":["退出","Exit"]}
	for id:String in names:
		var button=stage.get_node_or_null(id)
		if button==null:continue
		button.localize(preferences.values.language,_tr(names[id][0],names[id][1]),id=="QuitGame")
		if id=="ContinueShift" and button.disabled:button.tooltip_text=_tr("还没有旅程记录","No saved journey yet")

func _refresh_language_dialogue() -> void:
	if not is_instance_valid(modal):return
	if modal is SceneDialogue:
		if modal._closing:return
		modal.locale=preferences.values.language
		if modal.refresh_language.is_valid():modal.refresh_language.call()
	elif modal.has_meta("dialogue_cue_names"):
		_refresh_dialogue_cue(modal)
	elif modal.has_method("refresh_language"):
		modal.refresh_language()

func _flush_display_preferences()->void:
	_display_apply_queued=false
	if is_inside_tree():_apply_display_preferences()
func _apply_display_preferences() -> void:
	if not allow_display_changes or DisplayServer.get_name()=="headless":return
	var window:=get_window();var mode:String=preferences.values.display_mode
	var native_mode:=Window.MODE_FULLSCREEN if mode=="fullscreen" else Window.MODE_WINDOWED
	var keep_maximized:bool=mode=="windowed" and preferences.values.resolution=="auto" and window.mode==Window.MODE_MAXIMIZED
	if not keep_maximized and window.mode!=native_mode:window.mode=native_mode
	if window.borderless!=(mode=="borderless"):window.borderless=mode=="borderless"
	var resolution:String=preferences.values.resolution
	if resolution=="auto":
		if window.content_scale_mode!=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS:window.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		if window.content_scale_size!=Vector2i(1600,900):window.content_scale_size=Vector2i(1600,900)
		scale=Vector2.ONE
		# A launcher may choose a smaller render area for this session.
		# Keep the player's saved Auto setting intact for normal launches.
		var args:=OS.get_cmdline_args()
		# Windows can activate a no-focus window when it is maximized.
		# Auto should keep that window's client size and leave focus alone.
		if mode=="windowed" and not window.unfocusable and not keep_maximized and not (args.has("--windowed") and args.has("--resolution")):
			window.mode=Window.MODE_MAXIMIZED
		elif mode=="borderless":
			var area:=DisplayServer.screen_get_usable_rect(window.current_screen)
			if not window.unfocusable:window.position=area.position
			window.size=area.size
	else:
		var parts:=resolution.split("x");var pixels:=Vector2i(int(parts[0]),int(parts[1]))
		# Fixed authored canvas into a real 2D render viewport, including fullscreen.
		if window.content_scale_mode!=Window.CONTENT_SCALE_MODE_VIEWPORT:window.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
		if window.content_scale_size!=pixels:window.content_scale_size=pixels
		scale=Vector2(pixels)/Vector2(1600,900)
		if mode!="fullscreen":
			var area:=DisplayServer.screen_get_usable_rect(window.current_screen).size
			var factor:=minf(1.0,minf(float(area.x-40)/pixels.x,float(area.y-60)/pixels.y))
			var client:=Vector2i(Vector2(pixels)*factor)
			if window.size!=client:window.size=client
	# A fixed virtual resolution can change without resizing the window.
	_restore_bookshop_wall()


func _notification(what:int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		_refresh_audio_output.call_deferred()
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		# Window notifications lock the child list during propagation. Finish
		# dispatch first so a rejected checkpoint can show the retry notice.
		_close_window_after_save.call_deferred()

func _close_window_after_save()->void:
	if _window_close_pending:return
	# A photo print needs its final GPU frame before the window can retire.
	# Wait before reporting checkpoint failures, then honor the same close click.
	if is_instance_valid(modal) and modal.has_method("wait_for_pending_save"):
		var verified:Variant=await modal.wait_for_pending_save()
		if not is_inside_tree() or _window_close_pending:return
		if verified is bool and not verified:
			_window_close_deferred=false
			return
	if busy and (view!="ending_still" or campaign.journey.landing_in_progress()):
		_window_close_deferred=true
		# A window close leaves the film or Anne's unfinished page resumable.
		var film:=get_node_or_null("OpeningCinematic")
		if is_instance_valid(film) and film.has_method("close_for_quit"):
			film.close_for_quit()
		return
	_window_close_deferred=false
	if not _prepare_quit():return
	_window_close_pending=true
	# Drain only this host's audio while the mixer is still alive. A last-second
	# click cannot mutate the already checkpointed paper/progress during exit.
	if is_instance_valid(_street_road) and is_instance_valid(_street_road.field_sound):_street_road.field_sound.shutdown()
	process_mode=Node.PROCESS_MODE_DISABLED
	if is_instance_valid(modal) and modal.has_method("shutdown_audio_for_quit"):
		await modal.shutdown_audio_for_quit()
	if is_instance_valid(sound):
		sound.shutdown()
		var deadline:=Time.get_ticks_msec()+1000
		while sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:
			await get_tree().process_frame
		if sound.has_pending_playbacks():push_warning("Owned audio playback retirement reached the bounded quit deadline.")
	get_tree().quit()

func _prepare_quit() -> bool:
	if is_instance_valid(preferences) and not preferences.save_settings():
		# Display/audio preferences must not prevent an explicit quit. Their
		# original file is preserved by the atomic writer; all campaign and
		# physical-paper guards below still protect actual play progress.
		push_warning(_tr("设置未保存","Settings not saved"))
		_update_preference_save_notice()
	if not is_instance_valid(core) or view in ["title","ending_still"]:return true
	if busy:
		_show_save_problem(_tr("正在完成这次移动，请稍等一下再关闭。","Finishing this move. Please wait a moment before closing."))
		return false
	if is_instance_valid(_observation) and not _observation.checkpoint_for_quit():return false
	if is_instance_valid(modal) and modal.has_method("checkpoint_for_quit"):
		if not modal.checkpoint_for_quit():
			_show_save_problem(_tr("手上的改动没存下来，游戏会先开着。","Couldn’t save your changes. The game will stay open."),core.last_save_error)
			return false
	elif not core.state.active_operation.is_empty():
		_show_save_problem(_tr("先把手里的纸收好，再退出。","Put the paper away before you quit."))
		return false
	if view=="bookshop_free":return true
	if campaign.active():
		if campaign.persist():return true
		_show_save_problem(campaign.localized_error(campaign.journey.last_error))
		return false
	if not _save_resolution_drafts():return false
	if not core.save_game():
		_show_save_problem(_tr("进度没存下来，游戏会先开着。","Couldn’t save your progress. The game will stay open."),core.last_save_error)
		return false
	return true

func _clear_save_problem() -> void:
	var previous:=get_node_or_null("SaveFailureNotice")
	if is_instance_valid(previous):remove_child(previous);previous.queue_free()

func _show_save_problem(message:String,diagnostic:String="") -> void:
	if not diagnostic.is_empty():set_meta("last_save_diagnostic",diagnostic)
	_clear_save_problem()
	# Let the note fit the message. It stays legible over both the dark desk
	# and the sky, and never takes the focus or the click needed for retry.
	var width:=minf(1120,ceilf(UI.ACTION_FONT.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x)+64)
	var notice:=UI.label(self,"",Rect2(800-width*.5,108,width,58),24,Color("793b2b"))
	notice.name="SaveFailureNotice"
	notice.z_index=300
	notice.add_theme_font_override("font",UI.ACTION_FONT)
	notice.add_theme_stylebox_override("normal",UI.label_stock(Color("ffe7bf"),Vector2(24,12)))
	notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	notice.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
	# Setting wrapped text before the first width assignment can leave the
	# label as tall as one character per line, long after the text has reflowed.
	notice.text=message
	notice.size.y=maxf(58.0,notice.get_combined_minimum_size().y)

func _update_preference_save_notice()->void:
	var previous:=get_node_or_null("PreferencesSaveNotice")
	if is_instance_valid(previous):remove_child(previous);previous.queue_free()
	if view=="ending_still":return
	if not is_instance_valid(preferences) or not preferences.dirty or preferences.last_error.is_empty():return
	# The settings paper owns its own localized status; show one short system
	# notice after returning, without exposing a path or technical error code.
	if is_instance_valid(modal) and modal.get_script()==SettingsPage:return
	var notice:=UI.label(self,_tr("设置未保存","Settings not saved"),Rect2(575,811,450,36),18,Color("405c64"))
	notice.name="PreferencesSaveNotice";notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	notice.z_index=300
	notice.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _input(event:InputEvent)->void:
	if is_instance_valid(modal) and modal.name=="SolmereBooks" and event is InputEventKey and event.keycode!=KEY_F11:return
	if event is InputEventKey and event.pressed and not event.echo and is_instance_valid(preferences):
		if not event.ctrl_pressed and not event.meta_pressed and not event.shift_pressed and ((not event.alt_pressed and event.keycode==KEY_F11) or (event.alt_pressed and event.keycode==KEY_ENTER)):
			preferences.set_value("display_mode","windowed" if get_window().mode==Window.MODE_FULLSCREEN else "fullscreen")
			preferences.save_settings()
			get_viewport().set_input_as_handled()
			return
	if _truck_opening:
		if event.is_action_pressed("ui_cancel"):
			# A cancelled draw can finish warming the cache, but cannot
			# mount over the street or dismiss a subsequent visit.
			_truck_entry_id+=1
			_release_truck_door()
		get_viewport().set_input_as_handled()
		return
	# While walking, arrows steer the courier. Tab still enters the toolbar.
	if view=="world" and not busy and not is_instance_valid(modal) and is_instance_valid(walker) and walker.manual_enabled:
		if event is InputEventKey and event.keycode in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT] and not event.is_command_or_control_pressed():
			get_viewport().set_input_as_handled()
			return
	if view=="ending_still":
		var cancel:=event.is_action_pressed("ui_cancel")
		var click:bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and not event.canceled
		if stage.get_meta("retry_landing",false):
			if busy:get_viewport().set_input_as_handled()
			elif cancel:
				get_viewport().set_input_as_handled()
				_change_scene(_title)
			return
		if busy:
			var film:=stage.get_node_or_null("EndingReel")
			if is_instance_valid(film):
				if film.accept_input(event):get_viewport().set_input_as_handled()
				return
			if cancel:stage.set_meta("skip_closing",true)
		elif not busy and (cancel or click or event.is_action_pressed("ui_accept")):
			_change_scene(_title)
		get_viewport().set_input_as_handled()
		return
	# Keep the outgoing paper in charge until the last fade frame. Repeated
	# Escape/Enter/clicks must not activate a newly exposed world control.
	if _modal_dismissing_id!=0:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:return
		if busy and is_instance_valid(modal) and modal.get_meta("filing_mail",false):
			var key:int=event.keycode if event.keycode!=KEY_NONE else event.physical_keycode
			if key in [KEY_ESCAPE,KEY_M] or (key==KEY_B and modal.get_meta("returns_to_bag",false)) or (key==KEY_T and modal.has_meta("return_to_notes")):
				_dismiss_modal(true)
				get_viewport().set_input_as_handled()
				return
		if view=="observatory" and is_instance_valid(_observation) and _observation.ui_hidden:
			if event.keycode in [KEY_E,KEY_ESCAPE] or event.physical_keycode in [KEY_E,KEY_ESCAPE]:
				_observation.restore_interface();get_viewport().set_input_as_handled();return
		# Telescope tools keep their own save/review close rules, before a focused
		# shutter or paper control can consume the cancel key in GUI dispatch.
		if view=="observatory" and not busy and (event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE):
			if is_instance_valid(modal) and modal.has_method("request_close"):
				get_viewport().set_input_as_handled()
				modal.request_close()
				return
		if event.physical_keycode!=KEY_E and event.keycode!=KEY_E:return
		if view=="post_office_gate":
			if not busy and not is_instance_valid(modal):
				get_viewport().set_input_as_handled()
				campaign.doorstep_greeting()
			return
		if view=="observatory":return
		var telescope:=stage.find_child("LookoutTelescope",true,false) if is_instance_valid(stage) else null
		if is_instance_valid(telescope) and not busy and not is_instance_valid(modal) and telescope.try_shortcut():
			get_viewport().set_input_as_handled();return
		if _use_nearby_shop() or _use_chess_bubble() or (is_instance_valid(campaign) and campaign.interact_here(true)):
			get_viewport().set_input_as_handled()

func _remember_tool_opener(action:String)->void:
	var names:={"bag":"OpenBag","map":"OpenMap","book":"OpenBook","field_notes":"OpenFieldNotes","tasks":"OpenTasks","camera":"OpenCamera","recorder":"OpenRecorder","heirloom":"OpenHeirloom","settings":"OpenSettings","sea":"SeaMail"}
	var focus:=get_node_or_null("ModalFocus")
	if focus!=null and is_instance_valid(stage) and names.has(action):
		focus.remember_opener(stage.find_child(names[action],true,false))

func _tool_shortcut(code:Key)->bool:
	if busy or _modal_dismissing_id!=0 or view not in SHOP_INTERIORS and view not in ["world","counter","post_office_room","postal_loft","observatory"]:return false
	if view=="postal_loft" and code not in [KEY_B,KEY_J,KEY_T]:return false
	var action:String={KEY_B:"bag",KEY_M:"map",KEY_J:"book",KEY_T:"tasks",KEY_C:"camera",KEY_R:"recorder"}.get(code,"")
	if action.is_empty():return false
	if view=="observatory" and (action=="tasks" or _observation.ui_hidden):return false
	if is_instance_valid(_observation) and not _observation.persist():return true
	if action=="tasks" and (not campaign.active() or campaign.in_town_visit()):return false
	if action=="book" and campaign.active() and not campaign.journey.state.evidence.has("notebook"):return false
	if action=="bag" and is_instance_valid(modal) and modal.name=="DailyMailDesk" and stage.has_meta("pocketed_mail"):
		# The rest of the batch can stay on the wood. Keep B available
		# once the envelope has landed, never during a drag or an inspection.
		var reader:=modal.get_node_or_null("CounterReader")
		if modal.lifting or not reader or reader.carrying or reader.pointer_down or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):return false
		_close()
	if is_instance_valid(modal):
		# Only passive papers can be exchanged directly. Camera/recording saves,
		# dialogue and editable documents keep their own close safeguards.
		var in_bag:=modal.name in ["MailBag","CampaignSatchel"]
		if not in_bag and modal.name not in ["MapInspection","CampaignTasks"]:return false
		var focused:=get_viewport().gui_get_focus_owner()
		if focused is LineEdit or focused is TextEdit:return false
		if modal.name=="CampaignTasks" and action=="bag":
			_bag("",true,true)
			return true
		if action=="tasks" and modal.has_meta("return_to_notes"):
			_dismiss_modal(true)
			return true
		if modal.name=="CampaignTasks" and modal.has_meta("task_bookmark") and action in ["map","book"]:
			var resume_sheet:=_restore_notes.bind(_note_position())
			if action=="map":_map(resume_sheet,false)
			else:preload("res://scripts/campaign/grandma_notebook.gd").show_book(self,resume_sheet)
			return true
		if modal.name=="MapInspection" and action=="book" and modal.has_node("BookFromMap"):
			modal.get_node("BookFromMap").pressed.emit()
			return true
		var fold_map:bool=modal.name=="MapInspection" and (action=="map" or (action=="bag" and modal.get_meta("returns_to_bag",false)))
		if fold_map or (in_bag and action=="bag") or (modal.name=="CampaignTasks" and action=="tasks"):
			_dismiss_modal(true)
			return true
		if in_bag and (action=="map" or (action=="book" and campaign.active())):
			var held_id:=""
			if not _bag_photos_visible and _bag_selected_index>=0 and _bag_selected_index<_bag_entries.size():
				var selected:Dictionary=_bag_entries[_bag_selected_index]
				held_id=str(selected.get("id",""))
				# Preview stays passive. M/J commits only a ready, independent delivery.
				if (selected.get("kind")=="campaign_letter" and campaign.active()
						and campaign.journey.available(held_id) and campaign.has_mail_to_present(held_id)):
					if not campaign.journey.select(held_id):
						_show_save_problem(campaign.localized_error(campaign.journey.last_error))
						return true
					campaign.mount()
			var return_to_bag := _bag.bind(held_id,false,campaign.active())
			if action=="map":_map(return_to_bag)
			else:preload("res://scripts/campaign/grandma_notebook.gd").show_book(self,return_to_bag,held_id==campaign.journey.current_id())
			return true
		_close()
	_remember_tool_opener(action)
	match action:
		"bag":_bag()
		"map":_map()
		"tasks":campaign.show_tasks()
		"book":_book()
		"camera":_camera()
		"recorder":_recorder()
	return true

func _unhandled_input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:return
		var postal_room:=stage.get_node_or_null("PostOfficeInterior") if is_instance_valid(stage) and view=="post_office_room" else null
		if is_instance_valid(postal_room) and postal_room.transitioning:
			get_viewport().set_input_as_handled()
			return
		if event.keycode==KEY_ESCAPE and not busy:
			if is_instance_valid(modal):
				if modal.has_method("request_close"): modal.request_close()
				elif modal.has_method("close_safely"): modal.close_safely()
				elif not core.state.active_operation.is_empty(): return
				else: _dismiss_modal(true)
			elif view in ["bookshop_free","private_letter","post_office_gate"]:_title()
			elif view=="observatory":_observation.request_close()
			elif view!="title": _pause()
			else:_request_quit()
			get_viewport().set_input_as_handled()
		elif _tool_shortcut(event.keycode):get_viewport().set_input_as_handled()

func _new_stage(next_view:String) -> void:
	_bag_note_bookmark={}
	_observation=null;_observation_hidden.clear()
	var notice:=get_node_or_null("SaveFailureNotice")
	if is_instance_valid(notice):remove_child(notice);notice.queue_free()
	_close()
	if is_instance_valid(walker): walker.cancel()
	walker=null
	_street_road=null
	actors=null
	_desk_surface=null
	if is_instance_valid(stage):
		remove_child(stage)
		stage.queue_free()
	view=next_view
	stage=Control.new()
	stage.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(stage,self,Rect2(0,0,1600,900))
	status=null
	clock=null

func _footer(message:String="") -> void:
	_footer_shade=ColorRect.new()
	_footer_shade.name="ContextCaptionShade"
	_footer_shade.color=Color(0.12,0.20,0.21,0.72)
	_footer_shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(_footer_shade,stage,Rect2(210,826,1180,66))
	status=UI.label(stage,"",Rect2(235,836,1130,46),20,Color("fff6e1"))
	_footer_timer=Timer.new()
	_footer_timer.one_shot=true
	stage.add_child(_footer_timer)
	_footer_timer.timeout.connect(func():
		if is_instance_valid(status):status.hide()
		if is_instance_valid(_footer_shade):_footer_shade.hide()
		if view=="counter" and is_instance_valid(_desk_surface):_desk_surface.caption_suppressed=false)
	_say(message)

func _say(message:String) -> void:
	# Keep diagnostics for QA without rendering a narrator/control strip.
	set_meta("last_context_event",message)
	if is_instance_valid(status):status.text="";status.hide()
	if is_instance_valid(_footer_shade):_footer_shade.hide()
	if is_instance_valid(_footer_timer):_footer_timer.stop()

func _save() -> void:
	if (campaign.persist() if campaign.active() else core.save_game()):
		_clear_save_problem()
	elif campaign.active():_show_save_problem(campaign.localized_error(campaign.journey.last_error))
	_refresh_time_of_day()

func _refresh_time_of_day()->void:
	for painted:CanvasItem in get_tree().get_nodes_in_group("town_room_light"):
		RoomLight.set_minute(painted,int(core.state.minute),true)
	if is_instance_valid(sound):sound.set_time_of_day(int(core.state.minute))
	if is_instance_valid(_street_road):_street_road.transition_time_of_day(float(core.state.minute))

func _sprite(parent:Node, key:String, rect:Rect2, preserve_aspect:bool=false) -> TextureRect:
	var art:=TextureRect.new()
	art.texture=PhysicalArt.texture(key)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED if preserve_aspect else TextureRect.STRETCH_SCALE
	art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(art,parent,rect)
	return art

const COVER_BACKGROUND:="res://assets/authoring/opening_cover_20261204/cover_background_2x.png"
# These five small transparent cutouts are shared by the first menu, the
# return from credits and the bookshop. The full backdrop stays streamed.
const COVER_PIECES:={
	"logo":preload("res://assets/authoring/opening_cover_20261204/elements/logo.png"),
	"start":preload("res://assets/authoring/opening_cover_20261204/elements/start.png"),
	"chapter":preload("res://assets/authoring/opening_cover_20261204/elements/chapter.png"),
	"setting":preload("res://assets/authoring/opening_cover_20261204/elements/setting.png"),
	"exit":preload("res://assets/authoring/opening_cover_20261204/elements/exit.png")
}

func _place_cover_art() -> void:
	var cover:=TextureRect.new()
	cover.name="UserCoverArt"
	cover.texture=load(COVER_BACKGROUND) as Texture2D
	cover.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode=TextureRect.STRETCH_SCALE
	cover.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(cover,stage,Rect2(0,0,1600,900))

func prepare_title_return()->void:
	# The last fade is already opaque when _change_scene takes over. Start
	# decoding under the credits so the player never waits for it in black.
	if COVER_BACKGROUND in _passage_images or ResourceLoader.has_cached(COVER_BACKGROUND):return
	if ResourceLoader.load_threaded_request(COVER_BACKGROUND,"Texture2D")==OK:
		_passage_images.append(COVER_BACKGROUND)

func _close_last_shift() -> void:
	if busy:return
	busy=true
	var letter:Control=null
	if is_instance_valid(modal) and modal.name=="CampaignPaper" and modal.expected_token=="somewhere:0":
		letter=modal
		modal=null
	var cinema=letter.get_node_or_null("ReadyToFold") if letter else null
	if cinema:
		cinema.leave_desk()
	else:
		cinema=preload("res://scripts/campaign/ending_reel.gd").new()
	cinema.name="EndingReel"
	_ending_still()
	if letter:
		letter.reparent(stage,false)
		letter.z_index=0
		letter.process_mode=Node.PROCESS_MODE_DISABLED
	UI.place(cinema,stage,Rect2(0,0,1600,900))
	if _window_close_deferred:
		_close_window_after_save.call_deferred()
		return
	await cinema.play(self,letter)
	if not is_inside_tree() or view!="ending_still":return
	if is_instance_valid(cinema):
		cinema.get_parent().remove_child(cinema)
		cinema.queue_free()
	await _finish_flight()

func _finish_flight()->void:
	# Sending and finishing the film are separate checkpoints. A failed
	# second write must never submit the letter again or replay the film.
	busy=true
	var finished_stage:=stage
	if campaign.journey.state.get("flight_pending",false):
		var landed:bool=await campaign.journey.write_last_letter(get_tree(),"land")
		if not is_inside_tree() or not is_instance_valid(finished_stage) or stage!=finished_stage:return
		if not landed:
			busy=false
			_offer_landing_retry()
			if _window_close_deferred:_close_window_after_save.call_deferred()
			return
	var retry:=stage.has_meta("retry_landing")
	if retry:
		stage.remove_meta("retry_landing")
	busy = false
	if _window_close_deferred:
		_close_window_after_save.call_deferred()
		return
	if retry:
		_change_scene(_title)
		return
	# A short breathing space for the last chord. Return even without a keypress.
	await get_tree().create_timer(.54).timeout
	if not busy and is_instance_valid(finished_stage) and stage==finished_stage and view=="ending_still":
		_change_scene(_title)

func _offer_landing_retry()->void:
	set_meta("last_save_diagnostic",campaign.journey.last_error)
	stage.set_meta("retry_landing",true)
	var paper:=UI.paper_leaf(stage,Rect2(445,314,710,272))
	paper.name="SaveFailureNotice"
	paper.z_index=300
	# Lay out as one line from the start. A wrapped Label added at width 0
	# can retain a tall minimum size and centre the message below the card.
	var message:=Label.new()
	message.name="LandingMessage"
	message.text=_tr("信已寄出，通关进度还没保存。","Letter sent. Progress couldn’t be saved.")
	message.mouse_filter=Control.MOUSE_FILTER_IGNORE
	message.add_theme_color_override("font_color",UI.INK)
	message.add_theme_font_size_override("font_size",25)
	message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	UI.place(message,paper,Rect2(18,32,674,104))
	var retry:=UI.paper_action(paper,_tr("重新保存","Retry save"),Rect2(95,151,240,67),func():
		if busy:return
		paper.hide()
		paper.queue_free()
		_finish_flight(),true)
	retry.name="RetryLanding"
	var home:=UI.paper_action(paper,_tr("回主菜单","Main menu"),Rect2(370,151,242,67),func():
		if not busy:_change_scene(_title))
	retry.focus_neighbor_right=retry.get_path_to(home)
	home.focus_neighbor_left=home.get_path_to(retry)
	retry.grab_focus()

func _ending_still() -> void:
	_new_stage("ending_still")
	_update_preference_save_notice()
	sound.set_location("ending_still", 1080, false)
	stage.set_meta("closing_score",true)
	stage.set_meta("score_gain",0.0)
	sound.play_emotional(stage)

func _title() -> void:
	_bag_anchor=""
	campaign.leave_town()
	_room_prints.clear()
	campaign.prepare_desk(0)
	_tarot_session.clear()
	_listening_session.clear()
	_new_stage("title")
	sound.set_location("title",540,false)
	PhysicalArt.reload_manifest()
	_place_cover_art()
	# The supplied transparent lettering is cropped into separate, full-resolution
	# layers so the painted background stays still while each paper tag can respond.
	var logo:=TextureRect.new();logo.name="AuthoredTitle"
	logo.texture=COVER_PIECES.logo
	logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;logo.stretch_mode=TextureRect.STRETCH_SCALE
	logo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var logical_scale:=Vector2(1600.0/7262.0,900.0/4085.0)
	var logo_box:=Rect2(Vector2(307,267)*logical_scale,Vector2(2525,1152)*logical_scale)
	UI.place(logo,stage,logo_box)
	logo.position.y+=12.0;logo.modulate.a=0.0
	_title_action_pending=false
	var start:=_cover_button("start","NewShift",Rect2(Vector2(425,1542)*logical_scale,Vector2(1832,495)*logical_scale),_tr("开始新旅程","Start"),_start)
	var resume:=_cover_button("chapter","ContinueShift",Rect2(Vector2(425,2284)*logical_scale,Vector2(1832,495)*logical_scale),_tr("章节","Chapter"),_chapter_select)
	var options:=_cover_button("setting","OpenSettings",Rect2(Vector2(425,3016)*logical_scale,Vector2(1832,495)*logical_scale),_tr("设置","Settings"),_settings_page)
	var exit_button:=_cover_button("exit","QuitGame",Rect2(Vector2(6522,3616)*logical_scale,Vector2(680,417)*logical_scale),_tr("退出游戏","Exit"),_request_quit)
	var menu:Array=[start,resume,options,exit_button]
	if Bookshop.Library.unlocked(campaign.journey):
		# Keep the original three-tag cover until the last letter has flown.
		var stay:=_cover_button("chapter","StayALittleLonger",start.get_rect(),_tr("再待一会儿","Stay a While"),campaign.enter_town)
		stay.print_both_languages=true
		menu.insert(2,stay)
		for row in 4:
			menu[row].position.y=338.0+row*135.0
	_refresh_cover_language()
	for i:int in range(menu.size()):
		menu[i].focus_neighbor_top=menu[i].get_path_to(menu[posmod(i-1,menu.size())])
		menu[i].focus_neighbor_bottom=menu[i].get_path_to(menu[(i+1)%menu.size()])
		menu[i].focus_previous=menu[i].focus_neighbor_top
		menu[i].focus_next=menu[i].focus_neighbor_bottom
		# At zero alpha the canvas culls these tags. Submit their common
		# material at very low opacity before the lettering starts moving.
		menu[i].modulate.a=.01
		menu[i].position.y+=10.0
	_focus_title_default.call_deferred()
	_reveal_cover(stage,logo,menu)

func _reveal_cover(page:Control,logo:TextureRect,menu:Array)->void:
	if DisplayServer.get_name()!="headless" and (menu[0].art.material!=null or _warming_arrival):
		# Keep the backdrop still for the first few GL submissions.
		for frame in 5:
			await get_tree().process_frame
			if not is_inside_tree() or not is_instance_valid(page) or page!=stage:return
	if not is_instance_valid(page) or page!=stage or not page.is_inside_tree():return
	var logo_fade:=logo.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	logo_fade.tween_property(logo,"position:y",logo.position.y-12.0,.85)
	logo_fade.parallel().tween_property(logo,"modulate:a",1.0,.85)
	for i:int in range(menu.size()):
		var target_y:float=menu[i].position.y-10.0
		var item_fade:Tween=menu[i].create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		item_fade.tween_property(menu[i],"position:y",target_y,.48).set_delay(.12+float(i)*.09)
		item_fade.parallel().tween_property(menu[i],"modulate:a",1.0,.48).set_delay(.12+float(i)*.09)

func _cover_button(element:String,id:String,area:Rect2,label:String,action:Callable,unavailable:bool=false)->CoverPaperButton:
	var button:=CoverPaperButton.new();button.name=id;button.disabled=unavailable
	UI.place(button,stage,area)
	var texture:Texture2D=COVER_PIECES[element]
	button.configure(texture,Rect2(Vector2.ZERO,texture.get_size()),label)
	button.paper_hovered.connect(func():sound.play("title_hover"))
	button.pressed.connect(func():_activate_title_action(button,action))
	return button

# A quick start can complete the button lift before the office has
# finished preparing. Use only ready pixels, one layer per lift frame.
func _lift_first_letter()->void:
	const SealArt=preload("res://scripts/campaign/campaign_art.gd")
	for key:String in ["grandmother_closed","grandmother_opened","grandmother_cord"]:
		await get_tree().process_frame
		if not is_inside_tree() or view!="title" or not _title_action_pending:return
		if SealArt.Bitmap.ready_to_upload(SealArt.get_binding(key)):
			SealArt.texture(key)

func _activate_title_action(button:CoverPaperButton,action:Callable)->void:
	if _title_action_pending or view!="title" or is_instance_valid(modal):return
	_title_action_pending=true
	if action==_start and not campaign.journey.has_save():
		preload("res://scripts/ui/opening_cinematic.gd").prepare_paper()
		_lift_first_letter()
	await button.confirm_pickup()
	if view=="title" and not is_instance_valid(modal):
		action.call()
	_title_action_pending=false

func _focus_title_default(preferred: String = "")->void:
	if view!="title" or is_instance_valid(modal) or not is_instance_valid(stage):return
	if not preferred.is_empty():
		var button := stage.get_node_or_null(preferred) as Button
		if is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled and button.focus_mode != Control.FOCUS_NONE:
			button.grab_focus()
			return
	var focused:=get_viewport().gui_get_focus_owner()
	if is_instance_valid(focused) and stage.is_ancestor_of(focused):return
	var target:=stage.find_child("ContinueShift",true,false) as Button
	if target==null or not (core.has_save() or campaign.journey.has_save()):target=stage.find_child("NewShift",true,false) as Button
	if is_instance_valid(target) and target.is_visible_in_tree() and not target.disabled and target.focus_mode != Control.FOCUS_NONE:
		target.grab_focus()

func _stage_plan(id:String) -> Dictionary:
	# Image-relative placements are refined against each accepted full-scene asset.
	# The old street/building collage has no place in the new runtime composition.
	var result:Dictionary={"walk_bounds":Rect2(70,706,1460,130),"spawn":Vector2(350,776),"entrance":Vector2(810,735)}
	if id=="lookout":result.walk_bounds=Rect2(180,694,1350,140)
	if id=="chess_stall":
		result.walk_bounds=Rect2(330,794,1210,60)
		result.spawn=Vector2(380,823)
		result.entrance=Vector2(810,818)
	return result

const SharingDesk=preload("res://scripts/sharing/desk.gd")
const SharingWeek=preload("res://scripts/sharing/week.gd")

func _chapter_select()->void:
	if busy or view!="title":return
	var journey=campaign.journey
	if journey.has_save():
		if not journey.load_journey():
			_show_save_problem(campaign.localized_error(journey.last_error))
			return
	else:
		journey.state={}
	sound.play("paper")
	var board:=preload("res://scripts/ui/chapter_envelopes.gd").new()
	_close()
	modal=board
	UI.place(board,self,Rect2(0,0,1600,900))
	board.configure(journey,preferences.values.language,core.has_save() and not journey.has_save())
	if journey.active() and journey.state.finished:
		var again:=UI.paper_action(board,_tr("重看片尾","Replay ending"),Rect2(38,810,236,62),_close_last_shift)
		again.name="ReplayEnding"
		var parcels:=UI.paper_action(board,_tr("重摆包裹","Repack parcels"),Rect2(294,810,246,62),SharingDesk.present.bind(self,"replay",""))
		parcels.name="ReplaySharing"
		UI.fit_action(parcels,24)
		var close:=board.get_node("CloseChapters") as Button
		var last=close.get_node(close.focus_previous)
		last.focus_next=last.get_path_to(again)
		again.focus_previous=again.get_path_to(last)
		again.focus_next=again.get_path_to(parcels)
		parcels.focus_previous=parcels.get_path_to(again)
		parcels.focus_next=parcels.get_path_to(close)
		close.focus_previous=close.get_path_to(parcels)
		last.focus_neighbor_right=last.focus_next
		last.focus_neighbor_bottom=last.focus_next
		again.focus_neighbor_left=again.focus_previous
		again.focus_neighbor_top=again.focus_previous
		again.focus_neighbor_right=again.focus_next
		again.focus_neighbor_bottom=again.focus_next
		close.focus_neighbor_left=close.focus_previous
		close.focus_neighbor_top=close.focus_previous
	board.paper_sound.connect(func(cue:String):sound.play(cue))
	board.closed.connect(func():
		_close(true)
		# Restore the opening button after the modal's input dispatch returns.
		_focus_title_default.call_deferred("ContinueShift"))
	board.legacy_requested.connect(func():_change_scene(_resume))
	board.chapter_requested.connect(func(day:int):
		if not journey.select_chapter(day):
			board.unlock_input()
			_show_save_problem(campaign.localized_error(journey.last_error))
			return
		_change_scene(_resume))

func _start() -> void:
	if busy:return
	if campaign.journey.has_save():
		sound.play("paper")
		_sheet(_tr("开始新旅程？","Start a new journey?"),_tr("会先备份这次的进度，再从第一天开始。","We’ll back up your save before you start again on Day 1."),[[_tr("开始新旅程","Start over"),func():await _fresh()]],true)
		return
	await _fresh()

func _fresh() -> void:
	# A separate campaign save leaves the old exploration/case save untouched.
	if not campaign.journey.archive_before_restart():
		_show_save_problem(_tr("旧旅程未能备份，暂未开始新旅程。","The previous journey could not be backed up. A new one hasn’t been started."))
		return
	core.new_game()
	corner_practice.clear()
	if not campaign.start_journey():_show_save_problem(campaign.localized_error(campaign.journey.last_error));return
	carried=""
	_tray_opened=false
	_briefing_pending=true
	_resolution_drafts.clear()
	sound.play("paper")
	_begin_private_letter()

func _letter_background()->void:
	_new_stage("private_letter")
	var brown:=ColorRect.new()
	brown.name="LetterBackground"
	brown.color=Color("875a40")
	brown.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(brown,stage,Rect2(0,0,1600,900))

func _begin_private_letter()->void:
	preload("res://scripts/ui/opening_cinematic.gd").prepare_reel(get_tree())
	_letter_background()
	campaign._open_paper(campaign.journey.current_step())
	# Give the first letter its own draw before preparing the office.
	await get_tree().create_timer(1.0).timeout
	if is_inside_tree() and view=="private_letter":
		Walker.prime_registration()
		preload("res://modules/letter_office/atelier/folio.gd").prime()

func _play_arrival()->void:
	if has_node("OpeningCinematic") or _priming_intro:return
	_close()
	busy=true
	stage.process_mode=Node.PROCESS_MODE_DISABLED
	const Intro=preload("res://scripts/ui/opening_cinematic.gd")
	Intro.prepare_paper()
	# Keep the pressed tag on screen. The checked save, audio, paper upload
	# and creation of the film decoder do not need to share a single draw.
	_priming_intro=true
	await get_tree().process_frame
	if not is_inside_tree():return
	var score:=Intro.load_score()
	await get_tree().process_frame
	if not is_inside_tree():return
	while Intro.FirstPageBitmap.preparing(Intro.BEFORE_INK):
		await get_tree().process_frame
		if not is_inside_tree():return
	var first_sheet:=Intro.upload_desk()
	await get_tree().process_frame
	if not is_inside_tree():return
	var opening:=Intro.new()
	opening.score=score
	opening.desk_sheet=first_sheet
	opening.name="OpeningCinematic"
	opening.z_index=220
	opening.locale=preferences.values.language
	opening.text_speed=preferences.values.text_speed
	opening.reduce_desk_motion=preferences.values.get("reduced_motion",false)
	opening.feedback=sound
	var fade:=_make_scene_passage(false,false)
	fade.z_index=opening.z_index+1
	fade.hide()
	_opening_passage=fade
	UI.place(opening,self,Rect2(0,0,1600,900))
	opening.completed.connect(_finish_opening.bind(opening), CONNECT_ONE_SHOT)
	# Letter ink and the Theora player can both be expensive on a cold start.
	# Finish the live cover draw before binding the playback stream.
	await get_tree().process_frame
	if not is_inside_tree() or not is_instance_valid(opening):return
	_priming_intro=false
	if _window_close_deferred:opening.close_for_quit()
	elif campaign._awaiting_invitation():
		_prepare_opening_gate()
	else:
		campaign.prepare_desk(1)
	await opening.start_sequence(fade,_arrive_after_film,campaign.journey.state.flags.get("anne_on_resume",false))

func _prepare_opening_gate()->void:
	_preparing_gate=true
	# The decoder advances after process_frame. Give it the first update
	# before the street and courier jobs start. Skip still joins this job.
	await get_tree().process_frame
	if not is_inside_tree():return
	await get_tree().process_frame
	if is_inside_tree():await _prepare_street_arrival("postal",true)
	# Street uploads are finished. Queue the desk under the same film,
	# never joining its texture requests at the door or on an early Skip.
	if is_inside_tree() and not _window_close_deferred:campaign.prepare_desk(1)
	_preparing_gate=false
	gate_prepared.emit()

func _arrive_after_film()->void:
	# An early skip joins the same work under the existing covered passage.
	if _preparing_gate:await gate_prepared
	if is_inside_tree():await campaign.begin_arrival(true)

func _finish_opening(opening:Control)->void:
	if opening._closing_game:
		if opening._writing_anne:campaign.journey.state.flags.anne_on_resume=true
		# The letter is already put away. A failed close must leave Esc
		# available to retry from the cover instead of a disabled scene.
		_letter_background()
	# On a window close the arrival callback was deliberately skipped.
	if _preparing_gate:await gate_prepared
	if not is_inside_tree():return
	if is_instance_valid(opening):remove_child(opening);opening.queue_free()
	if is_instance_valid(_opening_passage):
		remove_child(_opening_passage);_opening_passage.queue_free()
	_opening_passage=null
	busy=false
	_briefing_pending=false
	if _window_close_deferred:_close_window_after_save.call_deferred()

# The first arrival uses the ordinary postal panorama and courier. The map,
# other residents and delivery shortcuts become available after the briefing.
func _mount_doorstep(road:Control)->void:
	sound.set_location("post_office_gate",int(core.state.minute),false)
	post_office_room_index=0
	var door:Vector2=walker.foot
	walker.manual_enabled=false
	walker.foot=door-Vector2(196,0)
	walker.target=walker.foot
	walker.face_towards(door)
	# The painted doorway sits left of the POST OFFICE sign. Centre the
	# two waiting figures and keep his cue just beyond the sign's right edge.
	var mossner_x:=250.0
	var midpoint:=door.x+(mossner_x-196.0)*.5
	road.camera_director.frame_foot(midpoint-800.0+road.camera_director.ANCHOR_X,road.world.size.x,true)
	road.world.position.x=-road.camera_director.scroll
	road.photo_composition_active=true
	road.entry_hint.hide()
	road.get_node("RoadMapReturn").hide()
	var actor:=AuthoredCast.scene_figure("Mossner")
	actor.name="OpeningMossner"
	actor.flip_h=true
	var dims:Vector2=actor.texture.get_size()*AuthoredCast.street_height("Mossner")/actor.texture.get_height()
	UI.place(actor,road.world,Rect2(door+Vector2(mossner_x-dims.x*.5,-dims.y-8),dims))
	actor.modulate=walker.modulate
	actor.z_index=1
	road.ambient_figures.append(actor)
	var bubble:=_new_dialogue_bubble(_tr("和 Mossner 说话","Talk to Mossner"))
	bubble.name="OpeningMossnerBubble"
	bubble.get_node("SpeechMark").text="..."
	bubble.z_index=5
	UI.place(bubble,road.world,Rect2(Vector2(actor.position.x+dims.x*.5-52,actor.position.y-80),Vector2(104,69)))
	bubble.pressed.connect(campaign.doorstep_greeting)
	var body:=TextureButton.new()
	body.name="TalkToOpeningMossner"
	body.texture_normal=actor.texture
	body.ignore_texture_size=true
	body.stretch_mode=TextureButton.STRETCH_SCALE
	body.flip_h=actor.flip_h
	body.texture_click_mask=BitMap.new()
	body.texture_click_mask.create_from_image_alpha(actor.texture.get_image(),.16)
	body.self_modulate.a=0.0
	body.z_index=3
	body.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	body.focus_mode=Control.FOCUS_NONE
	body.pressed.connect(campaign.doorstep_greeting)
	UI.place(body,road.world,actor.get_rect())
	body.accessibility_name=bubble.accessibility_name
	bubble.visibility_changed.connect(func():
		if is_instance_valid(body):body.visible=bubble.visible)
	stage.set_meta("door_greeting",bubble)
	stage.set_meta("arrival_foot",door)

func enter_after_greeting()->void:
	if view!="post_office_gate" or busy or is_instance_valid(modal):return
	busy=true
	var door:Vector2=stage.get_meta("arrival_foot")
	walker.walk_to(door-Vector2(28,0))
	# The walker cancels a pending destination on focus loss. The invitation
	# is already complete, so the door transition must not depend on a callback.
	while is_instance_valid(walker) and walker.walking:
		await get_tree().process_frame
		if not is_inside_tree() or view!="post_office_gate":return
	var state:Dictionary=campaign.journey.state
	state.intro_seen=true
	state.flags.welcomed_at_door=true
	busy=false
	await _change_scene(_post_office_room.bind(0,false,true),false,"","",true)
	if view=="post_office_room" and not busy and not _window_close_deferred and not is_instance_valid(modal):
		campaign._morning_handoff()

func _mount_morning_mossner()->void:
	if not campaign.active() or not campaign.journey.state.get("intro_seen",false):return
	var room:=stage.get_node_or_null("PostOfficeInterior") as PostOfficeInterior
	if not is_instance_valid(room) or not is_instance_valid(room.canvas):return
	var theo:bool=campaign.theo_at_counter()
	var layer_name:="TheoCounterLayer" if theo else "OpeningMossnerLayer"
	var existing:=room.canvas.get_node_or_null("OpeningMossnerLayer" if theo else "TheoCounterLayer")
	if existing!=null:
		for old in [existing,_morning_bubble,_morning_hit]:
			if is_instance_valid(old):
				old.get_parent().remove_child(old)
				old.queue_free()
	if not theo and not campaign.counter_conversation_pending():return
	if room.canvas.get_node_or_null(layer_name)!=null:return
	var actor:=AuthoredCast.scene_figure("guitarist" if theo else "Mossner")
	actor.name="TheoCounter" if theo else "OpeningMossner"
	if actor.texture==null:
		actor.queue_free()
		return
	var head_y:=PostOfficeInterior.DOOR_RECT.position.y+18.0
	var tabletop_y:=PostOfficeInterior.COUNTER_TOP_Y
	# Row 645 of the 819-pixel cutout crosses the middle of the trouser legs.
	var visible_rows:=roundf(actor.texture.get_height()*645.0/819.0) if theo else 645.0
	var actor_scale:=(tabletop_y-head_y)/visible_rows
	var actor_size:=actor.texture.get_size()*actor_scale
	var actor_position:=Vector2((PostOfficeInterior.DESIGN.x-actor_size.x)*.5,head_y)
	var actor_layer:=Control.new()
	actor_layer.name=layer_name
	actor_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	actor_layer.clip_contents=true
	# The foreground atlas includes a strip of wall above the painted wood.
	# Clip to the wood edge at the center of the confirmed counter instead.
	UI.place(actor_layer,room.canvas,Rect2(0,0,PostOfficeInterior.DESIGN.x,tabletop_y))
	room.canvas.move_child(actor_layer,room.counter_foreground.get_index()+1)
	UI.place(actor,actor_layer,Rect2(actor_position,actor_size))
	var bubble:=TextureButton.new()
	bubble.name="TheoCounterBubble" if theo else "OpeningMossnerBubble"
	bubble.accessibility_name=_tr("和 Theo 说话","Talk to Theo") if theo else _tr("和 Mossner 说话","Talk to Mossner")
	bubble.texture_normal=preload("res://scripts/rebuild/authored_dialogue_art.gd").texture("cat_bubble.png")
	bubble.ignore_texture_size=true
	bubble.stretch_mode=TextureButton.STRETCH_SCALE
	bubble.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	bubble.focus_mode=Control.FOCUS_ALL
	bubble.z_index=8
	bubble.texture_click_mask=preload("res://scripts/rebuild/authored_dialogue_art.gd").bubble_mask
	var bubble_size:=Vector2(146,97)
	var bubble_position:=SpeechArt.speech_position(actor.get_rect(),bubble_size,Rect2(Vector2.ZERO,PostOfficeInterior.DESIGN))
	UI.place(bubble,room.canvas,Rect2(bubble_position,bubble_size))
	var shadow:=TextureRect.new()
	shadow.texture=bubble.texture_normal
	shadow.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	shadow.stretch_mode=TextureRect.STRETCH_SCALE
	shadow.modulate=Color(0.18,0.24,0.26,0.32)
	shadow.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shadow.show_behind_parent=true
	UI.place(shadow,bubble,Rect2(Vector2(3,4),bubble_size))
	var cue:=Label.new()
	cue.text="..."
	cue.add_theme_color_override("font_color",Color("4a3a32"))
	cue.add_theme_font_size_override("font_size",38)
	cue.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	cue.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	cue.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(cue,bubble,Rect2(12,11,122,60))
	var shift := func(raised:bool):
		var old:Tween=bubble.get_meta(&"lift") if bubble.has_meta(&"lift") else null
		if old:old.kill()
		var motion:=bubble.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		bubble.set_meta("lift",motion)
		motion.tween_property(bubble,"position:y",bubble_position.y-(4.0 if raised else 0.0),0.14)
	bubble.mouse_entered.connect(shift.bind(true))
	bubble.mouse_exited.connect(shift.bind(false))
	bubble.pressed.connect(_open_mossner_guide)
	# The painted door is a sibling above the panorama. Match only the visible
	# pixels of Mossner on that same input layer, leaving the doorway reachable.
	var body:=TextureButton.new()
	body.name="TalkToTheoCounter" if theo else "TalkToOpeningMossner"
	var crop:=AtlasTexture.new()
	crop.atlas=actor.texture
	crop.region=Rect2(0,0,actor.texture.get_width(),visible_rows)
	body.texture_normal=crop
	body.ignore_texture_size=true
	body.stretch_mode=TextureButton.STRETCH_SCALE
	var mask:=BitMap.new()
	mask.create_from_image_alpha(crop.get_image(),.16)
	body.texture_click_mask=mask
	body.self_modulate.a=0
	body.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	body.focus_mode=Control.FOCUS_NONE
	var scene_scale:=Vector2(1600,900)/PostOfficeInterior.DESIGN
	UI.place(body,stage,Rect2(actor_position*scene_scale,crop.get_size()*actor_scale*scene_scale))
	body.pressed.connect(_open_mossner_guide)
	_morning_actor=actor
	_morning_bubble=bubble
	_morning_hit=body
	campaign._show_room_objects(room.room_index)

func _sync_morning_speech()->void:
	if not is_instance_valid(_morning_bubble) or not _morning_bubble.is_inside_tree():return
	var room:=stage.get_node_or_null("PostOfficeInterior") as PostOfficeInterior
	var present:=room!=null and room.room_index==0 and not room.transitioning and not is_instance_valid(modal) and SpeechArt.painted(_morning_actor)
	var available:bool=present and not busy and stage.is_ancestor_of(_morning_actor) and _morning_bubble.get_meta("pending",false) and campaign.active() and (campaign.counter_conversation_pending() or campaign.theo_at_counter())
	_morning_bubble.visible=available
	if is_instance_valid(_morning_hit):_morning_hit.visible=available

func _open_mossner_guide()->void:
	if busy or is_instance_valid(modal) or not campaign.active() or post_office_room_index!=0:return
	_sync_morning_speech()
	if not is_instance_valid(_morning_bubble) or not _morning_bubble.is_visible_in_tree():return
	if campaign.theo_at_counter() and campaign.journey.token() in ["theo:1","theo:2"]:
		campaign.resume_visit("guitarist",true)
		return
	if not campaign.counter_conversation_pending():return
	if campaign._morning_seen():
		campaign.open_current(false,true)
	else:
		campaign.open_desk()

func resident_portrait(speaker:String, actor_id:String="")->Control:
	var indoor:=stage.get_node_or_null("ShopResident") as Control
	if is_instance_valid(indoor) and indoor.get_meta("speaker","")==speaker and indoor.is_visible_in_tree():return indoor
	if view=="post_office_room" and speaker=="Theo":return stage.find_child("TheoCounter",true,false) as Control
	if view=="post_office_room" and speaker in ["Mossner","主管","莫斯纳"]:
		return stage.find_child("OpeningMossner",true,false) as Control
	if view!="world" or not is_instance_valid(_street_road):return null
	if actor_id.is_empty():
		var known:Variant=campaign.ACTORS.find_key(speaker)
		if known!=null:actor_id=str(known)
	for child in _street_road.world.get_children():
		if not child is Control or not child.is_visible_in_tree():continue
		if child.name=="ChessVisitor" and not actor_id.is_empty() and child.guest==actor_id:return child.figure
		if child.name=="RaccoonAtChess" and speaker=="小浣熊":return child
		if not speaker.is_empty() and child.get_meta("depicted_speaker","")==speaker:return child
		if actor_id.is_empty() or child.get_meta("campaign_resident","")!=actor_id:continue
		if child is TextureRect:return child
		if child.get_script()==preload("res://scripts/rebuild/food_truck_resident.gd"):return child.portrait
	return null

func offer_dialogue_cue(speaker:String, position:Vector2, accepted:Callable, english_name:String="", actor_id:String="")->bool:
	var actor:=resident_portrait(speaker,actor_id)
	if not is_instance_valid(actor) and not actor_id.is_empty() and is_instance_valid(actors):
		actor=actors.get_node_or_null("Resident_"+actor_id) as Control
	if not SpeechArt.painted(actor):return false
	if actor.get_parent().has_method("share_story_cue") and actor.get_parent().entering_shop:return false
	var root:=_overlay(false,0.0,true)
	root.name="ResidentDialogueCue"
	var bubble := _new_dialogue_bubble("")
	UI.place(bubble,root,Rect2(position,Vector2(104,69)))
	bubble.pressed.connect(func():
		if modal!=root or _modal_dismissing_id!=0:return
		_position_resident_cue(root)
		if modal==root and accepted.is_valid():accepted.call(),CONNECT_ONE_SHOT)
	var close := UI.paper_close(root,Rect2(position+Vector2(109,2),Vector2(32,32)),_dismiss_modal.bind(true))
	root.set_meta("dialogue_cue_names",[speaker, english_name if not english_name.is_empty() else speaker])
	close.name="DismissTalkPrompt"
	var nearby:Array[WeakRef]=[]
	if view=="world" and is_instance_valid(_street_road):
		for child in _street_road.world.get_children():
			var portrait:=child as TextureRect
			if child.get_script()==preload("res://scripts/rebuild/food_truck_resident.gd"):portrait=child.portrait
			elif child.name=="ChessVisitor":portrait=child.figure
			elif not child.has_meta("scene_cast_id"):continue
			if is_instance_valid(portrait) and portrait!=actor:nearby.append(weakref(portrait))
	root.set_meta("cue_bystanders",nearby)
	root.set_meta("cue_anchor",weakref(actor))
	_position_resident_cue(root)
	if modal!=root:return false
	_refresh_dialogue_cue(root)
	bubble.grab_focus.call_deferred()
	return true

func _position_resident_cue(panel:Control)->void:
	var actor:Control=panel.get_meta("cue_anchor").get_ref()
	if not SpeechArt.painted(actor) or not stage.is_ancestor_of(actor) or (actor.get_parent().has_method("share_story_cue") and actor.get_parent().entering_shop):
		if panel==modal:_close()
		return
	var to_panel:=panel.get_global_transform_with_canvas().affine_inverse()
	var courier:=Rect2()
	if view=="world" and is_instance_valid(walker):
		courier=to_panel*walker.get_global_transform_with_canvas()*walker._actor_rect()
	var body:=to_panel*actor.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,actor.size)
	if not body.has_area() or not Rect2(Vector2.ZERO,panel.size).has_point(body.position+body.size*Vector2(.5,.15)):
		if panel==modal:_close()
		return
	var cue:=panel.get_node("TalkPrompt") as Control
	var close:=panel.get_node("DismissTalkPrompt") as Control
	var extent:=Vector2(cue.size.x+5+close.size.x,maxf(cue.size.y,close.size.y+2))
	var others:Array[Rect2]=[]
	if courier.has_area():others.append(courier)
	for ref:WeakRef in panel.get_meta("cue_bystanders"):
		var portrait:=ref.get_ref() as TextureRect
		if not SpeechArt.painted(portrait):continue
		others.append(to_panel*portrait.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,portrait.size))
	cue.position=SpeechArt.speech_position(body,extent,Rect2(Vector2.ZERO,panel.size),others)
	close.position=cue.position+Vector2(cue.size.x+5,2)

func _refresh_dialogue_cue(panel:Control)->void:
	var names:Array=panel.get_meta("dialogue_cue_names")
	panel.get_node("TalkPrompt").accessibility_name=_tr("和 %s 交谈","Talk to %s")%_tr(names[0],names[1])
	panel.get_node("DismissTalkPrompt").accessibility_name=_tr("收起对话气泡","Dismiss the dialogue bubble")

func _new_dialogue_bubble(label:String)->TextureButton:
	var bubble:=TextureButton.new()
	bubble.name="TalkPrompt"
	bubble.texture_normal=preload("res://scripts/rebuild/authored_dialogue_art.gd").texture("cat_bubble.png")
	bubble.texture_click_mask=SpeechArt.bubble_mask
	bubble.ignore_texture_size=true
	bubble.stretch_mode=TextureButton.STRETCH_SCALE
	bubble.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	bubble.focus_mode=Control.FOCUS_ALL
	bubble.accessibility_name=label
	var dots:=UI.label(bubble,"…",Rect2(12,5,80,44),32,Color("4a3a32"))
	dots.name="SpeechMark"
	dots.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	dots.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return bubble

func _begin_briefing() -> void:
	if view not in ["counter","post_office_room"]:return
	if not offer_dialogue_cue("主管",Vector2(1034,268),_show_opening_briefing,"Supervisor"):_show_opening_briefing()

func _show_opening_briefing()->void:
	_close()
	var briefing:=SceneDialogue.new()
	briefing.advance_name="FinishBriefing"
	modal=briefing
	UI.place(briefing,self,Rect2(0,0,1600,900))
	briefing.locale=preferences.values.language
	briefing.authored_text_enabled=true
	var text_for_language := func():return _tr("先看看邮件箱里那封信。镇上换过街名，社区中心还留着登记簿。跑完回来，把你见到的和信的去向写在处理单上，盖个章。","Take a look at the letter in the mail box. The town changed some street names. The community centre kept the register. When you get back, write down what you saw and where the letter went, then stamp the slip.")
	briefing.configure(_tr("主管","Supervisor"),text_for_language.call())
	briefing.refresh_language=func():briefing.set_line_immediately(_tr("主管","Supervisor"),text_for_language.call())
	briefing.cue.connect(sound.play)
	briefing.set_text_rate(preferences.text_rate())
	briefing.advanced.connect(_finish_briefing)
	briefing.closed.connect(_finish_briefing)

func _finish_briefing() -> void:
	_briefing_pending=false
	busy=false
	_change_scene(_post_office_room)

func _resume() -> void:
	if campaign.journey.has_save():
		if campaign.resume():
			sound.play("paper")
			_restore_sky_print()
		return
	if not core.load_game():
		set_meta("last_save_diagnostic",core.last_save_error)
		_sheet(_tr("旅程记录","Journey record"),_tr("暂时无法读取这段旅程，原有文件已保留。请稍后重试。","This journey could not be opened. Your original file is preserved; please try again."),[])
		return
	sound.play("paper")
	_tray_opened=bool(core.case_state("case01").physical.inspected_front)
	_briefing_pending=false
	_load_resolution_drafts()
	if str(core.state.location)=="post_office": _post_office_room()
	else: _world(str(core.state.location))

const SHOP_ART := "res://assets/authoring/coastal_shop_interiors_20261206/"
const COASTAL_SHOPS := ["record_store","tarot_shop"]
const RoomLight=preload("res://scripts/rebuild/room_light.gd")
const SHOP_INTERIORS := ["bookstore","record_store","tarot_shop"]
const ShopHours := preload("res://scripts/campaign/shop_hours.gd")
const Foreground := preload("res://scripts/rebuild/scene_foreground.gd")
const TarotTable := preload("res://scripts/tarot/reading_table.gd")
var _tarot_session:Dictionary={}
var _listening_session:Dictionary={}
const SHOP_DOOR_REACH := 235.0
const TRUCK_DOOR_X := 12475.0
const SHOP_KEEPERS := {"food_truck": "chef", "record_store": "record_clerk", "tarot_shop": "TarotGuest", "bookstore": "bookseller"}

class TruckDoorTarget extends Button:
	func _has_point(point:Vector2)->bool:
		if Rect2(Vector2.ZERO,size).has_point(point):return true
		var sign:=get_node_or_null("TruckDoorSign") as Label
		if not is_instance_valid(sign) or not sign.visible or disabled:return false
		# A press lowers the sign by three pixels. Keep its top edge grabbable
		# throughout the click without extending the door across the gap.
		return sign.get_rect().grow_individual(0,3,0,3).has_point(point)

func _install_shop_doors(road: Control) -> void:
	var places:Array={"coastal":COASTAL_SHOPS,"community":["food_truck"],"postal":["bookstore"]}.get(road.family,[])
	for place:String in places:
		var arrival: float = campaign._anchor(place)
		var x: float = {"food_truck": TRUCK_DOOR_X, "bookstore":arrival+116.0, "record_store": arrival+300.0, "tarot_shop": arrival+90.0}[place]
		var door: Button = TruckDoorTarget.new() if place=="food_truck" else Button.new()
		door.name = "Enter_" + place
		var title: String = campaign.NAMES[place] if preferences.values.language=="zh" else {
			"bookstore":"Bookshop", "record_store":"Record shop", "tarot_shop":"Tarot shop", "food_truck":"Food truck"}[place]
		door.accessibility_name = title
		preload("res://scripts/campaign/daily_mail_desk.gd").bare(door)
		door.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var door_y := 526.0 if place=="food_truck" else 535.0
		UI.place(door,road.world,Rect2(x-76,door_y,176,226))
		door.pressed.connect(_approach_shop_door.bind(place))
		_shop_fronts[place]={"door":door, "x":x, "arrival":arrival, "admission":"waiting"}
		if place=="food_truck":
			var sign := UI.label(door,"",Rect2(-32,-72,240,54),28,Color("573f2c"))
			sign.name = "TruckDoorSign"
			sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sign.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			sign.add_theme_stylebox_override("normal",UI.label_stock(Color("efddbd"),Vector2(12,5)))
			sign.hide()
		else:
			# Street arrival is Anne's standing position, not the painted doorway.
			var hint:Button=road.make_entry_hint("EntryHint_"+place,_approach_shop_door.bind(place))
			hint.accessibility_name=title
			_shop_fronts[place].hint=hint
		if is_instance_valid(road.field_sound):
			road.field_sound.add_shop(place,Vector2(x,door_y+110.0),campaign.shop_open.bind(place))
	_refresh_shop_fronts()

func _approach_shop_door(place: String) -> void:
	if not _street_road.can_walk.call():return
	if not campaign.can_enter_shop(place):
		_show_closed_hours(place)
	elif place=="food_truck" and _truck_visit_due():
		if campaign.at(place):_serve_truck_visit()
		else:walker.walk_to(Vector2(float(_shop_fronts[place].arrival),872),_serve_truck_visit)
	elif place in SHOP_INTERIORS or _shop_door_ready(place):
		# Maya can already be on her way in when Anne clicks the painted
		# doorway. Let Anne follow immediately, keeping the kitchen invite-only.
		if place=="food_truck":_request_truck_script()
		if place in SHOP_INTERIORS:_queue_interior(place)
		var x: float = _shop_fronts[place].x
		walker.walk_to(Vector2(x,872),_enter_shop.bind(place))

func _show_closed_hours(place:String)->void:
	if busy or is_instance_valid(modal) or campaign.can_enter_shop(place):return
	var closed:=_tr("今日休息","Closed today") if not ShopHours.opens_today(place,int(campaign.journey.state.day)) else _tr("已关门","Closed")
	_sheet(closed,ShopHours.posted_hours(place),[])

func _refresh_shop_fronts()->void:
	if view!="world" or not is_instance_valid(walker):return
	for place: String in _shop_fronts:
		var front:Dictionary=_shop_fronts[place]
		var open:bool=campaign.can_enter_shop(place)
		var door: Button = front.door
		var available := not busy and not is_instance_valid(modal)
		door.disabled = not available or (place=="food_truck" and open and not _shop_door_ready(place) and not _truck_visit_due())
		if place in SHOP_INTERIORS:
			var hint=front.hint
			hint.visible=available and not door.disabled and _near_shop_front(place)
			if hint.visible:
				var caption:=_tr("E  进入","E  Enter") if open else _tr("已关门","Closed")
				if hint.caption!=caption:
					hint.caption=caption
					hint.queue_redraw()
				hint.position=_street_entry_position(hint,door)
		if place=="food_truck":
			var sign := door.get_node("TruckDoorSign") as Label
			sign.visible = (_truck_opening or (available and not door.disabled)) and absf(walker.foot.x - float(front.x)) < 1050.0
			sign.position.y = -69.0 if door.button_pressed else -72.0
			if _truck_opening:
				sign.text = _tr("推门…", "Opening…")
				sign.position.y -= 4.0 + 3.0 * sin(Time.get_ticks_msec() * .012)
			elif not open:sign.text = _tr("休息中", "Closed")
			elif campaign.active() and campaign.journey.token("mayor")=="mayor:3":sign.text = _tr("取骨头", "Pick up a bone")
			elif _truck_visit_due():sign.hide() # The resident’s bubble already offers this conversation.
			else:sign.text = _tr("进餐车", "Enter kitchen")
		if open:
			door.accessibility_description = _tr("点击或按 E 进店", "Click or press E")
			if place=="food_truck":
				if campaign.active() and campaign.journey.token("mayor")=="mayor:3":door.accessibility_description=_tr("取骨头","Pick up a bone")
				elif _truck_visit_due() or not _shop_door_ready(place):door.accessibility_description=_tr("先和咸鱼说话","Talk to Xianyu first")
		else:
			var rest := not ShopHours.opens_today(place,int(campaign.journey.state.get("day",1)))
			var closed := _tr("今日休息","Closed today") if rest else _tr("已关门","Closed")
			door.accessibility_description = closed + " · " + ShopHours.posted_hours(place)

func _street_entry_position(hint:Button,door:Button)->Vector2:
	# Keep the painted door clickable. At the record shop the other person
	# standing beside it can be Theo rather than the shopkeeper.
	var foot:Vector2=walker.foot
	var right:=Rect2(foot+Vector2(94,-walker.actor_height*.68-hint.size.y*.5),hint.size)
	var left:=Rect2(right.position-Vector2(188+hint.size.x,0),hint.size)
	var block_right:=false
	var block_left:=false
	for actor in _street_road.world.get_children():
		if not actor.has_meta("campaign_resident") or not actor.is_visible_in_tree():continue
		if not actor.name.begins_with("Resident_"):continue
		var silhouette:Rect2=actor.portrait.get_rect().grow(14)
		block_right=block_right or right.intersects(silhouette)
		block_left=block_left or left.intersects(silhouette)
	if block_right and block_left:
		return foot-Vector2(hint.size.x*.5,walker.actor_height+hint.size.y+16.0)
	if not block_left and (block_right or right.intersects(door.get_rect())):return left.position
	return right.position

func _near_shop_front(place: String) -> bool:
	var reach:=_shop_entry_range(place)
	return walker.foot.x>=reach.x and walker.foot.x<=reach.y

func _shop_entry_range(place:String)->Vector2:
	var front: Dictionary = _shop_fronts[place]
	var arrival_reach:float=preload("res://scripts/rebuild/street_arrival.gd").ARRIVAL_RADIUS
	var low := minf(front.x - SHOP_DOOR_REACH, front.arrival - arrival_reach)
	var high := maxf(front.x + SHOP_DOOR_REACH, front.arrival + arrival_reach)
	# The food-truck story speaks to the chef by the service hatch. The
	# physical entry remains a separate interaction by the door.
	if place == "food_truck" and campaign.active() and campaign.journey.step_place() == place:
		low = float(front.x) - SHOP_DOOR_REACH
	return Vector2(low,high)

func _use_chess_bubble()->bool:
	if view!="world" or busy or is_instance_valid(modal) or not is_instance_valid(_street_road):return false
	var visitor:Control=_street_road.world.get_node_or_null("ChessVisitor") as Control
	if not is_instance_valid(visitor) or absf(walker.foot.x-ChessVisitor.FOOT.x)>290:return false
	if not is_instance_valid(visitor.bubble) or not visitor.bubble.is_visible_in_tree():return false
	if campaign.active() and campaign.at("chess_stall") and get_viewport().gui_get_focus_owner()!=visitor.bubble:
		var step:Dictionary=campaign.journey.current_step()
		if step.get("place")=="chess_stall" and not visitor.appointment():
			return false
	visitor.bubble.pressed.emit()
	return true

func _use_nearby_shop()->bool:
	if view!="world" or busy or is_instance_valid(modal) or not is_instance_valid(walker):return false
	for place:String in _shop_fronts:
		if place=="food_truck" and _truck_visit_due() and (campaign.at(place) or _near_shop_front(place)):
			_approach_shop_door(place)
			return true
		if not _near_shop_front(place):continue
		if not campaign.can_enter_shop(place):
			_show_closed_hours(place)
			return true
		if _shop_door_ready(place):
			if place in SHOP_INTERIORS:_shop_fronts[place].hint.keyboard_press()
			_enter_shop(place)
			return true
		if _shop_fronts[place].admission == "escorting":
			if place in SHOP_INTERIORS:_approach_shop_door(place)
			return true
	# A crowded map arrival can put Anne just beyond the entrance.
	# Walk the last few steps using the painted door's ordinary interaction.
	for place: String in SHOP_INTERIORS:
		if _shop_fronts.has(place) and campaign.at(place):
			_approach_shop_door(place)
			return true
	return false

func _shop_door_ready(place:String)->bool:
	if not _shop_fronts.has(place) or _shop_fronts[place].admission=="escorting":return false
	if place=="food_truck":
		return campaign.free_visit() or _shop_invited(place)
	return place in SHOP_INTERIORS or _shop_invited(place)

func _return_apron()->void:
	if not _shop_invited("food_truck"):return
	_shop_fronts.food_truck.admission="waiting"
	var chef:Node=_street_road.world.get_node_or_null("Resident_chef")
	if is_instance_valid(chef):chef.return_to_hatch()

func _shop_invited(place: String) -> bool:
	return _shop_fronts.has(place) and _shop_fronts[place].admission == "ready"

func _begin_shop_escort(place: String) -> void:
	if view != "world" or not _shop_fronts.has(place) or not campaign.can_enter_shop(place):
		_close()
		return
	var front: Dictionary = _shop_fronts[place]
	if front.admission != "waiting":
		return
	_close()
	var keeper: Node = _street_road.world.get_node_or_null("Resident_" + SHOP_KEEPERS[place])
	if not is_instance_valid(keeper):
		return
	if place=="food_truck":_request_truck_script()
	if place in SHOP_INTERIORS:_queue_interior(place)
	front.admission = "escorting"
	var arrived := func():
		if view == "world" and _shop_fronts.get(place, {}) == front:
			front.admission = "ready"
			if campaign.active() and place in SHOP_INTERIORS:
				var visits:Dictionary=campaign.journey.state.get("keeper_entered",{}).duplicate()
				visits[place]=[int(campaign.journey.state.day),int(core.state.minute)]
				campaign.journey.state.keeper_entered=visits
				_save()
			_refresh_shop_fronts()
			# If Anne reached the threshold first, finish only that same walk.
			# A new target, manual movement or cancellation owns a new command.
			if front.get("waiting_at_door",-1)==walker._command:
				_enter_shop(place)
	keeper.enter_door(Vector2(front.x, 848), arrived)
	_refresh_shop_fronts()

func _track_conversation_actors(dialogue: SceneDialogue, actor_id: String) -> void:
	var resident: CanvasItem
	var courier: CanvasItem
	if view == "world" and is_instance_valid(_street_road):
		courier = walker
		# Fade the same figure the player selected, including temporary visitors.
		resident = resident_portrait(str(campaign.ACTORS.get(actor_id, "")), actor_id)
	elif view in SHOP_INTERIORS:
		resident = stage.get_node_or_null("ShopResident") as TextureRect
		# Close-ups have no walker to sample once the street is unmounted.
		# Carry the painted room's light onto both figures, leaving paper alone.
		var wall:=stage.get_node_or_null("AuthoredShopInterior") as TextureRect
		if wall:dialogue.ambient_light=RoomLight.dialogue_tint(wall,view)
		for id:String in ["ShopConversation","TalkToMaya","TalkToShopKeeper","LeaveShop"]:
			var scenery:=stage.get_node_or_null(id) as Control
			if scenery!=null and scenery.visible:
				_closeup_hidden_residents.append(weakref(scenery))
				scenery.hide()
	dialogue.track_scene_actors(courier, resident)

func _after_shop_conversation(dialogue: SceneDialogue, action: Callable) -> void:
	if modal != dialogue:
		return
	dialogue.finish()
	await dialogue.closed
	if not is_inside_tree(): return
	await get_tree().process_frame
	if is_inside_tree() and not is_instance_valid(modal):
		action.call()

func _offer_shop_entry(place: String) -> void:
	if view != "world" or not _shop_fronts.has(place) or not campaign.can_enter_shop(place):
		return
	if _shop_fronts[place].admission != "waiting":
		return
	if place == "food_truck":
		_food_truck_offer()
		return
	var keeper: String = SHOP_KEEPERS[place]
	var speaker: String = campaign.ACTORS[keeper]
	var localized: String = campaign.EN_SPEAKERS.get(speaker, speaker)
	_close()
	_hide_courier_for_closeup(true)
	var dialogue := SceneDialogue.new()
	dialogue.name = "ShopInvitation"
	_track_conversation_actors(dialogue, keeper)
	dialogue.authored_text_enabled = true
	dialogue.locale = preferences.values.language
	dialogue.light_source = walker
	modal = dialogue
	UI.place(dialogue, self, Rect2(0, 0, 1600, 900))
	dialogue.set_text_rate(preferences.text_rate())
	dialogue.cue.connect(sound.dialogue_feedback)
	dialogue.closed.connect(_close)
	var line := _tr("我先进去，你跟我来。", "I'll open the shop. Come on in.")
	if place=="record_store":line=_tr("进来坐坐？我把窗边的位子留给你了。","Come in for a bit? I saved you a seat by the window.")
	dialogue.configure(_tr(speaker, localized), line, [
		{"id":"enter_shop", "text":_tr("跟你进店", "Follow inside")},
		{"id":"chat", "text":_tr("聊一会儿", "Stay and chat")},
		{"id":"leave", "text":_tr("下次再来", "Maybe later")}
	], "courier_source.jpg", SuppliedCast.portrait_key(speaker))
	dialogue.chosen.connect(func(action: String):
		if action == "enter_shop": _after_shop_conversation(dialogue, _begin_shop_escort.bind(place))
		elif action == "chat": _after_shop_conversation(dialogue, _supplied_conversation.bind(keeper, true))
		else: dialogue.finish())

func _enter_shop(place:String)->void:
	if place=="food_truck" and view=="world" and _truck_visit_due():
		_approach_shop_door(place)
		return
	if view!="world" or busy or is_instance_valid(modal) or not _shop_fronts.has(place) or not campaign.can_enter_shop(place) or not _near_shop_front(place):return
	if not _shop_door_ready(place):
		if place in SHOP_INTERIORS and _shop_fronts[place].admission=="escorting":
			_shop_fronts[place].waiting_at_door=walker._command
		return
	if place=="food_truck":
		_open_food_truck_kitchen()
	else:
		_queue_interior(place)
		_change_scene(_shop_room.bind(place),false,"",place,true)

func _process(_delta:float)->void:
	# The driver tracks system defaults. Only probe a named device again
	# if it fell back to Default, or the mixer has stopped responding.
	if preferences.values.output_device!="Default" and Time.get_ticks_msec()>=_next_output_check:
		_next_output_check=Time.get_ticks_msec()+4000
		if AudioServer.output_device!=preferences.values.output_device or AudioServer.get_time_since_last_mix()>.5:
			_refresh_audio_output()
	if is_instance_valid(modal) and modal.has_meta("cue_anchor"):_position_resident_cue(modal)
	if view=="post_office_gate" and not busy and not is_instance_valid(modal) and stage.has_meta("door_greeting"):
		var bubble:TextureButton=stage.get_meta("door_greeting")
		if not bubble.visible:bubble.show()
	elif view=="world" and is_instance_valid(_street_road):
		_refresh_shop_fronts()
	elif view in SHOP_INTERIORS and is_instance_valid(stage):
		_sync_shop_speech()
	elif view=="post_office_room" and is_instance_valid(stage):
		_sync_morning_speech()

func _sync_shop_speech()->void:
	var cue:=stage.get_node_or_null("ShopConversation") as BaseButton
	if cue==null:return
	var resident:=stage.get_node_or_null("ShopResident") as Control
	var can_talk:=view in SHOP_INTERIORS and not busy and _modal_dismissing_id==0 and not is_instance_valid(modal) and SpeechArt.painted(resident)
	if can_talk:
		var body:=resident.get_transform()*Rect2(Vector2.ZERO,resident.size)
		can_talk=Rect2(Vector2.ZERO,stage.size).has_point(body.position+body.size*Vector2(.5,.15))
		if can_talk:cue.position=SpeechArt.speech_position(body,cue.size,Rect2(Vector2.ZERO,stage.size))
	cue.visible=can_talk and cue.get_meta("available",true)
	var face:=stage.get_node_or_null("TalkToMaya" if view=="bookstore" else "TalkToShopKeeper") as Control
	if face!=null:face.visible=can_talk

func _shop_actor(place:String)->String:
	if place=="record_store" and campaign.theo_in_shop():return "guitarist"
	return {"bookstore":"bookseller","record_store":"record_clerk","tarot_shop":"TarotGuest"}[place]

# Keep the bookshop and tarot uploads for return visits. The record shop
# owns its separate resize path because its foreground uses texel UVs.
var _room_prints:Dictionary={}
var _interior_id:=""
var _interior_texture:Texture2D
const TAROT_COUNTER_ART:Array[String]=[
	"res://assets/authoring/tarot_table/answer_book_cover.png",
	"res://assets/authoring/tarot_table/back.webp"
]
# At 1600x900 and below the record store never samples the top level of
# the 3200x1800 painting. Use its existing first mip, not a second resample.
static func _record_mip(pixels:Image)->Image:
	if pixels.get_size()!=Vector2i(3200,1800):return null
	preload("res://scripts/rebuild/authored_bitmap.gd").prepare_mipmaps(pixels)
	var half:=pixels.duplicate() as Image
	half.shrink_x2()
	return half

func _fits_record_mip()->bool:
	var extent:=get_window().size
	return extent.x>0 and extent.y>0 and extent.x<=1600 and extent.y<=900

func _restore_record_room()->void:
	if _interior_id!="record_store" or _fits_record_mip():return
	var print_art:=_interior_texture as ImageTexture
	if print_art==null or print_art.get_width()!=1600:return
	if view!="record_store":
		# Outside the room, let the next entrance prepare it at full size.
		_interior_id=""
		_interior_texture=null
		return
	# A resize never blocks a click on disk. Use a separate worker key so
	# the preview cannot consume a photograph the closing reel has queued.
	const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
	const PATH=SHOP_ART+"record_store.webp"
	const FULL=Rect2i(0,0,3200,1800)
	if Bitmap.queued("%s|%s"%[PATH,FULL]):return
	Bitmap.prepare_image(PATH,true,FULL)
	while Bitmap.preparing(PATH,FULL):
		await get_tree().process_frame
		if not is_inside_tree():return
	if not Bitmap.queued("%s|%s"%[PATH,FULL]):return
	var source:=Bitmap.take_image(PATH,true,FULL)
	if source==null or print_art!=_interior_texture or _fits_record_mip():return
	if view!="record_store":
		_interior_id=""
		_interior_texture=null
		return
	# Foreground UVs use texels. Keep the same occlusion around Xanni.
	var front:=stage.get_node_or_null("CounterForeground") as Polygon2D
	if front and front.texture==print_art:
		var uv:=front.uv
		for i in uv.size():uv[i]*=2.0
		front.uv=uv
	print_art.set_image(source)

# Expand opaque RGB prints on their decode job
# so the first upload does not have to pack millions of pixels during input.
static func _shop_print(pixels:Image)->Image:
	if pixels.get_format()==Image.FORMAT_RGB8:pixels.convert(Image.FORMAT_RGBA8)
	return null

# The 2528 x 1685 wall fits vertically. In a small window the sampler
# already starts at mip 1. Copy that chain on the image worker.
static func _tarot_mip(pixels:Image)->Image:
	_shop_print(pixels)
	if pixels.get_size()!=Vector2i(2528,1685):return null
	preload("res://scripts/rebuild/authored_bitmap.gd").prepare_mipmaps(pixels)
	if not pixels.has_mipmaps():return null
	var half:=pixels.duplicate() as Image
	half.shrink_x2()
	return half

func _fits_tarot_mip()->bool:
	var extent:=get_window().size
	return extent.x>0 and extent.y>0 and extent.x<=1496 and extent.y<=842

func _restore_tarot_wall()->void:
	if _interior_id!="tarot_shop" or _fits_tarot_mip():return
	var wall:=_interior_texture as ImageTexture
	if wall==null or not wall.has_meta(&"full_wall"):return
	var original:Image=wall.get_meta(&"full_wall")
	wall.remove_meta(&"full_wall")
	wall.set_image(original)
	if view=="tarot_shop":
		var front:=stage.get_node_or_null("CounterForeground") as Polygon2D
		if front and front.texture==wall:front.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR

# Only the wall sampler uses mipmaps. Keep the full-resolution wood in
# front of Maya, padded beyond all eight vertices for linear filtering.
const BOOK_WOOD:=Rect2i(512,672,1024,576)
const BOOK_SIZE:=Vector2i(2560,1440)

func _fits_bookshop_mip()->bool:
	var window:=get_window()
	if view=="bookshop_free" or window==null:return false
	var extent:=window.content_scale_size if window.content_scale_mode==Window.CONTENT_SCALE_MODE_VIEWPORT else window.size
	return extent.x>0 and extent.y>0 and extent.x<=1280 and extent.y<=720

static func _bookshop_print(pixels:Image,small:bool)->Image:
	var shadow:=Bookshop.Cat.clear_floor(pixels)
	_shop_print(pixels)
	if small and shadow!=null and pixels.get_size()==BOOK_SIZE:
		var wood:=pixels.get_region(BOOK_WOOD)
		preload("res://scripts/rebuild/authored_bitmap.gd").prepare_mipmaps(pixels)
		if pixels.has_mipmaps():
			var wall:=pixels.duplicate() as Image
			wall.shrink_x2()
			shadow.set_meta(&"book_wall",wall)
			shadow.set_meta(&"book_wood",wood)
	return shadow

func _restore_bookshop_wall()->void:
	if _interior_id!="bookstore" or _fits_bookshop_mip():return
	var wall:=_interior_texture as ImageTexture
	if wall==null or not wall.has_meta(&"book_source"):return
	var original:Image=wall.get_meta(&"book_source")
	wall.set_image(original)
	wall.remove_meta(&"book_source")
	# The mounted foreground already uses the original texels at all sizes.
	wall.remove_meta(&"book_wood")

func _bookshop_wood(front:Polygon2D,wood:Texture2D)->void:
	var uv:=front.uv
	for i in uv.size():uv[i]-=Vector2(BOOK_WOOD.position)
	front.uv=uv
	front.texture=wood
	# The lamp centres and radii in room_light are relative to the whole
	# painting. Use a separate material with the same clock, in crop space.
	RoomLight.attach(front,"bookstore",int(core.state.minute))
	var mat:=front.material as ShaderMaterial
	var lamps:Array=RoomLight.BULBS["bookstore"]
	for i in lamps.size():
		var lamp:Vector4=lamps[i]
		var center:=(Vector2(lamp.x,lamp.y)*Vector2(BOOK_SIZE)-Vector2(BOOK_WOOD.position))/Vector2(BOOK_WOOD.size)
		var radius:=Vector2(lamp.z,lamp.w)*Vector2(BOOK_SIZE)/Vector2(BOOK_WOOD.size)
		mat.set_shader_parameter("bulb_a" if i==0 else "bulb_b",Vector4(center.x,center.y,radius.x,radius.y))

func _queue_interior(place:String)->void:
	const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
	if place!=_interior_id and not _room_prints.has(place):
		var prepare:=Callable()
		if place=="bookstore":prepare=_bookshop_print.bind(_fits_bookshop_mip())
		elif place=="tarot_shop":prepare=_tarot_mip if _fits_tarot_mip() else _shop_print
		elif place=="record_store" and _fits_record_mip():prepare=_record_mip
		Bitmap.prepare_image(SHOP_ART+place+".webp",true,Rect2i(),prepare)
	if place=="tarot_shop":
		# Decode the two prints alongside the interior, before the shop mounts.
		for art in TAROT_COUNTER_ART:
			# The jacket is drawn once with linear filtering on a 2D board.
			# The deck still uses mipmaps during the card close-up.
			if not Bitmap.textures.has(art):Bitmap.prepare_image(art,art!=TAROT_COUNTER_ART[0],Rect2i(),_shop_print)

func _interior_for(place:String)->Texture2D:
	if place==_interior_id:
		if place=="tarot_shop":_restore_tarot_wall()
		elif place=="bookstore":_restore_bookshop_wall()
		return _interior_texture
	if _room_prints.has(place):
		_interior_id=place
		_interior_texture=_room_prints[place]
		if place=="tarot_shop":_restore_tarot_wall()
		elif place=="bookstore":_restore_bookshop_wall()
		return _interior_texture
	var path:=SHOP_ART+place+".webp"
	var job:=preload("res://scripts/rebuild/authored_bitmap.gd").take_prepared(path,true,Rect2i(),Bookshop.Cat.clear_floor if place=="bookstore" else Callable())
	if job.pixels==null:
		push_error("Could not open artwork: "+path)
		return null
	if place=="bookstore":
		Bookshop.Cat.shade=ImageTexture.create_from_image(job.detail) if job.detail!=null else null
	var small:=place=="record_store" and job.detail!=null and _fits_record_mip()
	var small_wall:=place=="tarot_shop" and job.detail!=null and _fits_tarot_mip()
	var backing:Image=job.detail if small or small_wall else job.pixels
	var wood:ImageTexture
	if place=="bookstore" and job.detail!=null and job.detail.has_meta(&"book_wall") and _fits_bookshop_mip():
		wood=ImageTexture.create_from_image(job.detail.get_meta(&"book_wood"))
		if wood!=null:backing=job.detail.get_meta(&"book_wall")
	var print_art:=ImageTexture.create_from_image(backing)
	_interior_texture=print_art
	if wood!=null and print_art!=null:
		print_art.set_size_override(BOOK_SIZE)
		print_art.set_meta(&"book_source",job.pixels)
		print_art.set_meta(&"book_wood",wood)
		if not get_window().size_changed.is_connected(_restore_bookshop_wall):
			get_window().size_changed.connect(_restore_bookshop_wall)
	if small_wall and print_art!=null:
		# Preserve the odd source height for the painted window and hit areas.
		print_art.set_size_override(job.pixels.get_size())
		print_art.set_meta(&"full_wall",job.pixels)
		if not get_window().size_changed.is_connected(_restore_tarot_wall):
			get_window().size_changed.connect(_restore_tarot_wall)
	if small and not get_window().size_changed.is_connected(_restore_record_room):
		get_window().size_changed.connect(_restore_record_room)
	if place in ["bookstore","tarot_shop"] and _interior_texture!=null:
		_room_prints[place]=_interior_texture
	_interior_id=place
	return _interior_texture

const KEEPER_NOTES := {
	"bookstore":[Vector2(431,538),"在门口晾书。","Airing books outside."],
	"tarot_shop":[Vector2(718,680),"在门口抖桌布。","Shaking out the cloth outside."],
	"record_store":[Vector2(955,650),"在门口对光看唱片。","Outside with a record."]
}

func _shop_talk_label(actor:String)->String:
	return {
		"bookseller": _tr("和 Maya 说话","Talk to Maya"),
		"record_clerk": _tr("与店员交谈", "Speak to the clerk"),
		"TarotGuest": _tr("与夏透明交谈", "Talk to Xia Touming"),
		"guitarist": _tr("与 Theo 交谈", "Talk to Theo")
	}[actor]

func _shop_exit_label(place:String)->String:
	var street_label:=_tr("回到街上","Leave shop")
	return street_label+" ▶" if place=="record_store" else "◀ "+street_label

func _write_shop_note(ink:Label,place:String,actor:String)->void:
	var note:Array=KEEPER_NOTES[place]
	ink.add_theme_font_override("font",preload("res://scripts/rebuild/character_handwriting.gd").font_for(campaign.ACTORS[actor],preferences.values.language=="en"))
	ink.text=_tr(note[1],note[2])+"\n"+_tr(campaign.ACTORS[actor],campaign.EN_SPEAKERS.get(campaign.ACTORS[actor],campaign.ACTORS[actor]))

func _refresh_shop_language()->void:
	# Localize the existing counter in place so a paused visit is undisturbed.
	var door:=stage.get_node_or_null("LeaveShop") as Button
	if door!=null:UI.NavigationMark.caption(door,_shop_exit_label(view))
	var actor:=str(stage.get_meta("shop_actor",""))
	if actor.is_empty():return
	var ink:=stage.get_node_or_null("KeeperDoorNote/HandwrittenNote") as Label
	if ink!=null:_write_shop_note(ink,view,actor)
	for key:String in ["ShopConversation","TalkToMaya","TalkToShopKeeper"]:
		var target:=stage.get_node_or_null(key) as BaseButton
		if target!=null:target.accessibility_name=_shop_talk_label(actor)

func _shop_room(place: String) -> void:
	if place not in SHOP_INTERIORS:return
	_new_stage(place)
	core.state.location=campaign._district(place)
	var wall:=ColorRect.new()
	wall.color=Color("393442")
	wall.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(wall,stage,Rect2(0,0,1600,900))
	var art:=TextureRect.new()
	art.name="AuthoredShopInterior"
	var whereabouts:String=campaign.keeper_location(place)
	art.texture=_interior_for(place)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(art,stage,Rect2(0,0,1600,900))
	RoomLight.attach(art,place,int(core.state.minute))
	if place=="bookstore":Bookshop.install(self)
	var actor:=_shop_actor(place)
	stage.set_meta("keeper_location",whereabouts)
	stage.set_meta("shop_actor",actor)
	if whereabouts=="inside":
		var resident:=_seat_shop_resident(place, actor, art)
		# The cat sits on the customer side of the counter. The shelf targets
		# stay behind the resident and her conversation bubble.
		if place=="bookstore":stage.move_child(stage.get_node("BookshopCat"),-1)
		if campaign.in_town_visit():
			resident.mouse_filter=Control.MOUSE_FILTER_IGNORE
		else:
			_shop_speaker(place,actor,resident)
	elif whereabouts=="doorstep":
		var note:Array=KEEPER_NOTES[place]
		var slip:=Control.new()
		slip.name="KeeperDoorNote"
		slip.mouse_filter=Control.MOUSE_FILTER_IGNORE
		UI.place(slip,stage,Rect2(note[0],Vector2(228,112)))
		var stock:=BagMail.place(slip,BagMail.COMMON_SHEET,Rect2(0,0,228,288))
		stock.scale.y=slip.size.y/288.0
		var ink:=UI.label(slip,"",Rect2(13,6,202,96),19,Color("473d34"))
		ink.name="HandwrittenNote"
		ink.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		UI.contain_caption(ink,3)
		_write_shop_note(ink,place,actor)
	if place=="tarot_shop":
		_install_answer_book()
		if whereabouts=="inside":_install_tarot_deck()
	if place=="record_store" and campaign.shop_open(place):
		_record_turntable()
	var exit_x:=1350 if place=="record_store" else 42
	var exit_door:=UI.paper_action(stage,_shop_exit_label(place),Rect2(exit_x,817,208,50),func():_change_scene(_world.bind(place),false,_street_family(str(core.state.location)),"",true))
	exit_door.name="LeaveShop"
	if place=="tarot_shop":preload("res://scripts/tarot/shop_ink.gd").dress(exit_door)
	sound.set_location(str(core.state.location),int(core.state.minute),true)
	_hud(place,false)
	campaign.mount()

func _shop_speaker(place:String,actor:String,resident:TextureRect)->void:
	var label:=_shop_talk_label(actor)
	var talk := _new_dialogue_bubble(label)
	UI.place(talk,stage,Rect2(SpeechArt.speech_position(resident.get_rect(),Vector2(104,69),Rect2(Vector2.ZERO,stage.size)),Vector2(104,69)))
	talk.pressed.connect(func():
		if busy or view!=place or _modal_dismissing_id!=0 or is_instance_valid(modal) or not SpeechArt.painted(resident):return
		if resident.get_parent()!=stage or stage.get_meta("shop_actor","")!=actor:return
		if campaign.resume_visit(actor):return
		if place=="tarot_shop":
			if not campaign.offer_tarot_return():ChessVisitor.tarot_invite(self)
		else:
			_supplied_conversation(actor, true))
	talk.name="ShopConversation"
	if place=="bookstore":
		var face:=resident.get_rect()
		var visible_body:=Rect2(face.position+face.size*Vector2(.27,.1),Vector2(face.size.x*.46,540-face.position.y-face.size.y*.1))
		var person:=_surface_hotspot(stage,"TalkToMaya",label,visible_body,talk.pressed.emit)
		person.accessibility_name=label
		person.focus_mode=Control.FOCUS_NONE
	else:
		var head:=Rect2(resident.position+resident.size*Vector2(.15,.06),resident.size*Vector2(.70,.44))
		var face:=_surface_hotspot(stage,"TalkToShopKeeper",label,head,talk.pressed.emit)
		face.accessibility_name=label
		face.focus_mode=Control.FOCUS_NONE

func _record_turntable()->void:
	if not campaign.in_town_visit():preload("res://scripts/campaign/heirloom_outings.gd").record_sleeves(self)
	var make:=_tr("制作唱片","Make a record")
	var workbench:=_workshop_target("RecordWorktable",make,Rect2(0,398,170,76),"records")
	workbench.tooltip_text=make
	UI.paper_action(stage,make,Rect2(22,480,191,52),workbench.pressed.emit).rotation=-.035
	var listen:=_tr("听唱片 · 500 张","Listen · 500 records")
	var deck:=_surface_hotspot(stage,"RecordPlayer",listen,Rect2(0,741,357,142),_listen_in_shop)
	deck.accessibility_name=listen
	deck.tooltip_text=listen
	deck.set_meta("feedback_light",Rect2(84,20,212,82))
	var tag:=UI.paper_action(stage,listen,Rect2(36,675,314,56),_listen_in_shop)
	tag.name="ListenInShop"
	tag.rotation=-.045

func _listen_in_shop()->void:
	if busy or view!="record_store" or is_instance_valid(modal) or not campaign.shop_open(view):return
	var desk:=preload("res://scripts/town_sound/record_shop/ListeningDesk.gd").new()
	var day:=int(campaign.journey.state.get("day",1))
	if _listening_session.get("day")!=day or _listening_session.get("visit")!=campaign.in_town_visit():
		_listening_session={"day":day,"visit":campaign.in_town_visit()}
	desk.session=_listening_session
	desk.locale=preferences.values.language
	desk.sound=sound
	desk.deck.sky_print=_recent_sky_print()
	desk.closed.connect(_close.bind(true))
	get_node("ModalFocus").remember_opener(stage.get_node("ListenInShop"))
	modal=desk
	UI.place(desk,self,Rect2(0,0,1600,900))
	sound.play("paper")

func _install_answer_book() -> void:
	# The plum hardback is already painted on the pile beside the candle.
	var title := _tr("答案之书","Book of Answers")
	var hit := _surface_hotspot(stage,"ShopAnswerBook",title,Rect2(1068,538,208,84),_open_answer_book)
	hit.accessibility_name = title
	hit.tooltip_text = title
	# Only reprint the top board. The authored spine, page block and books
	# underneath stay in the shop painting.
	var foil := preload("res://scripts/tarot/answer_book.gd").new()
	foil.name = "ShopBookJacket"
	foil.cover_only = true
	foil.on_pile = true
	foil.locale = preferences.values.language
	UI.place(foil,hit,Rect2(-1,-3,211,102))
	hit.set_meta("feedback_light",Rect2(17,8,174,65))

func _ask_about_answer_book() -> void:
	preload("res://scripts/campaign/resident_invitation.gd").offer(self,"answer_book",_open_answer_book)

func _open_answer_book() -> void:
	if view!="tarot_shop" or busy or is_instance_valid(modal):return
	var book := preload("res://scripts/tarot/answer_book.gd").new()
	book.name = "AnswerBook"
	book.locale = preferences.values.language
	book.cue.connect(sound.play)
	book.closed.connect(_close)
	get_node("ModalFocus").remember_opener(stage.get_node("ShopAnswerBook"))
	modal = book
	UI.place(book,self,Rect2(0,0,1600,900))
	sound.play("journal_cover")

func _install_tarot_deck()->void:
	var deck:=preload("res://scripts/tarot/printed_card.gd").new()
	deck.name="TarotDeck"
	deck.stack=true
	UI.place(deck,stage,Rect2(750,660,80,75))
	deck.rotation=-.09
	if campaign.in_town_visit():
		deck.tooltip_text=_tr("抽一张牌","Draw a card")
		deck.pressed.connect(_open_tarot_table)
		return
	deck.disabled=true
	deck.interactive=false
	deck.focus_mode=Control.FOCUS_NONE
	deck.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _open_tarot_table()->void:
	if view!="tarot_shop" or busy or is_instance_valid(modal):return
	var table:=TarotTable.new()
	table.name="TarotTable"
	table.locale=preferences.values.language
	table.session=_tarot_session
	table.cue.connect(sound.play)
	get_node("ModalFocus").remember_opener(stage.get_node("TarotDeck" if campaign.in_town_visit() else "ShopConversation"))
	table.closed.connect(_close)
	modal=table
	UI.place(table,self,Rect2(0,0,1600,900))

func _hide_shop_speaker(dialogue:SceneDialogue)->void:
	if view not in SHOP_INTERIORS:return
	_track_conversation_actors(dialogue, "")

func _seat_shop_resident(place: String, actor: String, art: TextureRect) -> TextureRect:
	var scale_to_fit:=minf(art.size.x/art.texture.get_width(),art.size.y/art.texture.get_height())
	var painted_size:=art.texture.get_size()*scale_to_fit
	var painted_rect:=Rect2((art.size-painted_size)*.5,painted_size)
	var portrait := AuthoredCast.scene_figure(actor)
	var cover:=PackedVector2Array()
	# Foot positions sit on the shop floor, behind the painted furniture.
	var foot:Vector2={"record_store":Vector2(1104,806),"tarot_shop":Vector2(794,828),"bookstore":Vector2(606,764)}[place]
	var height:float={"record_store":570.0,"tarot_shop":590.0,"bookstore":527.0}[place]
	var extent:=portrait.texture.get_size()*height/portrait.texture.get_height()
	UI.place(portrait,stage,Rect2(foot-Vector2(extent.x*.5,extent.y),extent))
	if place=="record_store":
		# Trace the solid furniture. The opening between the painted legs is floor.
		cover = PackedVector2Array([
			Vector2(935,650),Vector2(1035,594),Vector2(1034,567),Vector2(1058,553),
			Vector2(1112,552),Vector2(1121,563),Vector2(1122,582),Vector2(1200,582),
			Vector2(1200,311),Vector2(1280,311),Vector2(1280,733),Vector2(1084,731),
			Vector2(1084,900),Vector2(1051,900),Vector2(1051,731),Vector2(1013,730),
			Vector2(1013,900),Vector2(983,900),Vector2(983,681),Vector2(935,681),
		])
	elif place=="tarot_shop":
		cover = PackedVector2Array([Vector2(619,642),Vector2(698,641),Vector2(848,641),Vector2(987,640),Vector2(1058,694),Vector2(1058,900),Vector2(595,900)])
	elif place=="bookstore":
		cover = PackedVector2Array([Vector2(350,540),Vector2(743,540),Vector2(754,485),Vector2(755,446),Vector2(907,446),Vector2(930,485),Vector2(930,757),Vector2(350,757)])
	portrait.name="ShopResident"
	var edge_y:float={"record_store":582.0,"tarot_shop":641.0,"bookstore":540.0}[place]
	RoomLight.seat(portrait,place,int(core.state.minute),edge_y)
	portrait.set_meta("speaker", campaign.ACTORS[actor])
	if not cover.is_empty():
		var front:=Foreground.foreground(stage,art.texture,painted_rect,cover)
		front.name="CounterForeground"
		# The small tarot wall and the piece in front of Xia sample the same
		# level, including the antialiased edge of the counter.
		if place=="record_store" or (place=="tarot_shop" and art.texture.has_meta(&"full_wall")):
			front.texture_filter=art.texture_filter
		if place=="bookstore" and art.texture.has_meta(&"book_wood"):
			_bookshop_wood(front,art.texture.get_meta(&"book_wood"))
		else:front.material=art.material
	return portrait

func _street_family(location:String)->String:
	if location in ["post_office","chess_stall"]:return "postal"
	if location in ["community_center","food_truck","market","grocery"]:return "community"
	if location in ["residential","lookout","bus_stop"]:return "residential"
	return "coastal"

func _leave_post_office()->void:
	core.state.location="post_office"
	await _world("post_office",_first_office_exit)
	_first_office_exit=false

var _seen_roads:Dictionary={}

func _world(arrival:String="",split_arrival:=false,doorstep:=false) -> void:
	_shop_fronts.clear()
	campaign.sync_time()
	_new_stage("post_office_gate" if doorstep else "world")
	if _street_scene_script==null:_street_scene_script=load(STREET_SCENE_SCRIPT)
	var road=_street_scene_script.new()
	if _first_atmosphere!=null:
		road.atmosphere_material=_first_atmosphere
		_first_atmosphere=null
	_street_road=road
	road.weather_time=float(Time.get_ticks_msec())/1000.0
	road.minute=int(core.state.minute)
	road.locale=preferences.values.language
	var family:=_street_family(str(core.state.location))
	road.postal=family=="postal"
	road.district="coastal" if road.postal else family
	road.can_walk=func():return view=="world" and not busy and (not is_instance_valid(modal) or (modal.has_method("allows_world_walk") and modal.allows_world_walk()))
	road.can_interact=func():return view=="world" and not busy and not is_instance_valid(modal)
	road.split_sound=split_arrival and DisplayServer.get_name()!="headless"
	if busy and not split_arrival and _seen_roads.has(family) and DisplayServer.get_name()!="headless":
		road.set_meta("covered_return",true)
	_seen_roads[family]=true
	UI.place(road,stage,Rect2(0,0,1600,900))
	road.enable_sky(sound)
	walker=road.courier
	if not arrival.is_empty():preload("res://scripts/rebuild/street_arrival.gd").place(road,arrival)
	road.map_requested.connect(_map)
	road.footstep.connect(func():sound.play("step"))
	road.cat_requested.connect(func():sound.play("cat"))
	road.ambience_changed.connect(sound.set_weather)
	road.post_office_requested.connect(func():
		_change_scene(_post_office_room.bind(0,false,true),false,"","",true))
	road.courier.z_index=2
	# The passage holds a full snapshot of the room until the street is ready.
	# Draw the road and water before mounting its audio, residents and HUD.
	if road.split_sound:
		await RenderingServer.frame_post_draw
		if not is_inside_tree() or not is_instance_valid(road) or _street_road!=road:return
		road.mount_street_sound()
	if doorstep:
		_mount_doorstep(road)
		return
	# Supplied street figures retain their original transparent pixels. They are
	# ambient neighbours; no invented dialogue or false interaction affordance.
	var loop_day:bool=campaign.active() and int(campaign.journey.state.day)==3
	var guest_place:=[ "residential","FoodTruckGuest",Vector2(9750,850) ] if loop_day else [ "community","FoodTruckGuest",Vector2(11730,850) ]
	var team_at_stall:bool=campaign.active() and campaign.journey.state.get("sandwich_team",{}).get("stage","")=="posted"
	var naonao_place:=["postal","Naonao",Vector2(1428 if team_at_stall else 1060,850)]
	if campaign.active() and int(campaign.journey.state.day)==2:
		naonao_place=["residential","Naonao",Vector2(campaign._anchor("residential")+224,850)]
	for figure:Array in [naonao_place,guest_place,["community","Siri",AuthoredCast.SIRI_WORLD_FOOT]]:
		if road.family!=figure[0]:continue
		var neighbour := AuthoredCast.scene_figure(figure[1])
		neighbour.name=figure[1]
		neighbour.set_meta("campaign_resident",figure[1])
		var subject := neighbour.texture
		if subject == null:
			neighbour.free()
			continue
		var dims: Vector2 = subject.get_size() * AuthoredCast.street_height(figure[1]) / subject.get_height()
		UI.place(neighbour, road.world, Rect2(figure[2] - Vector2(dims.x * .5, dims.y), dims))
		neighbour.modulate=walker.modulate
		road.ambient_figures.append(neighbour)
		if not campaign.in_town_visit() and figure[1] in ["FoodTruckGuest","Naonao","TarotGuest","Siri"]:
			var actor_id:String=figure[1]
			var talk:=Button.new();talk.name="Talk_Supplied_Chenyuan" if actor_id=="FoodTruckGuest" else "Talk_Supplied_"+actor_id;talk.flat=true
			talk.set_meta("campaign_resident",actor_id)
			talk.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
			for button_state in ["normal","hover","pressed","focus"]:talk.add_theme_stylebox_override(button_state,StyleBoxEmpty.new())
			UI.place(talk,road.world,Rect2(figure[2]-Vector2(dims.x*.5,dims.y),dims))
			var destination:Vector2=figure[2]+Vector2(150 if actor_id=="FoodTruckGuest" and not loop_day else -160,0)
			talk.pressed.connect(func():
				if road.can_interact.call() and SpeechArt.painted(neighbour):
					walker.walk_to(destination,func():
						if road.can_interact.call() and SpeechArt.painted(neighbour):_supplied_conversation(actor_id)))
		var pigment:=ShaderMaterial.new();pigment.shader=preload("res://scripts/rebuild/character_palette.gdshader");neighbour.material=pigment
	if road.family=="community":
		campaign.mount_weekday_stall(road)
		var beetman:=_add_supplied_world_chibi(road,"BEETMAN","BEETMAN",AuthoredCast.BEETMAN_WORLD_FOOT)
		if not campaign.in_town_visit():
			var talk:=Button.new()
			talk.name="Talk_Supplied_BEETMAN"
			talk.flat=true
			talk.z_index=2
			talk.set_meta("campaign_resident","BEETMAN")
			talk.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
			for state in ["normal","hover","pressed","focus"]:talk.add_theme_stylebox_override(state,StyleBoxEmpty.new())
			UI.place(talk,road.world,Rect2(beetman.position,beetman.size))
			talk.pressed.connect(func():
				if road.can_interact.call() and SpeechArt.painted(beetman):
					walker.walk_to(Vector2(AuthoredCast.BEETMAN_WORLD_FOOT.x-160,872),func():
						if road.can_interact.call() and SpeechArt.painted(beetman):_supplied_conversation("BEETMAN")))
		_add_supplied_world_chibi(road,"南星","NanxingWorld",AuthoredCast.NANXING_WORLD_FOOT)
	# The doorway stays reachable around residents; their visible speech bubbles take the click.
	_install_shop_doors(road)
	if road.family=="postal":
		var visitor:=ChessVisitor.new()
		visitor.name="ChessVisitor"
		visitor.host=self
		visitor.z_index=3
		road.world.add_child(visitor)
	var cast:Dictionary=AuthoredCast.RESIDENTS.duplicate()
	if road.family == "coastal":
		cast["TarotGuest"] = {"family":"coastal", "foot":Vector2(1170, 850)}
	for character_id:String in cast:
		if campaign.in_town_visit():continue
		var resident:Dictionary=cast[character_id]
		if resident.family!=road.family:continue
		var actor=preload("res://scripts/rebuild/food_truck_resident.gd").new()
		actor.name="Resident_"+character_id
		actor.set_meta("campaign_resident",character_id)
		var shop: String = str(SHOP_KEEPERS.find_key(character_id))
		if SHOP_KEEPERS.has(shop):actor.set_meta("shop_keeper", shop)
		actor.character_id=character_id
		actor.foot=resident.foot
		actor.actor_height=AuthoredCast.street_height(character_id)
		actor.courier=walker
		actor.allowed=road.can_interact
		actor.locale=func():return preferences.values.language
		UI.place(actor,road.world,Rect2(Vector2.ZERO,road.world.size))
		actor.talk_requested.connect(func():
			if character_id == "chef":_chef_conversation(0,true,true)
			elif character_id == "bookseller":_offer_shop_entry("bookstore")
			elif character_id == "record_clerk":_offer_shop_entry("record_store")
			elif character_id == "TarotGuest":_offer_shop_entry("tarot_shop")
			else:_resident_conversation(character_id,0,true))
	sound.set_location(str(core.state.location),int(core.state.minute),false)
	var old_map:Node=road.get_node_or_null("RoadMapReturn")
	if old_map!=null:old_map.hide()
	_hud(str(core.state.location),false)
	if campaign.active() and not campaign.in_town_visit():preload("res://scripts/campaign/heirloom_outings.gd").mount_street(self,road)
	campaign.mount()
	if not campaign.active():campaign.refresh_street_residents()
	preload("res://scripts/rebuild/street_speech.gd").new().install(self,road)
	if not arrival.is_empty():
		var reach:=_shop_entry_range(arrival) if arrival in SHOP_INTERIORS and _shop_fronts.has(arrival) else Vector2(-INF,INF)
		preload("res://scripts/rebuild/street_arrival.gd").make_room(road,reach)
	if road.family=="residential":
		var telescope:=preload("res://scripts/observatory/telescope_hotspot.gd").new()
		telescope.name="LookoutTelescope";telescope.road=road;telescope.locale=preferences.values.language
		UI.place(telescope,road.world,Rect2(Vector2.ZERO,road.world.size))
		telescope.requested.connect(_open_telescope)

func _open_telescope()->void:
	if busy or is_instance_valid(modal) or view!="world":return
	if not is_instance_valid(_street_road) or _street_road.family!="residential":return
	walker.cancel();walker.manual_enabled=false
	var observation:=preload("res://scripts/observatory/telescope_view.gd").new()
	observation.locale=preferences.values.language
	var flags:Dictionary=campaign.journey.state.flags if campaign.active() else core.state.world_flags
	var previous:Variant=flags.get("telescope",{})
	observation.state=previous.duplicate(true) if previous is Dictionary else {}
	observation.save_state=func(value:Dictionary)->bool:
		var had:=flags.has("telescope");var old:Variant=flags.get("telescope")
		flags["telescope"]=value
		var saved:bool=campaign.journey.save() if campaign.active() else core.save_game()
		if not saved:
			if had:flags["telescope"]=old
			else:flags.erase("telescope")
		return saved
	observation.available=func():return not busy and not is_instance_valid(modal)
	_observation_hidden.clear()
	for child in stage.get_children():
		if child is CanvasItem and child.name!="AuthoredQuickbar" and child.visible:
			_observation_hidden.append(weakref(child));child.hide()
	var tasks:=stage.find_child("OpenTasks",true,false)
	if is_instance_valid(tasks) and tasks.visible:_observation_hidden.append(weakref(tasks));tasks.hide()
	_observation=observation;view="observatory";observation.z_index=2
	observation.closed.connect(_leave_telescope)
	observation.interface_visibility_changed.connect(func(hidden:bool):
		var bar:=stage.get_node_or_null("AuthoredQuickbar")
		if is_instance_valid(bar):bar.visible=not hidden)
	observation.travel_bar=stage.get_node_or_null("AuthoredQuickbar")
	UI.place(observation,stage,Rect2(0,0,1600,900))
	PaperPresentation.fade_in(observation);sound.play("tool")

func _leave_telescope()->void:
	if not is_instance_valid(_observation) or is_instance_valid(modal):return
	if not _observation.persist():return
	_observation.restore_interface()
	stage.remove_child(_observation);_observation.queue_free();_observation=null
	for ref in _observation_hidden:
		var node=ref.get_ref()
		if is_instance_valid(node):node.show()
	_observation_hidden.clear();view="world"
	walker.manual_enabled=true
	var telescope:=stage.find_child("LookoutTelescope",true,false)
	if is_instance_valid(telescope):
		telescope.hint.show();telescope.hint.focus_mode=Control.FOCUS_ALL
		telescope.hint.grab_focus.call_deferred()

func _add_supplied_world_chibi(road:Control,speaker:String,actor_name:String,foot:Vector2)->TextureRect:
	var height:=AuthoredCast.street_height(speaker)
	var actor := AuthoredCast.scene_figure(speaker)
	actor.name=actor_name
	actor.set_meta("campaign_resident",actor_name)
	actor.set_meta("world_art",SuppliedCast.CHIBIS[speaker])
	var dims:=actor.texture.get_size()*height/actor.texture.get_height()
	UI.place(actor,road.world,Rect2(foot-Vector2(dims.x*0.5,height),dims))
	actor.modulate=walker.modulate
	actor.z_index=1
	road.ambient_figures.append(actor)
	return actor
func _look_at(text:String) -> void:
	_close()
	if is_instance_valid(walker):walker.cancel();walker.manual_enabled=false
	var line:=SceneDialogue.new()
	modal=line
	UI.place(line,self,Rect2(0,0,1600,900))
	line.configure("我",text)
	line.advanced.connect(_close)
	line.closed.connect(_close)

func _resident_conversation(character_id:String,_index:int,via_cue:=false)->void:
	if _supplied_conversation(character_id,via_cue):return

func _hud(_id:String, show_carried:bool=true) -> void:
	if not campaign.in_town_visit():preload("res://scripts/campaign/parcel_puzzles.gd").mount_delivery(self)
	var bar=preload("res://scripts/rebuild/authored_quickbar.gd").new()
	bar.locale=preferences.values.language
	if campaign.active():bar.carries_notebook=func():return campaign.journey.state.evidence.has("notebook")
	bar.available=func():return not busy and not is_instance_valid(modal) and (not is_instance_valid(_observation) or not _observation.ui_hidden)
	bar.visible=bar.available.call()
	stage.add_child(bar)
	bar.cue.connect(sound.control_feedback)
	preferences.changed.connect(bar.preference_changed)
	bar.z_index=3
	bar.set_action_enabled("camera",true)
	bar.set_action_enabled("recorder",true)
	bar.buttons.bag.tooltip_text=_tr("背包 · B","Bag · B")
	bar.buttons.map.tooltip_text=_tr("地图 · M","Map · M")
	bar.buttons.camera.tooltip_text=_tr("相机 · C","Camera · C")
	bar.buttons.recorder.tooltip_text=_tr("录音机 · R","Recorder · R")
	bar.action_requested.connect(_quickbar_action)
	if view in ["world","post_office_room"]:
		Coast.badge(bar,Rect2(Vector2.ZERO,bar.buttons.settings.size),int(campaign.journey.state.get("day",1)),preferences.values.language=="en",_open_sea_mail,AuthoredQuickbar.nameplate_texture())
		bar._layout()
		bar._link_focus()
	if campaign.active() and not campaign.in_town_visit():
		bar.add_heirloom(campaign)
		preload("res://scripts/campaign/task_slip.gd").mount(bar,campaign)
	if show_carried:_refresh_selected_letter()

func _open_sea_mail()->void:
	if busy or _title_action_pending or _modal_dismissing_id!=0 or is_instance_valid(modal):return
	var room:=stage.get_node_or_null("PostOfficeInterior")
	if is_instance_valid(room) and room.transitioning:return
	if is_instance_valid(_observation) and (_observation.ui_hidden or not _observation.persist()):return
	_remember_tool_opener("sea")
	var overlay:=_overlay(false,0)
	overlay.set_script(preload("res://modules/letter_office/atelier/shore_mail.gd"))
	overlay.compose_requested.connect(func(key:String):
		if modal!=overlay:return
		_open_workshop("seated")
		modal.desk.compose_sea(key))
	overlay.letter_read.connect(func():preload("res://scripts/campaign/heirloom_words.gd").earn(campaign,"Exchange","opened_bottle"))
	overlay.open(preferences.values.language,int(campaign.journey.state.get("day",1)),_close.bind(true))

func _quickbar_action(action:String) -> void:
	if busy or is_instance_valid(modal):return
	if view=="observatory" and (action=="tasks" or _observation.ui_hidden):return
	if is_instance_valid(_observation) and not _observation.persist():return
	_remember_tool_opener(action)
	match action:
		"heirloom":preload("res://scripts/campaign/heirloom_box.gd").show_box(self)
		"map":_map()
		"book":_book()
		"tasks":campaign.show_tasks()
		"field_notes":
			if campaign.active() and not campaign.journey.state.evidence.has("notebook"):
				campaign.show_mail_records()
		"bag":_bag()
		"camera":_camera()
		"recorder":_recorder()
		"settings":_settings_page(false)

func _recording_directory()->String:
	return core.save_path.get_base_dir()+"/recordings" if core.save_path.contains("/qa/") else "user://recordings"

func _recorder(from_bag:bool=false)->void:
	if busy:return
	if is_instance_valid(modal) and (not from_bag or modal.name not in ["MailBag","CampaignSatchel"]):return
	var upstairs:=from_bag and view=="postal_loft"
	if not upstairs and view not in SHOP_INTERIORS and view not in ["world","counter","post_office_room","observatory"]:return
	var postal_room:=stage.get_node_or_null("PostOfficeInterior")
	if is_instance_valid(postal_room) and postal_room.transitioning:return
	if is_instance_valid(_street_road) and _street_road.get("_entering")==true:return
	if from_bag:_close()
	if is_instance_valid(walker):walker.cancel();walker.manual_enabled=false
	var recorder:=preload("res://scripts/ui/field_recorder.gd").new()
	recorder.library_only=upstairs
	recorder.locale=preferences.values.language
	recorder.location_caption=_tr(PaperMap.DESTINATION_NAMES.get(_nearest_landmark(),["邮局","Post office"])[0],PaperMap.DESTINATION_NAMES.get(_nearest_landmark(),["邮局","Post office"])[1])
	recorder.directory=_recording_directory()
	recorder.details.room="writing_room" if view=="post_office_room" and post_office_room_index==1 else view
	recorder.road=_street_road if is_instance_valid(_street_road) and view=="world" else null
	recorder.location_provider=func():
		var names:Array=PaperMap.DESTINATION_NAMES.get(_nearest_landmark(),["邮局","Post office"])
		return _tr(names[0],names[1])
	recorder.sound=sound;modal=recorder
	UI.place(recorder,self,Rect2(0,0,1600,900))
	PaperPresentation.fade_in(recorder)
	recorder.closed.connect(_close);recorder.cue.connect(sound.play)
	for node_name:String in ["AuthoredQuickbar","CarriedLetter","RoadMapReturn","PostOfficeEntryHint","AtticEntry","LoftDownstairs","ToCounter","ToWorkroom","LetterOfficeSign"]:
		for node:Node in stage.find_children(node_name,"",true,false):
			if node is CanvasItem and node.visible:_camera_hidden_ui.append(weakref(node));node.hide()

func _camera()->void:
	if busy or is_instance_valid(modal) or view not in SHOP_INTERIORS and view not in ["world","counter","post_office_room","observatory"]:return
	var postal_room:=stage.get_node_or_null("PostOfficeInterior")
	if is_instance_valid(postal_room) and postal_room.transitioning:return
	if is_instance_valid(_street_road) and _street_road.get("_entering")==true:return
	# Opening the camera stops an earlier click-to-walk command as well as keys.
	# Keep the character visible, but never let a queued arrival open dialogue
	# over the camera or let the view drift while the player composes a photo.
	if is_instance_valid(walker):walker.cancel();walker.manual_enabled=false
	var camera:=FieldCamera.new()
	camera.locale=preferences.values.language
	camera.interaction_sensitivity=preferences.values.sensitivity
	if campaign.active() and view!="observatory":
		camera.same_place_print=not GrandmaPhotos.print_at(campaign.journey.state,_nearest_landmark()).is_empty()
	camera.location_caption=_tr(PaperMap.DESTINATION_NAMES.get(_nearest_landmark(),["邮局","Post office"])[0],PaperMap.DESTINATION_NAMES.get(_nearest_landmark(),["邮局","Post office"])[1])
	# QA captures stay beside the explicitly isolated test save.
	camera.save_directory=_photo_directory()
	camera.capture_provider=_capture_camera_scene
	if view=="observatory" and is_instance_valid(_observation):
		camera.show_zoom_buttons=false
		camera.sky_print_ready.connect(_keep_sky_print)
		camera.capture_provider=_observation.capture_image
		camera.capture_metadata_provider=_observation.photo_metadata
		camera.pan_provider=_observation.pan;camera.zoom_provider=_observation.magnify;camera.reset_provider=_observation.reset_view
	else:
		var composition_target:Control=stage
		if view=="world" and is_instance_valid(_street_road):
			composition_target=_street_road.world
			_street_road.photo_composition_active=true
			camera.retake_road=_street_road
		_photo_composition=preload("res://scripts/ui/photo_composition.gd").new(composition_target)
		camera.pan_provider=_photo_composition.pan
		camera.zoom_provider=_photo_composition.magnify
		camera.reset_provider=_photo_composition.reset
	modal=camera
	UI.place(camera,self,Rect2(0,0,1600,900))
	PaperPresentation.fade_in(camera)
	camera.closed.connect(_close)
	camera.actor_visibility_changed.connect(func(visible:bool):if is_instance_valid(walker):walker.visible=visible)
	camera.photo_saved.connect(func(path:String):
		_bag_photos_visible=true
		if campaign.active():
			var recent:Array=campaign.journey.state.get("closing_photos",[]).duplicate()
			recent.append(path.get_file())
			campaign.journey.state.closing_photos=recent.slice(-24)
	)
	camera.cue.connect(func(kind:String):sound.play(kind))
	sound.play("paper")
	_camera_hidden_ui.clear()
	var candidates:Array=[clock,status,_footer_shade]
	# Shop actions share the scenery's canvas. Keep them out of the saved
	# photograph as well as the jacket that can later be printed from it.
	if view in SHOP_INTERIORS:
		for action:String in ["LeaveShop","ShopConversation","CampaignInteract"]:
			candidates.append(stage.get_node_or_null(action))
	for node_name:String in ["AuthoredQuickbar","CarriedLetter","RoadMapReturn","PostOfficeEntryHint","AtticEntry","LoftDownstairs","ToWorkroom","ToCounter","LetterOfficeSign","FindStarChart","LeaveTelescope","HideObservationUI","ExplainNebula"]:
		candidates.append_array(stage.find_children(node_name,"",true,false))
	for node in candidates:
		if is_instance_valid(node) and node is CanvasItem and node.visible:
			_camera_hidden_ui.append(weakref(node));node.hide()

# Existing saves already contain the last 24 filenames. No gallery scan,
# new sidecar or extra copy of a personal photo is needed on resume.
class SkyPrintRead extends RefCounted:
	var path:=""
	var preview:Image

	func read_latest(directory:String,files:Array)->void:
		files.reverse()
		for file in files:
			if not file is String or file!=file.get_file() or not file.begins_with("DearSomewhere_") or not file.ends_with(".png"):continue
			var candidate:=directory.path_join(file)
			if not FileAccess.file_exists(candidate):continue
			var data:=FieldCamera.photo_metadata(candidate)
			if data.get("telescope")!=true:continue
			var pixels:=Image.new()
			if pixels.load(candidate)!=OK or pixels.is_empty():continue
			var ratio:=minf(1.0,768.0/maxi(pixels.get_width(),pixels.get_height()))
			pixels.resize(maxi(1,roundi(pixels.get_width()*ratio)),maxi(1,roundi(pixels.get_height()*ratio)),Image.INTERPOLATE_LANCZOS)
			path=candidate
			preview=pixels
			return

func _restore_sky_print()->void:
	_last_sky_print=null
	_last_sky_path=""
	var album:Variant=campaign.journey.state.get("closing_photos",[])
	if not album is Array or album.is_empty():return
	var job:=SkyPrintRead.new()
	# Do not block an input frame on reading or resizing a 4K original.
	var previous:=_sky_job
	while previous>=0 and _sky_job==previous:await get_tree().process_frame
	if _sky_job>=0 or _last_sky_print:return
	_sky_job=WorkerThreadPool.add_task(job.read_latest.bind(_photo_directory(),album.slice(-24)))
	while _sky_job>=0 and not WorkerThreadPool.is_task_completed(_sky_job):
		await get_tree().process_frame
	if _sky_job<0:return
	WorkerThreadPool.wait_for_task_completion(_sky_job)
	_sky_job=-1
	if job.preview and not _last_sky_print and job.path.get_file() in campaign.journey.state.get("closing_photos",[]):
		_keep_sky_print(job.path,ImageTexture.create_from_image(job.preview))

func _keep_sky_print(path:String,preview:Texture2D)->void:
	_last_sky_path=path
	_last_sky_print=preview

func _recent_sky_print()->Texture2D:
	if not _last_sky_print or not campaign.active():return null
	if _last_sky_path.get_file() not in campaign.journey.state.get("closing_photos",[]):return null
	if _last_sky_path.get_base_dir()!=_photo_directory() or not FileAccess.file_exists(_last_sky_path):return null
	return _last_sky_print

func _capture_camera_scene()->Image:
	# The camera hides its own controls; capture only the live in-game canvas.
	await RenderingServer.frame_post_draw
	if not is_inside_tree():return null
	return get_viewport().get_texture().get_image()

func _photo_directory()->String:
	return core.save_path.get_base_dir()+"/photos" if core.save_path.contains("/qa/") else "user://photos"

func _bag_photo_album(path:String)->void:
	var return_to_gallery:=_bag_photos_visible
	_close()
	var album:=FieldCamera.new()
	album.locale=preferences.values.language
	album.save_directory=_photo_directory()
	album.gallery_only=true
	album.initial_photo_path=path
	modal=album
	# Gallery ready opens the first print, so connect before mounting it.
	album.cue.connect(sound.play)
	UI.place(album,self,Rect2(0,0,1600,900))
	album.closed.connect(func():
		var return_path:=path
		if not album.gallery_paths.is_empty() and album._review_index>=0:return_path=album.gallery_paths[album._review_index]
		_close();_bag_photos_visible=return_to_gallery
		if not return_to_gallery:
			_bag(return_path,false,campaign.active())
			return
		_bag("",false)
		for item:Node in modal.find_children("BagPhoto_*","Button",true,false):
			if item.get_meta("photo_path","")==return_path:
				item.grab_focus.call_deferred()
				var pocket:=modal.find_child("PhotoPocket",true,false) as ScrollContainer
				if pocket!=null:pocket.ensure_control_visible.call_deferred(item)
				break)

func _refresh_selected_letter() -> void:
	var previous:=stage.find_child("CarriedLetter",true,false)
	if is_instance_valid(previous):stage.remove_child(previous);previous.queue_free()
	if carried.is_empty():return
	var rect:=Rect2(150,280,300,171.43) if view=="counter" else Rect2(1380,713,145,119)
	var item=preload("res://scripts/rebuild/physical_envelope.gd").new()
	UI.place(item,stage,rect)
	item.configure(core,carried)
	item.pressed.connect(func():_workbench(carried,rect))
	item.name="CarriedLetter"
	item.visible=not is_instance_valid(modal)

func _icon(parent:Node, kind:String, caption:String, rect:Rect2, callback:Callable) -> Control:
	var keys:Dictionary={"bag":"satchel","book":"handbook_closed","map":"town_map","letter":"envelope_front"}
	var icon:=TextureButton.new()
	icon.texture_normal=PhysicalArt.texture(str(keys.get(kind,kind)))
	icon.ignore_texture_size=true
	icon.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	# Item artwork/cursor supplies affordance; no shortcut/tutorial tooltip.
	icon.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	icon.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	UI.place(icon,parent,rect)
	var shade:=func():
		var active:=icon.has_focus() or icon.is_hovered()
		icon.self_modulate=Color("e5d7c1") if icon.button_pressed else (Color(1.08,1.06,1) if active else Color.WHITE)
	for change:Signal in [icon.mouse_entered,icon.mouse_exited,icon.focus_entered,icon.focus_exited,icon.button_down,icon.button_up]:
		change.connect(shade)
	icon.pressed.connect(callback)
	return icon

func _hotspot(node_name:String, tip:String, rect:Rect2, foot:Vector2, callback:Callable) -> void:
	var hit:=Button.new()
	hit.name=node_name
	hit.flat=true
	hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus"]: hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	UI.place(hit,layer,rect)
	hit.pressed.connect(func():_approach(foot,callback))

func _sort_actors() -> void:
	if not is_instance_valid(actors) or not is_instance_valid(walker):return
	var nodes:Array=actors.get_children()
	nodes.sort_custom(func(a:Control,b:Control)->bool:
		var ay:float=walker.foot.y if a==walker else float(a.get_meta("foot_y",0.0))
		var by:float=walker.foot.y if b==walker else float(b.get_meta("foot_y",0.0))
		return a.get_instance_id()<b.get_instance_id() if is_equal_approx(ay,by) else ay<by)
	for i:int in nodes.size():actors.move_child(nodes[i],i)

func _approach(point:Vector2, callback:Callable) -> void:
	if busy or is_instance_valid(modal): return
	if is_instance_valid(walker): walker.walk_to(point,callback)
	elif callback.is_valid(): callback.call()

func _objective() -> String:
	if not core.state.cases.case01.physical.inspected_front: return "先到邮局的 Desk B，看看信封上写了什么。"
	if str(core.state.cases.case01.disposition).is_empty():
		if core.has_evidence("street_renaming"):
			return "把街名记录和信封对照，见到住户后可以当面确认。"
		return "首封写着旧街名。去社区公告窗查改名记录。"
	if core.resolution_view("case01").is_empty():return "首封已有实际去向。回邮局填写这封信的处理单，复核后把邮局章落在纸上。"
	if not str(core.state.cases.case02.disposition).is_empty() and not str(core.state.cases.case03.disposition).is_empty() and not core.state.cases.case04.available:
		if not core.has_evidence("june_current_mailpoint"):return "现行收信安排还没核对。社区的登记表能和旧地址对照，然后再回邮局整理旧档箱。"
		return "三件新邮件已有记录。回邮局，整理 Desk B 的旧档箱。"
	if core.state.cases.case05.available: return "旧账簿里还有一封职员信。把事实与自己的判断分别写下，再决定去向。"
	if core.state.cases.case04.available: return "一封迟了六个夏天的信。可以调查、交付、待核实或请人复核。"
	if not core.state.cases.case02.physical.inspected_front and not core.state.cases.case03.physical.inspected_front:
		return "首封已有去向。Desk B 现在有两封新邮件，回柜台取出，再安排这趟邮路。"
	return "读清信封，再到现场核对。地图可预览耗时；阅读与交谈不会推动时钟。"

func _prepare_first_exit(door:Control)->void:
	# Keep the shader setup and the first pair of walking poses off the
	# doorway press. A player already leaving joins the same walk job.
	var tree:=get_tree()
	while is_instance_valid(door) and door.is_inside_tree() and busy:
		await tree.process_frame
	if not is_instance_valid(door) or not door.is_inside_tree():return
	await tree.create_timer(.45).timeout
	while is_instance_valid(door) and door.is_inside_tree() and busy:
		await tree.process_frame
	if not is_instance_valid(door) or not door.is_inside_tree() or _street_scene_script!=null:return
	_prepare_atmosphere()
	await tree.process_frame
	if is_instance_valid(door) and door.is_inside_tree() and not busy:
		Walker.prepare_street(tree,3)

func _prepare_atmosphere()->void:
	if _street_scene_script==null and _first_atmosphere==null:
		_first_atmosphere=ShaderMaterial.new()
		_first_atmosphere.shader=_STREET_MATERIALS[0]

func _post_office_room(index:int=0, spread_arrival:bool=false, split_counter:bool=false) -> void:
	core.state.location="post_office"
	_new_stage("post_office_room")
	post_office_room_index=clampi(index,0,1)
	sound.set_location("post_office",int(core.state.minute),true)
	var room:=PostOfficeInterior.new()
	room.navigation_allowed=func():return not busy and not is_instance_valid(modal)
	room.name="PostOfficeInterior"
	room.room_index=post_office_room_index
	room.postcard_requested.connect(func(card:Dictionary,origin:Rect2):_inspect_postcard(card,origin,room))
	UI.place(room,stage,Rect2(0,0,1600,900))
	# The production host owns Escape and pause; the standalone review close
	# button has no campaign action and is not part of this room.
	for painted:TextureRect in [room.image,room.previous_image,room.counter_foreground,room.previous_counter]:
		RoomLight.attach(painted,"post_office",int(core.state.minute))
	room.set_process_unhandled_key_input(false)
	room.close_button.hide()
	var source_scale:=Vector2(1600,900)/Vector2(1920,1080)
	var exit:=preload("res://scripts/ui/post_office_door.gd").new()
	exit.name="PostOfficeExit"
	# Illumination is centered inside the doorway; the full door remains the target.
	exit.interaction_allowed=func():return not busy and not is_instance_valid(modal) and not room.transitioning
	var door_rect:Rect2=PostOfficeInterior.DOOR_RECT
	var door_size:=door_rect.size*source_scale
	exit.set_meta("feedback_light",Rect2(door_size*Vector2(.10,.18),door_size*Vector2(.80,.66)))
	UI.place(exit,stage,Rect2(door_rect.position*source_scale,door_rect.size*source_scale))
	if _street_scene_script==null and _first_atmosphere==null and campaign.active() and int(campaign.journey.state.day)==1:
		_prepare_first_exit(exit)
	exit.activated.connect(func():
		if busy or is_instance_valid(modal) or room.transitioning:return
		sound.play("postal_door")
		_change_scene(_leave_post_office,false,"postal","",true))
	var reference:=_surface_hotspot(stage,"CounterReferenceBook","",Rect2(Vector2(430,730)*source_scale,Vector2(420,240)*source_scale),func():
		if busy or is_instance_valid(modal) or room.transitioning:return
		_book())
	# The painted compartments below the window still open the sorting tray.
	var desk:=_surface_hotspot(stage,"OpenPostalDesk","",Rect2(545,577,434,56),func():
		if busy or is_instance_valid(modal) or room.transitioning:return
		_counter())
	desk.accessibility_name=_tr("分信格","Mail sorting tray")
	if campaign.active() and campaign.journey.token()=="somewhere:0":
		# A returning player may still use the old tray shortcut.
		desk.accessibility_name=campaign.last_tab()
		var slip:=UI.label(desk,campaign.last_tab(),Rect2(155,9,124,39),24,Color("493225"))
		slip.name="OutgoingLetterTab"
		slip.autowrap_mode=TextServer.AUTOWRAP_OFF
		slip.add_theme_font_override("font",UI.ACTION_FONT)
		slip.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		slip.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		slip.mouse_filter=Control.MOUSE_FILTER_IGNORE
		slip.add_theme_stylebox_override("normal",UI.label_stock(Color("feebc5"),Vector2(9,3)))
		slip.size=Vector2(124,39)
		var lift:=func():slip.position.y=2 if desk.is_hovered() or desk.has_focus() else 9
		for event:Signal in [desk.mouse_entered,desk.mouse_exited,desk.focus_entered,desk.focus_exited]:
			event.connect(lift)
	# Prepare the existing book cover before a click has to open the desk.
	preload("res://modules/letter_office/atelier/folio.gd").prime()
	# Both the roll-top cabinet and its chair lead to the same seated view.
	var chair := _workshop_target("WindowWritingChair","",Rect2(342,490,186,260),"seated")
	chair.set_script(WindowChairTarget)
	var ledge := _workshop_target("WindowWritingDesk","",Rect2(123,218,219,539),"seated")
	ledge.set_script(RollTopWritingTarget)
	var sign:=UI.paper_action(stage,"",Rect2(270,764,192,54),chair.pressed.emit)
	sign.name="LetterOfficeSign"
	_label_letter_office()
	if not campaign.in_town_visit():preload("res://scripts/campaign/parcel_puzzles.gd").mount(self,room)
	chair.visible=post_office_room_index==1
	sign.visible=chair.visible
	ledge.visible=chair.visible
	exit.visible=post_office_room_index==0
	reference.visible=campaign.active() and post_office_room_index==0
	desk.visible=campaign.active() and not campaign.in_town_visit() and post_office_room_index==1
	room.room_changed.connect(func(next_index:int):
		chair.visible=next_index==1
		ledge.visible=chair.visible
		sign.visible=chair.visible
		post_office_room_index=next_index
		exit.visible=next_index==0
		reference.visible=campaign.active() and next_index==0
		desk.visible=campaign.active() and not campaign.in_town_visit() and next_index==1)
	if spread_arrival:
		await get_tree().process_frame
		# Keep the transition moving during an immediate skip or Continue.
		while _warming_arrival and is_inside_tree():
			await get_tree().process_frame
		if not is_inside_tree():return
	_hud("post_office",false)
	_footer()
	# Submit the new room before drawing the projected envelopes.
	if spread_arrival or split_counter:
		# A short passage resumes INSIDE frame_post_draw. Waiting only for
		# process_frame would still draw room, HUD and all bakes together.
		if split_counter and not spread_arrival and busy and DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			if not is_inside_tree():return
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(room) or room.get_parent()!=stage:return
	# Room transitions hold the outgoing scene. Paint one envelope per
	# frame so it does not compete with the first desk and ink uploads.
	await campaign.mount(spread_arrival or (split_counter and busy))

class RollTopWritingTarget extends Button:
	func _has_point(point:Vector2)->bool:
		return Geometry2D.is_point_in_polygon(point,PackedVector2Array([
			Vector2(0,539),Vector2(0,63),Vector2(30,51),Vector2(67,51),
			Vector2(67,12),Vector2(87,0),Vector2(137,4),Vector2(186,29),
			Vector2(219,97),Vector2(219,539)]))

class WindowChairTarget extends Button:
	# Outline of the chair back, seat and legs in the right-room panorama.
	func _has_point(point:Vector2)->bool:
		return Geometry2D.is_point_in_polygon(point,PackedVector2Array([
			Vector2(0,138),Vector2(20,123),Vector2(114,114),Vector2(120,62),
			Vector2(143,18),Vector2(164,0),Vector2(183,17),Vector2(179,95),
			Vector2(170,180),Vector2(148,201),Vector2(148,260),Vector2(127,260),
			Vector2(126,210),Vector2(47,212),Vector2(44,260),Vector2(23,260),
			Vector2(22,204),Vector2(0,179)]))

func _label_letter_office()->void:
	var sign:=stage.get_node_or_null("LetterOfficeSign") as Button
	if sign==null:return
	sign.text=_tr("书信事务所","Letter Office")
	UI.fit_action(sign,24)
	var caption:=_tr("书信事务所，写信或接代写委托","Letter Office. Write a letter or take a writing request.")
	if campaign.in_town_visit():caption=_tr("书信事务所，写一封自己的信","Letter Office. Write your own letter.")
	for id in ["WindowWritingChair","WindowWritingDesk","LetterOfficeSign"]:
		stage.get_node(id).accessibility_name=caption
	var room=stage.get_node_or_null("PostOfficeInterior")
	if room!=null:room.next_arrow.accessibility_name=_tr("右间，书信事务所","Right room, Letter Office")

func _open_workshop(kind:String)->void:
	var overlay:=_overlay(false,.35)
	overlay.name="CreativeWorkshop"
	overlay.set_script(preload("res://modules/letter_office/workshop_host.gd"))
	overlay.closed.connect(_close.bind(true))
	if kind=="seated":
		overlay.set_meta("off_duty",campaign.in_town_visit())
		overlay.sky_print=_recent_sky_print()
		if SharingWeek.unlocked(campaign.journey.state) and not campaign.journey.state.sharing_week.ledger.has(str(int(campaign.journey.state.day))):
			overlay.sharing_copy=SharingDesk.keep_print.bind(campaign.journey)
	overlay.open(kind,preferences.values.language,int(campaign.journey.state.get("day",1)),campaign.free_visit() if campaign.active() else false,
		campaign.round_postmarks() if kind=="seated" and campaign.active() else [],campaign.heard_round_visits() if kind=="seated" and campaign.active() else [])
	if kind=="records":
		RoomLight.attach(overlay.desk.room_art,"record_store",int(core.state.minute))
	if not campaign.in_town_visit():
		overlay.desk.keepsake_action.connect(func(word:String,source:String):preload("res://scripts/campaign/heirloom_words.gd").earn(campaign,word,source))

func _workshop_target(id:String,caption:String,bounds:Rect2,kind:String) -> Button:
	var action:=func():
		var interior:=stage.get_node_or_null("PostOfficeInterior")
		if busy or is_instance_valid(modal) or (interior and interior.transitioning):return
		if kind=="seated" and campaign.active() and campaign.journey.token()=="somewhere:0":
			campaign.open_current()
			return
		_open_workshop(kind)
	var hit:=_surface_hotspot(stage,id,caption,bounds,action)
	hit.accessibility_name=caption
	hit.set_meta("feedback_light",Rect2(bounds.size*.08,bounds.size*.84))
	return hit

func _inspect_postcard(card:Dictionary,origin:Rect2,room:Control)->void:
	if busy or is_instance_valid(modal) or not is_instance_valid(room) or room.room_index!=0:return
	var paper:=preload("res://scripts/ui/postal_postcard_view.gd").new()
	paper.card=card
	var inverse:=get_global_transform().affine_inverse()
	paper.origin=Rect2(inverse*origin.position,(inverse*origin.end)-(inverse*origin.position))
	paper.locale=preferences.values.language
	room.postcard_rack.set_held(str(card.id))
	modal=paper
	UI.place(paper,self,Rect2(0,0,1600,900))
	paper.cue.connect(sound.play)
	paper.closed.connect(func():_close())
	paper.tree_exiting.connect(func():
		if is_instance_valid(room) and is_instance_valid(room.postcard_rack):room.postcard_rack.set_held(""))
	sound.play("paper")

func _counter() -> void:
	if campaign.active():campaign.open_desk();return
	_new_stage("counter")
	sound.play("postal_door")
	sound.set_location("post_office",int(core.state.minute),true)
	var desk:=PostalDesk.new()
	_desk_surface=desk
	desk.name="PhysicalPostalDesk"
	UI.place(desk,stage,Rect2(0,0,1600,900))
	desk.configure(core)
	desk.mail_taken.connect(func(id:String,from:Rect2):
		# Custody changes only after the container emits a real, valid envelope drop.
		var take_error:String=core.take_case(id)
		if not take_error.is_empty():
			_say(take_error);desk.refresh();return
		carried=id
		_refresh_selected_letter()
		_workbench(id,from)
		if is_instance_valid(desk):desk.refresh())
	desk.handbook_requested.connect(_counter_reference_books)
	desk.registry_requested.connect(_registry)
	desk.archive_requested.connect(_archive_box)
	desk.depart_requested.connect(func():_change_scene(_post_office_room.bind(1)))
	desk.cue.connect(sound.play)
	_hud("post_office",false)
	if not carried.is_empty():_refresh_selected_letter()
	_footer()

func _surface_hotspot(parent:Node, node_name:String, tip:String, rect:Rect2, callback:Callable) -> Button:
	var hit:=Button.new()
	hit.name=node_name
	hit.flat=true
	hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus","disabled"]:hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	UI.place(hit,parent,rect)
	hit.pressed.connect(callback)
	return hit

func _refresh_counter_mail() -> void:
	if is_instance_valid(_desk_surface):_desk_surface.refresh()

func _counter_reference_books() -> void:
	_sheet("柜台资料簿","封面内页放着现行服务规程，后面按年份保留旧件处理记录。",[["查阅服务规程",func():_observe("trusted_handoff_rule")],["翻开旧账簿",_ledger]])

func _workbench(id:String,from_rect:Rect2=Rect2()) -> void:
	if busy:return
	var opened_from_bag:=is_instance_valid(modal) and modal.name=="MailBag"
	var item:Dictionary=core.case_state(id)
	if item.is_empty() or str(item.owner)!="courier":
		_say("先从柜台的实体邮件箱取出这封信，再放到面前查看。");return
	var error:String=""
	if view=="counter":_refresh_counter_mail()
	_close()
	var bench:=Workbench.new()
	bench.retain_counter_surface=view=="counter"
	if view=="counter":bench.return_rect=Rect2(150,280,300,171.43)
	if opened_from_bag and from_rect.has_area():bench.return_rect=from_rect
	modal=bench
	UI.place(bench,self,Rect2(0,0,1600,900))
	error=bench.configure(core,id)
	if not error.is_empty(): _close();_say(error);return
	if from_rect.has_area() and bench.has_method("present_from"):bench.present_from(from_rect)
	_hide_courier_for_closeup()
	bench.cue.connect(sound.play)
	if opened_from_bag:sound.play("paper")
	bench.manipulation_sensitivity=preferences.values.sensitivity
	bench.closed.connect(func():
		_close();_save()
		if opened_from_bag:_bag(id,false))
	bench.inspection_completed.connect(func(_mode:String):_save())

func _observe(id:String) -> void:
	_close()
	var script=load("res://scripts/rebuild/field_observation.gd")
	var paper:Control=script.new()
	modal=paper
	# FieldObservation sets full anchors in _ready; normalize them before setting
	# its logical canvas so an actual closeup does not issue a layout override.
	add_child(paper)
	paper.set_anchors_preset(Control.PRESET_TOP_LEFT)
	paper.position=Vector2.ZERO;paper.size=Vector2(1600,900)
	_hide_courier_for_closeup()
	var error:String=paper.configure(core,id,preferences.values.language,preferences.values.sensitivity)
	if not error.is_empty(): _close();_say(error);return
	preferences.changed.connect(paper.preference_changed)
	paper.cue.connect(sound.play)
	paper.closed.connect(func():_close();_save())
	sound.play("paper")

func _book() -> void:
	if campaign.active():
		preload("res://scripts/campaign/grandma_notebook.gd").show_book(self)
		return
	if busy:return
	_close()
	var script=load("res://scripts/rebuild/field_book.gd")
	var book:Control=script.new()
	modal=book
	UI.place(book,self,Rect2(0,0,1600,900))
	book.configure(core,preferences.values.language)
	book.cue.connect(sound.play)
	_hide_courier_for_closeup()
	book.closed.connect(func():
		_close();_save()
		if not core.state.ending.is_empty():_ending())
	sound.play("book_open")

func _hide_courier_for_closeup(keep_people:bool=false) -> void:
	var carried_icon:=stage.find_child("CarriedLetter",true,false) if is_instance_valid(stage) else null
	if is_instance_valid(carried_icon):carried_icon.hide()
	# Residents share the actor layer; hide it too so feet cannot poke out below
	# a large document while the player is examining its closeup.
	if not keep_people and is_instance_valid(actors):actors.hide()
	# The authored street residents live inside Road.world, outside the legacy
	# actor layer. Keep their feet and shadows behind the full document too.
	if is_instance_valid(_street_road) and is_instance_valid(_street_road.world):
		for child:Node in _street_road.world.get_children():
			if keep_people and child.name == &"ChessVisitor":
				var bubble := child.get_node_or_null("ChessConversation") as Control
				if is_instance_valid(bubble) and bubble.visible:
					_closeup_hidden_residents.append(weakref(bubble))
					bubble.hide()
			var scene_cue:=child.name == &"CampaignInteract" or (child.name == &"ChessVisitor" and not keep_people)
			if child is CanvasItem and child.visible and (scene_cue or (not keep_people and str(child.name).begins_with("Resident_"))):
				_closeup_hidden_residents.append(weakref(child))
				child.hide()
	if not is_instance_valid(walker):return
	walker.cancel()
	walker.manual_enabled=false
	if not keep_people:walker.hide()

func _close(user_feedback:bool=false) -> void:
	_modal_dismissing_id=0
	if is_instance_valid(_modal_input_shield):
		remove_child(_modal_input_shield)
		_modal_input_shield.queue_free()
	_modal_input_shield=null
	if is_instance_valid(modal):PaperPresentation.cancel(modal)
	if _photo_composition!=null:
		_photo_composition.restore();_photo_composition=null
		if is_instance_valid(_street_road):_street_road.photo_composition_active=false
	# Components with their own cue signal own their close sound. Internal
	# replacements/rebuilds stay silent; explicit bare-overlay dismissal is one cue.
	if user_feedback and is_instance_valid(modal) and not modal.has_signal("cue"):
		sound.play("paper")
	if is_inside_tree(): get_viewport().set_input_as_handled()
	if is_instance_valid(modal) and modal.get_script()==SettingsPage and is_instance_valid(sound):sound.settings_music(false)
	if is_instance_valid(modal):
		if modal.name in ["MailBag","CampaignSatchel"]:
			var pocket:=modal.find_child("PhotoPocket",true,false) as ScrollContainer
			if pocket!=null:_bag_photo_scroll=pocket.scroll_vertical
		remove_child(modal)
		modal.queue_free()
	modal=null
	for reference:WeakRef in _camera_hidden_ui:
		var camera_ui=reference.get_ref()
		if is_instance_valid(camera_ui):camera_ui.show()
	_camera_hidden_ui.clear()
	var restore_cast:=not _closeup_hidden_residents.is_empty() and view=="world" and is_instance_valid(_street_road)
	for reference:WeakRef in _closeup_hidden_residents:
		var resident=reference.get_ref()
		if is_instance_valid(resident) and is_instance_valid(stage) and stage.is_ancestor_of(resident):resident.show()
	_closeup_hidden_residents.clear()
	if restore_cast and campaign.active():campaign.refresh_street_residents()
	if view in SHOP_INTERIORS and campaign.active() and is_instance_valid(stage):campaign.refresh_conversation_cues()
	var carried_icon:=stage.find_child("CarriedLetter",true,false) if is_instance_valid(stage) else null
	if is_instance_valid(carried_icon):
		if carried_icon.has_method("configure") and not carried.is_empty():carried_icon.configure(core,carried)
		carried_icon.show()
	if view=="world" and is_instance_valid(actors):actors.show()
	if is_instance_valid(walker):
		walker.manual_enabled=view=="world"
		if view=="world":walker.show()
	_update_preference_save_notice()

func _dismiss_modal(user_feedback:bool=false)->void:
	if not is_instance_valid(modal) or _modal_dismissing_id!=0:return
	if modal.get_meta("filing_mail",false):
		# The bag and notes must reopen with the committed selection.
		modal.set_meta("fold_after_filing",true)
		return
	if not modal.get_meta("paper_overlay",false):
		_close(user_feedback)
		return
	if user_feedback:sound.play("map_close" if modal.name=="MapInspection" else ("book_close" if modal.name=="GrandmaNotebook" else "paper"))
	_modal_dismissing_id=modal.get_instance_id()
	var expected_id:=_modal_dismissing_id
	var on_dismiss:Callable=modal.get_meta("on_dismiss",Callable())
	_modal_input_shield=Control.new()
	_modal_input_shield.name="PaperDismissInputShield"
	_modal_input_shield.z_index=modal.z_index+1
	_modal_input_shield.mouse_filter=Control.MOUSE_FILTER_STOP
	UI.place(_modal_input_shield,self,Rect2(0,0,1600,900))
	PaperPresentation.leave(modal,func():
		if is_instance_valid(modal) and modal.get_instance_id()==expected_id:
			_close()
			if on_dismiss.is_valid():on_dismiss.call())

func _overlay(animate:bool=true,shade_alpha:float=0.22,keep_people:bool=false) -> Control:
	_close()
	modal=_mount_paper_overlay(shade_alpha)
	if animate:PaperPresentation.fade_in(modal)
	_hide_courier_for_closeup(keep_people)
	return modal

func _mount_paper_overlay(shade_alpha:float=0.22)->Control:
	var root:=Control.new()
	UI.place(root,self,Rect2(0,0,1600,900))
	root.set_meta("paper_overlay",true)
	var shade:=ColorRect.new()
	shade.color=Color(0.10,0.16,0.17,shade_alpha)
	shade.material=preload("res://scripts/ui/paper_presentation.gd").shade_material()
	UI.place(shade,root,Rect2(0,0,1600,900))
	return root

func _sheet(title:String, copy:String, actions:Array, tinted_primary:bool=false) -> Control:
	var from_cover:=view=="title"
	var root:=_overlay(true,.14 if from_cover else .22)
	var paper:=preload("res://scripts/ui/paper_sheet.gd").new()
	root.add_child(paper)
	paper.configure(title,copy,actions,_dismiss_modal.bind(true),true,from_cover,tinted_primary)
	if from_cover:_wire_cover_paper(paper)
	return paper

func _wire_cover_paper(paper:Control)->void:
	paper.cover_action_confirmed.connect(func():sound.play("paper"))
	for child in paper.get_children():
		if child is CoverPaperButton:child.paper_hovered.connect(func():sound.play("title_hover"))

func _note_position(letter:String="")->Dictionary:
	var mark:Dictionary=modal.get_meta("task_bookmark").duplicate()
	var focused:=get_viewport().gui_get_focus_owner()
	mark.row=""
	if not letter.is_empty():mark.row="FindMail_"+letter
	elif focused is BaseButton and focused.get_parent()==modal.get_node("TaskSlip"):mark.row=str(focused.name)
	return mark

func _bag_back_to_notes()->void:
	var mark:=_bag_note_bookmark
	_bag_note_bookmark={}
	_restore_notes(mark)

func _restore_notes(mark:Dictionary)->void:
	if busy or is_instance_valid(modal) or not campaign.active() or mark.is_empty():return
	# A different piece of mail may have been selected via the map. Its
	# clues and page order need not match the one we were looking at.
	if mark.day!=campaign.journey.state.day or mark.token!=campaign.journey.token():return
	campaign.TaskSlip.open(campaign,mark)
	if mark.row.is_empty():return
	var row:=modal.get_node_or_null("TaskSlip/"+str(mark.row)) as BaseButton
	if row and not row.disabled:row.grab_focus()

func _bag(focus_letter:String="",feedback:bool=true,campaign_mode:bool=false) -> void:
	if busy:return
	if campaign.active() and stage.has_meta("pocketed_mail"):
		var latest:Dictionary=stage.get_meta("pocketed_mail")
		stage.remove_meta("pocketed_mail")
		if focus_letter.is_empty() and not is_instance_valid(modal) and latest.day==campaign.journey.state.day and latest.token==campaign.journey.token():
			var letter:Dictionary=campaign.journey.state.events.get(latest.id,{})
			if letter.get("collected",false) and not letter.get("done",false):
				focus_letter=latest.id
				_bag_photos_visible=false
	if campaign.active() and not _bag_photos_visible and not campaign_mode:_bag(focus_letter,feedback,true);return
	var rebuilding_bag:=is_instance_valid(modal) and modal.name in ["MailBag","CampaignSatchel"]
	if is_instance_valid(modal) and modal.name=="CampaignTasks" and modal.has_meta("task_bookmark"):
		_bag_note_bookmark=_note_position(focus_letter)
		if _bag_note_bookmark.row.is_empty():_bag_note_bookmark.row="TasksToBag"
		_bag_photos_visible=false
	elif feedback and not rebuilding_bag:
		_bag_note_bookmark={}
	if not _bag_note_bookmark.is_empty() and (not campaign.active() or _bag_note_bookmark.token!=campaign.journey.token() or _bag_note_bookmark.day!=campaign.journey.state.day):
		_bag_note_bookmark={}
	if not focus_letter.is_empty():_bag_photos_visible=false
	var root:=_overlay(not rebuilding_bag)
	root.name="CampaignSatchel" if campaign_mode else "MailBag"
	if not _bag_note_bookmark.is_empty():
		root.set_meta("return_to_notes",true)
		root.set_meta("on_dismiss",_bag_back_to_notes)
	if view=="world" and is_instance_valid(walker):
		PaperPresentation.bind_street(root,walker,_closeup_hidden_residents)
	if _bag_photos_visible:
		var photos:Array[String]=FieldCamera.photo_paths(_photo_directory())
		var width:=clampf(104+mini(photos.size(),4)*250,856,1112)
		var rows:=maxi(1,ceili(float(photos.size())/4.0))
		var height:=300.0 if photos.is_empty() else minf(660,220+rows*188)
		var paper_size:=Vector2(width,height)
		var paper:=UI.paper_leaf(root,Rect2(Vector2.ZERO,paper_size))
		paper.name="BagPhotoGallery"
		preload("res://scripts/ui/bag_item_view.gd").center_surface(paper,Rect2(Vector2.ZERO,paper_size))
		UI.paper_heading(paper,_tr("照片","Photos"),Rect2(48,30,720,54))
		var previous_id := ""
		if _bag_selected_index >= 0 and _bag_selected_index < _bag_entries.size():
			previous_id = str(_bag_entries[_bag_selected_index].get("id", ""))
		UI.paper_action(paper,"◀  "+_tr("回到邮袋","Mailbag"),Rect2(48,92,206,46),func():sound.play("paper");_bag_photos_visible=false;_bag(previous_id,false,campaign.active())).name="BackToBag"
		if campaign.active() and not GrandmaPhotos.owned(campaign.journey.state).is_empty():
			var album:=preload("res://scripts/ui/kept_photo_collection.gd")
			var return_here:=func():
				_bag_photos_visible=true
				_bag("",false,true)
			UI.ink_action(paper,_tr("翻翻旧相册","Old photo album"),Rect2(width-392,32,270,49),func():album.show_collection(self,return_here)).name="BagKeepsakes"
		UI.paper_close(paper,Rect2(paper_size.x-101,26,54,54),_dismiss_modal.bind(true)).name="CloseBag"
		var places:Array[String]=[""]
		var place_labels:Dictionary={}
		for path:String in photos:
			var metadata:=FieldCamera.photo_metadata(path)
			var place:String=FieldCamera.Metadata.location_key(metadata)
			if not place.is_empty() and place not in places:
				places.append(place)
				place_labels[place]=FieldCamera.Metadata.location_label(metadata,preferences.values.language)
		var place_picker:=OptionButton.new();place_picker.name="PhotoPlaceFilter";place_picker.add_theme_font_size_override("font_size",20)
		UI.apply_button_style(place_picker)
		UI.apply_stationery_action(place_picker,false)
		place_picker.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		UI.place(place_picker,paper,Rect2(width-492,92,242,46));place_picker.add_item(_tr("全部地点","All places"))
		for i in range(1,places.size()):place_picker.add_item(place_labels[places[i]])
		if not _photo_place_filter.is_empty() and _photo_place_filter not in places:
			_photo_place_filter=FieldCamera.Metadata.location_key({"location":_photo_place_filter})
		if _photo_place_filter not in places:_photo_place_filter=""
		place_picker.select(places.find(_photo_place_filter))
		place_picker.item_selected.connect(func(index:int):
			if _photo_place_filter==places[index]:return
			sound.play("paper")
			_close();_photo_place_filter=places[index];_bag_photo_scroll=0;_bag("",false);modal.find_child("PhotoPlaceFilter",true,false).grab_focus.call_deferred())
		var favorite_label:=("★  " if _photo_favorites_only else "")+_tr("仅收藏","Favorites")
		var favorite_filter:=UI.paper_action(paper,favorite_label,Rect2(width-232,92,164,46),func():sound.play("paper");_close();_photo_favorites_only=not _photo_favorites_only;_bag_photo_scroll=0;_bag("",false);modal.find_child("PhotoFavoriteFilter",true,false).grab_focus.call_deferred())
		favorite_filter.name="PhotoFavoriteFilter";favorite_filter.toggle_mode=true;favorite_filter.button_pressed=_photo_favorites_only
		var filtered:Array[String]=[]
		for path:String in photos:
			var data:=FieldCamera.photo_metadata(path)
			if (_photo_place_filter.is_empty() or FieldCamera.Metadata.location_key(data)==_photo_place_filter) and (not _photo_favorites_only or data.get("favorite",false)):filtered.append(path)
		_bag_photo_grid(paper,filtered)
		if feedback:sound.play("paper")
		return

	var contents:=preload("res://scripts/ui/bag_item_view.gd").open_bag_surface(root)
	_bag_entries=_collect_bag_entries()
	_bag_slots.clear()

	var close_tab:=preload("res://scripts/ui/bag_item_view.gd").close_tab(contents,_dismiss_modal.bind(true))
	close_tab.name="CloseBag"
	if root.has_meta("return_to_notes"):
		close_tab.accessibility_name=_tr("回到备忘","Back to notes")
		close_tab.tooltip_text=close_tab.accessibility_name
	var scroll:=preload("res://scripts/ui/bag_object_item.gd").Rows.new();scroll.name="BagItemScroll"
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus=false;scroll.mouse_filter=Control.MOUSE_FILTER_STOP
	var rail:=scroll.get_v_scroll_bar();rail.custom_minimum_size.x=7
	rail.add_theme_stylebox_override("scroll",StyleBoxEmpty.new())
	for state:String in ["grabber","grabber_highlight","grabber_pressed"]:
		var thumb:=StyleBoxFlat.new();thumb.bg_color=Color("a17d4d",.42 if state=="grabber" else .7)
		thumb.set_corner_radius_all(3);thumb.content_margin_left=3;thumb.content_margin_right=3
		rail.add_theme_stylebox_override(state,thumb)
	var count:=_bag_entries.size()
	# The existing paper rail shows the other rows without changing the cell sizes.
	var list_height:=216 if count<3 else 190
	UI.place(scroll,contents,Rect2(399,571-list_height,510,list_height))
	var center:=CenterContainer.new();center.name="BagObjectsCenter";center.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	center.custom_minimum_size=Vector2(0,list_height);scroll.add_child(center)
	var grid:=GridContainer.new();grid.name="BagItemSlots";grid.columns=mini(3,maxi(1,count))
	grid.add_theme_constant_override("h_separation",14)
	# The next row starts below the clip when the first row is at rest.
	grid.add_theme_constant_override("v_separation",28)
	center.add_child(grid)
	var named_campaign_letter:=false
	var named_campaign_photo:=false
	var named_campaign_recording:=false
	for index:int in count:
		var slot:=preload("res://scripts/ui/bag_object_item.gd").new();slot.name="BagSlot_%02d"%index
		slot.custom_minimum_size=Vector2(300,214) if count==1 else (Vector2(220,214) if count==2 else Vector2(151,162))
		slot.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		slot.focus_mode=Control.FOCUS_ALL;slot.flat=true
		var entry:Dictionary=_bag_entries[index] if index<_bag_entries.size() else {}
		if not entry.is_empty():
			match str(entry.get("kind","")):
				"kept_letter":slot.name="BagKept_"+str(entry.id)
				"invitation":slot.name="BagTeamInvitation"
				"puzzle_box":slot.name="BagPuzzleCase"
				"bone":slot.name="BagBones"
				"photo":
					slot.name="SatchelPhotos" if campaign_mode and not named_campaign_photo else "BagPhotoItem_%02d"%index
					named_campaign_photo=named_campaign_photo or campaign_mode
				"recording":
					slot.name="SatchelRecordings" if campaign_mode and not named_campaign_recording else "BagRecordingItem_%02d"%index
					named_campaign_recording=named_campaign_recording or campaign_mode
				"campaign","campaign_letter":
					slot.name="BagLettersTab" if campaign_mode and not named_campaign_letter else "BagCampaignItem_%02d"%index
					named_campaign_letter=named_campaign_letter or campaign_mode
				"letter":slot.name="BagLetterItem_%02d"%index
				"evidence","campaign_evidence":slot.name="BagEvidenceItem_%02d"%index
		slot.accessibility_name=str(entry.get("label",""))
		grid.add_child(slot);_bag_slots.append(slot)
		if entry.is_empty():slot.disabled=true;continue
		var item_size:=slot.custom_minimum_size
		var bounds:=Rect2(12,12,item_size.x-24,item_size.y-(76 if count>1 else 45))
		var art:=Control.new();art.name="ItemIcon";art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		UI.place(art,slot,bounds)
		_bag_place_entry_art(art,entry,Rect2(Vector2.ZERO,bounds.size),count>2)
		slot.attach_art(art)
		var caption:=Label.new();caption.text=str(entry.get("label",""))
		caption.name="ObjectCaption"
		UI.contain_caption(caption,2)
		caption.add_theme_constant_override("line_spacing",-3)
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		caption.add_theme_font_override("font",UI.ACTION_FONT);caption.add_theme_font_size_override("font_size",19)
		caption.add_theme_color_override("font_color",Color("624c37"));caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
		caption.visible=count>1
		UI.place(caption,slot,Rect2(4,item_size.y-62,item_size.x-8,62))
		slot.set_meta("bag_index",index)
		slot.accessibility_description=str(entry.get("description",""))
		slot.pressed.connect(func():_bag_select_entry(index,false);_bag_open_selected())
		slot.focus_entered.connect(_bag_select_entry.bind(index,false))
		slot.focus_entered.connect(_reveal_bag_slot.bind(scroll,slot),CONNECT_DEFERRED)
	_bag_title_label=UI.label(contents,"",Rect2(392,575,520,38),27,Color("624c37"));_bag_title_label.name="BagItemTitle"
	_bag_title_label.add_theme_font_override("font",UI.ACTION_FONT)
	_bag_title_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	UI.contain_caption(_bag_title_label)
	var note_scroll:=ScrollContainer.new();note_scroll.name="BagNoteScroll"
	note_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	UI.place(note_scroll,contents,Rect2(402,616,500,92))
	_bag_note_label=UI.label(note_scroll,"",Rect2(0,0,500,92),24,Color("4c392b"));_bag_note_label.name="BagItemDescription"
	_bag_note_label.add_theme_font_override("font",UI.ACTION_FONT)
	_bag_note_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_bag_note_label.add_theme_constant_override("line_spacing",-3)
	_bag_note_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if count>3:scroll.bind_rows(self,grid)
	if not _bag_entries.is_empty():
		var focus_index:=0
		# An item the player opened deliberately takes precedence over the last
		# row. Resolve its stable ID after the bag changes, never a stale index.
		if focus_letter.is_empty() and campaign_mode and SharingWeek.unlocked(campaign.journey.state):
			focus_letter=_bag_anchor
		if not focus_letter.is_empty():
			for index:int in _bag_entries.size():
				if str(_bag_entries[index].get("id",""))==focus_letter:focus_index=index;break
		_bag_selected_index=mini(focus_index,_bag_entries.size()-1)
		_bag_select_entry(_bag_selected_index,false)
		if _bag_selected_index<_bag_slots.size():
			var slot_button: Button = _bag_slots[_bag_selected_index]
			_restore_inventory_focus.call_deferred(root.get_instance_id(),slot_button.get_instance_id())
	else:
		_restore_inventory_focus.call_deferred(root.get_instance_id(),root.find_child("CloseBag",true,false).get_instance_id())
		_bag_title_label.position.y=516-_bag_title_label.size.y*.5
		_bag_title_label.text=_tr("背包里还没有物品","Your backpack is empty")
		_bag_note_label.text=""
	if feedback:sound.play("paper")

func _reveal_bag_slot(scroll:ScrollContainer,slot:Button)->void:
	# The bag lining is scaled. Screen-pixel deltas and an additional automatic
	# reveal can skip the requested row. Use positions in the grid's own units.
	if not is_instance_valid(slot) or not is_instance_valid(scroll) or not slot.has_focus():return
	var grid:=slot.get_parent() as GridContainer
	if grid==null or not is_instance_valid(modal) or not modal.is_ancestor_of(scroll):return
	var top:=roundi(grid.position.y+slot.position.y)
	var bottom:=top+ceili(slot.size.y)
	if top<scroll.scroll_vertical or bottom>scroll.scroll_vertical+roundi(scroll.size.y):
		scroll.scroll_vertical=top

func _restore_inventory_focus(bag_id: int, item_id: int) -> void:
	if not is_instance_valid(modal) or modal.get_instance_id() != bag_id:
		return
	var item := instance_from_id(item_id) as Control
	if is_instance_valid(item) and modal.is_ancestor_of(item):
		item.grab_focus()

const GrandmaPhotos = preload("res://scripts/campaign/grandma_photos.gd")
const BAG_NOTE_TITLES := {
	"notebook":["外婆的本子","Grandma’s notebook"], "mayor_identity":["南星的爪印","Star South’s paw print"],
	"receipt":["归档回执","Filed receipt"], "xanni_photo":["Xanni 的合照","Xanni’s photograph"],
	"music_card":["音乐贺卡","Musical card"], "attic_key":["阁楼钥匙","Loft key"],
	"arthur_thursday":["星期四的棋摊","The Thursday chess table"], "theo_photo":["Theo 的照片","Theo’s photograph"],
	"war_identity":["旧址核对","Old address check"],
	"rae_photo":["Rae 和外婆的合影","Rae and Grandma’s photograph"], "recording_promised":["Rae 的约定","Rae’s promise"],
	"radio_repaired":["收音机修理记录","Radio repair record"], "music_delivered":["音乐贺卡送达记录","Music card delivery record"],
	"performance":["演出录音","The concert recording"]
}

func _bag_mail_label(id:String,event:Dictionary)->String:
	const Desk=preload("res://scripts/campaign/daily_mail_desk.gd")
	var english:bool=preferences.values.language=="en"
	if id=="mayor" and not campaign.journey.delivery_record("mayor:4").is_empty():
		return _tr("有爪印的回执","Paw-signed receipt")
	if Desk.LABELS.has(id):
		var marking:String=Desk.LABELS[id][1 if english else 0]
		return marking if not marking.is_empty() else _tr("信封","Envelope")
	return str(event.get("title_en" if english else "title",_tr("邮件","Mail")))

func _collect_bag_entries()->Array[Dictionary]:
	var entries:Array[Dictionary]=[]
	if campaign.active():
		var current_id:String=campaign.journey.current_id()
		var current:Dictionary=campaign.journey.current_step()
		var checking_card:=false
		if not current_id.is_empty() and not current.is_empty() and campaign.has_current_bag_item():
			# At the counter, the playable inspection and the keepsake are
			# the same physical card. Elsewhere the replay remains available.
			checking_card=current_id in ["music_found","music_home"] and current.kind=="inspect" and campaign.at("post_office")
			var event:Dictionary=campaign.journey.event(current_id)
			var description:String=campaign.mailbag_note()
			entries.append({"kind":"campaign","id":current_id,"label":_bag_mail_label(current_id,event),"description":description,"event":event,"step":current})
		for id:Variant in campaign.journey.state.get("events",{}):
			var progress:Dictionary=campaign.journey.state.events[id]
			if str(id)==current_id or not progress.get("collected",false) or progress.get("done",false):continue
			var label:String=_bag_mail_label(str(id),campaign.journey.event(str(id)))
			entries.append({"kind":"campaign_letter","id":str(id),"label":label,"description":campaign.mailbag_note(str(id))})
		if SharingWeek.unlocked(campaign.journey.state):
			SharingDesk.append_bag(entries,campaign.journey.state,preferences.values.language=="en")
		if campaign.journey.state.get("team_invited",false):
			var posted:bool=campaign.journey.state.get("sandwich_team",{}).get("stage","")=="posted"
			var line:=_tr("我们三个人的回函已经寄出去了。","We posted our answer together.") if posted else _tr("咸蛋黄和小浣熊在社区中心等我。","Yolk and Siri are at the Community Center.")
			if not posted and int(campaign.journey.state.day)!=2:line=_tr("那天，咸蛋黄和小浣熊给我留了个位置。","Yolk and Siri saved me a place that day.")
			entries.append({"kind":"invitation","id":"team_invitation","label":_tr("组队邀请函","Team invitation"),"description":line})
		if not campaign.in_town_visit() and campaign.journey.state.get("south_box",{}).get("phase","")=="sealed":
			entries.append({"kind":"puzzle_box","id":"south_box","label":_tr("拼图贺卡","Jigsaw card"),"description":_tr("透过盖子，能看清下面的字了。","I can read the writing through the lid now.")})
		var bone_count:int=campaign.journey.bone_count()
		if campaign.journey.state.flags.get("last_letter_place","")=="bag":
			entries.append({"kind":"kept_letter","id":"last_letter","label":_tr("外婆的最后一封信","Grandma’s last letter")})
		if bone_count>0:
			entries.append({"kind":"bone","id":"bone","label":_tr("给南星的骨头 × %d","Bone for Star South × %d")%bone_count,
				"description":_tr("在餐车买的，给南星留着。","I picked this up at the food truck for Star South.")})
		var english_notes:Dictionary={}
		if preferences.values.language=="en":
			for event:Dictionary in campaign.journey.catalog.events:
				for step:Dictionary in event.steps:english_notes.merge(step.get("gives_en",{}),true)
			if campaign.journey.state.flags.get("war_sealed",false):english_notes.war_identity=campaign.journey.PublicRoute.NOTE[1]
		for key:Variant in campaign.journey.state.get("evidence",{}):
			var id:=str(key)
			if id=="bone" or (id=="music_card" and (checking_card or campaign.journey.state.events.music_home.done)):continue
			var value:Variant=campaign.journey.state.evidence[key]
			var labels:Array=BAG_NOTE_TITLES.get(id,["现场记录","Field note"])
			var title:String=str(labels[1 if preferences.values.language=="en" else 0])
			if value is Dictionary:title=str(value.get("title",title))
			if GrandmaPhotos.has(id):title=GrandmaPhotos.text(id,"title",preferences.values.language=="en")
			var note:String=str(value.get("text",value.get("description",_tr("已经记录下来的线索。","A clue already recorded.")))) if value is Dictionary else str(english_notes.get(id,value))
			if GrandmaPhotos.has(id):note=GrandmaPhotos.text(id,"note",preferences.values.language=="en")
			entries.append({"kind":"campaign_evidence","id":"campaign:"+id,"label":title,"description":note})
	for id:String in core.CASE_IDS:
		var state:Dictionary=core.case_state(id)
		if state.get("available",false) and state.get("owner","")=="courier" and str(state.get("disposition","")).is_empty():
			var front:Dictionary=core.case_view(id).get("front",{})
			var recipient:String=str(front.get("recipient",_tr("待阅读信件","Unread letter")))
			entries.append({"kind":"letter","id":id,"label":recipient,"description":_tr("收件人：","To: ")+recipient,"front":front})
	for observation:Dictionary in core.dossier_view(preferences.values.language).get("observations",[]):
		var id:String=str(observation.get("id",""));if id.is_empty():continue
		entries.append({"kind":"evidence","id":id,"label":str(observation.get("title",_tr("现场记录","Field note"))),"description":str(observation.get("text",_tr("已经记下的现场观察。","An observation recorded in the field.")))})
	var prints:=FieldCamera.photo_paths(_photo_directory())
	for index:int in prints.size():
		var path:=prints[index]
		var data:Dictionary=FieldCamera.photo_metadata(path)
		var label:String=str(data.get("caption","")).strip_edges()
		if label.is_empty():
			label=_tr("照片 %02d","Photo %02d")%(index+1) if prints.size()>1 else _tr("照片","Photo")
		var place:String=FieldCamera.Metadata.location_label(data,preferences.values.language).strip_edges()
		entries.append({"kind":"photo","id":path,"path":path,"label":label,"description":place})
	var record_directory:String=_recording_directory()
	if not DirAccess.dir_exists_absolute(record_directory):return entries
	var recorded_paths:=preload("res://scripts/ui/field_recorder.gd").saved_paths(record_directory)
	for index:int in recorded_paths.size():
		var path:String=recorded_paths[index]
		var metadata:Dictionary=FieldCamera.Metadata.read(path+".json")
		var title:String=str(metadata.get("name",""))
		if title.is_empty():title=_tr("录音 %d","Recording %d")%(recorded_paths.size()-index)
		var details:=PackedStringArray([_tr("现场录音","Field recording")])
		var place:=FieldCamera.Metadata.location_label(metadata,preferences.values.language)
		if not place.is_empty():details.append(place)
		var duration:=maxf(0,float(metadata.get("seconds",0)))
		var seconds:=int(duration)
		if duration>0:details.append("%02d:%02d"%[seconds/60,seconds%60])
		entries.append({"kind":"recording","id":path,"path":path,"label":title,"description":" · ".join(details)})
	return entries

func _bag_entry_texture(entry:Dictionary,thumbnail:bool)->Texture2D:
	if entry.get("kind")=="sharing":return SharingDesk.entry_texture(campaign.journey.state.sharing_week,entry.code)
	var kind:String=str(entry.get("kind",""))
	if kind=="photo":
		var path:String=str(entry.get("path",""))
		var display_scale := (get_viewport().get_final_transform()*get_global_transform_with_canvas()).get_scale().abs()
		var maximum:Vector2i=Vector2i(((Vector2(170,132) if thumbnail else Vector2(540,440))*display_scale).ceil()).max(Vector2i.ONE)
		var cache_key:=path+"#"+str(maximum)
		if _bag_photo_texture_cache.has(cache_key):return _bag_photo_texture_cache[cache_key]
		var image:=Image.new()
		if image.load(ProjectSettings.globalize_path(path))==OK:
			var ratio:=minf(float(maximum.x)/image.get_width(),float(maximum.y)/image.get_height())
			if ratio<1.0:image.resize(maxi(1,roundi(image.get_width()*ratio)),maxi(1,roundi(image.get_height()*ratio)),Image.INTERPOLATE_LANCZOS)
			var texture:=ImageTexture.create_from_image(image)
			if _bag_photo_texture_cache.size()>=64:_bag_photo_texture_cache.erase(_bag_photo_texture_cache.keys()[0])
			_bag_photo_texture_cache[cache_key]=texture
			return texture
	if kind=="letter":
		var envelope:=PhysicalArt.texture("envelope_front")
		return envelope if envelope!=null else BagCampaignArt.texture("envelope")
	if GrandmaPhotos.has(str(entry.get("id","")).trim_prefix("campaign:")):return null
	var quickbar_id:=""
	if kind=="recording" or entry.get("id")=="campaign:performance":
		quickbar_id="recorder"
	elif kind in ["evidence","campaign_evidence"]:
		quickbar_id="book"
	if not quickbar_id.is_empty():
		return AuthoredQuickbar.artwork(quickbar_id)
	return null

func _bag_place_entry_art(parent:Control,entry:Dictionary,bounds:Rect2,thumbnail:bool)->Control:
	var kind:=str(entry.get("kind",""))
	if kind=="puzzle_box":
		return preload("res://scripts/campaign/parcel_puzzles.gd").print_icon(parent,bounds,preferences.values.language=="en")
	if kind=="invitation":
		const Stock=preload("res://scripts/ui/town_stationery.gd")
		var width:=minf(bounds.size.x,bounds.size.y*1.35)
		var dims:=Vector2(width,width*.74)
		var invite:=Stock.paper(parent,Rect2(bounds.get_center()-dims*.5,dims),-.08)
		Stock.picture(invite,Stock.emblem(1),Rect2(dims*Vector2(.26,.17),dims*Vector2(.49,.64)))
		return invite
	if kind=="bone":
		return CampaignBoneTrade._bone(parent,bounds)
	var id:=str(entry.get("id",""))
	var key:=id.trim_prefix("campaign:")
	if GrandmaPhotos.has(key):return preload("res://scripts/ui/bag_item_view.gd").photo(parent,key,bounds)
	if key=="attic_key":return preload("res://scripts/ui/bag_item_view.gd").loft_key(parent,bounds)
	match id:
		"campaign:notebook":
			var book := UI.texture(parent,"",bounds)
			book.texture = preload("res://scripts/campaign/grandma_notebook.gd").CLOSED
			book.name = "GrandmaNotebookCover"
			return book
		"campaign:mayor_identity":
			var side:=minf(bounds.size.x,bounds.size.y)*.81
			var stamp:=BagReceipt.paw_art(parent,Rect2(bounds.get_center()-Vector2.ONE*side*.5,Vector2.ONE*side))
			stamp.rotation=0
			return stamp
		"campaign:receipt":
			return BagReceipt.inventory_art(parent,bounds)
		"campaign:music_card","campaign:music_delivered":
			return BagMail.place(parent,"music_folded",bounds)
	var texture:Texture2D
	if kind in ["campaign","campaign_letter","kept_letter"]:
		if id=="grandmother":
			var atlas:=AtlasTexture.new()
			atlas.atlas=BagCampaignArt.texture("grandmother_closed")
			atlas.region=BagFirstSeal.BODY.grow(3)
			atlas.filter_clip=true
			texture=atlas
		elif id=="mayor" and not campaign.journey.delivery_record("mayor:4").is_empty():
			return BagReceipt.inventory_art(parent,bounds)
		elif id=="dog_gift":
			var progress:Dictionary=campaign.journey.state.events.dog_gift
			var packing:=3 if int(progress.step)>3 else 0
			if int(progress.step)==3:packing=campaign.journey.work("dog_gift").get("answer",{}).get("actions",[]).size()
			return preload("res://scripts/campaign/gift_parcel.gd").place(parent,bounds,packing)
		elif id=="radio":
			texture=preload("res://assets/ui/inspection/parcel_dent.png")
		else:
			return campaign.place_carried_exterior(parent,id,bounds)
	else:
		texture=_bag_entry_texture(entry,thumbnail)
	if kind=="photo" and texture!=null:
		var print_size:=Vector2(280,192)
		print_size*=minf(bounds.size.x/print_size.x,bounds.size.y/print_size.y)
		var print_art:=FieldCamera.PhotoPaper.new();print_art.image=texture;print_art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		return UI.place(print_art,parent,Rect2(bounds.get_center()-print_size*.5,print_size))
	if texture==null:
		var missing := UI.label(parent,_tr("找不到原件","Original missing"),bounds,18,Color("775a43"))
		missing.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		missing.mouse_filter=Control.MOUSE_FILTER_IGNORE
		return missing
	var art:=TextureRect.new()
	art.texture=texture
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return UI.place(art,parent,bounds)

func _bag_select_entry(index:int,feedback:bool=true)->void:
	if index<0 or index>=_bag_entries.size():return
	_bag_selected_index=index
	var entry:Dictionary=_bag_entries[index]
	if campaign.active() and SharingWeek.unlocked(campaign.journey.state):
		_bag_anchor=str(entry.get("id",""))
	_bag_title_label.text=str(entry.get("label",_tr("物品","Item")))
	_bag_note_label.text=str(entry.get("description",""))
	if _bag_note_label.text==_bag_title_label.text:_bag_note_label.text=""
	_bag_note_label.visible=not _bag_note_label.text.is_empty()
	(_bag_note_label.get_parent() as ScrollContainer).scroll_vertical=0
	var slot:Button=_bag_slots[index]
	for item:Button in _bag_slots:
		item.mark_selected(item==slot)
		var icon:=item.find_child("SelectedItemArtwork",false,false)
		if icon!=null:icon.name="ItemIcon"
	slot.get_node("ItemIcon").name="SelectedItemArtwork"
	# A short caption already printed beneath the selected illustration needs
	# no second title. Keep the full line for a single item and long names.
	var repeat_caption:bool=slot.caption_fits()
	_bag_title_label.visible=not repeat_caption
	_bag_title_label.position.y=535 if repeat_caption else 575
	var note_scroll:=_bag_note_label.get_parent() as ScrollContainer
	note_scroll.position.y=584 if repeat_caption else 616
	note_scroll.size.y=124 if repeat_caption else 92
	for item:Button in _bag_slots:
		item.set_raised(item==slot)
	if feedback:sound.play("paper")

func _bag_open_selected()->void:
	if _bag_selected_index<0 or _bag_selected_index>=_bag_entries.size():return
	var entry:Dictionary=_bag_entries[_bag_selected_index]
	match str(entry.get("kind","")):
		"sharing":SharingDesk.present(self,"bag",entry.code)
		"kept_letter":preload("res://scripts/campaign/kept_letter_viewer.gd").show_grandma(self,str(entry.id),_bag.bind(str(entry.id),false,true))
		"letter":
			carried=str(entry.id);_refresh_selected_letter();_workbench(str(entry.id),BAG_PREVIEW)
		"photo":_bag_photo_album(str(entry.path))
		"recording":_bag_recordings(str(entry.path))
		"evidence","campaign_evidence":
			if str(entry.id)=="campaign:performance":
				campaign.replay_recording()
				modal.set_meta("on_dismiss",_bag.bind(str(entry.id),false,true))
			elif str(entry.id)=="campaign:notebook":
				preload("res://scripts/campaign/grandma_notebook.gd").show_book(self,_bag.bind(str(entry.id),false,true))
			elif str(entry.id).begins_with("campaign:"):_bag_inspect_item(entry)
			else:_observe(str(entry.id))
		"invitation":preload("res://scripts/campaign/sandwich_team.gd").view_invitation(self,_bag.bind(str(entry.id),false,true))
		"puzzle_box":preload("res://scripts/campaign/parcel_puzzles.gd").check_address(self,_bag.bind(str(entry.id),false,true))
		"bone":_bag_inspect_item(entry)
		"campaign":
			var step:Dictionary=entry.get("step",campaign.journey.current_step())
			if not step.is_empty() and (campaign.field_mail() or campaign.at(str(step.get("place","")))):campaign.open_current()
			else:_map(_bag.bind(str(entry.id),false,true))
		"campaign_letter":
			if not campaign.journey.available(str(entry.id)):
				if not campaign.inspect_waiting_mail(str(entry.id),true):_bag_inspect_item(entry)
				return
			if not campaign.journey.select(str(entry.id)):
				_show_save_problem(campaign.localized_error(campaign.journey.last_error));return
			campaign.mount()
			var step:Dictionary=campaign.journey.current_step()
			if not step.is_empty() and (campaign.field_mail() or campaign.at(str(step.get("place","")))):campaign.open_current()
			else:_map(_bag.bind(str(entry.id),false,true))

func _bag_inspect_item(entry:Dictionary)->void:
	var photo_id:=str(entry.id).trim_prefix("campaign:")
	if GrandmaPhotos.has(photo_id):
		if not campaign.journey.state.evidence.has(photo_id):return
		preload("res://scripts/ui/kept_photo_view.gd").show_photo(self,photo_id,func():_bag(str(entry.id),false,true))
		return
	var root:=_overlay()
	root.set_script(preload("res://scripts/ui/bag_item_view.gd"))
	root.configure(self,entry)

func _bag_recordings(path:String="")->void:
	_recorder(true)
	if not is_instance_valid(modal) or modal.name!="FieldRecorder":return
	if modal.open_library(path):sound.play("paper")
	modal.closed.disconnect(_close)
	modal.closed.connect(func():
		var selected:String=modal.selected_path
		_close()
		_bag(path if selected.is_empty() else selected,false))

func _switch_bag_tab(photos:bool)->void:
	if busy or not is_instance_valid(modal) or modal.name!="MailBag" or _bag_photos_visible==photos:return
	_bag_photos_visible=photos
	_bag()
	_focus_bag_tab.call_deferred(modal.get_instance_id())

func _focus_bag_tab(expected_id:int)->void:
	if not is_inside_tree() or not is_instance_valid(modal) or modal.get_instance_id()!=expected_id:return
	var tab:=modal.find_child("BagPhotosTab" if _bag_photos_visible else "BagLettersTab",true,false) as Control
	if tab!=null:tab.grab_focus()

func _bag_photo_grid(paper:Control,photos:Array[String])->void:
	if photos.is_empty():
		var empty:=Label.new()
		empty.name="EmptyPhotoPocket"
		empty.text=_tr("这里没找到照片","No photos here") if _photo_favorites_only or not _photo_place_filter.is_empty() else _tr("还没有照片","No photos yet")
		empty.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		empty.add_theme_font_size_override("font_size",26)
		empty.add_theme_color_override("font_color",Color("73665c"))
		empty.mouse_filter=Control.MOUSE_FILTER_IGNORE
		UI.place(empty,paper,Rect2(48,paper.size.y*.5+40,paper.size.x-96,58))
		return
	var scroll:=ScrollContainer.new();scroll.name="PhotoPocket"
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	UI.place(scroll,paper,Rect2(48,168,paper.size.x-96,paper.size.y-208))
	var center:=CenterContainer.new()
	center.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var grid=preload("res://scripts/ui/photo_pocket_grid.gd").new();grid.name="PhotoGrid"
	grid.columns=mini(4,photos.size())
	grid.scroller=scroll
	grid.thumbnails=_photo_thumbnails;grid.thumbnail_order=_photo_thumbnail_order
	grid.caption_loader=func(path:String):
		var data:=FieldCamera.photo_metadata(path)
		var caption:=FieldCamera.caption_for(path)
		return ("★ " if data.get("favorite",false) else "")+(caption if not caption.is_empty() else FieldCamera.Metadata.location_label(data,preferences.values.language))
	grid.unavailable_text=_tr("照片无法打开","Photo unavailable")
	grid.add_theme_constant_override("h_separation",20);grid.add_theme_constant_override("v_separation",18)
	center.add_child(grid)
	for index:int in photos.size():
		var path:String=photos[photos.size()-1-index]
		var item:=Button.new();item.name="BagPhoto_%d"%index;item.flat=true;item.custom_minimum_size=Vector2(230,170)
		item.set_meta("photo_path",path)
		item.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		for state:String in ["normal","hover","pressed","focus"]:item.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		item.add_theme_stylebox_override("focus",UI.ink_focus())
		grid.add_child(item)
		var photo:=FieldCamera.PhotoPaper.new();photo.name="PhotoPrint";photo.mouse_filter=Control.MOUSE_FILTER_IGNORE
		UI.place(photo,item,Rect2(5,2,220,151))
		var caption:=Label.new();caption.name="PhotoCaption"
		caption.autowrap_mode=TextServer.AUTOWRAP_OFF
		caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.add_theme_font_size_override("font_size",18);caption.add_theme_color_override("font_color",Color("665240"))
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;caption.clip_text=true;caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
		UI.place(caption,photo,Rect2(15,124,190,24))
		item.pressed.connect(func():_bag_photo_album(path))
		item.mouse_entered.connect(func():photo.position.y=0)
		item.mouse_exited.connect(func():photo.position.y=2)
		item.focus_entered.connect(func():photo.position.y=0)
		item.focus_exited.connect(func():photo.position.y=2)
	# Restore after the container has measured its new grid; its range clamps
	# naturally if photos have been removed since the previous visit.
	scroll.set_deferred("scroll_vertical",_bag_photo_scroll)

func _case_speaker(name_text:String,english:bool)->String:
	match name_text:
		"尚未确认身份":return "Unknown resident" if english else name_text
		"尘缘":return "Chenyuan" if english else name_text
		"Community Center Clerk":return name_text if english else "社区中心职员"
	return name_text

func _talk(id:String, via_cue:=false) -> void:
	if not via_cue:
		var speaker:String=core.known_person_label(id)
		offer_dialogue_cue(_case_speaker(speaker,false),Vector2(1104,304),_talk.bind(id,true),_case_speaker(speaker,true),id)
		return
	var error:String=core.meet(id)
	if not error.is_empty():_say(error);return
	_save()
	_dialogue(id,core.dialogue_greeting(id,preferences.values.language))

func _dialogue(id:String, line:String) -> void:
	_close()
	if is_instance_valid(walker):walker.gesture("talk")
	_hide_courier_for_closeup(true)
	var dialogue:=SceneDialogue.new()
	dialogue.locale=preferences.values.language
	_track_conversation_actors(dialogue,id)
	dialogue.light_source=walker
	modal=dialogue
	UI.place(dialogue,self,Rect2(0,0,1600,900))
	var choices:Array=[]
	var topics:Array=core.dialogue_topics(id,preferences.values.language)
	for topic:Dictionary in topics:
		choices.append({"id":"topic_"+str(topic.id),"text":str(topic.label)})
	if id=="chenyuan" and carried=="case02" and core.has_evidence("trusted_handoff_rule"):
		choices.append({"id":"handoff","text":_tr("确认顺路上山送件","Arrange a handoff")})
	for mail_id:String in core.pending_recipient_readings(id):
		choices.append({"id":"reading_"+mail_id,"text":_tr("等对方读完这封信","Wait while they read")})
	if not carried.is_empty():
		choices.append({"id":"deliver","text":_tr("交出手中的这封信","Hand over the letter")})
	else: choices.append({"id":"bag","text":_tr("从邮袋取出邮件","Take mail from the bag")})
	choices.append({"id":"leave","text":_tr("结束交谈 ▶","Say goodbye ▶")})
	_conversation_person=id
	dialogue.configure(_case_speaker(core.known_person_label(id),dialogue.locale=="en"),line,choices,"CHAR_courier",str(PERSON_ART.get(id,"")))
	dialogue.cue.connect(sound.dialogue_feedback)
	dialogue.set_text_rate(preferences.text_rate())
	dialogue.closed.connect(_close)
	dialogue.chosen.connect(func(choice:String):_choose_dialogue(id,choice))

func _choose_dialogue(id:String, choice:String) -> void:
	if choice=="leave":modal.finish();return
	if choice=="bag":_bag();return
	if choice=="deliver":_deliver_to(id);return
	if choice.begins_with("reading_"):
		var mail_id:=choice.trim_prefix("reading_")
		_spoken_question(_tr("我在这里等一会儿。如果你愿意，现在可以看看信。","I can wait here a moment if you’d like to read it now."),func():
			var error:String=core.witness_recipient_reading(mail_id)
			_save()
			_dialogue(id,core.recipient_feedback(mail_id,preferences.values.language) if error.is_empty() else error))
		return
	if choice=="handoff":
		_spoken_question(_tr("你接下来的路程顺路上山吗？这封本地件不需要代签，我们先约好到达时刻。","Are you heading uphill? This local letter doesn’t need a signature. Can we agree on a time?"),func():
			var result:String=core.agree_handoff(int(core.state.minute)+30,true,true)
			if result.is_empty():sound.play("commit")
			_save()
			_dialogue(id,_tr("我半小时后到观景台。无须代签的本地件，可以登记给我带去。信要实际交给我，约定才成为交付。","I’ll be at the lookout in half an hour. You can put me down for local mail that needs no signature. I’ll take responsibility once you hand it to me.") if result.is_empty() else result))
		return
	if not choice.begins_with("topic_"):return
	var topic_id:=choice.trim_prefix("topic_")
	for topic:Dictionary in core.dialogue_topics(id,preferences.values.language):
		if str(topic.id)!=topic_id:continue
		_spoken_question(str(topic.question),func():
			var result:Dictionary=core.speak(id,topic_id,preferences.values.language)
			_save()
			_dialogue(id,str(result.answer) if str(result.error).is_empty() else str(result.error)))
		return

func _spoken_question(line:String, reply:Callable) -> void:
	_close()
	if is_instance_valid(walker):walker.gesture("talk");walker.manual_enabled=false;walker.hide()
	var dialogue:=SceneDialogue.new()
	dialogue.locale=preferences.values.language
	dialogue.light_source=walker
	modal=dialogue
	UI.place(dialogue,self,Rect2(0,0,1600,900))
	dialogue.configure(_tr("你","You"),line,[],"CHAR_courier",str(PERSON_ART.get(_conversation_person,"")))
	dialogue.cue.connect(sound.dialogue_feedback)
	dialogue.set_text_rate(preferences.text_rate())
	dialogue.closed.connect(_close)
	dialogue.advanced.connect(reply)

func _deliver_to(person:String) -> void:
	if carried.is_empty():return
	var id:=carried
	var action:="delegate" if person=="chenyuan" else "deliver"
	var error:String=core.dispose(id,action,person)
	if not error.is_empty():_dialogue(person,error);return
	carried=""
	var icon=stage.find_child("CarriedLetter",true,false)
	if is_instance_valid(icon):icon.hide();icon.queue_free()
	var caption=stage.find_child("CarriedCaption",true,false)
	if is_instance_valid(caption):caption.hide();caption.queue_free()
	_say(_objective())
	if not core.state.failure.is_empty():_failure();return
	sound.play("deliver")
	var answer:=_tr("谢谢。信我收好了。","Thank you. I’ve put it somewhere safe.")
	if action=="delegate":answer=_tr("我收下了，会按约定时间带到观景台。到达后，回执才算交到 Mira 手里。","I’ve got it. I’ll be at the lookout on time. The receipt will show delivery to Mira when I get there.")
	elif id=="case01":answer=_tr("是 Ruth 的字。她连写我的名字，都像在提醒我别忘带钥匙。谢谢你。回邮局时，替我在柜台的处理单上记一笔吧，免得这封信还挂在未投递的账上。", "That's Ruth's handwriting. Even my name sounds like she's reminding me to take my keys. Thank you. When you're back at the post office, put this down on the counter's resolution slip, will you? I'd hate it to stay on the undelivered list.")
	elif id=="case02":answer=_tr("你找了我一圈吧。谢谢你当面交来。有的话，晚一点收到就会不一样。","You must have looked all over for me. Thank you for bringing it yourself. Some things read differently if they come too late.")
	elif id=="case04":answer=_tr("六年前……先让我拿着吧。我想自己决定什么时候打开。","Six years ago… Let me hold on to it for a bit. I’d like to decide for myself when to open it.")
	_dialogue(person,answer)

func _archive_box() -> void:
	var error:String=core.discover_archive_box()
	if error.is_empty():_save();_counter();_say("旧档箱里是一封 2020 年的信。信封写着 June，背面有手写标记。")
	else:_say(error)

func _ledger() -> void:
	if not core.state.cases.case04.available:_say("先处理今天的地址调查，再整理旧档清理箱。");return
	var actions:Array=[["看旧件处置行",func():_observe("case04_manual_hold")],["翻到账簿夹袋",func():_observe("ledger_hv_repeat")],["查看值班人表",func():_observe("helena_rota")]]
	actions.append(["服务代码",func():_observe("procedure_codes")])
	actions.append(["回案记录",func():_observe("ledger_returns")])
	_sheet("Desk B · 旧账簿","纸页按年份放着。编号、经手人和去向分别占一栏；一处潦草的缩写不能替你完成判断。",actions)

func _registry() -> void:
	if not core.case_state("case01").physical.inspected_front:
		_say("先从桌上邮件箱取出第一封，读清信封，再登记它的去向。")
		return
	var root:=_overlay()
	var p:=Control.new()
	UI.place(p,root,Rect2(300,120,1000,686))
	_sprite(p,"letter_paper",Rect2(-32,-28,1064,742))
	UI.label(p,"当班登记簿",Rect2(44,23,850,54),32)
	UI.button(p,"×",Rect2(905,19,60,48),_close)
	var row:=101
	for id:String in core.CASE_IDS:
		var item:Dictionary=core.case_state(id)
		if not item.available:continue
		UI.label(p,"第 %s 件"%id.right(2),Rect2(45,row,125,44),23)
		if str(item.disposition).is_empty():
			UI.button(p,"写下去向与原因 ▶",Rect2(211,row,690,44),func():_register_case(id)).name="Register_"+id
		elif core.resolution_view(id).is_empty():
			UI.button(p,"%s · 填写处理单 ▶"%DISPOSITION.get(item.disposition,"已有去向"),Rect2(211,row,690,44),func():_resolution(id)).name="Resolution_"+id
		else:UI.button(p,"%s · 查看已盖单 ▶"%DISPOSITION.get(item.disposition,"已有去向"),Rect2(211,row,690,44),func():_read_resolution(id)).name="RecordedResolution_"+id
		row+=74
	var pending:Dictionary=core.state.world_flags.get("delegated_delivery",{})
	if not pending.is_empty() and not pending.get("arrived",false):
		var wait:int=maxi(0,int(pending.arrival_minute)-int(core.state.minute))
		UI.button(p,"等待受托交付回执（%d 分钟）"%wait,Rect2(48,497,870,54),func():
			var error:String=core.wait_for_handoff()
			if not error.is_empty():_close();_say(error)
			elif not core.state.failure.is_empty():_failure()
			else:_registry())
	UI.button(p,"签下今天的交班记录",Rect2(48,572,870,55),func():
		var error:String=core.end_shift()
		if error.is_empty():_ending()
		else:_close();_say(error))

func _register_case(id:String) -> void:
	var item:Dictionary=core.case_state(id)
	if item.is_empty() or not bool(item.get("available",false)):_say("这件邮件尚未出现。");return
	if not core.state.active_operation.is_empty():_say("先把正在操作的信件收好。");return
	if not core.resolution_view(id).is_empty():_read_resolution(id);return
	if not str(item.disposition).is_empty():_resolution(id);return
	if item.owner!="courier":
		_close()
		if str(core.state.location)=="post_office":_counter()
		_say("这件实物仍在邮局的邮件箱里。请先打开箱子，亲手取出信封；登记簿只记录已拿到的邮件。")
		return
	if str(core.state.location)!="post_office":_close();_say("处理未送件需带着实物回邮局登记。");return
	var root:=_overlay()
	var p:=Control.new()
	UI.place(p,root,Rect2(334,144,932,650))
	_sprite(p,"letter_paper",Rect2(-30,-26,992,702))
	UI.label(p,"第 %s 件 · 留下可追溯的记录"%id.right(2),Rect2(40,25,820,55),29)
	UI.button(p,"×",Rect2(844,22,54,43),_close)
	UI.label(p,"具体原因 / 给下一班的说明",Rect2(42,106,800,42),22)
	var note:=TextEdit.new()
	note.placeholder_text="写下你还没查清的事，或采用这一处置的依据。"
	UI.place(note,p,Rect2(42,159,842,142))
	var choices:Array=[]
	match id:
		"case01":choices=["hold_for_verification","return_to_sender","unresolved_with_note"]
		"case02":choices=["hold_for_verification","unresolved_with_note"]
		"case03":choices=["repair_and_reenter","hold_for_verification","unresolved_with_note"]
		"case04":choices=["hold_for_verification","archive_review"]
		"case05":choices=["file_officially","keep_at_desk","supervisor_next_shift"]
	var y:=335
	for action:String in choices:
		UI.button(p,str(DISPOSITION[action]),Rect2(43,y,840,60),func():
			var result:String=core.dispose(id,action,"community_center_cubby" if action=="repair_and_reenter" else "",note.text)
			if result.is_empty():
				if carried==id:carried=""
				_save()
				_counter();_resolution(id)
			else:note.placeholder_text=result;_say(result))
		y+=73

func _load_resolution_drafts() -> void:
	_resolution_drafts.clear()
	var saved:Dictionary=DraftStore.read(core.save_path+".drafts-v1.json")
	for id:String in saved:
		var item:Dictionary=core.case_state(id)
		if item.get("available",false) and str(item.get("disposition",""))==str(saved[id].disposition) and core.resolution_view(id).is_empty():_resolution_drafts[id]=saved[id]

func _save_resolution_drafts(capture_open:bool=true) -> bool:
	if capture_open and is_instance_valid(modal) and modal.has_method("export_draft"):
		var draft:Dictionary=modal.export_draft()
		var id:String=str(draft.get("case_id",""))
		if id in core.CASE_IDS and core.resolution_view(id).is_empty():_resolution_drafts[id]=draft
	var error:String=DraftStore.write(core.save_path+".drafts-v1.json",_resolution_drafts)
	if not error.is_empty():
		_show_save_problem(_tr("手记没存下来。先留在这里，稍后再试。","Couldn’t save your notes. You can stay here and try again."),error)
		return false
	return true

func _read_resolution(id:String) -> void:
	var record:Dictionary=core.resolution_view(id)
	if record.is_empty():return
	var claims:Dictionary=record.get("determination",{})
	var text:="玩家当时的判断（保留原记录）\n\n收件人：%s\n地点：%s\n邮件状态：%s\n\n实际去向：%s\n\n说明：%s"%[claims.get("recipient","未记录"),claims.get("location","未记录"),claims.get("status","未记录"),DISPOSITION.get(str(record.get("disposition","")),"已记录"),record.get("note","")]
	if bool(record.get("legacy_resolution",false)):text+="\n\n这是旧版本保留的记录，没有补造玩家盖章。"
	_sheet("第 %s 件 · 已登记处理单"%id.right(2),text,[["收好原记录",_close]])

func _resolution(id:String) -> void:
	var item:Dictionary=core.case_state(id)
	if str(item.get("disposition","")).is_empty():_say("先为实物完成交付或合法处置，再填写处理单。");return
	if not core.resolution_view(id).is_empty():_say("这封信的处理单已经盖章登记。");return
	_close()
	var slip:=ResolutionSlip.new()
	modal=slip
	UI.place(slip,self,Rect2(0,0,1600,900))
	var facts:Array=[]
	var visible:Dictionary=core.case_view(id)
	var names:Dictionary={"recipient":"收件人","address":"信封地址","return":"回邮地址","sender":"寄件人","date":"日期","service_mark":"邮务标记","counter_note":"柜台注记","status":"外件标记","back":"背面","archive_mark":"档案标记"}
	for side:String in ["front","back"]:
		for key:String in visible.get(side,{}):
			if key=="recovered_fields":
				for field:String in visible[side][key]:facts.append({"label":"外标签修复记录","text":str(visible[side][key][field]),"source":"亲手查看的标签"})
			else:facts.append({"label":names.get(key,key),"text":str(visible[side][key]),"source":"信封正面" if side=="front" else "信封背面"})
	var relevant:Array=core.case_data(id).get("clues",[])
	var dossier:Dictionary=core.dossier_view("zh")
	for fact:Dictionary in dossier.observations:
		if fact.id in relevant:facts.append({"label":"现场记录","text":str(fact.text),"source":str(fact.source)})
	var action:String=item.disposition
	var payload:Dictionary={"case_id":id,"case_label":"邮件 "+id.right(2),"locale":"zh","known_facts":facts,"determination_fields":[{"id":"recipient","label":"我判断的收件人","required":true},{"id":"location","label":"我判断的地点","required":true},{"id":"status","label":"我判断的邮件状态","required":true}],"dispositions":[{"id":action,"label":DISPOSITION.get(action,"实际处置："+action)}],"default_disposition":action,"draft":_resolution_drafts.get(id,{})}
	var error:String=slip.configure(payload)
	if not error.is_empty():_close();_say(error);return
	slip.cue.connect(sound.play)
	slip.closed.connect(func(draft:Dictionary):
		_resolution_drafts[id]=draft.duplicate(true)
		if _save_resolution_drafts():_close()
		else:slip.show_error("草稿未保存，先保留纸面。请核对字数或重试。"))
	slip.submitted.connect(func(submission:Dictionary):
		var record:Dictionary=submission.duplicate(true)
		record.erase("case_id")
		var result:String=core.record_resolution(id,record)
		if not result.is_empty():slip.show_error(result);return
		_resolution_drafts.erase(id)
		_save_resolution_drafts(false)
		_close();_counter()
		_say("首封处理单已经归档。邮件箱里的另两封现在可以取走。" if id=="case01" else "判断和实物去向已分别保留在盖章处理单上。"))

func _nearest_landmark()->String:
	if view=="observatory":return "lookout"
	if view in SHOP_INTERIORS:return view
	if not is_instance_valid(_street_road):return str(core.state.location)
	var family:String=_street_road.family
	var destinations:Array={"postal":["post_office","chess_stall","bookstore"],"coastal":["tarot_shop","record_store","statue"],"community":["community_center","grocery","market","food_truck"],"residential":["residential","lookout","bus_stop"]}.get(family,[])
	var nearest:="";var distance:=INF
	for id:String in destinations:
		var x:float=_street_road.world.size.x*.376 if id=="post_office" else (12100.0 if id=="food_truck" else float(preload("res://scripts/rebuild/street_arrival.gd").SOURCE_X[id])*1.5-180.0)
		var d:=absf(walker.foot.x-x)
		if d<distance:distance=d;nearest=id
	return nearest

# The map itself may be folded while the slot is being checked. Keep the
# acknowledgement on the host, never reopen a map the player has left.
func file_map_choice(mail:Control,expected:String,index:int,place:String)->void:
	var sheet:Control=mail.page
	sheet.set_meta("filing_mail",true)
	busy=true
	var saved:bool=await campaign.journey.file_unsigned(get_tree(),expected,index,place)
	busy=false
	var fold:=false
	if is_instance_valid(sheet):
		fold=sheet.get_meta("fold_after_filing",false)
		sheet.remove_meta("filing_mail")
		sheet.remove_meta("fold_after_filing")
	if not saved:
		_window_close_deferred=false
		if is_instance_valid(mail):mail.switching=false
		_show_save_problem(campaign.localized_error(campaign.journey.last_error))
		return
	_clear_save_problem()
	if _window_close_deferred:
		# A second save on quit can fail. Keep the new selection usable.
		await _close_window_after_save()
		if _window_close_pending:return
	if fold and is_instance_valid(sheet) and modal==sheet:
		campaign.mount()
		_dismiss_modal(true)
	elif is_instance_valid(mail) and mail.is_inside_tree() and modal==mail.page and _modal_dismissing_id==0:
		sound.play("paper")
		mail._refresh.call_deferred(index)
	else:
		campaign.mount()

func _map(return_to_paper:Callable=Callable(),from_bag:=true,restore_source:String="",replacing:=false,spread:int=-1) -> void:
	if busy:return
	# A map opened from the journal also has a return callback. Only
	# pressing T from a note's own map should bring that sheet back.
	var from_note:=is_instance_valid(modal) and (modal.name=="CampaignTasks" or (modal.name=="MapInspection" and modal.has_meta("return_to_notes")))
	var root:=_overlay(not replacing)
	root.name="MapInspection"
	if return_to_paper.is_valid():
		if from_note:root.set_meta("return_to_notes",true)
		root.set_meta("on_dismiss",return_to_paper)
		root.set_meta("returns_to_bag",from_bag)
	var map:=PaperMap.new()
	map.name="TownMap"
	map.current_destination=_nearest_landmark()
	var held_id:String=campaign.journey.current_id() if campaign.active() else ""
	var facts:Array=campaign.carried_observations(held_id) if not held_id.is_empty() else []
	var investigating:bool=not held_id.is_empty() and campaign.has_mail_to_present(held_id)
	const Trail=preload("res://scripts/campaign/letter_trail.gd")
	var relay:=held_id=="solmere" and Trail.carrying_town_letter(campaign.journey)
	var map_letter:Control
	var bounds:=Rect2(175,80,1250,740)
	var field_notes:Array[String]=[]
	var excerpt:Dictionary={}
	if campaign.active():
		field_notes=campaign.map_letter_notes()
		if investigating:excerpt=campaign.current_excerpt()
		if not excerpt.is_empty():field_notes.push_front(campaign.excerpt_line(excerpt))
	var unsigned_mail:=held_id=="anonymous"
	var at_counter:bool=unsigned_mail and campaign.at("post_office")
	var planning:bool=at_counter and campaign.journey.token()=="anonymous:0"
	var can_spread:bool=unsigned_mail and investigating and campaign.journey.unsigned_remaining().size()>1
	var sorted_here:bool=can_spread and at_counter and campaign.journey.state.events.anonymous.choices.get("0",{}).has("first")
	var sorting:bool=planning or (can_spread and (spread==1 or (spread==-1 and sorted_here)))
	var mail=preload("res://scripts/campaign/map_mail.gd").new() if sorting else null
	if sorting:
		bounds=Rect2(458,80,1090,740)
		if not investigating:field_notes.clear()
		# The active envelope can supply a fallback note of its own. Keep the
		# register in file order, following testimony, and retire signed items.
		for slip:Array in mail.SLIPS:
			field_notes.erase(_tr(slip[0],slip[1]))
		for index:int in campaign.journey.unsigned_remaining():
			var entry:Array=mail.SLIPS[index-1]
			field_notes.append(_tr(entry[0],entry[1]))
	elif relay:
		bounds=Rect2(458,80,1090,740)
		map_letter=Trail.town_sheet(self,root)
	elif not facts.is_empty():
		bounds=Rect2(458,80,1090,740)
		map_letter=_place_map_letter(root,held_id,facts)
	elif investigating:
		bounds=Rect2(458,80,1090,740)
		map_letter=campaign.place_carried_exterior(root,held_id,Rect2(72,308,325,184))
	if not field_notes.is_empty():bounds.position.y=39
	UI.place(map,root,bounds)
	if investigating:
		if can_spread:
			var toggle:=UI.tool_action(root,_tr("看这封","View letter") if sorting else _tr("摊开信","Spread mail"),Rect2(147,704,184,62),
				_map.bind(return_to_paper,from_bag,"",true,0 if sorting else 1))
			toggle.name="MapSpread"
		elif campaign.can_excerpt():
			var book:=UI.tool_action(root,campaign.book_caption(),Rect2(147,704,184,62),func():
				var source:=root.get_node_or_null("MapSourcePaper/MapLetterLead") as Label
				var before:=source.text if source!=null else ""
				var resume:=func():
					_map(return_to_paper,from_bag,before if campaign.current_excerpt()==excerpt else "")
				preload("res://scripts/campaign/grandma_notebook.gd").show_book(self,resume,true))
			book.name="BookFromMap"
	var close:=UI.tool_close(root,Vector2(1484,30),_dismiss_modal.bind(true))
	close.name="ClosePaperMap"
	close.accessibility_name=_tr("收起地图","Fold the map")
	var art:=PaperMap.map_texture()
	var scale_factor:=minf(map.size.x/art.get_width(),map.size.y/art.get_height())
	var origin:=(map.size-art.get_size()*scale_factor)*0.5
	var entries:=PaperMap.hotspot_entries()
	for entry in entries:
		var destination:String=entry[0]
		var area:Rect2=entry[1]
		var button:=UI.button(map,"",Rect2(origin+area.position*scale_factor,area.size*scale_factor),func():
			if sorting and not mail.before_travel(destination):return
			_visit_map_destination(destination))
		button.name="Map_"+destination
		var names:Array=PaperMap.DESTINATION_NAMES[destination]
		button.accessibility_name=_tr(names[0],names[1])
		for state:String in ["normal","hover","pressed","focus"]:button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	map.install_pet_regions()
	if sorting:
		root.add_child(mail)
		mail.configure(self,map,root,_map.bind(return_to_paper,from_bag,"",true,1))
	if (investigating or relay) and map_letter!=null:
		Trail.new().install(map,map_letter)
	if not field_notes.is_empty():
		var paper:=UI.stationery(root,Rect2(46,782,1508,108))
		paper.name="MapSourcePaper"
		paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var note_bounds:=Rect2(24,5,1460,98)
		if field_notes.size()>1:note_bounds.size.x=1211
		var thought:=UI.label(paper,"",note_bounds,27,UI.INK)
		thought.add_theme_font_override("font",UI.ACTION_FONT)
		thought.add_theme_constant_override("line_spacing",-2)
		# A lone long quotation gets the full width first. Reserve the
		# turn tab only when it actually needs a second leaf.
		if field_notes.size()==1:
			thought.text=field_notes[0]
			if thought.get_line_count()>2:thought.size.x=1211
		if field_notes.size()>1 or thought.get_line_count()>2:
			field_notes=PaperMap.source_pages(field_notes,thought)
		thought.name="MapLetterLead"
		thought.mouse_filter=Control.MOUSE_FILTER_IGNORE
		thought.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		thought.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		thought.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		if field_notes.size()==1:
			PaperMap.layout_source(thought,field_notes[0],false)
			# Keep a short observation on a centred slip. A full quotation or
			# a stack of witness notes retains the original measure and pager.
			if thought.get_line_count()==1:
				var measure:=UI.ACTION_FONT.get_string_size(thought.text,HORIZONTAL_ALIGNMENT_LEFT,-1,thought.get_theme_font_size("font_size"))
				var width:=clampf(ceilf(measure.x)+128.0,516.0,1508.0)
				if width<1508:
					thought.size.x=width-48
					if thought.get_line_count()==1:
						paper.size=Vector2(width,94)
						paper.position=Vector2(floorf(800-width*.5),789)
						paper.get_node("PaperStock").size=paper.size
						thought.size.y=84
					else:
						PaperMap.layout_source(thought,field_notes[0],false)
		else:
			var turn:=UI.tool_action(paper,"",Rect2(1260,24,222,60),map.turn_source.bind(1))
			turn.name="TurnMapTestimony"
			turn.tooltip_text=_tr("翻看线索（Page Up / Page Down）","Browse clues (Page Up / Page Down)")
			map.bind_sources(field_notes,thought,turn,_tr("记录","Notes") if sorting else _tr("线索","Clues"))
			var prior:=field_notes.find(restore_source)
			if prior>0:map.turn_source(prior)
	if not replacing:
		sound.play("map")
		preload("res://scripts/ui/paper_presentation.gd").enter(map)
	# A quick selection joins this same courier job on arrival.
	Walker.prepare_street(get_tree())

func _place_map_letter(root:Control,id:String,facts:Array)->Control:
	var hand:=preload("res://scripts/rebuild/character_handwriting.gd").font_for("Anne",preferences.values.language=="en")
	var slip:=Control.new()
	slip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(slip,root,Rect2(45,428,388,160))
	slip.name="MapObservationSlip"
	var ink:=UI.label(slip,"",Rect2(29,23,330,38),28,UI.INK)
	ink.name="MapObservedMarks"
	ink.add_theme_font_override("font",hand)
	ink.text="\n".join(facts)
	ink.size.y=ink.get_minimum_size().y
	slip.size.y=ink.size.y+50
	var paper:=UI.paper_leaf(slip,Rect2(Vector2.ZERO,slip.size))
	slip.move_child(paper,0)
	# Keep the ink and the sealed piece together on the margin of the map.
	slip.position.y=minf(clampf(475-slip.size.y*.35,298,440),684-slip.size.y)
	var letter:Control=campaign.place_carried_exterior(root,id,Rect2(72,slip.position.y-178,325,184))
	letter.pivot_offset=letter.size*.5
	letter.rotation=-.055
	return letter

func _mark_map_departure(destination:String)->void:
	if not is_instance_valid(modal) or modal.name!=&"MapInspection":return
	var chart:=modal.get_node_or_null("TownMap") as PaperMap
	if chart!=null:chart.mark_departure(destination)

func _carry_to_door(destination:String)->void:
	# A drag brings the sheet into an open room. A map tap still visits the street.
	# No hint, automatic conversation or delivery, even on the intended doorstep.
	if busy:return
	if destination=="post_office" and view!="post_office_room":
		_mark_map_departure(destination)
		sound.play("paper")
		_change_scene(_post_office_room.bind(0,false,true),false,"","",true)
	elif destination in SHOP_INTERIORS and destination!=view and campaign.can_enter_shop(destination) and campaign.keeper_location(destination)=="inside":
		_mark_map_departure(destination)
		sound.play("paper")
		_queue_interior(destination)
		_change_scene(_shop_room.bind(destination),false,"",destination,true)
	else:_visit_map_destination(destination)

func _visit_map_destination(destination:String)->void:
	if busy:return
	if campaign.active():
		# Reading the map at a landmark should not respawn Anne or restart its mix.
		if view=="world" and campaign.at(destination):
			# Choosing the place is a visit, even when Anne is already there.
			if is_instance_valid(modal) and modal.has_meta("on_dismiss"):modal.remove_meta("on_dismiss")
			sound.play("paper")
			_dismiss_modal(false)
			return
	_mark_map_departure(destination)
	sound.play("paper")
	var location:=destination
	match destination:
		"post_office","bookstore":location="post_office"
		"community_center","grocery","market","food_truck":location="community_center"
		"residential","lookout","bus_stop","chess_stall":pass
		_:location="tarot_shop"
	# A map visit still lands outdoors. Decode while the street is being
	# prepared. Do not enter, run a conversation or mark the shop visited.
	if destination in ["tarot_shop","bookstore"] and campaign.active() and campaign.can_enter_shop(destination):
		_queue_interior(destination)
	# Stops along one panorama share the same people, sky and soundscape.
	# Keep the map's input guard and checkpoint, but don't tear down the road.
	if campaign.active() and view=="world" and is_instance_valid(_street_road) and _street_road.family==_street_family(location):
		_change_scene(_move_along_street.bind(location,destination),false,"","",true,true)
		return
	# Preserve the current leisurely map semantics: no hidden time charge.
	_change_scene(_enter_district.bind(location,destination),false,_street_family(location),"",true)

func _enter_district(location:String,destination:String)->void:
	core.state.location=location
	# On first arrival the street and its positional mixer are both cold.
	# Present them in separate frames under the existing travelling sheet.
	await _world(destination,not _seen_roads.has(_street_family(location)))

func _move_along_street(location:String,destination:String)->void:
	if destination!="food_truck":_return_apron()
	const Arrival = preload("res://scripts/rebuild/street_arrival.gd")
	core.state.location=location
	campaign.sync_time()
	Arrival.place(_street_road,destination)
	# The bag may have selected a different letter while the map was open.
	campaign.mount()
	var reach:=_shop_entry_range(destination) if destination in SHOP_INTERIORS and _shop_fronts.has(destination) else Vector2(-INF,INF)
	Arrival.make_room(_street_road,reach)
	_street_road.camera_director.frame_foot(walker.foot.x,_street_road.world.size.x,true)
	_street_road.world.position.x=-_street_road.camera_director.scroll
	sound.set_location(location,int(core.state.minute),false)

# Use the same bounded panoramas, masks, poses and street ambience on
# both visits. At the door only Anne and Mossner have entered the story.
func _prepare_street_arrival(arrival_family:String,doorstep:=false)->void:
	_street_loading=_street_scene_script==null and ResourceLoader.load_threaded_request(STREET_SCENE_SCRIPT,"Script")==OK
	if arrival_family=="postal":
		preload("res://scripts/rebuild/authored_quickbar.gd").queue_entry_sign()
		preload("res://scripts/ui/field_soundscape.gd").prepare_postal(get_tree())
	_prepare_atmosphere()
	var cast_jobs:Dictionary={}
	if not doorstep:
		cast_jobs=AuthoredCast.queue_street_cast(arrival_family,campaign.street_guest(arrival_family))
	await preload("res://scripts/rebuild/street_texture_cache.gd").prepare_arrival(get_tree(),arrival_family)
	if not is_inside_tree():return
	await AuthoredCast.finish_street_cast(get_tree(),cast_jobs)
	if _street_loading:
		while ResourceLoader.load_threaded_get_status(STREET_SCENE_SCRIPT)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
			if not is_inside_tree() or not _street_loading:return
		_street_scene_script=ResourceLoader.load_threaded_get(STREET_SCENE_SCRIPT) as Script
		_street_loading=false

func _change_scene(build:Callable, overnight:=false, arrival_family:="", interior:="", save_arrival:=false, same_street:=false)->void:
	if busy or not build.is_valid():return
	var from_street:=view in ["world","post_office_gate"]
	var leaving_shop:bool=view in SHOP_INTERIORS or (is_instance_valid(modal) and modal.name==&"FoodTruckKitchen")
	busy=true
	if is_instance_valid(walker):walker.cancel();walker.manual_enabled=false
	var fade:=_make_scene_passage(false)
	fade.blackout=overnight
	fade.bedtime=overnight and view=="postal_loft"
	# Prepare the originals while the outgoing room is still drawn. The
	# loose prints are only requested for the evenings already accessible.
	var images:Array[String]=[]
	if build==_title:
		prepare_title_return()
	elif overnight and view=="postal_loft" and campaign.active():
		var tomorrow:=int(campaign.journey.state.day)+1
		if campaign.journey.can_sleep() and not campaign.journey.chapter_available(tomorrow):
			images=preload("res://scripts/campaign/daily_mail_desk.gd").morning_art(tomorrow)
			await campaign.take_morning(images)
			if not is_inside_tree():return
	elif build==Callable(campaign,"_render_loft"):
		images=preload("res://scripts/campaign/postal_loft.gd").passage_images(campaign.journey)
		await campaign.take_papers(images)
		if not is_inside_tree():return
	for path in images:
		if not path.is_empty() and not ResourceLoader.has_cached(path) and ResourceLoader.load_threaded_request(path,"Texture2D")==OK:
			_passage_images.append(path)
			if overnight and path!=images.back():
				# An input can precede this frame's process signal.
				if DisplayServer.get_name()=="headless":await get_tree().process_frame
				else:await RenderingServer.frame_post_draw
				if not is_inside_tree():return
	var prepared:Array[Resource]=[]
	while not _passage_images.is_empty():
		var path:String=_passage_images[0]
		while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
			if not is_inside_tree() or _passage_images.is_empty():return
		var loaded:=ResourceLoader.load_threaded_get(path)
		_passage_images.pop_front()
		if loaded!=null:prepared.append(loaded)
	if not prepared.is_empty():fade.set_meta("passage_art",prepared)
	if not interior.is_empty() and interior!=_interior_id:
		const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
		var path:=SHOP_ART+interior+".webp"
		while Bitmap.queued(path) and not Bitmap.ready_to_upload(path):
			await get_tree().process_frame
			if not is_inside_tree():return
		_interior_for(interior)
		# E can arrive before process_frame with all three images decoded by
		# the map. Finish this draw before the counter prints join the wall.
		if interior=="tarot_shop" and DisplayServer.get_name()!="headless" and Bitmap.queued(TAROT_COUNTER_ART[0]):
			await RenderingServer.frame_post_draw
			if not is_inside_tree():return
		await get_tree().process_frame
		if not is_inside_tree():return
	if interior=="tarot_shop":
		const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
		for art in TAROT_COUNTER_ART:
			# A direct map drop can beat the walk. Keep rendering while the
			# worker finishes. Only the main thread uploads to the shared cache.
			while Bitmap.preparing(art):
				await get_tree().process_frame
				if not is_inside_tree():return
			if not Bitmap.queued(art):continue
			var pixels:=Bitmap.take_image(art)
			if pixels!=null and not Bitmap.textures.has(art):
				Bitmap.textures[art]=ImageTexture.create_from_image(pixels)
	if not arrival_family.is_empty():
		await _prepare_street_arrival(arrival_family)
	elif build==_resume and campaign.active() and campaign.journey.state.get("intro_seen",false) and campaign._awaiting_invitation():
		# A fresh process can also continue directly at the unopened door.
		await _prepare_street_arrival("postal",true)
	if not is_inside_tree():return
	var preparing_resume:=_warming_arrival and build==_resume
	# Both the completed walk and Skip already delivered a solid black frame.
	# Raise the title under it directly, without a snapshot or a page turn.
	var from_credits:bool=view=="ending_still" and stage.get_meta("closing_finished",false)
	if from_credits:
		fade.blackout=true
		fade.coverage=1.0
	else:
		await fade.cover(preparing_resume)
		while preparing_resume and _warming_arrival and is_inside_tree():
			await get_tree().process_frame
	if not is_inside_tree():
		busy=false
		return
	_close()
	# Synchronous rooms return immediately. Keep the passage in charge of
	# input and saving until the counter is ready, also on daytime returns.
	await build.call()
	if not is_inside_tree():return
	fade.move_to_front()
	var arrival_save=null
	if save_arrival:
		# Let the street or room draw before the verified disk write. The passage
		# keeps input and window-close requests guarded until that write ends.
		await get_tree().process_frame
		if not is_inside_tree():return
		if campaign.active() and (view in ["world","postal_loft"] or view in SHOP_INTERIORS or (from_street and view=="post_office_room")):
			arrival_save=campaign.journey.begin_arrival(campaign._location_snapshot())
		if arrival_save==null:_save()
		else:_refresh_time_of_day()
	if not overnight and (leaving_shop or view in SHOP_INTERIORS or (from_street and view=="post_office_room")):
		await _reveal_doorway(fade,not leaving_shop)
	else:
		# The office exit and the travel map already played their own
		# contact. A street crossfade has no second sheet of paper.
		# A short move within the same street keeps its soundscape. Don't
		# play another entrance or hold a long dissolve over the same view.
		if (same_street or not arrival_family.is_empty()) and view=="world":fade.sound=null
		var duration:=.72 if from_credits else (.18 if same_street else -1.0)
		await fade.uncover(false,0.0,duration)
	# Reveal the street or counter while its snapshot is verified. Do not let
	# another input or a close request overtake an unfinished write.
	if arrival_save!=null:
		var saved:bool=await campaign.journey.finish_arrival(get_tree(),arrival_save)
		if not is_inside_tree():return
		if saved:_clear_save_problem()
		else:_show_save_problem(campaign.localized_error(campaign.journey.last_error))
	if is_instance_valid(fade):remove_child(fade);fade.queue_free()
	busy=false
	if is_instance_valid(walker):walker.manual_enabled=view=="world"
	if view=="title":_focus_title_default()
	set_meta("completed_scene_changes",int(get_meta("completed_scene_changes",0))+1)
	if _window_close_deferred:_close_window_after_save.call_deferred()

func _reveal_doorway(fade:Control,entering:bool)->void:
	# The painted doorway leads straight to the counter. No page or tool cue.
	fade.sound=null
	sound.play("postal_door" if entering and view=="post_office_room" else ("door" if entering else "door_close"))
	await fade.uncover(false,0.0,.24 if entering else .18)

func _make_scene_passage(show_loading:bool,guard_input:bool=true)->Control:
	var fade:=preload("res://scripts/ui/scene_passage.gd").new()
	fade.sound=sound
	fade.guard_input=guard_input
	fade.locale=preferences.values.language
	fade.set_loading_enabled(show_loading)
	UI.place(fade,self,Rect2(0,0,1600,900))
	return fade
func _walk_cost(origin:String,destination:String) -> int:
	return 30 if "lookout" in [origin,destination] or (origin=="tarot_shop" and destination=="post_office") or (destination=="tarot_shop" and origin=="post_office") else 15

func _shuttle_cost(minute:int) -> int:
	var next:int=int(ceil(float(minute)/30.0))*30
	return next-minute+15 if next>=540 and next<=1020 else -1

func _depart(id:String,minutes:int,_map:Control=null) -> void:
	if busy or not id in LOCATIONS or id==core.state.location:return
	busy=true
	_close()
	# The paper is put away before the world starts moving. The route is a
	# destination choice, not a transport-planning confirmation panel.
	if view=="world" and is_instance_valid(walker) and minutes<=15:
		walker.manual_enabled=false
		walker.walk_to(walker.foot+Vector2(82 if LOCATIONS.find(id)>LOCATIONS.find(str(core.state.location)) else -82,0))
		await get_tree().create_timer(0.28).timeout
	var show_loading:=minutes > 15
	var fade:=_make_scene_passage(show_loading)
	await fade.cover(show_loading)
	fade.set_progress(0.42)
	await preload("res://scripts/rebuild/street_texture_cache.gd").prepare_arrival(get_tree(),_street_family(id))
	var error:String=core.travel(id,minutes)
	if error.is_empty():
		_save()
		if not core.state.failure.is_empty():_failure()
		else:_world(id)
	# Newly created stage stays under this overlay during the arrival fade.
	move_child(fade,get_child_count()-1)
	await fade.uncover(show_loading)
	fade.queue_free();busy=false
	if is_instance_valid(walker):walker.manual_enabled=view=="world"
	if not error.is_empty():_say(error)
	if _window_close_deferred:_close_window_after_save.call_deferred()

func _settings_page(return_to_pause:bool=true) -> void:
	if busy:return
	var return_pause:=view!="title" and return_to_pause
	_close()
	_hide_courier_for_closeup()
	var settings:=SettingsPage.new();modal=settings
	UI.place(settings,self,Rect2(0,0,1600,900));settings.configure(preferences,view!="title")
	settings.set_meta("return_to_pause",return_pause)
	settings.return_title_requested.connect(_save_to_title)
	settings.cue.connect(sound.play)
	settings.water_audio.connect(sound.play_water_touch)
	settings.preview_audio.connect(func(channel:String):
		if channel=="master":_refresh_audio_output()
		var player:=settings.get_node_or_null("Listen") as AudioStreamPlayer
		if player==null:
			player=AudioStreamPlayer.new()
			player.name="Listen"
			settings.add_child(player)
		player.stop()
		player.bus={"master":"Master","music":sound.MUSIC_BUS,"sfx":sound.SFX_BUS,"ambience":sound.AMBIENT_BUS}.get(channel,"Master")
		player.stream=sound.music.stream if channel=="music" else (sound.ambience.stream if channel=="ambience" else sound._stream("paper_1.wav"))
		if player.stream==null:return
		if AudioServer.is_bus_mute(0) or AudioServer.is_bus_mute(AudioServer.get_bus_index(player.bus)):return
		player.volume_db=-7
		var start:=minf(Sound.COVER_SURF_START,player.stream.get_length()*.9) if channel=="ambience" else 0.0
		player.play(start)
		var fade:Tween=settings.get_meta("listen_fade") if settings.has_meta("listen_fade") else null
		if fade!=null and fade.is_valid():fade.kill()
		fade=settings.create_tween()
		settings.set_meta("listen_fade",fade)
		fade.tween_interval(1.2)
		fade.tween_property(player,"volume_db",-55.0,.35)
		fade.tween_callback(player.stop))
	sound.settings_music(true)
	sound.play("paper")
	if return_pause:
		settings.closing.connect(func():
			var pause_underlay:=_mount_paper_overlay()
			move_child(pause_underlay,settings.get_index())
			settings.set_meta("pause_underlay",pause_underlay)
			_build_pause_sheet(pause_underlay,false))
		settings.tree_exiting.connect(func():
			var abandoned:Control=settings.get_meta("pause_underlay") if settings.has_meta("pause_underlay") else null
			if is_instance_valid(abandoned):abandoned.queue_free())
	settings.closed.connect(func():
		var pause_underlay:Control=settings.get_meta("pause_underlay") if settings.has_meta("pause_underlay") else null
		if is_instance_valid(pause_underlay):settings.remove_meta("pause_underlay")
		_close()
		if is_instance_valid(pause_underlay):
			modal=pause_underlay
			_hide_courier_for_closeup()
			modal.get_node("PaperSheet/SheetAction_1").grab_focus.call_deferred()
		elif return_pause:_pause(true))
	_update_preference_save_notice()

func _save_to_title() -> void:
	# Returning to the title honors the same progress/draft safeguards as Quit.
	if _prepare_quit():await _change_scene(_title)

func _request_quit()->void:
	if view!="title" or busy or _window_close_pending or is_instance_valid(modal):return
	var root:=_overlay(true,.14)
	root.set_script(preload("res://scripts/ui/quit_confirmation.gd"))
	root.set_meta("quit_confirmation",true)
	root.cancel_requested.connect(_cancel_quit)
	var paper:=preload("res://scripts/ui/paper_sheet.gd").new();root.add_child(paper)
	paper.configure(_tr("退出游戏？","Quit game?"),"",
		[[_tr("继续游戏","Keep playing"),_cancel_quit],[_tr("退出游戏","Quit game"),_close_window_after_save]],_cancel_quit,true,true)
	_wire_cover_paper(paper)
	sound.play("paper")

func _cancel_quit()->void:
	_close(true)
	var button:=stage.get_node_or_null("QuitGame") as Button
	if button!=null:
		get_node("ModalFocus").remember_opener(button)
		_focus_title_default.call_deferred("QuitGame")

func _pause(return_from_settings:bool=false) -> void:
	if busy:return
	var paper:=_build_pause_sheet(_overlay(),not return_from_settings)
	if return_from_settings:
		# The previous pause sheet was replaced. Restore its logical opener after
		# the new sheet's default focus callback, including a changed UI language.
		paper.get_node("SheetAction_1").grab_focus.call_deferred()

func _build_pause_sheet(root:Control,focus_on_open:bool)->Control:
	var paper:=preload("res://scripts/ui/paper_sheet.gd").new()
	root.add_child(paper)
	paper.configure(_tr("歇一会儿","Pause"),"",[
		[_tr("继续游戏","Resume"),_dismiss_modal],
		[_tr("设置","Settings"),_settings_page],
		[_tr("保存并回封面","Save & return to title"),_save_to_title]
	],_dismiss_modal.bind(true),focus_on_open)
	return paper

func _ending() -> void:
	_counter()
	view="ending"
	var lines:="今天，五件邮件都有了可以追溯的去向。\n\n"
	for id:String in core.CASE_IDS:lines+="%s   %s\n"%[id.right(2),DISPOSITION.get(core.case_state(id).disposition,"已记录")]
	lines+="\n有些话到了收件人手里，有些仍等着被查清。你没有替他们把生活写完。\n\nDesk B 的旧账簿里，还有别的名字。"
	_sheet("这一班，先到这里",lines,[["翻看今日档案",_book],["回到封面",_title]])

func _failure() -> void:
	_counter()
	view="failure"
	_sheet("请先停下这班工作",str(core.state.failure.get("message","记录需要复核。")),[["从事件前的检查点继续",func():var error:String=core.resume_checkpoint();if error.is_empty():_world()],["回到封面",_title]])













# The authored food-truck encounter is a complete, re-enterable conversation.
# It does not award invented case evidence or overwrite campaign progress.
func _chef_conversation(index:int,offer_cooking:bool=true,via_cue:=false)->void:
	if index==0 and offer_cooking:
		if _truck_visit_due() and view=="world" and _shop_fronts.has("food_truck"):
			if is_instance_valid(modal) and modal.name=="ResidentDialogueCue":_close()
			_approach_shop_door("food_truck")
			return
		if campaign.active() and (not campaign.resident_present("chef") or campaign.has_mail_to_present()):
			if campaign.intercept_actor("chef",via_cue):return
	if index==0 and not via_cue:
		offer_dialogue_cue("咸鱼",Vector2(1104,304),_chef_conversation.bind(index,offer_cooking,true),"Xianyu")
		return
	if index==0 and offer_cooking:
		_food_truck_offer()
		return
	if index>=6:
		if is_instance_valid(modal) and modal is SceneDialogue:modal.finish()
		return
	if is_instance_valid(modal) and modal is SceneDialogue and modal.has_meta("chef_page"):
		modal.configure_managed_chef(index)
		return
	_close()
	_hide_courier_for_closeup(true)
	var dialogue:=SceneDialogue.new();dialogue.light_source=walker;modal=dialogue
	_track_conversation_actors(dialogue, "chef")
	index=campaign.track_exchange(dialogue,"chef_chat","chef_page",6)
	dialogue.set_meta("chef_page",index)
	dialogue.refresh_language=func():dialogue.configure_managed_chef(int(dialogue.get_meta("chef_page",index)))
	UI.place(dialogue,self,Rect2(0,0,1600,900))
	dialogue.locale=preferences.values.language
	dialogue.cue.connect(sound.dialogue_feedback)
	sound.play("paper")
	dialogue.set_text_rate(preferences.text_rate())
	dialogue.closed.connect(_close)
	dialogue.configure_managed_chef(index)

# Optional authored chats work in the exploration demo. Delivery reactions remain
# chapter data until a real postal event can request them.
func _supplied_conversation(actor_id:String,via_cue:=false)->bool:
	if campaign.in_town_visit():return false
	if campaign.intercept_actor(actor_id,via_cue):return true
	var lines:Array=preload("res://scripts/rebuild/supplied_dialogue.gd").ambient_lines(actor_id,preferences.values.language)
	if lines.is_empty():return false
	if not via_cue:
		var supplied=preload("res://scripts/rebuild/supplied_dialogue.gd")
		var zh:Array=lines if preferences.values.language=="zh" else supplied.ambient_lines(actor_id,"zh")
		var en:Array=lines if preferences.values.language=="en" else supplied.ambient_lines(actor_id,"en")
		offer_dialogue_cue(str(zh[0].speaker),Vector2(1104,304),_supplied_conversation.bind(actor_id,true),str(en[0].speaker),actor_id)
		return true
	_close()
	_hide_courier_for_closeup(true)
	var dialogue:=SceneDialogue.new()
	_track_conversation_actors(dialogue, actor_id)
	dialogue.authored_text_enabled=true
	dialogue.light_source=walker
	dialogue.locale=preferences.values.language
	dialogue.set_meta("supplied_actor",actor_id)
	var resume_page:int=campaign.track_exchange(dialogue,"ambient/"+actor_id,"supplied_page",lines.size(),lines)
	dialogue.set_meta("supplied_page",resume_page)
	dialogue.refresh_language=func():
		var previous:Dictionary=lines[int(dialogue.get_meta("supplied_page"))]
		var localized:Array=preload("res://scripts/rebuild/supplied_dialogue.gd").ambient_lines(actor_id,dialogue.locale)
		var part:int=dialogue.get_meta("supplied_part",previous.source_part)
		var index:=preload("res://scripts/rebuild/supplied_dialogue.gd").page_for_turn(localized,previous.source_turn,part)
		if index<0:return
		dialogue.set_meta("supplied_part",part)
		lines.assign(localized)
		dialogue.set_meta("supplied_page",index)
		dialogue.set_line_immediately(str(lines[index].speaker),str(lines[index].text))
	modal=dialogue
	UI.place(dialogue,self,Rect2(0,0,1600,900))
	var speaker: String = campaign.ACTORS.get(actor_id, "")
	var bindings: Dictionary = preload("res://scripts/campaign/campaign_art.gd").get_binding("portraits", {})
	var portrait: String = bindings.get(speaker, SuppliedCast.portrait_key(speaker))
	dialogue.speaker_portraits = bindings.duplicate()
	for name: String in bindings:
		dialogue.speaker_portraits[campaign.EN_SPEAKERS.get(name, name)] = bindings[name]
	dialogue.configure(str(lines[resume_page].speaker),str(lines[resume_page].text),[],"courier_source.jpg",portrait)
	# A chibi is not substituted for a missing full portrait.
	dialogue.set_text_rate(preferences.text_rate())
	dialogue.cue.connect(sound.dialogue_feedback)
	dialogue.closed.connect(_close)
	dialogue.advanced.connect(func():
		var page:=int(dialogue.get_meta("supplied_page"))+1
		dialogue.set_meta("supplied_page",page)
		if page>=lines.size():dialogue.finish()
		else:
			dialogue.set_meta("supplied_part",lines[page].source_part)
			dialogue.set_line(str(lines[page].speaker),str(lines[page].text)))
	sound.play("paper")
	return true


# Optional cooking never consumes a letter, advances the day or bypasses a story task.
# Use the same appointment at the window, at the chef and on E. A cancelled
# conversation or purchase leaves the appointment intact, even after a reload.
func _truck_visit_due()->bool:
	if not campaign.active():return false
	var journey=campaign.journey
	if campaign.paused_delivery_at("food_truck"):return true
	if campaign.free_visit():return false
	if journey.step_place()=="food_truck":return true
	match journey.token("mayor"):
		"mayor:2","mayor:3":return true
		"mayor:1":return journey.work("mayor").get("asked","")=="cici" or campaign._visit_paused("mayor")
	return false

func _serve_truck_visit()->void:
	if busy or not _truck_visit_due() or not campaign.at("food_truck"):return
	var journey=campaign.journey
	if journey.step_place()!="food_truck":
		if campaign.paused_delivery_at("food_truck"):
			campaign.resume_visit("chef")
			return
		if journey.token("mayor")!="mayor:3":
			# Anne may walk here as soon as cici mentions the truck. Keep
			# the desk check in the story and never issue a bone early.
			var photo:bool=journey.token("mayor")=="mayor:2"
			var line:="我先回值班台核对照片，再来拿骨头。" if photo else "我和 cici 还没说完呢。"
			var english:="I’ll check the photo at the duty desk first, then come back for the bone." if photo else "I haven’t finished talking to cici yet."
			campaign._talk({"speaker":"咸鱼","ambient":true,"turns":[{"speaker":"Anne","zh":line,"en":english}]},Callable(),true)
			return
		if not journey.select("mayor"):
			_show_save_problem(campaign.localized_error(journey.last_error))
			return
		campaign.mount()
	campaign.open_current(false,true)

func _food_truck_offer()->void:
	if _truck_visit_due() and view=="world" and _shop_fronts.has("food_truck"):
		_approach_shop_door("food_truck")
		return
	if not campaign.paused_exchange("chef_chat").is_empty():
		_chef_conversation(0,false,true)
		return
	_close()
	_hide_courier_for_closeup(true)
	var dialogue:=SceneDialogue.new()
	_track_conversation_actors(dialogue, "chef")
	dialogue.authored_text_enabled=true
	dialogue.light_source=walker
	dialogue.locale=preferences.values.language
	dialogue.set_text_rate(preferences.text_rate())
	modal=dialogue
	UI.place(dialogue,self,Rect2(0,0,1600,900))
	dialogue.cue.connect(sound.dialogue_feedback)
	dialogue.closed.connect(_close)
	var favour = preload("res://scripts/campaign/chef_favour.gd")
	dialogue.refresh_language=func():favour.present(dialogue,int(dialogue.get_meta("favour_page",0)))
	dialogue.advanced.connect(func():favour.present(dialogue,int(dialogue.get_meta("favour_page",0))+1))
	dialogue.closed.connect(func():favour.clear(dialogue))
	dialogue.tree_exiting.connect(func():favour.clear(dialogue))
	var page:int=campaign.track_exchange(dialogue,"favour","favour_page",favour.LINES.size())
	if favour.has_served(core.save_path):
		dialogue.set_meta("truck_return",true)
		page=favour.LINES.size()-1
	favour.present(dialogue,page)
	dialogue.chosen.connect(func(id:String):
		if id == "cook": _after_shop_conversation(dialogue, _begin_shop_escort.bind("food_truck"))
		elif id == "chat": _after_shop_conversation(dialogue, _chef_conversation.bind(0, false, true))
		else: dialogue.finish())

func _request_truck_script()->void:
	# Walking over to the door or accepting the cook’s invitation gives
	# the loader a head start. Merely visiting the street does not.
	if _truck_script!=null or _truck_loading:return
	_truck_loading=ResourceLoader.load_threaded_request(TRUCK_IMPL,"Script")==OK
	if not _truck_loading:return
	while ResourceLoader.load_threaded_get_status(TRUCK_IMPL)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		if not is_inside_tree() or not _truck_loading:return
	# Resolve the tiny scene and adapter here while the worker's script
	# is still referenced. The PackedScene uses that exact cached script.
	var kitchen:=ResourceLoader.load_threaded_get(TRUCK_IMPL) as GDScript
	if kitchen!=null and kitchen.can_instantiate():
		_truck_script=load(TRUCK_SCRIPT) as GDScript
	_truck_loading=false

func _release_truck_door()->void:
	_truck_opening=false
	busy=false
	_refresh_shop_fronts()
	if _window_close_deferred:_close_window_after_save.call_deferred()

func _open_food_truck_kitchen(invited_after_service:=false)->void:
	if busy or view!="world" or not is_instance_valid(_street_road) or _street_road.family!="community":return
	# A visit to the kitchen must first pass through the scripted invitation.
	if not invited_after_service and (not (_shop_invited("food_truck") or campaign.free_visit()) or not campaign.can_enter_shop("food_truck")):return
	_close()
	busy=true
	_truck_opening=true
	_truck_entry_id+=1
	var entry_id:=_truck_entry_id
	_refresh_shop_fronts()
	# Start only on a valid entrance. Keep the street live for feedback and
	# cancellation while the scene and painted layers load in parallel.
	_request_truck_script()
	await preload("res://modules/restaurant/assets/truck_art.gd").prepare_entry(get_tree(),int(core.state.minute))
	if not is_inside_tree() or entry_id!=_truck_entry_id:return
	await preload("res://modules/restaurant/assets/sprite_library.gd").prepare_truck_stock(get_tree())
	while _truck_loading and entry_id==_truck_entry_id:
		await get_tree().process_frame
	if not is_inside_tree() or entry_id!=_truck_entry_id:return
	if _window_close_deferred or view!="world" or is_instance_valid(modal):
		_release_truck_door()
		return
	if _truck_script==null or not _truck_script.can_instantiate():
		_release_truck_door()
		_truck_script=null
		_sheet(_tr("餐车", "Food truck"),_tr("备菜间还没打开，等一下再试。", "The kitchen hasn’t opened. Try again in a moment."),[])
		return
	# Capture only when ready. Escape still cancels during the last draw.
	var fade:=_make_scene_passage(false,false)
	fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	await fade.cover(false)
	if not is_inside_tree() or entry_id!=_truck_entry_id:
		if is_instance_valid(fade):fade.queue_free()
		return
	if _window_close_deferred or view!="world" or is_instance_valid(modal):
		fade.queue_free()
		_release_truck_door()
		return
	# Keep the doorway in charge of input until the counter is visible.
	_truck_opening=false
	fade.guard_input=true
	fade.mouse_filter=Control.MOUSE_FILTER_STOP
	_hide_courier_for_closeup()
	# Consume a single invitation only after loading and the last cancellable frame.
	_return_apron()
	var kitchen_view:Control=_truck_script.new()
	kitchen_view.host=self
	modal=kitchen_view
	UI.place(kitchen_view,self,Rect2(0,0,1600,900))
	fade.move_to_front()
	await _reveal_doorway(fade,true)
	if not is_inside_tree():return
	if is_instance_valid(fade):remove_child(fade);fade.queue_free()
	_release_truck_door()
