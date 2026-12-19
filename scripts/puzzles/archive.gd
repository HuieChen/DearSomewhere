extends "res://scripts/puzzles/leaf.gd"
## Maya's bookshop. The page, the book jacket and the two torn halves can
## be investigated in any order. Only filing requires all three proofs.
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const Fibres = preload("res://scripts/ui/paper_fibre.gd")
const RECORDS = preload("res://data/campaign/inspection_pages.json")
const ROOM := "res://assets/authoring/coastal_shop_interiors_20261206/bookstore.webp"
const VIEWS := ["counter", "shelf", "bind"]
const CROP := [Rect2(10,682,531,325), Rect2(1478,295,531,325), Rect2(1105,533,531,325)]
const CODES := ["B-21", "B-27", "B-72", "D-27", "B-17"]
const CLOTH := [Color("aa5140"), Color("d9ac73"), Color("67827a"), Color("936d51"), Color("737a46")]
const SEAL := Color("993e29")
const TEAL := Color("31544d")
const FOIL := Color("f1c472")
const RULE := Color("79573e72")
const EDGE := Color("4e2c2266")
const DARK := Color("402c21")
const TICKET := Vector2(174,142)
const RELIEF := [
    [0,62, 2,1, 21,1, 31,5, 34,13, 32,21, 22,28, 3,29, 26,29, 36,35, 38,47, 33,56, 22,61, 0,62],
    [54,33, 82,32],
    [102,15, 108,5, 117,1, 131,2, 138,9, 138,19, 132,30, 101,60, 140,59],
    [158,3, 199,1, 184,27, 171,62],
    [167,33, 193,31]
]
var _preview_angle := -1.0
var _held_half := ""
var _offset := Vector2.ZERO
var _motion := ""
var _from := 0.0
var _ease := 1.0
var _tween:Tween
var room_image:Texture2D

func room_detail()->Texture2D:
    # All three crops are above the cat's floor patch. Reuse the room
    # already on screen. Standalone inspections can still open from cold.
    if room_image==null:room_image=Bitmap.texture(ROOM)
    return room_image

func _animate(key:String,from:float=0.0) -> void:
    if is_instance_valid(_tween):_tween.kill()
    _motion=key
    _from=from
    _ease=0.0
    _tween=create_tween()
    _tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    _tween.tween_method(_progress,0.0,1.0,.29 if key in ["peel","unfold"] else .18)

func _progress(value:float) -> void:
    _ease=value
    queue_redraw()

func _drag_point(key:String,origin:Vector2,span:Vector2) -> Vector2:
    if held!=key:return origin
    return (origin+_offset).clamp(Vector2(10,10),Vector2(1390,600)-span)


func _view() -> String:
    return d.get("view","counter")

func _book() -> int:
    return clampi(int(d.get("book",-1)),-1,4)

func _joined() -> bool:
    return d.get("l",false) and d.get("r",false) and d.get("set_l",false) and d.get("set_r",false) and not _back("l") and not _back("r")

func _record() -> String:
    var printed: Array = RECORDS.data["maya_fracture:0"].pages[0].ink
    return tr2(printed[0],printed[1])

func _book_move() -> String:
    if d.get("l",false) and d.get("voucher",false):return ""
    if _book()!=1:return "book1"
    if not d.get("peeled",false):return "peel"
    if not d.get("open",false):return "open"
    if not d.get("l",false):return "left"
    return "voucher"

func _bench_move() -> String:
    if not d.get("l",false) or not d.get("r",false):return ""
    for half:String in ["l","r"]:
        if not d.get("set_"+half,false):
            return "turn_"+half if _back(half) else half
    return ""

func _next_move() -> String:
    # Finish a discovery in hand before sending the player across the shop.
    # A book number found on the cover still needs independent ledger evidence.
    var book_move := _book_move()
    var bench_move := _bench_move()
    if _view()=="bind":
        if _book()==1 and book_move!="":return book_move
        if bench_move!="":return bench_move
    if d.get("l",false) and not d.get("r",false):return "stub"
    if not d.get("read",false):return "lamp"
    if not d.get("r",false):return "stub"
    if book_move!="":return book_move
    if bench_move!="":return bench_move
    if int(d.get("fold",0))<2:return "unfold"
    if d.get("show","")!="late":return "late"
    if not d.get("filed",false):return "file"
    return "seal"

func prompt() -> String:
    match _next_move():
        "lamp":
            if d.get("peeled",false) or d.get("l",false) or d.get("voucher",false):
                return tr2("斜照柜台账页。压痕里的书号和这本书一样吗？","Tilt the counter lamp. Does the imprint match the book number?")
            return tr2("Maya 那本节目单的书号擦掉了。灯下还能看见压痕。","The number for Maya’s programme is gone. The lamplight catches an impression.")
        "stub":return tr2("柜台账本里夹着半张回执。","Half a receipt is in the counter ledger.")
        "peel":return tr2("书皮翘起了一角，底下好像还有一张标签。","There’s another label peeking out under the loose corner.")
        "open":
            if d.get("read",false):return tr2("编号对上了。这本书的封底怎么这么厚？","The number matches. Why is the back cover so thick?")
            return tr2("翻开装订台上的书，看看封底。","Open the book on the bench and check the back cover.")
        "book1":return tr2("对照入库编号，看看书架上的书脊。","Look for the ledger number on the book spines.")
        "left":
            if not d.get("voucher",false):return tr2("看看封底里夹着什么。","Check the pockets inside the back cover.")
            return tr2("装订台上，书的封底还夹着半张回执。","There’s still a torn stub inside the book on the bench.")
        "voucher":return tr2("封底的纸袋里还露着一张凭单。","A slip sticks out of the back pocket.")
        "turn_l","turn_r":return tr2("装订台上的残票，背面也印了东西。","There’s ink on the back of a stub on the binding bench.")
        "l","r":return tr2("装订台的纸夹下，两半红印能合成一个圆吗？","Do the two halves of the seal make a circle under the clips on the bench?")
        "unfold":
            if int(d.get("fold",0))==1:return tr2("还有一道折痕，场次会不会藏在下面？","One fold left. Is the show time tucked underneath?")
            return tr2("柜台灯旁的凭单折得这么小，里面写了什么？","The slip by the counter lamp is folded up tight. What’s inside?")
        "late":return tr2("那天有两场演出。凭单对应柜台账本上的哪一行？","Two shows that night. Which entry in the counter ledger matches the slip?")
        "file":return tr2("把凭单放进柜台的资料袋，和回执收在一起。","File the slip with the receipt in the pocket at the counter.")
    return tr2("在柜台压下核验章，收好节目单。","Stamp the file at the counter to keep the programme.")

