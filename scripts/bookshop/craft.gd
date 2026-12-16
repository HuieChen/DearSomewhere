extends Control
## One gesture commits one reversible, serializable layer. Use the same
## geometry for the two faces, the live preview and the export viewport.
signal edited
signal invalid(kind:String)
const TYPES=["灯塔","自行车","邮局","车站柠檬树","小浣熊","海鸥","金毛","小猪","银杏","干花","蕨类","树叶","几何","线条","墨迹","手绘","邮票","信封","邮戳","旧车票","空白","格纹","条纹","纯文字"]
const NAMES=["Lighthouse","Bicycle","Post office","Lemon tree","Raccoon","Seagull","Retriever","Pig","Ginkgo","Flowers","Fern","Leaf","Geometry","Lines","Ink","Doodle","Stamp","Envelope","Postmark","Ticket","Blank","Checks","Stripes","Type"]
const STOCK=["dbae72","fae8c3","e1d8c4","e6f1db99","f7d9ca","c8ddd5"]
const INKS=["89432e","34665b","64526b","3f3941"]
var english:=false
var design:Dictionary
var face:=0
var tool:=""
var ink:=1
var path:Array=[]
var before:Array=[]
var after:Array=[]
var freeze:=false

static func make(index:int)->Dictionary:
	return {"style":index,"paper":index%6,"hole":[],"thread":false,"faces":[[],[]],"words":["",""],"cut":0.0}

func cancel()->bool:
	if path.is_empty():return false
	path=[]
	queue_redraw()
	return true

func _gui_input(event:InputEvent)->void:
	if freeze or tool=="":return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		if event.canceled:
			cancel()
			return
		if event.pressed:path=[pair(event.position)]
		elif not path.is_empty():
			if Rect2(Vector2.ZERO,size).has_point(event.position):
				path.append(pair(event.position))
				apply()
			cancel()
	elif event is InputEventMouseMotion and not path.is_empty():
		var point:=pair(event.position)
		if path[-1]==point:return
		path.append(point)
		queue_redraw()

func pair(pos:Vector2)->Array:
	var p:=pos*180.0/size.x
	return [roundi(clampf(p.x,2,178)),roundi(clampf(p.y,2,538))]

func apply()->void:
	var point:Array=path[-1]
	var next:=design.duplicate(true)
	match tool:
		"hole":
			if point[0]<18 or point[0]>162 or point[1]<18 or point[1]>512-next.cut:
				invalid.emit("craft.hole_error")
				return
			next.hole=point
			next.thread=false
		"thread":
			if next.hole.is_empty():
				invalid.emit("craft.no_hole")
				return
			if Vector2(next.hole[0],next.hole[1]).distance_to(Vector2(point[0],point[1]))>28:return
			next.thread=not next.thread
		"cut":
			if absf(path[0][0]-point[0])<156 or point[1]<395 or point[1]>533 or (not next.hole.is_empty() and next.hole[1]>point[1]-20):
				invalid.emit("craft.cut_error")
				return
			next.cut=540-point[1]
		"eraser":
			if next.faces[face].is_empty():return
			next.faces[face].pop_back()
		"pen","stamp":
			next.faces[face].append({"tool":tool,"ink":ink,"points":path.duplicate(true) if tool=="pen" else [point]})
		_:return
	change(next)

func change(next:Dictionary)->void:
	before.append(design)
	design=next
	after.clear()
	queue_redraw()
	edited.emit()

func cycle_paper()->void:
	var next:=design.duplicate(true)
	next.paper=(int(next.paper)+1)%6
	change(next)

func undo(redo:=false)->void:
	var source:=after if redo else before
	if source.is_empty():return
	var dest:=before if redo else after
	dest.append(design)
	design=source.pop_back()
	edited.emit()
	queue_redraw()

func line(points:Array,color:Color,width:=3.0)->void:
	var vertices:=PackedVector2Array()
	for v:Array in points:vertices.append(Vector2(v[0],v[1]))
	if vertices.size()>1:draw_polyline(vertices,color,width,true)
	if not vertices.is_empty():draw_circle(vertices[0],width*.5,color)

func _draw()->void:
	if design.is_empty():return
	var factor:=size.x/180.0
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*factor)
	var idx:=int(design.style)
	var c:=Color(INKS[idx%4])
	var h:=540.0-float(design.cut)
	draw_rect(Rect2(0,0,180,h),Color(STOCK[int(design.paper)]))
	draw_rect(Rect2(8,8,164,h-16),Color(c,.48),false,1.6)
	if idx==21 or idx==22:
		for y in range(30,int(h)-9,20):draw_line(Vector2(9,y),Vector2(171,y),Color(c,.32),1)
		if idx==21:
			for x in range(30,170,20):draw_line(Vector2(x,8),Vector2(x,h-8),Color(c,.32),1)
	if face==0 and idx<20:
		draw_arc(Vector2(90,144),57,0,TAU,60,c,2,true)
		var motif:String=preload("res://scripts/bookshop/print.gd").MARKS[idx]
		draw_texture_rect(preload("res://scripts/bookshop/engravings.gd").icon(motif),Rect2(54,107,72,72),false,c)
		draw_string(get_theme_default_font(),Vector2(10,233),NAMES[idx].to_upper(),HORIZONTAL_ALIGNMENT_CENTER,160,16,c)
	if idx==23:
		draw_string(get_theme_default_font(),Vector2(12,164),("READ MORE" if face==0 else "TALK LESS") if english else ("多读书" if face==0 else "少说话"),HORIZONTAL_ALIGNMENT_CENTER,156,22,c)
	for mark:Dictionary in design.faces[face]:
		var color:=Color(INKS[int(mark.ink)])
		if mark.tool=="pen":line(mark.points,color)
		else:
			var p:=Vector2(mark.points[0][0],mark.points[0][1])
			draw_arc(p,23,0,TAU,40,color,3,true)
			draw_line(p-Vector2(18,0),p+Vector2(18,0),color,4,true)
	if not path.is_empty() and tool in ["pen","cut"]:line(path,Color(INKS[ink]))
	draw_multiline_string(get_theme_default_font(),Vector2(16,286),design.words[face],HORIZONTAL_ALIGNMENT_CENTER,148,20,5,c)
	if not design.hole.is_empty():
		var p:=Vector2(design.hole[0],design.hole[1])
		draw_arc(p,10,0,TAU,32,c,3,true)
		if design.thread:
			draw_polyline(PackedVector2Array([p,p+Vector2(-8,-19),Vector2(p.x+6,1),p+Vector2(6,-17),p]),Color("ab4935"),5,true)

