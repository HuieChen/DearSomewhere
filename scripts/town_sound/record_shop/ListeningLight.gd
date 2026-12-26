extends RefCounted
## The needle is the clock, even after a seek. Only the current pressing's
## brightness strip (~2 KB) lives here. No microphone, bus effects or timers.
const PATH:="res://assets/record_library/listening_light.bin"
const COOL:=Color("799cd9")
const WARM:=Color("ffc077")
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
	if not strip or strip.get_buffer(4).get_string_from_ascii()!="LP01" or index<0 or index>=strip.get_32():return
	strip.seek(8+index*40)
	if strip.get_buffer(32).hex_encode()!=row.sha256:return
	var start:=strip.get_32()
	var length:=strip.get_32()
	if length<5 or start+length>strip.get_length():return
	strip.seek(start)
	var count:=strip.get_16()
	if count<1 or length<3+2*count or absf(length-2-2*count-float(row.seconds)*12.5)>4:return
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
		var ease:=1.0 if presence<.04 else 1.0-exp(-dt*.98)
		warmth=lerpf(warmth,_sample(at,2,0,intervals-1),ease)
		pace=lerpf(pace,_sample(at,2,1,intervals-1),ease)
		var first:=intervals*2
		target=_sample(seconds*12.5,1,first,trace.size()-first-1)
		if _last_sample>=0 and absf(seconds-_last_sample)>.28:pulse*=.2
		_last_sample=seconds
	elif playing:
		# A missing/mismatched index leaves normal playback with a steady light.
		warmth=.55
		pace=.5
	else:_last_sample=-1
	pulse=lerpf(pulse,target,1.0-exp(-dt*((7.0+13.0*pace) if target>pulse else 3.5+4.5*pace)))
	if presence<=0:pulse=0
	level=smoothstep(0.0,1.0,presence)
	var colour:=smoothstep(.09,.90,warmth)
	reflected=COOL.lerp(WARM,colour)
	lamp=COOL_LAMP.lerp(HOT_LAMP,colour)
	# Slow, low-contrast light on wood and enamel. Only the pin lamp
	# and the narrow reflections below follow individual accents.
	shade=Color.WHITE.lerp(Color("7583c4").lerp(Color("cd927f"),colour),level)
	case_colour=PORCELAIN.lerp(Color("949cbf").lerp(Color("dcb8ad"),colour),level)

# A raking patch of daylight falls across the wood. It is drawn in the
# counter's own coordinates, behind the original labels, sleeve and machine.
func on_wood(surface:CanvasItem)->void:
	if level<.002:return
	var soft:=Color("476daa").lerp(Color("ea8050"),smoothstep(.05,.94,warmth))
	var cold:=1.0-smoothstep(.1,.78,warmth)
	surface.draw_rect(Rect2(0,0,1600,900),Color(soft,(.11+.26*cold)*level))
	Light.pool(surface,Vector2(260,170),Vector2(1000,750),Color(reflected,.32*level))
	Light.pool(surface,Vector2(1514,506),Vector2(827,796),Color(lamp,(.24+.08*pace+.08*cold)*level))
	# Leave a warm reading light on the number below the jacket.
	Light.pool(surface,Vector2(1188,830),Vector2(356,179),Color("ffe5bd",(.4+.23*cold)*level))
	var lean:=1.0-warmth
	# The frame of the window breaks the reflection into two bands.
	for pair:Vector2 in [Vector2(0,170),Vector2(203,50)]:
		var pane:=PackedVector2Array()
		var shades:=PackedColorArray()
		for edge in [0,1]:
			for k in 8:
				var f:float=(k if edge==0 else 7-k)/7.0
				var y:=170+730*f
				var x:float=1390.0+pair.x+(pair.y if edge else 0.0)-f*(793+lean*140)
				pane.append(Vector2(x,y))
				shades.append(Color(lamp,sin(f*PI)*(.065+.048*pace)*level))
		surface.draw_polygon(pane,shades)
