extends RefCounted

const Hand = preload("res://scripts/rebuild/character_handwriting.gd")
const Grandma = preload("res://scripts/campaign/first_letter_sheet.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")

const SIZE_OFFSET:={
    "cat_letter":Vector2i(2,5),
    "food_application":Vector2i(3,5),
    "old_quarrel":Vector2i(-1,-1),
    "visible":Vector2i(0,2),
    "solmere":Vector2i(-2,-1),
    "last_letter":Vector2i(0,1),
}
const WRITERS:=["cat_letter","food_application","old_quarrel","visible","solmere","last_letter"]

# Small marks sit in the margin of the actual sheet and move with its ink.
static func apply(body:RichTextLabel,leaf:Control,paper:Rect2,id:String,words:String,english:bool,index:int)->void:
    var face:Font = Hand.PEN
    var ink:=Color("494443")
    match id:
        "cat_letter":
            face=Hand.MARKER
            ink=Color("50485b")
        "food_application":
            face=Hand.ROUND
            ink=Color("514734")
        "old_quarrel":
            face=Hand.FINE
            ink=Color("5d4c42")
        "visible":
            face=Hand.LOOSE
            ink=Color("384a77")
        "solmere":
            face=Hand.MARKER
            ink=Color("334d63")
        "last_letter":
            face=Grandma.EN_HAND if english else Grandma.ZH_HAND
            ink=Color("51443d")
    if english and id in ["cat_letter","visible","food_application"]:face=Hand.LATIN if id!="food_application" else Hand.ROUND
    var hand:=FontVariation.new()
    hand.base_font=face
    hand.fallbacks=[Hand.LATIN,Hand.PEN,Hand.FALLBACK]
    hand.variation_embolden=.17 if id=="food_application" else 0.0
    hand.variation_transform=Transform2D(Vector2(1,0),Vector2(-.095 if id in ["cat_letter","visible"] else 0.0,1),Vector2.ZERO)
    body.add_theme_font_override("normal_font",hand)
    body.add_theme_color_override("default_color",ink)
    var inset:=Vector2(paper.size.x*.055,paper.size.y*.046)
    var box:=paper.grow_individual(-inset.x,-inset.y,-inset.x,-paper.size.y*.105)
    body.position=box.position
    body.size=box.size
    var point_size:=roundi(paper.size.y*(25.0 if english else 26.0)/812.0)
    var offset:Vector2i=SIZE_OFFSET[id]
    point_size+=roundi((offset.y if english else offset.x)*paper.size.y/740.0)
    body.add_theme_font_size_override("normal_font_size",point_size)
    body.add_theme_constant_override("line_separation",2)
    if id=="food_application":
        body.add_theme_font_override("italics_font",Hand.LATIN if english else Hand.LOOSE)
        body.add_theme_font_size_override("italics_font_size",point_size)
    body.bbcode_enabled=true
    var paragraphs:=PackedStringArray()
    for paragraph:String in words.split("\n\n"):
        var safe:=paragraph.replace("[","[lb]")
        if id=="food_application" and (paragraph.begins_with("我也要！") or paragraph.begins_with("Me too!")):
            safe="[i][color=#365971]"+safe+"[/color][/i]"
        elif id=="food_application" and paragraph in ["小浣熊","Raccoon"]:
            safe="[font_size="+str(point_size+3)+"]"+safe+"[/font_size]"
        elif id=="solmere" and (paragraph.begins_with("我拿到") or paragraph.begins_with("I got the colored pencils")):
            safe="[color=#825644]"+safe+"[/color]"
        paragraphs.append(safe)
    body.text="\n\n".join(paragraphs)
    if id!="last_letter":
        margin_art(leaf,paper,id,index)

static func margin_art(leaf:Control,paper:Rect2,id:String,index:int)->void:
    if id not in WRITERS or id=="last_letter":return
    if id=="old_quarrel":
        var folds:=Control.new()
        folds.mouse_filter=Control.MOUSE_FILTER_IGNORE
        UI.place(folds,leaf,paper)
        folds.draw.connect(func():
            var a:=Vector2(folds.size.x*.025,folds.size.y*.483)
            var b:=Vector2(folds.size.x*.977,folds.size.y*.491)
            folds.draw_line(a,b,Color("82674728"),1.4,true)
            folds.draw_line(a+Vector2.DOWN*2,b+Vector2.DOWN*2,Color("fff6db78"),1.2,true))
    var margin:=Control.new()
    margin.name="LetterMargin"
    margin.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var unit:=paper.size.y/812.0
    var corner:=Vector2(paper.position.x+paper.size.x*.085,paper.end.y-70*unit)
    if id in ["visible","solmere"]:
        corner.x=paper.end.x-paper.size.x*.085-88*unit
    if id=="cat_letter" and index==0 and paper.size.y>paper.size.x:
        corner=paper.position+Vector2(paper.size.x*.74,paper.size.y*.042)
    UI.place(margin,leaf,Rect2(corner,Vector2(98,52)*unit))
    margin.draw.connect(func():
        margin.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*unit)
        _marks(margin,id,index))

