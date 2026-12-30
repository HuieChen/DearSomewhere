extends Control
## The letter, the bent paper and the flight to the last light share one
## set of hinges. Positions are in sheet units measured back from the nose.
const ART := preload("res://assets/authoring/ending_20261212/paper_plane.png")
const BACK := preload("res://assets/authoring/campaign_mail_20261204/cutouts/thanks_sheet.png")
const PAPER_UV := Rect2(224.0/1080,60.0/1080,628.0/1080,797.0/1080)
const DART := .41421356237 # tan(22.5 degrees)
const KEEL := .104
const NOSE := Vector2(1230,310)
const TABLE := Color(.19,.079,.025)
const INK := Color(.32,.235,.18)
var sheet:Texture2D
var bounds:Rect2
var seconds:=0.0
var last_pass:=false
var width:=0.0
var depth:=0.0
var bank:=0.0
var yaw:=0.0
var heading:=0.0
var spine:=0.0
var unfold:=0.0
var lift:=0.0
var release:=0.0
var cast:=0.0

static func on_table(stock:Control,rect:Rect2)->void:
    # This is under the original paper. No filter or extra grain over the ink.
    stock.draw.connect(func():
        for i in range(6,0,-1):
            stock.draw_rect(Rect2(rect.position+Vector2(1,4),rect.size).grow(i*.85-1),Color(TABLE,.046))
        stock.draw_rect(Rect2(rect.position+Vector2(2,rect.size.y-.5),Vector2(rect.size.x-4,1.6)),Color("b59570")))

func _ready()->void:
    mouse_filter=MOUSE_FILTER_IGNORE
    texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func take_paper(paper:Control)->void:
    # A single in-memory crop of the player's own visible page. Retire the
    # private texture once the centre closes, before either flight.
    bounds=paper.area.get_global_transform()*paper.stock_rect
    if DisplayServer.get_name()!="headless":
        var viewport:=get_viewport()
        var image:=viewport.get_texture().get_image()
        if image and not image.is_empty():
            var rect:=Rect2i(viewport.get_final_transform()*bounds)
            rect=rect.intersection(Rect2i(Vector2i.ZERO,image.get_size()))
            if rect.has_area():
                var page:=image.get_region(rect)
                sheet=ImageTexture.create_from_image(page)
    width=bounds.size.x
    depth=bounds.size.y*.5

func pose(t:float)->void:
    seconds=t
    if t>=3.66:sheet=null
    queue_redraw()

# Keep the folded page alive between the desk, the reel and the walk.
# The reel advances one clock. Neither a cut nor a slow-reading toggle
# restarts the bank, the heading or the camera's trailing motion.
const CLEAR_DESK := 6.86
var air_seconds:=0.0
var crease_ink:=1.0
var promenade:=0.0
var journal_pass:=Vector2(121.0,136.0)
var portrait_passes:Array[Vector2]=[]
var profile_passes:Array[Vector2]=[]
var shoulder_pass:=Vector2(INF,INF)
var sea_at:=10000.0
var title_at:=10024.0

func depart(replay:bool,duration:float,sea:float)->void:
    if replay:
        width=576.0
        depth=225.0
        seconds=CLEAR_DESK+.64
        sheet=null
    air_seconds=maxf(0.0,seconds-CLEAR_DESK)
    title_at=air_seconds+duration
    sea_at=air_seconds+sea
    last_pass=true
    show()
    queue_redraw()

func advance(dt:float)->void:
    if dt<=0.0:return
    air_seconds+=dt
    queue_redraw()

var banks:=PackedVector3Array()
var passage:=Vector2.ZERO
var sky_glow:=0.0

