extends RefCounted
## Shared shoreline, bottle shapes and offline arrivals. Never opens the player's draft.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Letters=preload("../desk_correspondence.gd")
const SHORE=preload("res://assets/authoring/opening_cover_20261204/cover_background_2x.png")
const SAVE:="user://solmere_sea_mail.json"
const ARRIVALS:=[1,3,6,9,12]
const OFFLINE:="暂未开放实际联网通信功能"
const OFFLINE_EN:="Online messaging is not available yet."
const INK:=Color("254e50")
static var water_shader:Shader

# A single strip of coast for incoming and outgoing mail. Motion starts below the horizon.
static func water(parent:Control,behind:=false)->TextureRect:
	if water_shader==null:
		water_shader=Shader.new()
		water_shader.code="""shader_type canvas_item;
render_mode unshaded;
void fragment(){
	vec2 sea=UV;
	float depth=smoothstep(0.34,0.95,sea.y);
	float swell=sin(sea.x*7.2+sea.y*12.0+TIME*1.26);
	float curl=sin(sea.x*14.5-sea.y*18.0-TIME*1.64);
	sea.y+=depth*(swell*0.009+curl*0.004+sin(TIME*1.02)*0.006);
	sea.x+=depth*(0.007*sin(sea.y*22.0+TIME*0.9)+0.004*swell);
	COLOR=texture(TEXTURE,vec2(0.014,0.251)+sea*0.432);
}"""
	var surface:=TextureRect.new()
	surface.name="ShoreBreak"
	surface.texture=SHORE
	surface.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	surface.size=Vector2(1440,810)
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surface.show_behind_parent=behind
	var mat:=ShaderMaterial.new()
	mat.shader=water_shader
	surface.material=mat
	parent.add_child(surface)
	return surface

static func load_log()->Dictionary:
	var log:={"day":1,"opened":[]}
	if not FileAccess.file_exists(SAVE):return log
	var data=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if data is Dictionary and data.get("opened") is Array and typeof(data.get("day")) in [TYPE_FLOAT,TYPE_INT]:
		log.day=clampi(int(data.day),1,5)
		log.opened=data.opened
	else:log.blocked=true
	return log

static func write_log(log:Dictionary)->bool:
	if log.get("blocked",false):return false
	var file:=FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
	if not file:return false
	file.store_string(JSON.stringify(log));file.flush()
	var err:=file.get_error()
	file.close()
	return err==OK and DirAccess.rename_absolute(SAVE+".tmp",SAVE)==OK

static func arrived(day:int)->Dictionary:
	var log:=load_log()
	if day>int(log.day):
		log.day=clampi(day,1,5)
		write_log(log)
	return log

static func list_mail(log:Dictionary,opened:bool)->Array[int]:
	var ids:Array[int]=[]
	var count:=mini(ARRIVALS[int(log.day)-1],Letters.sea_letters.size())
	for i in range(count-1,-1,-1):
		if log.opened.has(Letters.sea_letters[i].letter_id)==opened:ids.append(i)
	return ids

static func mark(id:int,day:int)->bool:
	var log:=arrived(day)
	var key:String=Letters.sea_letters[id].letter_id
	if log.opened.has(key):return true
	log.opened.append(key)
	return write_log(log)

static func caption_line(parent:Node,caption:String,area:Rect2,point:int,ink:Color)->Label:
	# Set a single line before mounting. Wrapped labels initially measured at
	# zero width can otherwise acquire one row per character.
	var line:=Label.new()
	line.autowrap_mode=TextServer.AUTOWRAP_OFF
	line.clip_text=true
	line.position=area.position
	line.size=area.size
	line.text=caption
	line.add_theme_font_size_override("font_size",point)
	line.add_theme_color_override("font_color",ink)
	line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)
	return line

static func paper(parent:Node,caption:String,area:Rect2,point:=21)->Label:
	var line:=caption_line(parent,caption,area,point,INK)
	line.add_theme_font_override("font",UI.ACTION_FONT)
	line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	line.add_theme_stylebox_override("normal",UI.Fittings.stock("paper",UI.STOCK_TINT,Vector2(7,3)))
	return line