static func stroke(c:Control,points:PackedVector2Array,color:Color,width:=1.7)->void:
    c.draw_polyline(points,color,width,true)

static func _marks(c:Control,id:String,index:int)->void:
    match id:
        "cat_letter":
            var ink:=Color("9b7982")
            for offset:Vector2 in [Vector2(12,22),Vector2(39,9)]:
                c.draw_circle(offset+Vector2(3,7),5.4,ink,true,-1,true)
                c.draw_circle(offset+Vector2(7,7),3.7,ink,true,-1,true)
                for toe:Vector2 in [Vector2(-3,3),Vector2(1,-2),Vector2(6,-3),Vector2(11,1)]:
                    c.draw_circle(offset+toe,2.3,ink,true,-1,true)
            for i in 3:
                stroke(c,[Vector2(65+i*4,21+i),Vector2(69+i*4,14),Vector2(71+i*4,9)],Color("bca596"),1.05)
        "food_application":
            var pencil:=Color("766452")
            if index>0:
                var mask:=Color("7a7061")
                stroke(c,[Vector2(5,14),Vector2(6,4),Vector2(15,10),Vector2(25,9),Vector2(33,4),Vector2(34,17),Vector2(38,22),Vector2(28,30),Vector2(20,33),Vector2(11,29),Vector2(2,21),Vector2(5,14)],mask)
                stroke(c,[Vector2(6,19),Vector2(13,21),Vector2(17,24)],mask,3.2)
                stroke(c,[Vector2(22,24),Vector2(27,20),Vector2(33,19)],mask,3.2)
                c.draw_circle(Vector2(20,27),2.2,mask,true,-1,true)
            else:c.draw_arc(Vector2(22,18),16,.42,3.51,19,Color("c2a57b"),2.6,true)
            if index==0:c.draw_arc(Vector2(23,18),17,.73,2.15,12,Color("d0b88c"),1.4,true)
            for pt:Vector2 in [Vector2(11,9),Vector2(19,10),Vector2(16,16)]:
                c.draw_circle(pt,1.8,Color("b1976e"),true,-1,true)
            stroke(c,[Vector2(47,29),Vector2(75,17),Vector2(81,11),Vector2(82,20),Vector2(75,17)],pencil)
            for i in 4:
                var p:=Vector2(51+i*5,27-i*2)
                stroke(c,[p+Vector2(-1,-6),p,p+Vector2(4,4)],pencil,1.3)
        "old_quarrel":
            var graphite:=Color("ad9685")
            for i in 2:
                var dy:=float(i)*4
                stroke(c,[Vector2(8,21+dy),Vector2(15,18+dy),Vector2(19,22+dy),Vector2(26,17+dy),Vector2(33,19+dy),Vector2(40,16+dy)],graphite,1.25)
            stroke(c,[Vector2(5,24),Vector2(24,20),Vector2(42,18)],Color("867365"),1.8)
            stroke(c,[Vector2(7,17),Vector2(24,21),Vector2(44,24)],Color("907d70"),1.4)
        "visible":
            var blue:=Color("65799b")
            c.draw_arc(Vector2(53,24),16,PI+.07,TAU-.12,16,blue,2.1,true)
            c.draw_arc(Vector2(53,24),19,PI+.30,TAU-.35,16,blue,1.2,true)
            for x in [37,65]:
                stroke(c,[Vector2(x,22),Vector2(x+4,21),Vector2(x+5,31),Vector2(x+1,33),Vector2(x,22)],blue)
            stroke(c,[Vector2(67,32),Vector2(73,38),Vector2(80,38),Vector2(85,32)],blue,1.2)
            stroke(c,[Vector2(10,23),Vector2(10,9),Vector2(21,6),Vector2(21,20)],blue,1.6)
            for p:Vector2 in [Vector2(8,23),Vector2(19,20)]:c.draw_circle(p,2.7,blue,true,-1,true)
        "solmere":
            var blue:=Color("68849a")
            stroke(c,[Vector2(8,16),Vector2(20,14),Vector2(28,17),Vector2(39,13),Vector2(52,13),Vector2(50,32),Vector2(37,32),Vector2(28,35),Vector2(19,31),Vector2(7,31),Vector2(8,16)],blue)
            stroke(c,[Vector2(28,17),Vector2(28,34)],blue,1.2)
            for i in 3:
                var tip:=Vector2(58+i*6,28+i*2)
                var col:Color=[Color("b16f60"),Color("b8964d"),Color("729581")][i]
                stroke(c,[tip+Vector2(0,-4),tip+Vector2(9,-21)],col,3.1)
                stroke(c,[tip+Vector2(0,-4),tip+Vector2(-1,-1)],Color("796b55"),1.3)