func frame_memories(plan:Array)->void:
    # Cue clearance from the actual cut list: the English narration lasts
    # longer. Begin turning before the incoming portrait is visible.
    var start:=air_seconds
    banks.clear()
    # x, y and the film clock. Time follows the spoken text, not the
    # absolute length of either translation. The camera overtakes the
    # glider on the broad views, keeping its forward motion in world space.
    for cue:Vector3 in [Vector3(1057,228,0),Vector3(383,283,6),Vector3(1130,202,9),
            Vector3(370,278,13),Vector3(878,223,16),Vector3(1265,324,18),
            Vector3(390,306,21),Vector3(935,195,23),Vector3(384,254,25),
            Vector3(1010,379,26),Vector3(395,266,28)]:
        banks.append(Vector3(cue.x,cue.y,start+float(plan[int(cue.z)][0])))
    banks.append(Vector3(1080,211,passage.y if passage.y>sea_at else sea_at+8.0))
    banks.append(Vector3(410,236,title_at-7.5))
    banks.append(Vector3(1020,225,title_at))
    journal_pass=Vector2(start+plan[17][0],start+plan[19][0]+1.4)
    portrait_passes.clear()
    profile_passes.clear()
    for pair:Vector2i in [Vector2i(1,4),Vector2i(5,6),Vector2i(9,12)]:
        var linger:=3.7 if pair.x==5 else 1.4
        portrait_passes.append(Vector2(start+plan[pair.x][0],start+plan[pair.y][0]+linger))
    for pair:Vector2i in [Vector2i(2,4),Vector2i(9,10)]:
        profile_passes.append(Vector2(start+plan[pair.x][0],start+plan[pair.y][0]+1.4))
    shoulder_pass=Vector2(start+plan[26][0],start+plan[27][0]+1.4)

# The camera trails a glider that first dives for speed and then climbs.
# Keep the two axes a quarter turn apart, including over portraits.
static func _phase(t:float)->float:
    return .71*t+.55*sin(.303*t)+.33*sin(.174*t)

static func breeze(t:float)->Vector2:
    var p:=_phase(t)
    return Vector2((107.0+18.0*sin(.247*t))*sin(p)+31.0*sin(.159*t),
        -(69.0+10.0*sin(.223*t))*cos(p)+19.0*sin(.283*t))

func _track(t:float)->Vector2:
    if banks.is_empty():return Vector2(1057,228)
    var a:=banks[0]
    for i in range(1,banks.size()):
        var b:=banks[i]
        if t<=b.z:
            var u:=smoothstep(a.z,b.z,t)
            return Vector2(a.x,a.y).lerp(Vector2(b.x,b.y),u)
        a=b
    return Vector2(a.x,a.y)

