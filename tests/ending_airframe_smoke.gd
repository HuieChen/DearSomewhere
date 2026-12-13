extends SceneTree
## Sample the production pose at 60 Hz including the two crease boundaries.
## Pixel checks and real-clock hitch tests run separately from this test.
const Flight=preload("res://scripts/campaign/ending_flight.gd")
var errors:=0
var count:=0

func expect(value:bool,note:String)->void:
    count+=1
    if not value:
        errors+=1
        if errors<=6:push_error(note)

func _initialize()->void:
    var page:=Flight.new()
    page.bounds=Rect2(376,200,576,450)
    page.width=page.bounds.size.x
    page.depth=page.bounds.size.y*.5
    var nose:=Vector2.ZERO
    var spine:=Vector2(page.width,page.width*page.KEEL)
    var rear:=Vector2(page.width,page.depth)
    var turned:={-1.0:0.0,1.0:0.0}
    var old:=Vector2.ZERO
    var fast:=0.0
    var crossed:={}
    var low:=1.0
    var high:=-1.0
    var narrowest:=INF
    var sweep:=0.0
    var previous:={}
    var last_heading:=0.0
    var last_scale:=INF
    for i in range(37,450):
        page.pose(i/60.0)
        var xf:=page.projection()
        var here:=xf*page._project(nose,1.0)
        expect(here.is_equal_approx(xf*page._project(nose,-1.0)),"nose separated")
        var tail:=xf*page._project(Vector2(page.width,0),1,false)
        var axis:=tail-here
        var spread:=0.0
        for side:float in [-1.0,1.0]:
            expect(page._project(spine,side).distance_to(page._project(spine,side,false))<.002,"detached wing root")
            var a:=page._project(nose,side)
            var b:=page._project(spine,side)
            var c:=page._project(rear,side)
            var corner:=xf*c
            spread=maxf(spread,absf(axis.cross(corner-here))/axis.length_squared())
            if i>=180 and i<=260:
                if previous.has(side):sweep=maxf(sweep,corner.distance_to(previous[side]))
                previous[side]=corner
            var back:=page.face_turn(side,a,b,c,rear.y-spine.y)
            expect(back>=float(turned[side]),"ink reappeared on outside")
            if i==205:expect(back==(1.0 if side>0 else 0.0),"two wings turned together")
            if i==220:expect(back==1.0,"ink still visible after crease closed")
            turned[side]=back
        if i>=180 and i<=249:
            narrowest=minf(spread,narrowest)
            expect(spread>.25,"both leaves collapsed at frame %d"%i)
            if i==209:
                expect(turned[-1.0]==0 and turned[1.0]==1,"near leaf covers the written side first")
        if i>=242:
            expect(xf.get_scale().x<=last_scale+.0001 and is_equal_approx(xf.get_scale().x,xf.get_scale().y),"launch scale")
            expect(absf(page.heading-last_heading)<.055,"launch turn jerk")
            last_scale=xf.get_scale().x
        last_heading=page.heading
        if i==37:expect(here.distance_to(page.bounds.get_center()+Vector2(288,0))<.01,"pickup moved ink")
        for key:int in [-1,0,1]:
            if crossed.has(key):continue
            var point:=here if key==0 else xf*page._project(rear,key)
            if point.y<=0:
                crossed[key]=true
                expect(point.x>565 and point.x<1220,"airframe flew into the window frame")
        if i>=242:
            low=minf(low,page.bank)
            high=maxf(high,page.bank)
        if i>37:fast=maxf(fast,old.distance_to(here))
        old=here
    expect(sweep<26,"wing sweeps too quickly")
    expect(fast<20,"nose jumped between frames")
    expect(low<-.15 and high>.85,"glide never changes bank")
    expect(old.y<0 and crossed.size()==3,"nose or wing still in shot after departure")
    var replay:=Flight.new()
    last_scale=INF
    var minimum:=INF
    var maximum:=0.0
    for i in 121:
        replay.recede(i/120.0)
        var xf:=replay.projection()
        var s:=xf.get_scale()
        expect(is_equal_approx(s.x,s.y) and s.x<=last_scale+.0001,"uniform recession")
        if i>0:expect(absf(replay.heading-last_heading)<.04,"coast turn jerk")
        last_scale=s.x
        last_heading=replay.heading
        var tip:=replay._project(nose,1)
        var tail:=replay._project(Vector2(replay.width,0),1,false)
        var far:=replay._project(Vector2(replay.width,replay.depth),-1)
        var near:=replay._project(Vector2(replay.width,replay.depth),1)
        var plane_width:=absf((tail-tip).cross(near-far))/(tail-tip).length_squared()
        minimum=minf(minimum,plane_width)
        maximum=maxf(maximum,plane_width)
        expect(plane_width>.38 and plane_width<1.0,"sea pass aspect")
        expect(replay.sheet==null and xf.is_finite(),"replay requires private text or invalid projection")
        if i==0:expect((xf*replay._project(nose,1)).x<0,"visible pop at distant entrance")
        if i==120:expect((xf*replay._project(Vector2(replay.width,0),1,false)).x>1600,"tail remains after last pass")
    page.free()
    replay.free()
    print("PROJECTION min fold span ",narrowest," max corner step ",sweep," coast ratio ",minimum," - ",maximum)
    print("AIRFRAME ",count," checks ",errors," errors, max nose step ",fast)
    quit(0 if errors==0 else 1)
