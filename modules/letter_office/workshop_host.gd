extends Control
signal closed

var desk
var sky_print:Texture2D
var context:="personal_compose"
var book_data:Dictionary={}
var bookmarks:Dictionary={}
var save_parcel:Callable
var personal_mail:Callable
# Only the story host can issue a copy ticket. Other uses of the desk
# (commissions, the bookshop, the last letter and free visits) stay private.
var sharing_copy:Callable
var finish_letter:Callable
var show_proof:Callable
var loft_draft:=""
func checkpoint_for_quit()->bool:
	return desk.save_game() if is_instance_valid(desk) and desk.has_method("save_game") and context!="records" else true

var surface: SubViewportContainer
var room_view: SubViewport
var exit_button: Button


func open(kind: String, locale: String, day: int, round_complete := false, postmarks:Array=[], heard_visits:Array=[]) -> void:
	set_meta("owns_viewport_focus",true)
	var letters := kind in ["seated","bookshop","farewell"]
	context="personal_compose" if kind=="seated" else kind
	if not is_instance_valid(room_view):prepare_surface(letters)
	if letters:
		desk = preload("res://modules/letter_office/atelier/workbench.gd").new()
		desk.session=self
		desk.name="WritingWorkbench"
		desk.set_meta("workshop_locale",locale)
		desk.postmarks=postmarks.duplicate()
		desk.heard_visits=heard_visits.duplicate()
		desk.day = day
		desk.set_meta("round_complete",round_complete)
		room_view.add_child(desk)
		surface.modulate.a=0.0
		var normal:=surface.scale
		surface.pivot_offset=surface.size*.5
		surface.position=(normal-Vector2.ONE)*surface.pivot_offset
		surface.scale=normal*.955
		var entry:=create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		entry.tween_property(surface,"modulate:a",1.0,.2)
		entry.tween_property(surface,"scale",normal,.26)
		entry.chain().tween_callback(func():
			surface.pivot_offset=Vector2.ZERO
			surface.position=Vector2.ZERO
			fit_surface())
	else:
		desk = preload("res://scripts/town_sound/record_shop/postal_studio.gd").new()
		desk.locale = locale
		desk.day = day
		if is_instance_valid(get_parent()):
			desk.sound_feedback=get_parent().get("sound")
			if get_parent().has_method("_recording_directory"):desk.model.recording_directory=get_parent()._recording_directory()
			if get_parent().has_method("_photo_directory"):desk.photo_directory=get_parent()._photo_directory()
		desk.set_meta("round_complete",round_complete)
		room_view.add_child(desk)
	exit_button = preload("res://scripts/ui/paper_ui.gd").tool_close(self,Vector2(1516,14),request_close)
	exit_button.name = "LeaveWorkshop"
	exit_button.tooltip_text = ("回到邮局" if letters else "回到唱片店") if locale=="zh" else ("Back to the post office" if letters else "Back to the record shop")
	if context=="bookshop":exit_button.tooltip_text="回到书店" if locale=="zh" else "Back to the bookshop"
	exit_button.accessibility_name = exit_button.tooltip_text

# A story desk can prepare the render target before instantiating the page.
# Direct callers still create both synchronously.
func prepare_surface(letters:bool)->void:
	var dimensions := Vector2i(1440,810) if letters else Vector2i(1600,900)
	surface = SubViewportContainer.new()
	surface.name = "WorkshopSurface"
	surface.size = dimensions
	surface.scale = Vector2(1600,900) / Vector2(dimensions)
	add_child(surface)
	room_view = SubViewport.new()
	room_view.size = backing_size()
	room_view.size_2d_override = dimensions
	room_view.size_2d_override_stretch = true
	room_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	if letters:
		# Keep paper edges smooth when rotating the finished sheet.
		room_view.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
		surface.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	surface.add_child(room_view)
	get_viewport().size_changed.connect(fit_surface)
	fit_surface()

func backing_size()->Vector2i:
	var transform_to_screen:=get_viewport().get_final_transform()*get_global_transform_with_canvas()
	return Vector2i((Vector2(1600,900)*transform_to_screen.get_scale().abs()).round()).max(Vector2i.ONE)

func fit_surface()->void:
	var logical_size:=Vector2(1600,900)
	var backing:=backing_size()
	if room_view.size!=backing:room_view.size=backing
	surface.size=Vector2(backing)
	surface.scale=logical_size/Vector2(backing)

func _exit_tree()->void:
	var window:=get_viewport()
	if window and window.size_changed.is_connected(fit_surface):window.size_changed.disconnect(fit_surface)

func request_close() -> void:
	if desk.step_back(): return
	leave()

func leave() -> void:
	if desk.save_game(): closed.emit()


func shutdown_audio_for_quit() -> void:
	if is_instance_valid(desk) and desk.has_method("shutdown_audio_for_quit"):
		await desk.shutdown_audio_for_quit()
