extends RefCounted
# One finishing controller owns hit tests, persistent physical state and draw order.
# Port of Solmere's original September finishing controller. The workshop supplies
# the paper preview, room, sound, and durable draft. Coordinates are in its 1440x810 space.
const Light=preload("res://scripts/ui/lamplight.gd")
const Tools=preload("res://modules/letter_office/desk_tools.gd")
const Art=preload("res://modules/letter_office/seaside_art.gd")
var g: Control
var in_pocket:=false
var grip:=Vector2.ZERO
var spoon_grip:=Vector2.ZERO
var spoon_pitch:=0.0
var previous_bowl:=Vector2.ZERO
var hand_offset:=Vector2.ZERO
var grain_index:=0
var grain_grip:=Vector2.ZERO
var settling:=1.0
var drop_offset:=Vector2.ZERO
var stamp_grip:=Vector2.ZERO
const HALF_PAPER:=Vector2(164,116)
const MOUTH_Y:=430.0
const REST:=Vector2(720,290)
const POCKET_LEFT:=500.0
const POCKET_RIGHT:=940.0
const POCKET_BOTTOM:=675.0
const POUR_ANGLE:=-.46
# The same kit enlarges in proportion to the envelope when the player leans in.
const KIT_ZOOM:=440.0/preload("res://modules/letter_office/desk_view.gd").LETTERS.size.x
const SPOON_SIZE:Vector2=Tools.AREAS.spoon.size*KIT_ZOOM
const SEAL_SIZE:=Vector2(167,308)
const BEADS_SIZE:Vector2=Tools.AREAS.beads.size*KIT_ZOOM*.74
const SPOON_BOWL:=Vector2(51.0/320,34.0/97)
const SPOON_REST:=Vector2(108,164)
const HEATING_POINT:=Vector2(160,273)
const MIN_CONTACT:=.12
const SEAM_REACH:=80.0
# Coordinates in the authored spoon sprite. The grip stays at its existing anchor.
const SPOON_SOURCE:=Vector2(320,97)
const SPOON_OPENING:=[Vector2(10,34),Vector2(15,25),Vector2(30,20),Vector2(51,18),Vector2(74,21),Vector2(89,27),Vector2(92,34),Vector2(86,44),Vector2(67,49),Vector2(51,50),Vector2(30,48),Vector2(16,42)]
const SPOON_LIP:=(Vector2(51,60)/SPOON_SOURCE-SPOON_BOWL)*SPOON_SIZE
const BEAD_PILE:=Vector2(286,498)
# The centre of the left bead stays solid under both mouse and Enter.
const PELLET_GRIP:=Vector2(.145,.66)
# Three contours follow the clear gaps in wax_pellets.png. All three use
# exactly the same texel-to-desk ratio in the pouch, in hand and in the bowl.
const GRAIN_SCALE:=BEADS_SIZE/Vector2(320,135)
const GRAIN_CENTERS:=[Vector2(48,87),Vector2(100,51),Vector2(112,104)]
const GRAIN_CUTS:=[
	[Vector2(10,54),Vector2(66,54),Vector2(78,71),Vector2(80,95),Vector2(72,120),Vector2(10,120)],
	[Vector2(66,16),Vector2(149,16),Vector2(149,70),Vector2(109,76),Vector2(81,79),Vector2(78,71),Vector2(66,54)],
	[Vector2(81,79),Vector2(109,76),Vector2(149,70),Vector2(149,135),Vector2(80,135),Vector2(80,95)]]
const STAMP_REST:=Vector2(1160,490)
const DIE_HALF:=Vector2(31,24)
const MATCH_REST:=Vector2(445,633)
const DROP_HEIGHT:=55.0
var letter_pos:=REST
var returning_sheet:=false
var return_from:=REST
var return_time:=0.0
var flap_grip:=0.0
var returning_flap:=false
var inserted:=false
var flap:=0.0
var phase:="MATCH"
var drag:=""
var pointer:=Vector2.ZERO
var previous:=Vector2.ZERO
var match_pos:=MATCH_REST
var match_lit:=false
var match_life:=0.0
var strike:=0.0
var candle:=false
var burn_age:=0.0
var pellets:=false
var spoon:=SPOON_REST
var heat:=0.0
var pour:=0.0
var pool:=Vector2(720,408)
var pour_good:=false
var pour_committed:=false
var stamp:=STAMP_REST
var stamp_contact:=Vector2(720,408)
var press_time:=0.0
var press_anchor:=Vector2.ZERO
var coverage:=0.0
var impression_depth:=0.0
var contact_heard:=false
var returning_stamp:=false
var impressed:=false
var impression_good:=false
var cool:=0.0
var time:=0.0
var postage_time:=0.0
var retry_key:=""

