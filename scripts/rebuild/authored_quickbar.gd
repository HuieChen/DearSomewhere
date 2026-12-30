extends Control
signal action_requested(action:String)
signal cue(kind:String)
const PaperButton=preload("res://scripts/ui/hand_paper_button.gd")
const IDS=["map","book","bag","camera","recorder","settings"]
const NAMES=["OpenMap","OpenBook","OpenBag","OpenCamera","OpenRecorder","OpenSettings"]
const REGIONS=[Rect2(530,141,843,786),Rect2(576,100,767,870),Rect2(625,96,678,883),Rect2(461,88,1027,840),Rect2(486,148,957,847),Rect2(643,221,634,638)]
const LABELS={"bag":["背包","Bag"],"book":["本子","Journal"],"map":["地图","Map"],"camera":["相机","Camera"],"recorder":["录音机","Recorder"],"settings":["设置","Settings"]}
const ART="res://assets/authoring/quickbar_20261106/"
var buttons:Dictionary={}
var keepsakes:Node
var carries_notebook:Callable
var _has_notebook:=false
var _lit_entry:=-1
var _glow_tween:Tween

func _book_light()->void:
	var entry:=-1
	if _has_notebook and is_instance_valid(keepsakes):
		entry=preload("res://scripts/campaign/grandma_notebook.gd").next_unread(keepsakes.journey.state)
	if entry==_lit_entry:return
	_lit_entry=entry
	var book:Button=buttons.book
	if _glow_tween and _glow_tween.is_valid():_glow_tween.kill()
	book.self_modulate=Color.WHITE
	var light:=book.get_node_or_null("NewPages") as Control
	if entry<0:
		if light:light.hide()
		book.accessibility_description=""
		return
	if light==null:
		light=Control.new()
		light.mouse_filter=MOUSE_FILTER_IGNORE
		light.name="NewPages"
		light.size=Vector2(80,69)
		book.add_child(light)
		light.draw.connect(func():
			var dot:=Vector2(63,10)
			for k in range(10,0,-1):
				light.draw_circle(dot,k+5,Color("ffda8514"),true,-1,true)
			light.draw_circle(dot,6.0,Color("865134"),true,-1,true)
			light.draw_circle(dot,4.6,Color("ffe494"),true,-1,true)
			light.draw_circle(dot-Vector2(1,1),2.6,Color("fff6ca"),true,-1,true))
	light.show()
	book.accessibility_description="New pages" if locale=="en" else "有新页"
	light.modulate.a=.7
	_glow_tween=light.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for alpha in [1.0,.64,1.0,.86]:
		_glow_tween.tween_property(light,"modulate:a",alpha,.54)
		_glow_tween.parallel().tween_property(book,"self_modulate",Color(1.2,1.14,1.05) if alpha==1 else Color.WHITE,.54)

var _notes:PaperButton
var available:Callable
var locale:="zh"
var _last_locale:=""
var word_ledger:Control
var shown_words:Array=[]
var _word_snapshot:Array=[]
const Ledger=preload("res://scripts/campaign/heirloom_words.gd")
var word_toggle:Button
var word_close:Button
var word_rows:Control
var _words_expanded:=false
var _words_auto_until:=0
var _walking_for:=0.0
var _looking_out:=false
const WORD_MEANINGS={"Wander":"漫游","Eat":"品尝","Hear":"聆听","Observe":"观察","Make":"创作","Exchange":"交换","Sign":"签收","Rest":"休憩","Exhale":"呼气"}
const WordNavigation=preload("res://scripts/ui/navigation_mark.gd")
static var _nameplate:Texture2D
static var _entry_nameplate:Texture2D
static var _icon_textures:Dictionary={}
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")

