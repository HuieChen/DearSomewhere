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
// xy is the bottle centre in shore coordinates, z is scale, w is phase.
uniform vec4 crest=vec4(0.0);
float foam(float x,float y,float left,float span,float bottom,float width){
	float t=(x-left)/span;
	float h=sin(clamp(t,0.,1.)*3.141593)*width;
	return clamp(min(bottom-y,y-bottom+h),0.,1.);
}
void fragment(){
	vec2 sea=UV;
	vec2 p=UV*vec2(672.,276.)-vec2(338.,35.);
	if (crest.z>0.) sea=(crest.xy+p*crest.z)/vec2(1440.,810.);
	float depth=smoothstep(0.34,0.95,sea.y);
	float swell=sin(sea.x*7.2+sea.y*12.0+TIME*1.26);
	float curl=sin(sea.x*14.5-sea.y*18.0-TIME*1.64);
	sea.y+=depth*(swell*0.009+curl*0.004+sin(TIME*1.02)*0.006);
	sea.x+=depth*(0.007*sin(sea.y*22.0+TIME*0.9)+0.004*swell);
	vec4 col=texture(TEXTURE,vec2(0.014,0.251)+sea*0.432);
	if (crest.z>0.){
		float phase=crest.w;
		float x=p.x;
		float y=p.y-(18.+14.*sin(phase-.64)+11.*sin(x*.013-1.32*phase)+4.*sin(x*.026+.8*phase));
		float pulse=sin(phase*.82);
		col.a=smoothstep(-1.,1.,y)*(.64+.36*smoothstep(0.,25.,y));
		float rim=foam(x,y,-290.,499.,17.,21.)*.56;
		col=mix(col,vec4(.27,.61,.66,1.),rim);
		float white=foam(x,y,-304.+pulse*35.,230.+28.*pulse,6.,11.)*.93;
		white+=foam(x,y,-40.+40.*pulse,148.,3.,6.)*.81;
		white+=foam(x,y,136.+34.*pulse,112.,15.,7.)*.87;
		white+=foam(x,y,-174.-17.*pulse,193.,35.,6.)*.71;
		col=mix(col,vec4(.90,.99,.93,1.),min(1.,white));
	}
	COLOR=col;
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

static func list_mail(log:Dictionary,opened:bool,today:int=5)->Array[int]:
	# Personal letters survive chapter changes. A new tide follows the current
	# day, even when the owner's album already contains mail from a later day.
	var ids:Array[int]=[]
	var day:=int(log.day) if opened else mini(int(log.day),clampi(today,1,5))
	var count:=mini(ARRIVALS[day-1],Letters.sea_letters.size())
	for i in range(count-1,-1,-1):
		if log.opened.has(Letters.sea_letters[i].letter_id)==opened:ids.append(i)
	return ids

static func mark(id:int,log:Dictionary)->bool:
	var key:String=Letters.sea_letters[id].letter_id
	if log.opened.has(key):return true
	log.opened.append(key)
	if write_log(log):return true
	log.opened.pop_back()
	return false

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

# The bottle, cork, spiral and shadow are painted once. Motion updates
# transforms and one uniform, without rebuilding any polygons each frame.
class FloatGlass extends Node2D:
	var glass:=Node2D.new()
	var surf:=Node2D.new()
	var direction:float
	var front:=ShaderMaterial.new()

	func build(water:TextureRect,kind:int,facing:float,tag:bool,pages:int,empty:bool)->void:
		direction=facing
		name="GlassAndSurf"
		add_child(glass)
		glass.draw.connect(func():Art.bottle(glass,Vector2.ZERO,1,0,kind%4,tag,pages,direction,true,empty))
		front.shader=water.material.shader
		surf.material=front
		add_child(surf)
		surf.draw.connect(func():surf.draw_texture_rect(SHORE,Rect2(-338,-35,672,276),false))

	func _draw()->void:
		Art.oval(self,Vector2(-43*direction,13),Vector2(289,30),Color("30889261"))

	func pose(center:Vector2,origin:Vector2,s:float,angle:float,phase:float)->void:
		position=center
		scale=Vector2.ONE*s
		glass.position=Vector2(-26*direction,0)
		glass.rotation=angle
		var point:=origin+center
		front.set_shader_parameter("crest",Vector4(point.x,point.y,s,phase))

static func afloat(parent:Node,water:TextureRect,kind:int,facing:=1.0,tag:=false,pages:=1,empty:=false)->FloatGlass:
	var item:=FloatGlass.new()
	item.build(water,kind,facing,tag,pages,empty)
	parent.add_child(item)
	return item

static var recordings:Dictionary={}
static func cork(key:String)->AudioStreamWAV:
	if not recordings.has(key):
		recordings[key]=AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes("res://modules/letter_office/atelier/art/cork_"+key+".wav.bin"))
	return recordings[key]

