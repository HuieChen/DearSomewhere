extends RefCounted
# One finishing controller owns hit tests, persistent physical state and draw order.
# Port of Solmere's original September finishing controller. The workshop supplies
# the paper preview, room, sound, and durable draft. Coordinates are in its 1440x810 space.
const Tools=preload("res://modules/letter_office/desk_tools.gd")
var g: Control
var in_pocket:=false
var grip:=Vector2.ZERO
var spoon_grip:=Vector2.ZERO
var stamp_grip:=Vector2.ZERO
const HALF_PAPER:=Vector2(164,116)
var letter_pos:=Vector2(720,290)
var inserted:=false
var flap:=0.0
var phase:="MATCH"
var drag:=""
var pointer:=Vector2.ZERO
var previous:=Vector2.ZERO
var match_pos:=Vector2(280,690)
var match_lit:=false
var match_life:=0.0
var strike:=0.0
var candle:=false
var pellets:=false
var spoon:=Vector2(355,380)
var heat:=0.0
var pour:=0.0
var pool:=Vector2(720,525)
var pour_good:=false
var pour_committed:=false
var stamp:=Vector2(1160,490)
var press_time:=0.0
var impressed:=false
var impression_good:=false
var cool:=0.0
var time:=0.0
const SEAM=Vector2(720,525)
const WICK=Vector2(160,461)
const BOX=Rect2(104,685,133,28)
func _init(host: Control) -> void: g=host
func active() -> bool: return g.stage in ["ENVELOPE","WAX_SEAL"]
func hint() -> String:
	if g.stage=="ENVELOPE":
		return "把折好的信放进信封，轻轻送入一半就好。" if not inserted else "拖住上方三角翻盖，向下拉到封口。"
	match phase:
		"MATCH": return "拖起火柴，在火柴盒侧面划过，再把火苗移到烛芯。"
		"PELLETS": return "拖一份蜡粒到小勺的凹槽里。"
		"MELT": return "将勺子放在烛火上方，让蜡粒完全融化。"
		"POUR": return "把融蜡勺移到封口圆标上方后松手。倒下的蜡无法收回。"
		"POURING": return "正在倾倒。蜡迹会永久留在落下的位置。"
		"STAMP": return "拖起印章，将底座压在蜡上，按住至少一秒再松开。" if pour_good else "蜡倒偏了，痕迹会保留。仍可盖章并寄出这封信。"
		_: return "等待火漆冷却。印记已定型，不能重盖。"
func say() -> void: g.say(hint())
func mouse_move(p: Vector2) -> void:
	previous=pointer;pointer=p
	match drag:
		"letter":
			var following:Vector2=(p-grip).clamp(HALF_PAPER,Vector2(1440,810)-HALF_PAPER)
			var lip_y:=430.0-HALF_PAPER.y
			if following.y<lip_y-2 or absf(following.x-720)>55:
				in_pocket=false
			elif not in_pocket and letter_pos.y<=lip_y+.5 and following.y>letter_pos.y and following.y>=lip_y:
				var crossing:=clampf((lip_y-letter_pos.y)/(following.y-letter_pos.y),0.0,1.0)
				in_pocket=absf(lerpf(letter_pos.x,following.x,crossing)-720)<=55
			letter_pos=following
			if in_pocket: letter_pos.x=lerpf(letter_pos.x,720,0.5)
		"flap": flap=clampf((p.y-270)/255.0,0,1)
		"match":
			match_pos=p
			if BOX.grow(9).has_point(p):
				strike+=absf(p.x-previous.x)
				if strike>65 and not match_lit:
					match_lit=true;match_life=24;g.audio.play("MATCH_STRIKE")
			elif not match_lit: strike=0
			if match_lit and p.distance_to(WICK)<34:
				candle=true;phase="PELLETS";g.audio.play("FIRE_LOOP");say()
		"spoon": spoon=(p-spoon_grip).clamp(Vector2(75,210),Vector2(1250,750))
		"stamp": stamp=(p-stamp_grip).clamp(Vector2(400,270),Vector2(1240,730))
	g.queue_redraw()
