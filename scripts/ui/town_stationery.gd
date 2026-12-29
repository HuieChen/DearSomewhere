extends RefCounted
const UI=preload("res://scripts/ui/paper_ui.gd")
const WOOD=preload("res://assets/authoring/town_paper_1229/table.png")
const MARKS=preload("res://assets/authoring/town_paper_1229/maritime.png")
const STOCK=preload("res://assets/authoring/campaign_mail_20261204/cutouts/thanks_sheet.png")
const INK:=Color("2d4146")
const VERMILION:=Color("ad4037")
const TEAL:=Color("246662")
const GOLD:=Color("e8af5f")
const IVORY:=Color("fff3d4")

static func quiet(item:Control,parent:Node,box:Rect2)->Control:
    item.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(item,parent,box)
    return item

static func picture(parent:Node,tex:Texture2D,box:Rect2,tint:=Color.WHITE)->TextureRect:
    var node:=TextureRect.new()
    node.texture=tex
    node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    node.stretch_mode=TextureRect.STRETCH_SCALE
    node.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    node.self_modulate=tint
    quiet(node,parent,box)
    return node

static func tabletop(parent:Node,tint:=Color.WHITE)->TextureRect:
    return picture(parent,WOOD,Rect2(-4,-4,1608,908),tint)

static func stock()->Texture2D:
    var tex:=AtlasTexture.new()
    tex.atlas=STOCK
    tex.region=Rect2(246,158,572,410)
    tex.filter_clip=true
    return tex

static func emblem(index:int)->AtlasTexture:
    var tile:=AtlasTexture.new()
    tile.atlas=MARKS
    var dim:=MARKS.get_size()*.5
    tile.region=Rect2(Vector2(index%2,index/2)*dim+Vector2(4,4),dim-Vector2(8,8))
    tile.filter_clip=true
    return tile

static func paint(parent:Control,box:Rect2,tint:Color,rounding:=4,depth:=0)->Panel:
    var skin:=StyleBoxFlat.new()
    skin.bg_color=tint
    skin.set_corner_radius_all(rounding)
    if depth:
        skin.shadow_offset=Vector2(1,depth)
        skin.shadow_color=Color("24130e65")
        skin.shadow_size=depth+2
    var slab:=Panel.new()
    slab.add_theme_stylebox_override("panel",skin)
    quiet(slab,parent,box)
    return slab

static func paper(parent:Control,box:Rect2,angle:=0.0,tint:=Color.WHITE)->Control:
    var sheet:=Control.new()
    quiet(sheet,parent,box)
    sheet.pivot_offset=box.size*.5
    sheet.rotation=angle
    paint(sheet,Rect2(0,3,box.size.x,box.size.y),Color("ad8c65"),4,9)
    picture(sheet,stock(),Rect2(Vector2.ZERO,box.size),tint)
    return sheet

static func text(parent:Node,copy:String,box:Rect2,pt:int,tint:=INK,centre:=false,font:Font=null)->Label:
    var label:=UI.label(parent,"",box,pt,tint)
    label.clip_text=true
    label.size=box.size
    if font:label.add_theme_font_override("font",font)
    if centre:label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    label.text=copy
    fit(label,pt)
    return label

static func fit(label:Label,pt:int)->void:
    for n in range(pt,15,-1):
        label.add_theme_font_size_override("font_size",n)
        if label.get_line_count()<=label.get_visible_line_count():break

static func ink_button(parent:Node,id:String,copy:String,box:Rect2,cb:Callable,dark:=false)->Button:
    var b:=UI.ink_action(parent,copy,box,cb)
    b.name=id
    for state in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
        var skin:=StyleBoxFlat.new()
        skin.set_corner_radius_all(7)
        skin.bg_color=TEAL if dark else Color("00000000")
        if state=="disabled":skin.bg_color=Color("59544325")
        if state in ["hover","pressed","hover_pressed"]:skin.bg_color=Color("377b70") if dark else Color("a16e3c22")
        if state=="focus":
            skin.bg_color=Color.TRANSPARENT
            skin.set_border_width_all(2)
            skin.border_color=GOLD
        b.add_theme_stylebox_override(state,skin)
    for state in ["font_color","font_focus_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
        b.add_theme_color_override(state,IVORY if dark else TEAL)
    b.add_theme_color_override("font_disabled_color",Color("7e7363"))
    UI.fit_action(b,24,17)
    return b

static func close_tab(parent:Control,box:Rect2,cb:Callable)->Button:
    var b:=UI.paper_close(parent,box,cb)
    b.add_theme_font_size_override("font_size",34)
    for state in ["normal","hover","pressed","hover_pressed"]:
        var tab:=StyleBoxFlat.new()
        tab.bg_color=Color("efdfbe") if state=="normal" else IVORY
        tab.shadow_color=Color("472e2266")
        tab.set_corner_radius_all(60)
        for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:tab.set_expand_margin(side,-10)
        tab.shadow_size=4
        tab.shadow_offset=Vector2(0,4)
        b.add_theme_stylebox_override(state,tab)
        b.add_theme_color_override("font_"+state+"_color" if state!="normal" else "font_color",INK if state=="normal" else VERMILION)
    return b

static func arrive(item:Control,off:=Vector2(0,46),duration:=.26)->Tween:
    var end:=item.position
    item.position+=off
    item.modulate.a=0
    var t:=item.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_parallel()
    t.tween_property(item,"position",end,duration)
    t.tween_property(item,"modulate:a",1.0,duration*.7)
    return t

# Keep the source bitmaps intact. Trim faint isolated dust before the
# actor is tinted or faded, so that the whole actor still fades smoothly.
static var _edge:ShaderMaterial
static func clean_edge(figure:TextureRect)->void:
    if _edge==null:
        _edge=ShaderMaterial.new()
        _edge.shader=Shader.new()
        _edge.shader.code="""
shader_type canvas_item;
varying vec4 tint;
void vertex() {
    tint = COLOR;
}
void fragment() {
    vec4 src = texture(TEXTURE, UV);
    src.a = smoothstep(0.20,0.85,src.a);
    COLOR = src * tint;
}"""
    figure.material=_edge
