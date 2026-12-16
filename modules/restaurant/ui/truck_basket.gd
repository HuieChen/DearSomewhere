extends Control
## The two open storage paintings share one basket. Stock changes only on unpack.
signal stocked(ids: Array)
const Art = preload("res://modules/restaurant/assets/truck_art.gd")
const Sprites = preload("res://modules/restaurant/assets/sprite_library.gd")
const PaperAction = preload("res://modules/restaurant/ui/paper_action.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
const BASKET := "res://modules/restaurant/assets/market_basket.png"
const DROP := Rect2(28,300,542,338)
const SHELF := ["sock","tennis_ball","eraser","toilet_paper","soap_smooth","confetti","toothpaste","paper",
	"soap","button","spring","toy_brick","candle","baseball_bat","computer_mouse","slipper","perfume",
	"doll","lipstick","rubber_duck","rock","resignation_letter","alarm_clock","yarn_ball","dentures","sponge"]
const FIRST := ["carrot","mushroom","tomato","egg","potato","cucumber","zucchini","onion","eggplant","tofu","cheese","shrimp"]
var game:Node
var english:bool
var slots := Control.new()
var selected:Array[String] = []
var groups := [[],[]]
var tab := 0
var page := 0
var tabs:Array[Button] = []
var next:Button
var left:Button
var right:Button
var label:Label
var order:Label
var hand := TextureRect.new()
var picked := ""
var origin:Button
var press:Vector2
var grip:Vector2
var dragged := false
var basket_tex:Texture2D
var basket_frame:Rect2
var _stock_bottom := {}
var saved := false
var remaining := 0

func _ready() -> void:
	name = "TruckBasket"
	size = Vector2(1600,900)
	mouse_filter = MOUSE_FILTER_STOP
	english = game.context.get("locale","zh")=="en"
	var pixels := Image.new()
	if FileAccess.file_exists(BASKET) and pixels.load_png_from_buffer(FileAccess.get_file_as_bytes(BASKET))==OK:
		pixels.generate_mipmaps()
		basket_tex = ImageTexture.create_from_image(pixels)
	else:
		basket_tex = load(BASKET)
	# The front lip sits below the cloth. Keep the lining under the selected food.
	basket_frame = Sprites.fit(basket_tex,DROP.get_center()-Vector2(0,12),DROP.size)
	slots.size = size
	slots.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(slots)
	for i in 2:
		var caption:String = (["Fridge","Cupboard"] if english else ["冰箱","木柜"])[i]
		var button:Button = game._dock_button(self,caption,_switch.bind(i,0),202,31)
		button.name = ["Fridge","Cupboard"][i]
		button.position = Vector2(74+i*234,54)
		button.size.y = 64
		tabs.append(button)
	order = _caption(Rect2(46,146,508,130),26)
	order.add_theme_stylebox_override("normal",UI.Fittings.stock("ticket",Color("fff1ce"),Vector2(20,8)))
	order.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	order.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	order.max_lines_visible = 4
	label = _caption(Rect2(18,650,565,60),28)
	left = game._dock_button(self,"Prev" if english else "上一层",_turn.bind(-1),165)
	right = game._dock_button(self,"Next" if english else "下一层",_turn.bind(1),165)
	left.position = Vector2(697,816)
	right.position = Vector2(952,816)
	next = game._dock_button(self,"To the board" if english else "去切菜",_unpack,306,34)
	next.name = "ToBoard"
	next.position = Vector2(146,742)
	next.size.y = 76
	PaperAction.style(next,false,true)
	hand.mouse_filter = MOUSE_FILTER_IGNORE
	hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hand.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hand.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hand.hide()
	add_child(hand)

func _caption(area:Rect2,points:int) -> Label:
	var text := Label.new()
	text.position = area.position
	text.size = area.size
	text.add_theme_font_size_override("font_size",points)
	text.add_theme_font_override("font",UI.ACTION_FONT)
	text.add_theme_color_override("font_color",Color("624933"))
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(text)
	return text

func open() -> void:
	cancel_drag()
	selected.clear()
	show()
	var active:Dictionary = {}
	for item in game.session.active_ingredients():
		var key := str(item.id)
		if game._stock.get(key,true) and game.world.get_dispense_mode(item).is_empty():
			active[key] = true
	groups = [[],[]]
	for key in FIRST+SHELF+active.keys():
		var group:Array = groups[1 if key in SHELF else 0]
		if active.has(key) and key not in group: group.append(key)
	remaining = game.Session.CAPACITY
	for key in game._stock:
		if not game._stock[key] and game.world.get_dispense_mode(game._definition(key)).is_empty():
			remaining -= 1
	saved = remaining < game.Session.CAPACITY
	order.text = game._word(game.service._order_text)
	order.tooltip_text = order.text
	_switch(0,0)
	modulate.a = .15
	create_tween().tween_property(self,"modulate:a",1.0,.14)

func _switch(kind:int,index:int) -> void:
	cancel_drag()
	tab = kind
	page = index
	for i in 2:
		PaperAction.style(tabs[i],false,i==kind)
		tabs[i].disabled = i==kind
		# The current shelf is selected, not out of stock.
		if i==kind:
			tabs[i].add_theme_stylebox_override("disabled",tabs[i].get_theme_stylebox("normal"))
			tabs[i].add_theme_color_override("font_disabled_color",PaperAction.INK)
	_rebuild()

func _turn(direction:int) -> void:
	_switch(tab,page+direction)

func _draw() -> void:
	var room := Art.texture("room")
	var unit := room.get_size()/Vector2(1600,900)
	var wood := Art.texture("worktop")
	var scale_to_cover := maxf(size.x/wood.get_width(),size.y/wood.get_height())
	var surface := wood.get_size()*scale_to_cover
	draw_texture_rect(wood,Rect2((size-surface)*.5,surface),false)
	if tab==0:
		var fridge := Art.texture("fridge_open")
		draw_texture_rect(fridge,Rect2(575,0,1025,900),false)
	else:
		for i in 3:
			draw_texture_rect_region(room,Rect2(603+306*i,-57,306,872.46),Rect2(Vector2.ZERO,Vector2(168,479)*unit))
	draw_texture_rect(basket_tex,basket_frame,false,Color(1.06,1.06,1.02) if dragged and DROP.has_point(hand.position+grip) else Color.WHITE)

func _rebuild() -> void:
	for node in slots.get_children():
		slots.remove_child(node)
		node.queue_free()
	var per := 12
	var keys:Array = groups[tab]
	var pages := maxi(1,ceili(float(keys.size())/per))
	left.visible = pages>1
	right.visible = pages>1
	left.disabled = page<=0
	right.disabled = page>=pages-1
	for i in per:
		var index := page*per+i
		if index>=keys.size(): break
		var key:String = keys[index]
		if key in selected: continue
		var area:Rect2
		if tab==0:
			var row := floori(i/3.0)
			var bottom:float = [262,458,622,779][row]
			var height:float = [153,160,135,110][row]
			area = Rect2(683+152*(i%3),bottom-height,146,height)
		else:
			var row := i%4
			var bottom:float = [185,397,594,794][row]
			area = Rect2(632+306*floori(i/4.0),bottom-149,244,149)
		_item(key,area,false)
	for i in selected.size():
		var center := DROP.get_center()+Vector2((i-(selected.size()-1)*.5)*132,-27)
		_item(selected[i],Rect2(center-Vector2(64,70),Vector2(128,140)),true)
	next.disabled = selected.is_empty() and not saved
	_default_label()
	queue_redraw()

func _default_label() -> void:
	if selected.size()>=mini(remaining,3):
		label.text = "Take one out to swap" if english else "取出一样就能换"
	elif selected.is_empty():
		label.text = "Drag into the basket" if english else "把食材拖进篮子"
	else:
		label.text = ("Basket  %d / %d" if english else "菜篮  %d / %d")%[selected.size(),mini(remaining,3)]

# Measure the painting once per item. Transparent padding differs even between
# neighbours on the same shelf. Keep the minimum pointer target for thin food.
func _paint_bottom(key:String,texture:Texture2D) -> float:
	if _stock_bottom.has(key): return _stock_bottom[key]
	var pixels := texture.get_image()
	if pixels == null or pixels.is_empty(): return 1.0
	if pixels.is_compressed() and pixels.decompress()!=OK: return 1.0
	var used := pixels.get_used_rect()
	# Skip nearly transparent resampling fringes below the painted edge.
	for y in range(used.end.y-1,used.position.y-1,-1):
		for x in range(used.position.x,used.end.x):
			if pixels.get_pixel(x,y).a > .20:
				_stock_bottom[key] = float(y+1)/pixels.get_height()
				return _stock_bottom[key]
	return 1.0

func _item(key:String,area:Rect2,inside:bool) -> void:
	var button := Button.new()
	button.name = key
	button.flat = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.accessibility_name = game.ingredient_label(key)
	for state in ["normal","pressed","hover"]: button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var texture:Texture2D = Art.texture(key) if Art.parts().has(key) else Sprites.food(key)
	if not texture: return
	var ratios := area.size/texture.get_size()
	var bounds := texture.get_size()*minf(ratios.x,ratios.y)
	button.size = bounds.max(Vector2(65,65))
	button.position = area.get_center()-button.size*.5
	if not inside:
		var inset := (button.size.y-bounds.y)*.5
		button.position.y = area.end.y-inset-bounds.y*_paint_bottom(key,texture)
	var icon := TextureRect.new()
	icon.name = "Art"
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = texture
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.size = bounds
	icon.position = (button.size-bounds)*.5
	button.add_child(icon)
	var rest := icon.position
	button.mouse_entered.connect(func():
		if not picked.is_empty(): return
		label.text = button.accessibility_name
		icon.create_tween().tween_property(icon,"position",rest+Vector2.UP*7,.09))
	button.mouse_exited.connect(func():
		_default_label()
		icon.create_tween().tween_property(icon,"position",rest,.08))
	button.gui_input.connect(func(e:InputEvent):
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed and picked.is_empty():
			picked = key
			origin = button
			press = button.position+e.position
			grip = e.position
			hand.texture = texture
			hand.size = button.size
			hand.position = button.position
			button.accept_event()
		elif e is InputEventKey and e.is_action_pressed("ui_accept"):
			button.accept_event()
			# Rebuilding the slots also frees the button held by the mouse.
			# Let that gesture finish before a key can change the basket.
			if picked.is_empty(): _take(key,true))
	slots.add_child(button)

func _input(event:InputEvent) -> void:
	if picked.is_empty() or not is_visible_in_tree() or game.modal.visible: return
	if event is InputEventMouseMotion:
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			cancel_drag()
			return
		if event.position.distance_to(press)>10: dragged = true
		if dragged:
			origin.modulate.a = .18
			hand.position = event.position-grip
			hand.show()
			queue_redraw()
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			cancel_drag()
		elif event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
			var key := picked
			var tap :bool = not dragged and event.position.distance_to(press)<=10
			var valid :bool = DROP.has_point(event.position) if key not in selected else event.position.x>588
			cancel_drag()
			if not event.canceled and (tap or valid): _take(key)
			get_viewport().set_input_as_handled()

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_drag()

func cancel_drag() -> bool:
	if picked.is_empty(): return false
	if is_instance_valid(origin): origin.modulate.a = 1
	origin = null
	picked = ""
	dragged = false
	hand.hide()
	_default_label()
	queue_redraw()
	return true

func _take(key:String,by_key:=false) -> void:
	if key in selected:
		selected.erase(key)
	elif selected.size()<mini(remaining,3):
		selected.append(key)
	else:
		_default_label()
		return
	game.world.audio.play_effect("paper" if key not in selected else "drop_dry",.55)
	_rebuild()
	var item := slots.get_node_or_null(key) as Button
	if item:
		if by_key: item.grab_focus()
		var end := item.position
		item.position.y -= 13
		item.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(item,"position",end,.16)

func _unpack() -> void:
	if next.disabled or not picked.is_empty(): return
	stocked.emit(selected.duplicate())