func input(p: Vector2, down: bool) -> void:
	pointer=p;previous=p
	if g.stage=="ENVELOPE":
		if down:
			if not inserted and Rect2(letter_pos-HALF_PAPER,HALF_PAPER*2).has_point(p):
				drag="letter";grip=p-letter_pos;g.audio.play("PAPER_PICK")
			elif inserted and p.distance_to(Vector2(720,270+flap*255))<125: drag="flap"
		else:
			if drag=="letter":
				inserted=in_pocket and letter_pos.y>=512
				if inserted:g.envelope_inserted=true;g.audio.play("ENVELOPE_INSERT")
				else:in_pocket=false;letter_pos=Vector2(720,290)
			elif drag=="flap" and flap>=0.94:
				flap=1;g.stage="WAX_SEAL";g.audio.play("ENVELOPE_CLOSE");g.build_ui()
			drag="";say();g.changed()
	elif g.stage=="WAX_SEAL": wax_input(p,down)
func wax_input(p: Vector2, down: bool) -> void:
	if phase in ["POURING","COOL"]: return
	if down:
		if phase=="MATCH" and (p.distance_to(match_pos)<65 or BOX.has_point(p)):
			drag="match";match_pos=p;strike=0
		elif phase=="PELLETS" and p.distance_to(Vector2(310,600))<58: drag="pellets"
		elif phase in ["MELT","POUR"] and (p.distance_to(spoon)<56 or p.distance_to(spoon+Vector2(65,-24))<48): drag="spoon";spoon_grip=p-spoon
		elif phase=="STAMP" and (p.distance_to(stamp)<65 or p.distance_to(stamp-Vector2(0,65))<55): drag="stamp";stamp_grip=p-stamp;press_time=0
	else:
		if drag=="match":
			match_pos=Vector2(280,690)
			if candle: match_lit=false
		elif drag=="pellets" and p.distance_to(spoon)<39:
			pellets=true;phase="MELT";g.audio.play("PAPER_PRESS")
		elif drag=="spoon" and phase=="POUR" and spoon.x>440 and spoon.y>350:
			pool=spoon+Vector2(-32,2).rotated(-.46)+Vector2(0,55);pour=0;pour_committed=true
			pour_good=pool.distance_to(SEAM)<=25 and heat>=0.95
			phase="POURING";g.audio.play("WAX_POUR")
		elif drag=="stamp":
			if stamp.distance_to(pool)<52:
				impressed=true;impression_good=pour_good and press_time>=1.0 and stamp.distance_to(pool)<=23
				phase="COOL";cool=0;g.audio.play("STAMP_RELEASE")
			stamp=Vector2(1160,490)
		drag="";say();g.changed()
func tick(delta: float) -> void:
	time+=delta
	if not active(): return
	if inserted and g.stage=="ENVELOPE":letter_pos=letter_pos.lerp(Vector2(720,555),1-exp(-delta*8))
	if phase in ["STAMP","COOL"]:spoon=spoon.lerp(Vector2(340,380),1-exp(-delta*5))
	if match_lit:
		match_life-=delta
		if match_life<=0: match_lit=false
	if phase=="MELT" and candle and spoon.distance_to(WICK-Vector2(0,40))<52:
		heat=minf(1,heat+delta/3.2)
		if heat>=1: phase="POUR";say();g.changed()
	if phase=="POURING":
		pour=minf(1,pour+delta/1.15)
		if pour>=1: phase="STAMP";pellets=false;say();g.changed()
	if phase=="STAMP" and drag=="stamp":
		if stamp.distance_to(pool)<23: press_time+=delta
		else: press_time=0
	if phase=="COOL":
		cool+=delta
		if cool>=1.8 and g.stage=="WAX_SEAL": g.stage="SEND";g.build_ui();say();g.changed()
func serialize() -> Dictionary:
	var state: Dictionary={}
	for key in ["inserted","flap","phase","candle","pellets","heat","pour","pool","pour_good","pour_committed","impressed","impression_good","cool","letter_pos","spoon","in_pocket"]:
		var value=get(key)
		state[key]=[value.x,value.y] if value is Vector2 else value
	return state
