extends Control
## Shared scene transition layer.
##
## Long transitions use the approved paper background and centered transparent
## figure with a plain Loading percentage. Short scene swaps
## crossfade directly from the previous framebuffer; no paper flash.

const FRAME_PATHS := [
    "res://assets/authoring/loading_20261114/frame_00.png",
    "res://assets/authoring/loading_20261114/frame_01.png",
    "res://assets/authoring/loading_20261114/frame_02.png",
    "res://assets/authoring/loading_20261114/frame_03.png",
    "res://assets/authoring/loading_20261114/frame_04.png",
    "res://assets/authoring/loading_20261114/frame_05.png",
]
const PAPER_TEXTURE_PATH := "res://assets/authoring/loading_20261114/paper_texture.png"
const Paper := preload("res://scripts/ui/paper_ui.gd")
const LOADING_LATIN := preload("res://assets/fonts/Caveat.ttf")
const LOADING_CHINESE := preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf")
static var frame_cache:Array[Texture2D] = []
static var _pending_frames: Array[String] = []

static func prepare_frames() -> void:
    if not frame_cache.is_empty() or not _pending_frames.is_empty(): return
    for path: String in FRAME_PATHS:
        if ResourceLoader.load_threaded_request(path, "Texture2D") == OK:
            _pending_frames.append(path)

static func finish_preparation() -> void:
    # Every accepted request needs one get, even when the player quits before
    # the first transition. Keeping order also preserves the animation timing.
    for path in _pending_frames:
        var frame := ResourceLoader.load_threaded_get(path) as Texture2D
        if frame != null: frame_cache.append(frame)
    _pending_frames.clear()

static func warm_cache() -> void:
    prepare_frames()
    finish_preparation()

var locale := "en":
    set(value):
        locale = value
        _apply_caption_font()
        _refresh_caption()

var blackout := false
var bedtime := false
var _falling_asleep := false
var _sleep_progress := 0.0
var _night_edges: GradientTexture2D
const DIM_SECONDS := 1.24
const SLEEP_SECONDS := DIM_SECONDS + 1.86
var loading_enabled := true:
    set(value):
        loading_enabled = bool(value)
        _sync_visibility()
var coverage := 0.0:
    set(value):
        coverage = clampf(float(value), 0.0, 1.0)
        _sync_visibility()
        queue_redraw()
var progress := 0.0:
    set(value):
        progress = clampf(float(value), 0.0, 1.0)
var _display_progress := 0.0
var sound: Node
var guard_input := false
var _frames: Array[Texture2D] = []
var _frame_time := 0.0
var _paper: TextureRect
var _art: TextureRect
var _caption_percent := -1
var _caption_locale := ""
var _caption: Label
var _snapshot: TextureRect
var _frozen_frame: SubViewport

func _ready() -> void:
    name = "SceneTransition"
    z_index = 200
    mouse_filter = Control.MOUSE_FILTER_STOP
    # Short doorway transitions never decode the loading animation. Long ones
    # share native associated-alpha textures warmed before the title appears.
    if loading_enabled:
        warm_cache()
        _frames=frame_cache

    _snapshot = TextureRect.new()
    _snapshot.name = "PreviousScene"
    _snapshot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _snapshot.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_snapshot)

    _paper = TextureRect.new()
    _paper.name = "LoadingPaper"
    _paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _paper.stretch_mode = TextureRect.STRETCH_TILE
    _paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
    if loading_enabled:
        _bind_loading_paper()
    add_child(_paper)

    _art = TextureRect.new()
    _art.name = "SuppliedLoadingLineArt"
    _art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    _art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_art)

    var blend := ShaderMaterial.new()
    blend.shader = preload("res://scripts/ui/loading_associated_alpha.gdshader")
    _art.material = blend
    _art.texture = _frames[0] if not _frames.is_empty() else null
    _caption = Label.new()
    _caption.name = "LoadingCaption"
    _caption.add_theme_color_override("font_color",Paper.INK)
    _caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_caption)
    _apply_caption_font()
    _refresh_caption()
    _layout()
    _sync_visibility()
    queue_redraw()

func _bind_loading_paper() -> void:
    if _paper.texture != null:
        return
    _paper.texture = load(PAPER_TEXTURE_PATH) as Texture2D
    var material := ShaderMaterial.new()
    material.shader = preload("res://scripts/ui/cotton_paper.gdshader")
    _paper.material = material

