extends Control
## Small interactive objects on the chopping board. Their geometry follows the food state.
var role: String
var chopped := false
var filled := false
var stirred := false
var tint := Color("9b4656")

func _draw() -> void:
    draw_set_transform(Vector2.ZERO, 0.0, size/Vector2(100,84))
    var dark := Color("573e37")
    var leaf := Color("59745b")
    match role:
        "beet","lemon","basil","salt","bread":
            if chopped:
                var shades := {"beet":"a74d62","lemon":"f2ce67","basil":"748955","salt":"f6eddf","bread":"c69565"}
                for p: Vector2 in [Vector2(24,54),Vector2(48,40),Vector2(66,55)]:
                    _poly([p,p+Vector2(14,-5),p+Vector2(18,6),p+Vector2(5,11)],shades[role])
                return
            match role:
                "beet":
                    _poly([Vector2(47,38),Vector2(26,29),Vector2(22,13),Vector2(39,19),Vector2(51,34),Vector2(62,13),Vector2(77,10),Vector2(68,28)],"64845f")
                    draw_circle(Vector2(51,50),22,Color("a75666"),true,-1,true)
                    _poly([Vector2(39,63),Vector2(48,79),Vector2(61,64)],"924457")
                "lemon":
                    _poly([Vector2(13,51),Vector2(20,45),Vector2(27,32),Vector2(47,24),Vector2(64,24),Vector2(76,31),Vector2(87,31),Vector2(86,39),Vector2(75,52),Vector2(57,63),Vector2(37,66),Vector2(22,60),Vector2(14,59)],"e9c05c")
                    draw_line(Vector2(34,39),Vector2(49,33),Color("f8e59b"),4,true)
                "basil":
                    draw_line(Vector2(37,71),Vector2(59,27),leaf,3,true)
                    _poly([Vector2(43,56),Vector2(25,48),Vector2(20,30),Vector2(41,33),Vector2(51,46)],"728a56")
                    _poly([Vector2(49,46),Vector2(49,26),Vector2(70,15),Vector2(71,34)],"688460")
                    _poly([Vector2(40,62),Vector2(57,49),Vector2(79,49),Vector2(64,65)],"8b9d64")
                "salt":
                    _poly([Vector2(32,35),Vector2(63,35),Vector2(67,68),Vector2(30,68)],"d8d3bb")
                    draw_rect(Rect2(33,27,29,10),Color("827d70"))
                    for x in [40,47,55]:draw_circle(Vector2(x,30),1.4,dark)
                "bread":
                    _poly([Vector2(16,49),Vector2(28,32),Vector2(49,24),Vector2(69,26),Vector2(84,39),Vector2(82,52),Vector2(67,62),Vector2(37,66),Vector2(18,61)],"c39360")
                    for x in [37,50,63]:draw_line(Vector2(x,36),Vector2(x-8,47),Color("ecd0a1"),5,true)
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
