extends RefCounted
const P=preload("res://scripts/ui/town_stationery.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Rules=preload("res://scripts/chess_corner/squares.gd")
const DARK:=Color("193d49")
const RED:=Color("be4235")
const BACK=preload("res://assets/authoring/tarot_table/back.webp")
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

static func art(b:Control,id:int,seal:Texture2D)->void:
    var s:=Rules.suit(id)
    var rank:=Rules.rank_of(id)
    var ink:=RED if s%2 else DARK
    var ratio:=b.size/Vector2(134,182)
    for k in 2:
        b.draw_set_transform(Vector2.ZERO if not k else b.size,PI*k,ratio)
        b.draw_string(UI.ACTION_FONT,Vector2(3,33),rank_label(id),HORIZONTAL_ALIGNMENT_CENTER,31,26 if rank==10 else 31,ink)
        pip(b,s,Vector2(18,48),9.4,ink)
    b.draw_set_transform(Vector2.ZERO,0,ratio)
    if rank==1 or rank>10:
        var box:=Rect2(22,43,90,94)
        b.draw_circle(Vector2(67,91),48,Color("e6be7335"),true,-1,true)
        b.draw_texture_rect(seal,box,false)
        pip(b,s,Vector2(67,23),10.5,ink)
        pip(b,s,Vector2(67,159),10.5,ink,true)
    else:
        for p:Vector2 in spots(rank):pip(b,s,p,13 if rank>=6 else 15,ink,p.y>94)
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
        skin.bg_color=(Color("326566") if hot else Color("0e3c3c")) if empty else (Color("fffbed") if hot else Color("fff5db"))
        skin.set_corner_radius_all(11)
        skin.set_border_width_all(4 if chosen else 2)
        skin.border_color=Color("ffbf53") if chosen or hot or state=="focus" else (Color("85a58d") if empty else Color("dbba87"))
        if state=="focus":skin.bg_color=Color.TRANSPARENT
        elif not empty:
            skin.shadow_color=Color("15161880")
            skin.shadow_offset=Vector2(0,8 if chosen or hot else 5)
            skin.shadow_size=10 if chosen or hot else 5
        b.add_theme_stylebox_override(state,skin)

static func face(parent:Control,id:int,box:Rect2,tag:String,en:bool,live:=false,selected:=false)->Button:
    var b:=button(parent,tag,box,live)
    skins(b,id<0,selected)
    if id<0:
        b.accessibility_name=("Empty square " if en else "空格 ")+tag
        b.draw.connect(func():
            var k:=b.size*.5
            b.draw_circle(k,20,Color("91b89c75"),false,1.5,true)
            b.draw_line(k-Vector2(9,0),k+Vector2(9,0),Color("a5bfae90"),2,true)
            b.draw_line(k-Vector2(0,9),k+Vector2(0,9),Color("a5bfae90"),2,true))
    else:
        b.accessibility_name=caption(id,en)
        b.draw.connect(art.bind(b,id,P.emblem({1:3,11:1,12:2,13:0}.get(Rules.rank_of(id),0))))
    return b

static func backing(parent:Control,box:Rect2)->Control:
    var backing_card:=P.paint(parent,box,Color("ffeac2"),10,6)
    var paper:=P.picture(backing_card,BACK,Rect2(Vector2.ZERO,box.size).grow(-6))
    paper.stretch_mode=TextureRect.STRETCH_SCALE
    return backing_card