# Queue CPU work together so skipping the film cannot leave most of the bar
# to decode in _ready. Only upload one sheet per frame on the main thread.
static func prepare_first_room(host:Node,hold_uploads:=Callable())->void:
	var tree:=host.get_tree()
	var sign:=ART+"nameplate.png"
	var sheet:=ART+"display_sizes.png"
	if _nameplate==null:Bitmap.prepare_image(sign,true,SIGN_TILE)
	if _display_sheet==null:Bitmap.prepare_image(sheet,false)
	for key:String in IDS:
		if not _icon_textures.has(key):Bitmap.prepare_image(ART+key+".png")
	for key:String in IDS:
		if not is_instance_valid(host) or not host.is_inside_tree():return
		if _icon_textures.has(key):continue
		var path:=ART+key+".png"
		while Bitmap.preparing(path) or (hold_uploads.is_valid() and hold_uploads.call()):
			await tree.process_frame
			if not is_instance_valid(host) or not host.is_inside_tree():return
		_icon_texture(key)
		await tree.process_frame
	if not is_instance_valid(host) or not host.is_inside_tree():return
	while Bitmap.preparing(sign,SIGN_TILE) or (hold_uploads.is_valid() and hold_uploads.call()):
		await tree.process_frame
		if not is_instance_valid(host) or not host.is_inside_tree():return
	nameplate_texture()
	await tree.process_frame
	if not is_instance_valid(host) or not host.is_inside_tree():return
	while Bitmap.preparing(sheet) or (hold_uploads.is_valid() and hold_uploads.call()):
		await tree.process_frame
		if not is_instance_valid(host) or not host.is_inside_tree():return
	_prepare_display_sheet()

static func _icon_texture(id:String)->Texture2D:
	# The six fixed original images are shared; each button keeps its own atlas
	# crop, material, input state and animation. No arbitrary paths are retained.
	if not id in IDS:return null
	if _icon_textures.has(id):return _icon_textures[id]
	var pixels:=Bitmap.take_image(ART+id+".png")
	if pixels==null:return null
	var texture:=ImageTexture.create_from_image(pixels)
	_icon_textures[id]=texture
	return texture

# Alpha-weighted reductions of the supplied art at the sizes the toolbar uses.
# The bag and the tool guide continue to use the full-resolution texture.
const DISPLAY_SIZES = [32,36,40,48,60,72,90,96,120,144,160]
const DISPLAY_CELL = 166
static var _display_sheet:Texture2D
static var _display_regions:Dictionary={}

static func _prepare_display_sheet()->void:
	if _display_sheet!=null:return
	var image:=Bitmap.take_image(ART+"display_sizes.png",false)
	if image!=null:_display_sheet=ImageTexture.create_from_image(image)

static func small_art(pixels:float, column:int, content:Vector2, original:Texture2D)->Texture2D:
	if pixels>DISPLAY_SIZES[-1]*1.25:return original
	var row:=0
	while row+1<DISPLAY_SIZES.size() and absf(pixels-DISPLAY_SIZES[row+1])<absf(pixels-DISPLAY_SIZES[row]):
		row+=1
	var key:=row*8+column
	if not _display_regions.has(key):
		_prepare_display_sheet()
		if _display_sheet==null:return original
		var cropped:=AtlasTexture.new()
		cropped.atlas=_display_sheet
		var zoom:float=float(DISPLAY_SIZES[row])/maxf(content.x,content.y)
		cropped.region=Rect2(Vector2(column,row)*DISPLAY_CELL+Vector2(2,2),(original.get_size()*zoom).round())
		cropped.filter_clip=true
		_display_regions[key]=cropped
	return _display_regions[key]

static func artwork(id:String,padding:float=0.0)->Texture2D:
	var source:=_icon_texture(id)
	if source==null:return null
	var atlas:=AtlasTexture.new()
	atlas.atlas=source
	atlas.region=REGIONS[IDS.find(id)].grow(padding)
	atlas.filter_clip=true
	return atlas

# Both original signs fit this tile. Alignment preserves the sampling grid
# of the original mip levels at the sizes used for the paper signs.
# Keep the full 1080 rows: its odd lower mip heights affect the tiniest signs.
const SIGN_TILE := Rect2i(512,0,896,1080)
const ENTRY_SIGN := "res://assets/authoring/quickbar_20261105/nameplate.png"
static func queue_entry_sign()->void:
	if _entry_nameplate==null:Bitmap.prepare_image(ENTRY_SIGN,true,SIGN_TILE)

static func _paper_sign(path:String,region:Rect2i)->AtlasTexture:
	var tile:=Bitmap.take_image(path,true,SIGN_TILE)
	if tile==null or tile.is_empty():return null
	var atlas:=AtlasTexture.new()
	atlas.atlas=ImageTexture.create_from_image(tile)
	atlas.region=Rect2(region.position-SIGN_TILE.position,region.size)
	atlas.filter_clip=true
	return atlas

