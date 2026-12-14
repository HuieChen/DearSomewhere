extends "res://scripts/puzzles/leaf.gd"
## Public forwarding index. The slip has four cut-outs in its alpha channel.
const Rules=preload("res://scripts/campaign/postal_reconciliation_rules.gd")
# Carbon copy of the carrier's working book. Coordinates are physical ink centres.
# A letter fits only if its full ink area is inside the aperture. No answer magnet.
const INK="PIERMI7P4E8JF37DL5MG1O4T6SIP2MRE0K8F9AL3Q57VBO"
const MARKS=[
    Vector2(215,294),Vector2(286,376),Vector2(373,252),Vector2(458,311),Vector2(165,144),
    Vector2(236,226),Vector2(315,448),Vector2(386,530),Vector2(490,136),Vector2(261,169),
    Vector2(299,510),Vector2(309,266),Vector2(343,186),Vector2(362,394),Vector2(443,254),
    Vector2(216,501),Vector2(514,531),Vector2(485,419),Vector2(149,250),Vector2(149,390),
    Vector2(212,434),Vector2(432,144),Vector2(487,360),Vector2(530,453),Vector2(424,451),
    Vector2(530,184),Vector2(413,367),Vector2(360,480),Vector2(527,299),Vector2(264,465),
    Vector2(288,315),Vector2(226,355),Vector2(341,128),Vector2(166,460),Vector2(479,205),
    Vector2(447,521),Vector2(395,195),Vector2(473,474),Vector2(354,320),Vector2(165,319),
    Vector2(218,123),Vector2(157,521),Vector2(403,301),Vector2(169,199),Vector2(514,247),
    Vector2(533,394)
]
const WINDOWS=[Vector2(45,82),Vector2(116,164),Vector2(203,40),Vector2(288,99)]
const CARD=Vector2(336,210)
const START=Vector2(626,345)
const RADIUS=24.0
const TOLERANCE=11.0
const ROUTES=["MILL","PIER","FARM","HILL"]
const INDEX=[74,Rules.FORWARDING_REFERENCE,0,-1]
const RED=Color("87342b")
const GREEN=Color("27584d")
const PENCIL=Color("715740")
var _mask:ImageTexture
var _moving:=Vector2.INF

static func aperture(i:int,turned:bool)->Vector2:
    return CARD-WINDOWS[3-i] if turned else WINDOWS[i]

static func sample(at:Vector2,turned:bool=false)->String:
    var reading:=""
    for i in 4:
        var mid:=at+aperture(i,turned)
        var unit:="·"
        for j in MARKS.size():
            if mid.distance_squared_to(MARKS[j])<=TOLERANCE*TOLERANCE:
                unit=INK[j]
                break
        reading+=unit
    return reading

func shadow_enabled()->bool:return false

func _pos()->Vector2:
    if _moving.is_finite():return _moving
    # Preserve a genuinely transcribed, pre-revision leaf without keeping grid offsets.
    if not d.has("pattern") and d.get("word","")=="PIER":return MARKS[0]-WINDOWS[0]
    return Vector2(float(d.get("x",START.x)),float(d.get("y",START.y)))

func _aligned()->bool:
    return sample(_pos(),d.get("reverse",false))=="PIER"

func _ready_word()->bool:
    return _aligned() and d.get("word","")=="PIER"

func _hole(i:int)->Vector2:
    return aperture(i,d.get("reverse",false))

func _cut()->void:
    var raster:=Image.create(336,210,false,Image.FORMAT_RGBA8)
    raster.fill(Color("f0ce70"))
    var grain:=FibreLayer.MASK.get_image()
    if grain.is_compressed():grain.decompress()
    grain.convert(Image.FORMAT_RGBA8)
    raster.blend_rect(grain,Rect2i(30,60,336,210),Vector2i.ZERO)
    for center:Vector2 in WINDOWS:
        for y in range(-26,27):
            for x in range(-26,27):
                var dist:=Vector2(x,y).length()
                if dist>RADIUS+1.0:continue
                var rim:=Color("ba9049") if y<0 else Color("ffea9f")
                rim.a=smoothstep(RADIUS-.75,RADIUS+.25,dist)
                raster.set_pixelv(Vector2i(center)+Vector2i(x,y),rim)
    _mask=ImageTexture.create_from_image(raster)

