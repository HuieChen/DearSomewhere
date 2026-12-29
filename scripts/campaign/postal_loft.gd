extends Control
const Dialogue = preload("res://scripts/rebuild/scene_dialogue.gd")
## Interaction areas over the authored 1600 x 900 room composition.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Photos = preload("res://scripts/campaign/grandma_photos.gd")
const Spread=preload("res://scripts/campaign/photo_spread.gd")
const Table=preload("res://scripts/campaign/loft_table.gd")
const PhotoView = preload("res://scripts/ui/kept_photo_view.gd")
const Art = preload("res://scripts/campaign/campaign_art.gd")
const KeepsakeWords = preload("res://scripts/campaign/heirloom_words.gd")
const Mail = preload("res://scripts/campaign/authored_mail.gd")
const ROOM := Rect2(0, 0, 1600, 900)
# Room coordinates of the pillows, duvet and footboard in LoftArtwork.
# Avoid extending Rest onto the bedside table, the photo pile or the rug.
const BED := Rect2(380, 264, 594, 504)
const BED_EDGE := [
    Vector2(550,292), Vector2(695,268), Vector2(866,282), Vector2(866,359),
    Vector2(900,380), Vector2(970,595), Vector2(949,702), Vector2(897,727),
    Vector2(605,765), Vector2(510,731), Vector2(415,703), Vector2(385,602),
    Vector2(473,435), Vector2(505,420), Vector2(532,368), Vector2(578,360)
]
const NOTEBOOK := Rect2(69, 327, 186, 73)
const OBJECTS := [
    [Rect2(1132, 322, 100, 67), Rect2(1341, 147, 41, 62)],
    [NOTEBOOK, Rect2(1355, 244, 46, 61)],
    [Rect2(1113, 355, 39, 35), Rect2(1410, 167, 56, 104)],
    [Rect2(1165, 377, 102, 68), Rect2(1189, 384, 48, 32)],
    []
]
const PHOTO_PLANES := {
    "childhood_photo": [Vector2(366,186),Vector2(484,183),Vector2(486,253),Vector2(367,257)],
    "young_photo": Rect2(1115,352,74,32),
    "departure_photo": [Vector2(188,405),Vector2(259,395),Vector2(239,421),Vector2(171,433)],
    "rae_photo": Rect2(1115,389,50,21)
}
# Open book and the stack just below it in the original painting. The rug
# between the pages and the footboard isn't a second way to go to sleep.
const ALBUM_EDGE := [
    Vector2(204,789), Vector2(268,777), Vector2(264,751), Vector2(340,724),
    Vector2(418,720), Vector2(462,739), Vector2(514,763), Vector2(506,774),
    Vector2(454,788), Vector2(499,841), Vector2(492,855), Vector2(326,868),
    Vector2(212,881)
]

var controller: Node
var lifting_photo := false
var hinted_target: RoomTarget
var hint_time := 0.0
var evening_complete := false
var evening_items: Dictionary[int, Button] = {}
var album: RoomTarget
# Positions in the 1600 × 900 room. The drawer fronts and the long
# edge of the writing desk define one plane for all the loose stock.
const SELF_LETTERS := Rect2(1198,346,54,20)
const UNSIGNED_LETTERS := Rect2(983,393,73,19)
const LAST_LETTER := Rect2(958,359,54,21)
const WRITING_PAPER := Rect2(1069,393,36,18)

static func desk_plane(item:Rect2)->PackedVector2Array:
    var across:=Vector2(1,-.019)*item.size.x
    var towards:=Vector2(.51,1)*item.size.y
    var far:=item.position
    return PackedVector2Array([far,far+across,far+across+towards,far+towards])

static func photo_plane(id:String)->PackedVector2Array:
    if PHOTO_PLANES[id] is Rect2:return desk_plane(PHOTO_PLANES[id])
    return PackedVector2Array(PHOTO_PLANES[id])

static func shade_paper(art:Polygon2D,clock_minute:int)->void:
    const Light=preload("res://scripts/rebuild/room_light.gd")
    art.self_modulate=Light.color_at(clock_minute,Light.ROOM_COLORS)
    var shade:=Polygon2D.new()
    shade.name="ContactShadow"
    shade.polygon=art.polygon
    shade.position=Vector2(0,1.4)
    shade.antialiased=true
    shade.show_behind_parent=true
    shade.color=Color("321b1460")
    art.add_child(shade)

