extends Control
## One gesture commits one reversible, serializable layer. Use the same
## geometry for the two faces, the live preview and the export viewport.
signal edited
signal handled(action:String)
const PAPERS=preload("res://assets/authoring/campaign_mail_20261204/cutouts/thanks_sheet.png")
const TAGS=preload("res://assets/authoring/sharing_0102/bookstack.png")
const PAPER=Rect2(216,48,647,820)
var reduced:=false
var effect:=""
var motion:Tween
var amount:=0.
var offcut:=0.
var last_rub:=-1000
var last_tip:=-1000
var erased:Dictionary={}

static func tint(i:int)->Color:
	var shade:=Color(STOCK[i])
	shade.a=1.
	return shade/Color("eee7db")

func animate(action:String)->void:
	if motion and motion.is_valid():motion.kill()
	effect=action
	amount=0.
	if not reduced and not freeze and is_inside_tree() and action in ["mount","stock","hole","tie","stamp","cut"]:
		amount=1.
		motion=create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		motion.tween_method(func(v:float):amount=v;queue_redraw(),1.,0.,.24 if action=="cut" else .16)
	queue_redraw()

signal invalid(kind:String)
const TYPES=["灯塔","自行车","邮局","车站柠檬树","小浣熊","海鸥","金毛","小猪","银杏","干花","蕨类","树叶","几何","线条","墨迹","手绘","邮票","信封","邮戳","旧车票","空白","格纹","条纹","纯文字"]
const NAMES=["Lighthouse","Bicycle","Post office","Lemon tree","Raccoon","Seagull","Retriever","Pig","Ginkgo","Flowers","Fern","Leaf","Geometry","Lines","Ink","Doodle","Stamp","Envelope","Postmark","Ticket","Blank","Checks","Stripes","Type"]
const STOCK=["dbae72","fae8c3","e1d8c4","e6f1db99","f7d9ca","c8ddd5"]
const INKS=["89432e","34665b","64526b","3f3941"]
# Do not reinterpret a player's existing print as a different picture.
const LEGACY_ART=["045","099","077","039","073","R50"]
const ART=["Parasol","Lamplit","Post","Fountain","Laundry","Sunset"]
# Original street pixels, in source coordinates. The postal street is already
# resident when the player walks into the shop. No new copy of a panorama.
const Street=preload("res://scripts/rebuild/street_texture_cache.gd")
const VIEWS={
	"Parasol":[1,Rect2(4950,207,355,356),"海边的红伞","Red parasol"],
	"Lamplit":[3,Rect2(3692,80,492,493),"书店的灯","Bookshop at night"],
	"Post":[0,Rect2(2068,14,559,559),"早班邮局","Morning post"],
	"Fountain":[1,Rect2(5292,32,529,529),"喷泉","The fountain"],
	"Laundry":[0,Rect2(270,66,506,506),"晒被子的早晨","Washing day"],
	"Sunset":[2,Rect2(3346,81,493,493),"黄昏的树","At sundown"]}
const TOOLS=preload("res://assets/authoring/bindery_0102/tools.png")
const TOOL_CUTS=[Rect2(61,52,325,362),Rect2(445,78,338,328),Rect2(856,85,367,291),
	Rect2(45,506,342,292),Rect2(418,455,399,339),Rect2(901,457,279,338)]
const HAND=preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf")
const BLOCKS=["flower","feather","building-lighthouse","mail"]
const Plates=preload("res://scripts/bookshop/plates.gd")
const Cuts=preload("res://scripts/bookshop/engravings.gd")
const Type=preload("res://scripts/bookshop/editions.gd")
var prints:Dictionary={}
var block:=0
var hover:=Vector2(-99,-99)
var missed:=0.0
var english:=false
var design:Dictionary
var face:=0
var tool:=""
var ink:=1
var path:Array=[]
var before:Array=[]
var after:Array=[]
var freeze:=false
var typing:=false
var last_input:=-1000
const SUMMER:="bl-add-ms-46700:summer"
const WINTER:="bl-add-ms-46700:winter"