func retry(key:String)->void:
	retry_key=key

func pour_target()->Vector2:
	var landing:=spoon+pour_offset()
	# A small correction for a hand held directly over the join.
	return SEAM if landing.distance_to(SEAM)<22 else landing

func can_pour()->bool:
	return candle and pellets and heat>=1 and pour_target().distance_to(SEAM)<=SEAM_REACH
const SEAM=Vector2(720,408)
const WICK=Vector2(160,461)
const BOX=Rect2(302,626,107,18)
func _init(host: Control) -> void: g=host
func active() -> bool: return g.stage in ["ENVELOPE","WAX_SEAL"]
func hint() -> String:
	if g.stage=="ENVELOPE":
		return "把折好的信推入袋口，先留一半在外面。" if not inserted else "把三角封舌合下来。"
	match phase:
		"MATCH": return "在盒侧划亮火柴，再凑近烛芯。"
		"PELLETS": return "把蜡粒放进勺里。"
		"MELT": return "把勺子移到火上，等蜡化开。"
		"POUR": return "勺口对着封口的圆标，松手倒蜡。蜡落下就收不回了。"
		"POURING": return "蜡流下来了。"
		"STAMP": return "把印章压在蜡上，按住一秒再抬起。" if pour_good else "蜡落偏了。就在这儿压章，信还是能寄。"
		_: return "等蜡凉下来，印就定了。"
func say() -> void: g.say(hint())
func mouse_move(p: Vector2) -> void:
	previous=pointer;pointer=p
	match drag:
		"letter":
			var following:Vector2=(p-grip).clamp(HALF_PAPER,Vector2(1440,810)-HALF_PAPER)
			var entry_y:=MOUTH_Y-HALF_PAPER.y
			if in_pocket:
				in_pocket=following.y>=entry_y
			elif letter_pos.y<=entry_y and following.y>=entry_y and following.y>letter_pos.y:
				var crossing:=(entry_y-letter_pos.y)/(following.y-letter_pos.y)
				var entry_x:=lerpf(letter_pos.x,following.x,crossing)
				in_pocket=entry_x>=POCKET_LEFT+HALF_PAPER.x and entry_x<=POCKET_RIGHT-HALF_PAPER.x
			if in_pocket:
				following.x=clampf(following.x,POCKET_LEFT+HALF_PAPER.x,POCKET_RIGHT-HALF_PAPER.x)
				following.y=minf(following.y,POCKET_BOTTOM-HALF_PAPER.y)
			letter_pos=following
		"flap":
			var tip:=p.y-flap_grip
			var length:=160.0 if tip<MOUTH_Y else 95.0
			flap=acos(clampf((MOUTH_Y-tip)/length,-1,1))/PI
		"match":
			match_pos=p
			if BOX.grow(9).has_point(p):
				if BOX.grow(9).has_point(previous):strike+=absf(p.x-previous.x)
				if strike>65 and not match_lit:
					match_lit=true;match_life=24;g.audio.play("MATCH_STRIKE")
			elif not match_lit: strike=0
			if not candle and match_lit and p.distance_to(WICK)<34:
				candle=true;phase="PELLETS";g.audio.play("FIRE_LOOP");say()
		"spoon":
			move_spoon(p)
		"stamp": move_stamp((p-stamp_grip).clamp(Vector2(400,270),Vector2(1240,730)))
	g.queue_redraw()
func move_spoon(p:Vector2)->void:
	var hand:Vector2=(p-spoon_grip).clamp(Vector2(94,142),Vector2(1440,788)-(Vector2.ONE-SPOON_BOWL)*SPOON_SIZE)
	# Ease the bowl onto the flame. No jump down to the wick when moving
	# out sideways, and no magnetic pull when passing above the candle.
	var dx:=absf(hand.x-WICK.x)
	var over:=1.0-smoothstep(64,169,dx)
	var level:=smoothstep(HEATING_POINT.y-44,HEATING_POINT.y,hand.y)
	hand.x=lerpf(hand.x,WICK.x,(1.0-smoothstep(35,92,dx))*level)
	hand.y=lerpf(hand.y,HEATING_POINT.y,over*level)
	spoon=hand

