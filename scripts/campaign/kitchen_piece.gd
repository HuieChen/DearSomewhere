extends Control
## Small interactive objects on the chopping board. Their geometry follows the food state.
const TruckArt := preload("res://modules/restaurant/assets/truck_art.gd")
const FoodArt := preload("res://modules/restaurant/assets/sprite_library.gd")
const Cuts := preload("res://modules/restaurant/assets/cut_state_library.gd")
const MaterialResponse := preload("res://modules/restaurant/domain/material_response.gd")
const FoodThermal := preload("res://modules/restaurant/domain/food_thermal.gd")
const Appearance := preload("res://modules/restaurant/assets/cooking_appearance.gd")
const COOKING_SHADER := preload("res://modules/restaurant/assets/cooking_surface.gdshader")
const STOCK := ["carrot","mushroom","zucchini","potato","onion"]
const COUNTER_INK := Color("533e30")
const PLATE_PORTIONS: Array[Vector2] = [Vector2(-1.25,-.55),Vector2(.05,-.65),Vector2(1.15,-.35),
    Vector2(.65,.10),Vector2(-.85,.20),Vector2(-.25,-.05),
    Vector2(-.10,.65),Vector2(1.0,.65),Vector2(-1.0,.85)]
const SOUNDS := [
    preload("res://modules/restaurant/assets/audio/recorded/chop_02.wav"),
    preload("res://modules/restaurant/assets/audio/recorded/hot_drop_01.wav"),
    preload("res://modules/restaurant/assets/audio/recorded/stir_wood_02.wav"),
    preload("res://modules/restaurant/assets/audio/recorded/serve_01.wav")
]
var role: String
var resting := false
var chopped := false
var filled := false:
    set(value):
        filled = value
        if role == "burner":set_process(value)
var stirred := false
var dish_ingredients: Array[String] = []
var stirred_offsets: Array[Vector2] = []
var slide_friction := PackedFloat32Array()
var settling: Tween
var flame_time := 0.0
var _cooked_faces: Array[TextureRect] = []
var _faces_pending := false

# Ease into the second-day tasting with the same ingredients the player
# will see in the pan. One region or utensil per frame, never a hidden order.
const TRIAL_SKY := 20
static func prepare_tasting(index:int,minute:=720)->bool:
    if index<9:
        var ingredient:String=STOCK[floori(index / 3.0)]
        if not Cuts.prepare_slice(ingredient):return false
        Cuts.texture(ingredient,"slice",index % 3)
    elif index==9:
        FoodArt.gear(1)
    elif index==10:
        FoodArt.gear(5)
    elif index>=17 and index<TRIAL_SKY:
        # The first knife hit tests the whole vegetable, not a cut face.
        # Prepare one original per frame before the invitation opens.
        FoodArt.food(STOCK[index-17])
    else:
        # These layers use unmodified source pixels. Share the entry
        # queue so walking near the truck never waits on a WebP decode.
        const Images=preload("res://scripts/rebuild/authored_bitmap.gd")
        var id:String=TruckArt.sky_id(minute) if index==TRIAL_SKY else ["skillet","burner","board","knife","prep","worktop"][index-11]
        var path:String=TruckArt.DIRECTORY+id+".webp"
        if not Images.queued(path):
            if Images.textures.has(path):return true
            Images.prepare_image(path)
            return false
        if Images.preparing(path):return false
        var pixels:=Images.take_image(path)
        if not Images.textures.has(path) and pixels!=null and not pixels.is_empty():
            Images.textures[path]=ImageTexture.create_from_image(pixels)
    return true

func _ready() -> void:
    set_process(role == "burner" and filled)

func _process(delta: float) -> void:
    flame_time += delta
    queue_redraw()

func pan_opening() -> Rect2:
    var fitted := FoodArt.fit(TruckArt.texture("skillet"),size*.5,size)
    return Rect2(fitted.position+fitted.size*Vector2(.073,.238),fitted.size*Vector2(.585,.386))

static func touches_round_surface(footprint: Rect2, point: Vector2) -> bool:
    return ((point-footprint.get_center())/(footprint.size*.5)).length_squared() <= 1.0

