extends RefCounted
## Canvas cross-sections of the live cut, not a stroke around the bitmap.
## Heights are art/scale calibration, not measured food-science constants.
static func profile(definition:Dictionary)->Dictionary:
    var id:String=str(definition.get("id",""))
    var family:String=str(preload("res://modules/restaurant/domain/material_response.gd").profile(definition).get("family","soft_produce"))
    var result:={"depth":.15,"flesh":Color(str(definition.get("color","d5be8e"))).lightened(.10),"inner":Color("bd9e72"),"feature":"plain"}
    if id=="mushroom":result={"depth":.22,"flesh":Color("d9cba9"),"inner":Color("b8a082"),"feature":"fibres"}
    elif id=="carrot":result={"depth":.22,"flesh":Color("df772a"),"inner":Color("f3a749"),"feature":"core"}
    elif id in ["potato","lotus_root","ginger","garlic"]:result={"depth":.21,"flesh":Color("e4cf9b"),"inner":Color("f0dfb6"),"feature":"core"}
    elif id in ["cucumber","zucchini","bitter_melon"]:result={"depth":.22,"flesh":Color("cbd390"),"inner":Color("e4e4ab"),"feature":"seeds"}
    elif id=="tomato":result={"depth":.18,"flesh":Color("d95c36"),"inner":Color("efa153"),"feature":"pulp"}
    elif id in ["onion","leek"]:result={"depth":.20,"flesh":Color("ded7b4"),"inner":Color("bdc096"),"feature":"layers"}
    elif id.begins_with("bell_pepper") or id=="chili":result={"depth":.07,"flesh":Color(str(definition.get("color","d9ac52"))).lightened(.13),"inner":Color("d9c794"),"feature":"plain"}
    elif id in ["cabbage","lettuce"]:result={"depth":.18,"flesh":Color("b5c582"),"inner":Color("d0d8a7"),"feature":"layers"}
    elif id=="corn":result={"depth":.20,"flesh":Color("dcb954"),"inner":Color("edda96"),"feature":"core"}
    elif family in ["paper","cloth"]:result={"depth":.006 if family=="paper" else .025,"flesh":Color(str(definition.get("color","d9ccb0"))),"inner":Color("c4b795"),"feature":"plain"}
    elif family=="leaf":result={"depth":.025,"flesh":Color("879d53"),"inner":Color("a6ad68"),"feature":"plain"}
    elif family=="protein":result={"depth":.12,"flesh":Color("d9a497"),"inner":Color("edd0ae"),"feature":"fibres"}
    elif family in ["gel","fat"]:result={"depth":.18,"flesh":Color("e7dbb5"),"inner":Color("f1e7c8"),"feature":"plain"}
    result["roundness"] = .12 if family in ["gel","fat"] else (.25 if family=="protein" else .5)
    var variety := preload("res://modules/restaurant/domain/ingredient_behavior.gd").for_id(id)
    if not variety.is_empty():
        result.merge(variety,true)
        if id=="egg":result.inner=Color("f5b34a")
        elif id=="century_egg":result.inner=Color("394339")
        elif id=="carrot":result.inner=Color("f3a749")
        else:result.inner=variety.flesh.lightened(.28)
    result["sample_row"] = .32 if id=="tomato" else .5
    return result

static func sections(polygon:PackedVector2Array,offset:Vector2,scale:Vector2,definition:Dictionary,library:Script)->Array:
    var result:Array=[]
    var id:String=library.art_id(definition)
    for i in polygon.size():
        var a:Vector2=polygon[i]
        var b:Vector2=polygon[(i+1)%polygon.size()]
        var distance:=a.distance_to(b)
        if distance<2:continue
        var outward:Vector2=(b-a).orthogonal().normalized()
        if Geometry2D.is_point_in_polygon((a+b)*.5+outward*.4,polygon):outward=-outward
        var count:=clampi(ceili(distance/1.2),3,160)
        var first:=-1
        for j in range(count+1):
            var at:Vector2=a.lerp(b,(j+.5)/count)
            # Original alpha on BOTH sides identifies exposed flesh, not an outer rim.
            var inside:bool=j<count and minf(library.alpha_at(id,(at+outward*1.35-offset)/scale),library.alpha_at(id,(at-outward*1.35-offset)/scale))>.52
            if inside and first<0:first=j
            if not inside and first>=0:
                result.append({"a":a.lerp(b,float(first)/count),"b":a.lerp(b,float(j)/count),"normal":outward})
                first=-1
    return result

static func visible(sections:Array,rotation:float,source:Rect2,offset:Vector2,profile:Dictionary,appearance:Dictionary)->Array:
    var result:Array=[]
    var direction:=Vector2(.46,.89).rotated(-rotation)
    var height:float=minf(source.size.x,source.size.y)*float(profile.depth)*lerpf(1.0,.78,float(appearance.get("softened",0.0)))
    for face:Dictionary in sections:
        if face.normal.dot(direction)<=.08:continue
        var a:Vector2=face.a
        var b:Vector2=face.b
        var radius:Vector2=(source.size*.5).max(Vector2.ONE)
        var rho:float=clampf((((a+b)*.5-offset-source.get_center())/radius).length(),0.0,1.0)
        var depth:float=minf(height*(.50+.50*sqrt(maxf(0.0,1.0-rho*rho))),a.distance_to(b)*.50)
        var down:Vector2=direction*depth
        if absf((b-a).cross(down))<1.0:continue
        var outline:=PackedVector2Array([a,b])
        # The cross-section returns to the original silhouette at both ends.
        # A rectangular extrusion leaves a spur at the end of a rounded fruit.
        for j in range(11,0,-1):
            var u:float=float(j)/12.0
            outline.append(a.lerp(b,u)+down*pow(maxf(0.0,sin(PI*u)),float(profile.get("roundness",.5))))
        result.append({"a":a,"b":b,"down":down,"depth":depth,"polygon":outline})
    return result

static func point(face:Dictionary,u:float,v:float)->Vector2:
    return face.a.lerp(face.b,u)+face.down*v

static func oval(face:Dictionary,centre:Vector2,radius:Vector2)->PackedVector2Array:
    var points:=PackedVector2Array()
    for i in 16:
        var uv:Vector2=centre+Vector2(cos(TAU*i/16),sin(TAU*i/16))*radius
        points.append(point(face,uv.x,uv.y))
    return points