func restore(state: Dictionary) -> void:
	for key in state:
		if key not in serialize(): continue
		var value=state[key]
		set(key,Vector2(value[0],value[1]) if value is Array else value)
	if g.stage=="ENVELOPE" and inserted: letter_pos=Vector2(720,555)
func ellipse(center: Vector2, radius: Vector2, color: Color) -> void: g.draw_ellipse_custom(center,radius,color)
func poly(points: Array, color: String) -> void: g.painted_polygon(PackedVector2Array(points),Color(color),0.22)
func flame(at: Vector2, scale: float = 1.0) -> void:
	var sway:=sin(time*7.3)*4+sin(time*13)*2
	for layer in 3:
		var factor: float=[1.0,0.65,0.34][layer]*scale*(0.97+sin(time*5.8+layer)*.055)
		var points:=PackedVector2Array()
		for i in 25:
			var a:=TAU*i/24.0
			var y:=cos(a)
			points.append(at+Vector2(sin(a)*11*(1-y*0.55)+sway*(y+1)*0.4,-20-y*24)*factor)
		g.draw_colored_polygon(points,[Color("df873b"),Color("ffc963"),Color("fff2b3")][layer])
	ellipse(at+Vector2(0,-13)*scale,Vector2(28,34)*scale,Color(1,0.65,0.19,0.035))
func bead(at: Vector2, size: float = 1.0, seed_value: int = 0) -> void:
	var points:=PackedVector2Array()
	for i in 7:
		var angle:=TAU*i/7+seed_value*0.21
		points.append(at+Vector2(cos(angle)*9,sin(angle)*6)*size)
	g.draw_colored_polygon(points,Color("893d35"))
	ellipse(at+Vector2(-1,-2)*size,Vector2(6,3)*size,Color("b6634a"))
	g.draw_line(at+Vector2(-4,-3)*size,at+Vector2(1,-4)*size,Color("d18d6a"),1.2)
func candle_art() -> void:
	var scale:=.94
	Tools.paint_candle(g,Rect2(WICK-Vector2(58,66)*scale,Vector2(146,229)*scale),candle)
func stamp_art(at: Vector2) -> void:
	Tools.paint(g,"seal",Rect2(at-Vector2(33,106),Vector2(66,122)))
func wax_art() -> void:
	if not pour_committed: return
	var amount:=maxf(0.06,pour)
	var radius:=33*sqrt(amount)
	var points:=PackedVector2Array()
	for i in 49:
		var a:=TAU*i/48
		var r:=radius*(1+0.08*sin(a*5)+0.05*sin(a*9+pool.x))
		points.append(pool+Vector2(cos(a)*r,sin(a)*r*0.8))
	var shadow:=PackedVector2Array()
	for point in points: shadow.append(point+Vector2(1,3))
	g.draw_colored_polygon(shadow,Color("6f352e"))
	g.draw_colored_polygon(points,Color("a55140") if cool<1.8 else Color("914335"))
	g.draw_arc(pool,radius*0.78,3.5,5.5,24,Color("d5906a"),2,true)
	if impressed and impression_good:
		g.imprint_at(pool)
		return
	if impressed:
		if impression_good:
			g.draw_arc(pool,23,0,TAU,48,Color("d49975"),1.5,true)
			for n in 3: g.draw_arc(pool+Vector2((n-1)*10,0),6,PI,TAU,15,Color("dfaa81"),2,true)
		else:
			g.draw_arc(pool+Vector2(10,4),23,0.4,4.0,28,Color("c48260"),2,true)
			g.draw_line(pool-Vector2(18,9),pool+Vector2(14,15),Color("6b342a"),2)
