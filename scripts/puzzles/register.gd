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
const Art=preload("res://scripts/campaign/campaign_art.gd")
const HAND=preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf")
const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
const TRAY_ART="res://modules/letter_office/scrap_tray.webp"
const TRAY_ORIGIN=Vector2(1003,211)
const TRAY_WIDTH=356
# Each number stays on the rail below its own opening.
const POCKETS=[Rect2(0,0,TRAY_WIDTH,185),Rect2(0,185,TRAY_WIDTH,182)]
const LABELS=[Vector2(92,163),Vector2(96,346)]
const RED=Color("78342a")
const GREEN=Color("27584d")
const PENCIL=Color("715740")
static var _mask:ImageTexture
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

# Shape the immutable card on a private CPU image, before the player
# takes the envelope. Never share the selected word, drag or rotation.
const CROP:=Rect2i(448,235,504,315)

static func prepare_paper()->bool:
    if not Art.prepare_layer(Art.LETTER_LAYERS.find("grandmother_sheet")):return false
    if not Bitmap.textures.has(TRAY_ART):
        if not Bitmap.queued(TRAY_ART):
            Bitmap.prepare_image(TRAY_ART)
            return false
        if Bitmap.preparing(TRAY_ART):return false
        _tray()
        return false
    if _mask==null:
        var path:=str(Art.get_binding("grandmother_sheet"))
        if not Bitmap.queued("%s|%s"%[path,CROP]):
            Bitmap.prepare_image(path,false,CROP,_punch)
            return false
        if Bitmap.preparing(path,CROP):return false
        _cut()
    return true

static func _tray()->Texture2D:
    if Bitmap.queued(TRAY_ART):
        var pixels:=Bitmap.take_image(TRAY_ART)
        if pixels!=null and not pixels.is_empty() and not Bitmap.textures.has(TRAY_ART):
            Bitmap.textures[TRAY_ART]=ImageTexture.create_from_image(pixels)
    return Bitmap.texture(TRAY_ART)

static func _cut()->void:
    # A direct resume may need to finish the same request on demand.
    var path:=str(Art.get_binding("grandmother_sheet"))
    var job:=Bitmap.take_prepared(path,false,CROP,_punch)
    _mask=ImageTexture.create_from_image(job.pixels)

static func _punch(raster:Image)->Image:
    raster.convert(Image.FORMAT_RGBA8)
    raster.resize(336,210,Image.INTERPOLATE_LANCZOS)
    for center:Vector2 in WINDOWS:
        for y in range(-26,27):
            for x in range(-26,27):
                var dist:=Vector2(x,y).length()
                if dist>RADIUS+1.0:continue
                var rim:=Color("ba9049") if y<0 else Color("ffea9f")
                rim.a=smoothstep(RADIUS-.75,RADIUS+.25,dist)
                raster.set_pixelv(Vector2i(center)+Vector2i(x,y),rim)
    return raster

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

func _stock(rect:Rect2,trimmed:=false,tint:=Color.WHITE)->void:
    var source:=Rect2(448,235,513,710) if trimmed else Rect2(317,93,880,1138)
    var paper:=Art.texture("grandmother_sheet")
    draw_texture_rect_region(paper,Rect2(rect.position+Vector2(2,5),rect.size),source,Color("2a160a50"))
    draw_texture_rect_region(paper,rect,source,tint)

# Reuse the Letter Office wooden tray. Keep both painted sides at their
# original width, spanning the space between them with one bay of the lining.
func _wood(wood:Texture2D,src_y:int,src_h:int,y:int,h:int)->void:
    draw_texture_rect_region(wood,Rect2(0,y,38,h),Rect2(0,src_y,38,src_h))
    # Take the lower lining from the right well to retain its softer light.
    var lining:=204 if src_y==153 else 38
    draw_texture_rect_region(wood,Rect2(38,y,TRAY_WIDTH-74,h),Rect2(lining,src_y,128,src_h))
    draw_texture_rect_region(wood,Rect2(TRAY_WIDTH-36,y,36,h),Rect2(335,src_y,36,src_h))

