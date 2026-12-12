extends RefCounted
## The same local coordinates feed the painted rails, drag constraints and saves.
## Keep the image source in pixel space. The slot is on the left door of the
## actual post office (x 266..531, y 817), not a target guessed from the scene.

const SIZE := Vector2(620,278)
const WIDE := Rect2(0,612,1120,500)
const SLOT := Vector2(398.5,817)
const INSET := Rect2(38.5,689.7678571,500,223.2142857)
const TRACK := 0.57
const START := 0.15
const STOP := 1.72
const EDGE := 0.947
const LENS := 265.0*SIZE.x/WIDE.size.x

static func tile(state:Dictionary, id:int)->Rect2:
    var index := int(state.get("slots",[0,1,2,3])[id])
    var side := index % 2
    var x := 46.0 + side * 688
    if id in [0,1] and state.get("seated",false):
        x = 80.0 + side * SIZE.x
    return Rect2(Vector2(x,15 + 302 * (index >> 1)),SIZE)

static func aperture(rect:Rect2, zoom:float=0.0)->Vector2:
    var region := Rect2(WIDE.position.lerp(INSET.position,zoom), WIDE.size.lerp(INSET.size,zoom))
    return rect.position + (SLOT-region.position)/region.size*rect.size

static func align(frame:Rect2,window:Rect2)->bool:
    var aim := aperture(window)
    return (absf(frame.position.x - (aim.x-LENS/2))<=18.0
        and absf(frame.end.x - (aim.x+LENS/2))<=18.0
        and absf(frame.get_center().y - aim.y)<=18.0)

static func connected(post:Rect2,window:Rect2,zoom:bool)->bool:
    var delta := window.position.x-post.end.x
    var rail := aperture(window,1.0 if zoom else 0.0).y
    return (zoom and absf(delta)<=post.size.x*0.03
        and absf(post.position.y + post.size.y*TRACK - rail)<=post.size.y*0.035)

static func can_cross(state:Dictionary)->bool:
    return connected(tile(state,0),tile(state,1),state.get("detail",false))

static func travel(state:Dictionary, desired:float)->float:
    if not can_cross(state):
        return clampf(desired,START,EDGE)
    # The paper tab engages when its nose reaches the lip of the slot.
    return STOP if desired>=STOP-0.045 else clampf(desired,START,STOP)

static func carrier(distance:float)->int:
    return 1 if distance>=1.0 else 0

static func at_slot(state:Dictionary)->bool:
    return can_cross(state) and float(state.get("slide",START))>=STOP

static func can_file(state:Dictionary)->bool:
    return at_slot(state) and state.get("back",false)

static func ready(state:Dictionary)->bool:
    return can_file(state) and state.get("filed",false)
