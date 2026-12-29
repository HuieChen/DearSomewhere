extends RefCounted
const PATH="res://data/campaign/presentation.json"
static var bindings:Dictionary={}
static var textures:Dictionary={}
static func get_binding(key:String,fallback:Variant="")->Variant:
    if bindings.is_empty():
        var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
        if parsed is Dictionary:bindings=parsed
    return bindings.get(key,fallback)
const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
static func prepare_first_letter()->void:
    # The sealed letter already needs the flap and cord to follow a drag.
    # Decode all three on the title screen. Keep the letter text out of it.
    for key:String in ["grandmother_closed","grandmother_opened","grandmother_cord"]:
        var path:=str(get_binding(key))
        if not path.is_empty() and not textures.has(path):
            Bitmap.prepare_image(path,false)

const LETTER_LAYERS:=["grandmother_opened","grandmother_cord","grandmother_sheet"]

static func prepare_layer(index:int)->bool:
    var key:String=LETTER_LAYERS[index]
    var path:=str(get_binding(key))
    if path.is_empty() or textures.has(path):return true
    if not Bitmap.queued(path):
        Bitmap.prepare_image(path,false)
        return false
    if not Bitmap.ready_to_upload(path):return false
    texture(key)
    return true

static func texture(key:String)->Texture2D:
    var path:String=str(get_binding(key))
    if path.is_empty():return null
    if textures.has(path):return textures[path]
    var pixels:=Bitmap.take_image(path,false) if key=="grandmother_closed" or key in LETTER_LAYERS else preload("res://scripts/rebuild/raw_art.gd").read(path)
    if pixels==null or pixels.is_empty():return null
    textures[path]=ImageTexture.create_from_image(pixels)
    return textures[path]
