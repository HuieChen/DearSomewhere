extends "res://scripts/puzzles/leaf.gd"
## The reference print is a copy. The original remains in the loft.
const Order:=preload("res://scripts/puzzles/album_route.gd")
const PHOTO := "res://assets/authoring/grandma_photos_20261206/maya_photo.png"
const ROOM := preload("res://assets/authoring/post_office_20261120/post_office_base_no_clock.png")
const Bitmap := preload("res://scripts/rebuild/authored_bitmap.gd")
const BOOKSHOP := "res://assets/authoring/coastal_shop_interiors_20261206/bookstore.webp"
const PEN := Color("34524a")
const PRINT := Rect2(58,76,550,399)
const RECORDS := preload("res://data/campaign/inspection_pages.json")
const FOLD := Rect2(52,178,554,218)
var portrait:Texture2D
var shop:Texture2D

func _ready()->void:
    portrait=load(PHOTO)
    shop=Bitmap.texture(BOOKSHOP)

func prompt()->String:
    if Order.ready(d):return tr2("合照后面夹着一份折好的原稿。点开它，或拉开折角。","A folded draft was tucked behind the photo. Tap it or pull the folded corner.")
    if d.get("reverse",false):return tr2("翻回正面，认认背景。","Turn it over. Where was it taken?")
    if Order.valid(d):return tr2("对照背景和背面的字，把照片放回对应的相袋。","Match the background and the note. Slip the print into its pocket.")
    return tr2("点一下合照，看看背面写了什么。","Tap the photo to read the back.")

func hints()->Array:
    if Order.ready(d):return [tr2("Maya 留下了折角的那一份。","Maya kept the copy with the folded corner."),tr2("原稿的折痕还在。","The draft still has a crease."),tr2("点一下左边折好的原稿。","Tap the folded draft on the left.")]
    return [tr2("合照里两个人身后有什么？背面的字提到了什么事？","Look behind the two people. What did they meet for?"),
        tr2("有两张书店底片，但只有一张跟采访有关。","There are two bookshop views, but only one interview in that room."),
        tr2("翻回正面，选书架下面写着「人物访谈」的相袋。","Face up, choose the interview pocket with the bookshelves.")]

func assist()->void:
    if Order.ready(d):act("draft",Vector2.ZERO,false)
    elif not Order.valid(d):act("photo",Vector2.ZERO,false)
    else:act("sleeve"+str(Order.CORRECT),Vector2.ZERO,false)

func _sleeve(i:int)->Rect2:
    return Rect2(715+(i%2)*326,54+(i>>1)*248,288,214)

func _photo(rect:Rect2,reverse:bool)->void:
    sheet(rect,Color("fff5d9"))
    if reverse:
        var pt:=rect.position
        draw_line(pt+Vector2(42,114),pt+Vector2(509,114),Color("8f784658"),1.6)
        ink(Rect2(pt+Vector2(44,48),Vector2(465,52)),tr2("Maya  和外婆","Maya & Grandma"),32,PEN,false)
        ink(Rect2(pt+Vector2(44,152),Vector2(465,52)),tr2("访谈结束后，","After the interview,"),31,Color("644737"),false)
        ink(Rect2(pt+Vector2(44,204),Vector2(465,52)),tr2("她俩还在聊。","they kept on talking."),31,Color("644737"),false)
        ink(Rect2(pt+Vector2(253,321),Vector2(264,40)),tr2("原稿随底片留存","Draft filed with negative"),19,PEN)
    elif portrait:
        var area:=rect.grow(-rect.size.x*.036)
        var f:=minf(area.size.x/portrait.get_width(),area.size.y/portrait.get_height())
        draw_texture_rect(portrait,Rect2(area.get_center()-portrait.get_size()*f*.5,portrait.get_size()*f),false)

func _folded_stock(rect:Rect2,stock:Color)->void:
    var edge:=Vector2(rect.end.x,rect.position.y)
    var points:=PackedVector2Array([rect.position,edge-Vector2(60,0),edge+Vector2(0,60),rect.end,Vector2(rect.position.x,rect.end.y)])
    var uv:=PackedVector2Array()
    for p:Vector2 in points:uv.append((p-rect.position)/rect.size)
    draw_colored_polygon(Transform2D(0,Vector2(1,4))*points,Color("53291736"))
    draw_colored_polygon(points,stock)
    FibreLayer.polygon(self,points,uv)
    draw_polyline(points+PackedVector2Array([points[0]]),Color("86553091"),1.3,true)
    var flap:=PackedVector2Array([edge-Vector2(60,0),edge-Vector2(57,-57),edge+Vector2(0,60)])
    draw_colored_polygon(Transform2D(0,Vector2(-2,5))*flap,Color("65361745"))
    draw_colored_polygon(flap,Color("e0bf86"))
    draw_polyline(flap,Color("a77d52"),1.6,true)
    draw_line(flap[0],flap[2],Color("fff6d3"),2,true)

