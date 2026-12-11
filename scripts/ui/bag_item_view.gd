extends Control
## Inspect the selected carried object/record without advancing its story step.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Desk=preload("res://scripts/campaign/daily_mail_desk.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const StoryRecording=preload("res://scripts/campaign/story_recording.gd")
const OPEN_BAG = preload("res://assets/authoring/backpack_20261205/mailbag_clear.png")
const PHOTO_PATHS={
	"xanni_photo":"res://assets/authoring/bag_keepsakes_20261206/xanni_photo.png",
	"theo_photo":"res://assets/authoring/bag_keepsakes_20261206/theo_photo.png",
	"rae_photo":"res://assets/authoring/bag_keepsakes_20261206/rae_photo.png"
}
var host:Control
var entry:Dictionary
var _closing:=false
var _folded:=true
var _card_area:Control
var _music:AudioStreamPlayer
var _recording:Control

const KEY_ART=preload("res://assets/illustrated_objects_20261206/attic_key.png")
const Kitchen=preload("res://scripts/campaign/kitchen_piece.gd")

const BAG_ART := Rect2(277,-47,783,824)
# The feather shader pulls the top of the painted silhouette down towards its clasp.
# These local bounds include the visible feather and exclude the transparent margin above it.
const BAG_VISIBLE_ART := Rect2(277,70,783,707)
const VIEW_INSET := 24.0

static func center_surface(surface: Control, bounds: Rect2, maximum_scale := 1.0) -> void:
	var layer := surface.get_parent() as Control
	var viewport := layer.get_viewport()
	var layout := func():
		var visible := layer.get_global_transform_with_canvas().affine_inverse() * viewport.get_visible_rect()
		var room := visible.grow(-VIEW_INSET)
		var fitted := minf(maximum_scale,minf(room.size.x/bounds.size.x,room.size.y/bounds.size.y))
		surface.scale = Vector2.ONE*fitted
		surface.position = room.get_center()-bounds.get_center()*fitted
	layout.call()
	viewport.size_changed.connect(layout)
	surface.tree_exiting.connect(func():
		if is_instance_valid(viewport) and viewport.size_changed.is_connected(layout):viewport.size_changed.disconnect(layout),CONNECT_ONE_SHOT)

static func open_bag_surface(parent:Control)->Control:
	var contents:=Control.new();contents.name="BagContents";contents.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(contents);contents.size=Vector2(1600,900)
	center_surface(contents,BAG_VISIBLE_ART,1.16)
	var bag:=TextureRect.new();bag.name="OpenedBackpackArtwork"
	bag.texture=OPEN_BAG
	bag.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;bag.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bag.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;bag.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var feathers:=ShaderMaterial.new();feathers.shader=preload("res://scripts/ui/backpack_feathers.gdshader")
	feathers.set_shader_parameter("clasp",Vector2(.74,.49));feathers.set_shader_parameter("feather_boundary",.46)
	bag.material=feathers
	UI.place(bag,contents,BAG_ART)
	return contents

static func close_tab(lining:Control,action:Callable)->Button:
	var tab:=UI.button(lining,"×",Rect2(940,226,70,64),action)
	tab.add_theme_font_size_override("font_size",36)
	return tab

static func loft_key(parent:Control,bounds:Rect2)->Control:
	var key:=UI.texture(parent,"",bounds)
	key.name="InspectedLoftKey"
	key.texture=KEY_ART
	return key

static func ingredient_note(parent:Control,bounds:Rect2,captions:Array=[])->Control:
	var sheet:=Control.new()
	sheet.name="IllustratedRecipe"
	sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var paper_size:=Vector2(360,226)
	var fit:=minf(bounds.size.x/paper_size.x,bounds.size.y/paper_size.y)
	UI.place(sheet,parent,Rect2(bounds.get_center()-paper_size*fit*.5,paper_size))
	sheet.scale=Vector2.ONE*fit
	var stock:=Mail.place(sheet,"thanks_sheet",Rect2(0,0,paper_size.y,paper_size.x))
	stock.rotation=-PI/2
	stock.position=Vector2(0,paper_size.y)
	for i in 3:
		var ingredient:=Kitchen.new()
		ingredient.role=Kitchen.STOCK[i]
		ingredient.mouse_filter=Control.MOUSE_FILTER_IGNORE
		UI.place(ingredient,sheet,Rect2(47+i*88,46 if not captions.is_empty() else 53,88,116))
		if i<captions.size():
			var caption:=UI.label(sheet,str(captions[i]),Rect2(42+i*88,157,98,35),17,Color("5d4631"))
			caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			UI.contain_caption(caption)
			caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return sheet

static func photo(parent:Control,key:String,bounds:Rect2)->Control:
	return preload("res://scripts/ui/kept_photo_view.gd").place(parent,key,bounds)

