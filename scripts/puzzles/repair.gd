extends "res://scripts/puzzles/leaf.gd"
## All four surfaces sample one continuous print. Coordinates are in the
## original 508 x 336 crop, including the edges shared with the inspection desk.
const AD=preload("res://assets/authoring/campaign_mail_20261204/cutouts/zhou_ad.png")
const TAPE=preload("res://modules/letter_office/desk_tape.png")
const SOURCE=Vector2(130,257)
const BASE=Vector2(89,101)
const Z=1.12
# One tear crosses the heading, body and footer. Both branches are walked
# backwards by the neighbouring pieces so the original print lines up.
const TEAR=[Vector2(216,0),Vector2(225,17),Vector2(220,26),Vector2(231,31),Vector2(230,42),Vector2(241,50),Vector2(234,60),Vector2(246,64),Vector2(240,75),Vector2(256,82),Vector2(252,100),Vector2(269,112),Vector2(261,121),Vector2(280,135),Vector2(273,144),Vector2(293,155),Vector2(278,162),Vector2(280,172),Vector2(262,174),Vector2(252,192),Vector2(238,194),Vector2(243,205),Vector2(224,215),Vector2(234,226),Vector2(217,231),Vector2(224,245),Vector2(209,250),Vector2(211,264),Vector2(199,271),Vector2(208,286),Vector2(191,303),Vector2(198,311),Vector2(187,336)]
const A=10
const B=22
const UPPER=[TEAR[A],Vector2(276,97),Vector2(284,105),Vector2(303,101),Vector2(320,112),Vector2(332,109),Vector2(344,122),Vector2(363,119),Vector2(375,129),Vector2(386,123),Vector2(401,125),Vector2(413,114),Vector2(430,120),Vector2(444,111),Vector2(453,114),Vector2(473,99),Vector2(484,105),Vector2(508,96)]
const LOWER=[TEAR[B],Vector2(237,221),Vector2(251,212),Vector2(272,226),Vector2(282,223),Vector2(294,233),Vector2(309,230),Vector2(319,241),Vector2(338,237),Vector2(348,242),Vector2(365,227),Vector2(378,230),Vector2(384,220),Vector2(408,224),Vector2(424,214),Vector2(441,220),Vector2(454,209),Vector2(469,212),Vector2(478,202),Vector2(489,208),Vector2(508,201)]
const STAIN=Vector2(391,197)
const FLAKE=BASE+Vector2(274,147)*Z
const PIECES=["corner","peak","margin"]
const GAPS=["gap","peak_gap","margin_gap"]
const CENTRES=[Vector2(366,169),Vector2(362,64.5),Vector2(347.5,268.5)]
const LOOSE=[Vector2(915,329),Vector2(886,151),Vector2(895,505)]
const TILTS=[.025,-.042,-.023]
const TURNS=["turned","peak_turned","margin_turned"]
const ALL=7
const TOOLS=["blot","tongs","tape"]
const SEAL=Color("8c3529")
const DEEP=Color("344f49")
var _pressure:=0.0
var _pressing:=false
var _roll:=1.0
var _lift:=0.0
var _rotation:Tween
var _target_angle:=0.0
var _spinning:=-1
var _paths:=[_fragment(0),_fragment(1),_fragment(2)]

func reset_transient()->void:
    _spinning=-1
    _pressure=0.0
    _pressing=false
    _roll=1.0
    _lift=0.0
    _target_angle=0.0
    if is_instance_valid(_rotation):_rotation.kill()

func _process(dt:float)->void:
    if _pressing and _pressure<1.0:
        _pressure=minf(1.0,_pressure+dt/.55)
        queue_redraw()
    if _roll<1.0:
        _roll=minf(1.0,_roll+dt/.28)
        queue_redraw()
    if _lift>0:
        _lift=maxf(0,_lift-dt/.34)
        queue_redraw()

func _spin(value:float)->void:
    _target_angle=value
    queue_redraw()

static func _backing()->PackedVector2Array:
    return PackedVector2Array(TEAR+[Vector2(0,336),Vector2.ZERO])

static func _fragment(i:int)->PackedVector2Array:
    if i==1:return PackedVector2Array(TEAR.slice(0,A)+UPPER+[Vector2(508,0)])
    if i==0:
        var upper:=UPPER.duplicate()
        upper.reverse()
        return PackedVector2Array(upper+TEAR.slice(A+1,B)+LOWER)
    var lower:=LOWER.duplicate()
    lower.reverse()
    return PackedVector2Array(lower+TEAR.slice(B+1)+[Vector2(508,336)])