static func line_from(part:String,en:bool)->String:
	if part==SUMMER:return "in Memory of a Summer Day" if en else "纪念夏天的那一天"
	if part==WINTER:return "A Christmas Gift to a Dear Child" if en else "送给亲爱的孩子的圣诞礼物"
	return ""

func plate(id:String)->Texture2D:
	if prints.has(id):return prints[id]
	if id in LEGACY_ART:
		prints[id]=Plates.load_plate(id)
		return prints[id]
	if not VIEWS.has(id):return null
	var periods:=Street.acquire("postal",Street.paths_for("postal"),int(VIEWS[id][0]))
	if periods.is_empty():return null
	for view:String in ART:
		var print_view:=AtlasTexture.new()
		print_view.atlas=periods[VIEWS[view][0]]
		print_view.region=VIEWS[view][1]
		print_view.filter_clip=true
		prints[view]=print_view
	return prints[id]

func mount_print(id:String)->void:
	if not plate(id):return
	var next:=design.duplicate(true)
	if next.get("plate","")==id:next.erase("plate")
	else:next.plate=id
	change(next,"mount" if next.has("plate") else "lift")

func stock(n:int)->void:
	if n==int(design.paper):return
	var next:=design.duplicate(true)
	next.paper=n
	change(next,"stock")

func remove_imprint()->void:
	if not design.has("imprint"):return
	var next:=design.duplicate(true)
	next.erase("imprint")
	next.erase("inscription")
	change(next,"lift")

func write_words(words:String)->void:
	if words==design.words[face]:return
	typing=true
	var now:=Time.get_ticks_msec()
	var next:=design.duplicate(true)
	next.words[face]=words
	if now-last_input<650 and not before.is_empty() and after.is_empty():
		design=next
		queue_redraw()
		edited.emit()
	else:change(next,"")
	if now-last_tip>190:
		last_tip=now
		handled.emit("writing")
	last_input=now
	typing=false

static func make(index:int)->Dictionary:
	return {"style":index,"paper":index%6,"hole":[],"thread":false,"faces":[[],[]],"words":["",""],"cut":0.0}

func cancel()->bool:
	if path.is_empty():return false
	path=[]
	erased.clear()
	queue_redraw()
	return true

func _ready()->void:
	mouse_exited.connect(func():
		hover=Vector2(-99,-99)
		queue_redraw())

func _gui_input(event:InputEvent)->void:
	if event is InputEventMouseMotion and not freeze:
		hover=event.position*180.0/size.x
		if tool!="":queue_redraw()
	if freeze or tool=="":return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		if event.canceled:
			cancel()
			return
		if event.pressed:
			if event.position.y*180.0/size.x>540-float(design.cut):return
			var focus:=get_viewport().gui_get_focus_owner()
			if focus is LineEdit or focus is TextEdit:focus.release_focus()
			path=[pair(event.position)]
			erased.clear()
			if tool=="eraser":rub(path[0],path[0])
			elif tool=="pen":
				last_rub=Time.get_ticks_msec()
				handled.emit("draw")
			queue_redraw()
		elif not path.is_empty():
			if Rect2(Vector2.ZERO,size).has_point(event.position) or (tool=="cut" and event.position.y>=0 and event.position.y<size.y):
				if tool=="eraser":rub(path[-1],pair(event.position))
				path.append(pair(event.position))
				apply()
			cancel()
	elif event is InputEventMouseMotion and not path.is_empty():
		var point:=pair(event.position)
		if path[-1]==point:return
		if tool=="eraser":rub(path[-1],point)
		if tool=="pen" and Time.get_ticks_msec()-last_rub>258 and point[1]<=540-design.cut:
			last_rub=Time.get_ticks_msec()
			handled.emit("draw")
		path.append(point)
		queue_redraw()

func pair(pos:Vector2)->Array:
	var p:=pos*180.0/size.x
	return [roundi(clampf(p.x,2,178)),roundi(clampf(p.y,2,538))]

