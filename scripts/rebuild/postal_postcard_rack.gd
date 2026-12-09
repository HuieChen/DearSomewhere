extends Control
## Hit-test the supplied card pixels after rail/telephone occlusion.
signal card_requested(card:Dictionary, origin:Rect2)
const MANIFEST := "res://assets/authoring/post_office_20261116/postcards/cards.json"
const SOURCE_SCALE := 0.75
var allowed:Callable
var cards:Array=[]
var held_id:=""
var patch:TextureRect
var hotspots:Array[Button]=[]
static var _textures:Dictionary={}
static var _inspection_textures:Dictionary={}
static func inspection_texture(path:String)->Texture2D:
	if not _inspection_textures.has(path):
		var pixels:=Image.load_from_file(path)
		if pixels==null:return null
		pixels.premultiply_alpha()
		_inspection_textures[path]=ImageTexture.create_from_image(pixels)
	return _inspection_textures[path]

static func texture(path:String)->Texture2D:
	if not _textures.has(path):
		var pixels:=Image.load_from_file(path)
		if pixels==null:return null
		pixels.generate_mipmaps()
		_textures[path]=ImageTexture.create_from_image(pixels)
	return _textures[path]

class CardHotspot extends Button:
	static var masks: Dictionary[String, Image] = {}
	static var highlights: Dictionary[String, Texture2D] = {}
	var mask_path: String
	var coverage: Image:
		get:
			if not masks.has(mask_path):
				var pixels := Image.new()
				var err := pixels.load_png_from_buffer(FileAccess.get_file_as_bytes(mask_path))
				masks[mask_path] = pixels if err == OK else null
			return masks[mask_path]
	var warmth:=0.0
	func _ready():
		flat=true;mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		for state in ["normal","hover","pressed","focus","disabled"]:add_theme_stylebox_override(state,StyleBoxEmpty.new())
	func _has_point(point:Vector2)->bool:
		if not Rect2(Vector2.ZERO, size).has_point(point):return false
		var mask := coverage
		return mask != null and mask.get_pixelv(Vector2i(point / size * Vector2(mask.get_size()))).a > 0.35
	func _process(delta:float):
		var wanted:=1.0 if not disabled and (is_hovered() or has_focus()) else 0.0
		if warmth!=wanted:
			warmth=move_toward(warmth,wanted,delta*9.0)
			queue_redraw()
	func _draw():
		if warmth <= 0.001:return
		if not highlights.has(mask_path):
			var mask := coverage
			if mask == null:return
			mask.generate_mipmaps()
			highlights[mask_path] = ImageTexture.create_from_image(mask)
		draw_texture_rect(highlights[mask_path], Rect2(Vector2.ZERO,size), false, Color(1,0.97,0.84,.16*warmth))

func _ready():
	name="PostcardRack";mouse_filter=Control.MOUSE_FILTER_IGNORE
	var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not data is Dictionary:return
	cards=data.get("cards",[])
	patch=TextureRect.new();patch.name="LiftedCardBackground";patch.mouse_filter=Control.MOUSE_FILTER_IGNORE
	patch.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;patch.hide();add_child(patch)
	var fibres:=preload("res://scripts/ui/paper_fibre.gd").finish(preload("res://scripts/ui/masked_paper_fibre.gdshader"))
	for record:Dictionary in cards:
		var box:Array=record.source_rect
		var button:=CardHotspot.new()
		button.name=str(record.id)
		button.mask_path = str(record.hit_mask)
		add_child(button)
		button.position=Vector2(box[0],box[1])*SOURCE_SCALE
		button.size=Vector2(box[2],box[3])*SOURCE_SCALE
		var stock:=TextureRect.new()
		stock.name="VisiblePaper"
		stock.texture=texture(button.mask_path)
		stock.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		stock.mouse_filter=Control.MOUSE_FILTER_IGNORE
		stock.material=fibres
		stock.show_behind_parent=true
		button.add_child(stock)
		stock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		button.pressed.connect(func():
			if held_id.is_empty() and (not allowed.is_valid() or allowed.call()):card_requested.emit(record,button.get_global_rect()))
		hotspots.append(button)

func _process(_delta:float):
	var blocked:bool=not held_id.is_empty() or (allowed.is_valid() and not allowed.call())
	for button:Button in hotspots:button.disabled=blocked

func set_held(id:String):
	held_id=id
	for button in hotspots:
		button.get_node("VisiblePaper").visible=button.name!=id
	patch.hide()
	if id.is_empty():return
	for record:Dictionary in cards:
		if str(record.id)!=id:continue
		var box:Array=record.source_rect
		patch.texture=texture(str(record.removed_patch))
		patch.position=Vector2(box[0],box[1])*SOURCE_SCALE
		patch.size=Vector2(box[2],box[3])*SOURCE_SCALE
		patch.show()
		return
