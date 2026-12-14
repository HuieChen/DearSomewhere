extends "res://scripts/puzzles/leaf.gd"
## The reference print is a copy. The original remains in the loft.
const Order:=preload("res://scripts/puzzles/album_route.gd")
const PHOTO := "res://assets/authoring/grandma_photos_20261206/maya_photo.png"
const ROOM := preload("res://assets/authoring/post_office_20261120/post_office_base_no_clock.png")
const Bitmap := preload("res://scripts/rebuild/authored_bitmap.gd")
const BOOKSHOP := "res://assets/authoring/coastal_shop_interiors_20261206/bookstore.webp"
const PEN := Color("34524a")
const PRINT := Rect2(58,76,550,399)
var portrait:Texture2D
var shop:Texture2D

func _ready()->void:
    portrait=load(PHOTO)
    shop=Bitmap.texture(BOOKSHOP)

func prompt()->String:
    if Order.ready(d):return tr2("照片归位了。翻开照片下的原稿。","The print is back in place. Lift the draft behind it.")
    if d.get("reverse",false):return tr2("背面记着拍摄缘由。翻回正面，看看是在哪里拍的。","The note gives the occasion. Turn the print back to see where it was taken.")
    if Order.valid(d):return tr2("对照背景和背面的字，把照片放回对应的相袋。","Match the background and the note. Slip the print into its pocket.")
    return tr2("这张合照从相册里滑出来了。点照片翻面，找找拍摄的线索。","A print slipped out. Tap it to check the photographer’s notes on the back.")

func hints()->Array:
    if Order.ready(d):return [prompt(),tr2("照片下露出一页纸。","A page sticks out below the print."),prompt()]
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
            var tab:=Rect2(pocket.position+Vector2(-4,218),Vector2(298,54))
            sheet(tab,Color("f7e9bd"))
            ink(tab,tr2("访谈原稿  ·  Maya","Interview draft  ·  Maya"),23,Color("81412e"))
            hot("draft",tab)
        for side in [-1,1]:
            var corner:=pocket.get_center()+Vector2(side*pocket.size.x*.5,-pocket.size.y*.5)
            draw_colored_polygon(PackedVector2Array([corner,corner-Vector2(side*34,0),corner+Vector2(0,34)]),Color("825642"))
        if not Order.ready(d):hot("sleeve"+str(i),pocket)
    if Order.ready(d):
        ink(Rect2(24,207,610,69),tr2("Maya 和外婆  ·  书店","Maya & Grandma  ·  Bookshop"),34,PEN)
        ink(Rect2(35,287,590,48),tr2("访谈原稿也夹在这里。","The interview draft was tucked in with the print."),23)
        return
    hot("photo",PRINT,true)
    var view:=PRINT
    if held=="photo":view.position=(pointer-grab+PRINT.position).clamp(-PRINT.size*.5,size-PRINT.size*.5)
    _photo(view,d.get("reverse",false))
    if held!="photo":
        ink(Rect2(51,505,564,51),tr2("翻回正面","Turn face up") if d.get("reverse",false) else tr2("翻看背面","Read the back"),23,PEN)
        hot("turn",Rect2(51,500,564,65))

func shadow_enabled()->bool:return false

func act(key:String,at:Vector2,drag:bool)->void:
    if Order.ready(d):
        if key=="draft":
            d.draft=true
            solve(tr2("书店的合照背后夹着访谈原稿。对照刊印本读一读。","The draft was behind the bookshop print. Compare it with the published text."))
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