func _desk_tint(art:Polygon2D)->void:
    shade_paper(art,int(controller.host.core.state.minute))

# Photographs and loose letters supply their own drawn vertices. Baked props
# have no separate silhouette, so their target is a small glint on the painting.
# A slip is only 11 px high on a 960-pixel-wide window. Give fingers and
# the mouse some leeway without enlarging the visible paper. Added
# after the bed so grabbing the slip can never also start the next day.
class PillowNote extends TextureButton:
    func _has_point(point:Vector2)->bool:
        return Rect2(Vector2.ZERO,size).grow(14).has_point(point)

# A little of the bedside lamp falls across the actual pillow. The light
# has no text, outline or hit area. The whole painted bed remains usable.
class PillowLight extends Node2D:
    var warmth := 0.0
    var shade := GradientTexture2D.new()

    func _ready() -> void:
        var falloff := Gradient.new()
        falloff.offsets=PackedFloat32Array([0,.34,1])
        falloff.colors=PackedColorArray([Color("ffcd83"),Color("ffaf545e"),Color("ff963100")])
        shade.gradient=falloff
        shade.width=256
        shade.height=128
        shade.fill=GradientTexture2D.FILL_RADIAL
        shade.fill_from=Vector2(.5,.5)
        shade.fill_to=Vector2(1,.5)
        var light:=CanvasItemMaterial.new()
        light.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
        material=light
        position=Vector2(704,363)-BED.position

    func present(button: BaseButton, amount: float, elapsed: float, delta: float) -> void:
        # One soft brightening as the night task arrives, then settle.
        var strength := .15+.12*(1.0-smoothstep(1.15,1.85,elapsed))
        if button.has_focus(true):strength+=.025
        if button.is_hovered():strength=.34
        if button.get_draw_mode()==BaseButton.DRAW_PRESSED:strength=.09
        warmth=move_toward(warmth,strength,delta*1.65)
        modulate.a=amount*warmth

    func _draw() -> void:
        draw_texture_rect(shade,Rect2(-216,-119,432,238),false)
        draw_texture_rect(shade,Rect2(-260,-43,476,283),false,Color(1,1,1,.47))

class RoomTarget extends Button:
    var cue: CanvasItem
    var narrow_gap := false
    var sheet: Polygon2D
    var outline := PackedVector2Array()
    var hint := 0.0:
        set(value):
            hint=value
            refresh_cue()

    func refresh_cue() -> void:
        if cue is PillowLight:
            # Hover and the automatic return of focus must not reveal the light early.
            cue.visible = hint > 0.0
        elif is_instance_valid(cue):
            cue.modulate.a = 1.0 if is_hovered() or has_focus() else hint
            if cue is Glint:
                if narrow_gap:
                    cue.modulate.a=minf(1.0,cue.modulate.a*1.5)
                    cue.scale=Vector2.ONE*(.78+.28*hint)
                else:
                    cue.scale=Vector2.ONE*(1.0+.65*hint)

    func _has_point(point: Vector2) -> bool:
        if not outline.is_empty():return Geometry2D.is_point_in_polygon(point,outline)
        if not is_instance_valid(sheet):return Rect2(Vector2.ZERO,size).has_point(point)
        var local:=sheet.to_local(get_global_transform()*point)
        if Geometry2D.is_point_in_polygon(local,sheet.polygon):return true
        # Keep a narrow margin for thin paper, not the empty corners of its box.
        for i in sheet.polygon.size():
            var nearest:=Geometry2D.get_closest_point_to_segment(local,sheet.polygon[i-1],sheet.polygon[i])
            if local.distance_squared_to(nearest)<=16.0:return true
        return false

class Glint extends Node2D:
    func _draw() -> void:
        var star := PackedVector2Array([Vector2(0,-10),Vector2(3,-3),Vector2(10,0),Vector2(3,3),Vector2(0,10),Vector2(-3,3),Vector2(-10,0),Vector2(-3,-3)])
        draw_colored_polygon(star,Color("fff0cf"))
        star.append(star[0])
        draw_polyline(star,Color("744b31"),2.8,true)
        draw_circle(Vector2.ZERO,2.2,Color("d5994d"),true,-1,true)

static func _album_print(state:Dictionary)->String:
    # A deliberate choice travels with Anne, including an old save. Otherwise
    # show a print from town which doesn't already occupy the wall or desk.
    var owned:=Photos.owned(state)
    var chosen:Variant=state.get("flags",{}).get("writing_photo")
    if chosen is String and chosen in owned:return chosen
    for id:String in ["last_photo","maya_photo","food_truck_photo","theo_photo","xanni_photo"]:
        if id in owned:return id
    return ""

