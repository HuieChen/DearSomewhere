extends Control
## Standalone manifest-painted courier; no legacy illustration dependencies.
## Scene-local foot coordinates. The walk bounds constrain the feet, not the
## texture rectangle. Callback ownership changes whenever walk_to/cancel runs.

signal arrived
signal footstep
signal foot_position_changed(at: Vector2)

const PhysicalArt = preload("res://scripts/rebuild/physical_art.gd")
const WALK_GEOMETRY := "res://assets/faefever_v2/characters/courier_walk_regions.json"
# The supplied walk movie contributes twelve ordered poses; five supplementary
# turn images bridge movement back to the authored idle without replacing it.
# Geometry, animation state, materials and callbacks remain instance-local.
const MAX_PREPARED_TEXTURES := 23
# The movie repeats a four-pose stride three times. Its planted dark boot
# travels ~193 source pixels per pose at a reference height of 1830 pixels.
const WALK_STRIDE_PER_HEIGHT := 0.42
const WALK_POSES_PER_STRIDE := 4
const RETURN_TURN_SECONDS := 0.24
static var _prepared_textures: Dictionary = {}
static var _registration: Dictionary = {}
static var _registration_task := -1
static var _decoded_frames: Dictionary = {}

# Parse the immutable walk manifest during the private letter. Only publish
# the worker's dictionary after it has joined; old saves keep lazy loading.
static func prime_registration() -> void:
	if _registration_task < 0 and _registration.is_empty():
		_registration_task = WorkerThreadPool.add_task(_read_registration)

static func _read_registration() -> void:
	var path := "res://assets/authoring/courier_walk_20261110/runtime_registration.json"
	if FileAccess.file_exists(path):
		var data:Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary:_decoded_frames = data.get("frames",{})

static func _runtime_registration() -> Dictionary:
	if _registration_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_registration_task)
		_registration_task = -1
	elif _registration.is_empty():
		_read_registration()
	if _registration.is_empty():
		_registration = _decoded_frames
		_decoded_frames = {}
	return _registration
# CPU-only work for the supplied walk poses. At most two workers decode, with
# one texture upload per frame on entry and the ordinary lazy path for old saves.
class WalkPreparation:
	var paths:Array[String]=[]
	var registration:Dictionary
	var images:Array[Image]=[]
	var task: int
	var batch_start:=0
	var batch_end:=0
	var uploading:=false
	var frames_per_upload:=1

static func _prepare_pose(index:int,job:WalkPreparation)->void:
	index+=job.batch_start
	var path:=job.paths[index]
	job.images[index]=_read_pose(path,job.registration.get(path.get_file(),{}))

static func _queue_pose_pair(job:WalkPreparation)->void:
	job.batch_start=job.batch_end
	job.batch_end=mini(job.paths.size(),job.batch_start+2)
	job.task=WorkerThreadPool.add_group_task(_prepare_pose.bind(job),job.batch_end-job.batch_start,2)

static var _preparing:WalkPreparation
static var _walk_ready:=false
static var _materials_ready:=false
static var _materials_warming:=false

static func queue_walk()->void:
	if _walk_ready or _preparing!=null:return
	var job:=WalkPreparation.new()
	job.registration=_runtime_registration()
	for file:String in ["res://assets/authoring/courier_walk_20261110/walk.json","res://assets/authoring/courier_turn_20261031/turns.json"]:
		if not FileAccess.file_exists(file):continue
		var sheet:Variant=JSON.parse_string(FileAccess.get_file_as_string(file))
		if not sheet is Dictionary:continue
		for pose:Dictionary in sheet.get("frames",[]):
			var path:=str(pose.path)
			if not _prepared_textures.has(path):job.paths.append(path)
	# The portrait shader also binds the legacy eye sources on the first street.
	# Prepare those same files now so _ready never decodes them on the input frame.
	var extras := ["res://assets/authoring/cast_20261105/courier_idle.png"]
	if FileAccess.file_exists(WALK_GEOMETRY):
		var legacy: Variant = JSON.parse_string(FileAccess.get_file_as_string(WALK_GEOMETRY))
		if legacy is Dictionary:
			for index in legacy.get("frames",[]).size():
				extras.append("res://assets/authoring/courier_20261030/clean_edges/walk_%d.png" % index)
	for path: String in extras:
		if not _prepared_textures.has(path) and FileAccess.file_exists(path):job.paths.append(path)
	if job.paths.is_empty():return
	job.images.resize(job.paths.size())
	_preparing=job
	_queue_pose_pair(job)

