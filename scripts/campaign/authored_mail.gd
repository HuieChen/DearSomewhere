extends RefCounted
## Draw the unchanged source rasters through their own silhouettes. The UVs
## of rectangular stationery can be levelled without resampling source files.
const UI = preload("res://scripts/ui/paper_ui.gd")
const CATALOG = preload("res://assets/authoring/campaign_mail_20261204/catalog.json")
const STATIONERY = preload("res://scripts/campaign/stationery.gdshader")
const Fibre = preload("res://scripts/ui/paper_fibre.gd")
static var paper_material:ShaderMaterial
const ROOT = "res://assets/authoring/campaign_mail_20261204/"
const JO_PAPER_REGION := Rect2(317,93,880,1138)
const COMMON_SHEET := "thanks_sheet"
const MusicPopUp = preload("res://scripts/campaign/music_pop_up.gd")
const ENVELOPE_SIZES := {
    "zhou_ad": Vector2(356,224), "cloth_closed": Vector2(368,224),
    "cat_closed": Vector2(400,240), "cici_closed": Vector2(424,242),
    "ordinary_closed": Vector2(416,237), "music_folded": Vector2(262,371),
    "collage_closed": Vector2(405,218)
}
const ENVELOPES = {
    "offer:0": "zhou_ad", "cat_letter:0": "cat_closed",
    "food_application:0": "food_closed", "war_letter:0": "war_closed",
    "cici_forward:0": "ordinary_closed",
    "rae:0": "rae_closed", "blank:0": "cloth_closed",
    "music_found:1": ["music_open", "music_folded"], "music_home:1": "music_open"
}

static func sealed_for(event: String) -> String:
    if event in ["music_found","music_home"]:
        return "music_folded"
    if event == "somewhere":
        return "collage_closed"
    return inspection(event + ":0", 0, "envelope")

static func inspection(token: String, page: int, material: String) -> String:
    if token in ["mayor:0", "returned_mayor:0"] and material == "envelope":
        return "cici_closed"
    var role: Variant = ENVELOPES.get(token, "")
    if role is Array:
        return role[mini(page, role.size() - 1)]
    if role == "" and material == "envelope":
        return "ordinary_closed"
    return role

static func filter_paper(surface:CanvasItem)->void:
    if paper_material==null:
        paper_material=ShaderMaterial.new()
        paper_material.shader=STATIONERY
    surface.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
    surface.material=paper_material

static func period_finish(period: int, envelope: bool = false) -> ShaderMaterial:
    var age := clampi(period, 0, 2)
    var finish := ShaderMaterial.new()
    finish.shader = STATIONERY
    var stock := [Color("c49e63"), Color("d8b394"), Color("ead6b2")]
    var seal := [Color("6f2522"), Color("8d4b32"), Color("a45748")]
    var dye: Color = stock[age]
    dye.a = .64 if envelope else .30
    finish.set_shader_parameter("paper_dye", dye)
    if envelope:
        var wax: Color = seal[age]
        wax.a = .7
        finish.set_shader_parameter("wax_dye", wax)
    return finish

static func period_name(period:int,en:bool)->String:
    return ["In my youth","In middle age","In later life"][period] if en else ["年轻时","中年时","晚年时"][period]

static func letter_tint(id:String, page:int=0)->Color:
    match id:
        "future_self":
            return [Color("dfc39c"),Color("f0dcc2"),Color("fff8ee")][clampi(page,0,2)]
        "maya_truth":return Color("f3e3ce")
        "old_quarrel":return Color("eddab7")
        "visible":
            return Color("f8fbff")
        "food_application":
            return Color("fffbef")
        _:
            return Color.WHITE