func _coast(t:float)->Transform2D:
    var u:=smoothstep(.0,2.55,t)
    var arc:=breeze(t)
    var long_toss:=smoothstep(sea_at,sea_at+8.7,t)*(1.0-smoothstep(title_at-10.0,title_at-1.0,t))
    var letters:=smoothstep(title_at-5.6,title_at+1.0,t)
    var landing:=smoothstep(16.0,27.6,promenade)
    var w:=sin(.342*t+.42*sin(.654*t))
    var travel:=_track(t)
    var drift:=travel+arc
    var crossing:=(_track(t+.24).x-_track(t-.24).x)/.48
    var through:=0.0
    if passage.y>passage.x:
        through=smoothstep(passage.x,passage.x+2.65,t)*(1.0-smoothstep(passage.y-2.6,passage.y,t))
    sky_glow=through
    # The journal and the two close-up profiles fill most of the frame.
    # Let the page pass the right edge of the print, lifting early and
    # taking the following street to come gently back alongside.
    var inset:=smoothstep(journal_pass.x-8.0,journal_pass.x,t)*(1.0-smoothstep(journal_pass.y,journal_pass.y+8.1,t))
    drift.x=lerpf(drift.x,1413.0+.57*arc.x,inset)
    drift.y=lerpf(drift.y,407.0+.94*arc.y,inset)
    for band:Vector2 in portrait_passes:
        var clear:=smoothstep(band.x-3.9,band.x,t)*(1.0-smoothstep(band.y,band.y+7.2,t))
        drift.y=lerpf(drift.y,147.0+.64*arc.y,clear)
    for band:Vector2 in profile_passes:
        var pass_by:=smoothstep(band.x-4.0,band.x,t)*(1.0-smoothstep(band.y,band.y+7.5,t))
        drift.x=lerpf(drift.x,1334.0+.82*arc.x,pass_by)
    # Both faces reach the top edge in Maya's close-up. Glide below them.
    if t>shoulder_pass.x-7.3:
        var dip:=smoothstep(shoulder_pass.x-7.3,shoulder_pass.x,t)*(1.0-smoothstep(shoulder_pass.y,shoulder_pass.y+6.8,t))
        drift=drift.lerp(Vector2(1288.0+.89*arc.x,503.0+.85*arc.y),dip)
    drift+=Vector2(38.0,62.0)*long_toss
    drift=drift.lerp(Vector2(825.0+.46*arc.x,347.0+.51*arc.y),through*.47)
    drift=drift.lerp(Vector2(1070.0+arc.x,224.0+arc.y*.62),letters)
    # Credits occupy the left column until 20.65. Pass above their top
    # matte twice, then glide out along the receding rooftops.
    var lap:=smoothstep(.0,7.0,promenade)-smoothstep(7.0,15.5,promenade)
    var last_arc:=smoothstep(15.5,20.0,promenade)-smoothstep(20.0,27.9,promenade)
    drift.x+=281.0*lap-180.0*last_arc+370.0*smoothstep(20.0,29.0,promenade)-.94*arc.x*landing
    drift.y-=26.0*landing
    # The nose carries through the turn. The framing catches up gradually.
    var headstart:=1.0-exp(-2.0*t)
    var at:=(Vector2(1118,128)+Vector2(109,33)*headstart).lerp(drift,u)
    var turn:=_phase(t)
    heading=lerpf(.297,.013+.217*sin(turn+.18)+.045*cos(.283*t)-.1*landing,u)
    bank=lerpf(.28,.12+.46*cos(turn-.36)+.196*sin(.347*t),u)
    yaw=lerpf(.15,.36+.13*w+.10*sin(.611*t)+.17*landing,u)
    bank+=clampf(crossing*.0013,-.24,.24)*u+.18*through
    yaw+=.22*through
    spine=PI*.5
    unfold=1.422
    cast=0.0
    # One projected mesh throughout. The near bank over the water opens
    # towards the viewer. Only the last light lets the plane dwindle away.
    var recede:=smoothstep(.0,3.7,t)
    var length:=lerpf(width*.235,122.0+18.0*sin(.414*t)+12.0*w,recede)
    length+=62.0*long_toss-16.0*inset
    length*=1.0-.41*through
    length=lerpf(length,99.0+11.0*w,letters)
    length=lerpf(length,51.0,landing)
    length*=1.0+.07*recede
    crease_ink=0.0
    return Transform2D(heading,Vector2.ONE*length/width,0.0,at)

func _view(v:Vector3)->Vector2:
    v.x+=width*.5
    v=v.rotated(Vector3.RIGHT,bank).rotated(Vector3.UP,yaw)
    # A common camera for both sides of every crease. At pickup z is zero,
    # so all four corners still land exactly on the actual writing sheet.
    var focal:=width*(4.8+3.2*(1.0 if last_pass else release))
    return Vector2(v.x,v.y)*(focal/(focal-v.z))

func _wing_angle(side:float)->float:
    if side>0 or last_pass:return unfold
    return 1.422*smoothstep(3.68,4.32,seconds)

func _project(p:Vector2,side:float,wing:=true)->Vector2:
    var v:=Vector3(-p.x,side*p.y,0)
    if wing and unfold>0:
        v=v.rotated(Vector3(-1,side*KEEL,0).normalized(),side*_wing_angle(side))
    return _view(v.rotated(Vector3.RIGHT,side*spine))

func _flap(p:Vector2,side:float,slope:float,turn:float)->Vector2:
    var v:=Vector3(-p.x,side*p.y,0)
    var axis:=Vector3(-1,side*slope,0).normalized()
    return _view(v.rotated(axis,-side*PI*turn))

func _edge(a:Vector2,b:Vector2,amount:float,weight:=1.1)->void:
    if amount*crease_ink>.001:draw_line(a,b,Color(INK,amount*crease_ink),weight,true)

