extends "res://scripts/puzzles/leaf.gd"
## An optional paper toy from the office. Never grants, retouches or interprets
## a photograph; the photo on its sleeve has already been earned on Day 3.
const Rail := preload("res://scripts/puzzles/album_route.gd")
const ROOM := preload("res://assets/authoring/post_office_20261120/post_office_base_no_clock.png")
const Bitmap := preload("res://scripts/rebuild/authored_bitmap.gd")
const BOOKSHOP := "res://assets/authoring/coastal_shop_interiors_20261206/bookstore.webp"
const STAMP := "res://modules/letter_office/wax_stamp.png"
const SEAL := preload("res://assets/faefever_v2/props/seal_mark.png")
const PHOTO := "res://assets/authoring/grandma_photos_20261206/maya_photo.png"
const VERMILION := Color("85362c")
const IVORY := Color("fff3d2")
const PEN := Color("34524a")
const SHADE := Color("371c1642")
const LABEL := Vector2(282,142)

class Letter extends Node2D:
    func _draw()->void:
        preload("res://scripts/puzzles/leaf.gd").envelope(self,Vector2.ZERO,94.0)

var carriers:Array[Node2D]=[]
var letter:Letter
var zoom_at:=-1000
var bump_at:=-1000
var glide_at:=-1000
var glide_from:=0.0
var flip_at:=-1000
var card_at:=-1000
var hover_at:=-1
# One clock drives both the motion and its last redraw. While a moving
# card is pressed its paper coordinate stays under the same fingertip.
var motion_ms:=0.0
var redraw_until:=0.0

func shadow_enabled()->bool:return false

func reset_transient()->void:
    glide_at=-1000
    flip_at=-1000
    zoom_at=-1000
    card_at=-1000
    bump_at=-1000

func _ready()->void:
    set_process(false)
    for id in 2:
        var carrier:=Node2D.new()
        carrier.name="PostRail" if id==0 else "WindowRail"
        add_child(carrier)
        carriers.append(carrier)
    letter=Letter.new()
    letter.name="PaperMail"
    carriers[0].add_child(letter)

func _animate(seconds:=0.39)->void:
    redraw_until=maxf(redraw_until,motion_ms+seconds*1000.0)
    set_process(true)

func _process(delta:float)->void:
    if _down=="tag" or _down=="mail":return
    motion_ms+=delta*1000.0
    queue_redraw()
    if motion_ms>=redraw_until:set_process(false)

func _fraction(start:int,duration:=260)->float:
    return smoothstep(0.0,float(duration),float(floori(motion_ms)-start))

func _progress()->float:
    return Rail.travel(d,float(d.get("slide",Rail.START)))

func _tile(id:int)->Rect2:
    var r:=Rail.tile(d,id)
    if held=="tile"+str(id) and _progress()<1.0:
        r.position=(r.position+pointer-grab).clamp(Vector2.ZERO,Vector2(1400,610)-r.size)
    return r

func _frame_home()->Vector2:
    if d.get("lifted",false) and not d.get("detail",false):
        return _tile(1).position+Vector2(442,126)
    return _tile(2).position + Vector2(470,124)

func _window_frame(center:Vector2)->Rect2:
    var side:=Vector2.ONE*Rail.LENS
    return Rect2(center-side/2,side)

func _pocket()->Rect2:
    return Rect2(_tile(3).position+Vector2(54,60),Vector2(333,175))

func _tag_center()->Vector2:
    return _tile(1).position+Vector2(314,166)