## Returns the visible outline's bounds in parent coordinates, rather than the
## surrounding fit box. Ink and page controls can then follow the actual paper.
static func place_reading_sheet(parent:Control,role:String,box:Rect2,tint:=Color.WHITE,landscape:=false,torn_address:=false)->Rect2:
    var size_to_fit:=Vector2(box.size.y,box.size.x) if landscape else box.size
    var frame:=place(parent,role,Rect2(box.position,size_to_fit))
    if landscape:
        frame.rotation=-PI/2
        frame.position+=Vector2(0,box.size.y)
    frame.modulate=tint
    var bounds:=stock_bounds(frame)
    soften_sheet(frame,bounds)
    if torn_address:
        frame.get_child(0).material.set_shader_parameter("torn_address",true)
    return frame.get_transform()*bounds

static func soften_sheet(frame:Control,bounds:Rect2)->void:
    var finish:=ShaderMaterial.new()
    finish.shader=preload("res://scripts/campaign/paper_surface.gdshader")
    finish.set_shader_parameter("sheet_bounds",Vector4(bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y))
    frame.get_child(0).material=finish

static func add_civic_address(face:Control,english:bool)->void:
    var bounds:=stock_bounds(face)
    var address:=Label.new()
    address.name="CivicAddress"
    address.text="Star South" if english else "南星"
    address.mouse_filter=Control.MOUSE_FILTER_IGNORE
    address.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    address.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    address.add_theme_font_override("font",preload("res://scripts/rebuild/character_handwriting.gd").font_for("南星",english))
    address.add_theme_font_size_override("font_size",34)
    address.add_theme_color_override("font_color",Color("694d3d"))
    var scale_to_stock:=bounds.size/Vector2(616,374)
    UI.place(address,face,Rect2(bounds.position+Vector2(150,143)*scale_to_stock,Vector2(320,66)))
    address.scale=scale_to_stock

static func stock_bounds(frame:Control)->Rect2:
    var size_to_fit:=frame.size
    var art:=frame.get_child(0)
    if art is TextureRect:
        var source_size:Vector2=art.texture.get_size()
        var fitted:=source_size*minf(size_to_fit.x/source_size.x,size_to_fit.y/source_size.y)
        return Rect2((size_to_fit-fitted)*.5,fitted)
    var shape:=art as Polygon2D
    var bounds:=Rect2(shape.polygon[0],Vector2.ZERO)
    for point:Vector2 in shape.polygon:
        bounds=bounds.expand(point)
    return bounds

static func place_music_card(parent: Control, opened: bool, box: Rect2) -> Control:
    var card := MusicPopUp.new()
    card.name = "Authored_music_open" if opened else "Authored_music_folded"
    card.set_meta("authored_role","music_open" if opened else "music_folded")
    UI.place(card,parent,box)
    card.set_open(opened)
    if parent is Button:
        # Only the printed silhouette should light up, including in the mailbag.
        var button:=parent as Button
        button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
        var highlight:=func():
            card.modulate=Color(1.11,1.08,1.02) if button.has_focus() or button.is_hovered() else Color.WHITE
        button.focus_entered.connect(highlight)
        button.focus_exited.connect(highlight)
        button.mouse_entered.connect(highlight)
        button.mouse_exited.connect(highlight)
        button.button_down.connect(func():card.modulate=Color(.93,.91,.88))
        button.button_up.connect(highlight)
    return card

static func envelope_size(role: String) -> Vector2:
    return ENVELOPE_SIZES.get(role,Vector2(445,242))

static func ordinary_on_surface(parent: Control, corners: PackedVector2Array, period: int) -> Polygon2D:
    var drawing := Polygon2D.new()
    var entry: Dictionary = CATALOG.data.ordinary_closed
    var crop: Array = entry.crop
    var top_left := Vector2(crop[0],crop[1])
    var bottom_right := top_left + Vector2(crop[2],crop[3])
    drawing.texture = load(ROOT + str(entry.file)) as Texture2D
    drawing.polygon = corners
    drawing.uv = PackedVector2Array([top_left,Vector2(bottom_right.x,top_left.y),bottom_right,Vector2(top_left.x,bottom_right.y)])
    drawing.antialiased = true
    filter_paper(drawing)
    drawing.material = period_finish(period,true)
    parent.add_child(drawing)
    return drawing