func input(p: Vector2, down: bool) -> void:
	pointer=p;previous=p
	if g.stage=="ENVELOPE":
		if down:
			if not inserted and Rect2(letter_pos-HALF_PAPER,HALF_PAPER*2).has_point(p) and (not in_pocket or p.y<MOUTH_Y):
				returning_sheet=false
				drag="letter";grip=p-letter_pos;g.audio.play("PAPER_PICK")
			elif inserted and touches_flap(p):
				returning_flap=false
				flap_grip=p.y-flap_tip().y
				drag="flap"
		else:
			if drag=="letter":
				inserted=in_pocket and letter_pos.y>=512
				if inserted:
					g.envelope_inserted=true;g.audio.play("ENVELOPE_INSERT")
				else:
					return_from=letter_pos;return_time=0.0;returning_sheet=true
			elif drag=="flap":
				if flap>=.94:
					flap=1;g.stage="WAX_SEAL";g.audio.play("ENVELOPE_CLOSE");g.build_ui()
				else:
					returning_flap=true
			drag="";say();g.changed()
	elif g.stage=="WAX_SEAL": wax_input(p,down)
# A lost mouse-up must never pour hot wax or commit a half-finished press.
func cancel_drag()->void:
	if drag.is_empty():return
	match drag:
		"letter":
			letter_pos=REST
			in_pocket=false
		"flap":returning_flap=true
		"match":
			match_pos=MATCH_REST
			match_lit=false
			strike=0
		"spoon":
			spoon=SPOON_REST
			spoon_pitch=0.0
			hand_offset=Vector2.ZERO
		"stamp":
			returning_stamp=true
			press_time=0
			contact_heard=false
	drag=""
	say()
	g.changed()

func wax_input(p: Vector2, down: bool) -> void:
	if phase in ["POURING","COOL"] or (down and drag!=""):return
	if down and not retry_key.is_empty():
		retry_key=""
		say()
	if down:
		if phase=="MATCH" and p.distance_to(match_pos+Vector2(20,8))<44:
			drag="match";match_pos=p;strike=0
		elif phase=="PELLETS" and tool_hit("beads",p,bead_origin(),BEADS_SIZE):
			for i in GRAIN_CUTS.size():
				if Geometry2D.is_point_in_polygon((p-bead_origin())/GRAIN_SCALE,PackedVector2Array(GRAIN_CUTS[i])):
					grain_index=i
					grain_grip=p-grain_at(i)
					drag="pellets"
					break
		elif phase in ["MELT","POUR"] and tool_hit("spoon",p,spoon-SPOON_BOWL*SPOON_SIZE,SPOON_SIZE):
			drag="spoon"
			spoon_grip=p-spoon
			previous_bowl=spoon
			spoon_pitch=0
			hand_offset=Vector2.ZERO
		elif phase=="STAMP" and tool_hit("seal",p,stamp-Vector2(.5,.946)*SEAL_SIZE,SEAL_SIZE):
			drag="stamp";stamp_grip=p-stamp;press_time=0
			contact_heard=false;returning_stamp=false
			press_anchor=stamp
			coverage=contact_fraction(stamp)
	else:
		if drag=="match":
			match_pos=MATCH_REST
			match_lit=false
		elif drag=="pellets" and ((p-grain_grip-spoon)/Vector2(78,52)).length()<=1:
			drop_offset=(p-grain_grip-spoon).limit_length(23)
			settling=0.0
			pellets=true;phase="MELT";g.audio.play("WAX_PELLETS")
		elif drag=="spoon":
			move_spoon(p)
			if bowl_above_flame():spoon=HEATING_POINT
			if phase=="POUR" and can_pour():
				pool=pour_target();pour=0;pour_committed=true
				pour_good=pool.distance_to(SEAM)<=25
				phase="POURING";g.audio.play("WAX_POUR")
			elif phase=="POUR":retry("POUR")
			elif not bowl_above_flame():retry("MELT")
		elif drag=="stamp":
			if pour_committed and pour>=1 and coverage>.005 and press_time>=MIN_CONTACT:
				impressed=true
				impression_depth=clampf(press_time,0,1)
				impression_good=pour_good and impression_depth>=1.0 and coverage>=.80
				stamp_contact=stamp;phase="COOL";cool=0
				g.audio.play("STAMP_RELEASE",.42 if contact_heard else .65)
			else:
				retry("STAMP")
				returning_stamp=true
		drag="";say();g.changed()
