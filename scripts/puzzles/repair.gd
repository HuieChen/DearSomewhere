extends "res://scripts/puzzles/leaf.gd"
## One original print, two complementary UV contours. The cut crosses the
## pencil and the tiny postmark, leaving the red ink and trim in register.
const AD=preload("res://assets/authoring/campaign_mail_20261204/cutouts/zhou_ad.png")
const TAPE=preload("res://modules/letter_office/desk_tape.png")
const SOURCE=Vector2(130,257)
const BASE=Vector2(89,101)
const Z=1.12
const JOIN=Vector2(384,184)
const LOOSE=Vector2(898,334)
const TEAR=[Vector2(508,108),Vector2(487,116),Vector2(482,110),Vector2(469,119),Vector2(453,122),Vector2(454,130),Vector2(428,132),Vector2(425,142),Vector2(402,148),Vector2(392,165),Vector2(379,163),Vector2(367,183),Vector2(353,186),Vector2(358,199),Vector2(344,215),Vector2(354,229),Vector2(350,235),Vector2(371,250),Vector2(365,269),Vector2(390,273),Vector2(381,285),Vector2(406,307),Vector2(397,320),Vector2(415,336)]
const TOOLS=["blot","tongs","tape"]
const SEAL=Color("8c3529")
const DEEP=Color("344f49")
var _pressure:=0.0
var _pressing:=false
var _roll:=1.0
var _lift:=0.0
var _rotation:Tween
var _target_angle:=0.0

func reset_transient()->void:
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

func _angle()->float:
    if d.get("joined",false):return 0.0
    return -.15+PI*int(d.get("turned",false))+_target_angle

func _scrap_bounds()->Rect2:
    var r:=Rect2()
    for v:Vector2 in TEAR+[Vector2(508,336)]:
        var p:=LOOSE+(v-JOIN).rotated(_angle())*Z
        if v==TEAR[0]:r=Rect2(p,Vector2.ZERO)
        else:r=r.expand(p)
    return r.grow(8)


func shadow_enabled()->bool:return false