func _mask()->int:
    # A single-piece save already at the tape or evidence step stays there.
    if d.get("joined",false) or d.get("fixed",false) or d.get("repair_done",false):return ALL
    return int(d.get("fitted",0)) & ALL

func _placed(i:int)->bool:
    return (_mask() & (1<<i))!=0

func _active()->int:
    var i:=PIECES.find(d.get("tool",""))
    if i>=0 and not _placed(i):return i
    for j in PIECES.size():
        if not _placed(j):return j
    return -1

# Only a fresh cut starts inverted. An older partial repair without an
# orientation key was laid out upright and must reopen that way.
func _turned(i:int)->bool:
    return d.get(TURNS[i],i==1 and d.is_empty())

func _commit(before:Dictionary,remember:bool)->bool:
    if remember and before.is_empty() and not d.is_empty() and not d.has(TURNS[1]):
        d[TURNS[1]]=true
    return super._commit(before,remember)

func _angle(i:int)->float:
    return TILTS[i]+PI*int(_turned(i))+(_target_angle if _spinning==i else 0.0)

func _transform(i:int,home:bool,delta:=Vector2.ZERO)->Transform2D:
    if home:return Transform2D(0,Vector2.ONE*Z,0,BASE)
    var angle:=_angle(i)
    var mid:Vector2=LOOSE[i]+delta
    # Lift the sheet toward the free centre of the table during a half-turn.
    # Its resting pose and both printed faces stay at the original scale.
    if _spinning==i:
        mid.y+=(304.0-mid.y)*.42*absf(sin(_target_angle))
    return Transform2D(angle,Vector2.ONE*Z,0,mid-CENTRES[i].rotated(angle)*Z)

func _bounds(i:int,home:bool)->Rect2:
    var points:PackedVector2Array=_transform(i,home)*_paths[i]
    var r:=Rect2(points[0],Vector2.ZERO)
    for pt in points:r=r.expand(pt)
    return r

func _stain_at()->Vector2:
    return _transform(0,false)*STAIN

func _touches_ink(at:Vector2)->bool:
    return not _placed(0) and _contains(0,at,false) and at.distance_to(_stain_at())<=54.0

static func _near_seam(local:Vector2)->bool:
    for edge in [TEAR,UPPER,LOWER]:
        for k in range(1,edge.size()):
            if Geometry2D.get_closest_point_to_segment(local,edge[k-1],edge[k]).distance_squared_to(local)<=24*24:return true
    return false

# A loose fragment has empty corners. Use the paper outline, not its bounding
# box. The small tolerance covers the fibres and a shaky pointer at 960 px.
func _contains(i:int,at:Vector2,home:bool)->bool:
    var p:=_transform(i,home).affine_inverse()*at
    var poly:PackedVector2Array=_paths[i]
    if Geometry2D.is_point_in_polygon(p,poly):return true
    for k in poly.size():
        if Geometry2D.get_closest_point_to_segment(p,poly[k-1],poly[k]).distance_squared_to(p)<=64:return true
    return false

func target(at:Vector2)->String:
    var key:=super.target(at)
    if key in TOOLS or key=="scrap" or key=="turn" or key.begins_with("proof"):return key
    if _mask()==ALL:return "gap" if _near_seam((at-BASE)/Z) else ""
    for i in PIECES.size():
        if not _placed(i) and _contains(i,at,false):return PIECES[i]
    var local:=(at-BASE)/Z
    for i in PIECES.size():
        if Geometry2D.is_point_in_polygon(local,_paths[i]):return GAPS[i]
    for i in PIECES.size():
        if not _placed(i) and _contains(i,at,true):return GAPS[i]
    return ""

func shadow_enabled()->bool:return false

func _paper(path:PackedVector2Array,lifted:bool,shadow:bool)->void:
    var uv:=PackedVector2Array()
    for p in path:uv.append((SOURCE+p)/AD.get_size())
    if shadow:
        var drop:=Vector2(4,7) if lifted else Vector2(1,3)
        draw_colored_polygon(Transform2D(0,drop)*path,Color("45292048"))
    draw_colored_polygon(path,Color("f2ead3"))
    draw_polygon(path,[Color.WHITE],uv,AD)

