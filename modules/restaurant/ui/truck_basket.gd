extends Control
## The two open storage paintings share one basket. Stock changes only on unpack.
signal stocked(ids: Array)
const Art = preload("res://modules/restaurant/assets/truck_art.gd")
const Sprites = preload("res://modules/restaurant/assets/sprite_library.gd")
const PaperAction = preload("res://modules/restaurant/ui/paper_action.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
const DROP := Rect2(28,300,542,338)
const SHELF := ["sock","tennis_ball","eraser","toilet_paper","soap_smooth","confetti","toothpaste","paper",
	"soap","button","spring","toy_brick","candle","baseball_bat","computer_mouse","slipper","perfume",
	"doll","lipstick","rubber_duck","rock","resignation_letter","alarm_clock","yarn_ball","dentures","sponge"]
const FIRST := Sprites.FIRST_SHELF
var game:Node
var english:bool
var slots := Control.new()
var selected:Array[String] = []
var groups := [[],[]]
var tab := 0
var page := 0
const PER_PAGE := 12
var last_page := [0,0]
var page_mark:Label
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
var _swap := ""
var basket_tex:Texture2D
var basket_frame:Rect2
var _stock_bottom := {}
var saved := false
var remaining := 0
var _arrange: Tween

func _ready() -> void:
	name = "TruckBasket"
	size = Vector2(1600,900)
	mouse_filter = MOUSE_FILTER_STOP
	english = game.context.get("locale","zh")=="en"
	basket_tex = Art.counter_texture(Art.BASKET)
	# The front lip sits below the cloth. Keep the lining under the selected food.
	basket_frame = Sprites.fit(basket_tex,DROP.get_center()-Vector2(0,12),DROP.size)
	slots.size = size
	slots.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(slots)
	for i in 2:
		var caption:String = (["Fridge","Cupboard"] if english else ["冰箱","木柜"])[i]
		var button:Button = game._dock_button(self,caption,_switch.bind(i),202,31)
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
	page_mark = _caption(Rect2(862,816,90,52),25)
	page_mark.name = "ShelfPage"
	page_mark.add_theme_stylebox_override("normal",UI.Fittings.stock("ticket",Color("fff1ce"),Vector2(4,4)))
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
	if not saved:
		tab = 0
		last_page = [0,0]
	_switch(tab)
	# The painted wood and the cupboard cover the previous station on frame
	# one, including a return from the board. Only the loose stock settles.
	if _arrange: _arrange.kill()
	slots.modulate.a = .65
	_arrange = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_arrange.tween_property(slots,"modulate:a",1.0,.14)

func _pages() -> int:
	return maxi(1,ceili(float(groups[tab].size())/PER_PAGE))

func _switch(kind:int,index:=-1) -> void:
	cancel_drag()
	tab = kind
	page = clampi(last_page[tab] if index<0 else index,0,_pages()-1)
	last_page[tab] = page
	for i in 2:
		PaperAction.style(tabs[i],false,i==kind)
		tabs[i].disabled = i==kind
		# The current shelf is selected, not out of stock.
		if i==kind:
			tabs[i].add_theme_stylebox_override("disabled",tabs[i].get_theme_stylebox("normal"))
			tabs[i].add_theme_color_override("font_disabled_color",PaperAction.INK)
	_rebuild()

func _turn(direction:int) -> void:
	if picked.is_empty() and page+direction>=0 and page+direction<_pages():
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

func _cell(i:int) -> Rect2:
	if tab==0:
		var row := floori(i/3.0)
		var bottom:float = [262,458,622,779][row]
		var height:float = [153,160,135,110][row]
		return Rect2(683+152*(i%3),bottom-height,146,height)
	var shelf:float = [185,397,594,794][i%4]
	return Rect2(632+306*floori(i/4.0),shelf-149,244,149)

func _on_shelf(point:Vector2) -> bool:
	for i in PER_PAGE:
		if _cell(i).has_point(point): return true
	return false

func _rebuild() -> void:
	for node in slots.get_children():
		slots.remove_child(node)
		node.queue_free()
	var keys:Array = groups[tab]
	var pages := _pages()
	page_mark.visible = pages>1
	page_mark.text = "%d/%d"%[page+1,pages]
	left.visible = pages>1
	right.visible = pages>1
	left.disabled = page<=0
	right.disabled = page>=pages-1
	for i in PER_PAGE:
		var index := page*PER_PAGE+i
		if index>=keys.size(): break
		var key:String = keys[index]
		if key in selected: continue
		_item(key,_cell(i),false)
	for i in selected.size():
		var center := DROP.get_center()+Vector2((i-(selected.size()-1)*.5)*132,-27)
		_item(selected[i],Rect2(center-Vector2(64,70),Vector2(128,140)),true)
	next.disabled = selected.is_empty() and not saved
	_default_label()
	queue_redraw()

func _default_label() -> void:
	if remaining<=0:
		label.text = "All portions are on the counter" if english else "食材都在料理台上了"
	elif selected.size()>=mini(remaining,3):
		label.text = "Drag onto an item to swap" if english else "拖到想换掉的食材上"
	elif selected.is_empty():
		label.text = "Drag into the basket" if english else "把食材拖进篮子"
	else:
		label.text = ("Basket  %d / %d" if english else "菜篮  %d / %d")%[selected.size(),mini(remaining,3)]
		# Offer a cue while a second colour can still be picked. On a return
		# visit the basket alone no longer represents the whole meal.
		if not saved and game.session.current_customer.get("brief_kind")=="palette":
			var colours := {}
			for id in selected:
				colours[game.GuestRequests.colour_group(game._definition(id))] = true
			if colours.size()==1:
				label.text += "  ·  Try another colour" if english else "  ·  再搭一种颜色"

# Measure the painting once per item. Transparent padding differs even between
# neighbours on the same shelf. Keep the minimum pointer target for thin food.
# Determine one painted edge per frame while the customer talks.
# Opening early always uses the same synchronous path for unfinished items.
var _next_item := 0
func prepare_next_item() -> void:
	if _next_item >= FIRST.size(): return
	var key: String = FIRST[_next_item]
	_next_item += 1
	if not game._stock.get(key,true): return
	var texture := _shelf_texture(key)
	if texture: _paint_bottom(key,texture)

func _shelf_texture(key:String) -> Texture2D:
	return Art.texture(key) if Art.parts().has(key) else Sprites.food(key)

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

func _lift(icon:TextureRect, target:Vector2) -> void:
	var old:Tween = icon.get_meta("lift") if icon.has_meta("lift") else null
	if old: old.kill()
	var lift := icon.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	icon.set_meta("lift",lift)
	lift.tween_property(icon,"position",target,.09)

func _item(key:String,area:Rect2,inside:bool) -> void:
	var button := Button.new()
	button.name = key
	button.flat = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.accessibility_name = game.ingredient_label(key)
	for state in ["normal","pressed","hover"]: button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var texture := _shelf_texture(key)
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
		_lift(icon,rest+Vector2.UP*7))
	button.mouse_exited.connect(func():
		if picked.is_empty(): _default_label()
		_lift(icon,rest))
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

