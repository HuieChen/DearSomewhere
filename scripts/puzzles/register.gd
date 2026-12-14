extends "res://scripts/puzzles/leaf.gd"
## Public forwarding index. The slip has four cut-outs in its alpha channel.
const Rules=preload("res://scripts/campaign/postal_reconciliation_rules.gd")
const GRID=["LFQOM","JPBDR","NAIES","VMTOH","GUCKY"]
const WINDOWS=[Vector2i(0,0),Vector2i(1,1),Vector2i(2,1),Vector2i(3,0)]
const FIRST=Vector2(195,165)
const CELL=78.0
const CARD=Vector2(336,210)
const START=Vector2(626,345)
const OFFSET=Vector2(51,67)
const ROUTES=["MILL","PIER","FARM","HILL"]
const INDEX=[74,Rules.FORWARDING_REFERENCE,0,-1]
const RED=Color("87342b")
const GREEN=Color("27584d")
const PENCIL=Color("715740")
var _mask:ImageTexture
var _moving:=Vector2.INF

static func read_grid(origin:Vector2i,reverse:bool=false)->String:
    var result:=""
    for slot:Vector2i in WINDOWS:
        var p:=origin+(Vector2i(3,1)-slot if reverse else slot)
        result+=GRID[p.y][p.x] if p.x in range(5) and p.y in range(5) else "·"
    return result

func shadow_enabled()->bool:return false

func _pos()->Vector2:
    if _moving.is_finite():return _moving
    return Vector2(float(d.get("x",START.x)),float(d.get("y",START.y)))

func _origin()->Vector2i:
    return Vector2i(((_pos()+OFFSET-FIRST)/CELL).round())

func _aligned()->bool:
    return not d.get("reverse",false) and (_pos()+OFFSET-FIRST-Vector2.ONE*CELL).length()<=16.0

func _ready_word()->bool:
    return _aligned() and d.get("word","")=="PIER"

func _hole(i:int)->Vector2:
    var point:=OFFSET+Vector2(WINDOWS[i])*CELL
    return CARD-point if d.get("reverse",false) else point

func _cut()->void:
    var raster:=Image.create(336,210,false,Image.FORMAT_RGBA8)
    raster.fill(Color("e2bb80"))
    var grain:=FibreLayer.MASK.get_image()
    if grain.is_compressed():grain.decompress()
    grain.convert(Image.FORMAT_RGBA8)
    raster.blend_rect(grain,Rect2i(30,60,336,210),Vector2i.ZERO)
    for i in 4:
        var p:Vector2i=Vector2i(OFFSET)+WINDOWS[i]*78
        for y in range(-32,33):
            for x in range(-32,33):
                var inside:=x*x+y*y<=27*27
                if i==1:inside=absi(x)<=25 and absi(y)<=25
                if i==2:inside=Vector2(maxi(0,absi(x)-15),maxi(0,absi(y)-15)).length()<=11
                if i==3:inside=y<=26 and absi(x)*1.7<=y+31
                if inside:raster.set_pixelv(p+Vector2i(x,y),Color.TRANSPARENT)
    for y in 14:
        for x in range(-14,15):
            if x*x+y*y<185:raster.set_pixel(25+x,y,Color.TRANSPARENT)
            if absi(x)<14-y:raster.set_pixel(310+x,y,Color.TRANSPARENT)
    _mask=ImageTexture.create_from_image(raster)

func _marks(at:Vector2,back:bool)->void:
    var c:=at+Vector2(25,0)
    var t:=at+Vector2(310,0)
    draw_arc(c,19,PI if back else 0.0,TAU if back else PI,32,RED,4,true)
    var v:=-19 if back else 19
    draw_polyline([t+Vector2(-19,0),t+Vector2(0,v),t+Vector2(19,0)],RED,4,true)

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
    ink(Rect2(135,88,399,28),"S O L M E R E     ·     P O S T",17,PENCIL)
    for row in 5:
        for col in 5:
            var center:=FIRST+Vector2(col,row)*CELL
            var cell:=Rect2(center-Vector2.ONE*39,Vector2.ONE*78)
            draw_rect(cell,Color("765b4444"),false,1.3)
            ink(cell,GRID[row][col],33)
            if d.get("selected",false):hot("cell"+str(row*5+col),cell)
    _marks(FIRST+Vector2.ONE*CELL-OFFSET,true)
    ink(Rect2(117,520,432,39),tr2("按孔号抄录    1  —  2  —  3  —  4","Copy in order    1  —  2  —  3  —  4"),21,PENCIL)
    sheet(Rect2(625,33,332,230),Color("faebcb"))
    ink(Rect2(636,44,310,36),tr2("转递索引","FORWARDING INDEX"),24,GREEN)
    for i in 4:
        var row:=Rect2(635,82+42*i,313,42)
        if int(d.get("row",-1))==i:draw_rect(row,Color("a8c9b2"))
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
        ink(slip,tr2("退件   /   OLD …","RETURN   /   OLD …"),20,RED)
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
    _marks(-CARD*.5,false)
    ink(Rect2(-120,-103,240,31),"OLD   "+str(d.get("word","_ _ _ _")),22,RED)
    for i in 4:
        var q:=OFFSET+Vector2(WINDOWS[i])*CELL-CARD*.5
        ink(Rect2(q+Vector2(-17,29 if i==0 or i==3 else -55),Vector2(34,27)),str(i+1),19,RED)
    ink(Rect2(-157,73,315,30),tr2("校核片   /   转递","FORWARDING KEY"),17,PENCIL)
    draw_set_transform(Vector2.ZERO)
    hot("card",Rect2(a,CARD),true)
    for i in 4:hot("hole"+str(i),Rect2(a+_hole(i)-Vector2.ONE*30,Vector2.ONE*60),true)

    if moving_mail:_moving_return()

