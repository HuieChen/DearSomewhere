extends Control

signal page_taken
const Slugs=preload("res://modules/letter_office/type_slugs.gd")
const Desk=preload("res://modules/letter_office/desk_view.gd")
# Key centres are in the original machine artwork coordinates.
const KEY_CENTRES=[Vector2(379,339),Vector2(407,345),Vector2(444,350),Vector2(479,356),Vector2(516,362),Vector2(557,371),Vector2(599,381),
	Vector2(357,353),Vector2(391,361),Vector2(425,367),Vector2(463,372),Vector2(497,379),Vector2(533,387),Vector2(573,393),
	Vector2(372,375),Vector2(406,383),Vector2(443,391),Vector2(479,397),Vector2(513,403),Vector2(552,408),Vector2(586,416),
	Vector2(358,392),Vector2(401,404),Vector2(432,410),Vector2(462,416),Vector2(492,422),Vector2(524,427),Vector2(566,436)]
const KEYS="qwertyuiopasdfghjklzxc⇧vbnm↵"
# Frame the entire machine and the loose sheet above the desk lip.
const ART_TO_DESK := Transform2D(Vector2(1.25,0), Vector2(0,1.25), Vector2(110,-56))
const SLOT=Rect2(355,191,362,120)
const STOCK_ART := Rect2(18,356,181,199)
const STOCK := Rect2(STOCK_ART.position+Vector2(47,40),Vector2(123,102))
const PAPER_EDGE=Vector2(407,249)
const PITCH=Vector2(9.4,14)
const ANGLE=.17
var office
var paper_face:Texture2D
var letters:=""
var loaded:=false
var pixel:=true
var marks:=""
var shift:=false
var held:=""
var pointer:=Vector2.ZERO
var feed:=0.0
var feeding:=false
var press_key:=""
var press_time:=0.0
var typing_navigation:=false
var selector:Button

func _ready()->void:
	name="OfficeTypewriter"
	size=Vector2(1440,810)
	focus_mode=FOCUS_ALL
	var draft:Dictionary=office.draft()
	letters=str(draft.get("ribbon",""))
	marks=str(draft.get("ribbon_styles","1".repeat(letters.length())))
	loaded=bool(draft.get("carriage_loaded",not letters.is_empty()))
	pixel=bool(draft.get("pixel_mode",true))
	feed=1.0 if loaded else 0.0
	selector=office.button(self,"",ART_TO_DESK * Rect2(654,365,34,22),change_mode,true)
	selector.name="SelectRibbon"
	refresh()
	grab_focus()

func refresh()->void:
	selector.accessibility_description=office.t("F2 切换字模","F2 switches the type slugs")
	selector.accessibility_name=office.t("字模 · 像素","Type · Pixel") if pixel else office.t("字模 · 常规","Type · Regular")
	if feeding:accessibility_description=""
	elif loaded:accessibility_description=office.t("Enter 换行，向上抽纸","Enter for a new line. Pull up to take.")
	elif held=="stock":accessibility_description=office.t("把纸的下沿送进滚筒","Guide the lower edge into the roller")
	else:accessibility_description=office.t("拿起左下角的信纸，送入滚筒","Take the loose sheet at lower left and feed it into the roller")
	queue_redraw()

func change_mode()->void:
	pixel=not pixel
	office.draft().pixel_mode=pixel
	office.defer_save()
	refresh()
	grab_focus()

func _draw()->void:
	Desk.draw_surface(self,true)
	draw_set_transform_matrix(ART_TO_DESK)
	draw_texture(Desk.machine_art(),Vector2.ZERO)
	if not loaded and not feeding and held!="stock":
		draw_texture_rect(Desk.Bitmap.texture(Desk.ART+"machine_stock.webp"),STOCK_ART,false)
	if loaded or feeding:
		var rows:=Slugs.wrap_all(letters)
		var strike_y:float=-37.0-(rows.size()-1)*PITCH.y
		var top:float=maxf(-196,strike_y-69)*feed
		var pull:=clampf((grip_start.y-pointer.y),0,125) if held=="out" else 0.0
		draw_set_transform_matrix(ART_TO_DESK * Transform2D(ANGLE,PAPER_EDGE+Vector2(0,-pull)))
		draw_rect(Rect2(0,top,237,-top+14),Color("f6e8ca"),true,-1,true)
		if paper_face:
			var exposed:=14.0-top
			draw_texture_rect_region(paper_face,Rect2(0,top,237,exposed),Rect2(Vector2.ZERO,Vector2(414,exposed*414.0/237.0)))
		if feed>.99:Slugs.paint_mixed(self,letters,marks,Vector2(8,strike_y),PITCH,top+2)
		# Restore the original roller, end knobs and front paper bail over the entering sheet.
		draw_set_transform_matrix(ART_TO_DESK)
		var face:=PackedVector2Array([Vector2(351,253),Vector2(374,225),Vector2(404,219),Vector2(426,230),Vector2(445,239),Vector2(632,271),Vector2(665,260),Vector2(706,257),Vector2(728,288),Vector2(711,330),Vector2(679,354),Vector2(350,280)])
		var uv:=PackedVector2Array()
		for pt:Vector2 in face:uv.append(pt/Desk.machine_art().get_size())
		draw_colored_polygon(face,Color.WHITE,uv,Desk.machine_art())
	for i in KEYS.length():
		var c:=KEYS[i]
		var p:Vector2=KEY_CENTRES[i]
		draw_set_transform_matrix(ART_TO_DESK * Transform2D(.18,p))
		var ink=Color("783e2e") if press_key==c else Color("55453c")
		draw_string(office.FONT,Vector2(-9,3),c.to_upper() if shift else c,HORIZONTAL_ALIGNMENT_CENTER,18,10,ink)
	draw_set_transform_matrix(ART_TO_DESK * Transform2D(.18,Vector2(671,376)))
	draw_line(Vector2(-11,0),Vector2(11,0),Color("362f29"),5,true)
	draw_circle(Vector2(-9 if pixel else 9,0),5,Color("c4b19b"),true,-1,true)
	if held=="stock":
		draw_set_transform_matrix(ART_TO_DESK)
		var stock_at:=STOCK_ART.position+pointer-grip_start
		draw_texture_rect(Desk.Bitmap.texture(Desk.ART+"machine_stock.webp"),Rect2(stock_at,STOCK_ART.size),false)
	draw_set_transform(Vector2.ZERO)