# Keep prefetch and actual display on the same original. The printed POST
# card uses its registered quad instead of an additional cutout.
static func stock_path(role:String)->String:
    var entry:Dictionary=CATALOG.data[role]
    return ROOT+str(entry.file if role=="zhou_ad" else entry.get("cutout",entry.file))

static func place(parent: Control, role: String, box: Rect2, show_rae_ink := false, english := false) -> Control:
    if role=="music_open":
        return place_music_card(parent,true,box)
    if role in ["jo_sheet","music_folded"]:
        # A stationary front fills one leaf. Only the moving card needs swing room.
        var sheet:=Control.new()
        sheet.name="Authored_"+role
        sheet.set_meta("authored_role",role)
        sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
        UI.place(sheet,parent,box)
        var sheet_art:=TextureRect.new()
        if role=="music_folded":
            sheet_art.texture=MusicPopUp.COVER
        else:
            var crop:=AtlasTexture.new()
            crop.atlas=preload("res://scripts/campaign/campaign_art.gd").texture("grandmother_sheet")
            crop.region=JO_PAPER_REGION
            crop.filter_clip=true
            sheet_art.texture=crop
        sheet_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        sheet_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        sheet_art.mouse_filter=Control.MOUSE_FILTER_IGNORE
        UI.place(sheet_art,sheet,Rect2(Vector2.ZERO,box.size))
        filter_paper(sheet_art)
        return sheet
    var entry: Dictionary = CATALOG.data[role]
    var clean_card := role == "zhou_ad"
    var source := load(stock_path(role)) as Texture2D
    var frame := Control.new()
    frame.name = "Authored_" + role
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    UI.place(frame, parent, box)
    frame.set_meta("authored_role", role)
    if entry.has("crop"):
        var c: Array = entry.crop
        var crop := AtlasTexture.new()
        crop.atlas = source
        crop.region = Rect2(float(c[0]), float(c[1]), float(c[2]), float(c[3]))
        crop.filter_clip = true
        var art := TextureRect.new()
        art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        art.texture = crop
        filter_paper(art)
        UI.place(art, frame, Rect2(Vector2.ZERO, box.size))
        if role == "rae_closed" and show_rae_ink:
            _inscribe_rae(frame)
        return frame

    var pixels := PackedVector2Array()
    if entry.has("cutout_bounds") and not entry.get("straighten",false):
        # The alpha silhouette includes the origami tips, cord and spaces
        # between decorations. Its bounding quad only positions the original.
        var b:Array=entry.cutout_bounds
        pixels=PackedVector2Array([Vector2(b[0],b[1]),Vector2(b[2],b[1]),Vector2(b[2],b[3]),Vector2(b[0],b[3])])
    else:
        for point: Array in entry.outline:
            pixels.append(Vector2(point[0], point[1]))
    var source_area := Rect2(pixels[0], Vector2.ZERO)
    for point in pixels:
        source_area = source_area.expand(point)
    var dimensions := source_area.size
    if entry.get("straighten", false):
        dimensions = Vector2((pixels[0].distance_to(pixels[1]) + pixels[3].distance_to(pixels[2])) * 0.5,
                (pixels[0].distance_to(pixels[3]) + pixels[1].distance_to(pixels[2])) * 0.5)
    var ratio := minf(box.size.x / dimensions.x, box.size.y / dimensions.y)
    var padding := (box.size - dimensions * ratio) * 0.5
    var vertices := PackedVector2Array()
    if entry.get("straighten", false):
        var end := padding + dimensions * ratio
        vertices = PackedVector2Array([padding, Vector2(end.x, padding.y), end, Vector2(padding.x, end.y)])
    else:
        for point in pixels:
            vertices.append(padding + (point - source_area.position) * ratio)
    var shape := Polygon2D.new()
    shape.polygon = vertices
    if clean_card:
        var centre := source_area.get_center()
        for i in pixels.size():
            pixels[i] = pixels[i].move_toward(centre, 2.0)
    shape.uv = pixels
    shape.texture = source
    shape.antialiased = true
    filter_paper(shape)
    if clean_card:
        var trimmed := paper_material.duplicate() as ShaderMaterial
        var fitted := dimensions * ratio
        trimmed.set_shader_parameter("print_trim", Vector4(padding.x,padding.y,fitted.x,fitted.y))
        shape.material = trimmed
    if entry.has("cutout"):
        shape.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    frame.add_child(shape)
    if role == "cloth_closed":
        var fitted:=dimensions*ratio
        var route:=UI.label(frame,"Town Loop" if english else "环镇线",Rect2(padding+fitted*Vector2(.10,.22),Vector2(235,54)),30,Color("50382e"))
        route.name="ClothRouteInk"
        route.mouse_filter=Control.MOUSE_FILTER_IGNORE
        route.scale=Vector2.ONE*fitted.x/520.0
        route.rotation=-.06
    return frame

