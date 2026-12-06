extends Control
## Adapter for the recovered physical kitchen. The town scene and campaign remain mounted.
const Kitchen = preload("res://modules/restaurant/restaurant.tscn")
const UI = preload("res://scripts/ui/paper_ui.gd")
const DESIGN := Vector2i(1600, 946)
var host: Control
var kitchen: Node
var viewport: SubViewport
var container: TextureRect
var result: Dictionary = {}
var storage_folder := ""
var previous_ticks := 60
var previous_steps := 8
var submitting := false
var error_label: Label
var _installed := false
var _pointer_inside := false
var _captured_pointer := false

func _ready() -> void:
	name = "FoodTruckKitchen"
	set_meta("owns_viewport_focus",true)
	storage_folder = host.core.save_path.get_basename() + "_kitchen"
	previous_ticks = Engine.physics_ticks_per_second
	previous_steps = Engine.max_physics_steps_per_frame
	Engine.physics_ticks_per_second = 120
	Engine.max_physics_steps_per_frame = 16
	_installed = true
	var backdrop := ColorRect.new()
	backdrop.color = Color("493b31")
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(backdrop)
	container = TextureRect.new()
	container.name = "CookingViewportContainer"
	container.size = Vector2(DESIGN)
	container.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	# A texture display keeps viewport input independent of the host's modal focus.
	# Route each event once, including release outside a held object's bounds.
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	viewport = SubViewport.new()
	viewport.name = "CookingViewport"
	viewport.size = DESIGN
	viewport.world_2d = World2D.new()
	PhysicsServer2D.space_set_param(viewport.world_2d.space,PhysicsServer2D.SPACE_PARAM_SOLVER_ITERATIONS,16)
	viewport.handle_input_locally = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	container.texture=viewport.get_texture()
	viewport.gui_disable_input = false
	kitchen = Kitchen.instantiate()
	kitchen.name = "RecoveredPhysicalKitchen"
	var entry := {"player_id":"Anne", "display_name":"Anne", "shift_seconds":720.0,
		"repository_path":storage_folder+"/cookbook.json", "letters_path":storage_folder+"/letters.json",
		"food_truck":true, "locale":host.preferences.values.language,
		"minute":int(host.core.state.minute), "audio_bus":"SolmereFoley"}
	kitchen.configure(entry)
	kitchen.shift_completed.connect(func(value: Dictionary):result = value.duplicate(true))
	kitchen.exit_requested.connect(_leave)
	viewport.add_child(kitchen)
	var close := Button.new()
	close.name = "CloseCooking"
	close.text = "×"
	close.tooltip_text = host._tr("收起围裙", "Leave the kitchen")
	UI.place(close,self,Rect2(1548,12,40,40))
	close.pressed.connect(func():
		if kitchen.session.phase == "service":kitchen._settle()
		else:kitchen._request_exit())
	error_label = UI.label(self,"",Rect2(250,810,1100,60),22,Color("fff2d7"))
	error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	error_label.mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(_fit)
	_fit()

func _input(event:InputEvent) -> void:
	if not is_instance_valid(viewport) or not is_instance_valid(kitchen):return
	if event is InputEventKey:
		if event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
			request_close()
		else:viewport.push_input(event,true)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouse:
		var point:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		# A drag that began in the kitchen must receive its release even over ×.
		# Only a fresh click belongs to the host close button.
		if Rect2(1548,12,40,40).has_point(point) and not _captured_pointer:return
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			_captured_pointer=event.pressed
		if not _pointer_inside:
			viewport.notify_mouse_entered()
			_pointer_inside=true
		viewport.push_input(event.xformed_by(container.get_global_transform_with_canvas().affine_inverse()),true)
		get_viewport().set_input_as_handled()

func _fit() -> void:
	if not is_instance_valid(container):return
	var fit_scale := minf(size.x/DESIGN.x,size.y/DESIGN.y)
	container.scale = Vector2.ONE*fit_scale
	container.position = (size-Vector2(DESIGN)*fit_scale)*.5

func request_close() -> void:
	# The parent must not dismiss the whole cooking session on Escape.
	if not is_instance_valid(kitchen):return
	if kitchen.modal.visible and kitchen._modal_kind not in ["intro","result","pause"]:
		kitchen._close_modal()
	elif kitchen._modal_kind == "pause":kitchen._close_modal()
	else:kitchen._show_pause()

func close_safely() -> void:
	request_close()

func checkpoint_for_quit() -> bool:
	if not kitchen._result_emitted:kitchen._settle(false)
	var error := _save_receipt()
	if not error.is_empty():
		host.core.last_save_error = host._tr("餐车账目写入失败，厨房保持打开。", "The kitchen ledger could not be saved.")
		return false
	return true

func _leave() -> void:
	if submitting:return
	submitting = true
	var error := _save_receipt()
	if not error.is_empty():
		submitting = false
		kitchen._exit_emitted = false
		error_label.text = host._tr("餐车记录未能保存。修复保存位置后，再点「收起围裙」重试。", "Kitchen notes could not be saved. Restore the save folder, then try leaving again.")
		kitchen._show_pause()
		return
	host._close(true)

func _save_receipt() -> String:
	if not kitchen._persist_letters():return "guest_notes"
	if result.is_empty():return "missing_result"
	var path := storage_folder+"/shifts.json"
	var receipts: Dictionary = {}
	if FileAccess.file_exists(path):
		var existing: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not existing is Dictionary:return "unreadable_ledger"
		receipts = existing
	var id := str(result.get("session_id",""))
	if id.is_empty():return "missing_session"
	if receipts.has(id):return ""
	receipts[id] = result.duplicate(true)
	if DirAccess.make_dir_recursive_absolute(storage_folder) != OK:return "directory"
	var temporary := path+".tmp"
	var file := FileAccess.open(temporary,FileAccess.WRITE)
	if file == null:return "write"
	file.store_string(JSON.stringify(receipts,"  "))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or not JSON.parse_string(FileAccess.get_file_as_string(temporary)) is Dictionary:return "verify"
	var backup := path+".bak"
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(backup) and DirAccess.remove_absolute(backup) != OK:return "backup"
		if DirAccess.rename_absolute(path,backup) != OK:return "backup"
	if DirAccess.rename_absolute(temporary,path) != OK:
		if FileAccess.file_exists(backup):DirAccess.rename_absolute(backup,path)
		return "publish"
	return ""

func _exit_tree() -> void:
	if _installed:
		Engine.physics_ticks_per_second = previous_ticks
		Engine.max_physics_steps_per_frame = previous_steps