static func nameplate_texture()->Texture2D:
	if _nameplate==null:
		_nameplate=_paper_sign(ART+"nameplate.png",Rect2i(550,387,820,306))
	return _nameplate
static func entry_nameplate_texture()->Texture2D:
	if _entry_nameplate==null:
		_entry_nameplate=_paper_sign(ENTRY_SIGN,Rect2i(548,344,824,393))
	return _entry_nameplate
func _ready()->void:
	name="AuthoredQuickbar"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for i in range(IDS.size()):
		var id:String=IDS[i]
		var region:Rect2=REGIONS[i]
		var padding:=2
		var button:=PaperButton.new()
		button.name=NAMES[i];button.texture_normal=artwork(id,padding);button.size=Vector2(80,108)
		button.nameplate_texture=nameplate_texture()
		button.source_content_size=region.size
		button.display_icon=small_art.bind(i,region.size,button.texture_normal)
		button.focus_mode=Control.FOCUS_ALL;button.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(button);buttons[id]=button
		button.pressed.connect(func():_activate(id))
	# Keep the satchel and camera in the same place when the first letter
	# changes what Anne can carry. J remains reserved for the real notebook.
	if carries_notebook.is_valid():
		_has_notebook=carries_notebook.call()
		var notes:=PaperButton.new()
		notes.name="OpenFieldNotes"
		notes.texture_normal=artwork("book",2)
		notes.nameplate_texture=nameplate_texture()
		notes.source_content_size=REGIONS[1].size
		notes.display_icon=small_art.bind(1,notes.source_content_size,notes.texture_normal)
		notes.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		notes.size=buttons.book.size
		add_child(notes)
		_notes=notes
		notes.pressed.connect(func():_activate("field_notes"))
	resized.connect(_layout)
	_layout();_localize();_link_focus()
func add_heirloom(controller:Node)->void:
	keepsakes=controller
	var button:=PaperButton.new()
	button.name="OpenHeirloom"
	button.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.texture_normal=preload("res://assets/authoring/heirloom/suitcase_icon.png")
	button.source_content_size=button.texture_normal.get_size()
	button.display_icon=small_art.bind(7,button.source_content_size,button.texture_normal)
	button.nameplate_texture=nameplate_texture()
	button.size=Vector2(80,108)
	button.focus_mode=Control.FOCUS_ALL
	button.visible=preload("res://scripts/campaign/heirloom_words.gd").collected(keepsakes.journey)
	add_child(button)
	buttons.heirloom=button
	button.pressed.connect(func():_activate("heirloom"))
	word_ledger=Control.new()
	word_ledger.name="EarnedWords"
	word_ledger.hide()
	word_ledger.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(word_ledger)
	var ui=preload("res://scripts/ui/paper_ui.gd")
	word_rows=Control.new()
	word_rows.name="WordRows"
	word_rows.mouse_filter=Control.MOUSE_FILTER_STOP
	word_ledger.add_child(word_rows)
	word_toggle=ui.paper_action(word_ledger,"",Rect2(0,0,196,52),_toggle_word_ledger,false)
	word_toggle.name="ToggleWords"
	word_toggle.add_theme_font_size_override("font_size",22)
	word_toggle.size=Vector2(196,52)
	word_close=ui.paper_action(word_ledger,"×",Rect2(472,0,52,52),func():_set_words_expanded(false,false))
	word_close.name="CloseWords"
	word_close.add_theme_font_size_override("font_size",24)
	word_close.size=Vector2(52,52)
	_localize()

func _layout()->void:
	var sea:=get_node_or_null("SeaMail") as Control
	if sea:sea.position=Vector2(size.x-200,24)
	if buttons.has("heirloom"):buttons.heirloom.position=Vector2(size.x-(288 if sea else 200),24)
	for i in range(IDS.size()):
		if not buttons.has(IDS[i]):continue
		buttons[IDS[i]].position=Vector2(size.x-112,24) if IDS[i]=="settings" else Vector2(32+i*88+(20 if i>=3 else 0),24)
	if _notes:_notes.position=buttons.book.position