static func draw_torn_lines(canvas:CanvasItem,mended:bool)->void:
    for edge in [TEAR,UPPER,LOWER]:
        var line:=PackedVector2Array(edge)
        canvas.draw_polyline(line,Color("754e3650" if mended else "754e36aa"),1.7,true)
        canvas.draw_polyline(Transform2D(0,Vector2(1,1))*line,Color("ffe8be80" if mended else "ffe8becc"),1.6,true)

static func draw_tape(canvas:CanvasItem,progress:float,base:=Vector2.ZERO,zoom:=1.0)->void:
    # One stroke lays three small strips across the three joins. The tabs
    # touch both pieces without hiding the tip of the printed pencil.
    var tabs:=[Vector3(248,86,-.25),Vector3(227,224,.44),Vector3(417,219,1.25)]
    for tab:Vector3 in tabs:
        canvas.draw_set_transform(base+Vector2(tab.x,tab.y)*zoom,tab.z,Vector2.ONE*zoom)
        var span:=maxf(1.0,88*progress)
        var tape:=Rect2(-44,-10,span,20)
        canvas.draw_rect(tape,Color("eed89384"))
        canvas.draw_line(tape.position,tape.position+Vector2(span,0),Color("fff6e5bf"),1,true)
        canvas.draw_line(tape.end-Vector2(span,0),tape.end,Color("7a58375c"),1,true)
        for k in 5:
            canvas.draw_line(tape.end-Vector2(2,4*k),tape.end-Vector2(0,2+4*k),Color("edddb5aa"),2)
    canvas.draw_set_transform(Vector2.ZERO)

# Use the very same grip and tolerance on motion and on release. Preview
# the actual print lying flat, without marking the puzzle or playing a snap.
func _at_join(i:int,at:Vector2)->bool:
    if not d.get("clean",false) or _turned(i):return false
    if i==0 and not d.get("dry",false):return false
    return (LOOSE[i]+at-grab).distance_to(BASE+CENTRES[i]*Z)<=56.0

func _draw_part(i:int,dragging:bool=false)->void:
    var home:=_placed(i) or (dragging and _at_join(i,pointer))
    var path:PackedVector2Array=_paths[i]
    var selected:bool=d.get("tool","")==PIECES[i] or (_under=="turn" and i==_active())
    var pose:=_transform(i,home,pointer-grab if dragging else Vector2.ZERO)
    draw_set_transform_matrix(pose)
    _paper(path,dragging or selected,not home)
    var edge:=path.duplicate()
    edge.append(path[0])
    if not home:
        draw_polyline(edge,Color("875531af"),1.7,true)
        draw_polyline(Transform2D(0,Vector2(0,-1))*edge,Color("fff1cddd"),1.5,true)
        if selected and not dragging:draw_polyline(edge,DEEP,2.5,true)
        if i==0:
            var damp:=.14 if d.get("dry",false) else 1.0-.86*_pressure
            for dab:Vector3 in [Vector3(-16,7,13),Vector3(-4,1,17),Vector3(12,-6,13),Vector3(25,-4,6),Vector3(-31,0,4)]:
                draw_circle(STAIN+Vector2(dab.x,dab.y),dab.z,Color(.33,.13,.05,.32*damp),true,-1,true)
            draw_arc(STAIN,22,.12,4.85,30,Color(.44,.22,.13,.56*damp),2,true)
    else:
        draw_polyline(edge,Color("ffe9cda0"),1.6,true)
    draw_set_transform(Vector2.ZERO)

# The grip and the two spring arms share the loupe's walnut and brass.
# The tip is the local origin both in the tray and under the pointer.
func _tool_shape(points:PackedVector2Array,tint:Color)->void:
    draw_colored_polygon(points,tint)
    draw_polyline(points+PackedVector2Array([points[0]]),Color("573a29"),1.9,true)