func _ledger()->void:
    # Loose runs, crossings and the paler ink of old entries. Every mark, including
    # the four that form the route, uses the same mix of nib sizes and angles.
    for i in 9:
        var y:=126.0+i*48
        draw_line(Vector2(112,y+14),Vector2(557,y+10),Color("72634825"),1.2,true)
    for i in MARKS.size():
        var mid:Vector2=MARKS[i]
        var shade:Color=[Color("4d413a"),Color("33333a"),Color("73503d"),Color("524034"),Color("344345")][(i*13+5)%5]
        # A paper lip casts a soft shadow on half-hidden strokes. It reacts
        # to every aperture equally, including all the false starts.
        var distance:=INF
        for aperture_no in 4:
            distance=minf(distance,mid.distance_to(_pos()+_hole(aperture_no)))
        var fringe:=smoothstep(TOLERANCE,RADIUS,distance)*(1.0-smoothstep(RADIUS,RADIUS+19.0,distance))
        shade.a*=1.0-.54*fringe
        draw_set_transform(mid,.17*sin(i*23.16+.54))
        if fringe>.05:
            for delta in [-1.6,1.6]:
                ink(Rect2(-21+delta,-20,42,40),INK[i],28+(i*17)%5,Color(shade,.19*fringe))
        if i%6==4 or i%7==1:
            draw_line(Vector2(-14,14),Vector2(16,12),Color("755c4050"),1.7,true)
        ink(Rect2(-21,-20,42,40),INK[i],28+(i*17)%5,shade)
        draw_set_transform(Vector2.ZERO)
        if d.get("selected",false):hot("mark"+str(i),Rect2(mid-Vector2(25,25),Vector2(50,50)))
    for i in MARKS.size():
        var a:Vector2=MARKS[i]
        var b:Vector2=MARKS[(i*7+3)%MARKS.size()]
        if a.distance_to(b)<100 and a.distance_to(b)>55:
            var u:=(b-a).normalized()
            draw_line(a+u*21,b-u*22,Color("70513b66"),1.9,true)

