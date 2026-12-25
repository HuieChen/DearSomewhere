extends RefCounted
## Texture-space lighting leaves dialogue, item text, controls and silhouettes intact.
const Atmosphere=preload("res://scripts/rebuild/street_atmosphere.gd")
const PAINT=preload("res://scripts/rebuild/room_light.gdshader")
const ROOM_COLORS=[Color("fff9f0"),Color.WHITE,Color("f4d4b7"),Color("abb0bf")]
# Grade the shop under lamplight. The view behind the drapes follows the sky.
const TAROT_COLORS=[Color("fff9f0"),Color.WHITE,Color("f4d4b7"),Color("848da9")]
const SKY_COLORS=[Color("d5e1ff"),Color.WHITE,Color("ffae83"),Color("39446d")]
const BULBS={
    "bookstore":[Vector4(.501,.163,.024,.043),Vector4(.079,.565,.026,.012)],
    "tarot_shop":[Vector4(.673,.648,.009,.020)],
    "postal_loft":[Vector4(.561,.186,.021,.018)],
    "record_store":[Vector4(.79,-.045,.065,.095)],
    "post_office":[Vector4(.288,-.036,.047,.079),Vector4(.716,-.035,.045,.074)],
    "food_truck":[Vector4(.55,-.06,.09,.14)]
}
static func lamp_level(minute:float)->float:
    var m:=fposmod(minute,1440.0)
    if m<540.0:return 1.0-smoothstep(360.0,540.0,m)
    return smoothstep(1020.0,1140.0,m)

static func color_at(minute:float,colors:Array)->Color:
    var blend:=Atmosphere.time_pair(minute)
    return colors[int(blend.x)].lerp(colors[int(blend.y)],blend.z)

static func dialogue_tint(surface:CanvasItem,room:String)->Color:
    var minute:=float(surface.get_meta("light_minute",720.0))
    var tint:=color_at(minute,surface.get_meta("room_palette",ROOM_COLORS))
    return tint.lerp(Color("ffdeb3"),lamp_level(minute)*(.16 if room=="tarot_shop" else .08))

static func seat(figure:TextureRect,room:String,minute:int,counter_y:float)->void:
    # Furniture and person share the hour, but the painted lamp belongs to
    # the room alone. Its spill is relative to the person, not the room UVs.
    attach(figure,"person",minute)
    if room=="tarot_shop":
        figure.set_meta("room_palette",TAROT_COLORS)
        set_minute(figure,minute,false)
    var material:=figure.material as ShaderMaterial
    material.set_shader_parameter("figure_size",figure.size)
    material.set_shader_parameter("counter_y",clampf((counter_y-figure.position.y)/figure.size.y,0.0,1.0))
    material.set_shader_parameter("candle_at_right",room=="tarot_shop")
    material.set_shader_parameter("window_backlight",room=="food_truck")

static func attach(node:CanvasItem,room:String,minute:int)->void:
    var mat:=ShaderMaterial.new()
    mat.shader=PAINT
    node.set_meta("room_palette",TAROT_COLORS if room=="tarot_shop" else ROOM_COLORS)
    mat.set_shader_parameter("sorting_window",room=="sorting_counter")
    mat.set_shader_parameter("harbor_window",room=="tarot_shop")
    mat.set_shader_parameter("postal_windows",room=="post_office")
    mat.set_shader_parameter("loft_windows",room=="postal_loft")
    var lamps:Array=BULBS.get(room,[])
    for i in lamps.size():mat.set_shader_parameter("bulb_a" if i==0 else "bulb_b",lamps[i])
    # The shell pendant is already shaded in the original. Only the second
    # lamp in the bookshop needs to dim when the lights switch off.
    var dim:=Vector2.ZERO
    if room=="bookstore":dim=Vector2(0,1)
    elif room in ["postal_loft","tarot_shop"]:dim=Vector2(1,0)
    mat.set_shader_parameter("daylight_dim",dim)
    node.material=mat
    node.add_to_group("town_room_light")
    set_minute(node,minute,false)

static func set_minute(node:CanvasItem,minute:int,animate:bool)->void:
    var prior:=float(node.get_meta("light_target",minute))
    if animate and int(prior)==minute:return
    node.set_meta("light_target",minute)
    var tween:Tween=node.get_meta("light_tween") if node.has_meta("light_tween") else null
    if tween and tween.is_valid():tween.kill()
    var apply:=func(value:float):
        node.set_meta("light_minute",value)
        var mat:=node.material as ShaderMaterial
        mat.set_shader_parameter("room_tint",color_at(value,node.get_meta("room_palette",ROOM_COLORS)))
        mat.set_shader_parameter("sky_tint",color_at(value,SKY_COLORS))
        mat.set_shader_parameter("lamps",lamp_level(value))
    if animate and node.is_inside_tree():
        tween=node.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
        node.set_meta("light_tween",tween)
        tween.tween_method(apply,float(node.get_meta("light_minute",prior)),float(minute),1.4)
    else:apply.call(float(minute))