func paint()->void:
    letter.visible=false
    if d.get("photo",false):
        var full:=Rect2(250,5,900,600)
        _binding()
        sheet(full.grow(4),IVORY)
        pic(full,PHOTO)
        hot("photo",Rect2(0,0,1400,610))
        return
    _binding()
    var order:=[0,1,2,3]
    if held.begins_with("tile"):
        var top:=held.right(1).to_int()
        order.erase(top)
        order.append(top)
    for id:int in order:
        var r:=_tile(id)
        var key:="tile"+str(id)
        var lifted:bool=held==key or int(d.get("pick",-1))==id
        if lifted:draw_rect(Rect2(r.position+Vector2(7,11),r.size),SHADE)
        if id<2:sheet(r,Color("fff3d9"))
        elif lifted or int(d.get("slots",[0,1,2,3])[id])!=id:sheet(r,Color("f1dcae"))
        if _progress()<1.0:hot(key,r,true)
        match id:
            0:_post(r)
            1:_window(r)
            2:_sleeve(r)
            3:_archive(r)
        if id==(1 if d.get("lifted",false) else 2) and not d.get("detail",false) and held!="frame":_frame()
        if lifted:draw_rect(r.grow(1),Color("9b6744"),false,2.0,true)
    if not Rail.at_slot(d) or (floori(motion_ms)<card_at and not d.get("back",false)):
        _carried_mail()
    elif not d.get("filed",false):
        _route_tag()
    if held=="frame" and not d.get("detail",false):_frame()
    if held=="stamp":_stamp_in_hand()

func _binding()->void:
    # An open linen-bound album. The spine stays in place as prints slide.
    var cover:=Rect2(12,0,1376,609)
    sheet(cover,Color("435e53"))
    for side in 2:
        var page:=Rect2(26+674*side,7,674,588)
        sheet(Rect2(page.position+Vector2(0,6),page.size),Color("c4a176"))
        sheet(page,Color("f3dfb8"))
    for i in 16:
        var shade:=Color("65422c")
        shade.a=.12*pow(1.0-i/16.0,2)
        draw_rect(Rect2(698-2*i,8,2,586),shade)
        draw_rect(Rect2(700+2*i,8,2,586),shade)
    for i in 6:
        var thread:=Vector2(700,38+99*i)
        draw_line(thread,thread+Vector2(0,37),Color("b88e5b"),2,true)
        draw_line(thread+Vector2(1,0),thread+Vector2(1,37),Color("ffefc5"),1.5,true)

func _print_edge(r:Rect2,title:String,detail:=false)->void:
    # The two prints can be picked up by their white margins.
    var foot:=r.position+Vector2(15,223)
    ink(Rect2(foot+Vector2(7,1),Vector2(295,48)),title,24,PEN,false)
    if detail and _progress()<1.0:
        var tab:=Rect2(foot+Vector2(404,-1),Vector2(182,49))
        ink(tab,tr2("取回纸框","Lift frame"),21,VERMILION)
        hot("lift",tab)
    if _progress()<1.0:
        # A folded print corner replaces the floating menu icon.
        var corner:=r.position+Vector2(610,10)
        draw_colored_polygon([corner+Vector2(-48,0),corner+Vector2(-48,46),corner+Vector2(0,46)],SHADE)
        draw_colored_polygon([corner+Vector2(-45,0),corner+Vector2(-45,43),corner+Vector2(0,43)],Color("f4dfb4"))
        draw_colored_polygon([corner+Vector2(-45,0),corner,corner+Vector2(0,43)],Color("fdf5da"))

func _print_view(r:Rect2,source:Rect2)->void:
    # Crop the print inside a paper border. All locations remain in photo
    # coordinates, including the zoom and the two notches of the viewfinder.
    var area:=r.grow_individual(-11,-10,-11,-54)
    var crop:=Rect2(source.position+(area.position-r.position)/r.size*source.size,source.size*area.size/r.size)
    draw_texture_rect_region(ROOM,area,crop,Color("fff5e3"))
    draw_rect(area,Color("8e582536"),false,1.6,true)

func _post(r:Rect2)->void:
    _print_view(r,Rect2(812,664,1730,776))
    _print_edge(r,tr2("邮局柜台","Post office"))
    _mark(Vector2(r.end.x,r.position.y+Rail.TRACK*r.size.y),false,true)