func paint()->void:
    if _mask==null:_cut()
    sheet(Rect2(45,23,540,560),Color("8e4e36"))
    for n in 3:sheet(Rect2(73-n*3,29+n*2,501,535),Color("f9ecca"))
    draw_line(Vector2(111,36),Vector2(111,568),Color("bc765f"),2)
    for y in [100,218,336,454]:
        draw_circle(Vector2(89,y),10,Color("9d663f"))
        draw_circle(Vector2(89,y),7,Color("493827"))
        draw_line(Vector2(50,y),Vector2(88,y),Color("65594a"),6,true)
        draw_line(Vector2(50,y-1),Vector2(88,y-1),Color("d8c6a2"),2,true)
    ink(Rect2(126,43,427,44),tr2("旧邮路登记簿   /   04","ROUTE REGISTER   /   04"),28,GREEN)

    _ledger()
    sheet(Rect2(625,33,332,230),Color("f7e5bf"))
    ink(Rect2(636,44,310,36),tr2("转递索引","FORWARDING INDEX"),24,GREEN)
    for i in 4:
        var row:=Rect2(635,82+42*i,313,42)
        if int(d.get("row",-1))==i:draw_line(row.position+Vector2(8,37),row.end-Vector2(16,6),PENCIL,1.8,true)
        draw_line(row.position,Vector2(row.end.x,row.position.y),Color("93765277"),1)
        ink(Rect2(row.position,Vector2(160,42)),"OLD  "+ROUTES[i],21)
        ink(Rect2(row.position+Vector2(166,0),Vector2(141,42)),["№ 74","№ 47",tr2("暂存","Hold"),tr2("退回","Return")][i],21,RED)
        hot("row"+str(i),row)
    var env:=Rect2(1050,14,258,184)
    var moving_mail:bool=held=="mail" or d.get("mail",false)
    if not moving_mail and not d.get("mail_route_verified",false):
        envelope(self,env.get_center(),258)
        var slip:=Rect2(1074,149,210,38)
        sheet(slip)
        ink(slip,"OLD  "+str(d.word) if d.has("word") else tr2("退件   /   OLD …","RETURN   /   OLD …"),20,RED)
    if not d.get("mail_route_verified",false):hot("mail",env,true)
    for i in 2:
        var tray:=Rect2(1015,232+i*174,333,143)
        sheet(tray,Color("8e5b3d"))
        draw_rect(tray.grow(-9),Color("5c3928"))
        draw_rect(Rect2(tray.position+Vector2(15,20),Vector2(303,95)),Color("af7952"))
        if i==1 and d.get("mail_route_verified",false):
            envelope(self,tray.position+Vector2(165,73),258,.62)
        var band:=Rect2(tray.position+Vector2(0,82),Vector2(333,61))
        sheet(band,Color("c58b5d"))
        sheet(band.grow_individual(-71,-7,-71,-6))
        ink(band,"№  "+str([74,47][i]),27)
        hot("tray"+str(i),tray)
    for i in 2:
        var tab:=Rect2(625+176*i,274,155,53)
        sheet(tab,Color("e6cc9e"))
        ink(tab,[tr2("翻转","Turn over"),tr2("抄写","Copy")][i],22)
        hot(["turn","copy"][i],tab)
    var a:=_pos()
    var flip:=bool(d.get("reverse",false))
    draw_set_transform(a+CARD*.5,PI if flip else 0.0)
    draw_texture(_mask,-CARD*.5+Vector2(4,9)*(1 if held!="" else .4),Color(.19,.1,.05,.31))
    draw_texture(_mask,-CARD*.5)
    draw_line(Vector2(-168,-104),Vector2(168,-104),Color("ffedac"),1.4)
    draw_line(Vector2(-52,-104),Vector2(-45,104),Color("845d2427"),2.0,true)
    draw_line(Vector2(-51,-104),Vector2(-44,104),Color("fffce751"),1.5,true)
    draw_set_transform(Vector2.ZERO)
    hot("card",Rect2(a,CARD),true)
    var exposed:=sample(a,flip)
    for i in 4:
        var centre:=a+_hole(i)
        if exposed[i]!="·":
            # Mark every fully visible character, including false starts.
            draw_arc(centre,RADIUS+1.5,0,TAU,40,Color("30564bc9"),2.6,true)
        hot("hole"+str(i),Rect2(centre-Vector2.ONE*24,Vector2.ONE*48),true)

    if moving_mail:_moving_return()

func preview(key:String,at:Vector2)->void:
    if key=="":_moving=Vector2.INF
    elif key!="mail":
        _moving=Vector2.INF
        _moving=(_pos()+at-grab).clamp(Vector2(10,9),Vector2(636,385))

func _place(p:Vector2)->void:
    _moving=Vector2.INF
    p=p.clamp(Vector2(10,9),Vector2(636,385))
    # Settle near any letter under the leftmost hole, equally for false starts.
    var first:=p+_hole(0)
    for center:Vector2 in MARKS:
        if first.distance_to(center)<=TOLERANCE:
            p=(center-_hole(0)).clamp(Vector2(10,9),Vector2(636,385))
            break
    d.pattern=2
    d.x=p.x
    d.y=p.y
    # A nudge that settles on the same four letters doesn't invalidate the
    # transcription or the player's lookup. A different reading still does.
    if not d.has("word") or sample(p,d.get("reverse",false))!=d.word:
        d.erase("word")
        d.erase("row")
        d.erase("mail")
    d.selected=false
    note(prompt(),"snap" if _aligned() else "paper")

