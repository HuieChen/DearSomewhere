extends RefCounted
## A small cut-paper kit. Coordinates are local to each tool, not screen pixels.
## The contours are shared by the actual item, the cursor and the pick mask.
const PAGES:=["#ecd3b6","#f5e4c1","#d3ae7c","#ebcf92"]
const STOCK:=["#ecd39b","#f1e7cd","#dbdac5","#476760","#ecc5a0","#c4d1c6","#f6ebd5","#ced0b1"]
const CUTS:=[
	"M1 1L125 0 126 37 0 38Z",
	"M0 0L126 1 125 38 2 37 2 24Z",
	"M1 0L126 0 125 24 126 37 0 38Z"
]
const TOOLS:={
	"seal":[53,139, '<path fill="#37443d" d="M13 65C12 41 1 30 5 14Q8 0 27 0Q48 1 48 19C48 37 38 43 38 66L39 92 14 92Z"/><path fill="#5c7164" d="M13 72C15 44 1 32 5 14Q9 -1 30 1Q43 3 40 21L31 47 26 81 12 84Z"/><path fill="#b97e43" d="M10 84L42 84 42 96 47 110 52 114 52 138 1 138 1 114 5 110 11 96Z"/><path fill="#e2b76d" d="M10 84H42V91H10ZM1 114L38 112V131L1 132Z"/>'],
	"candle":[138,134,'<path d="M98 98C146 42 139 114 109 108" stroke="#bd8948" stroke-width="8" fill="none"/><path fill="#efcf92" d="M24 98V16Q25 7 58 7T91 14L93 98Z"/><path fill="#ffedbd" d="M24 16Q24 7 58 7L72 8 66 16 67 100H25Z"/><path fill="#513423" d="M54 15L53 0H57L59 15Z"/><path fill="#a66836" d="M3 91L114 90 107 104 87 115 94 130 21 130 28 114 11 105Z"/><path fill="#e0ab59" d="M3 89L114 88 112 96 6 97ZM22 124L92 123 95 131 19 132Z"/>'],
	"spoon":[320,97,'<path fill="#bf844b" d="M99 25H196V44H99Z"/><path fill="#432f23" d="M161 21L287 15Q318 11 319 33T289 55L160 47Z"/><path fill="#765039" d="M161 21L289 15Q312 13 316 30L161 34Z"/><path fill="#bc7040" d="M1 25L119 25Q117 94 60 94Q11 94 1 25Z"/><path fill="#e3a366" d="M1 25C1 -5 118 -5 119 25Q117 43 54 46L36 58 27 44Q1 39 1 25Z"/><ellipse fill="#754027" cx="60" cy="24" rx="51" ry="17"/>'],
	"knife":[185,28,'<path fill="#dbd4b9" d="M0 14L43 2 72 4 72 24 39 24Z"/><path fill="#a99f86" d="M0 14L43 14 43 24Z"/><path fill="#3e5451" d="M43 1H174Q185 1 185 14T174 27L43 26Z"/><path fill="#708074" d="M43 1L174 0 184 7 43 10Z"/><path fill="#cb9c56" d="M42 1H52V26H42Z"/>'],
	"tape":[98,52,'<g transform="translate(98 0) scale(-1 1)"><path fill="#be9d6b" d="M1 14H66V39Q63 51 33 51T1 39Z"/><ellipse fill="#efdaae" cx="33" cy="14" rx="32.5" ry="13.5"/><ellipse fill="#866444" cx="33" cy="14" rx="20" ry="8"/><path fill="#ecd7a7" d="M32 27Q59 24 98 24L94 32 98 44 34 51Z"/></g>'],
	"packet":[92,77,'<path fill="#d4b078" d="M10 2H81L92 71 78 77 0 72Z"/><path fill="#f2debb" d="M10 2L82 2 73 74 0 72Z"/><path fill="#c39969" d="M5 30L75 36 79 7 10 4Z"/><path fill="#e2c899" d="M0 28L11 0 81 1 73 30Z"/>'],
	"pellets":[94,70,'<path fill="#8b3826" d="M30 8L51 1 67 12 64 30 36 35 24 24ZM0 39L16 27 38 35 37 56 19 68 3 59ZM50 41L80 30 93 43 88 65 67 69 50 58Z"/><path fill="#c25c37" d="M25 12L50 1 67 12 47 23ZM1 40L15 27 38 35 22 49ZM50 42L80 30 93 43 69 52Z"/>'],
	"pellet":[20,16,'<path fill="#993e27" d="M1 3L12 0 20 5 17 15 5 16 0 12Z"/><path fill="#ce653d" d="M1 3L12 0 20 5 9 9Z"/>'],
	"matches":[115,72,'<path fill="#d8ae6b" d="M5 0L107 1 115 49 114 72H0V49Z"/><path fill="#617261" d="M5 0L107 1 114 48 0 48Z"/><path fill="#653921" d="M4 51H111V69H4Z"/><path d="M46 27L57 14 72 22 85 16 72 28 58 22Z" fill="#f5deb4"/>'],
	"wax":[64,56,'<path fill="#913721" d="M2 21L10 7 26 2 48 4 60 14 63 33 52 49 37 54 18 52 5 41Z"/><ellipse cx="32" cy="27" rx="25" ry="21" fill="#ba502c"/><path fill="none" stroke="#f0a767" stroke-width="3" d="M18 40L46 13M26 33L22 21M34 24L33 12M26 33L39 33M34 24L46 24"/>'],
	"glue":[32,36,'<path fill="#ad6934" d="M6 7H26L27 12 32 17V36H0V17L5 12Z"/><path fill="#efd9ac" d="M4 18H28V31H4ZM5 1H27V7H5Z"/>'],
	"brush":[94,18,'<path fill="#70432a" d="M18 4H90L94 9 90 14H18Z"/><path fill="#eacb9a" d="M0 10L13 1 22 4V15L12 17Z"/><path fill="#b38644" d="M21 3H30V15H21Z"/>'],
	"pen":[94,18,'<path fill="#4a5e67" d="M19 5L92 2 94 11 18 14Z"/><path fill="#dfb35e" d="M0 10L13 2 20 5 20 14 13 16Z"/>'],
	"close":[38,37,'<path fill="#ffebc5" d="M1 0H31L38 7V37L0 36Z"/><path stroke="#3c625a" stroke-width="4" d="M15 15L23 23M23 15L15 23"/>'],
	"label":[174,44,'<path fill="#efdab6" d="M1 2L173 0 174 43 0 44Z"/>'],
	"folio":[638,570,'<path fill="#464638" d="M3 18L17 5 583 5 597 14 601 556 591 568 3 567Z"/><path fill="#70745a" d="M1 16L14 2 586 1 596 11 594 554 2 558Z"/><path fill="#565d4c" d="M35 2H44V555H34Z"/><path fill="#b89a69" d="M67 28L573 14 579 541 60 545Z"/><path fill="#d8bb8b" d="M63 15L581 23 576 534 59 541Z"/><path fill="#f2dfbd" d="M57 19L576 15 574 530 59 534Z"/><path fill="#ab532d" d="M571 247L636 246 638 296 570 296Z"/>'],
	"drawer":[610,236,'<path fill="#69351c" d="M0 0H610V236H0Z"/><path fill="#a86637" d="M13 14H598V191H13Z"/><path fill="#d19250" d="M1 0H609V8H1ZM0 187H610V194H0Z"/><path fill="#854924" d="M0 194H610V236H0Z"/><path fill="#d7a261" d="M269 204H342V218H269Z"/>'],
	"tray":[345,173,'<path fill="#444c41" d="M0 6L340 1 345 169 5 173Z"/><path fill="#8c9278" d="M4 1H342V161H2Z"/><path fill="#676f5e" d="M11 12L334 10 332 152H10Z"/>']
}