func _window(r:Rect2)->void:
    var z:=_fraction(zoom_at) if d.get("detail",false) else 0.0
    var region:=Rect2(Rail.WIDE.position.lerp(Rail.INSET.position,z),Rail.WIDE.size.lerp(Rail.INSET.size,z))
    _print_view(r,region)
    var c:=Rail.aperture(r,z)
    # Follow the painted letter plate on the green door, even during the zoom.
    var slot_width:=223.0*r.size.x/region.size.x
    var cut:=Rect2(c-Vector2(slot_width*.5,5+5*z),Vector2(slot_width,10+10*z))
    draw_rect(cut,Color("60432f"))
    draw_line(cut.position,cut.position+Vector2(cut.size.x,0),Color("402820"),3.0,true)
    draw_line(cut.end-Vector2(cut.size.x,0),cut.end,Color("ffe8a6"),2.0,true)
    _print_edge(r,tr2("投信口","Letter slot"),d.get("detail",false))
    _mark(Vector2(r.position.x,c.y),true,true)
    if not d.get("detail",false):hot("slot",_window_frame(c))

func _sleeve(r:Rect2)->void:
    # The original portrait stays intact, tucked into a bookshop photo wallet.
    # The same window card can be lifted away without exposing any diagram.
    var photo:=Rect2(r.position+Vector2(29,26),Vector2(296,222))
    var center:=r.position+Vector2(470,124)
    sheet(Rect2(photo.position+Vector2(10,-6),photo.size),Color("d9bc90"))
    sheet(photo,Color("faebcb"))
    var shop:=Bitmap.texture(BOOKSHOP)
    if shop:
        draw_texture_rect_region(shop,photo.grow_individual(-11,-11,-11,-50),Rect2(1395,283,645,379),Color("fff2df"))
    ink(Rect2(photo.position+Vector2(10,174),Vector2(276,41)),tr2("书架之间 · 合照","Bookshop photograph"),22,PEN)
    for corner in [photo.position,photo.end]:
        var sign_corner:=1 if corner==photo.position else -1
        draw_colored_polygon([corner,corner+Vector2(34*sign_corner,0),corner+Vector2(0,34*sign_corner)],Color("c59c60"))
    hot("photo",photo)
    # A second postcard underneath shows the view through the post office door.
    # Picking up the paper frame leaves the same ink in place.
    var print_box:=Rect2(center-Vector2(94,88),Vector2(188,210))
    sheet(print_box,Color("faebcb"))
    draw_texture_rect_region(ROOM,print_box.grow_individual(-9,-9,-9,-40),Rect2(91,240,640,609),Color("fff5df"))
    if d.get("lifted",false) or held=="frame" or d.get("detail",false):
        ink(Rect2(print_box.position+Vector2(0,171),Vector2(188,34)),tr2("邮局门口","Front door"),20,PEN)

func _frame()->void:
    var aim:=_frame_home()
    var raised:bool=held=="frame" or d.get("lifted",false)
    if held=="frame":aim+=pointer-grab
    aim=aim.clamp(Vector2(103,97),Vector2(1297,469))
    var cut:=_window_frame(aim)
    var outline:=cut.grow_individual(18,18,18,54)
    var window:=_tile(1)
    if held=="frame" and window.encloses(cut):
        var source:=Rail.WIDE.position+(aim-window.position)/window.size*Rail.WIDE.size
        var span:=Vector2.ONE*153.0
        draw_texture_rect_region(ROOM,cut,Rect2(source-span/2,span))
        var rail_y:=aim.y+(Rail.SLOT.y-source.y)*Rail.LENS/span.y
        var slot_x:=aim.x+(Rail.SLOT.x-source.x)*Rail.LENS/span.x
        var enlarged:=Rect2(slot_x-111.5*Rail.LENS/span.x,rail_y-6,223.0*Rail.LENS/span.x,12)
        if cut.intersects(enlarged):draw_rect(cut.intersection(enlarged),Color("503525"))
    var rim:=cut.grow(9)
    draw_rect(Rect2(rim.position+Vector2(4,9),rim.size),SHADE,false,18)
    draw_rect(rim,PEN,false,18)
    draw_rect(cut.grow(2),Color("a9875e"),false,2)
    draw_rect(Rect2(outline.position.x,cut.end.y,outline.size.x,54),PEN)
    ink(Rect2(outline.position.x,cut.end.y+5,outline.size.x,40),tr2("放大投信口","Frame the slot"),22,IVORY)
    for x in [cut.position.x,cut.end.x]:
        draw_line(Vector2(x-11,aim.y),Vector2(x+11,aim.y),IVORY,4)
    var curl:=outline.position+Vector2(outline.size.x,0)
    if not raised and outline.has_point(get_local_mouse_position()):
        if hover_at<0:
            hover_at=floori(motion_ms)
            _animate(.31)
        curl.y-=2.0*_fraction(hover_at,300)
    else:hover_at=-1
    draw_colored_polygon([curl-Vector2(24,0),curl+Vector2(-3,21),curl+Vector2(-19,19)],Color("c6b285"))
    hot("frame",outline,true)