static func elliptic_contact(footprint: Rect2, from: Vector2, to: Vector2) -> float:
    var radius := footprint.size*.5
    var origin := (from-footprint.get_center())/radius
    var path := (to-from)/radius
    var length_squared := path.length_squared()
    if is_zero_approx(length_squared):return 0.0
    var nearest := -origin.dot(path)/length_squared
    var gap := 1.0-(origin+path*nearest).length_squared()
    if gap<=0.0:return 0.0
    var spread := sqrt(gap/length_squared)
    var span := clampf(nearest+spread,0.0,1.0)-clampf(nearest-spread,0.0,1.0)
    return from.distance_to(to)*span

func plate_surface() -> Rect2:
    # Keep the ceramic painting's own perspective. Never squash the plate
    # to fit the counter; the tasting shot changes its available space.
    return FoodArt.fit(FoodArt.gear(1),size*.5,size)

func knife_tip() -> Vector2:
    var fitted := FoodArt.fit(TruckArt.texture("knife"),size*.5,size)
    return fitted.position+fitted.size*Vector2(.94,.12)

func food_surface() -> Rect2:
    var fitted := FoodArt.fit(FoodArt.food(role),size*.5,size)
    return Rect2(fitted.get_center()-fitted.size*.43,fitted.size*.86)

func spoon_bowl() -> Vector2:
    var fitted := FoodArt.fit(FoodArt.gear(5),size*.5,size)
    return fitted.position + fitted.size * Vector2(.17,.51)

func push_portions(from: Vector2, to: Vector2) -> float:
    var mouth := pan_opening()
    var skillet := FoodArt.fit(TruckArt.texture("skillet"),size*.5,size)
    var holding: Array[Rect2] = []
    for layer in 3:
        for index in dish_ingredients.size():
            holding.append(_portion_rect(skillet,index,layer))
    var stroke := to-from
    var steps := maxi(1,ceili(stroke.length()/8.0))
    var step := stroke/float(steps)
    var touched := 0.0
    if settling and settling.is_running():settling.kill()
    if stirred_offsets.is_empty():
        stirred_offsets.resize(holding.size())
        stirred_offsets.fill(Vector2.ZERO)
        for ingredient in dish_ingredients:
            slide_friction.append(MaterialResponse.profile({"id":ingredient}).friction)
    for sample in steps:
        var point := from+step*(float(sample)+.5)
        if not touches_round_surface(mouth,point):continue
        var hit := false
        for i in holding.size():
            var area := holding[i]
            area.position += stirred_offsets[i] - Vector2(12,7)
            area.size += Vector2(24,14)
            if not touches_round_surface(area,point):continue
            var friction := slide_friction[i % dish_ingredients.size()]
            stirred_offsets[i] = (stirred_offsets[i]+step*(1.0-friction)*.68).limit_length(16.0)
            hit = true
        if hit:touched += step.length()
    if touched > 0.0:queue_redraw()
    return touched

