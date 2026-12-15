extends Control

const Desk=preload("res://modules/letter_office/desk_view.gd")
const Sheet=preload("res://extensions/collage_letter/scripts/letter_paper.gd")
const APERTURE:=Rect2(415,574,610,236)
const TRAVEL:=175.0
const PAPER_STYLES:={"ivory_sheet":1,"warm_sheet":3}
const SUPPLIES:={
	"cream":Rect2(48,59,111,59),
	"kraft":Rect2(180,59,111,59),
	"ivory_sheet":Rect2(330,52,92,73),
	"warm_sheet":Rect2(467,52,92,73)
}
var office
var tray:Control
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
	office.label(tray,office.t("信封","Envelopes"),Rect2(74,149,200,32),20,Color("f3ddaf"))
	office.label(tray,office.t("信纸","Paper"),Rect2(425,149,128,32),20,Color("f3ddaf"))
	var close:Button=office.button(tray,"×",Rect2(551,6,36,34),office.close_modal,true)
	close.name="CloseStationery"
	close.text=""
	Desk.Art.label(close,"close")
	close.accessibility_name=office.t("合上抽屉","Close the drawer")
	add_item("cream",office.t("暖白信封","Cream envelope"))
	add_item("kraft",office.t("牛皮信封","Kraft envelope"))
	add_item("ivory_sheet",office.t("暖白信纸","Ivory paper"))
	add_item("warm_sheet",office.t("淡杏信纸","Warm paper"))
	var slide:=create_tween()
	slide.tween_property(tray,"position:y",0.0,.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	slide.tween_callback(func():
		opening=false
		var key:="Supply_kraft" if office.draft().get("envelope_stock")=="kraft" else "Supply_cream"
		tray.get_node(key).grab_focus())

func add_item(kind:String,title:String)->void:
	var item:Button=office.button(tray,"",SUPPLIES[kind],func():take(kind),true)
	item.name="Supply_"+kind
	item.accessibility_name=office.t("换用","Use")+" "+title
	item.tooltip_text=title

func take(kind:String)->void:
	if opening or leaving:return
	leaving=true
	var shut:=create_tween()
	shut.tween_property(tray,"position:y",-TRAVEL,.16).set_trans(Tween.TRANS_SINE)
	shut.tween_callback(func():office.take_supply.call_deferred(kind))

static func paint_envelope(canvas:CanvasItem,r:Rect2,kind:String)->void:
	Desk.Art.place(canvas,"kraft" if kind=="kraft" else "cream",r,3.0)

func _paint_tray()->void:
	var wood := Desk.Art.get_art("drawer")
	tray.draw_texture_rect(wood,Rect2(Vector2.ZERO,APERTURE.size),false)
	for kind:String in SUPPLIES:
		var bounds:Rect2=SUPPLIES[kind]
		if PAPER_STYLES.has(kind):
			Sheet.paint(tray,Rect2(bounds.position+Vector2(3,4),bounds.size),PAPER_STYLES[kind],true)
			Sheet.paint(tray,bounds,PAPER_STYLES[kind],true)
		else:
			paint_envelope(tray,bounds,kind)