static func prepare_street(tree:SceneTree,frames_per_upload:int=1)->void:
	queue_walk()
	var job:=_preparing
	if job==null:
		await _prepare_materials(tree)
		return
	if job.uploading:
		# A street that actually needs the courier takes priority over a prefetch.
		job.frames_per_upload=mini(job.frames_per_upload,maxi(1,frames_per_upload))
		while _preparing==job:await tree.process_frame
		return
	job.uploading=true
	job.frames_per_upload=maxi(1,frames_per_upload)
	for i in job.paths.size():
		# Never park a whole walk cycle in RAM behind the post office.
		if i==job.batch_start:
			while not WorkerThreadPool.is_group_task_completed(job.task):
				await tree.process_frame
				if _preparing!=job:return
			WorkerThreadPool.wait_for_group_task_completion(job.task)
			job.task=-1
		var path:=job.paths[i]
		if job.images[i]!=null and not _prepared_textures.has(path):
			_store_pose(path,job.images[i])
		job.images[i]=null
		if i+1==job.batch_end and job.batch_end<job.paths.size():
			_queue_pose_pair(job)
		var elapsed:=0
		while elapsed<job.frames_per_upload:
			await tree.process_frame
			if _preparing!=job:return
			elapsed+=1
	await _prepare_materials(tree)
	if _preparing!=job:return
	_walk_ready=true
	_preparing=null

static func _prepare_materials(tree:SceneTree)->void:
	if _materials_ready or DisplayServer.get_name()=="headless":return
	if _materials_warming:
		while _materials_warming:await tree.process_frame
		return
	_materials_warming=true
	# Compatibility compiles a canvas shader when it is first drawn. Texture
	# uploads alone leave that work on the player's first direction input.
	var viewport:=SubViewport.new()
	viewport.name="CourierMaterialPreparation"
	viewport.size=Vector2i(96,128)
	viewport.disable_3d=true
	viewport.gui_disable_input=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	tree.root.add_child(viewport)
	var figure:Control=load("res://scripts/rebuild/final_walker.gd").new()
	figure.actor_height=96.0
	figure.process_mode=Node.PROCESS_MODE_DISABLED
	viewport.add_child(figure)
	figure.configure(null,Rect2(0,112,96,0),Vector2(48,112))
	figure.set_process(false)
	figure.queue_redraw()
	# Exercise the two actual street canvas programs separately, offscreen,
	# during the two existing pose draws. Loading a Shader alone does not
	# create its GLES3 program. Do not add any delay to the door transition.
	var sample:=ColorRect.new()
	sample.size=Vector2(2,2)
	var sky:=ShaderMaterial.new()
	sky.shader=preload("res://scripts/rebuild/street_clouds.gdshader")
	sample.material=sky
	viewport.add_child(sample)
	await RenderingServer.frame_post_draw
	var air:=ShaderMaterial.new()
	air.shader=preload("res://scripts/rebuild/street_atmosphere.gdshader")
	sample.material=air
	figure._turn_position=0.0
	figure._pose_mix=1.0
	figure.queue_redraw()
	await RenderingServer.frame_post_draw
	_materials_ready=true
	_materials_warming=false
	viewport.queue_free()

static func finish_preparation()->void:
	if _registration_task >= 0:_runtime_registration()
	if _preparing!=null and _preparing.task>=0:
		WorkerThreadPool.wait_for_group_task_completion(_preparing.task)
	_preparing=null

static func _read_pose(path:String,cleanup:Dictionary)->Image:
	var walk:=path.contains("/courier_walk_20261110/")
	# Decode and verify the same authored file. Imported-only poses still
	# follow RawArt's normal fallback and get no source-only cleanup.
	var source:=FileAccess.get_file_as_bytes(path) if walk and FileAccess.file_exists(path) else PackedByteArray()
	var pixels:=preload("res://scripts/rebuild/raw_art.gd").read(path,source)
	if pixels==null:return null
	# Filter colour and coverage together: straight-alpha mipmaps pull the
	# transparent black movie matte into the hair/skin outline.
	if walk:
		var verified:=false
		if not source.is_empty():
			var digest:=HashingContext.new()
			if digest.start(HashingContext.HASH_SHA256)==OK and digest.update(source)==OK:
				verified=cleanup.get("source_sha256","")==digest.finish().hex_encode()
		if verified:
			for span:Array in cleanup.get("clear_spans",[]):
				pixels.fill_rect(Rect2i(int(span[0]),int(span[1]),int(span[2]),1),Color.TRANSPARENT)
		# The HEVC auxiliary-alpha decoder already supplies premultiplied RGB.
		# Multiplying it again creates the exact dark contour we are removing.
		if not (verified and cleanup.get("native_premultiplied_alpha",false)):
			pixels.premultiply_alpha()
		# The 1200x1920 painted masters already use premultiplied alpha.
		# Retain their first reduced level and all following levels, without
		# retaining a full-resolution copy for a 156px walking figure.
		if pixels.get_size()==Vector2i(1200,1920):pixels.shrink_x2()
	pixels.generate_mipmaps()
	return pixels

