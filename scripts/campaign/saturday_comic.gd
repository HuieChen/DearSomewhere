extends Control
## Saturday holds up one sheet. Its panels share the town's actual drawings.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const CardInk := preload("res://scripts/campaign/music_card_ink.gd")
const NOTICE := "res://assets/authoring/truck_wildlife/notice_at_noon.png"
const TRUCK := "res://assets/authoring/streets_20261101/community_noon.png"
const GULL := "res://assets/authoring/paper_comic_20261213/gull.png"
const CHEF := "res://assets/authoring/cast_20261105/chef_chibi.png"
const ROOM := "res://assets/authoring/food_truck_20261206/room.webp"
const COUNTER := "res://assets/authoring/food_truck_20261206/counter.webp"
const KETCHUP := "res://assets/authoring/food_truck_20261206/ketchup.webp"
const PANEL_ART := [GULL, CHEF, NOTICE, COUNTER, ROOM, KETCHUP]
const STASH := preload("res://assets/food_stash/stash_objects.png")
const PAGE := Rect2(182, 38, 1236, 824)
const PRINT := Vector2(1536, 1024)
const PANEL := Vector2(750, 494)
const STREET_CROP := Rect2i(7448, 0, 1112, 640)
const WINDOW := Rect2(490, 244, 306, 202)

signal paper_handled(kind: String)
var _done: Callable

# The strip uses a small print of the kitchen; the walk-in room and the
# closing reel must never take that print in place of the full painting.
const KITCHEN_CROP := Rect2i(0, 0, 2560, 1440)
static func _region(path:String) -> Rect2i:
    if path == TRUCK: return STREET_CROP
    if path == ROOM: return KITCHEN_CROP
    return Rect2i()

# The 110 px posts are the only part enlarged beyond the next mip.
# Keep their native samples, with a border for the same linear filter.
const POST := Rect2i(463, 292, 110, 488)
const POST_PAD := Rect2i(432, 256, 176, 560)
static func _kitchen_mip(page:Image) -> Image:
    var metal := page.get_region(POST_PAD)
    Bitmap.prepare_mipmaps(metal)
    Bitmap.prepare_mipmaps(page)
    page.shrink_x2()
    page.set_meta("window_posts", metal)
    return null

static func _printed_layer(image:Image, path:String) -> Texture2D:
    var result := ImageTexture.create_from_image(image)
    if path == ROOM and image.get_size() == KITCHEN_CROP.size / 2:
        result.set_size_override(KITCHEN_CROP.size)
        result.set_meta("window_posts", ImageTexture.create_from_image(image.get_meta("window_posts")))
    return result

static func prepare(stock: Dictionary = {}) -> void:
    # Only upload the part of the panorama that contains the food truck.
    if not stock.has(TRUCK): Bitmap.prepare_image(TRUCK, true, STREET_CROP)
    for path in PANEL_ART:
        if stock.has(path) or Bitmap.textures.has(path): continue
        var prepare_layer := Callable()
        if path == ROOM and DisplayServer.get_name() != "headless":
            # The shelf spans 269 texels for 102 printed units.
            # Keep its native level if the window can move to a larger screen.
            prepare_layer = _kitchen_mip
            var extent := DisplayServer.window_get_size()
            if extent.x > 2560 and extent.y > 1440: prepare_layer = Callable()
            for screen in DisplayServer.get_screen_count():
                var size := DisplayServer.screen_get_size(screen)
                if size.x > 2560 and size.y > 1440: prepare_layer = Callable()
        Bitmap.prepare_image(path, true, _region(path), prepare_layer)

# Let the renderer take one ready layer while the player handles the flyer.
# Never wait for a worker here. A fast reader can finish via present().
static func warm_next(stock: Dictionary) -> void:
    if not stock.has("Siri"):
        stock["Siri"] = CardInk.raccoon()
        return
    for path in PANEL_ART + [TRUCK]:
        if stock.has(path): continue
        var region := _region(path)
        if Bitmap.preparing(path,region): continue
        if path != TRUCK and Bitmap.textures.has(path):
            stock[path] = Bitmap.textures[path]
            continue
        var pixels := Bitmap.take_image(path,true,region)
        if pixels != null and not pixels.is_empty():
            stock[path] = _printed_layer(pixels, path)
        return
    if stock.has(TRUCK) and PANEL_ART.all(func(path):return stock.has(path)):
        stock["pending"] = false