func hints() -> Array:
    var move := _next_move()
    if move=="lamp":
        return [tr2("纸面压痕里的影子会随光线变化。","Light changes the shadows in the grooves."),tr2("让光斜着落在柜台账页上。","Cast light across the ledger at the counter."),tr2("把绿灯罩拉到账本左边缘上方，或从直照开始轻点两次。","Move the shade over the ledger’s left edge, or tap twice from upright.")]
    if move=="peel":
        return [tr2("新书皮盖住了旧标签。","The new wrapper covers an older label."),tr2("顺着纸角往下看。","Check under the loose corner."),tr2("在装订台掀起书皮一角。","Lift the jacket corner at the bench.")]
    if move=="open":
        return [tr2("封底比封面厚一点。","The back cover looks thicker."),tr2("摸摸封底内侧的纸袋。","Check the pocket inside the back cover."),tr2("在装订台点这本书，翻到封底。","Tap the book on the bench to open the back cover.")]
    if move=="book1":
        if d.get("peeled",false):
            return [tr2("刚才掀过的书皮下面有旧号。","The old number was under the wrapper you lifted."),prompt(),tr2("回书架取左起第二本。","Take the second book from the left.")]
        return [tr2("缺了一角的书皮比下面的标签新。","One jacket is newer than its label."),tr2("核对字母和数字的顺序，有个数字被盖住了。","Check the letter and digit order. A digit is covered."),tr2("取出左起第二本，看看标签。","Take the second book from the left and check its label.")]
    if move in ["turn_l","turn_r"]:
        return [tr2("残票两面印的东西不同。","The two sides have different marks."),tr2("找找半枚红章。","Look for half a red seal."),tr2("点写着「翻面」的残票。","Tap the stub marked “Turn over”.")]
    if move in ["l","r"]:
        return [tr2("两半红章应该拼成一个圆。","Both red arcs make one circle."),tr2("让齿口朝里。","Face the torn edges inward."),tr2("有编号的半张放左边。","Put the numbered half on the left.") if move=="l" else tr2("写着「还书」的半张放右边。","Put the half marked “Return” on the right.")]
    if move=="late":
        return [tr2("同一天的票，入场时间却不一样。","The tickets share a date but not a curtain time."),tr2("凭单下面一折写着场次。","Check the bottom fold for the show."),tr2("在账本左页选周四晚场。","Mark Thursday’s late show on the left page.")]
    var detail := {
        "stub":tr2("取下柜台账本右页的残票。","Take the torn slip from the right page."),
        "left":tr2("在装订台抽出封底露出齿口的残票。","At the bench, lift the jagged scrap inside the book."),
        "voucher":tr2("在装订台取出封底印有 SOLMERE 的折页。","Take the folded SOLMERE slip from the back pocket."),
        "unfold":tr2("再点一次凭单，展开最后一折。","Tap the slip again to open the last fold.") if int(d.get("fold",0))==1 else tr2("点灯座旁的纸两次，展开两道折痕。","Tap the paper next to the lamp to open both folds."),
        "file":tr2("把凭单拖到右页的袋口，或点袋口。","Drag the slip to the right pocket, or tap its lip."),
        "seal":tr2("点资料袋下方的核验章。","Press the stamp below the pocket.")
    }
    var clues := {
        "stub":[tr2("回执和场次分在两页。","The receipt and the show times are on separate pages."),tr2("看右页的纸夹。","Check the clip on the right page.")],
        "left":[tr2("有张纸的边缘像锯齿。","One scrap has a jagged edge."),tr2("从装订台上的书里抽出那半张。","Pull that half from the book on the bench.")],
        "voucher":[tr2("还有一张纸折了两道。","Another sheet has two folds."),tr2("找纸袋里露出的地名。","Look for a place name peeking out of the pocket.")],
        "unfold":[tr2("场次印在最下面。","The show time is at the bottom."),tr2("沿着折痕往下翻。","Open the folds one at a time.")],
        "file":[tr2("账本右页有个空袋。","There’s an empty pocket on the right page."),tr2("袋口就在回执下方。","Look below the receipt for the opening.")],
        "seal":[tr2("资料袋还差一个章。","The pocket needs a stamp."),tr2("看账本右下角。","Look at the lower right of the ledger.")]
    }
    return [clues[move][0],clues[move][1],detail[move]]

func assist() -> void:
    var move := _next_move()
    var where := "counter"
    if move=="book1":where="shelf"
    elif move in ["peel","open","left","voucher","turn_l","turn_r","l","r"]:where="bind"
    if _view()!=where:act(where,Vector2.ZERO,false)
    elif move=="lamp":_light(50)
    elif move in ["l","r"]:_place_half(move,move)
    elif move.begins_with("turn_"):_turn_half(move.right(1))
    else:act(move,Vector2.ZERO,false)

