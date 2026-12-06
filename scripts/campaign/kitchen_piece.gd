extends Control
## Small interactive objects on the chopping board. Their geometry follows the food state.
const FOOD := {
    "beet": [preload("res://assets/illustrated_objects_20261206/beet.png"), preload("res://assets/illustrated_objects_20261206/beet_cut.png")],
    "lemon": [preload("res://assets/illustrated_objects_20261206/lemon.png"), preload("res://assets/illustrated_objects_20261206/lemon_cut.png")],
    "basil": [preload("res://assets/illustrated_objects_20261206/basil.png"), preload("res://assets/illustrated_objects_20261206/basil_cut.png")],
    "salt": [preload("res://assets/illustrated_objects_20261206/salt.png"), preload("res://assets/illustrated_objects_20261206/salt_cut.png")],
    "bread": [preload("res://assets/illustrated_objects_20261206/bread.png"), preload("res://assets/illustrated_objects_20261206/bread_cut.png")],
}
var role: String
var chopped := false
var filled := false
var stirred := false
var tint := Color("9b4656")

func _draw() -> void:
    if FOOD.has(role):
        var texture:Texture2D=FOOD[role][int(chopped)]
        var image_size:=texture.get_size()
        var drawn:=image_size*minf(size.x/image_size.x,size.y/image_size.y)*.86
        draw_texture_rect(texture,Rect2((size-drawn)*.5,drawn),false)
        return
    draw_set_transform(Vector2.ZERO, 0.0, size/Vector2(100,84))
    var dark := Color("573e37")
    match role:
        "board":
            _poly([Vector2(5,9),Vector2(90,8),Vector2(97,12),Vector2(96,75),Vector2(4,76)],"af7d50")
            _poly([Vector2(4,8),Vector2(90,6),Vector2(96,10),Vector2(95,71),Vector2(4,72)],"d5ac7a")
            draw_line(Vector2(10,66),Vector2(85,64),Color("bb9166"),1,true)
        "knife":
            _poly([Vector2(10,47),Vector2(67,31),Vector2(72,48),Vector2(34,57),Vector2(16,54)],"c3c9be")
            draw_line(Vector2(70,38),Vector2(93,30),dark,8,true)
        "pan","bowl":
            if role=="pan":draw_line(Vector2(60,40),Vector2(93,18),dark,9,true)
            draw_circle(Vector2(48,46),31,Color("614c43") if role=="pan" else Color("c8b799"),true,-1,true)
            draw_circle(Vector2(48,43),28,Color("544c45") if role=="pan" else Color("f3e3c7"),true,-1,true)
            if filled:
                draw_circle(Vector2(48,43),23,tint,true,-1,true)
                if stirred:
                    draw_arc(Vector2(48,43),14,.5,4.4,15,Color("d49179"),2,true)
                else:
                    for p:Vector2 in [Vector2(42,34),Vector2(54,46),Vector2(41,51)]:
                        draw_circle(p,3,Color("b5a075"),true,-1,true)
        "spoon":
            draw_line(Vector2(37,53),Vector2(78,20),Color("b7936d"),7,true)
            draw_circle(Vector2(33,55),11,Color("c7a883"),true,-1,true)

func _poly(points: Array, color: String) -> void:
    draw_colored_polygon(PackedVector2Array(points), Color(color))