static func _cut(source: Texture2D, region: Rect2) -> AtlasTexture:
    var cut := AtlasTexture.new()
    cut.atlas = source
    cut.region = region
    cut.filter_clip = true
    return cut

static func _place(parent: Control, id: String, art: Texture2D, corner: Vector2, width: float) -> TextureRect:
    var box := Rect2(corner, art.get_size() * (width / art.get_width()))
    var sprite := UI.texture(parent, "", box)
    sprite.name = id
    sprite.texture = art
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    return sprite

static func _panel(page: Control, id: String, corner: Vector2, view: Texture2D) -> Control:
    var cell := UI.place(Control.new(), page, Rect2(corner, PANEL))
    cell.name = id
    cell.clip_contents = true
    cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _place(cell, "Truck", view, Vector2.ZERO, PANEL.x)
    return cell

static func _shadow(parent: Control, foot: Vector2, radius: float) -> void:
    var shade := Control.new()
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(shade)
    shade.position = foot
    shade.scale.y = .14
    shade.draw.connect(func(): shade.draw_circle(Vector2.ZERO, radius, Color("6b3c253d"), true, -1, true))

# Flat faces and a lightly browned edge. No stroke around the fries.
static func _fry(c: CanvasItem, tip: Vector2, end: Vector2, width: float, bend: float, gold: Color) -> void:
    var length := end.distance_to(tip)
    var r := width * .5
    var top := PackedVector2Array([
        Vector2(0, -.45*r), Vector2(3, -.88*r), Vector2(length*.37, bend-r),
        Vector2(length*.72, bend*.7-r*.91), Vector2(length-4, -r*.92),
        Vector2(length, -r*.55), Vector2(length, r*.45), Vector2(length-3, r*.72),
        Vector2(length*.64, bend*.72+r*.62), Vector2(length*.32, bend+r*.68),
        Vector2(3, r*.58), Vector2(0, r*.24)])
    var edge := Color("cf7c26")
    c.draw_set_transform(tip + Vector2(1.7, 3.2), (end - tip).angle())
    c.draw_colored_polygon(top, edge)
    c.draw_polyline(top, edge, 1.4, true)
    c.draw_set_transform(tip, (end - tip).angle())
    c.draw_colored_polygon(top, gold)
    c.draw_polyline(top, gold, 1.3, true)
    # A narrow cut side and an uneven end catch the light.
    c.draw_colored_polygon([top[0], top[1], top[2], top[3],
        top[3]+Vector2(0, 1), top[2]+Vector2(0, 3), top[1]+Vector2(3, 4),
        top[10]+Vector2(2, -1), top[11]], gold.lightened(.29))
    c.draw_set_transform(Vector2.ZERO)

static func _fries(c: CanvasItem, box: TextureRect) -> void:
    # The rear row peeks out between the shorter fries in front.
    _fry(c, Vector2(303, 246), Vector2(342, 339), 23, 3, Color("efad33"))
    _fry(c, Vector2(340, 219), Vector2(355, 341), 24, -3, Color("f9c34f"))
    _fry(c, Vector2(379, 206), Vector2(365, 345), 26, 4, Color("e9a434"))
    _fry(c, Vector2(423, 238), Vector2(396, 341), 22, -3, Color("efa635"))
    _fry(c, Vector2(396, 246), Vector2(381, 344), 22, -5, Color("ffd46c"))
    _fry(c, Vector2(355, 262), Vector2(373, 345), 23, 4, Color("f5b337"))
    _fry(c, Vector2(325, 262), Vector2(336, 337), 23, -3, Color("ffcf57"))

    # Bring the printed lip of the actual stash carton back in front of the food.
    # Positions follow the cut-out neckline in the 244 x 239 atlas region.
    var rim := PackedVector2Array([Vector2(24, 8), Vector2(38, 42), Vector2(56, 70),
        Vector2(80, 86), Vector2(106, 93), Vector2(120, 94), Vector2(135, 93),
        Vector2(152, 89), Vector2(180, 75), Vector2(202, 48), Vector2(218, 8),
        Vector2(218, 126), Vector2(24, 126)])
    var uv := PackedVector2Array()
    var face := PackedVector2Array()
    var atlas := box.texture as AtlasTexture
    for p in rim:
        face.append(box.position + p * box.size / atlas.region.size)
        uv.append((p + atlas.region.position) / atlas.atlas.get_size())
    c.draw_colored_polygon(face, Color.WHITE, uv, atlas.atlas)