func tick(delta: float) -> void:
	time+=delta
	if not active(): return
	if g.stage=="WAX_SEAL":postage_time=minf(.36,postage_time+delta)
	if returning_sheet:
		return_time=minf(1,return_time+delta/.18)
		letter_pos=return_from.lerp(REST,smoothstep(0.0,1.0,return_time))
		if letter_pos.y+HALF_PAPER.y<MOUTH_Y:in_pocket=false
		returning_sheet=return_time<1
	if returning_flap:
		flap=move_toward(flap,0,delta*3.5)
		returning_flap=flap>0
	if inserted and g.stage=="ENVELOPE":letter_pos=letter_pos.lerp(Vector2(720,555),1-exp(-delta*8))
	if phase in ["STAMP","COOL"]:spoon=spoon.lerp(SPOON_REST,1-exp(-delta*9))
	if match_lit:
		match_life-=delta
		if match_life<=0: match_lit=false
	if candle:burn_age+=delta
	settling=minf(1,settling+delta/.16)
	var pitch:=0.0
	if drag=="spoon" and not bowl_above_flame():
		var speed:Vector2=(spoon-previous_bowl)/maxf(delta,.001)
		pitch=clampf(-speed.y*.000067+speed.x*.000019,-.063,.063)
	previous_bowl=spoon
	spoon_pitch=lerpf(spoon_pitch,pitch,1.0-exp(-delta*17))
	if drag=="spoon":hand_offset=spoon_grip-spoon_grip.rotated(spoon_pitch)
	else:hand_offset*=exp(-delta*22)
	if phase=="MELT" and candle and pellets and bowl_above_flame():
		heat=minf(1,heat+delta/3.2)
		if heat>=1: phase="POUR";say();g.changed()
	if phase=="POURING":
		pour=minf(1,pour+delta/1.15)
		if pour>=1: phase="STAMP";pellets=false;say();g.changed()
	if phase=="STAMP":
		if returning_stamp:
			stamp=stamp.lerp(STAMP_REST,1.0-exp(-delta*18))
			if stamp.distance_to(STAMP_REST)<.5:
				stamp=STAMP_REST;returning_stamp=false
		elif drag=="stamp" and coverage>.005:
			press_time=minf(1.0,press_time+delta)
			if press_time>=MIN_CONTACT and not contact_heard:
				g.audio.play("STAMP_PRESS",lerpf(.35,.76,coverage))
				contact_heard=true
	if phase=="COOL":
		cool+=delta
		stamp=cooling_stamp_position()
		if cool>=1.8 and g.stage=="WAX_SEAL": g.stage="SEND";g.build_ui();say();g.changed()
func serialize() -> Dictionary:
	var state: Dictionary={"seam_y":SEAM.y}
	for key in ["inserted","flap","phase","candle","pellets","grain_index","heat","pour","pool","pour_good","pour_committed","impressed","impression_good","impression_depth","cool","letter_pos","spoon","in_pocket","stamp_contact"]:
		var value=get(key)
		state[key]=[value.x,value.y] if value is Vector2 else value
	if returning_sheet:
		state.letter_pos=[REST.x,REST.y]
		state.in_pocket=false
	if returning_flap:state.flap=0.0
	return state
func restore(state: Dictionary) -> void:
	for key in state:
		if key=="seam_y" or key not in serialize(): continue
		var value=state[key]
		set(key,Vector2(value[0],value[1]) if value is Array else value)
	grain_index=clampi(grain_index,0,GRAIN_CENTERS.size()-1)
	if not state.has("seam_y"):
		if state.has("pool"):pool.y+=SEAM.y-525
		if state.has("stamp_contact"):stamp_contact.y+=SEAM.y-525
		if phase in ["MELT","POUR"] and absf(spoon.x-WICK.x)<105 and spoon.y>HEATING_POINT.y:spoon=HEATING_POINT
	if impressed and not state.has("impression_depth"):
		impression_depth=1.0 if impression_good else .28
	if candle:burn_age=1.0
	if g.stage=="WAX_SEAL":postage_time=.36
	if phase in ["MATCH","PELLETS"]:spoon=SPOON_REST
	if phase=="COOL":
		if not state.has("stamp_contact"):stamp_contact=pool
		stamp=cooling_stamp_position()
	if g.stage=="ENVELOPE" and inserted:
		letter_pos=Vector2(720,555)
		returning_flap=flap>0 and flap<1
func ellipse(center: Vector2, radius: Vector2, color: Color) -> void: g.draw_ellipse_custom(center,radius,color)
func poly(points: Array, color: String) -> void: g.painted_polygon(PackedVector2Array(points),Color(color),0.22)
func bowl_above_flame()->bool:
	return absf(spoon.x-HEATING_POINT.x)<50 and absf(spoon.y-HEATING_POINT.y)<17

func cooling_stamp_position()->Vector2:
	var travel:=smoothstep(.22,.76,cool)
	var lift:=42.0*smoothstep(0,.20,cool)*(1.0-smoothstep(.55,.82,cool))
	return stamp_contact.lerp(STAMP_REST,travel)-Vector2.DOWN*lift

