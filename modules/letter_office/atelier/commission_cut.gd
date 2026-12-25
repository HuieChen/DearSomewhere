extends "leaves.gd"
## A commission uses numbered scraps. Keep its source, tags and shelf slot
## intact. Only the masks on the chosen piece change when the cut is kept.
const Picture=preload("res://extensions/collage_letter/scripts/v3/folio_picture.gd")
const DeskView=preload("../desk_view.gd")
var stock
var stock_slot:=-1
var part
var original:Texture2D
var working:Texture2D
var old_index:int
var old_page:int
var restored:=false
var hint:Label
var pick_bar:Control
var cut_bar:Control

static func install(desk)->void:
	var open:=func():
		if desk.busy or is_instance_valid(desk.modal) or is_instance_valid(desk.packing):return
		var stage=new()
		stage.name="CommissionCrop"
		stage.office=desk
		desk.modal=stage
		desk.add_child(stage)
	desk.action("CommissionCut",desk.t("裁剪图片","Crop image"),Rect2(41,60,147,51),open)

func _ready()->void:
	size=DeskView.SURFACE.size
	z_index=5
	stock=office.ui.get_node("PrintedStock")
	office.ui.get_node("CommissionCut").hide()
	office.composer.writer.release_focus()
	office.status.hide()
	old_index=office.stock_index
	old_page=stock.page
	hint=office.label(self,"",Rect2(230,724,980,53),21,Color("fff4d8"))
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_outline_color",Color("583822"))
	hint.add_theme_constant_override("outline_size",4)
	pick_bar=_row([
		["Photos","照片","Photos",_album.bind("current_town_views")],
		["Trim","花边","Ornaments",_album.bind("museum_patterns")],
		["Back","取消","Cancel",office.close_modal]],41)
	cut_bar=_row([
		["Change","换张图","Change",_pick_again],
		["Box","矩形","Rectangle",_choose.bind("box")],
		["Free","自由裁剪","Freehand",_choose.bind("free")],
		["Reset","还原原图","Original",_restore],
		["Inside","剪下","Keep",_keep.bind(false)],
		["Outside","挖空","Hole",_keep.bind(true)],
		["Cancel","取消","Cancel",office.close_modal]],233)
	var picked=office.composer.selected
	if is_instance_valid(picked) and picked.artwork:
		_examine(picked.data,picked)
		return
	_pick_again()

func _pick_again()->void:
	loose={}
	restored=false
	_choose("box")
	mouse_default_cursor_shape=CURSOR_ARROW
	cut_bar.hide()
	pick_bar.show()
	if not stock.data.cuts.any(func(p):return p.has("asset_path")):_album("current_town_views")
	hint.position=Vector2(510,58)
	hint.size=Vector2(785,53)
	hint.text=office.t("点选素材夹或信纸上的图片。","Choose a picture in the folio or on the letter.")
	pick_bar.get_child(0).grab_focus()

func _row(commands:Array,x:float)->Control:
	var bar:=Control.new()
	bar.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(bar)
	for entry:Array in commands:
		var b:Button=office.button(bar,office.t(entry[1],entry[2]),Rect2(x,60,134,50),entry[3])
		b.name="Commission"+str(entry[0])
		x+=140
	return bar

func _album(id:String)->void:
	var page:int=office.stocks.find_custom(func(entry):return entry.id==id)
	if page<0:return
	office.stock_index=page
	office._show_stock(0)
	office.audio.play("PAGE_TURN")

func _pick_picture(at:Vector2)->void:
	var local:Vector2=stock.get_global_transform().affine_inverse()*at
	for i:int in stock.visible_indices():
		if i in stock.removed or not stock.data.cuts[i].has("asset_path"):continue
		if stock._hit(i,local):
			_examine(stock.data.cuts[i],null,i)
			return
	var order:Array=office.composer.get_children()
	order.reverse()
	for piece in order:
		if piece not in office.composer.fragments or not piece.artwork:continue
		if piece._has_point(piece.get_global_transform().affine_inverse()*at):
			_examine(piece.data,piece)
			return

func _examine(data:Dictionary,piece,slot:=-1)->void:
	original=Picture.texture(data)
	if not original:return
	part=piece
	stock_slot=slot
	working=part.artwork if is_instance_valid(part) else original
	var dims:=original.get_size()
	var zoom:=minf(760.0/dims.x,514.0/dims.y)
	# Use native image coordinates, independent of paper rotation and scale.
	loose={"id":data.asset_path,"dims":pair(dims),"at":[720,416],"angle":0.0,
		"zoom":zoom,"masks":data.get("masks",[]).duplicate(true)}
	pick_bar.hide()
	cut_bar.show()
	# The widest picture ends above this strip. Keep the caption clear of
	# the dimmed desk buttons, even with the longest English prompt.
	hint.position=Vector2(230,692)
	hint.size=Vector2(980,36)
	mouse_default_cursor_shape=CURSOR_CROSS
	_choose("box")
	cut_bar.get_node("CommissionBox").grab_focus()