func paint() -> void:
    var image := room_detail()
    var labels := [tr2("柜台","Counter"),tr2("书架","Shelves"),tr2("装订台","Binding bench")]
    for i:int in 3:
        var rect := Rect2(23,15+i*196,239,177)
        sheet(rect,Color("efdbab") if _view()==VIEWS[i] else Color("faebcb"))
        draw_texture_rect_region(image,Rect2(rect.position+Vector2(8,8),Vector2(223,128)),CROP[i])
        ink(Rect2(rect.position+Vector2(8,135),Vector2(223,39)),labels[i],23,TEAL)
        if _view()==VIEWS[i]:
            draw_colored_polygon(PackedVector2Array([rect.position+Vector2(-6,129),rect.position+Vector2(24,151),rect.position+Vector2(-6,173)]),SEAL)
        hot(VIEWS[i],rect)
    match _view():
        "shelf":_shelf()
        "bind":_bench()
        _:_counter()

func _tag(key:String,box:Rect2,caption:String,tint:Color=TEAL) -> void:
    sheet(box,Color("fff0cd"))
    ink(box.grow(-5),caption,23,tint)
    hot(key,box)

func _brass(a:Vector2,b:Vector2) -> void:
    draw_line(a,b,Color("795339"),18,true)
    draw_line(a,b,Color("d59b4c"),13,true)
    draw_line(a+Vector2(0,-4),b+Vector2(0,-4),FOIL,4,true)
    for p:Vector2 in [a,b]:
        draw_circle(p,18,Color("815534"))
        draw_circle(p-Vector2(1,3),15,FOIL)
        draw_circle(p,9,Color("956738"))
        draw_line(p+Vector2(-4,4),p+Vector2(4,-4),FOIL,3,true)

# A pair of hinged brass arms of equal, fixed length. The joint is the upper
# intersection of the two circles, not a stretch of the bottom arm.
static func elbow(foot:Vector2,shade:Vector2) -> Vector2:
    var span := shade-foot
    return (foot+shade)*0.5+span.orthogonal().normalized()*sqrt(maxf(0,249.0*249.0-span.length_squared()*0.25))

func _lamp(angle:float) -> void:
    var root := Vector2(426,350)
    var pivot := Vector2(799-2.85*angle,87+.52*angle)
    var knee := elbow(root,pivot)
    draw_set_transform(Vector2(423,371),0,Vector2(1,.25))
    draw_circle(Vector2(6,14),108,EDGE)
    draw_circle(Vector2.ZERO,108,Color("8a5531"))
    draw_circle(Vector2(0,-21),101,Color("c8914d"))
    draw_circle(Vector2(0,-43),73,FOIL)
    draw_set_transform(Vector2.ZERO)
    _brass(root,knee)
    _brass(knee,pivot)
    draw_colored_polygon(PackedVector2Array([pivot+Vector2(-86,30),pivot+Vector2(86,30),Vector2(967,399),Vector2(630,399)]),Color("fff5ab4f"))
    draw_set_transform(pivot,-deg_to_rad(angle)*.65,Vector2(1,.43))
    draw_circle(Vector2(0,56),93,Color("fff4b5"))
    draw_set_transform(pivot,-deg_to_rad(angle)*.65)
    draw_colored_polygon(PackedVector2Array([Vector2(-97,28),Vector2(-89,-17),Vector2(-60,-42),Vector2(58,-42),Vector2(86,-21),Vector2(98,28)]),Color("36583d"))
    draw_colored_polygon(PackedVector2Array([Vector2(-63,-25),Vector2(-51,-38),Vector2(52,-38),Vector2(76,-19),Vector2(79,18),Vector2(46,18),Vector2(39,-22)]),Color("567742"))
    draw_line(Vector2(-94,27),Vector2(97,27),FOIL,5,true)
    draw_circle(Vector2(-75,0),12,FOIL)
    draw_set_transform(Vector2.ZERO)
    var pull := Rect2(pivot-Vector2(112,72),Vector2(224,144))
    hot("joint",Rect2(knee-Vector2(34,34),Vector2(68,68)),true)
    hot("lamp",pull,true)
    if not d.get("rehearsal_archive_found",false):
        sheet(Rect2(292,9,232,52),Color("edd8ae"))
        ink(Rect2(292,9,232,52),tr2("调整灯臂","Tilt lamp"),23,TEAL)
    hot("handle",Rect2(292,9,232,52),true)

static func strength(angle:float) -> float:
    return smoothstep(5.0,35.0,angle)*(1-smoothstep(65.0,80.0,angle))

static func legible(angle:float)->bool:
    return strength(angle)>.86

func _imprint(angle:float) -> void:
    var depth := strength(angle)
    # Only the exposed edges catch light at steep angles. Never display a
    # complete number while the same angle would fail the evidence check.
    for n in RELIEF.size():
        var path:Array=RELIEF[n]
        var line := PackedVector2Array()
        var first:=0
        var end:=path.size()
        if not legible(angle):
            if n==1 and depth<.3:continue
            if n==2:first=6
            if n==3:
                if depth<.35:continue
                end=4
            if n==4:continue
            if n==0:end=4+2*int(10*depth)
            if n==2:end=10+2*int(5*depth)
        for i:int in range(first,end,2):
            line.append(Vector2(695+path[i],295+path[i+1]))
        var offset := Vector2(1.3+3*depth,1.2+depth)
        draw_set_transform(offset)
        draw_polyline(line,Color(1,.98,.86,.5+.48*depth),6,true)
        draw_set_transform(Vector2.ZERO)
        draw_polyline(line,Color(.24,.14,.10,.07+.81*depth),5,true)
    if depth<.15:draw_line(Vector2(696,298),Vector2(697,318),Color("9f835c"),3,true)