func _localize()->void:
	_last_locale=locale
	for id:String in buttons:
		buttons[id].caption=(["遗物箱","Keepsake"] if id=="heirloom" else LABELS[id])[1 if locale=="en" else 0]
		buttons[id].accessibility_name=buttons[id].caption
		buttons[id].caption_size=16 if locale=="en" else 21
		buttons[id].queue_redraw()
	var book=buttons.book
	book.visible=not carries_notebook.is_valid() or _has_notebook
	book.focus_mode=Control.FOCUS_ALL if book.visible else Control.FOCUS_NONE
	if _notes:
		_notes.visible=not book.visible
		_notes.focus_mode=Control.FOCUS_ALL if _notes.visible else Control.FOCUS_NONE
		_notes.caption="Journal" if locale=="en" else "随信手记"
		_notes.caption_size=16
		_notes.tooltip_text=_notes.caption
		_notes.accessibility_name=_notes.tooltip_text
		_notes.queue_redraw()
	if _has_notebook:
		book.texture_normal=preload("res://assets/authoring/grandma_notebook_20261205/closed.png")
		book.source_content_size=book.texture_normal.get_size()
		book.display_icon=small_art.bind(6,book.source_content_size,book.texture_normal)
		book.caption="Notebook" if locale=="en" else "外婆的本子"
		book.caption_size=16
		book.tooltip_text="Grandma’s notebook · J" if locale=="en" else "外婆的本子 · J"
	else:
		book.texture_normal=artwork("book",2)
		book.source_content_size=REGIONS[1].size
		book.display_icon=small_art.bind(1,book.source_content_size,book.texture_normal)
		book.tooltip_text="Notebook · J" if locale=="en" else "本子 · J"
	book.accessibility_name=book.tooltip_text
	book.queue_redraw()
	_layout()
	_link_focus()
	_refresh_word_ledger(true)

func _refresh_word_ledger(force:=false)->void:
	if not is_instance_valid(word_ledger) or not is_instance_valid(keepsakes):return
	if not Ledger.collected(keepsakes.journey):
		if word_ledger.visible:
			word_ledger.hide()
			_word_snapshot.clear()
			shown_words.clear()
			_set_words_expanded(false,false)
			_link_focus()
		return
	# Only the word list appears here. Do not deep-copy origins and validate
	# the entire keepsake box every frame, including while it is hidden.
	var saved:Variant=keepsakes.journey.state.get("heirloom")
	var raw:Variant=saved.get("words") if saved is Dictionary else null
	var words:Array=raw if raw is Array else []
	if not force and words==_word_snapshot:return
	_word_snapshot=words.duplicate()
	var earned:Array=Ledger.read(keepsakes.journey).words
	if not force and earned==shown_words:return
	shown_words=earned
	for old in word_rows.get_children():
		word_rows.remove_child(old)
		old.queue_free()
	word_ledger.visible=not earned.is_empty()
	var ui=preload("res://scripts/ui/paper_ui.gd")
	ui.paper_leaf(word_rows,Rect2(0,0,256,12+earned.size()*34))
	for i in earned.size():
		var word:String=str(earned[i])
		var row:=Label.new()
		row.name="EarnedWord"+word
		row.text=word
		row.add_theme_font_override("font",ui.ACTION_FONT)
		row.add_theme_font_size_override("font_size",22)
		row.add_theme_color_override("font_color",Color("493c32"))
		row.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		row.autowrap_mode=TextServer.AUTOWRAP_OFF
		row.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		ui.place(row,word_rows,Rect2(18,6+i*34,218 if locale=="en" else 130,33))
		if locale!="en":
			var meaning:=Label.new()
			meaning.name="WordMeaning"+word
			meaning.text=WORD_MEANINGS.get(word,"")
			meaning.add_theme_font_override("font",ui.ACTION_FONT)
			meaning.add_theme_font_size_override("font_size",21)
			meaning.add_theme_color_override("font_color",Color("493c32"))
			meaning.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
			meaning.autowrap_mode=TextServer.AUTOWRAP_OFF
			meaning.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
			meaning.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			meaning.mouse_filter=Control.MOUSE_FILTER_IGNORE
			ui.place(meaning,word_rows,Rect2(150,6+i*34,92,33))
	_update_word_ledger()
	_link_focus()

func _word_ledger_resting_position()->Vector2:
	# The loft's notebook and departure photograph are real targets on the left
	# desk. Keep both the resting badge and the unfolded paper in the upper gap
	# between toolbar tools, clear of all five nights' room objects.
	# In the office the left arrow occupies the space below the enlarged
	# task slip. Keep the same upper slot on both sides of the counter.
	if is_instance_valid(get_parent()) and (get_parent().has_node("PostalSecondFloor") or get_parent().has_node("PostOfficeInterior")):
		return Vector2(560,24)
	var tasks:=get_node_or_null("OpenTasks") as Control
	return Vector2(36,tasks.position.y+tasks.size.y+12 if tasks!=null else 374)