func configure(owner_node:Control,item:Dictionary):
	host=owner_node;entry=item.duplicate(true)
	name="BagItemInspection";set_meta("bag_entry_id",str(entry.id))
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var key:=str(entry.id).trim_prefix("campaign:")
	if entry.get("kind")=="campaign_letter":key="sealed_mail"
	if key not in ["sealed_mail","bone","mayor_identity","receipt","attic_key","ingredients","music_card","performance","xanni_photo","theo_photo","rae_photo"]:
		name="BagEvidenceDetail"
		var sheet:=preload("res://scripts/ui/paper_sheet.gd").new();add_child(sheet)
		sheet.configure(str(entry.label),str(entry.get("description","")),[],request_close)
		return
	var lining:=open_bag_surface(self)
	var title:=UI.label(lining,str(entry.label),Rect2(421,337,360,43),26,UI.INK)
	title.name="InspectedItemTitle"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	UI.contain_caption(title)
	var close:=close_tab(lining,request_close)
	close.name="CloseBagItem";close.accessibility_name=host._tr("收回物件","Put the item away")
	match key:
		"sealed_mail":
			host._bag_place_entry_art(lining,entry,Rect2(426,414,472,192),false).name="InspectedMailExterior"
		"bone":
			preload("res://scripts/campaign/campaign_bone_trade.gd")._bone(lining,Rect2(457,408,334,155)).name="InspectedBone"
			UI.label(lining,"× %d"%host.campaign.journey.bone_count(),Rect2(811,465,88,48),25,UI.INK).name="BoneQuantity"
			var give:=UI.paper_action(lining,host._tr("找南星","Find Star South"),Rect2(548,686,216,46),_visit_nanxing)
			give.name="FindNanxing"
		"attic_key":loft_key(lining,Rect2(474,390,365,221))
		"ingredients":
			var recipe:Dictionary=host.campaign.journey.event("recipe").steps[2]
			var labels:Array=recipe.ingredients_en if host.preferences.values.language=="en" else recipe.ingredients
			ingredient_note(lining,Rect2(453,384,409,262),labels)
		"mayor_identity":preload("res://scripts/campaign/delivery_receipt.gd").paw_art(lining,Rect2(536,390,245,216))
		"receipt":preload("res://scripts/campaign/delivery_receipt.gd").inventory_art(lining,Rect2(490,385,335,245))
		"xanni_photo","theo_photo","rae_photo":photo(lining,key,Rect2(457,384,400,245))
		"music_card":
			_card_area=Control.new();UI.place(_card_area,lining,Rect2(453,382,415,258))
			_music=AudioStreamPlayer.new();_music.stream=host.campaign.music.stream;_music.bus=host.campaign.music.bus;_music.volume_db=-18.0+host.campaign.MUSIC_CARD_BOOST_DB;add_child(_music)
			_draw_card()
		"performance":
			host._bag_place_entry_art(lining,entry,Rect2(531,384,252,165),false)
			_recording=StoryRecording.new();UI.place(_recording,lining,Rect2(431,537,451,83))
			_recording.configure(host.sound,host.preferences.values.language)
	var note:=UI.body(lining,str(entry.get("description","")),Rect2(406,626 if key=="bone" else 645,506,69 if key=="bone" else 87),25)
	note.add_theme_color_override("default_color",UI.INK)
	note.name="InspectedItemRecord";note.selection_enabled=false
	if key=="ingredients":
		lining.accessibility_description=note.get_parsed_text()
		note.hide()
	close.grab_focus()

func _draw_card():
	var button:=Desk.bare(Button.new())
	button.name="KeptCardFold"
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	UI.place(button,_card_area,Rect2(Vector2.ZERO,_card_area.size))
	var card:=Mail.place_music_card(button,false,Rect2(Vector2.ZERO,_card_area.size))
	var update_label:=func():
		button.accessibility_name=host._tr("展开贺卡","Unfold card") if _folded else host._tr("合上贺卡","Fold card")
	update_label.call()
	button.pressed.connect(func():
		_folded=not _folded
		host.sound.play("letter_fold")
		if _folded:_music.stop()
		else:
			_music.play()
			host.sound.focus_story_recording(_music)
		card.set_open(not _folded,true)
		update_label.call())

func _visit_nanxing():
	var step:Dictionary=host.campaign.journey.current_step()
	if host.campaign.at("community_center") and step.get("handoff_item","")=="bone":host.campaign.open_current()
	else:host._map()

func checkpoint_for_quit()->bool:return true
func request_close():
	if _closing:return
	_closing=true
	if is_instance_valid(_recording):await _recording.silence()
	if is_instance_valid(host) and host.modal==self:host._bag(str(entry.id),false,host.campaign.active())
func _exit_tree():
	if is_instance_valid(_music):_music.stop()
