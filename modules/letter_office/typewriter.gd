extends Control

signal page_taken
const Slugs=preload("res://modules/letter_office/type_slugs.gd")
const Desk=preload("res://modules/letter_office/desk_view.gd")
# Key centres are in the machine sprite coordinates.
const KEY_CENTRES=[Vector2(375,351),Vector2(413,354),Vector2(453,357),Vector2(492,360),Vector2(533,364),Vector2(573,367),Vector2(613,370),
	Vector2(358,374),Vector2(399,377),Vector2(439,380),Vector2(479,384),Vector2(521,387),Vector2(561,390),Vector2(603,394),
	Vector2(359,399),Vector2(399,402),Vector2(438,405),Vector2(478,409),Vector2(521,412),Vector2(562,415),Vector2(603,419),
	Vector2(345,423),Vector2(386,426),Vector2(427,429),Vector2(467,433),Vector2(509,436),Vector2(551,440),Vector2(593,443)]
const KEYS="qwertyuiopasdfghjklzxc⇧vbnm↵"
# Frame the entire machine and the loose sheet above the desk lip.
const ART_TO_DESK := Transform2D(Vector2(1.25,0), Vector2(0,1.25), Vector2(110,-56))
const SLOT=Rect2(355,191,362,120)
const STOCK_ART := Rect2(18,356,181,199)
const STOCK := Rect2(STOCK_ART.position+Vector2(47,40),Vector2(123,102))
const PAPER_EDGE=Vector2(408,222)
const PITCH=Vector2(9.4,14)
const ANGLE=.08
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
	if not loaded and not feeding and held!="stock":
		draw_texture_rect(Desk.Bitmap.texture(Desk.ART+"machine_stock.webp"),STOCK_ART,false)
	if loaded or feeding:
		var rows:=Slugs.wrap_all(letters)
		var strike_y:float=-37.0-(rows.size()-1)*PITCH.y
		var top:float=maxf(-196,strike_y-69)*feed-sheet_pull
		draw_set_transform_matrix(ART_TO_DESK * Transform2D(ANGLE,PAPER_EDGE))
		draw_rect(Rect2(0,top,237,-top+14),Color("f6e8ca"),true,-1,true)
		if paper_face:
			var exposed:=14.0-top
			draw_texture_rect_region(paper_face,Rect2(0,top,237,exposed),Rect2(Vector2.ZERO,Vector2(414,exposed*414.0/237.0)))
		else:
			var exposed:=14.0-top
			preload("res://scripts/ui/paper_fibre.gd").rect(self,Rect2(0,top,237,exposed),Rect2(0,0,1,exposed/316.0))
		if feed>.99:Slugs.paint_mixed(self,letters,marks,Vector2(8,strike_y-sheet_pull),PITCH,top+2)
	# Draw the machine once so its translucent roller edge composites over the sheet once.
	draw_set_transform_matrix(ART_TO_DESK)
	draw_texture(Desk.Bitmap.texture(Desk.ART+"seated_machine.webp"),Vector2.ZERO)
	for i in KEYS.length():
		var c:=KEYS[i]
		var p:Vector2=KEY_CENTRES[i]
		draw_set_transform_matrix(ART_TO_DESK * Transform2D(ANGLE,p))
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
var sheet_pull:=0.0
var pull_at_press:=0.0

func _gui_input(e:InputEvent)->void:
	if feeding:return
	if e is InputEventMouseMotion:
		pointer=ART_TO_DESK.affine_inverse() * e.position
		if held=="out":update_pull()
		if not held.is_empty():queue_redraw();accept_event()
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		pointer=ART_TO_DESK.affine_inverse() * e.position
		if e.pressed:
			grab_focus()
			if not loaded and STOCK.grow(10).has_point(pointer):
				held="stock";grip_start=pointer;refresh();accept_event();return
			if loaded and exposed_paper().has_point((pointer-PAPER_EDGE).rotated(-ANGLE)):
				held="out";grip_start=pointer;pull_at_press=sheet_pull;accept_event();return
			if loaded:
				for i in KEYS.length():
					var d:Vector2=(pointer-KEY_CENTRES[i])/Vector2(15,10)
					if d.length()<=1.1:tap(KEYS[i]);accept_event();return
				if Rect2(355,444,215,28).has_point(pointer):strike(" ");accept_event()
		else:
			var was:=held
			if was=="out":update_pull()
			held=""
			if was=="stock" and SLOT.has_point(pointer):load_sheet()
			elif was=="out" and sheet_pull>32:take_page()
			else:refresh()
			if not was.is_empty():accept_event()

func update_pull()->void:
	sheet_pull=clampf(pull_at_press+(grip_start-pointer).rotated(-ANGLE).y,0,125)

func exposed_paper()->Rect2:
	var top:=maxf(-196,-106.0-(Slugs.wrap_all(letters).size()-1)*PITCH.y)-sheet_pull
	return Rect2(0,top,237,-top-10)

func sheet_area()->Rect2:
	return Transform2D(ANGLE,PAPER_EDGE)*exposed_paper()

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
	if held!="out" and sheet_pull>0:
		sheet_pull=move_toward(sheet_pull,0.0,dt*280)
		queue_redraw()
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

