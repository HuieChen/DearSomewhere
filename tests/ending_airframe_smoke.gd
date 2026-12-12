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
    for i in range(37,450):
        page.pose(i/60.0)
        var xf:=page.projection()
        var here:=xf*page._project(nose,1.0)
        expect(here.is_equal_approx(xf*page._project(nose,-1.0)),"nose separated")
        for side:float in [-1.0,1.0]:
            expect(page._project(spine,side).distance_to(page._project(spine,side,false))<.002,"detached wing root")
            var a:=page._project(nose,side)
            var b:=page._project(spine,side)
            var c:=page._project(rear,side)
            var back:=page.face_turn(side,a,b,c,rear.y-spine.y)
            expect(back>=float(turned[side]),"ink reappeared on outside")
            if i==205:expect(back==(1.0 if side>0 else 0.0),"two wings turned together")
            if i==220:expect(back==1.0,"ink still visible after crease closed")
            turned[side]=back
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
    expect(fast<20,"nose jumped between frames")
    expect(low<-.15 and high>.85,"glide never changes bank")
    expect(old.y<0 and crossed.size()==3,"nose or wing still in shot after departure")
    var replay:=Flight.new()
    for i in 121:
        replay.recede(i/120.0)
        var xf:=replay.projection()
        expect(replay.sheet==null and xf.is_finite(),"replay requires private text or invalid projection")
        if i==0:expect((xf*replay._project(nose,1)).x<0,"visible pop at distant entrance")
        if i==120:expect((xf*replay._project(Vector2(replay.width,0),1,false)).x>1600,"tail remains after last pass")
    page.free()
    replay.free()
    print("AIRFRAME ",count," checks ",errors," errors, max nose step ",fast)
    quit(0 if errors==0 else 1)
