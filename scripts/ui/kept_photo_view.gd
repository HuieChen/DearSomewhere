extends Control
## The actual print stays above the current room; no postal counter backdrop.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Photos = preload("res://scripts/campaign/grandma_photos.gd")
# This one print is carried from the start. Keep its texture between bag visits.
const Childhood = preload("res://assets/authoring/grandma_photos_20261206/childhood_photo.png")
const Treatment = preload("res://scripts/ui/photo_paper.gdshader")
const Hand = preload("res://scripts/campaign/first_letter_sheet.gd")
const Handwriting = preload("res://scripts/rebuild/handwriting_effect.gd")
var host: Control
var photo_id := ""
var on_put_back: Callable
var accepting: Callable
var print_art: TextureRect
var area: Control
var flipped := false
var _turning := false
var _turn_motion: Tween
var _closing := false
var _actions: Control
var _pinned := false
var _pin_changed := false
var _pin: Button
var _clip: Control

static func place(parent: Control, id: String, bounds: Rect2) -> TextureRect:
    var path := str(Photos.info(id).get("path", ""))
    var art := UI.texture(parent, "" if path == Childhood.resource_path else path, bounds)
    if path == Childhood.resource_path: art.texture = Childhood
    art.name = "KeptPhoto_" + id
    if art.texture != null:
        var dims := art.texture.get_size()
        var fit := minf(bounds.size.x/dims.x, bounds.size.y/dims.y)
        art.size = dims*fit
        art.position = bounds.get_center()-art.size*.5
    art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    art.material = _surface_material(id)
    return art

# The numbered stub is a separate piece. The photograph itself carries
# only the left half of the impression at every viewing size.
static func turn_print(art: TextureRect, id: String, back: bool) -> void:
    (art.material as ShaderMaterial).set_shader_parameter("reverse",back)
    if id != "xanni_photo": return
    var ink := art.get_node_or_null("IndexStamp") as Control
    if ink != null:
        ink.visible = back
    elif back:
        var index: GDScript = load("res://scripts/campaign/concert_impressions.gd")
        index.stamp(art,Vector2(art.size.x-1.0,art.size.y*.5),index.EVENING,-1,art.size.y*(44.0/222.0),true)

static func place_on_surface(parent: Control, id: String, corners: PackedVector2Array) -> Polygon2D:
    var photo := Polygon2D.new()
    photo.name = "KeptPhoto_" + id
    photo.texture = load(str(Photos.info(id).get("path", ""))) as Texture2D
    var dims := photo.texture.get_size()
    photo.uv = PackedVector2Array([Vector2.ZERO, Vector2(dims.x,0), dims, Vector2(0,dims.y)])
    align_on_surface(photo,corners)
    photo.antialiased = true
    photo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    photo.material = _surface_material(id)
    parent.add_child(photo)
    return photo

static func align_on_surface(photo: Polygon2D, corners: PackedVector2Array) -> void:
    photo.position = (corners[0]+corners[1]+corners[2]+corners[3])*.25
    for i in corners.size():corners[i] -= photo.position
    photo.polygon = corners

static func _surface_material(id: String) -> ShaderMaterial:
    var material := ShaderMaterial.new()
    material.shader = Treatment
    material.set_shader_parameter("edge_wear_only",bool(Photos.info(id).get("edge_wear_only",false)))
    material.set_shader_parameter("age", float(Photos.info(id).get("age",0.0)))
    material.set_shader_parameter("paper_seed",float(id.hash()%1024)/137.0)
    return material

static func show_photo(game: Control, id: String, done: Callable = Callable(), commit: Callable = Callable()) -> Control:
    if not Photos.has(id): return null
    var root: Control = game._overlay(true,.54,true)
    root.set_script(load("res://scripts/ui/kept_photo_view.gd"))
    root.configure(game,id,done,commit)
    if id in ["departure_photo","last_photo"]:
        game.sound.play_emotional(root)
    return root

func configure(game: Control, id: String, done: Callable, commit: Callable = Callable()) -> void:
    host=game;photo_id=id;on_put_back=done;accepting=commit
    _pinned=Photos.beside_letter(game.campaign.journey.state)==id
    name="KeptPhotoViewer"
    set_meta("photo_id",id)
    set_meta("bag_entry_id","campaign:"+id)
    area=Control.new();area.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(area,self,Rect2(0,0,1600,900))
    _build_photo()
    _actions.get_node("PhotoTurn").grab_focus()
    host.sound.play("paper",-6.0)

