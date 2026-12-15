extends SceneTree
## Render-geometry regression. Run after the same package mount as the cutting fixture.
var checks:=0
var failures:Array[String]=[]
var volume

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures.append(label)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	volume=load("res://modules/restaurant/domain/cut_volume.gd")
	var solids:Dictionary=load("res://modules/restaurant/domain/ingredient_behavior.gd").SOLIDS
	var hull:=PackedVector2Array([Vector2(-30,-18),Vector2(30,-18),Vector2(30,18),Vector2(-30,18)])
	var original:=hull.duplicate()
	var source:=Rect2(-30,-18,60,36)
	var fresh:Array[String]=[]
	var soft:Array[String]=[]
	for id:String in solids:
		var profile:Dictionary=volume.profile({"id":id})
		var faces:Array=[{"a":hull[2],"b":hull[3],"normal":Vector2.DOWN,"edge":2}]
		var raw:PackedVector2Array=volume.cut_skin(hull,faces,Vector2.ZERO,Vector2.ZERO,profile,0.)
		if raw.size()>4:fresh.append(id)
		check(not Geometry2D.triangulate_polygon(raw).is_empty(),id+" triangulated")
		for level:float in [0.,.48,1.]:
			var skin:PackedVector2Array=volume.cut_skin(hull,faces,Vector2.ZERO,Vector2.ZERO,profile,level)
			if level==1. and skin!=hull:soft.append(id)
			check(skin==volume.cut_skin(hull,faces,Vector2.ZERO,Vector2.ZERO,profile,level),id+" stable contour")
			check(skin[0]==hull[0] and skin[1]==hull[1] and skin[2]==hull[2] and skin[-1]==hull[-1],id+" outer silhouette")
			if skin!=hull:
				var rim:PackedVector2Array=faces[0].rim
				check(rim==skin.slice(2),id+" continuous top and side")
				var low:=18.
				for pt in rim:low=minf(low,pt.y)
				check(low<18. and low>15.4,id+" bounded yielding")
			var first:Array=volume.visible(faces,0.,source,Vector2.ZERO,profile,{})
			var again:Array=volume.visible(faces,0.,source,Vector2.ZERO,profile,{})
			check(first.size()==1 and again.size()==1 and first[0].polygon==again[0].polygon,id+" no accumulated vertices")
			if first.is_empty():continue
			var wall:Dictionary=first[0]
			check(wall.polygon[wall.rim_end]==hull[-1] and wall.polygon.size()==wall.rim_end+12,id+" end points")
			check(not Geometry2D.triangulate_polygon(wall.polygon).is_empty(),id+" front wall")
		var reset:PackedVector2Array=volume.cut_skin(hull,faces,Vector2.ZERO,Vector2.ZERO,profile,0.)
		check(reset==raw and (faces[0].has("rim")==fresh.has(id)),id+" raw copy")
		check(hull==original and volume.cut_skin(hull,[],Vector2.ZERO,Vector2.ZERO,profile,1.)==hull,id+" untouched collision and whole food")
		var shaving:Array=[{"a":Vector2(1,18),"b":Vector2(-1,18),"normal":Vector2.DOWN,"edge":2}]
		check(volume.cut_skin(hull,shaving,Vector2.ZERO,Vector2.ZERO,profile,1.)==hull,id+" shaving")
	for id in ["tofu","mushroom","tomato","fish","banana","mango","bread","cheese","chicken","peach"]:
		check(fresh.has(id),id+" soft even before heat")
	for id in ["carrot","onion","broccoli","garlic","cucumber","apple","lotus_root"]:
		check(not fresh.has(id) and soft.has(id),id+" firm until softened")
	check(soft.size()==solids.size()-1 and not soft.has("egg"),"exclude shell gesture")
	print("SOFT_EDGE ",checks," checks solids=",solids.size()," raw=",fresh.size()," soft=",soft.size()," failures=",failures)
	quit(0 if failures.is_empty() else 1)
