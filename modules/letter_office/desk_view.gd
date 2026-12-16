extends RefCounted

const Art = preload("res://modules/letter_office/seaside_art.gd")
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const ART := "res://modules/letter_office/"
const SURFACE := Rect2(0, 0, 1440, 810)
const SCRAPS := Rect2(40, 180, 555, 506)
const FOLIO := Rect2(24, 153, 638, 570)
const FOLIO_SCALE := 0.96
const LETTERS := Rect2(1165, 604, 174, 43)
const DRAWER_PULL := Rect2(600, 749, 240, 60)
const OUTGOING := Rect2(1096, 434, 267, 143)
const OLD_LETTER_POSE := Transform2D(-.035, Vector2(1,.789), 0, Vector2(-109,123))
const LETTER_POSE := Transform2D(-.017, Vector2.ONE*.89, 0, Vector2(130,60))

static func folio_point(point: Vector2) -> Vector2:
	return FOLIO.get_center().lerp(point, FOLIO_SCALE)

# Late sun falling across the desk. The branch and its leaves are flat silhouettes.
static func shade(canvas:CanvasItem,points:Array,ink:Color)->void:
	var polygon:=PackedVector2Array()
	for i in range(0,points.size(),2):polygon.append(Vector2(points[i],points[i+1]))
	canvas.draw_colored_polygon(polygon,ink)

static func branch(canvas:CanvasItem,base:Vector2,tip:Vector2,leaves:Array)->void:
	var ink:=Color("703b3123")
	var line:=tip-base
	var normal:=line.normalized().orthogonal()
	canvas.draw_colored_polygon(PackedVector2Array([base-4*normal,base+3*normal,tip]),ink)
	for leaf in leaves:
		var start:Vector2=base+line*leaf[0]
		var reach:=Vector2(leaf[1],leaf[2])
		var width:=float(leaf[3])*reach.normalized().orthogonal()
		var shape:=PackedVector2Array()
		for i in 20:
			var f:=i*.1 if i<=10 else 2-i*.1
			var side:=1.0 if i<=10 else -.52
			shape.append(start+reach*f+width*side*sin(PI*f)*(1.25-.55*f))
		canvas.draw_colored_polygon(shape,ink)

static func draw_surface(canvas: CanvasItem, close_up := false, seated := true) -> void:
	if seated or close_up:
		# A single uninterrupted desktop runs all the way past the viewport.
		canvas.draw_rect(SURFACE,Color("c6865c"))
		if close_up:canvas.draw_set_transform(Vector2(-191,-106),0,Vector2.ONE*1.28)
		for y in [264,551]:
			canvas.draw_line(Vector2(0,y),Vector2(1440,y),Color("92502d68"),1.5)
			canvas.draw_line(Vector2(0,y+2),Vector2(1440,y+2),Color("ffc78472"),1.5)
		for edge in [[-60,143,385],[691,91,272],[1070,125,485],[918,171,221],[27,260,259],[1306,301,214],[-94,367,302],[378,321,159],[914,374,241],[560,527,201],[1118,462,370],[-52,556,464],[48,575,175],[913,581,231],[1103,678,475],[1051,700,198],[332,654,438],[-21,710,279]]:
			var points:=PackedVector2Array()
			for i in 17:
				var f:=i/16.0
				points.append(Vector2(edge[0]+f*edge[2],edge[1]+sin(f*5.0+edge[1])*4.5))
			canvas.draw_polyline(points,Color("97533445"),1.5,true)
		shade(canvas,[159,0,809,0,194,810,-5,810,-5,210],Color("ffdf8739"))
		shade(canvas,[886,0,1500,0,1500,80,945,810,271,810],Color("ffdf8739"))
		branch(canvas,Vector2(-24,80),Vector2(202,253),[[.04,18,128,21],[.18,101,13,18],[.28,7,124,26],[.56,108,28,19],[.62,0,90,19],[.79,81,11,21],[.94,55,61,14]])
		branch(canvas,Vector2(-10,277),Vector2(107,396),[[.17,84,9,19],[.24,21,107,23],[.61,81,6,14],[.73,10,71,20],[.99,56,52,15]])
		branch(canvas,Vector2(1340,-25),Vector2(1113,113),[[.17,-105,9,19],[.38,-10,98,21],[.56,-97,5,18],[.65,-21,86,19],[.92,-115,22,22]])
		branch(canvas,Vector2(1404,-19),Vector2(1306,116),[[.28,-93,56,20],[.51,23,85,20],[.86,-96,67,19],[.96,-3,80,23]])
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
		if not close_up:
			canvas.draw_rect(Rect2(0,0,1440,32),Color("965939"))
			canvas.draw_rect(Rect2(0,0,1440,20),Color("af6d46"))
			canvas.draw_rect(Rect2(0,18,1440,4),Color("e1a36d"))
			canvas.draw_rect(Rect2(0,32,1440,15),Color("b77647"))
		return
	var room:=preload("res://assets/authoring/post_office_20261120/post_office_base_no_clock.png")
	canvas.draw_rect(SURFACE,Color("7b4223"))
	if close_up:return
	canvas.draw_texture_rect_region(room,Rect2(0,0,1440,111),Rect2(3100,398,1380,148))
	canvas.draw_rect(Rect2(0,111,1440,30),Color("704022"))
	canvas.draw_rect(Rect2(0,141,1440,18),Color("68381e"))
	canvas.draw_texture_rect_region(room,Rect2(0,718,1440,92),Rect2(3450,1295,1430,145))
	canvas.draw_rect(Rect2(673,744,95,15),Color("4f2919"))
	canvas.draw_rect(Rect2(674,741,93,12),Color("d5a86b"))
