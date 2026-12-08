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
        margin_art(leaf,paper,id,index,words)

const IMPRESSIONS=preload("res://assets/art/letter_impressions/ink.png")
const CUTS:={
    "cat":Rect2(97,136,260,224),"dog":Rect2(490,116,342,280),
    "raccoon":Rect2(214,81,489,708),"gull":Rect2(944,62,712,740),
    "fish":Rect2(57,597,336,133),"headphones":Rect2(493,514,317,293),
    "pencils":Rect2(140,154,1486,628),"revision":Rect2(1384,553,321,220)
}

const SHORE_TRACKS=preload("res://assets/art/letter_impressions/shore_tracks.png")
const COLORED_PENCILS=preload("res://assets/art/letter_impressions/pencils.png")
const PRINT_INK=preload("res://scripts/campaign/footprint_ink.gdshader")

static func impression(parent:Control,kind:String,centre:Vector2,width:float,tilt:float,opacity:float)->TextureRect:
    var stamp:=TextureRect.new()
    var piece:=AtlasTexture.new()
    piece.atlas=IMPRESSIONS
    if kind in ["raccoon","gull"]:
        piece.atlas=SHORE_TRACKS
        var pigment:=ShaderMaterial.new()
        pigment.shader=PRINT_INK
        pigment.set_shader_parameter("pigment",Color("806249") if kind=="raccoon" else Color("a67e4e"))
        stamp.material=pigment
    elif kind=="pencils":piece.atlas=COLORED_PENCILS
    piece.region=CUTS[kind]
    piece.filter_clip=true
    stamp.name=kind.capitalize()+"Impression"
    stamp.texture=piece
    stamp.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    stamp.stretch_mode=TextureRect.STRETCH_SCALE
    stamp.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    stamp.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var dimensions:=Vector2(width,width*piece.region.size.y/piece.region.size.x)
    UI.place(stamp,parent,Rect2(centre-dimensions*.5,dimensions))
    stamp.pivot_offset=dimensions*.5
    stamp.rotation=deg_to_rad(tilt)
    stamp.modulate.a=opacity
    return stamp

static func margin_art(leaf:Control,paper:Rect2,id:String,index:int,words:="")->void:
    if id not in WRITERS or id=="last_letter":return
    var margin:=Control.new()
    margin.name="LetterMargin"
    margin.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(margin,leaf,paper)
    var sz:=paper.size
    var unit:=minf(sz.x/540.0,sz.y/740.0)
    match id:
        "cat_letter":
            var corner:=Vector2(sz.x*.84,sz.y*.09) if index==0 and sz.y>sz.x else Vector2(sz.x*.16,sz.y*.92)
            impression(margin,"cat",corner,42*unit,-13,.74)
            impression(margin,"cat",corner+Vector2(37,-23)*unit,27*unit,8,.42)
        "food_application":
            # The two trails enter from opposite corners of the same application.
            var left:=Vector2(sz.x*.12,sz.y*.927)
            var right:=Vector2(sz.x*.84,sz.y*.92)
            impression(margin,"raccoon",left,42*unit,-14,.85)
            if index==0:impression(margin,"raccoon",left+Vector2(39,-24)*unit,26*unit,5,.43)
            if words.is_empty() or "海鸥" in words or "Gull" in words or "Me too!" in words:
                impression(margin,"gull",right,55*unit,8,.91)
                impression(margin,"fish",right+Vector2(-61,6)*unit,43*unit,-9,.64)
        "old_quarrel":
            impression(margin,"revision",Vector2(sz.x*.15,sz.y*.923),53*unit,-7,.50)
            margin.draw.connect(func():
                var a:=Vector2(sz.x*.022,sz.y*.482)
                var b:=Vector2(sz.x*.978,sz.y*.491)
                margin.draw_line(a,b,Color("846c501d"),3*unit,true)
                margin.draw_line(a+Vector2.DOWN*2*unit,b+Vector2.DOWN*2*unit,Color("fff2cd50"),1.2*unit,true))
        "visible":
            impression(margin,"headphones",Vector2(sz.x*.83,sz.y*.924),50*unit,-11,.88)
        "solmere":
            if words.is_empty() or "彩色铅笔" in words or "colored pencils" in words.to_lower():
                impression(margin,"pencils",Vector2(sz.x*.813,sz.y*.92),135*unit,-4,.96)