# Follow the whole eraser sweep, including narrow marks crossed between
# mouse samples. A stationary dab removes just the uppermost stroke.
func rub(a:Array,b:Array)->void:
	if a==b and not erased.is_empty():return
	var tip:=Vector2(a[0],a[1])
	var end:=Vector2(b[0],b[1])
	var marks:Array=design.faces[face]
	for i in range(marks.size()-1,-1,-1):
		if erased.has(i):continue
		var pts:Array=marks[i].points
		if pts.is_empty():continue
		var prev:=Vector2(pts[0][0],pts[0][1])
		var radius:=26. if marks[i].tool=="stamp" else 10.
		for q:Array in pts:
			var point:=Vector2(q[0],q[1])
			if near_stroke(tip,end,prev,point,radius):
				erased[i]=true
				break
			prev=point
		if a==b and not erased.is_empty():break

static func near_stroke(a:Vector2,b:Vector2,c:Vector2,d:Vector2,r:float)->bool:
	if a==b:return a.distance_to(c if c==d else Geometry2D.get_closest_point_to_segment(a,c,d))<=r
	if c==d:return c.distance_to(Geometry2D.get_closest_point_to_segment(c,a,b))<=r
	var nearest:=Geometry2D.get_closest_points_between_segments(a,b,c,d)
	return nearest[0].distance_to(nearest[1])<=r

func cut_allowed(y:float)->bool:
	return y>=390 and y<=533 and y<540-design.cut and (design.hole.is_empty() or y>=design.hole[1]+20)

func apply()->void:
	var point:Array=path[-1]
	var action:=tool
	var next:=design.duplicate(true)
	if point[1]>540-float(next.cut) or (tool=="pen" and path.any(func(q):return q[1]>540-float(next.cut))):return
	match tool:
		"hole":
			if point[0]<18 or point[0]>162 or point[1]<18 or point[1]>512-next.cut:
				invalid.emit("craft.hole_error")
				return
			if not next.hole.is_empty() and int(next.hole[0])==point[0] and int(next.hole[1])==point[1]:return
			next.hole=point
			next.thread=false
		"thread":
			if next.hole.is_empty():
				invalid.emit("craft.no_hole")
				return
			if Vector2(next.hole[0],next.hole[1]).distance_to(Vector2(point[0],point[1]))>31:
				handled.emit("miss")
				if not reduced:
					missed=1
					create_tween().tween_method(func(v:float):missed=v;queue_redraw(),1.0,0.0,.32)
				return
			next.thread=not next.thread
			action="tie" if next.thread else "untie"
			if next.thread:next.cord=ink
		"cut":
			var y:=int(path[0][1])
			if absf(path[0][0]-point[0])<126 or not cut_allowed(y) or path.any(func(q):return absf(q[1]-y)>24):
				invalid.emit("craft.cut_error")
				return
			offcut=540.-float(next.cut)-y
			next.cut=540-y
		"eraser":
			if erased.is_empty():return
			for i in range(next.faces[face].size()-1,-1,-1):
				if erased.has(i):next.faces[face].remove_at(i)
			erased.clear()
		"pen","stamp":
			if tool=="stamp":
				point=[clampi(point[0],25,155),clampi(point[1],25,515-int(next.cut))]
			next.faces[face].append({"tool":tool,"block":block,"ink":ink,"points":path.duplicate(true) if tool=="pen" else [point]})
		_:return
	change(next,action)

func change(next:Dictionary,action:String)->void:
	if not typing:last_input=-1000
	before.append(design)
	if before.size()>64:before.pop_front()
	design=next
	after.clear()
	animate(action)
	if action!="" and action!="pen":handled.emit(action)
	edited.emit()

func cycle_paper()->void:
	var next:=design.duplicate(true)
	next.paper=(int(next.paper)+1)%6
	change(next,"stock")

func undo(redo:=false)->void:
	if cancel():return
	last_input=-1000
	var source:=after if redo else before
	if source.is_empty():return
	var dest:=before if redo else after
	dest.append(design)
	design=source.pop_back()
	animate("")
	handled.emit("redo" if redo else "undo")
	edited.emit()
	queue_redraw()

