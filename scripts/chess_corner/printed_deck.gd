extends RefCounted
const P=preload("res://scripts/ui/town_stationery.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Rules=preload("res://scripts/chess_corner/squares.gd")
const Post=preload("res://modules/letter_office/atelier/postage.gd")
const DARK:=Color("292a40")
const SUITS:=[DARK,Color("bb3536"),Color("214c4b"),Color("c44b26")]
const ISSUES:={
    "cross":"aic_202544", "echo":"aic_14624", "diag":"cma_106099",
    "color":"aic_12248", "wide":"aic_14620", "pair":"cma_139900",
    "flush":"aic_16568", "straight":"aic_81539", "triple":"aic_59927",
    "corners":"aic_76706", "scraps":"aic_47661", "choice":"cma_139905",
    "refresh":"aic_20545", "center":"aic_76033", "edges":"cma_95272"
}

static func mount_stamp(parent:Control,key:String,box:Rect2)->Control:
    var stamp:=P.quiet(Control.new(),parent,box)
    stamp.name="Issue_"+key
    stamp.draw.connect(Post.paint.bind(stamp,Rect2(Vector2.ZERO,box.size),ISSUES[key]))
    return stamp

const RED:=Color("be4235")

const CORNERS:=[Vector2(43,37),Vector2(91,37),Vector2(43,145),Vector2(91,145)]
const MIDDLE:=[Vector2(43,91),Vector2(91,91)]
const INNER:=[Vector2(43,73),Vector2(91,73),Vector2(43,109),Vector2(91,109)]

static func rank_label(id:int)->String:
    var n:=Rules.rank_of(id)
    return {1:"A",11:"J",12:"Q",13:"K"}.get(n,str(n))

static func caption(id:int,en:bool)->String:
    return (["Spades","Hearts","Clubs","Diamonds"] if en else ["黑桃","红桃","梅花","方块"])[Rules.suit(id)]+" "+rank_label(id)

static func spots(v:int)->Array:
    var out:=[]
    if v<=3:
        out=[Vector2(67,44),Vector2(67,138)]
    else:out.append_array(CORNERS)
    if v>=9:out.append_array(INNER)
    elif v>=6:out.append_array(MIDDLE)
    if v in [7,8,10]:out.append(Vector2(67,62 if v<9 else 55))
    if v in [8,10]:out.append(Vector2(67,120 if v<9 else 127))
    if v in [3,5,9]:out.append(Vector2(67,91))
    return out

static func pip(c:Control,s:int,p:Vector2,r:float,ink:Color,invert:=false)->void:
    var v:=r*(-1 if invert else 1)
    if s==3:
        c.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r*1.12),p+Vector2(.81*r,0),p+Vector2(0,r*1.12),p-Vector2(.81*r,0)]),ink)
        return
    if s!=1:
        c.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-v*.4),p+Vector2(-v*.19,v*.71),p+Vector2(-v*.44,v),p+Vector2(v*.44,v),p+Vector2(v*.19,v*.71)]),ink)
    if s==2:
        for offset in [Vector2(0,-.53),Vector2(-.48,.15),Vector2(.48,.15)]:c.draw_circle(p+offset*v,.53*r,ink,true,-1,true)
    else:
        var a:=v if s==1 else -v
        for i in [-1,1]:c.draw_circle(p+Vector2(i*a*.43,-a*.31),r*.54,ink,true,-1,true)
        c.draw_colored_polygon(PackedVector2Array([p+Vector2(-.93*a,-.12*a),p+Vector2(0,a),p+Vector2(.93*a,-.12*a),p+Vector2(0,-.51*a)]),ink)

static func art(b:Control,id:int)->void:
    var s:=Rules.suit(id)
    var rank:=Rules.rank_of(id)
    var ink:Color=SUITS[s]
    var ratio:=b.size/Vector2(134,182)
    b.draw_set_transform(Vector2.ZERO,0,ratio)
    if b.size.x>95:
        var rim:=Color(ink,.28)
        for i in 2:
            b.draw_set_transform(Vector2.ZERO if not i else b.size,PI*i,ratio)
            b.draw_polyline(PackedVector2Array([Vector2(38,9),Vector2(122,9),Vector2(125,12),Vector2(125,120)]),rim,1.7,true)
    for k in 2:
        b.draw_set_transform(Vector2.ZERO if not k else b.size,PI*k,ratio)
        b.draw_string(UI.ACTION_FONT,Vector2(3,33),rank_label(id),HORIZONTAL_ALIGNMENT_CENTER,31,26 if rank==10 else 31,ink)
        pip(b,s,Vector2(18,48),9.4,ink)
    b.draw_set_transform(Vector2.ZERO,0,ratio)
    if rank==1:
        b.draw_arc(Vector2(67,91),39,0,TAU,72,Color("c29c67"),1.7,true)
        pip(b,s,Vector2(67,91),27,ink)
    elif rank>10:
        # Use the same postage collection and paper edge as the writing desk.
        var issue:String=["aic_121377","cma_139866","aic_81537"][rank-11]
        Post.paint(b,Rect2(27,42,80,98),issue)
        pip(b,s,Vector2(67,25),9,ink)
        pip(b,s,Vector2(67,157),9,ink,true)
    else:
        for p:Vector2 in spots(rank):
            pip(b,s,p,11.5 if rank>=6 else 13.5,ink,p.y>94)
    b.draw_set_transform_matrix(Transform2D.IDENTITY)