func _counter() -> void:
    _spread(Rect2(585,177,767,399),Color("835040"))
    var angle := _preview_angle if _preview_angle>=0 else float(d.get("angle",0))
    if _motion=="lamp" and _preview_angle<0:angle=lerpf(_from,angle,_ease)
    _lamp(angle)
    ink(Rect2(616,203,326,40),tr2("演出资料   /   重新装订","Programmes   /   Rebound"),22,TEAL)
    var mark := Rect2(633,258,286,138)
    draw_rect(mark,Color("fff3ce80"))
    draw_rect(mark,RULE,false,2)
    _imprint(angle)
    hot("dent",mark)
    for row:int in 2:
        var key := "early" if row==0 else "late"
        var slot := Rect2(618,418+row*60,314,56)
        draw_line(slot.position,slot.position+Vector2(314,0),RULE,2)
        var checked:bool=d.get("show","")==key
        draw_rect(Rect2(slot.position+Vector2(4,14),Vector2(27,27)),TEAL,false,2)
        if checked:
            draw_polyline(PackedVector2Array([slot.position+Vector2(8,23),slot.position+Vector2(18,35),slot.position+Vector2(34,11)]),SEAL,4,true)
        ink(slot.grow_individual(-44,0,0,0),tr2("周四 · 首场","Thursday · first show") if row==0 else tr2("周四 · 晚场","Thursday · late show"),23)
        if not d.get("filed",false):hot(key,slot)
    ink(Rect2(997,208,319,35),tr2("书店  /  入库回执","Bookshop   /   Returns"),23,TEAL)
    _pocket()
    if d.get("voucher",false) and not d.get("filed",false):
        _ticket()
    if held=="stub":_piece(_drag_point("stub",Vector2(1126,262),TICKET),"r",false)

func _spread(box:Rect2,cloth:Color) -> void:
    draw_rect(Rect2(box.position+Vector2(4,8),box.size),EDGE)
    draw_rect(box,cloth)
    Fibres.rect(self,box)
    var center := box.get_center().x
    for i:int in 2:
        var leaf := Rect2(box.position+Vector2(12+(box.size.x*.5-11)*i,9),Vector2(box.size.x*.5-13,box.size.y-26))
        for n:int in range(3,0,-1):
            draw_rect(Rect2(leaf.position+Vector2(0,n*3),leaf.size),Color("c49d68") if n==2 else Color("e6c393"))
        sheet(leaf,Color("f6e6bf"))
        for n:int in 12:
            var x := center+(n*2+1)*(-1 if i==0 else 1)
            draw_line(Vector2(x,box.position.y+13),Vector2(x,box.end.y-21),Color(.24,.13,.06,(12-n)*.019),2)
    for i:int in 6:
        var y := box.position.y+32+(box.size.y-64)*i/5
        draw_line(Vector2(center-4,y),Vector2(center+4,y+6),Color("79593d"),3,true)

func _pocket() -> void:
    var slot := Rect2(990,257,337,181)
    draw_rect(slot,Color("c0a76e74"))
    for i:int in 2:
        var x := slot.position.x+i*slot.size.x
        var dir := 1-2*i
        draw_polyline(PackedVector2Array([Vector2(x+dir*52,259),Vector2(x,259),Vector2(x,307)]),TEAL,4)
    if _joined():
        draw_set_transform(Vector2(1002,267),0,Vector2(.90,.90))
        _piece(Vector2.ZERO,"l",false)
        _piece(Vector2(174,0),"r",false)
        draw_set_transform(Vector2.ZERO)
    elif d.get("r",false):
        ink(Rect2(998,278,319,82),tr2("还缺完整回执","Missing receipt"),22)
    if d.get("filed",false):
        sheet(Rect2(1009,343,299,70))
        ink(Rect2(1021,353,275,38),_record(),20)
    draw_rect(Rect2(990,389,337,55),Color("dcb778ca"))
    draw_line(Vector2(990,389),Vector2(1327,389),Color("ffefce"),4)
    Fibres.rect(self,Rect2(990,389,337,55))
    ink(Rect2(1004,391,309,50),tr2("已收凭单","Filed") if d.get("filed",false) else tr2("放入凭单","File slip"),22)
    hot("file",Rect2(991,254,335,190))
    if not d.get("r",false):
        if held!="stub":_piece(Vector2(1126,262),"r",false)
        hot("stub",Rect2(1114,251,202,156),true)
    _clip(Vector2(1310,249))
    if d.get("rehearsal_archive_found",false):
        draw_set_transform(Vector2(1168,495),-.09)
        draw_rect(Rect2(-90,-30,180,60),SEAL,false,3)
        draw_rect(Rect2(-85,-25,170,50),SEAL,false,1)
        ink(Rect2(-81,-19,162,38),tr2("已核验","VERIFIED"),27,SEAL)
        draw_set_transform(Vector2.ZERO)
    else:
        _tag("seal",Rect2(1076,461,181,70),tr2("盖章核验","Stamp file"),SEAL)
        draw_rect(Rect2(1084,469,165,54),SEAL,false,2)
    sheet(Rect2(958,46,374,54),Color("ebd6aa"))
    if not d.get("read",false) or (_motion=="lamp" and _ease<.85):
        ink(Rect2(946,41,400,64),tr2("入库编号待核","Ledger number missing"),24,TEAL)
    else:
        ink(Rect2(946,41,400,64),tr2("入库  /  ","Index   /   ")+CODES[1],27,TEAL)

