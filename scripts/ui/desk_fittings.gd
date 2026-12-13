extends RefCounted
## Reusable silhouettes for the same physical action. Only the ink and edge
## change on hover. The controls keep their fonts, callbacks and hit boxes.
const GRAIN := preload("res://assets/authoring/dialogue_20261105/paper_dialogue_weak_v3.png")
static var cuts:Dictionary = {}

# The middle stretches, leaving the fold, punched ends and tab tips intact.
static func _shape(kind:String) -> Texture2D:
	if cuts.has(kind):return cuts[kind]
	var width:=128
	var outline:=""
	match kind:
		"corner":
			width=48
			outline='<path fill="#fff" d="M4 2 L34 1 46 13 47 44 43 47 3 46 1 43 2 6Z"/><path fill="#c6ac8b" d="M34 1 46 13 34 14Z"/><path fill="none" stroke="#ac8968" d="M34 2 34 14 46 13"/>'
		"ribbon":
			outline='<path fill="#fff" d="M1 2 126 1 115 24 127 46 1 47Z"/><path stroke="#bc997a" stroke-width="1" fill="none" d="M6 6H118L109 24 118 42H5"/>'
		"ticket":
			outline='<path fill="#fff" d="M2 2 126 1 126 18Q115 24 126 30L126 46 2 47 2 30Q13 24 2 18Z"/><path stroke="#aa8566" stroke-dasharray="3 2" d="M12 5V43 M116 5V43"/>'
		"seal":
			outline='<path fill="#fff" d="M1 8 8 1 120 1 127 8 127 40 120 47 8 47 1 40Z"/><path stroke="#88a296" stroke-width="1.2" fill="none" d="M5 10 10 5H118L123 10V38L118 43H10L5 38Z"/>'
		_:
			push_error("Unknown desk cut "+kind)
			return null
	var image:=Image.new()
	var svg:='<svg width="%d" height="96" viewBox="0 0 %d 48" xmlns="http://www.w3.org/2000/svg">%s</svg>'%[width*2,width,outline]
	if image.load_svg_from_string(svg)!=OK:return null
	image.fix_alpha_edges()
	image.shrink_x2()
	image.generate_mipmaps()
	cuts[kind]=ImageTexture.create_from_image(image)
	return cuts[kind]

static func stock(kind:String, tint:Color, inset:Vector2) -> StyleBoxTexture:
	var box:=StyleBoxTexture.new()
	if kind=="paper":
		box.texture=GRAIN
		box.region_rect=Rect2(456,410,1970,364)
	else:
		box.texture=_shape(kind)
		for edge:Side in [SIDE_LEFT,SIDE_RIGHT]:
			box.set_texture_margin(edge,17 if kind!="corner" else 15)
		for edge:Side in [SIDE_TOP,SIDE_BOTTOM]:
			box.set_texture_margin(edge,7 if kind!="corner" else 15)
	box.modulate_color=tint
	box.content_margin_left=inset.x
	box.content_margin_right=inset.x
	box.content_margin_top=inset.y
	box.content_margin_bottom=inset.y
	return box

static func surface(button:BaseButton,kind:String,tint:Color,inset:Vector2) -> void:
	for state:String in ["normal","disabled","hover","pressed","hover_pressed","focus"]:
		var shade:=tint
		match state:
			"hover":shade=tint.lightened(.46)
			"pressed","hover_pressed":shade=tint.darkened(.13)
			"disabled":shade=Color(tint,.68)
			"focus":shade=Color("487e7359")
		button.add_theme_stylebox_override(state,stock(kind,shade,inset if state!="focus" else Vector2.ZERO))

# A pair of handwritten choices shares one ruled address card. A pencil
# circle remains after selection and follows edits restored from the draft.
static func address_card(parent:Control,span:float) -> void:
	var slip:=Control.new()
	slip.name="AddressCard"
	slip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	slip.position=Vector2(12,0)
	slip.size=Vector2(span,148)
	parent.add_child(slip)
	slip.draw.connect(func():
		slip.draw_texture_rect_region(GRAIN,Rect2(Vector2.ZERO,slip.size),Rect2(490,430,720,295),Color("fff3df"))
		slip.draw_line(Vector2(12,73),Vector2(span-12,73),Color("a280645e"),1.6,true)
		slip.draw_line(Vector2(43,8),Vector2(43,140),Color("a04c4340"),1.6,true))

static func choice(button:Button) -> void:
	for state:String in ["normal","disabled","hover","pressed","hover_pressed","focus"]:
		var wash:=StyleBoxFlat.new()
		wash.bg_color=Color.TRANSPARENT if state in ["normal","disabled"] else Color("4e776638")
		wash.content_margin_left=47
		wash.content_margin_right=6
		button.add_theme_stylebox_override(state,wash)
	button.draw.connect(func():
		var p:=Vector2(23,button.size.y*.5)
		button.draw_arc(p,9,.14,TAU+.06,32,Color("846f5b"),1.8,true)
		if button.get_meta("chosen",false):
			button.draw_circle(p,5,Color("365f53"),true,-1,true))

# Only tools that can be used are laid out. This keeps the strip in one
# piece when there is no history, or the player has not picked up a sheet.
static func packing_strip(parent:Control,actions:Array[Button]) -> void:
	var strip:=Control.new()
	strip.name="PackingTools"
	strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(strip)
	parent.move_child(strip,actions[0].get_index())
	for action in actions:
		for state:String in ["normal","pressed","hover","hover_pressed","disabled","focus"]:
			var wash:=StyleBoxFlat.new()
			wash.bg_color=Color.TRANSPARENT if state in ["normal","disabled"] else Color("58836f38")
			action.add_theme_stylebox_override(state,wash)
	var redraw:=func():
		if not is_instance_valid(strip) or not strip.is_inside_tree():return
		for action in actions:
			if not is_instance_valid(action):return
		var x:=73.0
		for action in actions:
			if action.visible:
				action.position.x=x
				x+=action.size.x+14
		strip.visible=x>73
		strip.position=Vector2(66,436)
		strip.size=Vector2(x-73,60)
		strip.queue_redraw()
	strip.draw.connect(func():
		strip.draw_texture_rect_region(GRAIN,Rect2(Vector2.ZERO,strip.size),Rect2(560,460,1110,174),Color("ffeece"))
		for action in actions:
			if action.visible and action.position.x>73:
				var x:=action.position.x-73
				strip.draw_line(Vector2(x,10),Vector2(x,50),Color("926f50a0"),1.5,true))
	for action in actions:action.visibility_changed.connect(redraw)
	redraw.call()