static var tool_masks:Dictionary={}
func tool_hit(id:String,point:Vector2,origin:Vector2,extent:Vector2)->bool:
	var uv:=(point-origin)/extent
	if not Rect2(Vector2.ZERO,Vector2.ONE).has_point(uv):return false
	if not tool_masks.has(id):
		var mask:=BitMap.new()
		mask.create_from_image_alpha(Tools.art(id).get_image(),.16)
		tool_masks[id]=mask
	var mask:BitMap=tool_masks[id]
	return mask.get_bitv(Vector2i(uv*Vector2(mask.get_size())))

func grain_at(index:int)->Vector2:
	return bead_origin()+GRAIN_CENTERS[index]*GRAIN_SCALE

func draw_grain(index:int,center:Vector2,clip:=PackedVector2Array())->void:
	var base:Vector2=center-GRAIN_CENTERS[index]*GRAIN_SCALE
	var shape:=PackedVector2Array()
	for px:Vector2 in GRAIN_CUTS[index]:shape.append(base+px*GRAIN_SCALE)
	var parts:Array[PackedVector2Array]=[shape]
	if not clip.is_empty():parts=Geometry2D.intersect_polygons(shape,clip)
	var art:=Tools.art("beads")
	for part in parts:
		if Geometry2D.triangulate_polygon(part).is_empty():continue
		var uv:=PackedVector2Array()
		for vertex in part:uv.append((vertex-base)/BEADS_SIZE)
		g.draw_polygon(part,PackedColorArray([Color.WHITE]),uv,art)

# Use the wick rather than the candle sprite's centre. The moving match
# has a small reach; only the seated flame can light the whole envelope.
func wick_light()->float:
	if not candle:return 0.0
	return smoothstep(0.0,.46,burn_age)*(.96+.025*sin(time*5.0)+.015*sin(time*8.7))

func _cast_light()->void:
	if match_lit:
		Light.pool(g,match_pos,Vector2(132,107),Color("ffae48",.28))
	var light:=wick_light()
	if light<=0.0:return
	var centre:=WICK+Vector2(7*sin(time*4.3),-42)
	Light.pool(g,Vector2(1260,126),Vector2(1100,840),Color("20152f",.38*light))
	Light.pool(g,centre,Vector2(748,605),Color("ec792a",.44*light))
	Light.pool(g,centre,Vector2(235,246),Color("ffd264",.47*light))
	Light.pool(g,centre,Vector2(96,113),Color("fff49c",.53*light))
	# Keep the reflection behind the brass holder, and the shadow away
	# from the hand. The pool of light falls short of the stamp handle.
	Light.pool(g,WICK+Vector2(3,162),Vector2(262,64),Color("ffa44f",.38*light))
	Light.pool(g,stamp+Vector2(32,5),Vector2(109,23),Color("321328",.42*light))

func _spoon_reflection()->void:
	var bowl:=spoon+hand_offset
	var near:=wick_light()*(1.0-smoothstep(10.0,263.0,bowl.distance_to(HEATING_POINT)))
	if near<=0.0:return
	# The reflected crescent travels along the inside of the front rim.
	var offset:=clampf((WICK.x-bowl.x)*.085,-12,12)
	var reflection:=PackedVector2Array()
	for i in range(-8,9):
		var x:=i*2.6+offset
		reflection.append(spoon_point(Vector2(51+x,51.2-.007*x*x)))
	g.draw_polyline(reflection,Color("ffe3a2",near*.91),3.8,true)
	Light.pool(g,spoon_point(Vector2(51+offset,55)),Vector2(86,30),Color("ffbd5c",.45*near))

func candle_art() -> void:
	var extent:Vector2=Vector2(195,306)
	var scale:=extent.x/146.0
	var cover:=1.0-smoothstep(14.0,94.0,(spoon+hand_offset).distance_to(HEATING_POINT))
	Tools.paint_candle(g,Rect2(WICK-Tools.WICK_SOURCE*scale,extent),candle,time,cover,lerpf(.35,1.0,smoothstep(0,.18,burn_age)))
func stamp_art(at: Vector2) -> void:
	# The wood and brass travel as a single rigid body. The wax carries the pressure.
	Tools.paint(g,"seal",Rect2(at-Vector2(.5,.946)*SEAL_SIZE,SEAL_SIZE))

func move_stamp(at:Vector2)->void:
	if stamp.is_equal_approx(at):return
	stamp=at
	var previous_contact:=coverage
	coverage=contact_fraction(stamp)
	if previous_contact<=.005 or coverage<=.005 or stamp.distance_to(press_anchor)>6:
		press_time=0
		press_anchor=stamp
	if coverage<=.005:contact_heard=false

