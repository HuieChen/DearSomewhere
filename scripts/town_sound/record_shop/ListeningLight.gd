extends RefCounted
## The needle is the clock, even after a seek. Only the current pressing's
## brightness strip (~2 KB) lives here. No microphone, bus effects or timers.
const PATH:="res://assets/record_library/listening_light.bin"
const STRIDE:=5
const PORCELAIN:=Color("c9c3d0")
const WINDOW:=Color("ffd8ac")
const Light=preload("res://scripts/ui/lamplight.gd")
const COOL_LAMP:=Color("ffd38c")
const HOT_LAMP:=Color("ffab59")
var trace:=PackedByteArray()
var intervals:=0
var presence:=0.0
var pulse:=0.0
var warmth:=.5
var pace:=.5
var treble:=.5
var openness:=.5
var swell:=.5
var tide:=0.0
var wash:=Color.WHITE
var _accum:=0.0
var level:=0.0
var reflected:=Color.WHITE
var lamp:=WINDOW
var shade:=Color.WHITE
var case_colour:=PORCELAIN
var _last_sample:=-1.0

func select(index:int,row:Dictionary)->void:
	trace.clear()
	intervals=0
	_last_sample=-1
	if not FileAccess.file_exists(PATH):return
	var strip:=FileAccess.open(PATH,FileAccess.READ)
	if not strip or strip.get_buffer(4).get_string_from_ascii()!="LP02" or index<0 or index>=strip.get_32():return
	strip.seek(8+index*40)
	if strip.get_buffer(32).hex_encode()!=row.sha256:return
	var start:=strip.get_32()
	var length:=strip.get_32()
	if length<5 or start+length>strip.get_length():return
	strip.seek(start)
	var count:=strip.get_16()
	if count<1 or length<3+STRIDE*count or absf(length-2-STRIDE*count-float(row.seconds)*12.5)>4:return
	trace=strip.get_buffer(length-2)
	intervals=count

func _sample(frame:float,step:int,offset:int,last:int)->float:
	var f:=clampf(frame,0,last)
	var i:=floori(f)
	return lerpf(trace[offset+i*step],trace[offset+mini(last,i+1)*step],f-i)/255.0