static func _store_pose(path:String,pixels:Image)->Texture2D:
	var texture:=ImageTexture.create_from_image(pixels)
	if path.contains("/courier_walk_20261110/") and pixels.get_size()==Vector2i(600,960):
		texture.set_size_override(Vector2i(1200,1920))
	if _prepared_textures.size()<MAX_PREPARED_TEXTURES:_prepared_textures[path]=texture
	return texture

static func _prepared_texture(path:String)->Texture2D:
	if _prepared_textures.has(path):return _prepared_textures[path]
	var pixels:=_read_pose(path,_runtime_registration().get(path.get_file(),{}))
	return _store_pose(path,pixels) if pixels!=null else null

var _frame_geometry: Dictionary = {}
var _poses: Dictionary = {}
var _walk_material: ShaderMaterial
var _portrait_material: ShaderMaterial
var _walk_keys: Array[String] = []
var _head_offsets: Array[Vector2] = []
var _frame_ends: Array[float] = []
var _cycle_seconds: float = 0.0
var _idle_time: float = 0.0

var max_speed: float = 200.0
var acceleration: float = 1100.0
var deceleration: float = 1400.0
var actor_height: float = 156.0
var foot := Vector2.ZERO:
	set(value):
		# At the far end of town even a subpixel step must advance a slowing courier.
		if foot == value: return
		foot=value
		foot_position_changed.emit(foot)
var target := Vector2.ZERO
var velocity := Vector2.ZERO
var walk_bounds := Rect2()
var walking: bool = false
var manual_enabled: bool = false:
	set(value):
		if value and not manual_enabled: _block_held_movement_keys()
		manual_enabled = value
		if not value: cancel()
		set_process(true)
var _texture: Texture2D
var _pending_action: Callable = Callable()
var _command: int = 0
var _walk_time: float = 0.0
var _step_distance: float = 0.0
var _motion_blend: float = 0.0
var _pose_mix: float = 0.0
var _settle_time: float = 1.0
var _settle_phase: float = 0.0
var _was_in_motion: bool = false
var _turn_keys: Array[String] = []
var _turn_position: float = 1.0
var _shift_blend: float = 0.0
var _facing: float = 1.0
var _manual_active: bool = false
var _fast_held: bool = false
var _window_focused: bool = true
const MOVEMENT_KEYS := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT]
var _blocked_movement_keys: Dictionary = {}
var _fresh_movement_keys: Dictionary = {}
var _tool_movement_keys: Dictionary = {}
var _breathing: float = 0.0
var _blink_wait: float = 4.6
var _blink_elapsed: float = -1.0
var _blink_count: int = 0
var _eye_state: int = 0
const EYE_RECTS := {
	"CHAR_courier_walk_0": Rect2(221,153,85,94),
	"CHAR_courier_walk_1": Rect2(262,151,94,97),
	"CHAR_courier_walk_2": Rect2(247,151,87,100),
	"CHAR_courier_walk_3": Rect2(247,152,81,101),
	"CHAR_courier_walk_4": Rect2(249,176,77,92),
}
var _gesture_name: String = ""
var _gesture_time: float = 0.0
var _gesture_duration: float = 1.0


