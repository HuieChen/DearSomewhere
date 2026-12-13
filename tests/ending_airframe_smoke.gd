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
    expect(preload("res://tests/ending_image_delay.gd").check_timing(),"wait for both the planned picture and its prop before starting the dissolve")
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
    expect(crossed.is_empty(),"paper leaves the shot during takeoff")
    var replay:=Flight.new()
    var minimum:=INF
    var maximum:=0.0
    var join:=page.projection()
    page.depart(false,219.0,195.4)
    expect(join.is_equal_approx(page.projection()),"jump from takeoff to the first room")
    for english in [false,true]:
        var duration:=228.5 if english else 219.0
        replay.depart(true,duration,205.4 if english else 195.4)
        var last_tip:=Vector2.ZERO
        for i in range(int(60*(duration+36.0))):
            if i>0:replay.advance(1.0/60)
            replay.promenade=maxf(i/60.0-duration-6.88,0.0)
            var xf:=replay.projection()
            var tip:=xf*replay._project(nose,1)
            var tail:=xf*replay._project(Vector2(replay.width,0),1,false)
            var far:=xf*replay._project(Vector2(replay.width,replay.depth),-1)
            var near:=xf*replay._project(Vector2(replay.width,replay.depth),1)
            var plane_width:=absf((tail-tip).cross(near-far))/(tail-tip).length_squared()
            minimum=minf(minimum,plane_width)
            maximum=maxf(maximum,plane_width)
            expect(plane_width>.35 and plane_width<1.05,"wing aspect at "+str(i))
            expect(replay.sheet==null and xf.is_finite(),"replay requires private text or invalid projection")
            expect(absf(xf.x.length()-xf.y.length())<.0001,"nonuniform projection")
            if i>0:expect(last_tip.distance_to(tip)<5.0,"abrupt change in the nose position")
            last_tip=tip
            for pt:Vector2 in [tip,tail,near,far]:
                expect(Rect2(0,0,1600,680).has_point(pt),"flight intrudes into subtitles or leaves screen")
                if i/60.0>=duration:expect(pt.y<355.0 and pt.y>106.0 and pt.x>700.0,"flight through title or names")
    page.free()
    replay.free()
    print("PROJECTION min fold span ",narrowest," max corner step ",sweep," coast ratio ",minimum," - ",maximum)
    print("AIRFRAME ",count," checks ",errors," errors, max nose step ",fast)
    quit(0 if errors==0 else 1)