func _process(delta: float) -> void:
    if coverage<=0.002 or not loading_enabled:return
    _frame_time = fposmod(_frame_time + delta, 1.2)
    if not _frames.is_empty() and is_instance_valid(_art):
        var frame := _frames[mini(_frames.size() - 1, int(_frame_time / 0.2))]
        if _art.texture != frame:
            _art.texture = frame
    # Keep reported work at its normal pace. Once the destination is ready
    # there is no reason to make the player wait out another full cycle.
    _display_progress=move_toward(_display_progress,progress,delta*(3.6 if progress>=1.0 else .9))
    _refresh_caption()

func _input(_event:InputEvent)->void:
    if guard_input:get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
    if what == NOTIFICATION_RESIZED:
        _layout()

func _layout() -> void:
    if not is_instance_valid(_paper):return
    _paper.position = Vector2.ZERO
    _paper.size = size
    _snapshot.position = Vector2.ZERO
    _snapshot.size = size
    var unit := minf(size.x / 1600.0,size.y / 900.0)
    var center := size*0.5
    _art.size = Vector2(400,550)*unit
    _art.position = center+Vector2(-200,-365)*unit
    _caption.position = center+Vector2(-200,220)*unit
    _caption.size = Vector2(400,56)*unit
    _caption.add_theme_font_size_override("font_size",roundi(36*unit))

func _apply_caption_font() -> void:
    if not is_instance_valid(_caption):
        return
    var font := FontVariation.new()
    font.base_font = LOADING_CHINESE if locale == "zh" else LOADING_LATIN
    font.fallbacks = [Paper.ACTION_FONT]
    _caption.add_theme_font_override("font",font)

func _refresh_caption() -> void:
    if is_instance_valid(_caption):
        var percent:=roundi(_display_progress*100.0)
        if percent == _caption_percent and locale == _caption_locale:
            return
        _caption_percent = percent
        _caption_locale = locale
        _caption.text = ("加载中 %d%%" % percent) if locale=="zh" else ("Loading %d%%" % percent)

func _sync_visibility() -> void:
    var shown := coverage > 0.002
    for child in [_paper,_art,_caption]:
        if is_instance_valid(child):
            child.visible = shown and loading_enabled
            # Ink appears once there is paper behind it, and clears before the room shows.
            child.modulate.a = coverage if child == _paper else smoothstep(0.45, 1.0, coverage)
    if is_instance_valid(_snapshot):
        _snapshot.visible = shown and not loading_enabled
        _snapshot.modulate.a = coverage

func set_loading_enabled(enabled: bool) -> void:
    loading_enabled = enabled
    if enabled and is_node_ready():
        _bind_loading_paper()
        if _frames.is_empty():
            warm_cache()
            _frames = frame_cache
            if not _frames.is_empty():
                _art.texture = _frames[0]
    _sync_visibility()

func _draw()->void:
    if not blackout:return
    var screen:=Rect2(Vector2.ZERO,size)
    # The bed is empty in the painted room. Shut out the entire room
    # before the first letter, and leave the field black until all three go.
    if _falling_asleep and coverage<1.0:
        draw_texture_rect(_night_edges,screen,false,Color(1,1,1,smoothstep(0,.32,_sleep_progress)))
    draw_rect(screen,Color(0,0,0,coverage))
    if _falling_asleep and coverage>=1.0:
        var seconds:=_sleep_progress*SLEEP_SECONDS-DIM_SECONDS
        for i in 3:_draw_sleep_letter(i,seconds)