func _ready() -> void:
	# A pointer-only Window may never acquire focus. Do not treat it as focused
	# until its real Window says so, or poll another application's held keys.
	_window_focused = get_window().has_focus()
	if FileAccess.file_exists(WALK_GEOMETRY):
		var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(WALK_GEOMETRY))
		if data is Dictionary:
			for frame:Dictionary in data.get("frames",[]):
				var key := str(frame.key)
				_frame_geometry[key] = frame
				_walk_keys.append(key)
				_cycle_seconds += maxf(float(frame.get("duration_seconds",0.125)),0.001)
				_frame_ends.append(_cycle_seconds)
			if data.get("idle") is Dictionary:
				_frame_geometry["CHAR_courier"] = data.idle
				for frame:Dictionary in data.get("frames",[]):
					if frame.get("source_frame")==data.idle.get("source_frame"):
						_idle_time=float(frame.get("timestamp_seconds",0.0))
	_walk_time=_idle_time
	# Warm the source's complete ordered cycle before the first visible step.
	# Drawing never decodes a new bitmap while the actor is already moving.
	var idle_texture:=_prepared_texture("res://assets/authoring/cast_20261105/courier_idle.png")
	if idle_texture!=null:
		_poses["CHAR_courier"]=idle_texture
		_frame_geometry["CHAR_courier"]={"reference_height_px":idle_texture.get_height(),"foot_anchor_px":[idle_texture.get_width()*0.52,idle_texture.get_height()]}
	else:
		_poses["CHAR_courier"]=PhysicalArt.texture("CHAR_courier")
	for index in range(_walk_keys.size()):
		var texture:=_prepared_texture("res://assets/authoring/courier_20261030/clean_edges/walk_%d.png"%index)
		var key:String=_walk_keys[index]
		if texture!=null:
			_poses[key]=texture
			_frame_geometry[key]={"reference_height_px":texture.get_height(),"foot_anchor_px":[texture.get_width()*0.5,texture.get_height()]}
		else:
			_poses[key]=PhysicalArt.texture(key)
	# Register cutouts by the cap instead of their changing silhouette width.
	# Undo independent crop-height normalization; preserve authored relative
	# proportions and pose order without repainting the source pixels.
	var registration_path := "res://assets/authoring/courier_20261030/walk-registration.json"
	if FileAccess.file_exists(registration_path):
		var registration: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(registration_path))
		for index in range(_walk_keys.size()):
			if registration.has(str(index)): _frame_geometry[_walk_keys[index]] = registration[str(index)]
	_load_supplied_walk()
	_load_turns()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var edge_material := ShaderMaterial.new()
	edge_material.shader = preload("res://scripts/rebuild/courier_alpha.gdshader")
	# Reuse the actual hand-drawn eye paintings as an independently timed layer.
	# The original full-body textures remain immutable.
	edge_material.set_shader_parameter("open_eye_source", _poses.get("CHAR_courier_walk_2"))
	edge_material.set_shader_parameter("half_eye_source", _poses.get("CHAR_courier_walk_0"))
	edge_material.set_shader_parameter("closed_eye_source", _poses.get("CHAR_courier_walk_1"))
	material = edge_material
	_portrait_material = edge_material
	_walk_material = ShaderMaterial.new()
	_walk_material.shader = preload("res://scripts/rebuild/courier_walk.gdshader")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)
	queue_redraw()


func _load_supplied_walk() -> void:
	var path := "res://assets/authoring/courier_walk_20261110/walk.json"
	if not FileAccess.file_exists(path): return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or data.get("frames", []).size() != 12: return
	var prepared: Array[Texture2D] = []
	for frame: Dictionary in data.frames:
		var art := _prepared_texture(str(frame.path))
		if art == null: return
		prepared.append(art)
	_walk_keys.clear()
	_head_offsets.clear()
	_frame_ends.clear()
	_cycle_seconds = 0.0
	_idle_time = 0.0
	_walk_time = 0.0
	for index in range(prepared.size()):
		# Distinct keys retain the movie's painted eyes; old eye patches apply
		# only to the original idle/turn source, never to these new poses.
		var key := "supplied_walk_%02d" % index
		_walk_keys.append(key)
		var measured:Dictionary=_runtime_registration().get(str(data.frames[index].path).get_file(),{})
		var offset:Array=measured.get("head_translation_px",[0.0,0.0])
		_head_offsets.append(Vector2(float(offset[0]),float(offset[1])))
		_poses[key] = prepared[index]
		_frame_geometry[key] = data.frames[index]
		_cycle_seconds += float(data.frames[index].duration_seconds)
		_frame_ends.append(_cycle_seconds)

func _load_turns() -> void:
	var path := "res://assets/authoring/courier_turn_20261031/turns.json"
	if not FileAccess.file_exists(path): return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or data.get("frames", []).size() != 5: return
	var prepared: Array[Texture2D] = []
	for frame: Dictionary in data.frames:
		var texture:=_prepared_texture(str(frame.path))
		if texture==null:return
		prepared.append(texture)
	# These are supplementary turns only: the authored walk cycle is untouched.
	_turn_keys.assign([_walk_keys[2]])
	_idle_time = _frame_ends[1]
	_walk_time = _idle_time
	for i in range(prepared.size()):
		var key := "courier_turn_%d" % i
		_poses[key] = prepared[i]
		_frame_geometry[key] = data.frames[i]
		_turn_keys.append(key)
	_turn_keys.append("CHAR_courier")


func configure(texture: Texture2D, bounds: Rect2, initial_foot: Vector2) -> void:
	cancel()
	_texture = texture
	walk_bounds = bounds.abs()
	foot = _bounded(initial_foot)
	target = foot
	_walk_time = _idle_time
	_motion_blend = 0.0
	_facing = 1.0
	_turn_position = 1.0
	_pose_mix = 0.0
	_was_in_motion = false
	_settle_time = 1.0
	set_process(true)
	queue_redraw()