static var textures:Dictionary={}

static func _shape(item:String)->Array:
	if item=="beads":
		# The small kit and the close-up share the two cutouts, including
		# the space between grains used by the hit mask.
		var packet: String=TOOLS.packet[2]
		var grains: String=TOOLS.pellets[2]
		return [200,94,'<g transform="translate(94 0) scale(1.15 1)">%s</g><g transform="translate(0 24)">%s</g>' % [packet,grains]]
	if TOOLS.has(item):return TOOLS[item]
	if item=="case":return [334,158,'<path fill="#515646" d="M0 0H333V158H0Z"/><path fill="#73795e" d="M12 1H334V150H12Z"/><path fill="#c8ac7f" d="M113 48H232V96H113Z"/>']
	if item=="kit":return TOOLS.drawer
	if item.begins_with("cut"):
		var v:=item.trim_prefix("cut").to_int()
		return [126,38,'<path fill="%s" d="%s"/>' % [STOCK[v],CUTS[v%3]]]
	if item.begins_with("sheet"):
		var v:=item.trim_prefix("sheet").to_int()
		return [374,520,'<path fill="%s" d="M0 1L374 0 372 518 241 520 2 519Z"/>' % PAGES[v]]
	assert(item in ["cream","cream_front","kraft","kraft_front"],"Unknown office prop "+item)
	var kraft:=item.begins_with("kraft")
	var stock:="#d1a36a" if kraft else "#f2dfbb"
	var face:='<path fill="%s" d="M0 0L440 1 439 245 1 244Z"/>' % stock
	if not item.ends_with("_front"):
		face+='<path fill="%s" d="M0 0L220 105 440 1 440 242 218 97 1 243Z"/>' % ("#bd8b50" if kraft else "#dec69e")
		face+='<path fill="%s" d="M0 0L220 111 440 1Z"/>' % ("#e1b47a" if kraft else "#f7e7c7")
	return [440,245,face]

static func get_art(item:String)->Texture2D:
	if not textures.has(item):
		var shape:=_shape(item)
		var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">%s</svg>' % [shape[0],shape[1],shape[0],shape[1],shape[2]]
		var image:=Image.new()
		var err:=image.load_svg_from_string(svg,2.0 if shape[0]<200 else 1.0)
		if err!=OK:
			push_error("Letter office vector unavailable: "+item)
			return null
		textures[item]=ImageTexture.create_from_image(image)
	return textures[item]

static func place(canvas:CanvasItem,item:String,area:Rect2,lift:=0.0)->void:
	var tex:=get_art(item)
	if lift>0:
		canvas.draw_texture_rect(tex,Rect2(area.position+Vector2(.65,1)*lift,area.size),false,Color("45271346"))
	canvas.draw_texture_rect(tex,area,false)

static func label(button: Button, item: String, ink := Color("623c2b")) -> void:
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		var style := StyleBoxTexture.new()
		style.texture = get_art(item)
		style.modulate_color = Color("ffe4bf") if "pressed" in state else (Color(1.08,1.06,1) if state=="hover" else Color.WHITE)
		button.add_theme_stylebox_override(state,style)
	for key in ["font_color","font_focus_color","font_pressed_color","font_hover_color","font_hover_pressed_color"]:
		button.add_theme_color_override(key,ink)
	button.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
	button.add_theme_constant_override("outline_size",0)
