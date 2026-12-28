extends RefCounted
## One table plane for the normal-room paper, its ink and its hit area.
const VANISHING_POINT := Vector2(800, -245)
const REFERENCE_DEPTH := 980.0
const SCALE_AT_COUNTER := 0.65
const TABLE_PITCH := 0.69
const MARGIN := Vector2(6,6)
const BAKE_SCALE := 2.0
const PAPER_FILTER = preload("res://scripts/campaign/projected_paper.gdshader")

static func project(point:Vector2, centre:Vector2, yaw:float)->Vector2:
    var depth := centre.y - VANISHING_POINT.y
    var paper := point.rotated(yaw) * SCALE_AT_COUNTER
    var depth_ratio := REFERENCE_DEPTH / depth
    var divisor := depth_ratio - paper.y * TABLE_PITCH / REFERENCE_DEPTH
    return VANISHING_POINT + (Vector2((centre.x - VANISHING_POINT.x) * depth_ratio, REFERENCE_DEPTH) + Vector2(paper.x,0)) / divisor

# Prepare the first transparent surface while the room is still covered.
# Drawing stays off until the real seal and address are attached.
static func paper_target(dimensions:Vector2)->SubViewport:
    var viewport := SubViewport.new()
    # Leave transparent texels beyond the silhouette so its sloping outline
    # remains antialiased even where the paper meets its original image edge.
    var baked_size:=dimensions+MARGIN*2.0
    # Select the transparent 2D target before allocating the full paper.
    # Changing the backing format at full size can allocate the target twice.
    viewport.disable_3d = true
    viewport.gui_disable_input = true
    viewport.transparent_bg = true
    viewport.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
    viewport.size = Vector2i((baked_size*BAKE_SCALE).ceil())
    viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
    return viewport

static func mount(button:Button, artwork:Control, centre:Vector2, yaw:float, prepared:SubViewport=null)->PackedVector2Array:
    var dimensions := artwork.size
    var viewport:=prepared if prepared!=null else paper_target(dimensions)
    if prepared!=null:
        viewport.reparent(button,false)
    else:
        button.add_child(viewport)
    artwork.reparent(viewport,false)
    artwork.position = MARGIN*BAKE_SCALE
    artwork.scale *= BAKE_SCALE
    viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
    return _mount_print(button,viewport,dimensions,centre,yaw)

# The room magnifier has no variable handwriting, seal or dust. Its single
# transparent print can serve every visit. Buttons, shadows and hits still
# belong to the current desk, and the campaign owns the print's lifetime.
static func mount_loupe(button:Button,owner_node:Node,frame:Texture2D,dimensions:Vector2,centre:Vector2)->void:
    var viewport:=owner_node.get_node_or_null("CounterLoupePrint") as SubViewport
    if viewport==null:
        viewport=paper_target(dimensions)
        viewport.name="CounterLoupePrint"
        owner_node.add_child(viewport)
        var glass:=TextureRect.new()
        glass.texture=frame
        glass.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        glass.mouse_filter=Control.MOUSE_FILTER_IGNORE
        glass.size=dimensions
        glass.position=MARGIN*BAKE_SCALE
        glass.scale=Vector2.ONE*BAKE_SCALE
        viewport.add_child(glass)
        viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
    _mount_print(button,viewport,dimensions,centre,0.0)

# Keep the paper's baked viewport when a neighbouring parcel leaves.
# Projection and hit testing must still use the new centre and depth.
static func _place_sheet(button:Button,dimensions:Vector2,centre:Vector2,yaw:float)->PackedVector2Array:
    var corners := PackedVector2Array()
    for uv:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
        corners.append(project((uv - Vector2(.5,.5)) * dimensions,centre,yaw))
    var bounds := Rect2(corners[0],Vector2.ZERO)
    for corner in corners:bounds = bounds.expand(corner)
    for i in corners.size():corners[i] -= bounds.position
    button.position = bounds.position
    button.size = bounds.size
    button.pivot_offset = centre - bounds.position
    return corners

static func reposition(button:Button,dimensions:Vector2,centre:Vector2,yaw:float)->PackedVector2Array:
    var corners:=_place_sheet(button,dimensions,centre,yaw)
    var mesh:=_paper_mesh(dimensions+MARGIN*2.0,centre,yaw,button.position)
    for layer_name:String in ["ContactShadow","LetterFace"]:
        var picture:=button.get_node(layer_name).get_child(0) as MeshInstance2D
        picture.mesh=mesh
    return corners

static func _mount_print(button:Button,viewport:SubViewport,dimensions:Vector2,centre:Vector2,yaw:float)->PackedVector2Array:
    var corners:=_place_sheet(button,dimensions,centre,yaw)
    var mesh := _paper_mesh(dimensions+MARGIN*2.0,centre,yaw,button.position)
    var material:=ShaderMaterial.new()
    material.shader=PAPER_FILTER
    for layer_name:String in ["ContactShadow","LetterFace"]:
        var layer := Control.new()
        layer.name = layer_name
        layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
        button.add_child(layer)
        var picture := MeshInstance2D.new()
        picture.mesh = mesh
        picture.texture = viewport.get_texture()
        picture.material = material
        picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
        layer.add_child(picture)
        if layer_name == "ContactShadow":
            layer.position = Vector2(2,4)
            layer.modulate = Color(.16,.09,.04,.31)
    return corners

static func _paper_mesh(dimensions:Vector2, centre:Vector2, yaw:float, origin:Vector2)->ArrayMesh:
    # Short triangles keep printed straight lines continuous across the fold.
    const COLUMNS := 6
    const ROWS := 4
    var vertices := PackedVector2Array()
    var uvs := PackedVector2Array()
    var indices := PackedInt32Array()
    for y in ROWS+1:
        for x in COLUMNS+1:
            var uv := Vector2(float(x)/COLUMNS,float(y)/ROWS)
            uvs.append(uv)
            vertices.append(project((uv-Vector2(.5,.5))*dimensions,centre,yaw)-origin)
            if x<COLUMNS and y<ROWS:
                var i := y*(COLUMNS+1)+x
                var below := i+COLUMNS+1
                indices.append_array(PackedInt32Array([i,i+1,below,below,i+1,below+1]))
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=vertices
    arrays[Mesh.ARRAY_TEX_UV]=uvs
    arrays[Mesh.ARRAY_INDEX]=indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    return mesh