func _tweezers(tip:Vector2,pinch:bool)->void:
    var gap:=1.2 if pinch else 5.5
    draw_set_transform(tip,-.09)
    for side:float in [1.0,-1.0]:
        var arm:=PackedVector2Array([Vector2(0,side*gap),Vector2(5,side*(gap+3)),Vector2(28,side*17),
            Vector2(45,side*17),Vector2(121,side*8),Vector2(132,0),Vector2(104,side*2),
            Vector2(41,side*9),Vector2(29,side*10),Vector2(7,side*(gap-1.6))])
        draw_colored_polygon(Transform2D(0,Vector2(2,4))*arm,Color("572d203d"))
        _tool_shape(arm,Color("c1c5b1") if side<0 else Color("83948b"))
        draw_line(Vector2(28,side*14),Vector2(82,side*10),Color("efe3bc" if side<0 else "acb9a6"),2.5,true)
    var wood:=PackedVector2Array([Vector2(82,-10),Vector2(144,-11),Vector2(151,-8),Vector2(155,-3),
        Vector2(155,5),Vector2(150,10),Vector2(145,11),Vector2(82,10)])
    draw_colored_polygon(Transform2D(0,Vector2(2,5))*wood,Color("572d2044"))
    _tool_shape(wood,Color("985831"))
    draw_line(Vector2(94,-6),Vector2(143,-7),Color("c78348"),3.4,true)
    _tool_shape(PackedVector2Array([Vector2(78,-11),Vector2(89,-11),Vector2(89,11),Vector2(78,11)]),Color("cf994c"))
    draw_circle(Vector2(140,0),4.6,Color("663a23"),true,-1,true)
    draw_circle(Vector2(140,-.6),3.5,Color("e6b862"),true,-1,true)
    draw_set_transform(Vector2.ZERO)

func _tool_rect(i:int)->Rect2:
    return Rect2(1127,88+121*i,195,77)

func _tool(i:int,r:Rect2)->void:
    var c:=r.get_center()
    match i:
        0:
            var paper:=Rect2(c-Vector2(66,30),Vector2(132,56))
            sheet(Rect2(paper.position+Vector2(-3,4),paper.size),Color("8e9d89"))
            sheet(paper,Color("c3d2bc"))
            draw_line(paper.position+Vector2(9,4),paper.position+Vector2(9,53),Color("828f77"),2,true)
            var wet:=1.0 if d.get("dry",false) else _pressure
            if wet>0.0:
                for spot:Vector2 in [Vector2(3,1),Vector2(-9,-6),Vector2(-5,7)]:
                    draw_circle(c+spot,10*wet,Color("9255384d"),true,-1,true)
        1:
            var carrying:=held=="tongs"
            _tweezers(pointer if carrying else c+Vector2(-77,6),carrying and target(pointer)=="scrap")
        2:
            var span:=TAPE.get_size()
            var s:=span*minf(137/span.x,80/span.y)
            var dst:=Rect2(c-s*.5,s)
            draw_texture_rect(TAPE,Rect2(dst.position+Vector2(2,4),s),false,Color("48291952"))
            draw_texture_rect(TAPE,dst,false)