func line(points:Array,color:Color,width:=3.0)->void:
	var vertices:=PackedVector2Array()
	for v:Array in points:vertices.append(Vector2(v[0],v[1]))
	if vertices.size()>1:draw_polyline(vertices,color,width,true)
	if not vertices.is_empty():draw_circle(vertices[0],width*.5,color)

# Every layer uses paper coordinates, also when printing a high-resolution copy.
func lettering(copy:String,box:Rect2,pt:int,c:Color)->void:
	if copy.is_empty():return
	var face_font:Font=HAND if design.get("plate","") in ART else Type.FACE
	var flags:=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
	var extent:=face_font.get_multiline_string_size(copy,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,pt,-1,flags)
	while pt>10 and (extent.y>box.size.y or extent.x>box.size.x+1):
		pt-=1
		extent=face_font.get_multiline_string_size(copy,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,pt,-1,flags)
	var base:=box.position+Vector2(0,face_font.get_ascent(pt)+(box.size.y-extent.y)*.5)
	draw_multiline_string(face_font,base,copy,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,pt,-1,c,flags)

func print_block(p:Vector2,index:int,c:Color)->void:
	var die:=Cuts.icon("rubber-stamp" if index<0 else BLOCKS[index%4])
	draw_texture_rect(die,Rect2(p-Vector2(21,21),Vector2(42,42)),false,c)

func print_stroke(mark:Dictionary,h:float)->void:
	var color:=Color(INKS[int(mark.ink)])
	var points:Array=mark.points
	if points.is_empty():return
	if mark.tool=="stamp":
		var p:=Vector2(points[0][0],points[0][1])
		if p.y+22<=h:print_block(p,int(mark.get("block",-1)),color)
	else:
		var run:Array=[]
		for point:Array in points:
			if point[1]<h-1:run.append(point)
			elif not run.is_empty():
				line(run,color)
				run.clear()
		if not run.is_empty():line(run,color)