static func _compose(page: Control, street: Texture2D, art: Dictionary) -> void:
    var siri := CardInk.raccoon()
    var gull := _cut(art[GULL], Rect2(144, 154, 958, 992))
    var carton := _cut(STASH, Rect2(262, 8, 244, 239))
    var counter := _cut(art[COUNTER], Rect2(500, 0, 1275, 205))
    var window := _cut(street, WINDOW)

    var first := _panel(page, "Approach", Vector2(12, 12), _cut(street, Rect2(0, 0, 972, 640)))
    _shadow(first, Vector2(115, 442), 66)
    _shadow(first, Vector2(286, 446), 92)
    _place(first, "Gull", gull, Vector2(16, 266), 174).flip_h = true
    _place(first, "Siri", siri, Vector2(162, 206), 234)
    var hush := Control.new()
    first.add_child(hush)
    hush.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hush.position = Vector2(143, 192)
    hush.draw.connect(func():
        hush.draw_set_transform(Vector2.ZERO, 0, Vector2(1, .64))
        hush.draw_circle(Vector2.ZERO, 53, UI.PAPER, true, -1, true)
        hush.draw_set_transform(Vector2.ZERO)
        hush.draw_colored_polygon([Vector2(10, 27), Vector2(33, 44), Vector2(28, 21)], UI.PAPER)
        for x in [-18, 0, 18]: hush.draw_circle(Vector2(x, 0), 5, UI.INK, true, -1, true))

    # Move closer to the same two drawings. The gull turns back towards Siri.
    var second := _panel(page, "Fries", Vector2(774, 12), window)
    _place(second, "Siri", siri, Vector2(-78, 28), 455)
    # Give the bill the near edge. Siri's other end meets the raised paw.
    var bites := Control.new()
    bites.mouse_filter = Control.MOUSE_FILTER_IGNORE
    second.add_child(bites)
    bites.draw.connect(func():
        _fry(bites, Vector2(230, 197), Vector2(203, 248), 18, 1, Color("ffcb4f"))
        _fry(bites, Vector2(402, 172), Vector2(479, 111), 21, 3, Color("ffc44d")))
    _place(second, "Gull", gull, Vector2(451, 53), 493)
    _place(second, "Counter", counter, Vector2(0, 384), PANEL.x)
    _shadow(second, Vector2(368, 439), 102)
    var box := _place(second, "Carton", carton, Vector2(280, 266), 177)
    var fries := Control.new()
    fries.mouse_filter = Control.MOUSE_FILTER_IGNORE
    second.add_child(fries)
    fries.draw.connect(_fries.bind(fries, box))

    _serving_window(page, street, art, carton)

    # One camera crop of the noon street, including the mounted sign and shadow.
    _panel(page, "Notice", Vector2(774, 518), art[NOTICE])