static func passage_images(journey)->Array[String]:
    var result:Array[String]=[str(Art.get_binding("loft_background"))]
    # Anne already owns her childhood photo before she gets the key.
    if not journey.state.get("evidence",{}).has("attic_key"):return result
    for night in mini(4,journey.attic_unlocked_day()):
        for object:Dictionary in journey.catalog.nights[night].objects:
            if object.has("manuscript") or not object.has("photo"):continue
            var path:=str(Photos.info(object.photo).get("path",""))
            if not path.is_empty() and not path in result:result.append(path)
    # The sorting box draws every acquired print, including the one in
    # the album. Let the existing passage keep them until the room takes over.
    for id:String in Photos.owned(journey.state):
        var path:=str(Photos.info(id).get("path",""))
        if not path.is_empty() and path not in result:result.append(path)
    return result

func configure(value: Node) -> void:
    controller = value
    name = "PostalSecondFloor"
    mouse_filter = MOUSE_FILTER_STOP
    var background := UI.texture(self, str(Art.get_binding("loft_background")), ROOM)
    background.name = "LoftArtwork"
    preload("res://scripts/rebuild/room_light.gd").attach(background,"postal_loft",int(controller.host.core.state.minute))
    background.mouse_filter = MOUSE_FILTER_IGNORE

    # The actual case stays beside the desk even after it has been discovered.
    # The toolbar is a shortcut, not a replacement for the object in the room.
    var suitcase:=TextureButton.new()
    suitcase.name="LoftKeepsakeCase"
    suitcase.texture_normal=preload("res://assets/authoring/heirloom/suitcase.png")
    suitcase.ignore_texture_size=true
    suitcase.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    suitcase.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    suitcase.tooltip_text=controller.host._tr("外婆的遗物箱","Grandma’s keepsake box")
    suitcase.accessibility_name=suitcase.tooltip_text
    UI.place(suitcase,self,Rect2(1302,567,149,148))
    suitcase.pressed.connect(func():
        if not KeepsakeWords.collected(controller.journey):
            var saved:=KeepsakeWords.read(controller.journey)
            saved.collected=true
            if not KeepsakeWords.write(controller.journey,saved):
                controller.host._show_save_problem(controller.localized_error(controller.journey.last_error))
                return
            controller.host._clear_save_problem()
        controller.host.sound.play("paper")
        preload("res://scripts/campaign/heirloom_box.gd").show_box(controller.host))

    var down := UI.paper_action(self, controller.host._tr("▼ 一楼", "▼ Downstairs"),
            Rect2(1350, 811, 200, 52), controller.go_downstairs)
    down.name = "LoftDownstairs"

    # Leave the painted striped envelope, anonymous bundle and photographs accessible.
    if not controller.journey.state.events.somewhere.done:
        var corners:=desk_plane(WRITING_PAPER)
        var stationery:=Polygon2D.new()
        var stock:=preload("res://scripts/campaign/task_slip.gd").texture("plain")
        stationery.texture=stock
        stationery.polygon=corners
        var extent:=stock.get_size()
        stationery.uv=PackedVector2Array([Vector2.ZERO,Vector2(extent.x,0),extent,Vector2(0,extent.y)])
        add_child(stationery)
        stationery.name="AnneStationeryArt"
        _desk_tint(stationery)
        var label:String=controller.host._tr("Anne 的信纸","Anne’s stationery")
        var target:=_hotspot("PersonalStationery",label,_bounds(corners).grow(4),
            func():preload("res://scripts/campaign/personal_sheet.gd").open(controller),stationery)
        target.tooltip_text=label
    # The striped envelope and the pale papers beside it are part of the original desk painting.
    if controller.journey.state.evidence.has("notebook"):
        _hotspot("AtticFirstLetter",controller.host._tr("给 Anne · 外婆","For Anne · Grandma"),Rect2(1018,348,91,46),
            func():preload("res://scripts/campaign/kept_letter_viewer.gd").show_grandma(controller.host))
    if controller.journey.state.flags.get("last_letter_place","")=="attic":
        var corners := desk_plane(LAST_LETTER)
        var letter_bounds := _bounds(corners)
        var letter := Mail.ordinary_on_surface(self,corners,2)
        _desk_tint(letter)
        _hotspot("AtticKeptLetter",controller.host._tr("外婆的最后一封信","Grandma’s last letter"),letter_bounds,func():
            preload("res://scripts/campaign/kept_letter_viewer.gd").show_grandma(controller.host,"last_letter")
            if is_instance_valid(controller.host.modal):
                letter.hide()
                controller.host.modal.tree_exited.connect(letter.show,CONNECT_ONE_SHOT),letter)
    var day: int = controller.journey.state.day
    if day < 5:
        var rest := _hotspot("CampaignSleep", controller.host._tr("休息", "Rest"), BED, _rest)
        for vertex:Vector2 in BED_EDGE:rest.outline.append(vertex-BED.position)
    if day>=4 and "Rest" not in KeepsakeWords.read(controller.journey).words:
        # A corner of the real slip protrudes below the spotted pillow.
        var corner:=PillowNote.new()
        corner.name="PillowSlip"
        corner.texture_normal=preload("res://scripts/campaign/task_slip.gd").texture("rows")
        corner.ignore_texture_size=true
        corner.stretch_mode=TextureButton.STRETCH_SCALE
        corner.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
        corner.mouse_default_cursor_shape=CURSOR_POINTING_HAND
        corner.accessibility_name=controller.host._tr("收起枕下的字条","Take the slip beneath the pillow")
        corner.set_meta("owns_interaction_feedback",true)
        UI.place(corner,self,Rect2(769,390,58,18))
        corner.rotation=-.12
        corner.pressed.connect(func():
            if not corner.disabled and KeepsakeWords.earn(controller,"Rest","pillow"):
                corner.disabled=true
                corner.queue_free())
    # The childhood print travelled with Anne. It is already in the bag,
    # and has a permanent place in the room, independent of nightly gates.
    _photo_on_surface("AtticChildhoodPhoto",controller.host._tr("小时候的我们","When I was little"),"childhood_photo")
    # The prints on the floor open the collection without leaving the loft.
    album=_hotspot("JournalPhotographs",controller.host._tr("翻看照片","Look through the photographs"),_bounds(PackedVector2Array(ALBUM_EDGE)),
        func():preload("res://scripts/ui/kept_photo_collection.gd").show_collection(controller.host))
    for point:Vector2 in ALBUM_EDGE:album.outline.append(point-album.position)
    _refresh_album()
    var stack:=TextureButton.new()
    stack.name="SortPrints"
    stack.texture_normal=Table.BoxArt
    stack.ignore_texture_size=true
    stack.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    stack.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    stack.tooltip_text=controller.host._tr("取出照片，在桌上摆一摆","Take out the photographs and arrange them")
    stack.accessibility_name=stack.tooltip_text
    UI.place(stack,self,Rect2(1007,708,181,119))
    stack.pressed.connect(func():
        if not controller.host.busy and not is_instance_valid(controller.host.modal):Table.open(controller.host))
    _refresh_placed()
    controller.host.child_exiting_tree.connect(_on_viewer_leaving)
    if day>=3 and controller.journey.available("anonymous") and not controller.journey.state.events.anonymous.done:
        var corners := desk_plane(UNSIGNED_LETTERS)
        var bundle := _bounds(corners)
        var unsigned:=_stack_on_surface(corners)
        _hotspot("AtticUnsignedLetters",controller.host._tr("三封无署名的信","Three unsigned letters"),bundle.grow(6),func():
            if not controller.journey.select("anonymous"):
                controller.host._show_save_problem(controller.localized_error(controller.journey.last_error))
                return
            controller.host._change_scene(controller.return_from_loft.bind(true)),unsigned.back())
    if controller.journey.available("future_self") and controller.journey.state.evidence.has("attic_key"):
        var corners := desk_plane(SELF_LETTERS)
        var letters := _letter("AtticSelfLetters","future_self",corners,controller.host._tr("给将来的我","For my future self"))
        if day==3: evening_items[0]=letters
    var unlocked:int=controller.journey.attic_unlocked_day()
    for night in range(1,mini(4,unlocked)+1):
        var objects:Array=controller.journey.catalog.nights[night-1].objects
        for i in objects.size():
            var object:Dictionary=objects[i]
            if object.has("manuscript"):continue
            var title:String=controller.host._tr(str(object.title),str(object.get("title_en",object.title)))
            var bounds:Rect2=OBJECTS[night-1][i]
            var id:String="AtticObject_"+str(i) if night==day else "AtticPast_%d_%d"%[night,i]
            var photo_id:String=object.get("photo","")
            if not photo_id.is_empty():
                _photo_on_surface(id,title,photo_id,i,night)
            else:
                var reading:String=controller.host._tr(str(object.text),str(object.get("text_en",object.text)))
                var item := _hotspot(id,title,bounds,_read.bind(title,reading,i,night,bounds))
                if night==4 and i==1:
                    # The chair hides part of the gap. Keep a forgiving hit
                    # area but centre the glint on visible wood by the print.
                    item.narrow_gap=true
                    (item.cue as Glint).position=Vector2(1194,390)-bounds.position
                    item.refresh_cue()
                if night==day: evening_items[i]=item
    evening_complete = controller.journey.day_complete()
    set_process((evening_complete and day < 5) or _pending_manuscript())

