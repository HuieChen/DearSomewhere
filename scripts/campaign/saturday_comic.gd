extends Control
## Saturday holds up one sheet. Its panels share the town's actual drawings.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const CardInk := preload("res://scripts/campaign/music_card_ink.gd")
const SIGN := preload("res://scripts/rebuild/street_texture_cache.gd").SIGN
const TRUCK := "res://assets/authoring/streets_20261101/community_noon.png"
const GULL := "res://assets/authoring/paper_comic_20261213/gull.png"
const CHEF := "res://assets/authoring/cast_20261105/chef_chibi.png"
const COUNTER := "res://assets/authoring/food_truck_20261206/counter.webp"
const STASH := preload("res://assets/food_stash/stash_objects.png")
const PAGE := Rect2(182, 38, 1236, 824)
const PRINT := Vector2(1536, 1024)
const PANEL := Vector2(750, 494)
const STREET_CROP := Rect2i(7448, 0, 1112, 640)
const WINDOW := Rect2(490, 244, 306, 202)

var _done: Callable

static func prepare() -> void:
    # Only upload the part of the panorama that contains the food truck.
    Bitmap.prepare_image(TRUCK, true, STREET_CROP)
    for path in [GULL, CHEF, SIGN, COUNTER]:
        if not Bitmap.textures.has(path): Bitmap.prepare_image(path)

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

static func _chip(parent: Control, start: Vector2, end: Vector2) -> void:
    # The same simple two flat colours as the fries in the old strip.
    var chip := Control.new()
    chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(chip)
    chip.draw.connect(func():
        chip.draw_line(start, end, Color("c47b32"), 19, true)
        chip.draw_line(start - Vector2(2, 1), end - Vector2(2, 1), Color("ffcf58"), 13, true))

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
    _place(second, "Gull", gull, Vector2(451, 53), 493)
    _place(second, "Counter", counter, Vector2(0, 384), PANEL.x)
    _shadow(second, Vector2(368, 439), 102)
    _place(second, "Carton", carton, Vector2(280, 266), 177)
    for i in 5:
        _chip(second, Vector2(326 + i * 21, 323 - abs(i - 2) * 7),
                Vector2(309 + i * 30, 241 - (i % 2) * 26))
    # The near paw is just below Siri's mouth. Rest the fry in the paw,
    # leaving the raised paw next to the carton. The other fry meets the bill.
    _chip(second, Vector2(233, 198), Vector2(207, 251))
    _chip(second, Vector2(468, 116), Vector2(407, 188))

    var third := _panel(page, "MissingFries", Vector2(12, 518), window)
    _place(third, "Chef", art[CHEF], Vector2(130, 30), 252)
    var question := UI.label(third, "?", Rect2(353, 6, 132, 154), 114, Color("7c3127"))
    question.name = "Question"
    question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    question.add_theme_color_override("font_outline_color", UI.PAPER)
    question.add_theme_constant_override("outline_size", 12)
    question.rotation = .16
    _place(third, "Counter", counter, Vector2(0, 384), PANEL.x)
    _shadow(third, Vector2(564, 437), 99)
    var empty := _place(third, "Carton", carton, Vector2(488, 296), 150)
    empty.pivot_offset = empty.size * .5
    empty.rotation = -1.40

    var last := _panel(page, "Notice", Vector2(774, 518), _cut(street, Rect2(140, 0, 972, 640)))
    _shadow(last, Vector2(236, 447), 56)
    _place(last, "TruckWildlifeSign", art[SIGN], Vector2(20, 74), 390)

func present(host: Control, done: Callable) -> void:
    name = "SaturdayComic"
    _done = done
    var art := {}
    for path in [GULL, CHEF, SIGN, COUNTER, TRUCK]:
        if Bitmap.textures.has(path) and path != TRUCK:
            art[path] = Bitmap.textures[path]
            continue
        var pixels := Bitmap.take_image(path, true, STREET_CROP if path == TRUCK else Rect2i())
        if pixels == null or pixels.is_empty():
            push_error("Missing Saturday comic artwork: " + path)
            request_close.call_deferred()
            return
        art[path] = ImageTexture.create_from_image(pixels)
        if path == SIGN: Bitmap.textures[path] = art[path]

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

func request_close() -> void:
    if not _done.is_valid(): return
    var leave := _done
    _done = Callable()
    leave.call()
