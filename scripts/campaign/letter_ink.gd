extends RefCounted

const Hand = preload("res://scripts/rebuild/character_handwriting.gd")
const Grandma = preload("res://scripts/campaign/first_letter_sheet.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")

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
    body.add_theme_font_size_override("normal_font_size",25 if english else 26)
    body.add_theme_constant_override("line_separation",3)
    body.bbcode_enabled=true
    var paragraphs:=PackedStringArray()
    for paragraph:String in words.split("\n\n"):
        var safe:=paragraph.replace("[","[lb]")
        if id=="food_application" and (paragraph.begins_with("我也要！") or paragraph.begins_with("Me too!")):
            safe="[i][color=#365971]"+safe+"[/color][/i]"
        elif id=="food_application" and paragraph in ["小浣熊","Raccoon"]:
            safe="[font_size=30]"+safe+"[/font_size]"
        elif id=="solmere" and (paragraph.begins_with("我拿到") or paragraph.begins_with("I got a box")):
            safe="[color=#825644]"+safe+"[/color]"
        paragraphs.append(safe)
    body.text="\n\n".join(paragraphs)
    if id=="last_letter":return
    var margin:=Control.new()
    margin.name="LetterMargin"
    margin.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(margin,leaf,Rect2(paper.position+Vector2(8,27),Vector2(25,70)))
    margin.draw.connect(func():_marks(margin,id,index))

static func _marks(c:Control,id:String,index:int)->void:
    var color:=Color("84786c")
    match id:
        "cat_letter":
            if index==0:
                c.draw_circle(Vector2(13,19),5.3,Color("886e78"),true,-1,true)
                for toe:Vector2 in [Vector2(4,14),Vector2(8,9),Vector2(14,8),Vector2(19,11)]:
                    c.draw_circle(toe,2.3,Color("886e78"),true,-1,true)
            else:
                for i in 3:c.draw_line(Vector2(3+i*4,4),Vector2(8+i*4,16+i),Color("c7b6a1"),1,true)
        "food_application":
            if index%2==0:
                for crumb:Vector2 in [Vector2(5,3),Vector2(12,11),Vector2(4,17)]:
                    c.draw_circle(crumb,1.8,Color("baa275"),true,-1,true)
            else:
                c.draw_line(Vector2(3,16),Vector2(20,6),color,1.4,true)
                for i in 3:c.draw_line(Vector2(6+i*4,14-i*2)-Vector2(2,5),Vector2(6+i*4,14-i*2)+Vector2(5,3),color,1,true)
        "visible":
            c.draw_polyline(PackedVector2Array([Vector2(5,20),Vector2(6,5),Vector2(17,2),Vector2(17,16)]),Color("66748c"),1.8,true)
            for pt:Vector2 in [Vector2(3,20),Vector2(15,16)]:c.draw_circle(pt,2.8,Color("66748c"),true,-1,true)
        "old_quarrel":
            if index%3==0:
                c.draw_polyline(PackedVector2Array([Vector2(2,22),Vector2(7,20),Vector2(11,22),Vector2(17,19)]),Color("998473"),1,true)
                c.draw_line(Vector2(1,20),Vector2(19,21),Color("847467"),1.2,true)
        "solmere":
            if index%3==0:
                for i in 3:
                    var tip:=Vector2(4+i*5,8+i*3)
                    var pencil_color:Color=[Color("b96957"),Color("b8944e"),Color("66878c")][i]
                    c.draw_line(tip+Vector2(0,3),tip+Vector2(0,18),pencil_color,3,true)
                    c.draw_line(tip,tip+Vector2(0,3),color,1.2,true)