func _update_word_ledger()->void:
	if not is_instance_valid(word_toggle):return
	if shown_words.is_empty():
		_words_expanded=false
		_words_auto_until=0
		word_toggle.release_focus()
		word_close.release_focus()
	word_ledger.position=_word_ledger_resting_position()
	word_rows.size=Vector2(256,12+shown_words.size()*34)
	# Keep the count where the player clicked it. The long sheet opens
	# beside the task slip and stops above the street interactions.
	var overhang:=maxf(0.0,word_ledger.position.y+word_rows.size.y-686.0)
	var left:=208.0
	var tasks:=get_node_or_null("OpenTasks") as Control
	if overhang>0 and tasks!=null:
		left=maxf(left,tasks.position.x+tasks.size.x+14-word_ledger.position.x)
	word_rows.position=Vector2(left,-overhang)
	# At the counter the visible speech bubble is drawn above the paper,
	# but WordRows would receive its click. Open below and left of the tab
	# for both automatic arrivals and deliberate reading.
	var office:=get_parent().get_node_or_null("PostOfficeInterior") if is_inside_tree() else null
	if office!=null and office.room_index==0:
		word_rows.position=Vector2(-192,112)
	word_close.position=word_rows.position+Vector2(word_rows.size.x+8,0)
	word_rows.visible=_words_expanded
	word_close.visible=_words_expanded
	word_close.focus_mode=Control.FOCUS_ALL if _words_expanded else Control.FOCUS_NONE
	word_close.accessibility_name="Close found words" if locale=="en" else "收起拾词"
	word_ledger.size=Vector2(maxf(word_toggle.size.x,word_close.get_rect().end.x),maxf(52,word_rows.get_rect().end.y)) if _words_expanded else Vector2(196,52)
	var title:String=("Words %d/9" if locale=="en" else "拾词 %d/9")%shown_words.size()
	WordNavigation.caption(word_toggle,title+(" ▲" if _words_expanded else " ▼"))
	word_toggle.accessibility_name=title+(" · Close" if _words_expanded else " · Open") if locale=="en" else title+(" · 收起" if _words_expanded else " · 展开")

func _toggle_word_ledger()->void:
	_set_words_expanded(not _words_expanded,false)

func _set_words_expanded(value:bool,feedback:=true)->void:
	_words_auto_until=0
	_words_expanded=value and not shown_words.is_empty()
	var return_to_tab:=not _words_expanded and word_close.has_focus() and word_ledger.is_visible_in_tree()
	if not _words_expanded:word_close.release_focus()
	if feedback:cue.emit("paper")
	_update_word_ledger()
	_link_focus()
	if return_to_tab:word_toggle.grab_focus()