func follow(seconds:float,playing:bool,delta:float)->void:
	if not playing and presence<=0:return
	var dt:=minf(delta,.09)
	presence=move_toward(presence,1.0 if playing else 0.0,dt*(1.12 if playing else 2.25))
	var target:=0.0
	if playing and intervals>0:
		var at:=seconds/4.0-.5
		# A new room fades up from natural light. Moving the needle while
		# already listening must never snap the whole room to a new shade.
		var ease:=1.0 if level<=.001 else 1.0-exp(-dt*.98)
		warmth=lerpf(warmth,_sample(at,STRIDE,0,intervals-1),ease)
		pace=lerpf(pace,_sample(at,STRIDE,1,intervals-1),ease)
		treble=lerpf(treble,_sample(at,STRIDE,2,intervals-1),ease)
		openness=lerpf(openness,_sample(at,STRIDE,3,intervals-1),ease)
		swell=lerpf(swell,_sample(at,STRIDE,4,intervals-1),ease)
		tide+=dt*(.28+.48*pace+.34*swell)
		var first:=intervals*STRIDE
		target=_sample(seconds*12.5,1,first,trace.size()-first-1)
		if _last_sample>=0 and absf(seconds-_last_sample)>.28:pulse*=.2
		_last_sample=seconds
	elif playing:
		# A missing/mismatched index leaves normal playback with a steady light.
		warmth=.55
		pace=.5
		treble=.5
		openness=.5
		swell=0
	else:_last_sample=-1
	pulse=lerpf(pulse,target,1.0-exp(-dt*((7.0+13.0*pace) if target>pulse else 3.5+4.5*pace)))
	if presence<=0:pulse=0
	level=smoothstep(0.0,1.0,presence)
	var heat:=smoothstep(.12,.86,warmth)
	var air:=smoothstep(.1,.85,treble)
	var open:=smoothstep(.12,.87,openness)
	# The two sources are the cool harbour window and the amber counter
	# lamp. Their mixtures reflect off wood and enamel differently.
	var sea:=Color("616fa6").lerp(Color("49888f"),open)
	sea=sea.lerp(Color("90c8cf"),air*.86)
	var sun:=Color("cb727a").lerp(Color("e9a765"),open)
	sun=sun.lerp(Color("ffd391"),air*.48)
	var copper:=smoothstep(.38,.95,pace)*(1.0-air)
	wash=sea.lerp(sun,heat)
	var sky:=air*(1.0-heat)
	wash=wash.lerp(Color("77d0c1"),sky*.8)
	reflected=Color("b2ceff").lerp(Color("a2f2ec"),open).lerp(Color("ffcab1").lerp(Color("ffe995"),open),heat)
	lamp=COOL_LAMP.lerp(HOT_LAMP,heat).lerp(Color("f79189"),copper*.62)
	var walnut:=Color("7783c4").lerp(Color("619fa2"),open).lerp(Color("a6cdd9"),air*.48)
	walnut=walnut.lerp(Color("ce8190").lerp(Color("dca05e"),open),heat)
	shade=Color.WHITE.lerp(walnut.lerp(Color("71aebe"),sky*.9).lightened(.07*swell),level)
	var enamel:=Color("8a93bb").lerp(Color("79aaa9"),open)
	enamel=enamel.lerp(Color("dfabaf").lerp(Color("d6b188"),open),heat)
	case_colour=PORCELAIN.lerp(enamel.lerp(Color("87babf"),sky).lightened(.08*air+.05*swell),level)

# Slow window light only needs 24 updates/s. Never skip the last frame
# of a lift, or the white counter could retain its previous projection.
func refresh_window(dt:float)->bool:
	_accum+=dt
	if level>0 and _accum<1.0/24:return false
	_accum=fmod(_accum,1.0/24)
	return true

func on_wood(surface:CanvasItem)->void:
	if level<.002:return
	var cold:=1.0-smoothstep(.1,.78,warmth)
	var drift:=sin(tide*.43)
	surface.draw_rect(Rect2(0,0,1600,900),Color(wash,(.12+.22*cold)*level))
	Light.pool(surface,Vector2(224+42*drift,185),Vector2(950,714),Color(reflected,(.25+.14*swell)*level))
	Light.pool(surface,Vector2(1520,522+36*drift),Vector2(808,774),Color(lamp,(.22+.11*pace+.09*cold)*level))
	Light.pool(surface,Vector2(1170,824),Vector2(400,167),Color("ffe5bd",(.41+.22*cold)*level))
	# Oblique panes fall across the original wood. A softer, longer shadow
	# at dusk. The slats move only a few pixels over a phrase.
	var slope:=.70+.42*cold
	var x:=1570.0+46*drift
	for pair:Vector2 in [Vector2(-70,63),Vector2(0,238),Vector2(263,76),Vector2(-1215,194)]:
		var w:=pair.y
		var y:=175.0
		var top:=x+pair.x
		var base:=top-(900-y)*slope
		var corners:=PackedVector2Array([Vector2(top,y),Vector2(top+w,y),Vector2(base+w,900),Vector2(base,900)])
		var ink:=Color(lamp if pair.x>=0 else reflected,(.068+.08*swell)*level)
		var fade:=Color(ink,0)
		surface.draw_polygon(corners,PackedColorArray([fade,fade,ink,ink]))
	# Small suspended motes, only in the shafts along the desk edges.
	for i in 19:
		var a:=float(i)*2.4
		var base_x:=46.0 if i%3==0 else 1520.0
		var at:=Vector2(base_x+41*sin(a+tide*.23),470+227*cos(a*2.13+tide*.14))
		var alpha:=level*(.18+.16*treble)*(.5+.5*sin(a+tide*.73))
		surface.draw_circle(at,1.35+float(i%3)*.6,Color("fff0c9",alpha),true,-1,true)