func _build_photo() -> void:
    if is_instance_valid(print_art):
        area.remove_child(print_art)
        print_art.queue_free()
    print_art=place(area,photo_id,Rect2(240,54,1120,704))
    turn_print(print_art,photo_id,flipped)
    print_art.mouse_filter=MOUSE_FILTER_STOP
    print_art.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    print_art.gui_input.connect(func(event:InputEvent):
        if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
            print_art.accept_event()
            _flip())
    var rect:=print_art.get_rect()
    if flipped:
        var inset:=minf(rect.size.x*.12,110.0)
        var bounds:=Rect2(Vector2(inset,rect.size.y*.20),Vector2(rect.size.x-inset*2,rect.size.y*.67))
        var english:bool=host.preferences.values.language=="en"
        var words:=Photos.text(photo_id,"note",english)
        # Ink belongs to the print, so it moves/fades with the same sheet.
        var note:=UI.body(print_art,"",bounds,30 if english else 28)
        note.name="PhotoProvenance";note.scroll_active=false;note.selection_enabled=false
        var age:=float(Photos.info(photo_id).get("age",0.0))
        note.add_theme_color_override("default_color",Color("4d493f").lerp(Color("61513f"),age*.65))
        note.add_theme_font_override("normal_font",Hand.EN_HAND if english else Hand.ZH_HAND)
        note.bbcode_enabled=true
        var strokes:=Handwriting.new()
        strokes.baseline=.8;strokes.pressure=.035+age*.07
        strokes.seed_value=float(photo_id.hash()%1024)
        note.install_effect(strokes)
        note.text="[hand]"+words.replace("[","[lb]")+"[/hand]"
        note.rotation=-.009
        note.mouse_filter=MOUSE_FILTER_IGNORE
    _clip=paper_clip(print_art,flipped)
    _pin=null
    if flipped and (accepting.is_valid() or photo_id in Photos.owned(host.campaign.journey.state)):
        _pin=UI.ink_action(print_art,"",Rect2(rect.size.x-304,rect.size.y-88,274,54),_pin_photo)
        _pin.name="KeepBesideLetter"
        _pin.add_theme_font_size_override("font_size",23)
        # Both captions use the same corner and target on every print.
        # Reserve the original margins as well as the full translated label.
        _pin.clip_text=false
        _pin.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
        var width:=274.0
        for caption:String in [_clip_caption(false),_clip_caption(true)]:
            _pin.text=caption
            width=maxf(width,ceilf(_pin.get_combined_minimum_size().x)+16.0)
        _pin.size.x=minf(width,rect.size.x-60.0)
        _pin.position.x=rect.size.x-30.0-_pin.size.x
        _pin.pivot_offset=_pin.size*.5
    _refresh_clip()
    print_art.pivot_offset=print_art.size*.5
    var turn_caption:String=host._tr("翻回正面","Front") if flipped else host._tr("翻看背面","Turn over")
    if is_instance_valid(_actions):
        var turn_button:=_actions.get_node("PhotoTurn") as Button
        turn_button.text=turn_caption
        turn_button.accessibility_name=turn_caption
        area.move_child(_actions,-1)
        return
    _actions=Control.new();_actions.mouse_filter=MOUSE_FILTER_IGNORE;UI.place(_actions,area,Rect2(0,0,1600,900))
    var turn:=UI.paper_action(_actions,turn_caption,Rect2(552,787,230,52),_flip)
    turn.name="PhotoTurn"
    var put:=UI.paper_action(_actions,host._tr("放回照片","Put it away"),Rect2(810,787,238,52),_accept)
    put.name="SheetAction_0"

# The same wire sits around the same physical corner on both sides of the print.
static func paper_clip(art:Control,back:bool,ratio:=1.0)->Control:
    var wire:=Control.new()
    wire.name="LetterPhotoClip"
    wire.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(wire,art,Rect2(art.size.x-63*ratio if back else 35*ratio,-8*ratio,28,70))
    wire.scale=Vector2.ONE*ratio
    wire.rotation=.075 if back else -.075
    wire.draw.connect(func():
        var points:=PackedVector2Array([Vector2(2,10),Vector2(2,48)])
        for i in 17:points.append(Vector2(13,48)+Vector2.from_angle(PI-PI*i/16.0)*11)
        points.append(Vector2(24,10))
        for i in 17:points.append(Vector2(16,10)+Vector2.from_angle(-PI*i/16.0)*8)
        points.append(Vector2(8,42))
        for i in 17:points.append(Vector2(13,42)+Vector2.from_angle(PI-PI*i/16.0)*5)
        points.append(Vector2(18,18))
        wire.draw_polyline(points,Color("6b402d"),4.8,true)
        wire.draw_polyline(points,Color("d99a4f"),2.5,true))
    return wire

func _clip_caption(clipped:bool)->String:
    return host._tr("取下回形针","Remove the clip") if clipped else host._tr("写信时放在手边","Keep beside my letter")

func _refresh_clip()->void:
    _clip.visible=_pinned
    if is_instance_valid(_pin):
        _pin.text=_clip_caption(_pinned)
        _pin.accessibility_name=_pin.text

func _pin_photo()->void:
    if _closing or _turning:return
    var journey=host.campaign.journey
    if photo_id in Photos.owned(journey.state):
        if not Photos.place_beside_letter(journey,"" if _pinned else photo_id):
            host._show_save_problem(host.campaign.localized_error(journey.last_error))
            return
        host._clear_save_problem()
    else:
        # The attic print and Rae's offer are not owned until Put away succeeds.
        _pin_changed=not _pin_changed
    _pinned=not _pinned
    _refresh_clip()
    host.sound.play("paper",-8.0)

func _flip() -> void:
    if _turning or _closing:return
    _turning=true
    host.sound.play("paper",-8.0)
    _turn_motion=create_tween().set_trans(Tween.TRANS_SINE)
    _turn_motion.tween_property(print_art,"scale:x",.035,.11).set_ease(Tween.EASE_IN)
    _turn_motion.tween_callback(func():
        flipped=not flipped
        _build_photo()
        print_art.scale.x=.035)
    _turn_motion.tween_method(func(width:float):print_art.scale.x=width,.035,1.0,.13).set_ease(Tween.EASE_OUT)
    _turn_motion.tween_callback(func():_turning=false)

func _accept() -> void:
    if _closing or _turning:return
    if accepting.is_valid():
        var journey=host.campaign.journey
        var ok:bool=Photos.place_beside_letter(journey,photo_id,accepting) if _pin_changed else accepting.call()
        if not ok:
            host._show_save_problem(host.campaign.localized_error(journey.last_error))
            return
        host._clear_save_problem()
    request_close()

func request_close() -> void:
    if _closing:return
    _closing=true
    if _turn_motion: _turn_motion.kill()
    host.sound.play("paper",-6.0)
    if on_put_back.is_valid():on_put_back.call_deferred()
    else:host._close.call_deferred()

func checkpoint_for_quit() -> bool:return true