func walk_to(destination: Vector2, action: Callable = Callable()) -> void:
	if is_queued_for_deletion():
		return
	# A click during the settling pose continues the same stride. Reset only
	# after returning to the authored idle, just like keyboard restart.
	if not walking and not _manual_active and _pose_mix < 0.01:
		_walk_time=_idle_time
		_step_distance=0.0
	_command += 1
	# The newly chosen destination owns movement until a fresh direction is pressed.
	_block_held_movement_keys()
	_manual_active = false
	_gesture_name = ""
	_pending_action = action
	target = _bounded(destination)
	if velocity.length()<3.0:face_towards(target)
	walking = true
	set_process(true)
	queue_redraw()


func cancel() -> void:
	_command += 1
	_pending_action = Callable()
	velocity = Vector2.ZERO
	walking = false
	_motion_blend = 0.0
	_manual_active = false
	_fresh_movement_keys.clear()
	_step_distance = 0.0
	_shift_blend = 0.0
	_walk_time = _idle_time
	target = foot
	queue_redraw()


func face_towards(point: Vector2) -> void:
	if absf(point.x - foot.x) > 1.0:
		_facing = signf(point.x - foot.x)
	queue_redraw()


func gesture(kind: String) -> void:
	if not kind in ["talk", "handoff", "inspect"]: return
	cancel()
	_gesture_name = kind
	_gesture_time = 0.0
	_gesture_duration = 1.4 if kind == "talk" else 2.1
	set_process(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_fast_held=false
		_shift_blend=0.0
		_window_focused = false
		_fresh_movement_keys.clear()
		_tool_movement_keys.clear()
		# Native FLAG_NO_FOCUS still permits pointer input. A late focus-out event
		# must not discard an accepted mouse approach in a window which cannot own
		# focus; ordinary playable windows retain their focus-loss cancellation.
		if _manual_active or (walking and not get_window().unfocusable): cancel()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_window_focused = not get_window().unfocusable
		_block_held_movement_keys()
		set_process(true)


func _movement_key_pressed(code: Key) -> bool:
	return Input.is_physical_key_pressed(code) if code in [KEY_W, KEY_A, KEY_S, KEY_D] else Input.is_key_pressed(code)


func _block_held_movement_keys() -> void:
	# A direction held on a paper or in another window is not a new walk.
	# Each key resumes independently, so a fresh direction remains responsive.
	_blocked_movement_keys.clear()
	_fresh_movement_keys.clear()
	for code: Key in MOVEMENT_KEYS:
		if _movement_key_pressed(code): _blocked_movement_keys[code] = true


func _movement_key_active(code: Key) -> bool:
	return (_movement_key_pressed(code) or _tool_movement_keys.has(code) or _fresh_movement_keys.has(code)) and not _blocked_movement_keys.has(code)

func set_tool_movement(code: Key, pressed: bool) -> void:
	# Field tools can receive a key event before the normal Input singleton sees
	# it. Keep that explicit route local to the active tool, so recording can
	# remain hands-free without changing ordinary world input ownership.
	if pressed:
		_tool_movement_keys[code] = true
		_blocked_movement_keys.erase(code)
	else:
		_tool_movement_keys.erase(code)


func _manual_direction() -> Vector2:
	for code: Key in _blocked_movement_keys.keys():
		if not _movement_key_pressed(code): _blocked_movement_keys.erase(code)
	# A field recorder forwards fresh key events explicitly. That route remains
	# valid even when a headless/native focus probe has not reported the window
	# yet; ordinary world input still requires the normal focus guard.
	if not manual_enabled or (not _window_focused and _tool_movement_keys.is_empty()): return Vector2.ZERO
	var x: float = float(_movement_key_active(KEY_D) or _movement_key_active(KEY_RIGHT)) - float(_movement_key_active(KEY_A) or _movement_key_active(KEY_LEFT))
	var y: float = float(_movement_key_active(KEY_S) or _movement_key_active(KEY_DOWN)) - float(_movement_key_active(KEY_W) or _movement_key_active(KEY_UP))
	if walk_bounds.size.y <= 0.0: y = 0.0
	return Vector2(x, y).normalized() * Vector2(1.0, 0.58)


func _exit_tree() -> void:
	cancel()


func _bounded(point: Vector2) -> Vector2:
	return Vector2(clampf(point.x, walk_bounds.position.x, walk_bounds.end.x), clampf(point.y, walk_bounds.position.y, walk_bounds.end.y))


func _actor_rect() -> Rect2:
	if _texture == null or _texture.get_height() <= 0:
		return Rect2(foot - Vector2(actor_height * 0.25, actor_height), Vector2(actor_height * 0.5, actor_height))
	var dimensions: Vector2 = _texture.get_size() * actor_height / float(_texture.get_height())
	return Rect2(foot - Vector2(dimensions.x * 0.5, dimensions.y), dimensions)


# The frontal idle in the supplied film holds mail in both hands.
# Keep the planted side frame only while actually carrying the lantern.
var lantern_in_hand:=false
func _draw() -> void:
	if lantern_in_hand:
		_draw_walk_cycle(carry_time(),1.0)
		return
	if not _turn_keys.is_empty():
		if _turn_position > 0.001:
			var index := clampi(roundi(_turn_position * (_turn_keys.size()-1)), 0, _turn_keys.size()-1)
			_draw_pose(_turn_keys[index], 1.0)
		else:
			if not _was_in_motion and _settle_time < 0.10:
				_draw_walk_cycle(_settle_phase,1.0)
			else:
				_draw_walk_cycle(_walk_time, 1.0)
		return
	var blend:=smoothstep(0.0,1.0,_pose_mix)
	if blend<1.0: _draw_pose("CHAR_courier",1.0-blend)
	if blend>0.0 and not _walk_keys.is_empty():
		_draw_walk_cycle(_walk_time,blend)

func carry_time()->float:
	if _was_in_motion:return _walk_time
	if _settle_time<.10:return _settle_phase
	return (_frame_ends[2]+_frame_ends[3])*.5

func _draw_walk_cycle(seconds:float,opacity:float)->void:
	_draw_pose(_walk_keys[_frame_for_time(seconds)],opacity,walk_shift(seconds))

func walk_shift(seconds:float)->Vector2:
	# One painted silhouette. Cadence follows the painted stride's world size,
	# rather than an arbitrary multiplier or the configured maximum speed.
	var index:=_frame_for_time(seconds)
	var shift:=Vector2.ZERO
	if _head_offsets.size()==_walk_keys.size() and _cycle_seconds>0.0:
		var start:=0.0 if index==0 else _frame_ends[index-1]
		var weight:=clampf((fposmod(seconds,_cycle_seconds)-start)/maxf(_frame_ends[index]-start,.001),0.0,1.0)
		var count:=_head_offsets.size()
		var before:=_head_offsets[(index+count-1)%count]
		var current:=_head_offsets[index]
		var next:=_head_offsets[(index+1)%count]
		var after:=_head_offsets[(index+2)%count]
		var continuous:=current.cubic_interpolate(next,before,after,weight)
		# Keep the head at the side pose used by the standing turn. Following
		# the source's vertical offsets made the street actor bob by 16 pixels.
		# Cancel each pose's height offset; only horizontal registration moves.
		continuous.y=_head_offsets[_frame_for_time(_idle_time)].y
		shift=continuous-current
	return shift

func _draw_pose(key:String,opacity:float,upper_shift:Vector2=Vector2.ZERO)->void:
	var art:Texture2D=_poses.get(key)
	if art==null:return
	var supplied:=key.begins_with("supplied_walk_")
	material=_walk_material if supplied else _portrait_material
	if supplied:_walk_material.set_shader_parameter("upper_shift",upper_shift/art.get_size())
	var eye: Rect2 = EYE_RECTS.get(key, Rect2())
	if not supplied and material is ShaderMaterial:
		material.set_shader_parameter("eye_rect",Vector4(eye.position.x,eye.position.y,eye.size.x,eye.size.y))
		material.set_shader_parameter("eye_state",_eye_state)
	var ratio:float=actor_height/art.get_height()
	var anchor:=Vector2(art.get_width()*0.44,art.get_height())
	if _frame_geometry.has(key):
		var geometry:Dictionary=_frame_geometry[key]
		ratio=actor_height/float(geometry.reference_height_px)
		anchor=Vector2(float(geometry.foot_anchor_px[0]),float(geometry.foot_anchor_px[1]))
	var dimensions:=art.get_size()*ratio
	var facing:float=-1.0 if _facing<0 else 1.0
	draw_set_transform(foot,0.0,Vector2(facing,1.0))
	draw_texture_rect(art,Rect2(-anchor*ratio,dimensions),false,Color(1,1,1,opacity))
	draw_set_transform(Vector2.ZERO)


func _process(delta: float) -> void:
	advance_motion(delta)


func advance_motion(delta: float) -> void:
	_breathing += delta
	_update_blink(delta)
	if not _gesture_name.is_empty():
		_gesture_time += delta
		if _gesture_time >= _gesture_duration: _gesture_name = ""
	var manual: Vector2 = _manual_direction()
	if manual.length_squared() > 0.0 and not _manual_active:
		if not walking and _pose_mix<0.01:
			_walk_time=_idle_time
			_step_distance=0.0
		_command += 1
		_pending_action = Callable()
		walking = false
		_manual_active = true
		_gesture_name = ""
		if velocity.length()<3.0 and absf(manual.x)>0.01:_facing=signf(manual.x)
	var remaining: float = clampf(delta, 0.0, 0.25)
	var steps := 0
	while remaining > 0.00001:
		# A key pressed and released during a long frame is one tap.
		# Only a key still held can steer through the remaining catch-up.
		if steps == 2 and not _fresh_movement_keys.is_empty():
			_fresh_movement_keys.clear()
			manual = _manual_direction()
		steps += 1
		var step: float = minf(remaining, 1.0 / 120.0)
		_update_idle_transition(step)
		if _manual_active:
			_advance_manual(manual,step)
		elif walking:
			_advance(step)
		var desired_blend: float = clampf(velocity.length() / maxf(max_speed, 1.0), 0.0, 1.0) if walking or _manual_active else 0.0
		_motion_blend = move_toward(_motion_blend, desired_blend, step * 7.0)
		if _motion_blend < 0.02 and not walking:
			_motion_blend = 0.0
		remaining -= step
	# A render-only / zero-time process call has not consumed an input edge.
	# Keep it for the next solver step; cancel, disable and focus guards still
	# clear it through their existing ownership boundaries.
	if steps > 0:_fresh_movement_keys.clear()
	queue_redraw()
	if not walking and _motion_blend == 0.0 and not manual_enabled and _texture != null and _gesture_name.is_empty() and _pose_mix <= 0.001:
		set_process(false)

func _update_blink(delta: float) -> void:
	# Wall-clock timing: walking distance, animation loops and Shift do not
	# restart or accelerate a blink. One soft 220ms blink every 4.1–5.4 seconds.
	if _blink_elapsed < 0.0:
		_blink_wait -= delta
		if _blink_wait > 0.0: return
		_blink_elapsed = 0.0
	_blink_elapsed += delta
	if _blink_elapsed < .05: _eye_state = 1
	elif _blink_elapsed < .14: _eye_state = 2
	elif _blink_elapsed < .22: _eye_state = 1
	else:
		_eye_state = 0
		_blink_elapsed = -1.0
		_blink_count += 1
		_blink_wait = [4.6,5.4,4.1][_blink_count % 3]

func _update_idle_transition(delta:float)->void:
	var moving:=velocity.length()>3.0 or walking or (_manual_active and not _manual_direction().is_zero_approx())
	if moving:
		_settle_time=0.0
		_was_in_motion=true
		if not _turn_keys.is_empty():
			# A direction takes the existing side pose on the input frame. Keep
			# the supplied turn sequence for settling back to the front idle.
			_turn_position = 0.0
			_pose_mix = 1.0
		else:
			_pose_mix=move_toward(_pose_mix,1.0,delta/0.22)
		return
	if _was_in_motion:
		_settle_phase=_walk_time
		_was_in_motion=false
		_settle_time=0.0
	_settle_time+=delta
	if not _turn_keys.is_empty():
		if _settle_time >= 0.10:
			_walk_time = _idle_time
			_turn_position = move_toward(_turn_position, 1.0, delta / RETURN_TURN_SECONDS)
		_pose_mix = 1.0-_turn_position
		return
	# Finish the gait on the existing planted-foot source pose before turning.
	# No invented artwork: only timing/order of the supplied poses changes.
	if _pose_mix>0.01 and _settle_time<0.26 and _cycle_seconds>0.0:
		var planted:=0.3125
		var distance:=fposmod(planted-_settle_phase+_cycle_seconds*0.5,_cycle_seconds)-_cycle_seconds*0.5
		_walk_time=fposmod(_settle_phase+distance*smoothstep(0.0,0.26,_settle_time),_cycle_seconds)
	if _settle_time>0.22:
		_pose_mix=move_toward(_pose_mix,0.0,delta/0.10)


# Only an unclaimed right click can stop an approach. Tools get first refusal.
func _unhandled_input(event:InputEvent)->void:
	if not manual_enabled or not walking or not is_visible_in_tree():return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed and not event.canceled:
		cancel()
		get_viewport().set_input_as_handled()

func _input(event:InputEvent)->void:
	if not event is InputEventKey:return
	var code: Key = event.physical_keycode
	if code not in [KEY_W,KEY_A,KEY_S,KEY_D]:
		code = event.keycode if event.keycode in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT] else KEY_NONE
	if event.pressed and not event.echo and code in MOVEMENT_KEYS:
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
			# The physical key stays down even when the shortcut modifier is
			# released first. Keep it out of polling until its own release.
			_blocked_movement_keys[code] = true
			_fresh_movement_keys.erase(code)
		elif manual_enabled and _window_focused and not _blocked_movement_keys.has(code):
			# Polling alone loses a tap which begins and ends between frames.
			_fresh_movement_keys[code] = true
	if not event.pressed:
		# Catch release/repress between frames as well as the polling fallback.
		if event.physical_keycode in [KEY_W, KEY_A, KEY_S, KEY_D]:
			_blocked_movement_keys.erase(event.physical_keycode)
		if event.keycode in [KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT]:
			_blocked_movement_keys.erase(event.keycode)
	if event.keycode==KEY_SHIFT or event.physical_keycode==KEY_SHIFT:
		_fast_held=event.pressed