func _excerpts()->void:
    # Read the pencil marks on the same two pages the player can examine.
    # Keeping them at source avoids a second version of Maya's interview.
    var pages:Array=RECORDS.data["maya_truth:1"].pages
    var lang:=int(english)
    var col:=Color("493323")
    if not d.get("draft",false):
        var lift:=clampf((pointer-grab).length()*.68,0,82) if held=="draft" else 0.0
        sheet(FOLD.grow_individual(3,6+lift,4,8+lift),Color("edd2a2"))
        draw_set_transform(Vector2(0,-lift),0)
        _folded_stock(FOLD,Color("ffedc5"))
        ink(Rect2(95,202,450,56),pages[0].header[lang],31,PEN)
        draw_line(Vector2(115,269),Vector2(546,269),Color("95673689"),1.5)
        ink(Rect2(93,280,473,55),"Maya",29,col)
        draw_line(Vector2(57,379),Vector2(600,379),Color("b689565c"),2)
        draw_line(Vector2(57,381),Vector2(600,381),Color("fffcdf"),1.5)
        draw_set_transform(Vector2.ZERO)
        hot("draft",FOLD,true)
        return
    sheet(Rect2(45,53,554,310),Color("dcc096"))
    _folded_stock(Rect2(51,47,554,312),Color("fff0ca"))
    for y in [109,267]:
        draw_circle(Vector2(74,y),8,Color("986137"))
        draw_circle(Vector2(74,y+2),7,Color("dfbd91"))
    ink(Rect2(102,72,426,48),pages[0].header[lang],28,PEN,false)
    draw_line(Vector2(99,128),Vector2(557,128),Color("946f4685"),1.6)
    for n in 2:
        var y:=147+76*n
        var line:String=pages[0].pencil_quotes[n][lang]
        ink(Rect2(103,y,479,54),line,26,col,false)
        var extent:=minf(469,_ink_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x)
        draw_line(Vector2(101,y+48),Vector2(103+extent,y+46+n*4),Color("a4543977"),2,true)
    draw_line(Vector2(55,315),Vector2(600,315),Color("98593341"),2)
    draw_line(Vector2(55,317),Vector2(600,317),Color("fffadc"),1.5)
    sheet(Rect2(76,373,548,155),Color("f2dfb8"))
    ink(Rect2(111,387,485,45),pages[1].header[lang],25,Color("843f2f"),false)
    draw_line(Vector2(108,439),Vector2(588,439),Color("946f4685"),1.5)
    ink(Rect2(111,448,485,56),pages[1].pencil_quotes[0][lang],26,col,false)

func paint()->void:
    sheet(Rect2(652,6,733,583),Color("754d39"))
    sheet(Rect2(663,12,712,566),Color("dbbc8b"))
    draw_line(Vector2(691,19),Vector2(691,573),Color("6f412745"),5)
    for y in [100,183,402,483]:
        draw_circle(Vector2(680,y),9,Color("926a39"))
        draw_line(Vector2(650,y),Vector2(680,y),Color("614634"),7)
        draw_line(Vector2(650,y-2),Vector2(680,y-2),Color("f0d09b"),2)
    var labels:Dictionary={"interview":tr2("人物访谈","Interview"),"reading":tr2("读书会","Reading circle"),"sorting":tr2("早班分信","Morning sort")}
    for i in 4:
        var pocket:=_sleeve(i)
        sheet(pocket,Color("fcf0d4"))
        var window:=Rect2(pocket.position+Vector2(12,11),Vector2(264,143))
        if Order.SLEEVES[i][0]=="post":
            draw_texture_rect_region(ROOM,window,Rect2(166,245,2112,1144))
        elif shop:draw_texture_rect_region(shop,window,Rect2(1478,295,531,288))
        ink(Rect2(pocket.position+Vector2(9,160),Vector2(270,45)),labels[Order.SLEEVES[i][1]],25,PEN)
        if Order.ready(d) and i==Order.CORRECT:
            _photo(Rect2(pocket.position+Vector2(35,3),Vector2(219,155)),false)
        for side in [-1,1]:
            var corner:=pocket.get_center()+Vector2(side*pocket.size.x*.5,-pocket.size.y*.5)
            draw_colored_polygon(PackedVector2Array([corner,corner-Vector2(side*34,0),corner+Vector2(0,34)]),Color("825642"))
        if not Order.ready(d):hot("sleeve"+str(i),pocket)
    if Order.ready(d):
        _excerpts()
        return
    hot("photo",PRINT,true)
    var view:=PRINT
    if held=="photo":view.position=(pointer-grab+PRINT.position).clamp(-PRINT.size*.5,size-PRINT.size*.5)
    _photo(view,d.get("reverse",false))
    if held!="photo":
        ink(Rect2(51,505,564,51),tr2("翻回正面","Turn face up") if d.get("reverse",false) else tr2("翻看背面","Read the back"),23,PEN)
        hot("turn",Rect2(51,500,564,65))
        if Order.valid(d):
            sheet(Rect2(58,555,550,45),Color("ffefc9"))
            ink(Rect2(70,556,526,42),tr2("背面写着「访谈结束后，她俩还在聊。」","“After the interview, they kept on talking.”"),22,PEN)

func shadow_enabled()->bool:return false

func act(key:String,at:Vector2,drag:bool)->void:
    if Order.ready(d):
        if key=="draft":
            d.draft=true
            solve(tr2("同一场访谈，刊出来时，哪些话不见了？","It was the same interview. What was left out of the printed story?"))
        return
    if key=="photo" and drag:
        key=""
        for i in 4:
            if _sleeve(i).has_point(at):key="sleeve"+str(i)
        if key.is_empty():
            note(prompt())
            return
    if key in ["photo","turn"]:
        d.reverse=not d.get("reverse",false)
        d.read_back=true
        note(prompt(),"flip")
    elif key.begins_with("sleeve"):
        if not Order.valid(d):
            note(prompt(),"paper")
            return
        var i:=key.trim_prefix("sleeve").to_int()
        if i<0 or i>=4:return
        if Order.SLEEVES[i][0]!="bookshop":
            note(tr2("这是邮局的窗。合照里，两人身后是一排书。","These windows are at the post office. There are books behind the two women."),"paper")
        elif Order.SLEEVES[i][1]!="interview":
            note(tr2("书架对得上。不过照片背面提到的是读书会吗？","The shelves match. Does the pencil note mention a reading circle?"),"paper")
        else:
            d.sleeve=i
            note(prompt(),"paper")