func _face(points:PackedVector2Array,uv:PackedVector2Array,tex:Texture2D,dye:Color)->void:
    if dye.a<=.001:return
    var twice_area:=0.0
    for i in range(1,points.size()-1):
        twice_area+=(points[i]-points[0]).cross(points[i+1]-points[0])
    if absf(twice_area)<.08:return
    draw_colored_polygon(points,dye,uv,tex)

func _paper(points:PackedVector2Array,pattern:PackedVector2Array,side:float,reverse:bool,shade:float)->void:
    var uv:=PackedVector2Array()
    var back:=reverse or sheet==null
    for p in pattern:
        var xy:=Vector2(1.0-p.x/width,.5+side*.5*p.y/depth)
        if back:xy=PAPER_UV.position+PAPER_UV.size*Vector2(1.0-xy.y,xy.x)
        uv.append(xy)
    var dye:=Color("f8ecdb") if back else Color.WHITE
    _face(points,uv,BACK if back else sheet,dye*Color(shade,shade,shade,1))

func _painted(points:PackedVector2Array,pixels:PackedVector2Array,light:float,alpha:=1.0)->void:
    var uv:=PackedVector2Array()
    for p in pixels:uv.append(p/ART.get_size())
    var tint:=Color(light,light,light,alpha)
    if last_pass and sky_glow>0:
        # Cool reflected light on the underside, a warm leading wing.
        var shadow:=sky_glow*(1.0-smoothstep(.72,1.02,light))
        tint*=Color.WHITE.lerp(Color(.83,.91,1.16),shadow)
    _face(points,uv,ART,tint)

func _partition(side:float)->void:
    # The first corner folds onto the centre line. The second hinge bisects
    # the remaining angle. The trailing panel never loses its printed side.
    var o:=Vector2.ZERO
    var tail:=Vector2(width,0)
    var corner:=Vector2(width,depth)
    var ridge:=Vector2(minf(width,depth/DART),depth)
    var join:=Vector2(depth,depth)
    var b:=_project(o,side)
    var e:=_project(tail,side)
    var c:=_project(corner,side)
    var r:=_project(ridge,side)
    var first:=smoothstep(1.39,2.12,seconds-(.065 if side>0 else 0.0))
    var second:=smoothstep(2.16,2.93,seconds-(.05 if side>0 else 0.0))
    var light:=1.0-(.06 if side<0 else .025)*sin(lift*PI)
    _paper([b,e,c,r],[o,tail,corner,ridge],side,false,light)
    var j:=_flap(join,side,DART,second)
    var underside:=side*(r-b).cross(j-b)>0.0
    if not underside:
        _paper([b,r,j],[o,ridge,join],side,false,light-.11*sin(second*PI))
    if second<=0:
        var point:=Vector2(0,depth)
        var p:=_flap(point,side,1,first)
        _paper([b,j,p],[o,join,point],side,side*(j-b).cross(p-b)>0.0,light-.15*sin(first*PI))
        _edge(b,j,.30*first)
        _edge(j,p,.34*first)
    else:
        # The first flap crosses the new hinge. Its tip stays put while
        # its outside triangle rotates with the moving edge.
        var split:=Vector2(depth,depth*DART)
        var s:=_project(split,side)
        var stay:=_project(Vector2(depth,0),side)
        _paper([b,s,stay],[o,split,Vector2(depth,0)],side,true,light)
        if not underside:
            _paper([b,j,s],[o,join,split],side,true,light-.11*sin(second*PI))
            _edge(s,j,.31)
        else:
            _paper([b,r,j],[o,ridge,join],side,true,light-.11*sin(second*PI))
            _edge(j,r,.31)
        _edge(b,r,.28*second)
    if side>0:_edge(b,e,.09*second,.85)

func _meeting_point()->Vector2:
    # Intersection of the second folded edge with the wing-root crease.
    var foot:=Vector2(depth*sqrt(2.0),0)
    var ridge:=Vector2(minf(width,depth/DART),depth)
    return foot.lerp(ridge,KEEL*foot.x/(ridge.y-KEEL*(ridge.x-foot.x)))

