extends RefCounted
## Impressions on the current envelope and the map use the same printing block.
static func _stroke(strip:Control,points:Array,c:Color)->void:
    strip.draw_polyline(PackedVector2Array(points),c,3.5,true)

static func _disc(strip:Control,x:float,y:float,r:float,c:Color)->void:
    strip.draw_circle(Vector2(x,y),r,c,true,-1,true)

static func print_mark(strip:Control,center:Vector2,symbol:String,c:Color,ratio:=1.0,angle:=0.0)->void:
    strip.draw_set_transform(center,angle,Vector2.ONE*ratio)
    strip.draw_arc(Vector2.ZERO,27,0,TAU,52,c,2.0,true)
    match symbol:
        "paw":
            _disc(strip,0,6,9,c)
            for x in [-12,-4,4,12]:_disc(strip,x,-12 if abs(x)==4 else -6,3.6,c)
            for x in [-6,6]:_disc(strip,x,9,5,c)
        "pen":
            _stroke(strip,[Vector2(-13,14),Vector2(-10,4),Vector2(8,-14),Vector2(14,-8),Vector2(-4,10),Vector2(-13,14)],c)
            _stroke(strip,[Vector2(3,-9),Vector2(9,-3)],c)
            _stroke(strip,[Vector2(-1,14),Vector2(14,14)],c)
        "note":
            for p in [Vector2(-9,11),Vector2(9,6)]:
                _disc(strip,p.x-3,p.y,5,c)
            _stroke(strip,[Vector2(-8,11),Vector2(-8,-10),Vector2(10,-15),Vector2(10,6)],c)
            _stroke(strip,[Vector2(-8,-5),Vector2(10,-10)],c)
        "clock":
            strip.draw_arc(Vector2.ZERO,16,0,TAU,44,c,3,true)
            _stroke(strip,[Vector2(0,-10),Vector2.ZERO,Vector2(8,5)],c)
        "bread":
            _stroke(strip,[Vector2(-12,-1),Vector2(-12,13),Vector2(12,13),Vector2(12,-1)],c)
            strip.draw_arc(Vector2(0,1),15,PI,TAU,30,c,3,true)
            for x in [-5,3]:_stroke(strip,[Vector2(x,-9),Vector2(x+3,-4)],c)
        "cup":
            strip.draw_arc(Vector2(10,2),6,-PI*.5,PI*.5,16,c,3,true)
            _stroke(strip,[Vector2(-13,-4),Vector2(9,-4),Vector2(6,10),Vector2(-10,10),Vector2(-13,-4)],c)
            _stroke(strip,[Vector2(-14,15),Vector2(12,15)],c)
            for x in [-6,2]:_stroke(strip,[Vector2(x,-9),Vector2(x+2,-15)],c)
        "cloud":
            _disc(strip,-10,3,8,c)
            _disc(strip,0,-2,12,c)
            _disc(strip,11,4,7,c)
            strip.draw_rect(Rect2(-10,2,22,9),c)
        "meal":
            strip.draw_arc(Vector2(0,2),15,0,PI,30,c,4,true)
            _stroke(strip,[Vector2(-17,1),Vector2(17,1)],c)
            for x in [0,7]:_stroke(strip,[Vector2(x,-3),Vector2(x+8,-16)],c)
        "crowd":
            for x in [-11,11,0]:
                var y:=0 if x==0 else 5
                _disc(strip,x,y-10,4.5,c)
                strip.draw_arc(Vector2(x,y+9),7,PI,TAU,16,c,4,true)
        "cards":
            strip.draw_rect(Rect2(-13,-15,18,25),c,false,3,true)
            strip.draw_rect(Rect2(-5,-9,18,25),Color("f7eac9"))
            strip.draw_rect(Rect2(-5,-9,18,25),c,false,3,true)
            _disc(strip,4,4,3,c)
    strip.draw_set_transform(Vector2.ZERO)