func act(key:String,at:Vector2,drag:bool)->void:
    if drag and key!="mail":
        _place(_pos())
    elif key.begins_with("mark"):
        _place(MARKS[int(key.substr(4))]-_hole(0))
    elif key=="card":
        d.selected=true
        note(tr2("点簿上的一笔，让最左边的孔落在那儿。","Choose an entry to put under the leftmost hole."))
    elif key=="turn":
        var here:=_pos()
        d.reverse=not d.get("reverse",false)
        _place(here)
    elif key=="copy" or key.begins_with("hole"):
        var letters:=sample(_pos(),d.get("reverse",false))
        if letters.contains("·"):
            d.selected=true
            note(tr2("把孔对准字母。","Line up the windows with the letters."))
            return
        d.word=letters
        note(prompt())
    elif key.begins_with("row"):
        # Reading the four holes and looking up that route is already a
        # transcription. Keep the separate Copy action for note-first play.
        if _aligned() and not _ready_word():
            d.word=sample(_pos(),d.get("reverse",false))
        d.row=int(key.substr(3))
        if d.row!=1:d.erase("mail")
        note(prompt(),"tool" if _ready_word() else "paper")
    elif key=="mail" and not drag:
        d.mail=not d.get("mail",false)
        note(prompt())
    elif key.begins_with("tray") or key=="mail":
        var to:=target(at) if drag else key
        if not _ready_word() or int(d.get("row",-1))!=1:note(prompt())
        elif not drag and not d.get("mail",false):note(tr2("先拿起退件。","Pick up the return first."))
        elif to!="tray1":note(tr2("核对索引末尾的格号。","Check the tray number in the index."),"wood")
        else:
            d.mail=false
            d.mail_route_verified=true
            solve(tr2("转递 47 已查到。还要核对迁出日期。","Record 47 found. Check the move date next."))

func prompt()->String:
    if _aligned() and not _ready_word():return tr2("四个孔都对上了。从左往右读，接在 OLD 后面，点索引里对应的一行。","All four letters fit. Read left to right, add them after OLD and pick the matching index entry.")
    if not _ready_word():return tr2("退件上只剩 OLD。让黄纸的四个孔各露出一个完整的字，沿纸从左往右读。","Only OLD remains. Move the yellow paper until each hole frames a whole letter. Read left to right.")
    if int(d.get("row",-1)) in [0,2,3]:return tr2("这一行和退件上的字母不同。保留抄好的字，换一行试试。","That line differs from the return. Keep the copied letters and try another entry.")
    if int(d.get("row",-1))!=1:return tr2("把抄下的四个字母和 OLD 拼起来，在索引里核对。","Add the four letters to OLD and check the index.")
    return tr2("把退件放进对应编号的格口。","Put the return in the numbered tray shown in the index.")

func hints()->Array:
    if _aligned() and not _ready_word():
        return [tr2("别再挪黄纸了。四个孔里的字就是地名的后半截。","Leave the paper there. The holes show the second half of the name."),tr2("点「抄写」记在退件上，也可以直接在索引里点地名。","Use Copy to write on the return or select the name directly in the index."),tr2("四个孔读作 PIER。在索引里找 OLD PIER。","The holes read PIER. Find OLD PIER in the index.")]
    if not _ready_word():return [tr2("先找索引里几个地名共有的开头。","Which part of the four names is still on the envelope?"),tr2("分别试试 M、P、F、H 作首字母。另三个孔也得对上。","Try M, P, F or H on the left. Check the other three holes, too."),tr2("让第二个孔低于第一个，再找簿子左半边的 P。","Keep the second hole lower than the first. Try a P on the left of the page.")]
    if int(d.get("row",-1))!=1:
        return [tr2("原信上的 OLD 还读得清。","OLD is still legible on the return."),tr2("对照索引左栏。","Compare the left column."),tr2("在索引里点 OLD PIER。","Select OLD PIER in the index.")]
    return [tr2("旧线名旁还有一串数字。","There’s a number beside the route."),tr2("格口和索引用同一套编号。","Match the tray number to that line."),tr2("拿起退件，放进 47 号格口。","Put the return in tray 47.")]

func assist()->void:
    if not _aligned():
        d.reverse=false
        _place(MARKS[0]-WINDOWS[0])
    elif not _ready_word():act("copy",Vector2.ZERO,false)
    elif int(d.get("row",-1))!=1:act("row1",Vector2.ZERO,false)
    else:
        d.mail=true
        act("tray1",Vector2.ZERO,false)


func _moving_return()->void:
    var mid:=Vector2(1179,106)
    if held=="mail":mid+=pointer-grab
    envelope(self,mid,258)
    var slip:=Rect2(mid+Vector2(-105,43),Vector2(210,38))
    sheet(slip)
    ink(slip,"OLD   "+str(d.get("word","…")),22,RED)
