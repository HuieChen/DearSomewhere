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

static func show_photo(game: Control, id: String, done: Callable = Callable(), commit: Callable = Callable()) -> Control:
    if not Photos.has(id): return null
    var root: Control = game._overlay(true,.54,true)
    root.set_script(load("res://scripts/ui/kept_photo_view.gd"))
    root.configure(game,id,done,commit)
    return root

func configure(game: Control, id: String, done: Callable, commit: Callable = Callable()) -> void:
    host=game;photo_id=id;on_put_back=done;accepting=commit
    name="KeptPhotoViewer"
    set_meta("photo_id",id)
    set_meta("bag_entry_id","campaign:"+id)
    area=Control.new();area.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(area,self,Rect2(0,0,1600,900))
    _build_photo()
    _actions.get_node("PhotoTurn").grab_focus()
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

func _flip() -> void:
    if _turning or _closing:return
    _turning=true
    host.sound.play("paper",-8.0)
    var tween:=create_tween()
    tween.tween_property(print_art,"modulate:a",.25,.08)
    tween.tween_callback(func():flipped=not flipped;_build_photo())
    tween.tween_interval(.08)
    tween.tween_callback(func():
        _turning=false
        _actions.get_node("PhotoTurn").grab_focus())

func _accept() -> void:
    if _closing or _turning:return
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