func _mark(seam:Vector2,right:bool,on_print:=false)->void:
    var radius:=41.0
    var half:=SEAL.get_size()*Vector2(0.5,1)
    var src:=Rect2(Vector2(0,0) if not right else Vector2(half.x,0),half)
    var dest:=Rect2(seam-Vector2(0 if right else radius,radius),Vector2(radius,radius*2))
    if on_print:
        var round_edge:=PackedVector2Array()
        for i in 25:
            var a:float=-PI*.5+float(i)*PI/24.0
            round_edge.append(seam+Vector2(cos(a)*(1.0 if right else -1.0),sin(a))*32.0)
        draw_colored_polygon(round_edge,Color("fbefcf"))
        var size:=Vector2(27,54)
        var origin:=seam-Vector2(0 if right else 27,27)
        draw_texture_rect_region(SEAL,Rect2(origin,size),src,Color("b9583edb"))
    else:
        draw_texture_rect_region(SEAL,dest,src)

func _archive(r:Rect2)->void:
    var pouch:=_pocket()
    var filed:=Rail.ready(d)
    var opened:bool=d.get("open",false) or filed or (held=="tag" and pouch.grow(36).has_point(pointer))
    var seam:=pouch.position+Vector2(45,56)
    sheet(pouch.grow(7),Color("cb9a61"))
    draw_rect(pouch,Color("986031"))
    if opened:
        draw_colored_polygon([pouch.position,pouch.position+Vector2(24,-32),pouch.position+Vector2(308,-32),pouch.position+Vector2(333,0)],Color("daaf71"))
    if filed:_draw_tag(Rect2(seam-Vector2(0,57),LABEL),true)
    sheet(Rect2(pouch.position,Vector2(45,125)),Color("f3d79f"))
    _mark(seam,false)
    if not opened:
        draw_colored_polygon([pouch.position+Vector2(45,0),pouch.position+Vector2(333,0),pouch.position+Vector2(333,80),pouch.position+Vector2(180,107),pouch.position+Vector2(45,78)],Color("dfb371"))
        for y in [79,116]:
            var pin:=pouch.position+Vector2(180,y)
            draw_circle(pin+Vector2(1,2),13,SHADE,true,-1,true)
            draw_circle(pin,12,Color("974a32"),true,-1,true)
            draw_circle(pin,4,Color("e2bd7e"),true,-1,true)
        draw_line(pouch.position+Vector2(190,80),pouch.position+Vector2(170,115),Color("784030"),3,true)
        draw_line(pouch.position+Vector2(170,80),pouch.position+Vector2(190,115),IVORY,2,true)
    elif not filed:
        draw_dashed_line(pouch.position+Vector2(47,12),pouch.position+Vector2(322,12),IVORY,2.0,7.0)
    var band:=Rect2(pouch.position+Vector2(0,129),Vector2(333,46))
    sheet(band,Color("f9da93"))
    draw_dashed_line(band.position+Vector2(8,7),band.position+Vector2(325,7),Color("ae8354"),2,6)
    ink(band,tr2("邮路卡","Route card") if not filed else tr2("已收好","Filed"),23,PEN)
    if not filed:hot("pouch",pouch.grow(9))
    var tool:=Rect2(r.position+Vector2(445,69),Vector2(104,119))
    if held!="stamp":pic(tool,STAMP)
    var area:=Rect2(r.position+Vector2(422,196),Vector2(150,44))
    ink(area,tr2("收件章","Postmark"),22,VERMILION)
    if not d.get("stamped",false):
        hot("stamp",Rect2(r.position+Vector2(425,65),Vector2(146,177)),true)
    else:
        draw_texture_rect(SEAL,Rect2(band.end-Vector2(82,77),Vector2(78,78)),false)