var _placed_rows:Array=[]

func _refresh_placed()->void:
    if not is_inside_tree():return
    var rows:=Spread.layout(controller.journey.state)
    if rows==_placed_rows:return
    _placed_rows=rows
    Spread.arrange_on_wall(self,controller.journey.state)
    var box:=get_node("SortPrints") as TextureButton
    var prints:=rows.filter(func(row:Dictionary)->bool:return row.box)
    # Key by the print, not its slot. A newly earned print may go below
    # one already in the box. Leave the button's own accent alone.
    var previous:Dictionary={}
    for child in box.get_children():
        if child is Polygon2D and child.has_meta("photo_id"):
            previous[child.get_meta("photo_id")]=child
    for i in prints.size():
        var row:Dictionary=prints[i]
        var left:=21.0+(i%3)*34.0
        var y:=59-(i%3)*4
        var corners:=PackedVector2Array([Vector2(left,y),Vector2(left+64,y-2),Vector2(left+69,80),Vector2(left+4,80)])
        var card:=previous.get(row.id) as Polygon2D
        if card==null:
            card=PhotoView.place_on_surface(box,row.id,corners)
            card.set_meta("photo_id",row.id)
        else:
            previous.erase(row.id)
            PhotoView.align_on_surface(card,corners)
        box.move_child(card,i)
        (card.material as ShaderMaterial).set_shader_parameter("reverse",row.back)
    for sheet:Polygon2D in previous.values():sheet.free()