# The private enclosure stays folded with its blank reverse facing up.
const RAE_ENVELOPE := Rect2(66,18,616,374)
const RAE_ENCLOSURE := Rect2(85,408,305,135)
static func place_rae_enclosure(parent:Control,box:Rect2)->Control:
    var leaf:=Control.new()
    leaf.name="RaeFoldedSheet"
    leaf.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(leaf,parent,box)
    leaf.draw.connect(func():
        var w:=leaf.size.x
        var h:=leaf.size.y
        var top:=PackedVector2Array([Vector2(2,5),Vector2(w-7,0),Vector2(w-2,h-10),Vector2(6,h-5)])
        var offset:=Transform2D(0,Vector2(3,6))
        leaf.draw_colored_polygon(offset*top,Color("462f2552"))
        leaf.draw_colored_polygon(Transform2D(0,Vector2(1,5))*top,Color("baaa8e"))
        leaf.draw_colored_polygon(Transform2D(0,Vector2(0,3))*top,Color("eddec3"))
        leaf.draw_colored_polygon(top,Color("f0e4ce"))
        Fibre.polygon(leaf,top,PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),.62)
        var edge:=PackedVector2Array([Vector2(w-4,h*.55),Vector2(w*.86,h*.60),Vector2(w*.19,h*.70),Vector2(5,h*.69)])
        var panel:=PackedVector2Array([top[0],top[1]])+edge
        leaf.draw_colored_polygon(Transform2D(0,Vector2(0,3))*panel,Color("866e5150"))
        leaf.draw_colored_polygon(panel,Color("f7edda"))
        var uv:=PackedVector2Array()
        for point in panel:uv.append(point/leaf.size)
        Fibre.polygon(leaf,panel,uv,.65)
        leaf.draw_polyline(edge,Color("cab99e"),1.1,true)
        leaf.draw_line(edge[0],edge[1],Color("fff7e1"),1.4,true))
    return leaf

static func _inscribe_rae(frame: Control) -> void:
    var bounds := stock_bounds(frame)
    var ink := Control.new()
    ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
    UI.place(ink, frame, Rect2(bounds.position, Vector2(600,380)))
    ink.scale = bounds.size / ink.size
    var pen := preload("res://scripts/rebuild/character_handwriting.gd").font_for("外婆",true)
    var dedication := UI.label(ink,"To my darling",Rect2(141,27,318,79),57,Color("61403e"))
    dedication.name = "RaeDedication"
    dedication.rotation = -.042
    dedication.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    dedication.mouse_filter = Control.MOUSE_FILTER_IGNORE
    dedication.add_theme_font_override("font",pen)
    var date := UI.label(ink,"Thursday",Rect2(223,263,178,60),46,Color("714e46"))
    date.name = "RaeDate"
    date.rotation = -.054
    date.mouse_filter = Control.MOUSE_FILTER_IGNORE
    date.add_theme_font_override("font",pen)
    var signature := UI.label(ink,"Jo",Rect2(314,307,116,62),51,Color("61403e"))
    signature.name = "RaeSignature"
    signature.rotation = -.052
    signature.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    signature.mouse_filter = Control.MOUSE_FILTER_IGNORE
    signature.add_theme_font_override("font",pen)