func _stamp_in_hand()->void:
    var pos:=_tile(3).position+Vector2(445,69)+pointer-grab
    pos=pos.clamp(Vector2.ZERO,Vector2(1296,491))
    pic(Rect2(pos,Vector2(104,119)),STAMP)

func _draw_tag(box:Rect2,back:bool)->void:
    sheet(box,Color("f8edc5"))
    if back:
        _mark(box.position+Vector2(0,57),true)
        ink(Rect2(box.position+Vector2(43,18),Vector2(226,39)),tr2("邮局 · 旧邮路","Post office leaflet"),23,PEN)
        ink(Rect2(box.position+Vector2(43,58),Vector2(226,39)),tr2("骑缝戳","Split postmark"),22,VERMILION)
    else:
        draw_texture_rect(SEAL,Rect2(box.position+Vector2(16,30),Vector2(78,78)),false)
        ink(Rect2(box.position+Vector2(102,23),Vector2(159,41)),tr2("旧邮路","Old route"),25)
        ink(Rect2(box.position+Vector2(102,70),Vector2(159,40)),tr2("翻到背面","Turn over"),21,VERMILION)
    draw_dashed_line(box.position+Vector2(13,123),box.end-Vector2(15,19),Color("a2724c"),2,9)

func _route_tag()->void:
    var c:=_tag_center()+Vector2(135,44)*(1.0-_fraction(card_at))
    if held=="tag":c+=pointer-grab
    c=c.clamp(LABEL/2,Vector2(1400,610)-LABEL/2)
    var f:=_fraction(flip_at,230)
    var back:bool=d.get("back",false)
    var projection:=Vector2(maxf(0.04,absf(1.0-2.0*f)),1.0)
    draw_set_transform(c,0,projection)
    _draw_tag(Rect2(-LABEL/2,LABEL),back if f>=0.5 else not back)
    draw_set_transform(Vector2.ZERO)
    var face:=LABEL*projection
    hot("tag",Rect2(c-face/2,face),true)

func _visible_distance()->float:
    return lerpf(glide_from,_progress(),_fraction(glide_at,300))

func _carried_mail()->void:
    var dist:=_visible_distance()
    if held=="mail":dist=Rail.travel(d,dist+(pointer.x-grab.x)/Rail.SIZE.x)
    var id:=Rail.carrier(dist)
    for i in 2:carriers[i].position=_tile(i).position
    if letter.get_parent()!=carriers[id]:
        letter.reparent(carriers[id],false)
    letter.position=Vector2((dist-id)*Rail.SIZE.x,Rail.TRACK*Rail.SIZE.y)
    letter.position.x-=sin(_fraction(bump_at,150)*PI)*10.0
    var c:=carriers[id].position+letter.position
    var delta:Vector2=(c-(_frame_home()+pointer-grab)).abs()
    letter.visible=not ((held=="frame" and delta.x<96 and delta.y<126 and maxf(delta.x,delta.y)>62)
        or (held.begins_with("tile") and held!="tile"+str(id) and _tile(held.right(1).to_int()).has_point(c)))
    if not Rail.at_slot(d):hot("mail",Rect2(c-Vector2(56,42),Vector2(112,84)),true)

func _seat()->void:
    d.seated=true
    d.erase("pick")
    if Rail.can_cross(d):
        note(tr2("邮戳合上了。把信滑进投信口吧。","The marks meet. Slide the letter into the slot."),"wood")
    else:
        note(tr2("邮戳还差一点。用纸框看看投信口。","The marks are uneven. Frame the letter slot."),"wood")