func _on_viewer_leaving(child:Node)->void:
    # Covers a pin changed from the satchel too. The pending attic print is
    # not owned until its save succeeds. Never copy the viewer's draft state.
    if child.name in [&"KeptPhotoViewer",&"LoftSorting"]:
        _refresh_album.call_deferred()
        _refresh_placed.call_deferred()

func _refresh_album()->void:
    if not is_inside_tree():return
    var state:Dictionary=controller.journey.state
    var id:=_album_print(state)
    var clipped:bool=not id.is_empty() and state.flags.get("writing_photo")==id
    if is_instance_valid(album.sheet):
        if album.sheet.get_meta("photo_id")==id and album.sheet.has_node("Wire")==clipped:return
        album.sheet.free()
    var glint:=album.get_node("ObjectGlint") as Glint
    glint.visible=id.is_empty()
    if id.is_empty():
        album.cue=glint
        album.refresh_cue()
        return
    # Fit both portrait and landscape originals to the left-hand leaf.
    var source:=load(str(Photos.info(id).path)) as Texture2D
    var dims:=source.get_size()
    var fit:=minf(84.0/dims.x,71.0/dims.y)
    var right:=Vector2(1,-.215)*dims.x*fit*.5
    var down:=Vector2(.42,.88)*dims.y*fit*.5
    var middle:=Vector2(326,774)
    var corners:=PackedVector2Array([middle-right-down,middle+right-down,middle+right+down,middle-right+down])
    var photo:=PhotoView.place_on_surface(self,id,corners)
    photo.name="OpenAlbumPrint"
    photo.set_meta("photo_id",id)
    _desk_tint(photo)
    if clipped:
        var top:=Control.new()
        top.name="Wire"
        top.mouse_filter=MOUSE_FILTER_IGNORE
        UI.place(top,photo,Rect2(photo.polygon[0],dims*fit))
        top.rotation=right.angle()
        PhotoView.paper_clip(top,false,.20)
    _sheet_edge(album,photo)
    album.refresh_cue()