func _draw_sleep_letter(index:int,seconds:float)->void:
    var age:=seconds-.10-index*.24
    var opacity:=smoothstep(0,.26,age)*(1.0-smoothstep(1.18+index*.105,1.59+index*.105,seconds))
    if opacity<=0.0:return
    var drift:=smoothstep(0,1.55,age)
    var unit:=minf(size.x/1600.0,size.y/900.0)
    var at:=size*.5+Vector2(-144+index*118+29*drift,129-index*96-78*drift)*unit
    var points:=94+index*32
    var face:Font=Paper.ACTION_FONT
    var width:=face.get_string_size("Z",HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
    var origin:=Vector2(-width*.5,face.get_ascent(points)-face.get_height(points)*.5)
    var tilt:=deg_to_rad(-13.0+index*9.0+4.0*drift)
    draw_set_transform(at,tilt,Vector2.ONE*unit*lerpf(.82,1.0,smoothstep(0,.36,age)))
    draw_string(face,origin,"Z",HORIZONTAL_ALIGNMENT_LEFT,-1,points,Color(1,.92,.74,opacity))
    draw_set_transform(Vector2.ZERO)

func _dim_loft(value:float)->void:
    _sleep_progress=value
    coverage=smoothstep(0,DIM_SECONDS,value*SLEEP_SECONDS)

func _sleep_cover()->void:
    var paint:=Gradient.new()
    paint.colors=PackedColorArray([Color("14142b00"),Color("11122dd9")])
    _night_edges=GradientTexture2D.new()
    _night_edges.gradient=paint
    _night_edges.width=256
    _night_edges.height=144
    _night_edges.fill=GradientTexture2D.FILL_RADIAL
    _night_edges.fill_from=Vector2(.44,.40)
    _night_edges.fill_to=Vector2(.96,.40)
    _falling_asleep=true
    var dusk:=create_tween()
    dusk.tween_method(_dim_loft,0.0,1.0,SLEEP_SECONDS)
    dusk.tween_interval(.20)
    await dusk.finished
    _falling_asleep=false
    queue_redraw()

func set_progress(value: float) -> void:
    progress = value

func cover(show_loading: bool = true, paper_gain_offset_db: float = 0.0, duration: float = 0.38) -> void:
    set_loading_enabled(show_loading)
    if bedtime:
        await _sleep_cover()
        return
    if blackout:
        var night:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
        night.tween_property(self,"coverage",1.0,.42)
        night.tween_interval(.20)
        await night.finished
        return
    if not show_loading:
        # Freeze the current scene, build the destination behind it, then blend
        # the two scenes. This avoids a light-colored flash on every doorway.
        coverage = 0.0
        _snapshot.texture=null
        if DisplayServer.get_name() == "headless":
            await get_tree().process_frame
        else:
            # A map or sheet can close during input, before process_frame.
            # First let the parent present that change. Otherwise the child
            # viewport can still sample the previous page for the whole fade.
            await RenderingServer.frame_post_draw
            if not is_inside_tree():return
            _frozen_frame = SubViewport.new()
            _frozen_frame.disable_3d = true
            _frozen_frame.size = Vector2i(get_viewport().get_texture().get_size())
            _frozen_frame.render_target_update_mode = SubViewport.UPDATE_ONCE
            add_child(_frozen_frame)
            var source := TextureRect.new()
            source.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            source.size = Vector2(_frozen_frame.size)
            source.texture = get_viewport().get_texture()
            _frozen_frame.add_child(source)
            await RenderingServer.frame_post_draw
            _snapshot.texture = _frozen_frame.get_texture()
        coverage = 1.0
        return
    _frame_time = 0.0
    _display_progress=0.0
    progress = 0.12
    _refresh_caption()
    if is_instance_valid(sound):
        sound.play("flip", paper_gain_offset_db)
    var motion := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    motion.tween_property(self, "coverage", 1.0, duration)
    await motion.finished

func uncover(show_loading: bool = true, paper_gain_offset_db: float = 0.0, duration: float = -1.0) -> void:
    set_loading_enabled(show_loading)
    progress = 1.0
    if show_loading:
        # Finish the visible progress continuously before revealing gameplay.
        # Do not jump from a low percentage to 100 on the first fade-out frame.
        var started:=Time.get_ticks_msec()
        while _display_progress<0.999 and Time.get_ticks_msec()-started<4000:
            await get_tree().process_frame
        _display_progress=1.0;_refresh_caption()
        # The caption remains visible during the start of the dissolve.
    await get_tree().process_frame
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
    if is_instance_valid(sound) and not blackout:
        sound.play("flip", paper_gain_offset_db)
    var motion := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    if bedtime and duration<0:duration=.72
    motion.tween_property(self, "coverage", 0.0, duration if duration >= 0.0 else (0.42 if show_loading else 0.32))
    await motion.finished
    _snapshot.texture=null
    if is_instance_valid(_frozen_frame):
        _frozen_frame.queue_free()
        _frozen_frame = null
