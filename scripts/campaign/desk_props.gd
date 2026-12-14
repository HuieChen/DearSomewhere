extends RefCounted
## Native paper edges and a single mip chain shared across the desk, mail and gift.
const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
const ROOT="res://assets/authoring/parcel_counter_1214/"
static var _cuts:Dictionary={}

static func _piece(rect:Rect2i)->Texture2D:
    if not _cuts.has(rect):
        var region:=AtlasTexture.new()
        region.atlas=Bitmap.texture(ROOT+"objects.png")
        region.region=rect
        region.filter_clip=true
        _cuts[rect]=region
    return _cuts[rect]

static func radio()->Texture2D:
    return _piece(Rect2i(494,39,776,397))

static func carton()->Texture2D:
    return _piece(Rect2i(233,444,279,416))

static func knot()->Texture2D:
    return _piece(Rect2i(844,562,765,206))

static func card(code:String)->Texture2D:
    if not _cuts.has(code):
        var face:=Bitmap.texture(ROOT+("Cups0" if code.begins_with("c") else "Pents0")+code.substr(1)+".png")
        var inset:=AtlasTexture.new()
        inset.atlas=face
        # Trim the scanner bed in the view. Keep the printed border, numbering and suit.
        inset.region=Rect2(Vector2(17,19),face.get_size()-Vector2(34,38))
        inset.filter_clip=true
        _cuts[code]=inset
    return _cuts[code]
