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

# A card is at most 145 design pixels tall, including the drag copy,
# with a 1.09 hover lift. Retain a filtering margin on the largest screen.
# Use the original mip chain, never a scaled copy of a previous upload.
static func _card_levels()->int:
    var scale:=1.0
    for screen in DisplayServer.get_screen_count():
        var extent:=DisplayServer.screen_get_size(screen)
        scale=maxf(scale,minf(extent.x/1600.0,extent.y/900.0))
    if scale<=1.6:return 2
    if scale<=3.2:return 1
    return 0

static func _card_pixels(pixels:Image,levels:int)->Image:
    var original:=pixels.get_size()
    Bitmap.prepare_mipmaps(pixels)
    for level in levels:
        if pixels.get_height()<640:break
        pixels.shrink_x2()
    pixels.set_meta("printed_size",original)
    return null

# The counter and the radio still use the original hand-painted sheets.
# Only start one decode at a time and let an early visit take the same job.
static func _image(path:String)->Texture2D:
    if Bitmap.queued(path) and not Bitmap.textures.has(path):
        var pixels:=Bitmap.take_image(path)
        if pixels!=null:
            var uploaded:=ImageTexture.create_from_image(pixels)
            if pixels.has_meta("printed_size"):
                uploaded.set_size_override(pixels.get_meta("printed_size"))
            Bitmap.textures[path]=uploaded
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
        if day==2:
            Bitmap.prepare_image(path,true,Rect2i(),_card_pixels.bind(_card_levels()))
        else:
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
