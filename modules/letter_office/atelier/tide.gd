extends RefCounted
## Shared shoreline, bottle shapes and offline arrivals. Never opens the player's draft.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Art=preload("bottle_art.gd")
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
varying vec4 pigment;
void vertex(){pigment=COLOR;}
void fragment(){
	// Only the cover texture carries sea UVs. Untextured glass and crests
	// keep their original vertex colours.
	if (TEXTURE_PIXEL_SIZE.x<1.0) {
		vec2 sea=UV;
		float depth=smoothstep(0.34,0.95,sea.y);
		float swell=sin(sea.x*7.2+sea.y*12.0+TIME*1.26);
		float curl=sin(sea.x*14.5-sea.y*18.0-TIME*1.64);
		sea.y+=depth*(swell*0.009+curl*0.004+sin(TIME*1.02)*0.006);
		sea.x+=depth*(0.007*sin(sea.y*22.0+TIME*0.9)+0.004*swell);
		COLOR=texture(TEXTURE,vec2(0.014,0.251)+sea*0.432)*pigment;
	}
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

static func glass(c:CanvasItem,at:Vector2,s:float,angle:float,kind:=0)->void:
	Art.bottle(c,at-Vector2(6*s,0).rotated(angle),s*.208,angle,kind%4,false,1,1.0,false)

# Wave height in unrotated water coordinates. Each passing crest hides a
# different part of the scroll, so the contact edge never rotates with the glass.
static func waterline(x:float,phase:float)->float:
	return 18+14*sin(phase-.64)+11*sin(x*.013-1.32*phase)+4*sin(x*.026+.8*phase)

static func glint(c:CanvasItem,center:Vector2,s:float,phase:float,x0:float,length:float,y:float,width:float,tint:Color)->void:
	var strip:=PackedVector2Array()
	for i in 19:
		var f:=i/18.0
		var x:=x0+length*f
		var crest:=waterline(x,phase)+y
		strip.append(center+s*Vector2(x,crest-sin(f*PI)*width))
	for i in range(17,0,-1):
		var x:=x0+length*i/18.0
		strip.append(center+s*Vector2(x,waterline(x,phase)+y))
	c.draw_colored_polygon(strip,tint)

static func afloat(c:CanvasItem,center:Vector2,origin:Vector2,s:float,angle:float,kind:int,phase:float,direction:=1.0,tag:=false,pages:=1,empty:=false)->void:
	var d:=s*direction
	# A low shadow behind the bottle, then the same sealed bottle as on the desk.
	var at:=center-Vector2(26*d,0)
	Art.oval(c,center+Vector2(-43*d,13*s),Vector2(289,30)*s,Color("30889261"))
	Art.bottle(c,at,s,angle,kind%4,tag,pages,direction,true,empty)
	# Re-sample the original moving sea in front. Both layers share the
	# material and use the same 1440 x 810 shore coordinates, even on a
	# moving button. The thinner band just below the surface is translucent.
	var surf:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var ink:=PackedColorArray()
	for i in 49:
		var x:float=-338+i*14
		var v:=center+s*Vector2(x,waterline(x,phase))
		surf.append(v)
		uv.append((origin+v)/Vector2(1440,810))
		ink.append(Color(1,1,1,.64))
	for i in range(48,-1,-1):
		var v:=surf[i]+Vector2(0,25*s)
		surf.append(v)
		uv.append((origin+v)/Vector2(1440,810))
		ink.append(Color.WHITE)
	c.draw_polygon(surf,ink,uv,SHORE)
	var front:=surf.slice(49)
	front.append(center+s*Vector2(-338,241))
	front.append(center+s*Vector2(334,241))
	var front_uv:=PackedVector2Array()
	for v in front:front_uv.append((origin+v)/Vector2(1440,810))
	c.draw_polygon(front,PackedColorArray([Color.WHITE]),front_uv,SHORE)
	# Broken brush strokes follow the contact line rather than a halo.
	var pulse:=sin(phase*.82)
	glint(c,center,s,phase,-290,499,17,21,Color("459ba990"))
	glint(c,center,s,phase,-304+pulse*35,230+28*pulse,6,11,Color("e4fff4ed"))
	glint(c,center,s,phase,-40+40*pulse,148,3,6,Color("c4f1ebce"))
	glint(c,center,s,phase,136+34*pulse,112,15,7,Color("faf6dddf"))
	glint(c,center,s,phase,-174-17*pulse,193,35,6,Color("d6f4e5b5"))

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
		var pos:=Vector2(b.size.x*(.38 if n>0 else .5),b.size.y*.37)
		if b.is_hovered():pos.y-=3
		var scale_factor:=b.size.y/108.0
		glass(b,pos,.64*scale_factor,-1.12)
		var band:=Rect2(3,b.size.y-30,b.size.x-6,29)
		b.draw_style_box(UI.Fittings.stock("paper",UI.STOCK_TINT,Vector2.ZERO),band)
		b.draw_string(UI.ACTION_FONT,band.position+Vector2(0,21),caption,HORIZONTAL_ALIGNMENT_CENTER,band.size.x,18,INK)
		if n>0:
			var pin:=Vector2(b.size.x-18,19)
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