static func wax_outline(center:Vector2,amount:float,depth:=0.0,contact:=Vector2.ZERO)->PackedVector2Array:
	var points:=PackedVector2Array()
	var radius:=33.0*sqrt(amount)
	for i in 48:
		var a:=TAU*i/48
		var axis:=Vector2(cos(a),sin(a)*.8)
		var r:=radius*(1+.08*sin(a*5)+.05*sin(a*9+center.x))
		var rim:=center+axis*r
		# Wax rises around the rim nearest the pressed die.
		rim+=axis*depth*5.0*(1.0-smoothstep(16,66,rim.distance_to(contact)))
		points.append(rim)
	return points

func contact_fraction(at:Vector2)->float:
	if absf(at.x-pool.x)>70 or absf(at.y-pool.y)>56:return 0
	var die:=PackedVector2Array()
	for i in 32:die.append(at+Vector2.from_angle(i*TAU/32)*DIE_HALF)
	var area:=0.0
	for part:PackedVector2Array in Geometry2D.intersect_polygons(wax_outline(pool,1),die):
		for i in part.size():
			area+=(part[i]-at).cross(part[(i+1)%part.size()]-at)*.5
	return clampf(absf(area)/(PI*DIE_HALF.x*DIE_HALF.y),0,1)
func wax_art() -> void:
	if not pour_committed: return
	var amount:=wax_in_pool()
	if amount<=0.001:return
	var depth:=impression_depth if impressed else (press_time if drag=="stamp" and coverage>0 else 0.0)
	paint_wax(g,pool,stamp_contact if impressed else stamp,depth,amount,cool,impressed)

# Both the live pour and the mailbox use the same rim and clipped die artwork.
static func paint_wax(canvas:CanvasItem,center:Vector2,contact:Vector2,depth:float,amount:=1.0,cooling:=1.8,pressed:=true)->void:
	var radius:=33*sqrt(amount)
	var points:=wax_outline(center,amount,depth,contact)
	var shadow:=PackedVector2Array()
	for point in points: shadow.append(point+Vector2(1,3))
	canvas.draw_colored_polygon(shadow,Color("6f352e"))
	var set_wax:=smoothstep(.15,1.6,cooling)
	canvas.draw_colored_polygon(points,Color("be513a").lerp(Color("99362d"),set_wax))
	canvas.draw_arc(center,radius*.78,3.5,5.1,24,Color("efad70").lerp(Color("cb7653"),set_wax),2,true)
	canvas.draw_arc(center,radius*.81,.37,1.95,24,Color("742922a0"),1.8,true)
	canvas.draw_arc(center,radius*.68,3.96,4.34,8,Color(1,.85,.64,.82-.59*set_wax),2.7,true)
	if not pressed or cooling<.095:return
	var die:=Rect2(contact-DIE_HALF,DIE_HALF*2)
	var bounds:=PackedVector2Array([die.position,Vector2(die.end.x,die.position.y),die.end,Vector2(die.position.x,die.end.y)])
	var pigment:=Color(1,1,1,lerpf(.32,1.0,smoothstep(0,1,depth)))
	for mark:PackedVector2Array in Geometry2D.intersect_polygons(points,bounds):
		if mark.size()<3:continue
		var uv:=PackedVector2Array()
		for point in mark:uv.append((point-die.position)/die.size)
		canvas.draw_polygon(mark,PackedColorArray([pigment]),uv,Art.get_art("wax"))

func flap_tip()->Vector2:
	var projection:=cos(PI*flap)
	return Vector2(720,MOUTH_Y-projection*(160 if projection>=0 else 95))

func touches_flap(p:Vector2)->bool:
	var tip:=flap_tip()
	var triangle:=PackedVector2Array([Vector2(POCKET_LEFT,MOUTH_Y),Vector2(POCKET_RIGHT,MOUTH_Y),tip])
	return p.distance_to(tip)<=7 or Geometry2D.is_point_in_polygon(p,triangle)

func paper_ink(cream:String,kraft:String)->Color:
	return Color(kraft if g.envelope_stock=="kraft" else cream)

func _paper_light(vertices:PackedVector2Array,tint:Color)->PackedColorArray:
	var amber:=wick_light()
	if amber==0.0:return PackedColorArray([tint])
	var colours:=PackedColorArray()
	var shift:=Vector2.UP*117.0*smoothstep(0,.36,postage_time)
	for point in vertices:
		var reach:=1.0-smoothstep(320.0,790.0,(point+shift).distance_to(WICK))
		colours.append(tint*Color.WHITE.lerp(Color("ffcc86"),amber*reach*.58))
	return colours

func envelope_piece(vertices:PackedVector2Array, paper:Texture2D, origin:Vector2, size:Vector2, tint:Color)->void:
	var uv:=PackedVector2Array()
	for point in vertices:uv.append((point-origin)/size)
	g.draw_polygon(vertices,_paper_light(vertices,tint),uv,paper)