func _advance_manual(direction: Vector2, delta: float) -> void:
	var fast := _fast_held or Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_SHIFT)
	_shift_blend = move_toward(_shift_blend, 1.0 if fast else 0.0, delta / 0.20)
	var desired: Vector2 = direction * max_speed * lerpf(1.0, 1.35, smoothstep(0.0, 1.0, _shift_blend))
	_steer_velocity(desired, delta)
	var previous: Vector2 = foot
	var proposed: Vector2 = foot + velocity * delta
	foot = _bounded(proposed)
	if not is_equal_approx(proposed.x, foot.x): velocity.x = 0.0
	if not is_equal_approx(proposed.y, foot.y): velocity.y = 0.0
	target = foot
	var travelled: float = foot.distance_to(previous)
	_advance_phase(travelled)
	# Reversing input first brakes the current momentum. Turning the painted
	# pose immediately would make it face backwards while still travelling.
	if absf(velocity.x) > 0.02:
		_facing = signf(velocity.x)
	elif absf(direction.x) > 0.1:
		_facing = signf(direction.x)
	if direction.is_zero_approx() and velocity.length() < 0.02:
		velocity = Vector2.ZERO
		_manual_active = false


func _steer_velocity(desired: Vector2, delta: float) -> void:
	var rate: float = deceleration if desired.length_squared() < velocity.length_squared() else acceleration
	# A fresh opposite command brakes first, with the same rule for keys and
	# clicks. Ordinary starts, releases and the supplied stride keep their pace.
	if velocity.dot(desired) < 0.0:
		rate = deceleration * 2.0
	velocity = velocity.move_toward(desired, rate * delta)