func paint()->void:
    sheet(Rect2(54,68,637,456),Color("ab7f55"))
    sheet(Rect2(62,59,624,451),Color("d6b581"))
    draw_line(Vector2(68,85),Vector2(678,85),Color("78503395"),1.3)
    for y in [78,496]:
        for x in [75,669]:
            draw_circle(Vector2(x,y),5,Color("775132"))
            draw_circle(Vector2(x-1,y-1),2,Color("e7c17c"))
    draw_set_transform(BASE,0,Vector2.ONE*Z)
    _paper(_backing(),false,true)
    draw_polyline(PackedVector2Array(TEAR),Color("fbecd0aa"),2.6,true)
    draw_set_transform(Vector2.ZERO)
    if _mask()==ALL:
        hot("gap",Rect2(BASE+TEAR[A]*Z-Vector2(34,34),Vector2(68,68)))
    else:
        for i in PIECES.size():
            if not _placed(i):hot(GAPS[i],_bounds(i,true))
        var turn:=Rect2(774,5,234,51)
        sheet(turn,Color("dbbf8d"))
        ink(turn,tr2("转半圈","Turn 180°"),23)
        hot("turn",turn)
    if not d.get("clean",false) or _lift>0.0:
        var flake_rect:=Rect2(FLAKE-Vector2(50,54),Vector2(100,108))
        draw_set_transform(FLAKE-Vector2(500,310)+Vector2(20,-115)*(1.0-_lift if _lift>0 else 0.0),0)
        var scrap:=PackedVector2Array([Vector2(484,274),Vector2(527,265),Vector2(538,287),Vector2(526,309),Vector2(535,335),Vector2(474,355),Vector2(461,302)])
        var picked:=held=="tongs" and flake_rect.has_point(pointer)
        draw_colored_polygon(Transform2D(0,Vector2(5,10) if picked else Vector2(3,5))*scrap,Color("44201a65"))
        draw_colored_polygon(scrap,Color("f1d09b"))
        FibreLayer.polygon(self,scrap,PackedVector2Array([Vector2.ZERO,Vector2(.7,.05),Vector2(.9,.3),Vector2(.8,.5),Vector2(.8,.9),Vector2(.1,1),Vector2(.03,.5)]))
        draw_polyline(scrap,Color("855b43"),1.5,true)
        var lip:=Vector2(496,286) if picked else Vector2(501,297)
        draw_colored_polygon(PackedVector2Array([scrap[0],scrap[1],lip+Vector2(3,6)]),Color("87563482"))
        draw_colored_polygon(PackedVector2Array([scrap[0],scrap[1],lip]),Color("fff5cf"))
        draw_line(scrap[0],scrap[1],Color("fffbde"),2.5,true)
        draw_line(Vector2(484,274),Vector2(475,348),Color("ffe7c795"),3,true)
        draw_set_transform(Vector2.ZERO)
        if not d.get("clean",false):hot("scrap",flake_rect)
    for i in PIECES.size():
        if not _placed(i):hot(PIECES[i],_bounds(i,false).grow(8),true)
        if held!=PIECES[i] and _spinning!=i:_draw_part(i)
    if _spinning>=0 and held!=PIECES[_spinning]:_draw_part(_spinning)
    if _mask()==ALL:
        draw_set_transform(BASE,0,Vector2.ONE*Z)
        draw_torn_lines(self,d.get("fixed",false))
        draw_set_transform(Vector2.ZERO)
    if d.get("fixed",false):draw_tape(self,_roll,BASE,Z)
    sheet(Rect2(1099,29,252,434),Color("dbb989"))
    ink(Rect2(1115,43,220,37),tr2("修补工具","REPAIR KIT"),22,DEEP)
    for i in 3:
        var r:=_tool_rect(i)
        var lift:=6 if d.get("tool","")==TOOLS[i] else (3 if _under==TOOLS[i] else 0)
        if held!=TOOLS[i]:_tool(i,Rect2(r.position-Vector2(0,lift),r.size))
        ink(Rect2(r.position+Vector2(0,77),Vector2(195,31)),[tr2("吸水纸","Blotter"),tr2("镊子","Tweezers"),tr2("修补带","Mending tape")][i],21)
        hot(TOOLS[i],r.grow_individual(6,4,6,31),true)
    if held in PIECES:_draw_part(PIECES.find(held),true)
    if held in TOOLS:
        var idx:=TOOLS.find(held)
        var in_hand:=_tool_rect(idx)
        in_hand.position+=pointer-grab
        _tool(idx,in_hand)
        if held=="blot" and _pressing:
            draw_circle(in_hand.get_center(),4+18*_pressure,Color("90634266"))
    if d.get("fixed",false) and not d.get("repair_done",false):
        sheet(Rect2(65,533,575,51))
        ink(Rect2(65,533,575,51),tr2("红底上金色的图案是什么？","What is the gold shape on the red paper?"),25,DEEP)
        for i in 3:
            var r:=Rect2(695+i*222,516,206,66)
            sheet(r)
            ink(r,[tr2("邮票","A stamp"),tr2("铅笔","A pencil"),tr2("唱针","A stylus")][i],24,SEAL)
            hot("proof"+str(i),r)

    if _showing_hint and not d.get("fixed",false) and held.is_empty():
        if not d.get("clean",false):
            pencil_loop(FLAKE,Vector2(56,60))
            if _stage>=2:pencil_loop(_tool_rect(1).get_center(),Vector2(90,36))
        elif _mask()==ALL:
            if _stage>=2:pencil_loop(_tool_rect(2).get_center(),Vector2(84,39))
        elif _turned(_active()):
            var box:=_bounds(_active(),false)
            if _stage>=3:pencil_loop(Vector2(891,30),Vector2(96,23))
            else:pencil_loop(box.get_center(),box.size*Vector2(.52,.55))
        elif not d.get("dry",false) and (_active()==0 or d.get("tool","") not in PIECES):
            pencil_loop(_stain_at(),Vector2(47,40))
            if _stage>=2:pencil_loop(_tool_rect(0).get_center(),Vector2(90,40))