func _piece(at:Vector2,angle:float,small:bool)->void:
    var path:=PackedVector2Array(TEAR)
    if small:path.append(Vector2(508,336))
    else:path.append_array([Vector2(0,336),Vector2.ZERO,Vector2(508,0)])
    var uv:=PackedVector2Array()
    for p:Vector2 in path:uv.append((SOURCE+p)/AD.get_size())
    draw_set_transform(at-JOIN.rotated(angle)*Z,angle,Vector2.ONE*Z)
    var drop:=Vector2(4,7) if small and held=="corner" else Vector2(1,3)
    draw_colored_polygon(Transform2D(0,drop)*path,Color("45292048"))
    draw_colored_polygon(path,Color("f2ead3"))
    draw_polygon(path,[Color.WHITE],uv,AD)
    draw_polyline(PackedVector2Array(TEAR),Color("fbecd0aa") if not d.get("joined",false) else Color("e7cdab70"),2.6,true)
    if small:
        var damp:=.16 if d.get("dry",false) else 1.0-.84*_pressure
        for i in 4:
            draw_circle(Vector2(428+i*10,171+i*19),31-i*3,Color(.45,.22,.08,.14*damp))
        draw_arc(Vector2(442,196),47,1.05,4.1,32,Color(.57,.36,.27,.18+.36*damp),2,true)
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
    var home:=BASE+JOIN*Z
    _piece(home,0,false)
    var dock:=Rect2(451,217,211,272)
    hot("gap",dock)
    var on:bool=d.get("joined",false)
    var at:=home if on else LOOSE
    var tilt:=_angle()
    if held=="corner" and not on:at+=pointer-grab
    if not on:
        var turn:=Rect2(760,93,248,59)
        sheet(turn,Color("dbbf8d"))
        ink(turn,tr2("转半圈","Turn 180°"),23)
        hot("turn",turn)
    if not d.get("clean",false) or _lift>0.0:
        if _lift>0:draw_set_transform(Vector2(20,-115)*(1.0-_lift),.0001)
        var scrap:=PackedVector2Array([Vector2(484,274),Vector2(527,265),Vector2(538,287),Vector2(526,309),Vector2(535,335),Vector2(474,355),Vector2(461,302)])
        var picked:=held=="tongs" and Rect2(438,242,116,134).has_point(pointer)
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
        if not d.get("clean",false):hot("scrap",Rect2(438,242,116,134))
    if held!="corner":_piece(at,tilt,true)
    var piece_box:=_scrap_bounds()
    if not on:hot("corner",piece_box,true)
    if d.get("fixed",false):
        for w:Vector2 in [Vector2(494,365),Vector2(548,259)]:
            draw_set_transform(w,-.42)
            var span:=maxf(1.0,92*_roll)
            var tape:=Rect2(-46,-11,span,22)
            draw_rect(tape,Color("eed89384"))
            draw_line(tape.position,tape.position+Vector2(span,0),Color("fff6e5bf"),1,true)
            draw_line(tape.end-Vector2(span,0),tape.end,Color("7a58375c"),1,true)
            for k in 5:
                draw_line(tape.end-Vector2(2,4*k),tape.end-Vector2(0,2+4*k),Color("edddb5aa"),2)
            draw_set_transform(Vector2.ZERO)
    sheet(Rect2(1099,29,252,434),Color("dbb989"))
    ink(Rect2(1115,43,220,37),tr2("修补工具","REPAIR KIT"),22,DEEP)
    for i in 3:
        var r:=Rect2(1127,88+121*i,195,77)
        var lift:=6 if d.get("tool","")==TOOLS[i] else (3 if _under==TOOLS[i] else 0)
        if held!=TOOLS[i]:_tool(i,Rect2(r.position-Vector2(0,lift),r.size))
        ink(Rect2(r.position+Vector2(0,77),Vector2(195,31)),[tr2("吸水纸","Blotter"),tr2("镊子","Tweezers"),tr2("修补带","Mending tape")][i],21)
        hot(TOOLS[i],r.grow_individual(6,4,6,31),true)
    if held=="corner":_piece(at,tilt,true)
    if held in TOOLS:
        var idx:=TOOLS.find(held)
        var in_hand:=Rect2(Vector2(1127,88+121*idx)+pointer-grab,Vector2(195,77))
        _tool(idx,in_hand)
        if held=="blot" and _pressing:
            draw_circle(in_hand.get_center(),4+18*_pressure,Color("90634266"))
    if d.get("fixed",false) and not d.get("repair_done",false):
        ink(Rect2(56,525,600,56),tr2("红底上金色的图案是什么？","What is the gold shape on the red paper?"),25,DEEP)
        for i in 3:
            var r:=Rect2(695+i*222,516,206,66)
            sheet(r)
            ink(r,[tr2("邮票","A stamp"),tr2("铅笔","A pencil"),tr2("唱针","A stylus")][i],24,SEAL)
            hot("proof"+str(i),r)

func preview(key:String,_at:Vector2)->void:
    _pressing=key=="blot" and _scrap_bounds().has_point(_at)
    if not _pressing:_pressure=0.0

