extends RefCounted
## Draw the unchanged source rasters through their own silhouettes. The UVs
## of rectangular stationery can be levelled without resampling source files.
const UI = preload("res://scripts/ui/paper_ui.gd")
const CATALOG = preload("res://assets/authoring/campaign_mail_20261204/catalog.json")
const STATIONERY = preload("res://scripts/campaign/stationery.gdshader")
static var paper_material:ShaderMaterial
const ROOT = "res://assets/authoring/campaign_mail_20261204/"
const JO_PAPER_REGION := Rect2(317,93,880,1138)
const COMMON_SHEET := "thanks_sheet"
const MUSIC_LEAF_BOTTOM := {"music_open": 1038.0, "music_folded": 650.0}
const ENVELOPE_SIZES := {
    "zhou_ad": Vector2(356,224), "cloth_closed": Vector2(368,224),
    "cat_closed": Vector2(400,240), "cici_closed": Vector2(424,242),
    "ordinary_closed": Vector2(416,237), "music_folded": Vector2(324,196),
    "collage_closed": Vector2(405,218)
}
const ENVELOPES = {
    "offer:0": "zhou_ad", "cat_letter:0": "cat_closed",
    "food_application:0": "food_closed", "war_letter:0": "war_closed",
    "cici_forward:0": ["cici_closed", "cici_open"],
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
    finish.set_shader_parameter("paper_wear", [1.12,.62,.22][age])
    finish.set_shader_parameter("wear_seed", float(age) * 23.0)
    if envelope:
        var wax: Color = seal[age]
        wax.a = .7
        finish.set_shader_parameter("wax_dye", wax)
    return finish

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
static func place_reading_sheet(parent:Control,role:String,box:Rect2,tint:=Color.WHITE,landscape:=false)->Rect2:
    var size_to_fit:=Vector2(box.size.y,box.size.x) if landscape else box.size
    var frame:=place(parent,role,Rect2(box.position,size_to_fit))
    if landscape:
        frame.rotation=-PI/2
        frame.position+=Vector2(0,box.size.y)
    frame.modulate=tint
    var bounds:=stock_bounds(frame)
    soften_sheet(frame,bounds)
    return frame.get_transform()*bounds

static func soften_sheet(frame:Control,bounds:Rect2)->void:
    var finish:=ShaderMaterial.new()
    finish.shader=preload("res://scripts/campaign/paper_surface.gdshader")
    finish.set_shader_parameter("sheet_bounds",Vector4(bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y))
    frame.get_child(0).material=finish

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

# Both scans depict the same sheet. Keep its foot and physical width when the hinge folds.
static func music_card_box(space:Rect2, role:String)->Rect2:
    var open:Array=CATALOG.data.music_open.cutout_bounds
    var side:Array=CATALOG.data[role].cutout_bounds
    var open_height:=float(MUSIC_LEAF_BOTTOM.music_open)-float(open[1])
    var width:=minf(space.size.x,space.size.y*float(open[2]-open[0])/open_height)
    var height:=width*(float(MUSIC_LEAF_BOTTOM[role])-float(side[1]))/float(side[2]-side[0])
    return Rect2(space.get_center().x-width*.5,space.end.y-height,width,height)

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

static func place(parent: Control, role: String, box: Rect2) -> Control:
    if role=="jo_sheet":
        var sheet:=Control.new()
        sheet.name="Authored_jo_sheet"
        sheet.set_meta("authored_role",role)
        sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
        UI.place(sheet,parent,box)
        var crop:=AtlasTexture.new()
        crop.atlas=preload("res://scripts/campaign/campaign_art.gd").texture("grandmother_sheet")
        crop.region=JO_PAPER_REGION
        crop.filter_clip=true
        var sheet_art:=TextureRect.new()
        sheet_art.texture=crop
        sheet_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        sheet_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        sheet_art.mouse_filter=Control.MOUSE_FILTER_IGNORE
        UI.place(sheet_art,sheet,Rect2(Vector2.ZERO,box.size))
        filter_paper(sheet_art)
        return sheet
    var entry: Dictionary = CATALOG.data[role]
    var source := load(ROOT + str(entry.get("cutout",entry.file))) as Texture2D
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
        return frame

    var pixels := PackedVector2Array()
    if MUSIC_LEAF_BOTTOM.has(role):
        # The music illustration is printed on the paper. The mock transport
        # controls at the foot of the authoring scan belong to the draft.
        var b:Array=entry.cutout_bounds
        var bottom:float=MUSIC_LEAF_BOTTOM[role]
        pixels=PackedVector2Array([Vector2(b[0],b[1]),Vector2(b[2],b[1]),Vector2(b[2],bottom),Vector2(b[0],bottom)])
    elif entry.has("cutout_bounds") and not entry.get("straighten",false):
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
    if entry.get("straighten", false) and not MUSIC_LEAF_BOTTOM.has(role):
        dimensions = Vector2((pixels[0].distance_to(pixels[1]) + pixels[3].distance_to(pixels[2])) * 0.5,
                (pixels[0].distance_to(pixels[3]) + pixels[1].distance_to(pixels[2])) * 0.5)
    var ratio := minf(box.size.x / dimensions.x, box.size.y / dimensions.y)
    var padding := (box.size - dimensions * ratio) * 0.5
    var vertices := PackedVector2Array()
    if entry.get("straighten", false) and not MUSIC_LEAF_BOTTOM.has(role):
        var end := padding + dimensions * ratio
        vertices = PackedVector2Array([padding, Vector2(end.x, padding.y), end, Vector2(padding.x, end.y)])
    else:
        for point in pixels:
            vertices.append(padding + (point - source_area.position) * ratio)
    var shape := Polygon2D.new()
    shape.polygon = vertices
    shape.uv = pixels
    shape.texture = source
    shape.antialiased = true
    filter_paper(shape)
    if entry.has("cutout"):
        shape.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    frame.add_child(shape)
    if role == "cloth_closed":
        var ticket:=preload("res://scripts/campaign/loop_bus_ticket.gd").new()
        ticket.name="LoopBusTicket"
        ticket.mouse_filter=Control.MOUSE_FILTER_IGNORE
        var fitted:=dimensions*ratio
        UI.place(ticket,frame,Rect2(padding+fitted*Vector2(.10,.22),Vector2(126,50)))
        ticket.scale=Vector2.ONE*fitted.x/520.0
        ticket.rotation=-.06
    if role == "music_open":
        var crease_start := padding + (Vector2(114, 589) - source_area.position) * ratio
        var crease_end := padding + (Vector2(956, 543) - source_area.position) * ratio
        _crease(frame, crease_start, crease_end)
    return frame

static func _crease(parent: Control, start: Vector2, end: Vector2) -> void:
    # The original folded cover runs across the disc at this angle.
    var ridge := Line2D.new()
    ridge.name = "PaperFold"
    ridge.width = 2.6
    ridge.antialiased = true
    ridge.default_color = Color(0.28, 0.23, 0.19, 0.21)
    ridge.points = PackedVector2Array([start, end])
    parent.add_child(ridge)
    var edge := Line2D.new()
    edge.width = 1.3
    edge.antialiased = true
    edge.default_color = Color(1.0, 0.98, 0.92, 0.31)
    edge.points = PackedVector2Array([start + Vector2(0, 1.5), end + Vector2(0, 1.5)])
    parent.add_child(edge)