func envelope(at: Vector2 = Vector2(720,545), scale: float = 1.0, show_letter: bool = false) -> void:
	g.draw_set_transform(at-Vector2(720,545)*scale,0,Vector2.ONE*scale)
	g.paper(Rect2(500,430,440,245),Color("cbc5b6"))
	if flap<=0:
		envelope_paper([Vector2(500,430),Vector2(940,430),Vector2(720,270+flap*255)],"e6e3d6")
		g.draw_line(Vector2(505,431),Vector2(720,274+flap*250),Color("b19a73"),1.5)
	g.draw_rect(Rect2(510,431,420,213),Color("e3cfa8") if flap>=0.95 else Color("ae9879"))
	if show_letter and (in_pocket or inserted):g.folded_sheet(letter_pos, HALF_PAPER,true)
	# Front pocket occludes the letter continuously as it crosses the opening.
	envelope_paper([Vector2(500,430),Vector2(748,525),Vector2(500,675)],"dedbcf")
	envelope_paper([Vector2(940,430),Vector2(692,525),Vector2(940,675)],"dedbcf")
	envelope_paper([Vector2(500,675),Vector2(720,500),Vector2(940,675)],"edeadd")
	g.draw_line(Vector2(503,672),Vector2(720,501),Color("c3ac86"),1.4)
	g.draw_line(Vector2(937,672),Vector2(720,501),Color("c3ac86"),1.4)
	if flap>0:
		envelope_paper([Vector2(500,430),Vector2(940,430),Vector2(720,270+flap*255)],"e8e5d8")
		g.draw_line(Vector2(500,430),Vector2(720,270+flap*255),Color("b8a07d"),1.4)
		g.draw_line(Vector2(940,430),Vector2(720,270+flap*255),Color("b8a07d"),1.4)
	if show_letter and not in_pocket and not inserted:g.folded_sheet(letter_pos,HALF_PAPER)
	if Rect2(500,430,440,245).has_point(pool): wax_art()
	g.draw_set_transform(Vector2.ZERO)
func envelope_paper(vertices: Array, color: String) -> void:
	g.draw_colored_polygon(PackedVector2Array(vertices),Color(color))
func draw() -> void:
	if g.stage=="ENVELOPE": envelope(Vector2(720,545),1,true)
	elif g.stage=="WAX_SEAL":
		envelope()
		if not Rect2(500,430,440,245).has_point(pool): wax_art()
		candle_art()
		# Matchbox: lid, drawer and rough striking surface are separate visible layers.
		g.paper(Rect2(99,658,145,57),Color("c38c5f"))
		g.draw_rect(Rect2(106,651,132,38),Color("e9d4a6"))
		g.draw_rect(BOX,Color("725b48"))
		for x in range(110,232,6): g.draw_line(Vector2(x,690),Vector2(x+3,706),Color("a58a67"),1)
		
		var mp:=match_pos
		g.draw_line(mp+Vector2(51,20),mp,Color("b9a079"),5,true)
		g.draw_circle(mp,5,Color("9c4b39"))
		if match_lit: flame(mp,0.65)
		Tools.paint(g,"beads",Rect2(274,557,132,56))
		var tilt:=0.0
		if phase=="POURING":tilt=sin(clampf(pour*4,0,1)*PI*.5)*-.46
		var lip:=spoon+Vector2(-32,2).rotated(tilt)
		if phase=="POURING":
			var flow:=sin(PI*pour)
			if flow>.03:g.draw_line(lip,pool,Color("ad5442"),2.0+flow*4,true)
		g.draw_set_transform(spoon,tilt,Vector2.ONE)
		Tools.paint(g,"spoon",Rect2(-34,-32,164,50))
		if pellets:
			var liquid:=heat*(1.0-pour)
			if liquid>.01:ellipse(Vector2(-5*pour,-1),Vector2(27,13)*sqrt(liquid),Color("a65343"))
			if heat<.98:
				for n in 6:bead(Vector2((n%3-1)*15,(n/3)*9-6),.8*(1-heat),n)
		g.draw_set_transform(Vector2.ZERO)
		if drag=="pellets":
			for n in 5: bead(pointer+Vector2((n%3-1)*13,(n/3)*11),0.8,n)
		stamp_art(stamp)
