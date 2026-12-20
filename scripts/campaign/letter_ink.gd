extends RefCounted

const Hand = preload("res://scripts/rebuild/character_handwriting.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")

const SIZE_OFFSET:={
    "cat_letter":Vector2i(2,5),
    "food_application":Vector2i(3,3),
    "old_quarrel":Vector2i(-1,0),
    "visible":Vector2i(0,0),
    "solmere":Vector2i(-2,-1),
    "last_letter":Vector2i(0,1),
}
const WRITERS:=["cat_letter","food_application","old_quarrel","visible","solmere","last_letter"]

# The body follows the hand that held the pen. Niangao dictates to a child;
# the younger Jo's manuscripts and the older Jo's letters have one writer.
const AUTHORS:={
    "grandmother":"外婆","last_letter":"外婆","future_self":"外婆","maya_truth":"外婆",
    "war_letter":"艾琳","cat_letter":"小孩","old_quarrel":"闹闹","food_application":"小浣熊",
    "visible":"Visible","solmere":"同学们","cover_letter":"周晓六"
}

static func set_writer(body:RichTextLabel,id:String,english:bool)->void:
    if not AUTHORS.has(id):return
    var author:String=AUTHORS[id]
    body.add_theme_font_override("normal_font",Hand.font_for(author,english))
    # Keep Jo's pen legible against the ochre of the older manuscripts.
    var ink:=Color(str(Hand.profile(author)[2]))
    if id in ["future_self","maya_truth"]:ink=ink.darkened(.38)
    if id=="last_letter":
        # Keep her own handwriting. Let a little more ink sink into the
        # fibrous stock without changing the advance or the line breaks.
        ink=ink.darkened(.14)
        body.add_theme_constant_override("outline_size",1)
        body.add_theme_color_override("font_outline_color",Color(ink,.16))
    body.add_theme_color_override("default_color",ink)
    if not english and id not in WRITERS:_fit_names(body)

# Some fonts wrap Chinese up to the first space, splitting a name such as
# Solmere and leaving the rest on a line of its own. Fit the ink in the same
# margins, keeping the original text intact for reading, saves and excerpts.
static func _fit_names(body:RichTextLabel)->void:
    var text:=body.get_parsed_text()
    if text.to_upper()==text.to_lower():return
    var names:=RegEx.create_from_string("[A-Za-z]{2,}").search_all(text)
    if names.is_empty():return
    var width:=body.size.x
    var wrap:=body.autowrap_mode
    var best_width:=width
    var best_wrap:=wrap
    var best:=INF
    # Try the normal layout first. A style change can affect pagination, so
    # never accept a layout that needs scrolling or a smaller type size.
    for attempt in 21:
        body.autowrap_mode=wrap if attempt==0 else TextServer.AUTOWRAP_ARBITRARY
        body.size.x=width-maxi(0,attempt-1)*4
        if body.get_content_height()>body.size.y:continue
        var cost:=0
        for name_match:RegExMatch in names:
            var first:=name_match.get_start()
            var last:=name_match.get_end()-1
            var row:=body.get_character_line(first)
            if row<0:return
            if row!=body.get_character_line(last):
                cost+=100
            elif last+1<text.length() and text[last+1]!="\n":
                var span:=body.get_line_range(row)
                if text.substr(span.x,span.y-span.x).strip_edges()==name_match.get_string():cost+=10
        for line in range(1,body.get_line_count()):
            var at:=body.get_line_range(line).x
            if at>0 and at<text.length() and text[at] in "，。！？、：；）】》”’…":cost+=1
        if cost<best:
            best=cost
            best_width=body.size.x
            best_wrap=body.autowrap_mode
        if cost==0:break
    body.autowrap_mode=best_wrap
    body.size.x=best_width

static func apply(body:RichTextLabel,leaf:Control,paper:Rect2,id:String,words:String,english:bool,index:int)->void:
    set_writer(body,id,english)
    var inset:=Vector2(paper.size.x*(.036 if id=="visible" else .055),paper.size.y*.046)
    var box:=paper.grow_individual(-inset.x,-inset.y,-inset.x,-paper.size.y*.105)
    body.position=box.position
    body.size=box.size
    var point_size:=roundi(paper.size.y*(25.0 if english else 26.0)/812.0)
    var offset:Vector2i=SIZE_OFFSET[id]
    point_size+=roundi((offset.y if english else offset.x)*paper.size.y/740.0)
    body.add_theme_font_size_override("normal_font_size",point_size)
    body.add_theme_constant_override("line_separation",0 if id=="visible" else (1 if id=="old_quarrel" else 2))
    if id=="food_application":
        body.add_theme_font_override("italics_font",Hand.font_for("海鸥",english))
        body.add_theme_font_size_override("italics_font_size",point_size)
    body.bbcode_enabled=true
    var paragraphs:=PackedStringArray()
    for paragraph:String in words.split("\n\n"):
        var safe:=paragraph.replace("[","[lb]")
        if id=="food_application" and (paragraph.begins_with("我也要！") or paragraph.begins_with("Me too!")):
            safe="[i][color=#"+str(Hand.profile("海鸥")[2])+"]"+safe+"[/color][/i]"
        elif id=="food_application" and paragraph in ["小浣熊","Raccoon"]:
            safe="[font_size="+str(point_size+3)+"]"+safe+"[/font_size]"
        elif id=="solmere" and (paragraph.begins_with("我拿到") or paragraph.begins_with("I got the colored pencils")):
            safe="[color=#825644]"+safe+"[/color]"
        paragraphs.append(safe)
    body.text="\n\n".join(paragraphs)
    if id=="last_letter" and english:
        # Make room for the closing and signature by tightening only the
        # leading, never by switching to a smaller hand on the last page.
        for leading in [1,0,-1]:
            if body.get_content_height()<=body.size.y:break
            body.add_theme_constant_override("line_separation",leading)
    if not english:_fit_names(body)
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