func draw_flap(tip:Vector2,front:bool)->void:
	var left:=Vector2(POCKET_LEFT,MOUTH_Y)
	var right:=Vector2(POCKET_RIGHT,MOUTH_Y)
	if absf(tip.y-MOUTH_Y)<.5:
		g.draw_line(left,right,paper_ink("bba886","aa8057"),1.5,true)
		return
	if front:
		var shadow:=tip+Vector2(0,6)
		g.draw_colored_polygon(PackedVector2Array([left,right,shadow]),paper_ink("a9531b69","7d220e92"))
	var face:=Tools.art("kraft" if g.envelope_stock=="kraft" else "cream")
	var tint:=Color.WHITE if front else Color("fff2d8")
	var triangle:=PackedVector2Array([left,right,tip])
	g.draw_polygon(triangle,_paper_light(triangle,tint),PackedVector2Array([Vector2(.01,.01),Vector2(.99,.01),Vector2(.5,.6)]),face)
	g.draw_polyline(PackedVector2Array([left,tip,right]),paper_ink("e7b777","be713e"),1.4,true)

static func pour_offset()->Vector2:
	return SPOON_LIP.rotated(POUR_ANGLE)+Vector2.DOWN*DROP_HEIGHT

func wax_in_pool()->float:
	return smoothstep(.24,.82,pour)

func envelope(at: Vector2 = Vector2(720,545), scale: float = 1.0, show_letter: bool = false) -> void:
	g.draw_set_transform(at-Vector2(720,545)*scale,0,Vector2.ONE*scale)
	var tip:=flap_tip()
	var stock:="kraft_front" if g.envelope_stock=="kraft" else "cream_front"
	var face:=Tools.art(stock)
	var extent:=Vector2(440,245)
	var corner:=Vector2(POCKET_LEFT,MOUTH_Y)
	var right:=Vector2(POCKET_RIGHT,MOUTH_Y)
	var down:=Vector2(0,extent.y)
	var notch:=Vector2(720,504)
	Tools.Art.place(g,stock,Rect2(corner,extent),6.0)
	if tip.y<=MOUTH_Y:draw_flap(tip,false)
	g.draw_colored_polygon(PackedVector2Array([corner,right,notch]),paper_ink("cfac80","a75f3a"))
	if show_letter and (in_pocket or inserted):g.folded_sheet(letter_pos, HALF_PAPER,true)
	# Both side folds come from unwarped paper. Only the top flap rotates.
	envelope_piece(PackedVector2Array([corner,notch,corner+down]),face,corner,extent,Color("fff4e9"))
	envelope_piece(PackedVector2Array([right,right+down,notch]),face,corner,extent,Color("f8eadc"))
	envelope_piece(PackedVector2Array([corner+down,notch,right+down]),face,corner,extent,Color.WHITE)
	var seam:=paper_ink("d49751a3","a3502ea0")
	g.draw_polyline(PackedVector2Array([corner+down+Vector2(5,-6),notch,right+down-Vector2(5,6)]),seam,3.5,true)
	if tip.y>MOUTH_Y:draw_flap(tip,true)
	if show_letter and not in_pocket and not inserted:g.folded_sheet(letter_pos,HALF_PAPER)
	g.draw_set_transform(Vector2.ZERO)
func bead_origin()->Vector2:
	return BEAD_PILE-PELLET_GRIP*BEADS_SIZE

func draw() -> void:
	# All four tools already occupy the wood when the sheet is folded.
	if g.stage=="ENVELOPE":envelope(Vector2(720,545),1,true)
	elif g.stage in ["WAX_SEAL","SEND"]:
		_cast_light()
		var travel:=smoothstep(0,.36,postage_time)
		envelope(Vector2(720,545-117*travel))
		if phase=="POUR":
			var tint:=Color("a95a38") if can_pour() else Color("aa6d4eaa")
			g.draw_arc(SEAM,18,0,TAU,36,tint,2.0,true)
			if can_pour():g.draw_circle(SEAM,5,tint)
		wax_art()
		var kind:int=g.NAMES.find(g.stamp)
		var start:Vector2=g.postage_rect(kind).get_center()-Vector2(0,7)
		var center:=start.lerp(Vector2(892,357),travel)
		if g.assigned_postage:
			preload("atelier/postage.gd").paint(g,Rect2(center-Vector2(35,36),Vector2(70,72)),g.postage_id)
		else:
			g.Paper.paint(g,Rect2(center-Vector2(38,29),Vector2(76,58)),kind,false)
			g.draw_stamp(center,kind,.62)
	draw_kit()