func _body(side:float)->void:
    var tip:=_project(Vector2.ZERO,side)
    var keel:=_project(Vector2(width,0),side,false)
    var root:=_project(Vector2(width,KEEL*width),side,false)
    var folded:=smoothstep(.0,1.30,spine)
    var colour:=1.0-.21*folded
    var hidden:=face_turn(side,tip,keel,root,width*KEEL)
    var stock:=PackedVector2Array([Vector2.ZERO,Vector2(width,0),Vector2(width,KEEL*width)])
    var body:=PackedVector2Array([tip,keel,root])
    if hidden<1:
        _paper(body,stock,side,false,colour)
        var joint:=_meeting_point()
        var foot:=Vector2(depth*sqrt(2.0),0)
        _paper([tip,_project(foot,side,false),_project(joint,side,false)],[Vector2.ZERO,foot,joint],side,true,colour)
    if hidden>0:
        _painted(body,[Vector2(1190,357),Vector2(180,461),Vector2(186,484)],colour,hidden)
    _edge(keel,root,.61*folded)
    if side>0:_edge(keel,keel.lerp(tip,.94),.09+.24*folded)

func face_turn(side:float,a:Vector2,b:Vector2,c:Vector2,span:float)->float:
    # The lower leaf turns over the writing, like turning a page. The
    # upper leaf changes to the outside ONLY under the closed lower one.
    if last_pass or seconds>=3.605:return 1.0
    if side<0:return 0.0
    var fraction:=-side*(b-a).cross(c-a)/(width*span)
    return 1.0-smoothstep(.035,.26,fraction)

func _panel(side:float)->void:
    var nose:=Vector2.ZERO
    var hinge:=Vector2(width,width*KEEL)
    var rear:=Vector2(width,depth)
    var ridge:=Vector2(minf(width,depth/DART),depth)
    var a:=_project(nose,side)
    var b:=_project(hinge,side)
    var c:=_project(rear,side)
    var d:=_project(ridge,side)
    var points:=PackedVector2Array([a,b,c,d])
    var light:=.97-.095*maxf(0,side*sin(bank))-.095*sin(spine-_wing_angle(side))
    # Sample inside the painted wings. The atlas border and its inked seam
    # would otherwise alias to dark isolated texels on the receding page.
    light-=.034*(1.0-crease_ink) if side>0 else 0.0
    if last_pass:
        if side>0:light-=.075+.063*sky_glow
        else:light+=.014+.028*sky_glow
        var over_paper:=smoothstep(title_at-1.0,title_at+1.18,air_seconds)*(1.0-smoothstep(.0,1.25,promenade))
        light-=over_paper*(.105 if side>0.0 else .042)
    var back:=face_turn(side,a,b,c,depth-width*KEEL)
    if back<1:
        _paper(points,[nose,hinge,rear,ridge],side,false,light)
        var cross:=_meeting_point()
        var hit:=_project(cross,side)
        _paper([a,d,hit],[nose,ridge,cross],side,true,light)
        _edge(hit,d,.29*(1-back))
    if back>0:
        if side<0:
            _painted(points,[NOSE,Vector2(226,415),Vector2(362,252),Vector2(511,263)],light,back)
        else:
            _painted(points,[Vector2(1210,373),Vector2(208,515),Vector2(274,686),Vector2(443,628)],light,back)
    # Leave the tapered tip in the paper colour. When the aircraft is
    # edge-on, four ink contours would otherwise darken its whole nose.
    _edge(a.lerp(d,.034),d,.49)
    _edge(c,d,.58)
    _edge(b,c,.52)
    _edge(b,b.lerp(a,.934),.42,1.25)