func _track_drag()->void:
    # A shaky tap with a selected blotter should not lift the wet paper.
    if not _dragging and _down=="corner" and d.get("tool","")=="blot" and not d.get("dry",false):
        if _touches_ink(grab) and grab.distance_squared_to(pointer)<=24*24:return
    super._track_drag()

func _tool_center(key:String,at:Vector2)->Vector2:
    return _tool_rect(TOOLS.find(key)).get_center()+at-grab

func _blots(at:Vector2,drag:bool)->bool:
    return _touches_ink(at) or (drag and _touches_ink(_tool_center("blot",at)))

func preview(key:String,_at:Vector2)->void:
    _pressing=key=="blot" and _blots(_at,true)
    if not _pressing:_pressure=0.0

func act(key:String,at:Vector2,drag:bool)->void:
    if key.begins_with("proof"):
        if d.get("fixed",false) and key=="proof1":
            d.repair_done=true
            solve(tr2("铅笔……海阶楼下常有人坐着画画。","A pencil… Someone sketches outside the Sea Steps flats."))
        else:note(tr2("再看看尖的那头。","Look at the tip again."))
        return
    if key=="turn":
        var i:=_active()
        if i<0:return
        var previous:=_angle(i)
        if is_instance_valid(_rotation):_rotation.kill()
        _spinning=i
        d[TURNS[i]]=not _turned(i)
        d.tool=PIECES[i]
        _target_angle=0
        _target_angle=previous-_angle(i)
        _rotation=create_tween()
        _rotation.tween_method(_spin,_target_angle,0.0,.22).set_trans(Tween.TRANS_SINE)
        note(prompt(),"flip")
        return
    var dest:=target(at) if drag else key
    if drag and key=="blot" and _blots(at,true):dest="corner"
    if drag and key=="tape" and _mask()==ALL and _near_seam((_tool_center(key,at)-BASE)/Z):dest="gap"
    if key in TOOLS and not drag:
        d.tool="" if d.get("tool","")==key else key
        if d.tool=="blot" and not d.get("dry",false):
            note(tr2("按住中间那片上的墨渍。","Press the stain on the middle piece."))
        elif d.tool=="tongs" and not d.get("clean",false):
            note(tr2("点断口上翘起的那片纸屑。","Tap the loose flake on the torn edge."),"tool")
        else:
            note(prompt(),"tool" if key=="tongs" else "paper")
        return
    var tool:String=key if drag else d.get("tool","")
    if dest=="scrap" and tool=="tongs":
        d.clean=true
        _lift=1.0
        d.tool=""
        note(prompt(),"tool")
    elif tool=="blot" and dest=="corner" and not d.get("dry",false):
        if at!=Vector2.ZERO and not _blots(at,drag):
            d.tool="blot"
            note(tr2("压在金线的深色墨渍上。","Blot the dark patch on the gold stripe."))
            return
        if drag and _pressure<.8:
            d.tool="blot"
            note(tr2("墨还没干。再点一下金线上的深色墨点。","Still damp. Tap the dark spot on the gold stripe."))
            return
        d.dry=true
        d.tool=""
        note(prompt())
    elif tool=="blot" and not d.get("dry",false):
        note(tr2("墨渍在中间那片上。","Look for the stain on the middle piece."))
    elif tool=="tape" and dest=="gap" and _mask()==ALL:
        d.fixed=true
        _roll=.01
        d.tool=""
        note(prompt(),"snap")
    elif key in PIECES and not drag:
        d.tool=key
        note(prompt())
    elif tool=="tape":
        if _mask()==ALL:note(tr2("把修补带贴在撕痕上。","Place the tape across a tear."))
        else:note(tr2("三片拼齐再贴。","Fit all three pieces first."))
    elif tool in PIECES:
        var i:=PIECES.find(tool)
        if _placed(i):return
        if not d.get("clean",false) or (i==0 and not d.get("dry",false)):
            note(prompt())
        elif _turned(i):
            d.tool=tool
            note(tr2("这片倒了，转半圈。","This piece is upside down. Turn it halfway."))
        elif (not drag and dest==GAPS[i]) or (drag and _at_join(i,at)):
            _fit(i)
        else:
            d.tool=tool
            note(_clue(i))
    else:note(prompt())