func _advance(delta: float) -> void:
	var difference: Vector2 = target - foot
	var distance: float = difference.length()
	if distance <= 1.0:
		_reach_target()
		return
	var direction: Vector2 = difference / distance
	# Approach gently in the last few pixels; the previous square-root-only
	# brake still travelled about66px/s before snapping to a stationary pose.
	var desired_speed: float = minf(max_speed, minf(sqrt(2.0 * deceleration * distance), 8.0 + (distance - 1.0) * 18.0))
	var desired_velocity: Vector2 = direction * desired_speed
	_steer_velocity(desired_velocity, delta)
	if velocity.dot(difference) > 0.0:
		velocity = velocity.limit_length(desired_speed)
	var motion: Vector2 = velocity * delta
	if motion.dot(difference) >= difference.length_squared():
		_reach_target()
		return
	var previous: Vector2 = foot
	foot = _bounded(foot + motion)
	var travelled: float = foot.distance_to(previous)
	if travelled > 0.001:
		_advance_phase(travelled)
	if absf(velocity.x) > 8.0:
		_facing = signf(velocity.x)


func _frame_for_time(seconds: float) -> int:
	if _frame_ends.is_empty() or _cycle_seconds<=0.0:return 0
	var at:float=fposmod(seconds,_cycle_seconds)
	for index:int in range(_frame_ends.size()):
		if at<_frame_ends[index]-0.0000001:return index
	return 0