# Water glints from the window strike the enamel, below the arm, platter
# and pilot lamp. Their broad wave moves slowly through quiet passages.
func on_case(surface:CanvasItem)->void:
	if level<.002:return
	var sway:=sin(tide*.64)
	var fill:=level*(.19+.13*swell)
	Light.pool(surface,Vector2(103,131+sway*22),Vector2(101,104),Color(reflected,fill))
	Light.pool(surface,Vector2(662,396-20*sway),Vector2(88,116),Color(lamp,fill))
	var cool:=1.0-smoothstep(.18,.91,warmth)
	# The right cheek catches direct sunlight. The lower-left picks up
	# broken reflections off the water, in irregular groups, not a loop
	# of identical marks. The turntable itself occludes both.
	var patch:=PackedVector2Array([Vector2(607+26*sway,1),Vector2(730,1),Vector2(404,539),Vector2(274+26*sway,539)])
	var gold:=Color(lamp,level*(.09+.16*warmth+.085*swell))
	var fade:=Color(gold,0)
	surface.draw_polygon(patch,PackedColorArray([gold,Color(gold,.05*level),fade,fade]))
	var strength:=level*(.12+.32*cool+.06*swell)
	_ripple(surface,Vector2(11,337),165,6.7,tide*.87,strength)
	_ripple(surface,Vector2(26,353),96,4,tide*.78+1.1,strength*.55)
	_ripple(surface,Vector2(83,374),159,5.4,tide*.88+2.7,strength*.82)
	_ripple(surface,Vector2(537,176),200,7,tide*.67+1.5,strength*.77)
	_ripple(surface,Vector2(562,198),151,4,tide*.75+3.4,strength*.47)

func _ripple(surface:CanvasItem,origin:Vector2,width:float,height:float,phase:float,strength:float)->void:
	var line:=PackedVector2Array()
	var shades:=PackedColorArray()
	var beam:=Color("ccecff").lerp(Color("fff1b9"),warmth)
	var glint:=.5+.21*cos(phase)
	for i in 19:
		var f:=i/18.0
		var bend:=sin(f*6.0+phase)*height+sin(f*11.0-phase*.7)*2.8
		line.append(origin+Vector2(f*width+7*sin(phase),bend+8*cos(phase)-f*31))
		var weight:=sin(PI*f)*(.53+.42*cos(14*f-phase*1.3))
		shades.append(Color(beam,strength*maxf(0,weight)))
	surface.draw_polyline_colors(line,shades,2.5+1.5*swell,true)
	Light.pool(surface,line[roundi(18*glint)],Vector2(44,17),Color(beam,strength*.77))

# Glints follow the grooves rather than flashing the full window. On a
# softer side, the long outer groove catches a single cool reflection.
func on_vinyl(surface:CanvasItem,center:Vector2,bearing:float,accent:float)->void:
	if level<.002:return
	var soft:=1.0-pace
	var flash:=Color("fff5d2").lerp(reflected,.36)
	for i in 3:
		var radius:=208.0-i*24
		var arc:=bearing+.32+.1*sin(tide+i*.84)
		if i==1:arc+=PI
		var window:=.095+.047*soft+.035*sin(.8*tide+i)
		var at:=center+Vector2.from_angle(arc)*radius
		var gleam:=level*(.08+.18*soft+.26*accent)*(.73+.27*cos(2*tide+i))
		surface.draw_arc(center,radius,arc-window,arc+window,18,Color(flash,gleam),1.7,true)
		Light.pool(surface,at,Vector2(13,13),Color(flash,gleam))
		surface.draw_circle(at,1.4+1.1*accent,Color(flash,gleam*1.53),true,-1,true)
