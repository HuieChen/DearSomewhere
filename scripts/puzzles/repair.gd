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

func _tool(i:int,r:Rect2)->void:
    var c:=r.get_center()
    match i:
        0:
            sheet(r.grow(-9),Color("c8d8d3"))
            for k in 8:
                var a:=r.position+Vector2(15,15+k*6)
                draw_line(a,a+Vector2(r.size.x-30,0),Color("50766d4c"),1)
            if d.get("dry",false):draw_circle(c,17,Color("9c684354"))
        1:
            for side in [-1,1]:
                var points:=PackedVector2Array([c+Vector2(69,0),c+Vector2(17,5*side),c+Vector2(-46,13*side),c+Vector2(-67,5*side)])
                draw_polyline(points,Color("5d564d"),8,true)
                draw_polyline(points,Color("c2c7b6"),4,true)
                for k in 6:
                    var a:=c+Vector2(25+k*5,3*side)
                    draw_line(a,a+Vector2(1,4*side),Color("494038"),2)
        2:
            var span:=TAPE.get_size()
            var s:=span*minf(137/span.x,80/span.y)
            draw_texture_rect(TAPE,Rect2(c-s*.5,s),false)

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
        draw_colored_polygon(scrap,Color("c0a17a"))
        FibreLayer.polygon(self,scrap,PackedVector2Array([Vector2.ZERO,Vector2(.7,.05),Vector2(.9,.3),Vector2(.8,.5),Vector2(.8,.9),Vector2(.1,1),Vector2(.03,.5)]))
        draw_polyline(scrap,Color("855b43"),1.5,true)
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
        if d.get("tool","")==TOOLS[i]:draw_rect(r.grow(3),DEEP,false,2)
        if held!=TOOLS[i]:_tool(i,r)
        ink(Rect2(r.position+Vector2(0,77),Vector2(195,31)),[tr2("吸水纸","Blotter"),tr2("镊子","Tweezers"),tr2("修补带","Mending tape")][i],21)
        hot(TOOLS[i],r.grow_individual(6,4,6,31),true)
    if held=="corner":_piece(at,tilt,true)
    if held in TOOLS:
        var idx:=TOOLS.find(held)
        var in_hand:=Rect2(Vector2(1127,88+121*idx)+pointer-grab,Vector2(195,77))
        if held=="tongs":in_hand.position=pointer-Vector2(30,38)
        _tool(idx,in_hand)
        if held=="blot" and _pressing:
            draw_circle(in_hand.get_center(),4+18*_pressure,Color("90634266"))
    if d.get("fixed",false):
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
            solve(tr2("笔杆和邮戳都接上了。可以拿给认得这支笔的人看了。","The pencil and postmark line up. Who might know that pencil?"))
        else:note(tr2("看看红底上那一道细长的金色图案。","Look at the long gold shape on the red background."))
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
        note(prompt(),"tool" if key=="tongs" else "paper")
        return
    var tool:String=key if drag else d.get("tool","")
    if dest=="scrap" and tool=="tongs":
        d.clean=true
        _lift=1.0
        d.tool=""
        note(tr2("纸屑底下露出了一点金色。","There’s a fleck of gold under the scrap."),"tool")
    elif tool=="blot" and dest=="corner":
        if drag and _pressure<.8:
            note(tr2("水还没吸透，压半秒再松手。也可以点纸，再点碎片。","Hold for half a second, or tap the blotter and then the corner."))
            return
        d.dry=true
        d.tool=""
        note(tr2("水印还在，墨已经干了。","The ink is dry. A watermark remains."))
    elif tool=="blot" and dest=="gap":
        note(tr2("这里已经干了，水印在右边的碎片上。","This side is dry. The watermark is on the loose piece."))
    elif tool=="tape" and dest=="gap" and d.get("joined",false):
        d.fixed=true
        _roll=0.01
        d.tool=""
        note(prompt())
    elif tool=="tape":note(tr2("还没压实。先把两边的断口接好。","The tape peels back. Match the torn edges first."))
    elif key=="corner" and not drag:
        d.tool="corner"
        note(tr2("点红单缺角处，把碎片放回去。","Touch the missing corner of the flyer."))
    elif tool=="corner" and (dest in ["gap","scrap"] or (drag and (LOOSE+at-grab).distance_to(BASE+JOIN*Z)<82)):
        if d.get("turned",false):note(tr2("邮戳倒着呢。把纸转半圈。","The postmark is upside down. Give it half a turn."))
        elif not d.get("clean",false) or not d.get("dry",false):note(prompt())
        else:
            d.joined=true
            d.tool=""
            note(prompt(),"snap")
    else:note(prompt())

func prompt()->String:
    if d.get("fixed",false):return tr2("沿着胶带看，把金色的图案认出来。","Follow the tape and identify the gold shape.")
    if not d.get("clean",false):return tr2("红单的断边上粘着纸屑。用镊子夹住它。","Use the tweezers on the flake stuck to the torn edge.")
    if not d.get("dry",false):return tr2("用吸水纸轻压碎片半秒，或点纸再点碎片。","Hold the blotter for half a second or tap it, then the corner.")
    if not d.get("joined",false):return tr2("试试把两边的金线接成一笔。","Can you make the gold lines meet across the tear?")
    return tr2("用修补带固定接缝。","Apply mending tape to the seam.")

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
