extends Control
## One sheet held up by Saturday, never a case, inventory item or second signature.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const STRIP := "res://assets/authoring/truck_wildlife/saturday_strip.png"
const SIGN := preload("res://scripts/rebuild/street_texture_cache.gd").SIGN
const PAGE := Rect2(182, 38, 1236, 824)
const POST := Rect2(794, 592, 390, 390) # On the original 1536 × 1024 sheet.

var _done: Callable

static func prepare() -> void:
    Bitmap.prepare_image(STRIP)
    if not Bitmap.textures.has(SIGN):
        Bitmap.prepare_image(SIGN)

func present(host: Control, done: Callable) -> void:
    name = "SaturdayComic"
    _done = done
    var image := Bitmap.take_image(STRIP)
    if image == null or image.is_empty():
        push_error("Missing Saturday's comic: " + STRIP)
        request_close.call_deferred()
        return
    var sheet := UI.ink_action(self, "", PAGE, request_close)
    sheet.name = "DeliveryContinue"
    sheet.accessibility_name = host._tr("收起四格漫画", "Put the comic away")
    sheet.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    var ink := UI.texture(sheet, "", Rect2(Vector2.ZERO, PAGE.size))
    ink.name = "SaturdayStrip"
    ink.texture = ImageTexture.create_from_image(image)
    ink.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

    # Use the very same painted sign as the street. Scale it with the sheet.
    if not Bitmap.textures.has(SIGN):
        var sign_image := Bitmap.take_image(SIGN)
        if sign_image == null or sign_image.is_empty():
            push_error("Missing food truck sign: " + SIGN)
            request_close.call_deferred()
            return
        Bitmap.textures[SIGN] = ImageTexture.create_from_image(sign_image)
    var scale_to_sheet := PAGE.size.x / image.get_width()
    var post := UI.texture(ink, "", Rect2(POST.position * scale_to_sheet, POST.size * scale_to_sheet))
    post.name = "TruckWildlifeSign"
    post.texture = Bitmap.textures[SIGN]
    var foot := post.position + post.size * Vector2(.524, .956)
    ink.draw.connect(func():
        ink.draw_set_transform(foot, 0, Vector2(1, .18))
        ink.draw_circle(Vector2(12, 0), 52, Color("88442042"), true, -1, true)
        ink.draw_set_transform(Vector2.ZERO))
    var close := UI.tool_close(self, Vector2(PAGE.end.x + 16, PAGE.position.y + 4), request_close)
    close.name = "CloseSaturdayComic"
    close.accessibility_name = sheet.accessibility_name
    sheet.grab_focus()

func request_close() -> void:
    if not _done.is_valid(): return
    var leave := _done
    _done = Callable()
    leave.call()