var grip_start:=Vector2.ZERO

func _gui_input(e:InputEvent)->void:
	if feeding:return
	if e is InputEventMouseMotion:
		pointer=ART_TO_DESK.affine_inverse() * e.position
		if not held.is_empty():queue_redraw();accept_event()
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		pointer=ART_TO_DESK.affine_inverse() * e.position
		if e.pressed:
			grab_focus()
			if not loaded and STOCK.grow(10).has_point(pointer):
				held="stock";grip_start=pointer;refresh();accept_event();return
			if loaded and sheet_area().has_point(pointer):
				held="out";grip_start=pointer;accept_event();return
			if loaded:
				for i in KEYS.length():
					var d:Vector2=(pointer-KEY_CENTRES[i])/Vector2(15,10)
					if d.length()<=1.1:tap(KEYS[i]);accept_event();return
				if Rect2(367,426,176,36).has_point(pointer):strike(" ");accept_event()
		else:
			var was:=held
			held=""
			if was=="stock" and SLOT.has_point(pointer):load_sheet()
			elif was=="out" and (grip_start.y-pointer.y>32 or grip_start.distance_to(pointer)>100):take_page()
			else:refresh()
			if not was.is_empty():accept_event()

func sheet_area()->Rect2:
	var extent:=minf(191,81+(Slugs.wrap_all(letters).size()-1)*PITCH.y)
	return Rect2(PAPER_EDGE+Vector2(8,-extent),Vector2(224,extent-12))

func load_sheet()->void:
	if loaded or feeding:return
	feeding=true
	office.audio.play("PAPER_SLIDE")
	refresh()
	var tw:=create_tween()
	tw.tween_method(func(v:float):feed=v;queue_redraw(),0.0,1.0,.24)
	tw.tween_callback(func():loaded=true;feeding=false;remember();refresh())

func strike(value:String)->void:
	if not loaded or feeding:return
	for c in value:
		if c!="\n" and c.unicode_at(0)<32:continue
		if pixel and c not in [" ","\n"] and not Slugs.ALPHABET.contains(c):continue
		if Slugs.wrap_all(letters+c).size()>Slugs.ROWS:break
		letters+=c
		marks+="1" if pixel else "0"
		press_key=c.to_lower();press_time=.12
	remember()
	office.audio.play("TYPE_KEY",.55)

func erase()->void:
	if loaded and not letters.is_empty():
		letters=letters.left(-1);marks=marks.left(-1);remember()

func tap(c:String)->void:
	if c=="⇧":shift=not shift;queue_redraw()
	elif c=="↵":strike("\n")
	else:strike(c.to_upper() if shift else c)

func _process(dt:float)->void:
	if press_time>0:
		press_time-=dt
		if press_time<=0:press_key="";queue_redraw()

func _input(event:InputEvent)->void:
	if not event is InputEventKey or not event.pressed or not is_visible_in_tree():return
	if event.keycode==KEY_ESCAPE:return
	if event.keycode==KEY_TAB:typing_navigation=true;return
	if typing_navigation and event.keycode in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:return
	var v:=get_viewport()
	if event.is_command_or_control_pressed():
		if event.keycode==KEY_V and loaded:strike(DisplayServer.clipboard_get().replace("\r\n","\n").replace("\r","\n"))
		elif event.keycode in [KEY_ENTER,KEY_KP_ENTER] and loaded:take_page()
		else:return
	elif event.alt_pressed:return
	elif event.keycode==KEY_F2:change_mode()
	elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		if loaded:strike("\n")
		else:load_sheet()
	elif event.keycode==KEY_BACKSPACE:erase()
	elif event.unicode>=32:strike(String.chr(event.unicode))
	else:return
	typing_navigation=false;v.set_input_as_handled()

func remember()->void:
	var d:Dictionary=office.draft()
	d.ribbon=letters;d.ribbon_styles=marks;d.carriage_loaded=loaded;d.pixel_mode=pixel
	office.defer_save();queue_redraw()

func take_page()->void:
	if not loaded:return
	var d:Dictionary=office.draft()
	d.typed_body=letters;d.typed_styles=marks;d.erase("folding")
	office.composer.typed_body=letters;office.composer.typed_styles=marks
	office.composer.queue_redraw()
	loaded=false;letters="";marks="";feed=0.0
	remember();cancel_sheet()

func cancel_sheet()->void:
	remember()
	if office.save_game():page_taken.emit()