func _stack_on_surface(corners: PackedVector2Array) -> Array[Polygon2D]:
    var stack: Array[Polygon2D] = []
    for age: int in [2,1,0]:
        var edge := corners.duplicate()
        for i: int in edge.size(): edge[i] += Vector2(-age*1.45,age*.82)
        stack.append(Mail.ordinary_on_surface(self,edge,age))
        _desk_tint(stack.back())
    return stack

func _bounds(corners: PackedVector2Array) -> Rect2:
    var bounds := Rect2(corners[0],Vector2.ZERO)
    for corner: Vector2 in corners: bounds = bounds.expand(corner)
    return bounds

func _letter(id:String,event_id:String,corners:PackedVector2Array,title:String)->Button:
    var stack := _stack_on_surface(corners)
    return _hotspot(id,title,_bounds(corners).grow(4),func():
        controller._show_manuscript(event_id)
        if is_instance_valid(controller.host.modal):
            for art: Polygon2D in stack:
                art.hide()
                controller.host.modal.tree_exited.connect(art.show,CONNECT_ONE_SHOT),stack.back())

func _photo_on_surface(hotspot_id: String, title: String, id: String, index := -1, night := -1) -> void:
    var corners := photo_plane(id)
    var bounds := Rect2(corners[0],Vector2.ZERO)
    for corner in corners:bounds = bounds.expand(corner)
    var photo := PhotoView.place_on_surface(self,id,corners.duplicate())
    if PHOTO_PLANES[id] is Rect2:_desk_tint(photo)
    var rest := photo.position
    var button := _hotspot(hotspot_id,title,bounds.grow(5),func():
        if lifting_photo or is_instance_valid(controller.host.modal):return
        lifting_photo = true
        photo.z_index = 2
        var lift := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        lift.tween_property(photo,"position",rest-Vector2(0,25),.17)
        lift.chain().tween_callback(func():
            lifting_photo = false
            if is_instance_valid(controller.host.modal):
                photo.position=rest;photo.scale=Vector2.ONE;photo.z_index=0
                return
            var viewer:Control
            if index<0:
                viewer=PhotoView.show_photo(controller.host,id)
            else:
                viewer=PhotoView.show_photo(controller.host,id,
                    controller.host._close,
                    func():return controller.journey.inspect_attic(index,night))
            if not is_instance_valid(viewer):
                photo.position=rest
                photo.z_index=0
                return
            _follow_put_back(viewer,index,night)
            photo.hide()
            viewer.tree_exited.connect(func():
                if not is_instance_valid(photo):return
                photo.set_meta("resting_after_view",true)
                photo.position=rest;photo.scale=Vector2.ONE;photo.z_index=0;photo.show(),CONNECT_ONE_SHOT)),photo)
    button.set_meta("owns_interaction_feedback",true)
    button.tooltip_text = ""
    button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    var settle_photo := func():
        if not lifting_photo and not photo.has_meta("resting_after_view"):
            photo.position = rest-Vector2(0,5) if button.has_focus() or button.is_hovered() else rest
    var leave_photo := func():
        if photo.has_meta("resting_after_view"):
            photo.remove_meta("resting_after_view")
        else:
            settle_photo.call()
    button.mouse_entered.connect(settle_photo)
    button.focus_entered.connect(settle_photo)
    button.mouse_exited.connect(leave_photo)
    button.focus_exited.connect(leave_photo)
    if index >= 0 and night == int(controller.journey.state.day):
        evening_items[index]=button

func _pending_manuscript() -> bool:
    return not evening_complete and is_instance_valid(get_node_or_null("AtticSelfLetters")) and controller.journey.token() in ["future_self:0","future_self:1"]

func _process(delta: float) -> void:
    if controller==null:return
    # Let the pillow light recede with the room, even on a quick click.
    if controller.host.busy and is_instance_valid(hinted_target) and hinted_target.cue is PillowLight:
        hinted_target.hint=move_toward(hinted_target.hint,0.0,delta*5.0)
        hinted_target.cue.modulate.a=hinted_target.hint*(hinted_target.cue as PillowLight).warmth
        if hinted_target.hint>0.0:return
    var candidate: RoomTarget
    if not is_instance_valid(controller.host.modal) and not lifting_photo and not controller.host.busy:
        if _pending_manuscript():
            candidate=get_node_or_null("AtticSelfLetters") as RoomTarget
        elif evening_complete:
            var index:int=controller.journey.next_evening_object()
            if index>=0:
                candidate=evening_items.get(index)
            else:
                candidate=get_node_or_null("CampaignSleep") as RoomTarget
                if candidate!=hinted_target and not controller.journey.can_sleep():candidate=null
    if candidate!=hinted_target:
        if is_instance_valid(hinted_target):hinted_target.hint=0.0
        hinted_target=candidate
        if candidate!=null and candidate.cue is PillowLight:
            candidate.accessibility_name=controller.evening_lead(controller.host.preferences.values.language=="en")
        hint_time=0.0
    if not is_instance_valid(hinted_target):return
    hint_time+=delta
    # Let the previous task tick first. The lamp then steadies.
    if hinted_target.cue is PillowLight:
        var light := hinted_target.cue as PillowLight
        hinted_target.hint = smoothstep(.69,1.14,hint_time)
        light.present(hinted_target,hinted_target.hint,hint_time,delta)
        return
    # One quiet return point on the next keepsake.
    var fade:=clampf((hint_time-.55)/.35,0.0,1.0)
    hinted_target.hint=fade*(.59+.16*sin(hint_time*TAU/3.0))