# Reuse the page's frame, stroke sampling, contour and alpha preview. A
# commission has no personal letter layers and no personal folio texture IDs.
func layers()->Array:return []
func texture(_d:Dictionary)->Texture2D:return working
func cut_source(_d:Dictionary)->Image:
	var image:=original.get_image()
	if not image or image.is_compressed() and image.decompress()!=OK:return null
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	return image

func _choose(kind:String)->void:
	tool=kind
	release_hand()
	pending={}
	preview_sheet=null
	_sync()

func _restore()->void:
	restored=true
	working=original
	loose.masks=[]
	_choose(tool)

func _sync()->void:
	cut_bar.get_node("CommissionBox").modulate=Color("b8dfca") if tool=="box" else Color.WHITE
	cut_bar.get_node("CommissionFree").modulate=Color("b8dfca") if tool=="free" else Color.WHITE
	cut_bar.get_node("CommissionReset").disabled=loose.get("masks",[]).is_empty() and pending.is_empty()
	cut_bar.get_node("CommissionInside").disabled=pending.is_empty() and not restored
	cut_bar.get_node("CommissionOutside").disabled=pending.is_empty()
	if not pending.is_empty():
		hint.text=office.t("剪下圈内，或把它挖空。也可以直接重画。","Keep the marked part, cut a hole, or draw again.")
	elif restored:
		hint.text=office.t("剪下整张原图，或重新裁剪。","Keep the original picture or draw a new cut.")
	elif tool=="box":
		hint.text=office.t("拖出矩形，或拉动框角。","Drag a rectangle or adjust a corner.")
	else:
		hint.text=office.t("圈出想留下的形状，或从画片上划过。","Trace a shape or slice across the picture.")
	queue_redraw()

func _keep(outside:bool)->void:
	if pending.is_empty() and not restored:return
	var masks:Array=loose.masks.duplicate(true)
	if not pending.is_empty():masks.append({"path":pending.path,"outside":outside})
	if stock_slot>=0:
		# Keep the folio unchanged until release and confirmation. Never append
		# a mask to the library's shared source or save an uncut intermediate.
		if stock_slot in stock.removed or stock_slot not in stock.visible_indices():return
		var data:Dictionary=stock.data.cuts[stock_slot].duplicate(true)
		data.masks=masks
		stock.removed.append(stock_slot)
		stock.removed.sort()
		office.take_cut(stock,data,stock_slot)
		stock.queue_redraw()
	elif is_instance_valid(part):
		part.set_picture_masks(masks)
		office.composer.selected=part
		office.save_game()
	office.audio.play("PAPER_CUT")
	office.close_modal()

func _draw()->void:
	if loose.is_empty():
		DeskView.sheet(self,Rect2(33,52,430,66),true)
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("301c17a8"))
	var mat:Rect2=pose(loose)*rect(loose)
	DeskView.sheet(self,mat.grow(20),true)
	super._draw()

func _gui_input(e:InputEvent)->void:
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
		accept_event()
		office.close_modal()
		return
	if loose.is_empty():
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and not e.canceled:
			accept_event()
			_pick_picture(e.position)
		return
	if e is InputEventMouseMotion and active:
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT:track(e.position)
		else:release_hand()
		return
	if not e is InputEventMouseButton or e.button_index!=MOUSE_BUTTON_LEFT:return
	accept_event()
	if e.canceled:
		release_hand()
	elif e.pressed:
		origin=e.position
		start_cut(origin)
		_sync()
	elif active:
		track(e.position)
		prepare_cut()
		release_hand()
		_sync()
		if pending.is_empty():hint.text=office.t("请让裁剪线穿过图片。","Draw across the picture to separate it.")

func _notification(what:int)->void:
	if active and what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:release_hand()

func _exit_tree()->void:
	if not is_instance_valid(stock) or not stock.is_inside_tree() or not is_instance_valid(office) or not office.is_inside_tree():return
	if is_instance_valid(office.status):office.status.show()
	if is_instance_valid(office.ui) and office.ui.has_node("CommissionCut"):
		office.ui.get_node("CommissionCut").show()
	if office.stock_index!=old_index or stock.page!=old_page:
		office.stock_index=old_index
		office._show_stock(old_page)
