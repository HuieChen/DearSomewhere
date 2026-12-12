extends Control
## Small interactive objects on the chopping board. Their geometry follows the food state.
const TruckArt := preload("res://modules/restaurant/assets/truck_art.gd")
const FoodArt := preload("res://modules/restaurant/assets/sprite_library.gd")
const Cuts := preload("res://modules/restaurant/assets/cut_state_library.gd")
const STOCK := ["carrot","mushroom","zucchini","potato","onion"]
const COUNTER_INK := Color("533e30")
const SOUNDS := [
    preload("res://modules/restaurant/assets/audio/recorded/chop_02.wav"),
    preload("res://modules/restaurant/assets/audio/recorded/drop_dry_01.wav"),
    preload("res://modules/restaurant/assets/audio/recorded/stir_wood_02.wav"),
    preload("res://modules/restaurant/assets/audio/recorded/serve_01.wav")
]
var role: String
var chopped := false
var filled := false
var stirred := false
var dish_ingredients: Array[String] = []

func _draw() -> void:
    if role in STOCK:
        var texture := FoodArt.food(role)
        if texture == null:return
        var image_size := texture.get_size()
        var drawn := image_size * minf(size.x / image_size.x, size.y / image_size.y) * .86
        if not chopped:
            draw_texture_rect(texture,Rect2((size-drawn)*.5,drawn),false)
        else:
            # Use the same cut faces as the full kitchen, on the board,
            # in the player's hand and in the final serving.
            for i in 3:
                var piece := Cuts.texture(role,"slice",0)
                var offset := Vector2((i-1)*size.x*.17,absf(i-1)*size.y*.09)
                var box := FoodArt.fit(piece,size*.5+offset,size*.49)
                draw_texture_rect(piece,box,false)
        return
    var texture: Texture2D
    match role:
        "board": texture = TruckArt.texture("board")
        "knife": texture = TruckArt.texture("knife")
        "pan": texture = TruckArt.texture("skillet")
        "bowl": texture = FoodArt.gear(1)
        "spoon": texture = FoodArt.gear(5)
    if texture == null: return
    var fitted := FoodArt.fit(texture, size * .5, size)
    if role == "knife":
        draw_texture_rect(texture,Rect2(fitted.position + Vector2(1,2),fitted.size),false,Color(.36,.26,.19,.38))
    draw_texture_rect(texture,fitted,false)
    if filled and role in ["pan","bowl"]:
        var center := fitted.position + fitted.size * (Vector2(.37,.44) if role == "pan" else Vector2(.5,.46))
        # Keep the same portion easy to recognise when served in the smaller bowl.
        var span := fitted.size.x * (.40 if role == "pan" else .62)
        var spacing := span / maxf(3.5,dish_ingredients.size()+.5)
        for layer in 2:
            for index in dish_ingredients.size():
                var ingredient := Cuts.texture(dish_ingredients[index],"slice",0)
                var offset := Vector2(index-(dish_ingredients.size()-1)*.5,layer*.55-.28)
                offset.x += (.12 if layer else -.12)
                offset.y += sin(index*2+.7)*.12
                var angle := (index-1)*(.41 if stirred else .16)+layer*.36
                draw_set_transform(center+offset*spacing,angle)
                var box := FoodArt.fit(ingredient,Vector2.ZERO,Vector2.ONE*spacing*1.1)
                draw_texture_rect(ingredient,box,false)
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
