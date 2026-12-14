extends RefCounted
## Native paper edges and a single mip chain shared across the desk, mail and gift.
const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
const ROOT="res://assets/authoring/parcel_counter_1214/"
const RADIO_CUT := Rect2i(44,60,1164,800)
const KNOT_CUT := Rect2i(31,925,1196,264)
static var _cuts:Dictionary={}

const TABLE:="res://assets/authoring/arthur_radio_20261211/tabletop.png"
static func _card_path(code:String)->String:
    return ROOT+("Cups0" if code.begins_with("c") else "Pents0")+code.substr(1)+".png"

# The counter and the radio still use the original hand-painted sheets.
# Only start one decode at a time and let an early visit take the same job.
static func _image(path:String)->Texture2D:
    if Bitmap.queued(path) and not Bitmap.textures.has(path):
        var pixels:=Bitmap.take_image(path)
        if pixels!=null:Bitmap.textures[path]=ImageTexture.create_from_image(pixels)
    return Bitmap.texture(path)

static func table()->Texture2D:
    return _image(TABLE)

static func prepare_one(day:int,index:int)->bool:
    var path:String
    if day==2:
        var code:String=preload("res://scripts/campaign/postal_reconciliation_rules.gd").INITIAL[index]
        if code.is_empty():return true
        path=_card_path(code)
    else:
        path=ROOT+"objects.png" if index==0 else TABLE
    if Bitmap.textures.has(path):return true
    if not Bitmap.queued(path):
        Bitmap.prepare_image(path)
        return false
    if not Bitmap.ready_to_upload(path):return false
    _image(path)
    return true

static func _piece(rect:Rect2i)->Texture2D:
    if not _cuts.has(rect):
        var region:=AtlasTexture.new()
        region.atlas=_image(ROOT+"objects.png")
        region.region=rect
        region.filter_clip=true
        _cuts[rect]=region
    return _cuts[rect]

static func radio()->Texture2D:
    return _piece(RADIO_CUT)

static func knot()->Texture2D:
    return _piece(KNOT_CUT)

static func card(code:String)->Texture2D:
    if not _cuts.has(code):
        var face:=_image(_card_path(code))
        var inset:=AtlasTexture.new()
        inset.atlas=face
        # Trim the scanner bed in the view. Keep the printed border, numbering and suit.
        inset.region=Rect2(Vector2(17,19),face.get_size()-Vector2(34,38))
        inset.filter_clip=true
        _cuts[code]=inset
    return _cuts[code]