func _move_tile(id:int,at:Vector2,drag:bool)->void:
    if _progress()>=1.0:return
    var first:int=int(d.get("pick",-1))
    if not drag and first==-1:
        d.pick=id
        note(tr2("选另一张卡，或把这张拖过去。","Pick another panel or drag this one across."))
        return
    var other:=id
    if drag:
        first=id
        var moving:=Rail.tile(d,id)
        moving.position+=at-grab
        var post:=moving if id==0 else Rail.tile(d,0)
        var win:=moving if id==1 else Rail.tile(d,1)
        if id in [0,1] and absf(win.position.x-post.end.x)<34 and absf(win.position.y-post.position.y)<42:
            _seat()
            return
        for i in 4:
            if Rail.tile(d,i).has_point(at):other=i
    d.erase("pick")
    if first==other:
        note(tr2("卡片放回原处。","Panel put back."))
        return
    var slots:Array=d.get("slots",[0,1,2,3]).duplicate()
    var left:=int(slots[0])
    var right:=int(slots[1])
    if not drag and maxi(first,other)==1 and left%2==0 and left+1==right and not d.get("seated",false):
        _seat()
        return
    var was:=int(slots[first])
    slots[first]=int(slots[other])
    slots[other]=was
    d.slots=slots
    d.seated=false
    note(tr2("两张卡换了位置。","Panels exchanged."))

func _focus_window()->void:
    d.detail=true
    d.lifted=true
    zoom_at=floori(motion_ms)
    _animate()
    note(prompt() if Rail.can_cross(d) else tr2("两半邮戳一样高了。试试把相片拼在一起。","The marks are level. Slide the two prints together."),"tool")

func _push(desired:float,drag:bool)->void:
    var before:=_visible_distance()
    d.slide=Rail.travel(d,desired)
    glide_at=-1000 if drag else floori(motion_ms)
    glide_from=before
    if Rail.at_slot(d):
        card_at=floori(motion_ms) if drag else glide_at+300
        _animate(0.6)
        note(tr2("纸袋里弹出一张小卡。","A little card slips out of the pocket."),"flip")
    else:
        if not Rail.can_cross(d) and desired>=Rail.EDGE:
            bump_at=floori(motion_ms)+(0 if drag else 220)
            note(tr2("信停在半枚邮戳上了。","Only half a postmark at this edge."),"wood")
        else:note(prompt())
        _animate()

func act(key:String,at:Vector2,drag:bool)->void:
    if d.get("photo",false):
        d.erase("photo")
        note(prompt(),"flip")
        return
    if key.begins_with("tile"):
        _move_tile(key.right(1).to_int(),at,drag)
        return
    d.erase("pick")
    match key:
        "photo":
            d.photo=true
            note(tr2("书架之间 · 轻点放回","Between the bookshelves · Tap to return"),"flip")
        "frame":
            var frame:=_window_frame(_frame_home()+at-grab)
            d.lifted=true
            if drag and Rail.align(frame,Rail.tile(d,1)):
                _focus_window()
            else:
                note(tr2("把纸框两侧的白线对准投信口。","Match the white notches on the frame to the slot."))
        "slot":
            if d.get("lifted",false):_focus_window()
            else:note(tr2("投信口太小了，得先用纸框放大看。","Try the paper frame for a closer look."),"wood")
        "lift":
            if _progress()>=1.0:return
            d.detail=false
            d.lifted=false
            note(tr2("纸框已取回。","Frame lifted."))
        "mail":
            var desired:=_visible_distance()+(at.x-grab.x)/Rail.SIZE.x
            if not drag:desired=minf(1.035,_progress()+0.89) if _progress()<1.0 else Rail.STOP
            _push(desired,drag)
        "tag":
            if not Rail.at_slot(d):return
            if not drag:
                d.back=not d.get("back",false)
                flip_at=floori(motion_ms)
                _animate()
                note(prompt(),"flip")
            elif _pocket().grow(36).has_point(at):
                _file()
            else:note(tr2("纸卡的另一半戳还在袋口。","Look for the other half of the mark by the pocket."))
        "pouch":
            if Rail.can_file(d):_file()
            else:
                d.open=not d.get("open",false)
                note(tr2("袋边只印着半枚戳。","Only half a mark on the edge of this pocket."))
        "stamp":
            if not Rail.ready(d):
                note(tr2("邮路卡还没放回袋里。","The route card is still missing."),"wood")
            elif drag and not _pocket().grow(40).has_point(at):note(prompt())
            else:
                d.stamped=true
                solve(tr2("两半邮戳合上了。邮路卡回到了原来的折页里。","The marks match. The card belongs on this album page."))
        _:note(prompt())