func _ticket() -> void:
    var fold := int(d.get("fold",0))
    var slip := Rect2(292,419,290,157)
    if fold==0:slip=Rect2(344,439,193,106)
    elif fold==1:slip=Rect2(292,439,290,106)
    var factor := Vector2.ONE
    if _motion=="unfold" and _ease<1.0:
        if fold==1:factor.x=lerpf(.66,1.0,_ease)
        if fold==2:factor.y=lerpf(.67,1.0,_ease)
    var home := slip.get_center()*(Vector2.ONE-factor)
    var delta := _drag_point("unfold",slip.position,slip.size)-slip.position
    draw_set_transform(home+delta,0,factor)
    sheet(slip,Color("ffefc4"))
    ink(Rect2(slip.position+Vector2(8,9),Vector2(slip.size.x-16,34)),"SOLMERE",25,TEAL)
    ink(Rect2(slip.position+Vector2(8,43),Vector2(slip.size.x-16,32)),tr2("演出留档","Show archive"),21,SEAL)
    if fold>0:
        draw_line(Vector2(438,slip.position.y+6),Vector2(438,slip.end.y-8),Color("9a694137"),3)
    if fold==2:
        draw_line(Vector2(299,495),Vector2(574,495),RULE,2)
        var items := _record().split(tr2("／","·"),true,1)
        ink(Rect2(302,499,270,34),items[0].strip_edges(),22,TEAL)
        if items.size()>1:ink(Rect2(302,533,270,33),items[1].strip_edges(),21,TEAL)
    else:
        draw_colored_polygon(PackedVector2Array([slip.end-Vector2(54,5),slip.end-Vector2(5,52),slip.end-Vector2(5,5)]),Color("c99256"))
        ink(Rect2(slip.position.x+4,slip.end.y-35,slip.size.x-42,34),tr2("展开","Unfold"),20)
    draw_set_transform(Vector2.ZERO)
    hot("unfold",slip,true)

func _clip(p:Vector2) -> void:
    draw_polyline(PackedVector2Array([p+Vector2(-12,34),p+Vector2(-12,8),p+Vector2(-6,0),p+Vector2(6,0),p+Vector2(11,9),p+Vector2(11,54),p+Vector2(3,65),p+Vector2(-6,57),p+Vector2(-6,17)]),Color("805a35"),5,true)
    draw_line(p+Vector2(10,11),p+Vector2(10,52),FOIL,2,true)

func _shelf() -> void:
    var rack := Rect2(308,57,1034,503)
    draw_rect(rack,Color("a86c42"))
    draw_rect(rack.grow(-16),Color("523324"))
    draw_rect(Rect2(328,80,995,421),Color("39231c"))
    draw_line(Vector2(310,550),Vector2(1341,550),FOIL,5)
    Fibres.rect(self,rack)
    for i:int in 5:
        var rect := Rect2(337+i*196,[126,105,142,122,98][i],184,1)
        rect.size.y=524-rect.position.y
        var jacket:bool = i==1 and not d.get("peeled",false)
        var color:Color=CLOTH[i] if i!=1 or jacket else Color("5b7466")
        draw_rect(rect,color)
        Fibres.rect(self,rect)
        draw_rect(rect.grow(-17),Color("63482c99") if jacket else Color("ffdd8c7d"),false,2)
        draw_line(rect.position+Vector2(17,4),rect.position+Vector2(rect.size.x-17,4),Color("fff1b979"),4,true)
        draw_rect(Rect2(rect.position,Vector2(14,rect.size.y)),Color("5029114f"))
        draw_rect(Rect2(rect.end-Vector2(8,rect.size.y),Vector2(8,rect.size.y)),Color("ffdfa43b"))
        for y:float in [rect.position.y+28,rect.position.y+37,rect.end.y-43,rect.end.y-34]:
            draw_line(Vector2(rect.position.x+10,y),Vector2(rect.end.x-12,y),FOIL if not jacket else EDGE,4)
        var x := rect.get_center().x
        for j:int in range(i+1):
            var mark := Vector2(x+(j-i*.5)*24,256)
            draw_colored_polygon(PackedVector2Array([mark+Vector2(-8,0),mark+Vector2(0,-17),mark+Vector2(8,0),mark+Vector2(0,17)]),FOIL if not jacket else EDGE)
        var crest := Vector2(x,256)
        for scale_x:int in [-1,1]:
            var vine := PackedVector2Array()
            for n:int in 17:
                var theta := .18+float(n)*.17
                vine.append(crest+Vector2(scale_x*58*sin(theta),55*cos(theta)))
            draw_polyline(vine,EDGE if jacket else FOIL,2.5,true)
            for n:int in [2,5,10,13]:
                var a := vine[n]
                var b := vine[n+1]
                var tip := a+Vector2(scale_x*11,-8)
                draw_colored_polygon(PackedVector2Array([a,b,tip]),EDGE if jacket else FOIL)
        var sign_box := Rect2(x-71,339,142,81)
        sheet(sign_box,Color("f9e5b8"))
        ink(sign_box,"B-2" if jacket else CODES[i],38,DARK)
        if jacket:
            draw_colored_polygon(PackedVector2Array([Vector2(x+29,332),Vector2(x+76,332),Vector2(x+76,431),Vector2(x+31,405)]),color)
            _corner(Vector2(rect.end.x,rect.end.y),54)
        hot("book"+str(i),rect)
    if d.get("read",false):
        ink(Rect2(488,4,670,46),tr2("账页压痕   /   ","Ledger impression   /   ")+CODES[1],24,TEAL)

