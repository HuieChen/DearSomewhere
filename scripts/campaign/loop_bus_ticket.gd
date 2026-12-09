extends Control
## A torn corner of a bilingual town-loop ticket, attached to the outside of the letter.
const HAND=preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf")
const PAPER=Color("e1c891")
const INK=Color("56463c")
const EDGE:Array[Vector2]=[Vector2(0,0),Vector2(126,0),Vector2(126,34),Vector2(117,37),Vector2(113,35),Vector2(101,43),Vector2(91,40),Vector2(78,47),Vector2(66,43),Vector2(55,49),Vector2(43,46),Vector2(33,50),Vector2(0,50)]

func _draw()->void:
    var border:=PackedVector2Array(EDGE)
    draw_colored_polygon(border,PAPER)
    border.append(EDGE[0])
    draw_polyline(border,Color("927b5c"),1.0,true)
    draw_string(HAND,Vector2(7,20),"环镇线  LOOP",HORIZONTAL_ALIGNMENT_LEFT,-1,17,INK)
    draw_line(Vector2(7,25),Vector2(117,25),Color("aa906c"),1.0,true)
    draw_string(HAND,Vector2(7,36),"周三 WED  终点 END",HORIZONTAL_ALIGNMENT_LEFT,-1,11,INK)