func _shadow()->void:
    if cast<=0:return
    var edges:=PackedVector2Array()
    var taper:=smoothstep(1.39,2.12,seconds)+smoothstep(2.16,2.98,seconds)*(1.0/DART-1.0)
    var high:=smoothstep(.62,1.61,seconds)+.35*release
    var offset:=Vector2(1,4)+Vector2(9,27)*high+Vector2(-45,52)*release
    # During the overlap both wingtips lie on one side of the centre.
    # The centre and trailing roots still cast a shadow on the desk.
    edges.append(_project(Vector2(width,0),1.0,false))
    for s:float in [-1.0,1.0]:
        edges.append(_project(Vector2(width,width*KEEL),s,false))
        var mid:=_project(Vector2(depth*taper,depth),s)
        var end:=_project(Vector2(width,depth),s)
        edges.append(end if s<0 else mid)
        edges.append(mid if s<0 else end)
        if s<0:edges.append(_project(Vector2.ZERO,s))
    var hull:=Geometry2D.convex_hull(edges)
    if hull.size()<4:return
    hull.resize(hull.size()-1)
    for i in range(6,0,-1):
        var outline:=PackedVector2Array()
        for p in hull:
            outline.append(p+offset+p.normalized()*float(i)*lerpf(1.05,4.4,high))
        draw_colored_polygon(outline,Color(TABLE,.046*cast*(1.0-.37*high)))

func _airframe()->void:
    var near:=1.0 if bank>=0 else -1.0
    _body(-near)
    _panel(-near)
    _body(near)
    _panel(near)

# Ramp the turn rate in and out over the outer fifths. A single smoothstep
# here would swing the trailing corner too fast at the middle of the fold.
static func _crease(t:float)->float:
    var u:=clampf((t-2.99)/.61,0.0,1.0)
    var x:=minf(u,1.0-u)
    var progress:=(x-.1) if x>=.2 else (x*x*x*25.0*(1.0-2.5*x))
    return progress/.8 if u<=.5 else 1.0-progress/.8

func projection()->Transform2D:
    if last_pass:return _coast(air_seconds)
    if seconds>=CLEAR_DESK:
        release=1.0
        return _coast(seconds-CLEAR_DESK)
    lift=smoothstep(.62,1.51,seconds)
    # Fold the near half on top first. Leave both halves closed briefly
    # before rolling open the near wing, then the far wing.
    var close:=_crease(seconds)
    var wings:=smoothstep(3.615,4.26,seconds)
    spine=PI*.5*close
    unfold=1.422*wings
    release=clampf((seconds-4.02)/2.84,0,1)
    var u:=release
    # Ease the throw into the glide. Perspective depends on travel,
    # never on a separate scale clock while the nose is stationary.
    var t:=u*u*(2.0-u)
    var start:=Vector2(775,380)
    var p:=Vector2(1098,425)
    # Round out the climb with the nose still in view above the sill.
    var q:=Vector2(912,65)
    var end:=Vector2(1118,128)
    var at:=bounds.get_center().lerp(start,lift)
    if u>0:at=start.bezier_interpolate(p,q,end,t)
    heading=start.bezier_derivative(p,q,end,t).angle()*smoothstep(0,.18,u)
    # Counter-roll around the same spine. The written leaf stays broad
    # until covered; one wing is always visible during the launch.
    var level:=smoothstep(3.605,4.32,seconds)
    bank=.13*lift+1.09*close-.70*level
    bank+=.43*smoothstep(.04,.34,u)-1.32*smoothstep(.34,.74,u)+.69*smoothstep(.74,1.0,u)
    yaw=.09*lift+.12*close-.06*level+.47*sin(PI*t)
    heading+=.112*(close-level)
    cast=1.0-smoothstep(.05,.57,u)
    var scale_factor:=1+.035*sin(lift*PI)-.065*close-.70*smoothstep(0.0,1.0,t)
    # At a distance the projected paper faces supply the contrast. Fade the
    # near creases before their strokes collapse onto the same screen pixel.
    crease_ink=smoothstep(.49,.95,scale_factor)
    return Transform2D(heading+.024*sin(lift*PI),Vector2.ONE*scale_factor,0,at)

func _draw()->void:
    if width<=0:return
    draw_set_transform_matrix(projection())
    if last_pass:
        _airframe()
        return
    _shadow()
    if seconds<2.99:
        _partition(-1.0)
        _partition(1.0)
    else:
        _airframe()
