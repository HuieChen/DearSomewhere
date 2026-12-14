extends Button
## The paper belongs to the counter. Earlier sealed saves still use these lines.
const UI=preload("res://scripts/ui/paper_ui.gd")
const HAND=preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf")
const CHANGES={
    "c13_0180":["门牌换过了。信封上这个旧职务，是您以前用过的吗？","The street was renumbered. Is that your old job title on the envelope?"],
    "c13_0181":["是我的。封口还好好的。\n你先坐，我看看。","It is. Still sealed, too.\nHave a seat while I read it."],
    "c13_0183":["寄信的是艾琳？","Is that from Irene?"],
    "c13_0185":["你们怎么认识的？","How did you meet?"],
    "c13_0187":["她知道是母亲让她先走的吗？","Did she know her mother wanted her to go ahead?"],
    "c13_0188":["她怪了我好多年。\n成年以后知道了真相，才开始写信。","She blamed me for years.\nShe only started writing when she learned the truth as an adult."],
    "c13_0191":["隔了这么久，她还记得。","After all this time, she still remembers."]
}
const NOTE=["旧址已经停用。旧职务和换号前的门牌都指向树下棋摊。","The address has expired. The former title and old street number both point to the chess stall."]

var english:=false
var spread:=false
func mount(desk:Control,en:bool)->void:
    english=en
    name="AddressChanges"
    flat=true
    for key in ["normal","hover","pressed","disabled","focus"]:add_theme_stylebox_override(key,StyleBoxEmpty.new())
    mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    accessibility_name="Unfold the address changes" if en else "展开门牌变更单"
    UI.place(self,desk,Rect2(512,142,423,133))
    pivot_offset=Vector2(208,61)
    rotation=-.04
    pressed.connect(func():
        spread=not spread
        size.y=322 if spread else 133
        position.y=45 if spread else 142
        rotation=.014 if spread else -.04
        accessibility_name=("Fold the slip" if en else "折起变更单") if spread else ("Unfold the slip" if en else "展开变更单")
        queue_redraw())

func _draw()->void:
    var paper:=Rect2(Vector2.ZERO,size)
    draw_rect(Rect2(Vector2(4,6),size),Color("41261745"))
    draw_rect(paper,Color("f8eccd"))
    draw_rect(Rect2(0,0,423,125),Color("f2e2be"))
    preload("res://scripts/ui/paper_fibre.gd").rect(self,paper)
    draw_line(Vector2(0,125),Vector2(423,125),Color("8a553749"),3)
    draw_line(Vector2(0,128),Vector2(423,128),Color("fff6da"),2)
    _ink("STATION ROAD   /   Renumbering" if english else "车站路  ·  门牌变更单",0,423,44,25,Color("324b46"))
    draw_line(Vector2(26,60),Vector2(397,60),Color("7a4d34ac"),1.3)
    for col in 2:
        var x:=20+col*192
        _ink((["Former No.","New No."] if english else ["旧门牌","现门牌"])[col],x,191,100,22)
        if spread:
            for row in 3:_ink(str(10+2*row+14*col),x,191,161+47*row,27)
    if spread:
        for i in 3:draw_line(Vector2(22,173+47*i),Vector2(401,173+47*i),Color("674f3450"),1.3)
        draw_line(Vector2(212,72),Vector2(212,267),Color("674f3444"),1.3)
        _ink("Even numbers   ·   by the chess stall" if english else "双号一侧    树下棋摊旁",0,423,302,20,Color("754738"))
    else:
        draw_colored_polygon(PackedVector2Array([Vector2(389,133),Vector2(423,100),Vector2(389,100)]),Color("d4b48b"))
    if has_focus() or is_hovered():draw_rect(paper.grow(-3),Color("88664666"),false,2.0)

func _ink(words:String,x:int,w:int,y:int,px:int,col:=Color("4b4039"))->void:
    draw_string(HAND,Vector2(x,y),words,HORIZONTAL_ALIGNMENT_CENTER,w,px,col)