func _sheet_edge(button:RoomTarget,art:Polygon2D)->void:
    button.sheet=art
    var edge := Line2D.new()
    edge.name = "ObjectEdge"
    edge.points = art.polygon
    edge.closed = true
    edge.antialiased = true
    edge.width = 2
    edge.default_color = Color("ffefd1")
    art.add_child(edge)
    button.cue = edge

func _hotspot(id: String, title: String, bounds: Rect2, action: Callable, art: Polygon2D=null) -> RoomTarget:
    var button := RoomTarget.new()
    button.name = id
    button.accessibility_name = title
    button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    for state in ["normal", "pressed", "hover", "hover_pressed"]:
        button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
    button.set_meta("owns_interaction_feedback",true)
    button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    UI.place(button, self, bounds)
    if art != null:
        _sheet_edge(button,art)
    elif id == "CampaignSleep":
        var light := PillowLight.new()
        light.name = "PillowLight"
        button.add_child(light)
        button.cue = light
    else:
        var glint := Glint.new()
        glint.name = "ObjectGlint"
        glint.position = bounds.size * .5
        button.add_child(glint)
        button.cue = glint
    button.refresh_cue()
    for event: Signal in [button.mouse_entered,button.mouse_exited,button.focus_entered,button.focus_exited]:
        event.connect(button.refresh_cue)
    button.pressed.connect(action)
    return button

func _read(title: String, reading: String, index: int, night: int, bounds: Rect2) -> void:
    var root: Control = controller.host._overlay(false,0.0)
    root.set_script(preload("res://scripts/campaign/attic_object_view.gd"))
    root.controller=controller
    root.object_index=index
    root.night=night
    _follow_put_back(root,index,night)
    root.name = "LoftObjectView"
    root.clip_contents = true
    var zoom:=1.85
    var corner:=focus_desk(root,bounds.get_center(),zoom,330)
    # Anne's own words stay with the object she is holding, in the usual dialogue paper.
    var frame := Dialogue.PAPER_RECT
    Dialogue.paper_art(root)
    var speaker_at := Dialogue.paper_point(frame,Dialogue.SPEAKER_CENTER)
    var speaker := UI.label(root,"Anne",Rect2(speaker_at-Vector2(62,17),Vector2(124,34)),23)
    speaker.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    var body_at := Dialogue.paper_point(frame,Vector2(250,198))
    var words := UI.body(root,reading,Rect2(body_at,Vector2(824,149)),27)
    words.name="AtticReflection"
    words.scroll_active=false
    words.selection_enabled=false
    words.mouse_filter=MOUSE_FILTER_IGNORE
    preload("res://scripts/rebuild/character_handwriting.gd").apply(words,speaker,"Anne",reading)
    var put_back: String = controller.host._tr("放回原处","Put it back")
    var object := Button.new()
    object.name="SheetAction_0"
    object.accessibility_name=title+" · "+put_back
    object.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    preload("res://scripts/campaign/daily_mail_desk.gd").bare(object)
    # Keep the put-back target focusable without painting its hit box over the room.
    object.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    object.set_meta("feedback_light",Rect2(Vector2.ZERO,bounds.size*zoom+Vector2(36,36)))
    # The empty place beside Rae has no object to highlight. The paper's
    # arrow and close button keep their normal feedback.
    if night==4 and index==1:object.set_meta("owns_interaction_feedback",true)
    UI.place(object,root,Rect2(bounds.position*zoom+corner,bounds.size*zoom).grow(18))
    object.pressed.connect(root.request_close)
    object.grab_focus()
    # The original dialogue paper already has a downward arrow. It must
    # return this object through the same save gate as the room and the ×.
    var next_at := Dialogue.paper_point(frame,Dialogue.CONTINUE_CENTER)
    var advance := Button.new()
    advance.name = "ReturnAtticObject"
    advance.accessibility_name = put_back
    advance.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    preload("res://scripts/campaign/daily_mail_desk.gd").bare(advance)
    UI.place(advance,root,Rect2(next_at-Vector2(65,31),Vector2(130,62)))
    advance.pressed.connect(root.request_close)
    var close_at := Dialogue.paper_point(frame,Dialogue.CLOSE_CENTER)
    var close := UI.button(root,"×",Rect2(close_at-Vector2(24,23),Vector2(48,46)),root.request_close)
    close.name="CloseAtticObject"
    preload("res://scripts/campaign/daily_mail_desk.gd").bare(close)
    close.accessibility_name=controller.host._tr("回到房间","Back to the room")
    controller.host.sound.play("paper")