func preview(key:String,at:Vector2)->void:
    if key=="":_moving=Vector2.INF
    elif key!="mail":
        _moving=Vector2.INF
        _moving=(_pos()+at-grab).clamp(Vector2(10,9),Vector2(636,385))

func _place(p:Vector2)->void:
    _moving=Vector2.INF
    # Centre nearby windows on print. Never pull a distant sheet to the answer.
    var center:=FIRST-OFFSET+((p+OFFSET-FIRST)/CELL).round()*CELL
    if center.distance_to(p)<=20.0:p=center
    d.x=p.x
    d.y=p.y
    d.erase("word")
    d.erase("row")
    d.erase("mail")
    d.selected=false
    note(tr2("两处红印接上了。","Both red marks meet.") if _aligned() else prompt())

func act(key:String,at:Vector2,drag:bool)->void:
    if drag and key!="mail":
        _place(_pos())
    elif key.begins_with("cell"):
        var i:=int(key.substr(4))
        _place((FIRST+Vector2(i%5,floori(i/5.0))*CELL-OFFSET).clamp(Vector2(10,9),Vector2(636,385)))
    elif key=="card":
        d.selected=true
        note(tr2("点账页上一格，把第一个孔放在那儿。","Choose a square for the first window."))
    elif key=="turn":
        d.reverse=not d.get("reverse",false)
        _place(_pos())
    elif key=="copy" or key.begins_with("hole"):
        var origin:=_origin()
        if (_pos()+OFFSET-FIRST-Vector2(origin)*CELL).length()>16 or read_grid(origin).contains("·"):
            d.selected=true
            note(tr2("有孔没落在字上。拖动纸片，或点一个起始格。","A window misses the type. Drag the paper or pick the first square."))
            return
        d.word=read_grid(origin,d.get("reverse",false))
        note(prompt() if _ready_word() else tr2("抄下的字没有对上索引，看看两处红印。","No entry matches. Check the two red marks."))
    elif key.begins_with("row"):
        d.row=int(key.substr(3))
        if d.row!=1:d.erase("mail")
        note(prompt() if _ready_word() and int(d.row)==1 else tr2("对照校核片上的旧线名，再选这一行。","Compare this line with the letters on the key."))
    elif key=="mail" and not drag:
        d.mail=not d.get("mail",false)
        note(prompt())
    elif key.begins_with("tray") or key=="mail":
        var to:=target(at) if drag else key
        if not _ready_word() or int(d.get("row",-1))!=1:note(prompt())
        elif not drag and not d.get("mail",false):note(tr2("先拿起退件。","Pick up the return first."))
        elif to!="tray1":note(tr2("再看一眼索引的末尾。换个格口就行。","Check the end of the index line and try another tray."),"wood")
        else:
            d.mail=false
            d.mail_route_verified=true
            solve(tr2("转递 47 已查到。还要核对迁出日期。","Record 47 found. Check the move date next."))

func prompt()->String:
    if not _aligned():return tr2("退件只剩 OLD。拿起四孔纸，找出后面的字母。","Only OLD is legible. Use the four windows to recover the letters.")
    if not _ready_word():return tr2("按孔号读字，点孔或「抄写」记下。","Read in number order. Touch a window or Copy to take an impression.")
    if int(d.get("row",-1))!=1:return tr2("在转递索引里找到抄下的旧线名。","Find the copied name in the forwarding index.")
    return tr2("把退件放进对应编号的格口。","Put the return in the numbered tray shown in the index.")

func hints()->Array:
    if not _aligned():return [tr2("纸上有半圈红印。","Find the red half-circle."),tr2("把半圈和菱形都接上。","Join both the circle and diamond."),tr2("第一孔放在第二行第二格，数字朝上。","Place window 1 on row 2, column 2. Keep the numbers upright.")]
    if _ready_word():
        if int(d.get("row",-1))!=1:
            return [tr2("原信上的 OLD 还读得清。","OLD is still legible on the return."),tr2("把抄下的四个字母接在 OLD 后面。","Add the four letters after OLD."),tr2("在索引里点 OLD PIER。","Select OLD PIER in the index.")]
        return [tr2("旧线名旁还有一串数字。","There’s a number beside the route."),tr2("格口和索引用同一套编号。","Match the tray number to that line."),tr2("拿起退件，放进 47 号格口。","Put the return in tray 47.")]
    return [tr2("四个窗旁有小数字。","There are tiny numerals by the windows."),tr2("顺着 1 到 4 读，不能横着读。","Follow 1 to 4, not left to right."),tr2("抄下 PIER，选 OLD PIER，拿起退件放到 47。","Copy PIER, select OLD PIER and move the return to 47.")]

func assist()->void:
    if not _aligned():
        d.reverse=false
        _place(FIRST+Vector2.ONE*CELL-OFFSET)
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