func _corner(end:Vector2,width:float) -> void:
    draw_colored_polygon(PackedVector2Array([end-Vector2(width,0),end-Vector2(0,width),end]),Color("537260"))
    draw_colored_polygon(PackedVector2Array([end-Vector2(width,0),end-Vector2(width-8,width-8),end-Vector2(0,width)]),Color("efd7a0"))
    draw_line(end-Vector2(width,0),end-Vector2(0,width),EDGE,3,true)

func _bench() -> void:
    var i := _book()
    if i==-1:
        _tag("shelf_take",Rect2(413,216,391,120),tr2("去书架取书","Take a book from the shelf"))
    elif i==1 and not d.get("open",false):
        var cover := Rect2(397,42,401,511)
        draw_rect(Rect2(cover.position+Vector2(3,10),cover.size),EDGE)
        var peeled := bool(d.get("peeled",false))
        sheet(cover,Color("557164"))
        var jacket:=cover.grow(-4)
        var reach:=clampf(121-(_offset.x+_offset.y)*.5,90,346) if held=="peel" else 121.0
        if peeled:reach=lerpf(_from,348.0,_ease) if _motion=="peel" else 348.0
        var tip:=jacket.end-Vector2(0,reach)
        var base:=jacket.end-Vector2(reach,0)
        var fold:=PackedVector2Array([jacket.position,Vector2(jacket.end.x,jacket.position.y),tip,base,Vector2(jacket.position.x,jacket.end.y)])
        if peeled:
            var stamp_box := Rect2(607,410,146,91)
            sheet(stamp_box)
            ink(stamp_box,CODES[1],34,SEAL)
        draw_colored_polygon(fold,Color("d6b17f"))
        var uv:=PackedVector2Array()
        for v in fold:uv.append((v-jacket.position)/jacket.size)
        Fibres.polygon(self,fold,uv)
        draw_line(Vector2(421,46),Vector2(421,548),Color("8c684d"),16)
        draw_line(Vector2(431,47),Vector2(431,548),Color("f4d597"),2)
        for y in range(69,539,26):
            draw_circle(Vector2(419,y),3.7,Color("573822"))
            draw_line(Vector2(419,y),Vector2(419,y+17),Color("efd7a0"),2.4,true)
        var label:=Rect2(464,79,284,99)
        sheet(label,Color("f7e4b6"))
        ink(Rect2(478,90,256,44),tr2("剧场旧藏  ·  合订本","Theatre programmes"),25,TEAL)
        ink(Rect2(478,135,256,28),"S O L M E R E   ·   B   /   02",16,SEAL)
        if not peeled:
            sheet(Rect2(468,218,274,168),Color("fae6bc"))
            draw_texture_rect_region(room_detail(),Rect2(476,227,258,149),CROP[1],Color("e2c7a7"))
        var inn:=jacket.end-Vector2(reach,reach)
        if not peeled:
            for fact in [.18,.37,.61]:
                draw_line(tip.lerp(inn,fact*.14),base.lerp(inn,fact*.14),Color("b08658"),1.8,true)
        draw_line(tip,base,Color("58301968"),6,true)
        var curl:=tip.lerp(base,.5)-Vector2.ONE*minf(38,reach*.28)
        draw_colored_polygon(PackedVector2Array([tip,base,curl]),Color("f9dda6"))
        draw_polyline(PackedVector2Array([tip,curl,base]),Color("ffebc7"),2,true)
        hot("open" if peeled else "peel",cover,not peeled)
        if peeled:_tag("wrap",Rect2(443,204,154,48),tr2("包回去","Rewrap"))
        ink(Rect2(404,555,414,52),tr2("翻开封底","Open back cover") if peeled else tr2("掀起纸角","Lift the corner"),23,TEAL)
        hot("cover_tab",Rect2(404,551,414,54))
    else:
        _spread(Rect2(292,60,624,460),CLOTH[i])
        ink(Rect2(329,151,240,83),CODES[i],48,SEAL)
        var titles := [tr2("剧场散文","Theatre essays"),tr2("演出合订本","Show archive"),tr2("书店旧藏","Old collection"),tr2("旧书目录","Catalogue"),tr2("活动传单","Flyers")]
        ink(Rect2(324,264,255,56),titles[i],26,TEAL)
        draw_line(Vector2(346,343),Vector2(562,343),RULE,2)
        if i==1:
            if not d.get("l",false):
                if held!="left":_piece(Vector2(665,95),"l",true)
                hot("left",Rect2(658,85,196,166),true)
            if not d.get("voucher",false):
                if held!="voucher":_folded(Vector2(655,267))
                hot("voucher",Rect2(636,259,250,216),true)
            # The stitched pocket stays sewn to the cover when the slip is gone.
            sheet(Rect2(636,356,250,119),Color("d6b682"))
            draw_line(Vector2(640,358),Vector2(882,358),Color("6d4429"),4,true)
            draw_line(Vector2(640,361),Vector2(882,361),Color("fff0c0"),2,true)
            for x in [644,878]:
                draw_dashed_line(Vector2(x,365),Vector2(x,469),Color("905e40"),1.5,5.0)
            draw_dashed_line(Vector2(644,468),Vector2(878,468),Color("905e40"),1.5,5.0)
            if d.get("voucher",false) or held=="voucher":
                draw_arc(Vector2(761,357),25,0,PI,24,Color("8a5737"),3,true)
                draw_colored_polygon(PackedVector2Array([Vector2(737,357),Vector2(744,373),Vector2(761,380),Vector2(778,373),Vector2(785,357)]),Color("945e3b"))
                ink(Rect2(653,392,216,47),tr2("凭单袋","Slip pocket"),21,Color("603e2a"))
            else:
                ink(Rect2(653,383,216,58),tr2("演出凭单","Show slip"),23)
            _tag("close_book",Rect2(337,370,214,65),tr2("合上书","Close book"))
        else:
            if i==4:
                sheet(Rect2(643,94,223,371),Color("f0c07c"))
                for j:int in 3:
                    draw_line(Vector2(665,117+j*13),Vector2(839,117+j*13),TEAL,4,true)
                draw_line(Vector2(659,361),Vector2(842,361),SEAL,3,true)
            draw_arc(Vector2(755,260),84,0,TAU,52,SEAL,4,true)
            draw_arc(Vector2(755,260),75,0,TAU,52,SEAL,1.6,true)
            ink(Rect2(695,216,120,40),"SOLMERE",21,SEAL)
            ink(Rect2(701,258,108,54),CODES[i],27,SEAL)
            ink(Rect2(638,381,234,70),tr2("原装书皮","Original cover"),23,TEAL)
        _tag("shelf_return",Rect2(483,529,263,61),tr2("放回书架","Return to shelf"))
    _assembly()
    if held=="left":_piece(_drag_point("left",Vector2(665,95),TICKET),"l",true)
    if held=="voucher":_folded(_drag_point("voucher",Vector2(655,267),Vector2(213,149)))