func draw_kit()->void:
	candle_art()
	# Keep the painted striker on BOX, including during a missed strike.
	Tools.Art.place(g,"matches",Rect2(BOX.position-Vector2(4,51),Vector2(115,72)),4)
	g.draw_line(match_pos+Vector2(45,17),match_pos,Color("ffd497"),5,true)
	g.draw_circle(match_pos,5,Color("852f1f"),true,-1,true)
	g.draw_circle(match_pos-Vector2(1,1),3,Color("cf5532"),true,-1,true)
	if match_lit:Tools.paint_flame(g,match_pos,.53,time)
	var packet:=Rect2(bead_origin()+Vector2(150,0)*GRAIN_SCALE,Vector2(170,135)*GRAIN_SCALE)
	g.draw_texture_rect_region(Tools.art("beads"),packet,Rect2(150,0,170,135))
	for i in GRAIN_CUTS.size():
		if grain_index==i and (pellets or pour_committed or drag=="pellets"):continue
		draw_grain(i,grain_at(i))
	var tilt:=spoon_pitch
	if phase=="POURING":tilt+=POUR_ANGLE*smoothstep(0,.2,pour)*(1.0-smoothstep(.83,1,pour))
	var lip:=spoon+hand_offset+SPOON_LIP.rotated(tilt)
	if phase=="POURING":
		var first_drop:=smoothstep(.14,.24,pour)
		var last_drop:=smoothstep(.73,.82,pour)
		if first_drop>0 and last_drop<1:
			var flow:=sin(PI*clampf((pour-.14)/.68,0,1))
			g.draw_line(lip.lerp(pool,last_drop),lip.lerp(pool,first_drop),Color("ad5442"),2+flow*4,true)
	g.draw_set_transform(spoon+hand_offset,tilt,Vector2.ONE)
	Tools.paint(g,"spoon",Rect2(-SPOON_BOWL*SPOON_SIZE,SPOON_SIZE))
	if pellets:draw_spoon_wax()
	_spoon_reflection()
	g.draw_set_transform(Vector2.ZERO)
	stamp_art(stamp)
	# Before release the player's hand passes above the rim.
	if drag=="pellets":draw_grain(grain_index,pointer-grain_grip)


func spoon_point(pixel:Vector2)->Vector2:
	return (pixel/SPOON_SOURCE-SPOON_BOWL)*SPOON_SIZE

# Cross-sections are in the original spoon's own space, including when tipped.
func wax_section(level:float,depth:float)->PackedVector2Array:
	var outline:=PackedVector2Array()
	var flow:=smoothstep(.10,.65,pour)
	var width:=40.0*sqrt(level)
	var center:=Vector2(51+flow*5,48-13*level+depth)
	for i in 48:
		var a:=TAU*i/48
		var x:=cos(a)
		var y:=sin(a)
		var edge:=Vector2(x*width,(12.7*y+flow*6*x)*sqrt(level))
		outline.append(spoon_point(center+edge))
	return outline

func draw_spoon_wax()->void:
	var opening:=PackedVector2Array()
	for pixel:Vector2 in SPOON_OPENING:opening.append(spoon_point(pixel))
	var melted:=smoothstep(.015,1.0,heat)
	var level:=melted*(1.0-smoothstep(.14,.76,pour))
	if level>.002:
		# A dark body meets the front wall. The lighter liquid rises above it,
		# with a narrow reflection just inside the back of the bowl.
		for depth:float in [5.0,2.8,0.0]:
			var color:=Color("793328") if depth>3 else (Color("a64231") if depth>0 else Color("ba5841"))
			for part in Geometry2D.intersect_polygons(wax_section(level,depth),opening):
				if not Geometry2D.triangulate_polygon(part).is_empty():g.draw_colored_polygon(part,color)
		if level>.10:
			var surface:=wax_section(level,0.0)
			var gleam:=PackedVector2Array()
			for i in range(28,35):gleam.append(surface[i].lerp(surface[i-24],.09))
			g.draw_polyline(gleam,Color("f8b27b").lerp(Color("ffe1ac"),level*.38),1.9*level,true)
	if melted>=1:return
	# The original solid sinks through a rising liquid line, bottom first.
	# Neither its texture scale nor its front lip mask changes on pickup.
	var center:=spoon_point(Vector2(51,39+13*melted))
	center+=drop_offset*(1.0-smoothstep(0,1,settling))
	var edge:=52.0-15*melted
	var exposed:=PackedVector2Array([spoon_point(Vector2(0,0)),spoon_point(Vector2(103,0))])
	for x in range(100,-1,-5):
		exposed.append(spoon_point(Vector2(x,edge+1.7*melted*sin((x-25)*.074))))
	for part in Geometry2D.intersect_polygons(opening,exposed):
		draw_grain(grain_index,center,part)