# Local coordinates along the glass, with the cork pointing to the right.
static func glass(c:CanvasItem,at:Vector2,s:float,angle:float,kind:=0)->void:
	var tint:Color=[Color("78beb1"),Color("83b5c7"),Color("6bb6a1"),Color("d1ac6e")][kind%4]
	c.draw_set_transform(at,angle,Vector2.ONE*s)
	var edge:=PackedVector2Array([Vector2(-57,-13),Vector2(-55,-18),Vector2(-49,-21),Vector2(12,-21),Vector2(22,-19),Vector2(34,-11),Vector2(47,-11),Vector2(47,11),Vector2(34,11),Vector2(22,19),Vector2(12,21),Vector2(-49,21),Vector2(-55,18),Vector2(-57,13),Vector2(-57,-13)])
	c.draw_colored_polygon(edge,tint)
	c.draw_polyline(edge,INK,2.7,true)
	c.draw_rect(Rect2(-47,-13,65,26),Color("fbebc2"))
	c.draw_rect(Rect2(-47,7,65,6),Color("d7b783"))
	c.draw_line(Vector2(14,-12),Vector2(14,9),Color("bd9262"),2,true)
	c.draw_rect(Rect2(-21,-13,5,26),Color("b86543"))
	c.draw_line(Vector2(-46,-16),Vector2(12,-16),Color("effce9"),3,true)
	c.draw_rect(Rect2(44,-9,17,18),Color("ac673d"))
	c.draw_rect(Rect2(44,-9,17,7),Color("e2ac63"))
	c.draw_rect(Rect2(44,-9,17,18),Color("693c29"),false,1.8,true)
	c.draw_rect(Rect2(39,-14,8,28),tint.lightened(.22))
	c.draw_rect(Rect2(39,-14,8,28),INK,false,1.8,true)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func badge(parent:Control,area:Rect2,day:int,english:bool,action:Callable)->Button:
	var b:=Button.new()
	b.name="SeaMail"
	b.flat=true
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	UI.place(b,parent,area)
	for key in ["normal","hover","pressed","hover_pressed"]:b.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus",UI.ink_focus())
	b.add_to_group("SeaMailBadges")
	b.set_meta("mail_day",day)
	b.set_meta("mail_en",english)
	update_badge(b)
	b.draw.connect(func():
		var caption:="Bottles" if b.get_meta("mail_en") else "漂流瓶"
		if b.name=="DeskSeaMail":caption="Sea mail" if b.get_meta("mail_en") else "海上来信"
		var n:=int(b.get_meta("unread",0))
		var pos:=Vector2(b.size.x*.5,b.size.y*.39)
		if b.is_hovered():pos.y-=3
		var scale_factor:=b.size.y/108.0
		glass(b,pos,.64*scale_factor,-1.02)
		var band:=Rect2(3,b.size.y-30,b.size.x-6,29)
		b.draw_style_box(UI.Fittings.stock("paper",UI.STOCK_TINT,Vector2.ZERO),band)
		b.draw_string(UI.ACTION_FONT,band.position+Vector2(0,21),caption,HORIZONTAL_ALIGNMENT_CENTER,band.size.x,18,INK)
		if n>0:
			var pin:=Vector2(b.size.x*.79,18)
			b.draw_circle(pin,19.0,Color("fff3ce"),true,-1,true)
			b.draw_circle(pin,16.5,Color("ae3f2e"),true,-1,true)
			b.draw_string(UI.ACTION_FONT,pin+Vector2(-18,7),str(n),HORIZONTAL_ALIGNMENT_CENTER,36,19,Color("fffbe3")))
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	b.pressed.connect(action)
	return b

static func update_badge(b:Button)->void:
	var n:=list_mail(arrived(int(b.get_meta("mail_day"))),false).size()
	b.set_meta("unread",n)
	b.tooltip_text=("Sea mail · %d unread" if b.get_meta("mail_en") else "海上来信 · %d 封未读")%n
	b.accessibility_name=b.tooltip_text
	b.queue_redraw()

static func refresh_badges(tree:SceneTree,locale:="")->void:
	for b in tree.get_nodes_in_group("SeaMailBadges"):
		if not locale.is_empty():b.set_meta("mail_en",locale=="en")
		update_badge(b)