func _folded(origin:Vector2) -> void:
    sheet(Rect2(origin,Vector2(213,149)),Color("ffe6a5"))
    ink(Rect2(origin+Vector2(8,17),Vector2(197,50)),"SOLMERE",23,TEAL)
    draw_line(origin+Vector2(6,67),origin+Vector2(207,67),RULE,2)

func _back(half:String) -> bool:
    return d.get("back_"+half,half=="l")

func _base(half:String,placed:bool) -> Vector2:
    return Vector2(978 if half=="l" else 1152,364 if placed else 118)

func _assembly() -> void:
    ink(Rect2(943,21,417,63),tr2("借阅回执","Borrowing receipt"),28,TEAL)
    var plate := Rect2(946,322,412,223)
    draw_rect(plate,Color("84684e"))
    draw_rect(plate.grow(-9),Color("adc1a2"))
    Fibres.rect(self,plate)
    for half:String in ["l","r"]:
        var pos := _base(half,true)
        draw_rect(Rect2(pos,TICKET),RULE,false,2)
        if not d.get("set_"+half,false):hot("slot_"+half,Rect2(pos,TICKET).grow(4))
        if not d.get(half,false):
            var source := tr2("查封底","Back cover") if _book()==1 else tr2("查书架","Shelves")
            ink(Rect2(_base(half,false),TICKET),source if half=="l" else tr2("查账页","Ledger"),23,TEAL)
            hot("find_"+half,Rect2(_base(half,false),TICKET))
            continue
        var placed := bool(d.get("set_"+half,false))
        var paper := _base(half,placed)
        if _held_half!=half:_piece(paper,half,_back(half))
        if not placed:
            hot(half,Rect2(paper,TICKET),true)
            if d.get("picked","")==half:draw_rect(Rect2(paper,TICKET).grow(6),TEAL,false,3)
    _clip(Vector2(1001,333))
    _clip(Vector2(1301,333))
    if _joined():
        _tag("carry",Rect2(1015,548,268,56),tr2("带回柜台","Back to counter"))
    else:
        ink(Rect2(949,269,399,48),tr2("轻点翻面  ·  拖至纸夹","Tap to turn  ·  Drag to clips"),22,TEAL)
    if _held_half!="":_piece(_drag_point(_held_half,_base(_held_half,false),TICKET),_held_half,_back(_held_half))

# Both halves use the same torn contour, crease and stamp centre. The edge
# shifts from side to side when a piece is turned over.
func _piece(p:Vector2,half:String,back:bool) -> void:
    var left := (half=="l")!=back
    var h := TICKET.y
    var x := TICKET.x if left else 0.0
    var outside := 0.0 if left else TICKET.x
    var contour := PackedVector2Array([p+Vector2(outside,0)])
    for j:int in 13:
        contour.append(p+Vector2(x+[0,-5,7,-2,9,-8,1,-6,5,-9,2,7,0][j],h*j/12))
    contour.append(p+Vector2(outside,h))
    var tex := PackedVector2Array()
    for point:Vector2 in contour:
        tex.append((point-p+Vector2(10,0))/Vector2(204,142))
    draw_colored_polygon(Transform2D(0,Vector2(3,5))*contour,Color("3418092b"))
    draw_colored_polygon(contour,Color("ffe7b6"))
    Fibres.polygon(self,contour,tex)
    draw_polyline(contour,Color("8b6747"),1.6,true)
    draw_line(p+Vector2(8,102),p+Vector2(166,102),RULE,2)
    if back:
        ink(Rect2(p+Vector2(0,8),Vector2(174,63)),tr2("翻面","Turn over"),23,TEAL)
        var mid := p+Vector2(87,82)
        draw_arc(mid,15,-PI,0,16,TEAL,3,true)
        draw_polyline(PackedVector2Array([mid+Vector2(7,-5),mid+Vector2(15,4),mid+Vector2(21,-6)]),TEAL,3,true)
        return
    var origin := p+Vector2(x,52)
    var start := PI*.5 if left else -PI*.5
    draw_arc(origin,39,start,start+PI,32,SEAL,4,true)
    draw_arc(origin,33,start,start+PI,32,SEAL,2,true)
    ink(Rect2(p+Vector2(6 if left else 48,23),Vector2(121,61)),CODES[1] if left else tr2("还书","Return"),25,TEAL)
    ink(Rect2(p+Vector2(7,106),Vector2(159,35)),tr2("旧活动资料","Show records") if left else tr2("交还柜台","To counter"),20)

func shadow_enabled() -> bool:
    return false

func _tilt(at:Vector2) -> float:
    return clampf(float(d.get("angle",0))+(grab.x-at.x)/2.85,0,80)