func _input(event:InputEvent)->void:
	if not _words_expanded or not is_visible_in_tree():return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		_set_words_expanded(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		var point:=get_global_mouse_position()
		if not word_toggle.get_global_rect().has_point(point) and not word_close.get_global_rect().has_point(point) and not word_rows.get_global_rect().has_point(point):
			_set_words_expanded(false,false)

# While Anne crosses a street, give the drawing the foreground. The folded
# reminder still works, and gets full contrast before announcing a change.
func _street_light(delta:float)->void:
	if not is_instance_valid(keepsakes):return
	var host:Control=keepsakes.host
	if host.view!="world" or not is_visible_in_tree() or not is_instance_valid(host._street_road):
		if _looking_out or modulate.a!=1.0 or _walking_for>0.0:
			_looking_out=false
			_walking_for=0.0
			modulate.a=1.0
		return
	var road:Control=host._street_road
	var sky:Node=road.sky
	var sky_gesture:bool=is_instance_valid(sky) and sky.active and sky._dragging
	var on_foot:bool=is_instance_valid(host.walker) and host.walker.velocity.length_squared()>400.0
	_walking_for=(_walking_for+delta) if on_foot else 0.0
	_looking_out=sky_gesture or _walking_for>.80
	if not _looking_out and modulate.a>=1.0:return
	var slip:=get_node_or_null("OpenTasks")
	var hovered:=get_viewport().gui_get_hovered_control()
	var focus:=get_viewport().gui_get_focus_owner()
	if _words_expanded or (slip and is_instance_valid(slip.transition)) or (focus and is_ancestor_of(focus)) or (not sky_gesture and hovered and is_ancestor_of(hovered)):
		modulate.a=1.0
		return
	var target:=0.0 if sky_gesture else (.68 if _looking_out else 1.0)
	modulate.a=move_toward(modulate.a,target,delta*(3.6 if target>modulate.a else 1.65))

func _process(_delta:float)->void:
	if available.is_valid():visible=available.call()
	_street_light(_delta)
	if not is_visible_in_tree():
		if _words_expanded:_set_words_expanded(false,false)
		return
	if _words_auto_until>0 and Time.get_ticks_msec()>=_words_auto_until:
		_set_words_expanded(false,false)
	if is_instance_valid(word_ledger):
		var resting:=_word_ledger_resting_position()
		if word_ledger.position!=resting:_update_word_ledger()

	if is_instance_valid(keepsakes) and buttons.has("heirloom"):
		_refresh_word_ledger()
		var carried:bool=preload("res://scripts/campaign/heirloom_words.gd").collected(keepsakes.journey)
		if buttons.heirloom.visible!=carried:
			buttons.heirloom.visible=carried
			_link_focus()
	var word_destination:Control=buttons.get("heirloom")
	if is_instance_valid(word_destination) and not word_destination.visible:
		word_destination=null
		if keepsakes.has_meta("arriving_word_slips"):keepsakes.remove_meta("arriving_word_slips")
	if visible and is_instance_valid(keepsakes) and is_instance_valid(word_destination) and keepsakes.has_meta("arriving_word_slips") and not word_destination.has_node("ArrivingSlip"):
		var waiting:Array=keepsakes.get_meta("arriving_word_slips")
		var word:String=waiting.pop_front()
		if waiting.is_empty():keepsakes.remove_meta("arriving_word_slips")
		tuck_word(word,word_destination)
	var obtained:bool=carries_notebook.is_valid() and carries_notebook.call()
	if obtained!=_has_notebook or locale!=_last_locale:
		_has_notebook=obtained
		_localize()
	_book_light()

func tuck_word(word:String,_box:Control)->void:
	if not Ledger.collected(keepsakes.journey):return
	_refresh_word_ledger()
	# A fresh physical slip is seen on arrival; the resting HUD remains compact.
	if not _words_expanded or _words_auto_until>0:
		_set_words_expanded(true,false)
		_words_auto_until=Time.get_ticks_msec()+2800
	var earned:=word_rows.get_node_or_null("EarnedWord"+word) if is_instance_valid(word_rows) else null
	if is_instance_valid(earned):
		earned.modulate.a=0.0
		earned.create_tween().tween_property(earned,"modulate:a",1.0,.35)

func preference_changed(key:String,value:Variant)->void:
	if key=="language":locale=str(value)
func _activate(id:String)->void:
	if not is_visible_in_tree() or (available.is_valid() and not available.call()):return
	cue.emit("paper")
	action_requested.emit(id)
func _link_focus()->void:
	var active:Array=[]
	for id:String in ["map","book","bag","camera","recorder","heirloom","settings"]:
		if id=="book" and _notes and _notes.visible:active.append(_notes)
		if id=="settings" and has_node("SeaMail"):active.append(get_node("SeaMail"))
		if buttons.has(id) and buttons[id].visible and not buttons[id].disabled:active.append(buttons[id])
	var tasks:=get_node_or_null("OpenTasks")
	if tasks!=null and tasks.visible and not tasks.disabled:active.append(tasks)
	if is_instance_valid(word_ledger) and word_ledger.visible:
		active.append(word_toggle)
		if word_close.visible:active.append(word_close)
	for i in range(active.size()):
		active[i].focus_neighbor_left=active[i].get_path_to(active[(i+active.size()-1)%active.size()])
		active[i].focus_neighbor_right=active[i].get_path_to(active[(i+1)%active.size()])
		active[i].focus_previous=active[i].focus_neighbor_left
		active[i].focus_next=active[i].focus_neighbor_right
func set_action_enabled(action:String,enabled:bool)->void:
	if buttons.has(action):
		buttons[action].disabled=not enabled
		buttons[action].focus_mode=Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
		buttons[action].queue_redraw();_link_focus()
