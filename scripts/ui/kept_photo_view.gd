extends Control
## The actual print stays above the current room; no postal counter backdrop.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Photos = preload("res://scripts/campaign/grandma_photos.gd")
const Treatment = preload("res://scripts/ui/photo_paper.gdshader")
var host: Control
var photo_id := ""
var on_put_back: Callable
var accepting: Callable
var print_art: TextureRect
var area: Control
var flipped := false
var _turning := false
var _closing := false
var _covered := false
var _book: TextureRect
var _dragging := false
var _drag_offset := Vector2.ZERO
var _book_origin := Vector2.ZERO
var _actions: Control

static func place(parent: Control, id: String, bounds: Rect2) -> TextureRect:
    var art := UI.texture(parent, str(Photos.info(id).get("path", "")), bounds)
    art.name = "KeptPhoto_" + id
    if art.texture != null:
        var dims := art.texture.get_size()
        var fit := minf(bounds.size.x/dims.x, bounds.size.y/dims.y)
        art.size = dims*fit
        art.position = bounds.get_center()-art.size*.5
    art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    var material := ShaderMaterial.new()
    material.shader = Treatment
    material.set_shader_parameter("age", float(Photos.info(id).get("age",0.0)))
    art.material = material
    return art

static func show_photo(game: Control, id: String, done: Callable = Callable(), commit: Callable = Callable(), covered := false) -> Control:
    if not Photos.has(id): return null
    var root: Control = game._overlay(true,.54,true)
    root.set_script(load("res://scripts/ui/kept_photo_view.gd"))
    root.configure(game,id,done,commit,covered)
    return root

func configure(game: Control, id: String, done: Callable, commit: Callable = Callable(), covered := false) -> void:
    host=game;photo_id=id;on_put_back=done;accepting=commit;_covered=covered
    name="KeptPhotoViewer"
    set_meta("photo_id",id)
    set_meta("bag_entry_id","campaign:"+id)
    area=Control.new();area.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(area,self,Rect2(0,0,1600,900))
    _build_photo()
    if not _covered: _actions.get_node("PhotoTurn").grab_focus()
    host.sound.play("paper",-6.0)

func _build_photo() -> void:
    for child: Node in area.get_children(): area.remove_child(child);child.queue_free()
    print_art=place(area,photo_id,Rect2(240,54,1120,704))
    (print_art.material as ShaderMaterial).set_shader_parameter("reverse",flipped)
    var rect:=print_art.get_rect()
    if flipped:
        var inset:=minf(rect.size.x*.12,110.0)
        var bounds:=Rect2(rect.position+Vector2(inset,rect.size.y*.22),Vector2(rect.size.x-inset*2,rect.size.y*.62))
        var english:bool=host.preferences.values.language=="en"
        var note:=UI.body(area,Photos.text(photo_id,"title",english)+"\n\n"+Photos.text(photo_id,"note",english)+"\n\n"+Photos.text(photo_id,"era",english),bounds,26)
        note.name="PhotoProvenance";note.scroll_active=false;note.selection_enabled=false
        note.add_theme_color_override("default_color",UI.INK)
        note.add_theme_font_override("normal_font",preload("res://scripts/rebuild/character_handwriting.gd").font_for("Anne"))
        note.mouse_filter=MOUSE_FILTER_IGNORE
    _actions=Control.new();_actions.mouse_filter=MOUSE_FILTER_IGNORE;UI.place(_actions,area,Rect2(0,0,1600,900))
    var turn:=UI.paper_action(_actions,host._tr("翻回正面","Front") if flipped else host._tr("翻看背面","Turn over"),Rect2(552,787,230,52),_flip)
    turn.name="PhotoTurn"
    var put:=UI.paper_action(_actions,host._tr("放回照片","Put it away"),Rect2(810,787,238,52),_accept)
    put.name="SheetAction_0"
    if _covered: _cover_with_book()

func _flip() -> void:
    if _turning or _covered or _closing:return
    _turning=true
    host.sound.play("paper",-8.0)
    var tween:=create_tween()
    tween.tween_property(print_art,"modulate:a",.25,.08)
    tween.tween_callback(func():flipped=not flipped;_build_photo())
    tween.tween_interval(.08)
    tween.tween_callback(func():
        _turning=false
        _actions.get_node("PhotoTurn").grab_focus())

func _cover_with_book() -> void:
    _actions.hide()
    # Lift the existing painted book. This atlas is a crop of the room artwork,
    # not a new illustration and never written over the source.
    var atlas:=AtlasTexture.new()
    atlas.atlas=load(preload("res://scripts/campaign/campaign_art.gd").get_binding("loft_background"))
    atlas.region=Rect2(104,517,316,133)
    _book=UI.texture(area,"",Rect2(280,185,1040,438));_book.texture=atlas
    _book.stretch_mode=TextureRect.STRETCH_SCALE
    var cutout:=ShaderMaterial.new()
    cutout.shader=preload("res://scripts/ui/attic_book_cutout.gdshader")
    var atlas_size:=atlas.atlas.get_size()
    cutout.set_shader_parameter("atlas_rect",Vector4(atlas.region.position.x/atlas_size.x,atlas.region.position.y/atlas_size.y,atlas.region.size.x/atlas_size.x,atlas.region.size.y/atlas_size.y))
    _book.material=cutout
    _book.name="OldBookOverPhoto";_book.mouse_filter=MOUSE_FILTER_STOP
    _book.mouse_default_cursor_shape=CURSOR_DRAG
    _book_origin=_book.position
    _book.gui_input.connect(_book_input)
    var lift:=UI.paper_action(area,host._tr("挪开旧书","Move the old book"),Rect2(640,790,320,52),_uncover)
    lift.name="MoveOldBook";lift.grab_focus()

func _book_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        _dragging=event.pressed
        # Use this event's local position, not the latest OS cursor position:
        # a complete quick drag can arrive in a single rendered frame.
        _drag_offset=event.position
        accept_event()
    elif event is InputEventMouseMotion and _dragging:
        _book.position+=event.position-_drag_offset
        if _book.position.distance_to(_book_origin)>145: _uncover()
        accept_event()

func _uncover() -> void:
    if not _covered:return
    _covered=false;_dragging=false
    host.sound.play("paper")
    var book:=_book
    book.mouse_filter=MOUSE_FILTER_IGNORE
    var tween:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tween.tween_property(book,"position",Vector2(-1100,140),.3)
    tween.tween_callback(_build_photo)

func _accept() -> void:
    if _covered or _closing or _turning:return
    if accepting.is_valid() and not accepting.call():
        host._show_save_problem(host.campaign.localized_error(host.campaign.journey.last_error));return
    request_close()

func request_close() -> void:
    if _closing:return
    _closing=true
    host.sound.play("paper",-6.0)
    if on_put_back.is_valid():on_put_back.call_deferred()
    else:host._close.call_deferred()

func checkpoint_for_quit() -> bool:return true