func _draw()->void:
	if design.is_empty():return
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*size.x/180.0)
	var idx:=int(design.style)
	var c:=Color(INKS[idx%4]).darkened(.20)
	var h:=540.0-float(design.cut)
	var stock:=int(design.paper)
	var texture_area:=PAPER
	texture_area.size.y*=h/540.
	var leaf:=Rect2(0,-9*amount if effect=="stock" else 0,180,h)
	if not freeze:
		draw_texture_rect_region(PAPERS,Rect2(3,5,180,h),texture_area,Color("43291a40"))
		if effect=="cut" and amount>0. and offcut>0:
			var strip:=texture_area
			strip.position.y+=strip.size.y
			strip.size.y=offcut*PAPER.size.y/540.
			draw_texture_rect_region(PAPERS,Rect2(3*(1.-amount),h+22*(1.-amount),180,offcut),strip,tint(stock)*Color(1.,1.,1.,amount))
	draw_texture_rect_region(PAPERS,leaf,texture_area,tint(stock))
	if idx in [21,22]:
		for y in range(30,int(h)-9,20):draw_line(Vector2(9,y),Vector2(171,y),Color(c,.2),1)
		if idx==21:
			for x in range(30,170,20):draw_line(Vector2(x,8),Vector2(x,h-8),Color(c,.2),1)
	var credit:String=design.get("imprint","")
	var picture:=plate(design.get("plate","")) if face==0 else null
	if picture:
		var mount:=Rect2(16,49,148,124 if credit!="" else 173)
		if effect=="mount":mount.position.y-=12.*amount
		draw_texture_rect_region(picture,mount,Plates.crop(picture,mount.size,false,design.plate))
	if credit in [SUMMER,WINTER]:
		if face==0:
			var original:=line_from(credit,true)
			var words:String=original if design.get("inscription")==original else line_from(credit,false)
			if words!=original and credit==WINTER:words="送给亲爱的孩子\n的圣诞礼物"
			lettering(words,Rect2(12,182 if picture else 55,156,76 if picture else 184),19 if words!=original else 20,c)
		else:
			lettering("Lewis Carroll\nAlice's Adventures\nUnder Ground",Rect2(12,70,156,90),17,c)
			lettering("1864\nBritish Library\nAdd MS 46700",Rect2(12,169,156,84),15,c)
	elif face==0 and not picture and idx<20:
		var motif:String=preload("res://scripts/bookshop/print.gd").MARKS[idx]
		draw_texture_rect(Cuts.icon(motif),Rect2(54,99,72,72),false,c)
		lettering(NAMES[idx] if english else TYPES[idx],Rect2(12,201,156,43),18,c)
	elif idx==23 and not picture:
		lettering(("READ MORE" if face==0 else "TALK LESS") if english else ("多读书" if face==0 else "少说话"),Rect2(12,120,156,60),22,c)
	lettering(design.words[face],Rect2(12,272,156,minf(125,h-291)),20,c)
	var marks:Array=design.faces[face]
	for i in marks.size():
		if not erased.has(i):print_stroke(marks[i],h)
	if not freeze and hover.y>=0 and hover.y<h:
		if tool=="stamp":
			var target:=hover.clamp(Vector2(25,25),Vector2(155,h-25))
			if not path.is_empty() or (effect=="stamp" and amount>.01):
				if path.is_empty() and not marks.is_empty() and marks[-1].tool=="stamp":
					var hit:Array=marks[-1].points[0]
					target=Vector2(hit[0],hit[1])
				draw_texture_rect_region(TOOLS,Rect2(target-Vector2(25,56),Vector2(50,61)),TOOL_CUTS[5],Color(1,1,1,1. if not path.is_empty() else amount))
			else:print_block(target,block,Color(Color(INKS[ink]),.44))
		elif tool=="hole":
			draw_texture_rect(Cuts.icon("circle"),Rect2(hover-Vector2(11,11),Vector2(22,22)),false,Color(c,.7))
		elif tool=="eraser":
			draw_texture_rect_region(TOOLS,Rect2(hover-Vector2(5,25),Vector2(31,30)),TOOL_CUTS[1],Color(1.,1.,1.,.90))
		elif tool=="cut":
			var y:=hover.y if path.is_empty() else float(path[0][1])
			if cut_allowed(y) and not path.any(func(q):return absf(q[1]-y)>24):
				draw_dashed_line(Vector2(0,y),Vector2(180,y),c,1.4,6)
				if not path.is_empty():draw_line(Vector2(path[0][0],y),Vector2(hover.x,y),c,2,true)
	if not path.is_empty() and tool=="pen":
		print_stroke({"tool":"pen","points":path,"ink":ink},h)
	if not design.hole.is_empty():
		var p:=Vector2(design.hole[0],design.hole[1])
		# Only the actual punched opening receives a circular hit indication.
		var radius:=8.0
		if not freeze and tool=="thread":radius+=missed*4.
		if effect=="hole":radius-=1.5*amount
		draw_circle(p,radius,Color("62452d"),true,-1,true)
		if design.thread:
			# Three adjacent cuts follow the bend in the existing gift tag's
			# tassel, leaving its paper behind. Scale from the player's hole.
			var shade:=Color(INKS[clampi(int(design.get("cord",0)),0,3)])/Color("576059")
			var unit:=minf(.264,minf(p.y/62.,(h-p.y)/128.))
			var side:float=-1. if p.x>132. else 1.
			var swing:=.19*amount if effect=="tie" else 0.
			draw_set_transform(p*size.x/180.,swing*side,Vector2(side,1.)*unit*size.x/180.)
			draw_texture_rect_region(TAGS,Rect2(-13,-57,112,35),Rect2(1066,332,112,35),shade)
			draw_texture_rect_region(TAGS,Rect2(-12,-22,19,26),Rect2(1067,367,19,26),shade)
			draw_texture_rect_region(TAGS,Rect2(56,-22,106,151),Rect2(1135,367,106,151),shade)
		elif not freeze and tool=="thread":
			draw_texture_rect(Cuts.icon("circle"),Rect2(p-Vector2.ONE*(radius+6),Vector2.ONE*(radius+6)*2.),false,c)