func _letter_tray()->void:
    var wood:=_tray()
    draw_set_transform(TRAY_ORIGIN)
    draw_texture_rect(wood,Rect2(2,7,TRAY_WIDTH,367),false,Color("361c0c44"))
    _wood(wood,0,140,0,142)
    _wood(wood,140,13,142,43)
    _wood(wood,153,116,185,121)
    if d.get("mail_route_verified",false):
        # Same size as on the desk. Slip the lower edge behind the wooden lip.
        envelope(self,Vector2(178,281),258,.70)
    _wood(wood,269,45,306,61)
    for i in 2:
        var span:=Vector2(110,34) if i==0 else Vector2(103,32)
        var paper:=Rect2(-span*.5,span)
        draw_set_transform(TRAY_ORIGIN+LABELS[i],-.023 if i==0 else .014)
        _stock(paper,false,Color("f7e7c8") if i==0 else Color("fff6db"))
        ink(paper,"№ "+str(INDEX[i]),26,RED)
        draw_set_transform(Vector2.ZERO)
        if not d.get("mail_route_verified",false):
            hot("tray"+str(i),Rect2(TRAY_ORIGIN+POCKETS[i].position,POCKETS[i].size))

func paint()->void:
    _ink_font=HAND
    if _mask==null:_cut()
    _stock(Rect2(53,28,528,553),false,Color("bb845c"))
    _stock(Rect2(60,21,522,553),false,Color("ebddbc"))
    _stock(Rect2(53,13,530,553))
    draw_line(Vector2(112,29),Vector2(112,551),Color("9e554873"),1.6,true)
    for y in [100,218,336,454]:
        draw_circle(Vector2(84,y),6,Color("784531"),true,-1,true)
        draw_arc(Vector2(68,y),16,0,PI,12,Color("b56640"),5.5,true)
    ink(Rect2(130,40,330,43),tr2("旧邮路登记簿","Route register"),28,Color("4f413c"),false)
    ink(Rect2(467,40,80,43),"04",23,PENCIL)
    draw_line(Vector2(126,86),Vector2(553,86),Color("9852388a"),1.4,true)
    _ledger()
    _stock(Rect2(614,24,356,249))
    ink(Rect2(636,44,310,36),tr2("转递索引","Forwarding index"),25,Color("4f413c"))
    for i in 4:
        var row:=Rect2(635,82+42*i,313,42)
        if int(d.get("row",-1))==i:draw_line(row.position+Vector2(8,37),row.end-Vector2(16,6),PENCIL,1.8,true)
        draw_line(row.position,Vector2(row.end.x,row.position.y),Color("93765277"),1)
        ink(Rect2(row.position,Vector2(160,42)),"OLD  "+ROUTES[i],22)
        ink(Rect2(row.position+Vector2(166,0),Vector2(141,42)),["№ 74","№ 47",tr2("暂存","Hold"),tr2("退回","Return")][i],21,RED)
        hot("row"+str(i),row)
    var env:=Rect2(1050,14,258,184)
    var moving_mail:bool=held=="mail" or d.get("mail",false)
    if not moving_mail and not d.get("mail_route_verified",false):
        envelope(self,env.get_center(),258)
        var slip:=Rect2(1074,149,210,38)
        _stock(slip,true)
        ink(slip,"OLD  "+str(d.word) if d.has("word") else tr2("退件   /   OLD …","RETURN   /   OLD …"),20,RED)
    if not d.get("mail_route_verified",false):hot("mail",env,true)
    _letter_tray()
    for i in 2:
        var tab:=Rect2(625+176*i,281,155,51)
        draw_texture_rect(Stock.CONTROL_PAPER,tab,false,Stock.STOCK_TINT)
        ink(tab,[tr2("翻转","Turn over"),tr2("抄写","Copy")][i],22)
        hot(["turn","copy"][i],tab)
    var a:=_pos()
    var flip:=bool(d.get("reverse",false))
    draw_set_transform(a+CARD*.5,PI if flip else 0.0)
    draw_texture(_mask,-CARD*.5+Vector2(4,9)*(1 if held=="card" or held.begins_with("hole") else .4),Color(.19,.1,.05,.31))
    draw_texture(_mask,-CARD*.5,Color("ffdf8e"))
    draw_line(Vector2(-168,-104),Vector2(168,-104),Color("ffedac"),1.4)
    # The fold travels with the stencil and stops at the punched edge.
    var fold:=Vector2(-52,-104)
    var slope:=Vector2(7.0/208.0,1)
    var hole_y:float=WINDOWS[1].y-CARD.y*.5
    for section:Vector2 in [Vector2(-104,hole_y-RADIUS-1),Vector2(hole_y+RADIUS+1,104)]:
        var start:=fold+slope*(section.x-fold.y)
        var end:=fold+slope*(section.y-fold.y)
        draw_line(start,end,Color("845d2427"),2.0,true)
        draw_line(start+Vector2.RIGHT,end+Vector2.RIGHT,Color("fffce751"),1.5,true)
    draw_set_transform(Vector2.ZERO)
    hot("card",Rect2(a,CARD),true)
    var exposed:=sample(a,flip)
    for i in 4:
        var centre:=a+_hole(i)
        if exposed[i]!="·":
            # Mark every fully visible character, including false starts.
            draw_arc(centre,RADIUS+1.5,0,TAU,40,Color("28584dcc"),2.2,true)
        hot("hole"+str(i),Rect2(centre-Vector2.ONE*24,Vector2.ONE*48),true)

    if _showing_hint and not _aligned() and not _ready_word() and held.is_empty():
        pencil_loop(a+_hole(0),Vector2(32,31))
        if _stage>=3:
            # The P can already be under the first hole on a reversed card.
            if (a+_hole(0)).distance_to(MARKS[0])>48:
                pencil_loop(MARKS[0],Vector2(23,24))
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
        note(tr2("点簿上的字母，最左边的孔会对准它。","Tap a letter to line up the leftmost hole."))
    elif key=="turn":
        var here:=_pos()
        d.reverse=not d.get("reverse",false)
        _place(here)
    elif key=="copy" or key.begins_with("hole"):
        var letters:=sample(_pos(),d.get("reverse",false))
        if letters.contains("·"):
            d.selected=true
            note(prompt())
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
        elif to=="tray0":note(tr2("这格是 74。再看看索引上，哪个数字在前？","This tray says 74. Which digit came first in the index?"),"wood")
        elif to!="tray1":note(tr2("核对索引末尾的格号。","Check the tray number in the index."),"wood")
        else:
            d.mail=false
            d.mail_route_verified=true
            solve(tr2("OLD PIER · 47 号格","OLD PIER · Tray 47"))