func _file()->void:
    if not Rail.can_file(d):
        note(tr2("翻过来看看，有没有另一半印记？","Turn the card over. Is there another half?"))
        return
    d.filed=true
    d.open=true
    note(tr2("袋口的半枚戳，正好和卡背对上了。","The two halves of the mark fit together."),"paper")

func prompt()->String:
    if d.get("photo",false):return tr2("点一下放回合照。","Tap to put the photograph back.")
    if Rail.ready(d):return tr2("给收好的邮路卡盖章。","Stamp the filed route card.")
    if Rail.can_file(d):return tr2("找出另一半邮戳，把卡放回原来的袋子。","Find the missing half and put the card back in its pocket.")
    if Rail.at_slot(d):return tr2("翻看小卡背面。","Turn the little card over.")
    if Rail.can_cross(d):return tr2("戳对上了。把小信滑进投信口。","The marks match. Slide the letter into the slot.")
    if d.get("detail",false):return tr2("把两张相片边上的邮戳拼起来。","Join the postmark on the edges of the two prints.")
    return tr2("把柜台上的信送进门上的投信口。","Get the letter from the counter to the slot in the door.")

func hints()->Array:
    if d.get("photo",false):
        return [tr2("先把合照放回相册。","Return the photograph to the album first."),tr2("留意合照旁边的纸框。","Look beside the photograph for a frame."),tr2("轻点合照就能放回。","Tap the photo to put it back.")]
    if Rail.ready(d):
        return [tr2("卡放好了，还少最后一道手续。","The card is filed. One last mark to make."),tr2("找找袋口旁的印章。","Look for the stamp beside the pocket."),tr2("点印章，给邮路卡盖戳。","Tap the stamp to mark the route card.")]
    if Rail.can_file(d):
        return [tr2("卡背的半枚戳还缺另一半。","Half a postmark is missing from the back."),tr2("比一比卡背和袋口的弧线。","Compare the curves on the card and the pocket."),tr2("点袋口把卡片放回去。","Tap the pocket to file the card.")]
    if Rail.at_slot(d):
        return [tr2("露出的小卡有正反两面。","The little card has two sides."),tr2("卡背也有半枚戳。","The back has half a mark too."),prompt()]
    if Rail.can_cross(d):
        return [tr2("两半邮戳对上了。","The two halves match."),tr2("小信封能滑过接缝。","The letter can slide over the seam."),tr2("向右拖动小信，或逐次轻点它。","Drag the letter right or tap it in stages.")]
    if d.get("detail",false):
        return [tr2("看卡片的边缘。","Check the panel edges."),tr2("小信要从左往右走。","The mail travels left to right."),tr2("捏住相片一角，让投信口贴着柜台这张的右边。","Drag a print by its corner. Fit the door to the right of the counter.")]
    return [tr2("相片边上各有半枚邮戳，一高一低。","One half of the postmark sits higher than the other."),tr2("照片旁有个能拿起的纸框。","Lift the frame beside the photograph."),tr2("把纸框的白线对准收信口，也可以点纸框再点收信口。","Line the notches up with the slot, or tap the frame then the slot.")]

func assist()->void:
    if d.get("photo",false):act("photo",Vector2.ZERO,false)
    elif Rail.ready(d):act("stamp",Vector2.ZERO,false)
    elif Rail.can_file(d):_file()
    elif Rail.at_slot(d):act("tag",Vector2.ZERO,false)
    elif Rail.can_cross(d):act("mail",Vector2.ZERO,false)
    elif not d.get("detail",false):
        if not d.get("lifted",false):act("frame",Vector2.ZERO,false)
        else:_focus_window()
    else:
        d.slots=[0,1,2,3]
        _seat()