func settle_portions() -> void:
    if stirred_offsets.is_empty():return
    if settling and settling.is_running():settling.kill()
    var initial_offsets := stirred_offsets.duplicate()
    settling = create_tween()
    settling.tween_method(func(progress: float):
        for index in stirred_offsets.size():
            stirred_offsets[index] = initial_offsets[index].lerp(Vector2.ZERO, progress)
        queue_redraw(),0.0,1.0,.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _draw() -> void:
    var cooked := stirred and (filled or (role in STOCK and chopped))
    for face in _cooked_faces:face.visible = cooked
    if cooked and _cooked_faces.is_empty() and not _faces_pending:
        _faces_pending = true
        _make_cooked_faces.call_deferred()
    if role in STOCK:
        var texture := FoodArt.food(role)
        if texture == null:return
        if not chopped:
            var fitted := food_surface()
            var footprint := fitted.position+fitted.size*Vector2(.49,.93)
            if resting:_contact_shadow(footprint,Vector2(fitted.size.x*.29,maxf(2.0,fitted.size.y*.058)))
            draw_texture_rect(texture,fitted,false)
        else:
            # Use the same cut faces as the full kitchen, on the board,
            # in the player's hand and in the final serving.
            for i in 3:
                var piece := Cuts.texture(role,"slice",0)
                var offset := Vector2((i-1)*size.x*.17,absf(i-1)*size.y*.09)
                var box := FoodArt.fit(piece,size*.5+offset,size*.49)
                if resting:_contact_shadow(box.position+box.size*Vector2(.5,.9),box.size*Vector2(.30,.11))
                if stirred and i < _cooked_faces.size():
                    var shrink := float(FoodThermal.profile({"id":role}).shrink)
                    _place_cooked_face(i,box.get_center(),box.size*Vector2(1.0-shrink*.35,.82-shrink*.42),0.0)
                else:draw_texture_rect(piece,box,false)
        return
    var texture: Texture2D
    match role:
        "board": texture = TruckArt.texture("board")
        "knife": texture = TruckArt.texture("knife")
        "pan": texture = TruckArt.texture("skillet")
        "burner": texture = TruckArt.texture("burner")
        "bowl": texture = FoodArt.gear(1)
        "spoon": texture = FoodArt.gear(5)
    if texture == null: return
    var fitted := plate_surface() if role == "bowl" else FoodArt.fit(texture,size*.5,size)
    if resting:
        match role:
            "board":
                draw_texture_rect(texture,Rect2(fitted.position+Vector2(2,5),fitted.size),false,Color(.40,.29,.19,.18))
            "burner":
                _contact_shadow(fitted.position+fitted.size*Vector2(.50,.98),fitted.size*Vector2(.46,.08))
            "pan":
                _contact_shadow(fitted.position+fitted.size*Vector2(.37,.78),fitted.size*Vector2(.30,.14))
            "bowl":
                _contact_shadow(fitted.position+fitted.size*Vector2(.51,.86),fitted.size*Vector2(.40,.12))
            "knife":
                draw_texture_rect(texture,Rect2(fitted.position+Vector2(2,3),fitted.size),false,Color(.36,.26,.19,.32))
    draw_texture_rect(texture,fitted,false)
    if filled and role == "burner":_draw_burner_flame(fitted)
    if filled and role in ["pan","bowl"]:
        for layer in 3:
            for index in dish_ingredients.size():
                var id := dish_ingredients[index]
                var ingredient := Cuts.texture(id,"slice",posmod(index+layer,3))
                var angle := sin(index*1.7+layer*2.2)*(.36 if stirred else .22)
                var portion_index := layer*dish_ingredients.size()+index
                var displacement := stirred_offsets[portion_index] if portion_index < stirred_offsets.size() else Vector2.ZERO
                var box := _portion_rect(fitted,index,layer)
                var position_on_vessel := box.get_center()+displacement
                box.position = -box.size*.5
                _contact_shadow(position_on_vessel+Vector2(0,box.size.y*.32),box.size*Vector2(.37,.15))
                if stirred and portion_index < _cooked_faces.size():
                    _place_cooked_face(portion_index,position_on_vessel,box.size,angle+displacement.x*.026)
                else:
                    draw_set_transform(position_on_vessel,angle+displacement.x*.026)
                    draw_texture_rect(ingredient,box,false)
        draw_set_transform(Vector2.ZERO)

func _portion_rect(vessel: Rect2, index: int, layer: int) -> Rect2:
    var center := vessel.position+vessel.size*(Vector2(.37,.44) if role == "pan" else Vector2(.5,.46))
    var spacing := vessel.size.x*.37/maxf(3.5,dish_ingredients.size()+.5)
    if role != "bowl":spacing = minf(spacing,56.0)
    var row := float(layer)-1.0
    var lane := (index-(dish_ingredients.size()-1)*.5)*.82
    var offset := Vector2(lane+row*.32+sin(index+layer)*.13,row*.31+sin(index*2.1+layer)*.15)
    if role == "bowl" and dish_ingredients.size() == 3:
        # Spoon the same nine slices across the wider serving well, retaining
        # their cut size and cooked shape instead of sorting into columns.
        offset = PLATE_PORTIONS[layer*dish_ingredients.size()+index] * 1.15
    var id := dish_ingredients[index]
    var ingredient := Cuts.texture(id,"slice",posmod(index+layer,3))
    var cut_size := .96+float(posmod(layer+index*2,4))*.05
    var heat_shrink := float(FoodThermal.profile({"id":id}).shrink) if stirred else 0.0
    var piece_size := FoodArt.fit(ingredient,Vector2.ZERO,Vector2(spacing*1.16,spacing*.82)*cut_size).size
    piece_size *= Vector2(1.0-heat_shrink*.35,.82-heat_shrink*.42)
    return Rect2(center+offset*spacing-piece_size*.5,piece_size)


func _place_cooked_face(index: int, center: Vector2, extent: Vector2, angle: float) -> void:
    var face := _cooked_faces[index]
    face.position = center-extent*.5
    face.size = extent
    face.pivot_offset = extent*.5
    face.rotation = angle

func _make_cooked_faces() -> void:
    _faces_pending = false
    if not stirred or (not filled and role not in STOCK) or not _cooked_faces.is_empty():return
    # The authored trial has discrete cooking stages. Reuse the full kitchen's
    # material interpretation after the stir stage, rather than tinting the
    # plate and every ingredient with the same beige colour. No new food or
    # physics state is created by this presentation.
    var ingredients: Array[String] = []
    if role in STOCK:
        ingredients.append(role)
    else:
        ingredients = dish_ingredients
    for layer in 3:
        for index in ingredients.size():
            var id := ingredients[index]
            var profile := FoodThermal.profile({"id":id})
            var look := Appearance.state({"id":id},FoodThermal.LEGACY_COOKED_AT)
            look.softened = float(profile.soften)
            look.retained_moisture = float(profile.water)
            var paint := ShaderMaterial.new()
            paint.shader = COOKING_SHADER
            for key in look:paint.set_shader_parameter(key,look[key])
            var face := TextureRect.new()
            face.name = "CookedPortion_%d" % _cooked_faces.size()
            face.texture = Cuts.texture(id,"slice",posmod(index+layer,3))
            face.material = paint
            face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            face.mouse_filter = Control.MOUSE_FILTER_IGNORE
            add_child(face)
            _cooked_faces.append(face)
    queue_redraw()


func _draw_burner_flame(fitted: Rect2) -> void:
    # The pan is painted afterward and hides the far side of the ring.
    var center := fitted.position+fitted.size*Vector2(.50,.434)
    for band in 2:
        var ribbon := PackedVector2Array()
        for index in 25:
            var u := index/24.0
            var taper := sin(u*PI)
            var tip := 5.0+sin(u*41.0+flame_time*10.0)*2.5
            ribbon.append(center+Vector2((u-.5)*fitted.size.x*.61,-taper*tip*(1.0 if band==0 else .42)))
        ribbon.append(center+Vector2(fitted.size.x*.305,2))
        ribbon.append(center+Vector2(-fitted.size.x*.305,2))
        draw_colored_polygon(ribbon,Color("4894bb") if band==0 else Color("b0d6da"))

func _contact_shadow(center: Vector2, radii: Vector2) -> void:
    draw_set_transform(center+Vector2(1,1),0.0,radii)
    draw_circle(Vector2.ZERO,1.0,Color(.30,.20,.10,.13),true,-1.0,true)
    draw_circle(Vector2.ZERO,.68,Color(.30,.20,.10,.10),true,-1.0,true)
    draw_set_transform(Vector2.ZERO)

static func place_counter(parent: Control, minute: int) -> void:
    # Looking down from the serving window reveals the same painted worktop as the simulator.
    var layers := [
        [TruckArt.sky(minute), Rect2(0,-310,1600,535)],
        [TruckArt.texture("prep"), Rect2(0,-490,1600,715)],
        [TruckArt.texture("worktop"), Rect2(0,210,1600,690)]
    ]
    for layer: Array in layers:
        var picture := TextureRect.new()
        picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
        picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
        picture.texture = layer[0]
        var bounds: Rect2 = layer[1]
        picture.position = bounds.position
        picture.size = bounds.size
        parent.add_child(picture)

static func play_action(parent: Control, action: int) -> void:
    var foley := AudioStreamPlayer.new()
    foley.stream = SOUNDS[action]
    foley.bus = "SolmereFoley"
    foley.volume_db = -12.0
    parent.add_child(foley)
    foley.finished.connect(foley.queue_free)
    foley.play()