# Swapping requires a full basket and a deliberate drop on a particular
# item. A quick release may arrive without an intermediate motion event.
func _swap_target(point:Vector2) -> String:
	if picked in selected or selected.size()<mini(remaining,3): return ""
	for id in selected:
		var slot:Button = slots.get_node_or_null(id)
		if slot and slot.get_rect().has_point(point): return id
	return ""

func _preview_swap(id:String) -> void:
	if id==_swap: return
	if not _swap.is_empty():
		var old:Button = slots.get_node_or_null(_swap)
		if old: old.modulate.a = 1
	_swap = id
	if id.is_empty():
		_default_label()
	else:
		var slot:Button = slots.get_node(id)
		slot.modulate.a = .36
		label.text = ("Replace %s" if english else "换下%s")%slot.accessibility_name

func _input(event:InputEvent) -> void:
	if not is_visible_in_tree() or game.modal.visible: return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if event.position.x>=590 and _pages()>1:
			_turn(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
			get_viewport().set_input_as_handled()
		return
	if picked.is_empty(): return
	if event is InputEventMouseMotion:
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			cancel_drag()
			return
		if event.position.distance_to(press)>10: dragged = true
		if dragged:
			origin.modulate.a = .18
			hand.position = event.position-grip
			_preview_swap(_swap_target(event.position))
			hand.show()
			queue_redraw()
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			cancel_drag()
		elif event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
			var key := picked
			var tap :bool = not dragged and event.position.distance_to(press)<=10
			var valid :bool = DROP.has_point(event.position) if key not in selected else _on_shelf(event.position)
			var replace := _swap_target(event.position) if valid and not tap else ""
			cancel_drag()
			if not event.canceled and (tap or valid): _take(key,false,replace)
			get_viewport().set_input_as_handled()

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_drag()

func cancel_drag() -> bool:
	if picked.is_empty(): return false
	if is_instance_valid(origin): origin.modulate.a = 1
	_preview_swap("")
	origin = null
	picked = ""
	dragged = false
	hand.hide()
	_default_label()
	queue_redraw()
	return true

func _take(key:String,by_key:=false,replace:String="") -> void:
	var previous_slot := selected.find(key)
	if previous_slot >= 0:
		selected.remove_at(previous_slot)
	elif not replace.is_empty() or selected.size()<mini(remaining,3):
		# Validate the whole proposed basket before changing any slot.
		var proposed := selected.duplicate()
		if replace.is_empty():
			proposed.append(key)
		else:
			proposed[selected.find(replace)] = key
		if not game.prep.has_piece_room(proposed.size()):
			label.text = "No room for more pieces" if english else "切块已满，放不下更多了"
			return
		if not game.prep.fits_after_draining(proposed):
			label.text = "Too much for one pan" if english else "一锅放不下，换小一点的吧"
			return
		selected.assign(proposed)
	else:
		_default_label()
		return
	game.world.audio.play_basket(game._definition(key),key in selected)
	_rebuild()
	var item := slots.get_node_or_null(key) as Button
	if item:
		if by_key: item.grab_focus()
		var end := item.position
		item.position.y -= 13
		item.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(item,"position",end,.16)
	elif by_key and previous_slot >= 0:
		# The returned ingredient belongs to a different shelf. Keep navigating
		# this basket, or the visible stock if it was the last item.
		if not selected.is_empty():
			slots.get_node(selected[mini(previous_slot,selected.size()-1)]).grab_focus()
		elif slots.get_child_count()>0:
			slots.get_child(0).grab_focus()
		else:
			tabs[1-tab].grab_focus()

func _unpack() -> void:
	if next.disabled or not picked.is_empty(): return
	stocked.emit(selected.duplicate())