func prompt()->String:
    if _aligned() and not _ready_word():return tr2("从左往右读这四个字母，去索引里找地名。","Read left to right. Which name in the index fits?")
    if not _ready_word():
        var reading:=sample(_pos(),d.get("reverse",false))
        if reading!="····":
            return tr2("孔里读到 %s。挪挪黄纸，试试让四个字母都露出来。","%s through the holes. Can you bring all four letters into view?")%reading
        return tr2("退件上只剩 OLD …，黄纸上的四个孔能补齐地名吗？","Only OLD … is left on the return. Can the four holes reveal the rest?")
    var row:=int(d.get("row",-1))
    if row in [0,2,3]:
        return tr2("索引里是 %s，退件上是 %s。拼法不同。","The spelling differs. The index says %s, the return says %s.")%[ROUTES[row],d.word]
    if int(d.get("row",-1))!=1:return tr2("接在 OLD 后面，查查索引。","Add the letters to OLD and check the index.")
    return tr2("把退件放进同号的格口。","Put the return in the matching tray.")

func hints()->Array:
    if _aligned() and not _ready_word():
        return [tr2("四个孔里的字母就接在 OLD 后面。","The letters in the holes go after OLD."),tr2("点「抄写」记在退件上，也可以直接在索引里点地名。","Use Copy to write on the return or select the name directly in the index."),tr2("四个孔读作 PIER。在索引里找 OLD PIER。","The holes read PIER. Find OLD PIER in the index.")]
    if not _ready_word():return [tr2("左边第一个孔对着地名的首字母。","The leftmost hole frames the first letter after OLD."),tr2("试试 M、P、F、H。四个孔都要对准。","Try M, P, F or H. Check all four holes."),tr2("把最左孔对准簿子左半边的 P。其余三孔若偏了，翻面再对准这个 P。","Line up the leftmost hole with the P on the left. If the others miss, turn over and try that P again.")]
    if int(d.get("row",-1))!=1:
        return [tr2("索引里有四个 OLD，只有一个后半截也对得上。","All four start with OLD. Only one ending fits."),tr2("对照索引左栏。","Compare the left column."),tr2("在索引里点 OLD PIER。","Select OLD PIER in the index.")]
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
    _stock(slip,true)
    ink(slip,"OLD   "+str(d.get("word","…")),22,RED)