static func _serving_window(page: Control, street: Texture2D, art: Dictionary, carton: Texture2D) -> void:
    # Keep the street painting on the outside. Inside, see past the cook
    # to the rear window of the same kitchen the player can work in.
    var room: Texture2D = art[ROOM]
    var third := _panel(page, "MissingFries", Vector2(12, 518), _cut(street, Rect2(550, 243, 242, 160)))
    var sky := _cut(street, Rect2(6, 312, 108, 55))
    _place(third, "Daylight", sky, Vector2(72, 75), 606)
    var frame := _cut(room, Rect2(317, 333, 2080, 1106))
    _place(third, "WindowFrame", frame, Vector2(46, 75), 658).self_modulate = Color("c99877")
    var shelf := _cut(room, Rect2(10, 184, 269, 596))
    _place(third, "Shelf", shelf, Vector2(76, 73), 102).self_modulate = Color("e4c8aa")
    _place(third, "Ketchup", art[KETCHUP], Vector2(103, 183), 45).self_modulate = Color("efdabc")

    # Leave the fingers on the spoon visible, then clip the apron behind the ledge.
    var sill_y := 434.0
    var opening := UI.place(Control.new(), third, Rect2(80, 76, 590, sill_y - 76 + 6))
    opening.name = "Hatch"
    opening.clip_contents = true
    opening.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _place(opening, "Chef", art[CHEF], Vector2(73, 15), 296)
    var question := UI.label(opening, "?", Rect2(340, 8, 116, 133), 104, Color("7c3127"))
    question.name = "Question"
    question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    question.add_theme_color_override("font_outline_color", UI.PAPER)
    question.add_theme_constant_override("outline_size", 9)
    question.rotation = .16
    # The near side frames the chef. The empty carton rests on the outer ledge.
    var post := _cut(room, Rect2(POST))
    if room.has_meta("window_posts"):
        post = _cut(room.get_meta("window_posts"), Rect2(POST.position - POST_PAD.position, POST.size))
    _place(third, "LeftPost", post, Vector2(0, 72), 82).self_modulate = Color("ffd994")
    var right := _place(third, "RightPost", post, Vector2(668, 72), 82)
    right.flip_h = true
    right.self_modulate = Color("ffd994")
    _place(third, "Awning", _cut(street, Rect2(525, 278, 290, 32)), Vector2.ZERO, PANEL.x)
    var sill := _cut(art[COUNTER], Rect2(415, 39, 1800, 152))
    _place(third, "ServingSill", sill, Vector2(38, sill_y), 674).self_modulate = Color("ffe2ae")
    _shadow(third, Vector2(545, sill_y + 29), 84)
    var empty := _place(third, "Carton", carton, Vector2(481, sill_y - 97), 129)
    empty.pivot_offset = empty.size * .5
    empty.rotation = -1.45

func present(host: Control, done: Callable, ready_art: Dictionary = {}) -> void:
    name = "SaturdayComic"
    _done = done
    var art := {}
    for path in PANEL_ART + [TRUCK]:
        if ready_art.has(path):
            art[path] = ready_art[path]
            continue
        if Bitmap.textures.has(path) and path != TRUCK:
            art[path] = Bitmap.textures[path]
            continue
        var pixels := Bitmap.take_image(path, true, _region(path))
        if pixels == null or pixels.is_empty():
            push_error("Missing Saturday comic artwork: " + path)
            request_close.call_deferred()
            return
        art[path] = _printed_layer(pixels, path)

    var sheet := UI.ink_action(self, "", PAGE, request_close)
    sheet.name = "DeliveryContinue"
    sheet.accessibility_name = host._tr("收起四格漫画", "Put the comic away")
    sheet.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    var ink := ColorRect.new()
    ink.name = "SaturdayStrip"
    ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ink.color = UI.PAPER
    UI.place(ink, sheet, Rect2(Vector2.ZERO, PRINT))
    ink.scale = PAGE.size / PRINT
    _compose(ink, art[TRUCK], art)
    var close := UI.tool_close(self, Vector2(PAGE.end.x + 16, PAGE.position.y + 4), request_close)
    close.name = "CloseSaturdayComic"
    close.accessibility_name = sheet.accessibility_name
    sheet.grab_focus()
    # Only the ink arrives. The sheet is immediately clickable at its final bounds.
    ink.position.y = 14.0
    ink.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).tween_property(ink, "position:y", 0.0, .15)
    paper_handled.emit("letter_fold")

func request_close() -> void:
    if not _done.is_valid(): return
    var leave := _done
    _done = Callable()
    paper_handled.emit("letter_return")
    leave.call()
