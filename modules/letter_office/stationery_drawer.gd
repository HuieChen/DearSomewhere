extends Control

const Desk=preload("res://modules/letter_office/desk_view.gd")
const Tools=preload("res://modules/letter_office/desk_tools.gd")
const APERTURE:=Rect2(174,248,1092,419)
const CREAM:=Rect2(59,76,282,157)
const KRAFT:=Rect2(402,76,282,157)
const KIT:=Rect2(756,58,286,202)
const TRAVEL:=316.0
var office
var tabletop: Texture2D
var tray:Control
var hand:Control
var held:=""
var pickup:=Vector2.ZERO
var offset:=Vector2.ZERO
var moving:=false
var opening:=true
var leaving:=false

func _ready()->void:
	size=Desk.SURFACE.size
	mouse_filter=MOUSE_FILTER_STOP
	var aperture:=Control.new()
	aperture.position=APERTURE.position
	aperture.size=APERTURE.size
	aperture.clip_contents=true
	add_child(aperture)
	tray=Control.new()
	tray.size=APERTURE.size
	tray.position.y=-TRAVEL
	aperture.add_child(tray)
	tray.draw.connect(_paint_tray)
	add_item("cream",CREAM,office.t("取暖白信封","Take the cream envelope"))
	add_item("kraft",KRAFT,office.t("取牛皮信封","Take the kraft envelope"))
	add_item("tools",KIT,office.t("取用裁贴工具","Use the collage tools"))
	hand=Control.new()
	hand.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(hand)
	hand.draw.connect(_paint_held)
	var slide:=create_tween()
	slide.tween_property(tray,"position:y",0.0,.29).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	slide.tween_callback(func():
		opening=false
		var stocked:="Supply_kraft" if office.draft().get("envelope_stock")=="kraft" else "Supply_cream"
		tray.get_node(stocked).grab_focus())

func add_item(kind:String,bounds:Rect2,title:String)->void:
	var item:Button=office.button(tray,"",bounds,func():
		if not opening and not moving:take(kind),true)
	item.name="Supply_"+kind
	item.accessibility_name=title
	if kind!="tools":
		item.gui_input.connect(_on_item.bind(kind,item))

func _on_item(event:InputEvent,kind:String,item:Button)->void:
	if opening or leaving or not event is InputEventMouse:return
	var point:Vector2=item.get_global_transform()*event.position
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			held=kind;pickup=point;offset=event.position
		elif held==kind:
			if moving:
				if point.distance_to(pickup)>20:take(kind)
				item.accept_event()
			clear_hand.call_deferred()
	elif event is InputEventMouseMotion and held==kind and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		if point.distance_to(pickup)>8:moving=true
		if moving:
			hand.position=point-offset
			hand.queue_redraw()
			tray.queue_redraw()

func take(kind:String)->void:
	if leaving:return
	leaving=true
	var shut:=create_tween()
	shut.tween_property(tray,"position:y",-TRAVEL,.16).set_trans(Tween.TRANS_SINE)
	shut.tween_callback(func():office.take_supply.call_deferred(kind))

func clear_hand()->void:
	held="";moving=false
	hand.queue_redraw();tray.queue_redraw()

func _paint_held()->void:
	if moving:paint_envelope(hand,Rect2(Vector2.ZERO,CREAM.size),held)

static func paint_envelope(canvas:CanvasItem,r:Rect2,kind:String)->void:
	var kraft:=kind=="kraft"
	var left:=r.position
	var right:=Vector2(r.end.x,left.y)
	var tip:=left+r.size*Vector2(.5,.60)
	var bottom_left:=Vector2(left.x,r.end.y)
	canvas.draw_rect(Rect2(left+Vector2(1.5,3),r.size),Color(.26,.17,.09,.23))
	canvas.draw_rect(r,Color("c7a278") if kraft else Color("dedbcf"))
	canvas.draw_colored_polygon(PackedVector2Array([bottom_left,left+r.size*Vector2(.5,.37),r.end]),Color("e1c298") if kraft else Color("edeadd"))
	canvas.draw_colored_polygon(PackedVector2Array([left,right,tip]),Color("d9b586") if kraft else Color("e8e5d8"))
	preload("res://scripts/ui/paper_fibre.gd").rect(canvas,r)
	canvas.draw_polyline(PackedVector2Array([left,tip,right]),Color("a7784d") if kraft else Color("bdac90"),maxf(1,r.size.x*.005),true)

func _draw()->void:
	Desk.draw_surface(self,true)
	if tabletop:
		# The drawer slides out below the front edge of the same desktop.
		var crop := Rect2(tabletop.get_size()*Vector2(0,.56),tabletop.get_size()*Vector2(1,.34))
		draw_texture_rect_region(tabletop,Rect2(0,0,1440,APERTURE.position.y),crop)
	draw_rect(Rect2(APERTURE.position, Vector2(APERTURE.size.x, 340)),Color("412d23"))

func _paint_tray()->void:
	tray.draw_texture_rect(Desk.Bitmap.texture(Desk.ART+"supply_drawer.webp"),Rect2(0,0,1092,386),false)
	for kind:String in ["cream","kraft"]:
		var r:=CREAM if kind=="cream" else KRAFT
		for delta in [Vector2(-5,7),Vector2(4,4),Vector2.ZERO]:
			if delta==Vector2.ZERO and held==kind and moving:continue
			paint_envelope(tray,Rect2(r.position+delta,r.size),kind)
	Tools.paint(tray,"tape",Rect2(KIT.position+Vector2(19,20),Vector2(132,70)))
	Tools.paint(tray,"knife",Rect2(KIT.position+Vector2(25,124),Vector2(232,35)))