func act(key:String,at:Vector2,drag:bool)->void:
    if key.begins_with("proof"):
        if d.get("fixed",false) and key=="proof1":
            d.repair_done=true
            solve(tr2("拼好了。信封上画的好像是支铅笔。这会是谁的信呢？","All fixed. Looks like a pencil on the envelope. Who’s it for?"))
        else:note(tr2("再看看尖的那头。","Look at the tip again."))
        return
    if key=="turn":
        var previous:=_angle()
        d.turned=not d.get("turned",false)
        if is_instance_valid(_rotation):_rotation.kill()
        _target_angle=0
        _target_angle=previous-_angle()
        _rotation=create_tween()
        _rotation.tween_method(_spin,_target_angle,0.0,.22).set_trans(Tween.TRANS_SINE)
        note(prompt(),"flip")
        return
    var dest:=target(at) if drag else key
    if key in TOOLS and not drag:
        d.tool="" if d.get("tool","")==key else key
        if d.tool=="blot" and not d.get("dry",false):
            note(tr2("点一下右边的碎片，吸掉湿墨。","Tap the loose corner on the right to blot the ink."))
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
    elif tool=="blot" and dest=="corner":
        if drag and _pressure<.8:
            # A quick release still selects the blotter. The player can finish
            # where the pointer landed instead of returning to the tool tray.
            d.tool="blot"
            note(tr2("墨还湿着。点一下碎片压干，或拖住半秒。","Still wet. Tap the corner to blot it, or hold the blotter there for half a second."))
            return
        d.dry=true
        d.tool=""
        note(prompt())
    elif tool=="blot" and dest=="gap":
        note(tr2("湿的是右边那片。","Try the damp piece on the right."))
    elif tool=="tape" and dest=="gap" and d.get("joined",false):
        d.fixed=true
        _roll=0.01
        d.tool=""
        note(prompt())
    elif tool=="tape":
        if d.get("joined",false):note(tr2("贴在红单右下角的接缝上。","Tape the join at the lower right of the red slip."))
        else:note(tr2("先拼好碎片。","Fit the corner first."))
    elif key=="corner" and not drag:
        if d.get("clean",false) and d.get("dry",false) and not d.get("turned",false):
            d.tool="corner"
            note(tr2("点缺口。","Tap the gap."))
        else:
            d.tool=""
            note(prompt())
    elif tool=="corner" and (dest in ["gap","scrap"] or (drag and (LOOSE+at-grab).distance_to(BASE+JOIN*Z)<82)):
        if d.get("turned",false):note(tr2("邮戳倒了。","The postmark’s upside down."))
        elif not d.get("clean",false) or not d.get("dry",false):note(prompt())
        else:
            d.joined=true
            d.tool=""
            note(prompt(),"snap")
    else:note(prompt())

func prompt()->String:
    if d.get("fixed",false):return ""
    if not d.get("clean",false):return tr2("用镊子夹走断口上翘起的小纸屑。","Use the tweezers on the tiny curled scrap at the tear.")
    if not d.get("dry",false):return tr2("用吸水纸压住湿墨。","Blot the wet ink.")
    if d.get("turned",false) and not d.get("joined",false):return tr2("白边朝上了。把碎片转半圈再拼。","The white border is at the top. Turn the corner halfway around.")
    if not d.get("joined",false):return tr2("对齐断口。","Match the torn edges.")
    return tr2("贴好接缝。","Tape the seam.")

func hints()->Array:
    if d.get("fixed",false):
        return [tr2("看红底右下角。","Check the lower right."),tr2("金色的线条有尖头。","The gold shape has a point."),tr2("点「铅笔」记下这个标志。","Choose the pencil to record the mark.")]
    if d.get("turned",false) and d.get("dry",false) and d.get("clean",false):
        return [tr2("看白边的位置。","Check the white border."),tr2("底边应该朝下。","The lower margin belongs at the bottom."),tr2("先转半圈，再点碎片和缺口。","Turn it halfway, then tap the piece and the gap.")]
    if d.get("joined",false):
        return [tr2("断口接好了，还没粘牢。","The edges meet but can still slip apart."),tr2("胶带要横跨断口。","Tape across the tear."),tr2("点修补带，再点接缝。","Tap the tape, then the seam.")]
    if not d.get("clean",false):
        return [tr2("断边上有一小块翘起来了。","A tiny scrap sticks up at the tear."),tr2("先挑掉多余的纸屑。","Lift the loose flake off the edge."),tr2("点镊子，再点断边上的纸屑。","Tap the tweezers, then the flake.")]
    if not d.get("dry",false):
        return [tr2("碎片上有一块颜色特别深。","One patch on the loose corner is darker."),tr2("试着把湿墨吸掉。","Try soaking up the wet ink."),tr2("点吸水纸，再点碎片。","Tap the blotter, then the loose corner.")]
    return [tr2("看断口两侧的线条。","Check both sides of the torn line."),tr2("白边朝下，红印就能合上。","The lower border and red mark should meet."),tr2("点碎片，再点断口。","Tap the loose corner, then the gap.")]

func assist()->void:
    if not d.get("clean",false):d.tool="tongs";act("scrap",Vector2.ZERO,false)
    elif not d.get("dry",false):d.tool="blot";act("corner",Vector2.ZERO,false)
    elif not d.get("joined",false):
        d.turned=false
        d.tool="corner"
        act("gap",Vector2.ZERO,false)
    elif not d.get("fixed",false):d.tool="tape";act("gap",Vector2.ZERO,false)
    else:act("proof1",Vector2.ZERO,false)