func focus_desk(root:Control,point:Vector2,zoom:float,screen_y:float)->Vector2:
    # Look closer at the room itself. In particular, the space next to Rae
    # only makes sense if her print is still lying where Anne put it down.
    # The pillow tab and room hit areas belong to the wide shot. A glint
    # follows its button, but a print's focus edge lives on the artwork.
    var hidden:Array[CanvasItem]=[]
    for target in get_children():
        if target is RoomTarget and target.cue is Line2D and target.cue.visible:
            hidden.append(target.cue)
        if (target is RoomTarget or target is PillowNote or target==$LoftDownstairs) and target.visible:
            hidden.append(target)
    for item in hidden:item.hide()
    var corner := Vector2(800,screen_y)-point*zoom
    corner = corner.clamp(ROOM.size*(1.0-zoom),Vector2.ZERO)
    var motion := root.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_property(self,"scale",Vector2.ONE*zoom,.34)
    motion.parallel().tween_property(self,"position",corner,.34)
    root.tree_exiting.connect(_restore_loft.bind(motion,hidden,position,scale),CONNECT_ONE_SHOT)
    return corner

func _restore_loft(motion:Tween,hidden:Array[CanvasItem],rest:Vector2,ratio:Vector2)->void:
    # Escape can arrive on the very first frame of the zoom.
    if motion.is_valid():motion.kill()
    position=rest
    scale=ratio
    for item in hidden:
        if is_instance_valid(item):item.show()

func _follow_put_back(viewer:Control,index:int,night:int)->void:
    if evening_complete and night==int(controller.journey.state.day) and index>=0 and index not in controller.journey.state.attic.get(str(night),[]):
        viewer.tree_exited.connect(_after_put_back.bind(index,night),CONNECT_ONE_SHOT|CONNECT_DEFERRED)

func _after_put_back(index:int,night:int)->void:
    if not is_inside_tree() or index not in controller.journey.state.attic.get(str(night),[]):return
    controller._refresh_task_caption()
    _focus_next_evening_item()

func _rest() -> void:
    if controller.journey.can_sleep():
        controller._sleep()
    else:
        controller._talk({"speaker":"Anne","ambient":true,"turns":[{
            "speaker":"Anne",
            "zh":controller.evening_lead(false) if evening_complete else "等等，今天的信还没送完。",
            "en":controller.evening_lead(true) if evening_complete else "Wait, I haven’t finished my rounds yet."
        }]},Callable(),true)
        controller.host.modal.tree_exited.connect(_focus_next_evening_item,CONNECT_ONE_SHOT|CONNECT_DEFERRED)

func _focus_next_evening_item()->void:
    if not is_inside_tree() or is_instance_valid(controller.host.modal):return
    # ModalFocus restores the room's controls in its next process callback.
    await get_tree().process_frame
    _apply_evening_focus.call_deferred()

func _apply_evening_focus()->void:
    if not is_inside_tree() or is_instance_valid(controller.host.modal):return
    if controller.journey.day_complete():
        var index:int=controller.journey.next_evening_object()
        var item:Button=evening_items.get(index) if index>=0 else get_node_or_null("CampaignSleep")
        if item!=null:
            item.focus_mode=Control.FOCUS_ALL
            item.grab_focus()
    else:
        var down:=get_node("LoftDownstairs") as Button
        down.focus_mode=Control.FOCUS_ALL
        down.grab_focus()