const PaperButton=preload("res://scripts/ui/hand_paper_button.gd")

static func _hud_bottle(b:Button,center:Vector2)->void:
	var count:=int(b.get_meta("unread",0))
	# Lift moves the whole paper button. Leave room above the label at y=66.
	glass(b,center-Vector2(10 if count else 0,4),.455,-1.12)
	if count>0:_pin(b,center+Vector2(24,-14),count)

static func _pin(b:Button,pin:Vector2,n:int)->void:
	b.draw_circle(pin,19.0,Color("fff3ce"),true,-1,true)
	b.draw_circle(pin,16.5,Color("ae3f2e"),true,-1,true)
	b.draw_string(UI.ACTION_FONT,pin+Vector2(-18,7),str(n),HORIZONTAL_ALIGNMENT_CENTER,36,19,Color("fffbe3"))

static func badge(parent:Control,area:Rect2,day:int,english:bool,action:Callable,plate:Texture2D=null)->Button:
	var b:Button=PaperButton.new() if plate else Button.new()
	if plate:
		b.nameplate_texture=plate
		b.paint_icon=_hud_bottle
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
	b.pressed.connect(action)
	if plate:return b
	b.draw.connect(func():
		var caption:="Bottles" if b.get_meta("mail_en") else "漂流瓶"
		if b.name=="DeskSeaMail":caption="Sea mail" if b.get_meta("mail_en") else "海上来信"
		var n:=int(b.get_meta("unread",0))
		var desk:=b.name=="DeskSeaMail"
		var band_height:=35 if desk else 29
		var band:=Rect2(3,b.size.y-band_height-1,b.size.x-6,band_height)
		# Reserve the caption and a clear strip before fitting the angled glass.
		# Including the cork, its projected height is about 120 units at scale 1.
		var top:=4.0
		var space:=band.position.y-12.0-top
		var pos:=Vector2(b.size.x*(.41 if n>0 else .5),top+space*.5)
		if b.is_hovered():pos.y-=3
		glass(b,pos,space/120.0,-1.12)
		b.draw_style_box(UI.Fittings.stock("paper",UI.STOCK_TINT,Vector2.ZERO),band)
		b.draw_string(UI.ACTION_FONT,band.position+Vector2(0,25 if desk else 21),caption,HORIZONTAL_ALIGNMENT_CENTER,band.size.x,22 if desk else 18,INK)
		if n>0:_pin(b,Vector2(b.size.x-18,19),n))
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	return b

static func update_badge(b:Button,log:Dictionary={})->void:
	if log.is_empty():log=arrived(int(b.get_meta("mail_day")))
	var n:=list_mail(log,false,int(b.get_meta("mail_day"))).size()
	b.set_meta("unread",n)
	if b is PaperButton:
		b.caption="Bottles" if b.get_meta("mail_en") else "漂流瓶"
		b.caption_size=16 if b.get_meta("mail_en") else 21
	b.tooltip_text=("Sea mail · %d unread" if b.get_meta("mail_en") else "海上来信 · %d 封未读")%n
	b.accessibility_name=b.tooltip_text
	b.queue_redraw()

static func refresh_badges(tree:SceneTree,locale:="",log:Dictionary={})->void:
	for b in tree.get_nodes_in_group("SeaMailBadges"):
		if not locale.is_empty():b.set_meta("mail_en",locale=="en")
		update_badge(b,log)