static func button(parent:Control,tag:String,box:Rect2,live:bool)->Button:
    var b:=Button.new()
    b.name=tag
    b.focus_mode=Control.FOCUS_ALL if live else Control.FOCUS_NONE
    b.mouse_filter=Control.MOUSE_FILTER_STOP if live else Control.MOUSE_FILTER_IGNORE
    b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    b.pivot_offset=box.size*.5
    UI.place(b,parent,box)
    return b

static func skins(b:Button,empty:bool,chosen:=false)->void:
    for state in ["normal","pressed","focus","hover","disabled"]:
        var hot:bool=state in ["hover","pressed"]
        var skin:=StyleBoxFlat.new()
        skin.bg_color=(Color("79b5a464") if hot else Color("03252748")) if empty else (Color("fffdf1") if hot else Color("fff6e4"))
        skin.set_corner_radius_all(9)
        skin.set_border_width_all(4 if chosen else 2)
        skin.border_color=Color("ffd16a") if chosen or hot or state=="focus" else (Color("c0e5c547") if empty else Color("dcbc93"))
        if state=="focus":skin.bg_color=Color.TRANSPARENT
        elif not empty:
            skin.border_width_bottom=6 if chosen else 4
            skin.shadow_color=Color("180e17aa")
            skin.shadow_offset=Vector2(0,8 if chosen or hot else 5)
            skin.shadow_size=10 if chosen or hot else 5
        b.add_theme_stylebox_override(state,skin)

static func face(parent:Control,id:int,box:Rect2,tag:String,en:bool,live:=false,selected:=false)->Button:
    var b:=button(parent,tag,box,live)
    skins(b,id<0,selected)
    if id<0:
        b.accessibility_name=("Empty square " if en else "空格 ")+tag
        b.draw.connect(func():
            if b.get_meta("guide",false):return
            var k:=b.size*.5
            if tag=="Slot4":
                var rose:=PackedVector2Array()
                for i in 16:
                    var span:=19 if i%4==0 else (9 if i%2==0 else 4)
                    rose.append(k+Vector2.from_angle(i*PI/8)*span)
                b.draw_colored_polygon(rose,Color("dce3b3ab"))
            else:
                b.draw_polyline(PackedVector2Array([k+Vector2(0,-8),k+Vector2(5,0),k+Vector2(0,8),k+Vector2(-5,0),k+Vector2(0,-8)]),Color("c8e4cb70"),1.4,true))
    else:
        b.accessibility_name=caption(id,en)
        b.draw.connect(art.bind(b,id))
    return b

static func backing(parent:Control,box:Rect2)->Control:
    var card:=P.paint(parent,box,Color("f1e7c9"),10,4)
    var inner:=P.paint(card,Rect2(Vector2.ZERO,box.size).grow(-5),Color("a4382a"),7)
    # A small air-mail envelope, printed with the same two inks as the pips.
    inner.draw.connect(func():
        var cream:=Color("fff0c8")
        var mid:=inner.size*.5
        inner.draw_rect(Rect2(Vector2.ZERO,inner.size).grow(-5),cream,false,1.4,true)
        for y in range(5):
            for x in range(3):
                var at:=mid+Vector2(x-1,y-2)*Vector2(23,22)
                if absf(at.y-mid.y)>16:pip(inner,3,at,3.4,Color(cream,.64))
        var r:=Rect2(mid-Vector2(24,16),Vector2(48,32))
        inner.draw_rect(r,cream,false,2.8,true)
        inner.draw_polyline(PackedVector2Array([r.position,mid+Vector2(0,4),Vector2(r.end.x,r.position.y)]),cream,2.5,true))
    return card