func preview(key:String,at:Vector2) -> void:
    _preview_angle=_tilt(at) if key in ["lamp","handle","joint"] else -1.0
    _held_half=key if key in ["l","r"] else ""
    _offset=at-grab
    queue_redraw()

func _light(angle:float) -> void:
    d.angle=angle
    if legible(angle):
        d.read=true
        note(prompt(),"tool")
    elif d.get("read",false):
        note(prompt(),"tool")
    elif angle>65:
        note(tr2("灯偏远了，往回挪一点。","Too far. Bring the lamp back a little."),"tool")
    else:
        note(tr2("灯再往旁边挪一点。","Move the lamp a little farther to the side."),"tool")

func _turn_half(half:String) -> void:
    d["back_"+half]=not _back(half)
    d.picked=half
    note(prompt(),"flip")

func _place_half(half:String,slot:String) -> void:
    if not d.get(half,false) or d.get("set_"+half,false):return
    if slot!=half or _back(half):
        note(tr2("齿口和半枚印章都要朝里。","The teeth and the half-seal should face inward."))
        return
    d["set_"+half]=true
    d.erase("picked")
    note(prompt(),"tool")

func _missing() -> String:
    if not d.get("read",false):return tr2("还没看清入库号。转动灯臂。","The number is faint. Try tilting the lamp.")
    if not _joined():return prompt()
    if not d.get("voucher",false):return tr2("书里还有一张折好的凭单。","A folded slip is still inside the book.")
    if int(d.get("fold",0))<2:return tr2("凭单还没完全展开。","The slip is still folded.")
    if d.get("show","")!="late":return tr2("核对账本上的场次。","Check the show against the ledger.")
    return ""

func act(key:String,at:Vector2,drag:bool) -> void:
    preview("",Vector2.ZERO)
    if key in VIEWS:
        d.view=key
        note(prompt(),"flip")
        return
    if key.begins_with("book") and _view()=="shelf":
        d.book=clampi(int(key.right(1)),0,4)
        d.view="bind"
        if _book()==1:note(prompt(),"wood")
        elif d.get("read",false):note(tr2("这本是 %s，账页上的压痕是 %s。","This book says %s. The impression in the ledger reads %s.")%[CODES[_book()],CODES[1]],"wood")
        else:note(tr2("这是原装书皮。柜台账页上还留着书号的压痕。","An original cover. The counter ledger bears an imprint of the book number."),"wood")
        return
    match key:
        "lamp","handle","joint":
            if not drag:_animate("lamp",float(d.get("angle",0)))
            else:_motion=""
            _light(_tilt(at) if drag else fmod(floorf(float(d.get("angle",0))/25)*25+25,100))
        "dent":
            note(tr2("用灯光从侧面照。","Try the lamp from the side.") if not d.get("read",false) else tr2("入库  /  ","Ledger   /   ")+CODES[1])
        "stub","left","voucher":
            if key!="stub" and (_book()!=1 or not d.get("open",false)):return
            d[{"stub":"r","left":"l","voucher":"voucher"}[key]]=true
            note(prompt())
        "carry","find_r":
            act("counter",at,false)
        "shelf_return","shelf_take":
            act("shelf",at,false)
        "find_l":
            if _book()!=1:act("shelf",at,false)
            else:note(tr2("翻开书，在封底里找齿口。","Look for the tear inside the back cover."))
        "cover_tab":
            act("open" if d.get("peeled",false) else "peel",at,false)
        "peel","wrap":
            if _book()!=1 or d.get("open",false):return
            if key=="peel":_animate("peel",clampf(123-(at-grab).dot(Vector2(.5,.5)),90,390) if drag else 123)
            d.peeled=key=="peel"
            note(tr2("纸皮底下有旧标签。","There’s an older label under the paper.") if d.peeled else prompt(),"flip")
        "open","close_book":
            if _book()!=1 or not d.get("peeled",false):return
            d.open=key=="open"
            note(prompt(),"flip")
        "l","r":
            if not d.get(key,false) or d.get("set_"+key,false):return
            if drag:
                var center := at
                if Rect2(_base(key,false),TICKET).has_point(grab):center=_base(key,false)+TICKET*.5+at-grab
                var side := ""
                if Rect2(930,295,444,266).has_point(center):
                    side="l" if center.x<1152 else "r"
                _place_half(key,side)
            elif d.get("picked","")!=key and not _back(key):
                d.picked=key
                note(tr2("放进纸夹，或再点一下翻面。","File the stub or tap it again to flip it."))
            else:_turn_half(key)
        "slot_l","slot_r":
            if d.get("picked","") in ["l","r"]:_place_half(d.picked,key.right(1))
            elif not _joined():note(tr2("先点一张残票。","Choose a stub first."))
        "unfold":
            if not d.get("voucher",false):return
            if int(d.get("fold",0))<2:
                _animate("unfold")
                d.fold=int(d.get("fold",0))+1
                note(prompt(),"flip")
            elif drag and Rect2(964,224,395,247).has_point(at):act("file",at,false)
            else:note(_record())
        "late","early":
            if d.get("filed",false):return
            if int(d.get("fold",0))<2:
                note(tr2("先找出凭单上的场次。","Find the show on the folded slip first."))
                return
            d.show=key
            note(tr2("首场对不上凭单底下的场次。","First show doesn’t match the bottom fold.") if key=="early" else prompt())
        "file","seal":
            var why := _missing()
            if not why.is_empty():note(why)
            elif key=="file":
                d.filed=true
                note(prompt())
            elif not d.get("filed",false):note(prompt())
            else:
                d.book=-1
                d.rehearsal_archive_found=true
                solve(_record())