func _fit(i:int)->void:
    d.fitted=_mask() | (1<<i)
    d.joined=int(d.fitted)==ALL
    d.tool=""
    note(prompt(),"snap")

func _clue(i:int)->String:
    return [tr2("接上金色的斜线。","Line up the gold stripe."),
        tr2("对齐上边那行白字。","Line up the white lettering at the top."),
        tr2("对齐底下的白边。","Line up the white margin at the bottom.")][i]

func prompt()->String:
    if d.get("fixed",false):return ""
    if not d.get("clean",false):return tr2("夹掉断口上的纸屑。","Lift the scrap off the torn edge.")
    if _mask()==ALL:return tr2("贴好接缝。","Tape the seams.")
    var i:=_active()
    if i==1 and _turned(i):
        if d.get("tool","") not in PIECES and _mask()==1:
            return tr2("金线接上了。再看看上面那行白字。","The stripe lines up. Now look at the white letters.")
        return tr2("上面那行白字，能接着读下去吗？","Can you read the white letters across the tear?")
    if _turned(i):return tr2("这片倒了，转半圈。","This piece is upside down. Turn it halfway.")
    if not d.get("dry",false) and (i==0 or d.get("tool","") not in PIECES):
        return tr2("用吸水纸压住湿墨。","Blot the wet ink.")
    if d.get("tool","") in PIECES:return _clue(i)
    if _mask()==0:return tr2("顺着撕痕，拼回三块红纸。","Match the three pieces to the torn edges.")
    match _mask():
        1:return tr2("金线接上了。上面那行白字还缺一截。","The gold stripe lines up. Part of the white lettering is still missing.")
        2:return tr2("白字连起来了。下面那道金线呢？","The letters line up. What about the gold stripe below?")
        4:return tr2("白边齐了。那道金线从哪儿断开的？","The white edges meet. Where does the gold stripe break off?")
    return _clue(i)

func hints()->Array:
    if d.get("fixed",false):
        return [tr2("看红底右下角。","Check the lower right."),tr2("金色的线条有尖头。","The gold shape has a point."),tr2("点「铅笔」记下这个标志。","Choose the pencil to record the mark.")]
    if _mask()==ALL:
        return [tr2("断口接好了，还没粘牢。","The edges meet but can still slip apart."),tr2("胶带要横跨断口。","Tape across the tears."),tr2("点修补带，再点接缝。","Tap the tape, then a seam.")]
    if not d.get("clean",false):
        return [tr2("看断边上翘起的纸角。","Look for the curled edge at the tear."),tr2("用镊子夹住翘起的部分。","Grip it with the tweezers."),tr2("点镊子，再点断边上的纸屑。","Tap the tweezers, then the flake.")]
    var i:=_active()
    if _turned(i):
        return [tr2("留意碎片的朝向。","Check which way up the piece is."),_clue(i),tr2("点「转半圈」把它转正。","Tap Turn 180° to turn it upright.")]
    if not d.get("dry",false) and (i==0 or d.get("tool","") not in PIECES):
        return [tr2("湿墨沾在金线上。","Look for wet ink on the gold stripe."),tr2("中间那片需要吸水纸。","Blot the middle piece."),tr2("先点吸水纸，再点那块墨渍。","Tap the blotter, then the stain.")]
    var place:String=[tr2("金线那片放中间。","The gold stripe goes in the middle."),tr2("白字接在 POST 旁边。","Fit the white lettering beside POST."),tr2("小红印在右下角。","The little red marks belong at the bottom right.")][i]
    return [tr2("看看红纸边上的图案。","Follow the print along the torn edge."),_clue(i),place]

func assist()->void:
    if not d.get("clean",false):d.tool="tongs";act("scrap",Vector2.ZERO,false)
    elif _mask()!=ALL:
        var i:=_active()
        if _turned(i):act("turn",Vector2.ZERO,false)
        elif not d.get("dry",false) and (i==0 or d.get("tool","") not in PIECES):
            d.tool="blot"
            act("corner",Vector2.ZERO,false)
        else:_fit(i)
    elif not d.get("fixed",false):d.tool="tape";act("gap",Vector2.ZERO,false)
    else:act("proof1",Vector2.ZERO,false)