func _walk_cycle_distance() -> float:
	return maxf(actor_height*WALK_STRIDE_PER_HEIGHT*float(_walk_keys.size())/WALK_POSES_PER_STRIDE,1.0)

func _advance_phase(travelled: float) -> void:
	if travelled<=0.0 or _cycle_seconds<=0.0:return
	if not _turn_keys.is_empty() and _turn_position>0.001:return
	# Begin the cycle at the same side pose used by the preserved turn bridge.
	# Hidden walking must not advance past that pose while the body is turning.
	_walk_time=fposmod(_walk_time+travelled/_walk_cycle_distance()*_cycle_seconds,_cycle_seconds)
	_step_distance+=travelled
	var contact_distance:float=maxf(actor_height*WALK_STRIDE_PER_HEIGHT*0.5,1.0)
	while _step_distance>=contact_distance:
		_step_distance-=contact_distance
		footstep.emit()



func _reach_target() -> void:
	var completed_command: int = _command
	var action: Callable = _pending_action
	foot = target
	velocity = Vector2.ZERO
	walking = false
	# Keep the last visible foot pose through the settle/fade, rather than
	# switching animation frames at the same instant movement stops.
	_pending_action = Callable()
	arrived.emit()
	# A signal listener may open another screen, cancel, or choose another target.
	# In those cases the former hotspot action no longer belongs to this walk.
	if completed_command == _command and not is_queued_for_deletion() and action.is_valid():
		action.call()
