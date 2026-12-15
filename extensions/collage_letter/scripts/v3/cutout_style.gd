extends RefCounted
## Modern printed scraps: common source stock, distinct weight, ink and cut edge.
const BASE=preload("res://assets/fonts/NotoSansSC.ttf")
const READER=preload("res://assets/fonts/handwriting/LXGWWenKaiTC-Regular.ttf")
const BRUSH=preload("res://assets/fonts/handwriting/MaShanZheng-Regular.ttf")
const PEN=preload("res://assets/fonts/Caveat.ttf")
const Paper=preload("res://extensions/collage_letter/scripts/letter_paper.gd")
static var fonts:Dictionary={}
static func variant(data:Dictionary) -> int:
 return int(data.get("print_variant",absi(str(data.get("source",data.get("id","paper")) ).hash())%7))
static func font_for(data:Dictionary) -> Font:
 if data.get("reader_leaf",false):
  var latin:=str(data.get("word","")).is_valid_identifier()
  var v:=variant(data)%7
  if v in [1,5]:return PEN if latin else BRUSH
  if v in [0,4,6]:return READER
 var weight=[400,700,500,800,400,600,400][variant(data)%7]
 if data.get("book_print",false):weight=[400,500,450,600,400,500,400][variant(data)%7]
 if not fonts.has(weight):
  var f=FontVariation.new();f.base_font=BASE;f.variation_opentype={2003265652:weight};fonts[weight]=f
 return fonts[weight]
static func ink(data:Dictionary) -> Color:
 if data.get("reader_leaf",false):return Color(["414037","273e38","433834","fff1cf","843e29","284554","41372d"][variant(data)%7])
 if data.get("book_print",false):return Color(["463d35","3b4640","51413a","493f36","614132","414541","463c31"][variant(data)%7])
 return Color(["40372e","254f47","383a39","fff1ce","813e30","304e5b","564230"][variant(data)%7])
static func paint(node:CanvasItem,r:Rect2,data:Dictionary,lift:float=0.0) -> void:
 var v=variant(data)%7
 var paper_color=Color(["f8e4b6","ccdccc","d3d7d2","345953","f0c4a5","c9dade","fff6df"][v])
 if data.get("book_print",false):paper_color=Color(["f6ebd5","e3e2d1","f4e7cb","f9f3e5","e9d5ba","e2dfd1","f9f4e9"][v])
 if data.get("reader_leaf",false):paper_color=Color(["f5e4b7","fff9e7","f2e4cc","41675d","edd1aa","c7d7ce","faf4df"][v])
 var poly=Paper.outline(r,0 if v in [0,2,4,5] else 1)
 for layer in range(3,0,-1):
  var shadow=PackedVector2Array()
  for p in poly:shadow.append(p+Vector2(0.8+layer*0.55,0.6+layer*0.7+lift*0.2))
  node.draw_colored_polygon(shadow,Color(0.16,0.14,0.1,0.045))
 var thickness=PackedVector2Array();var uv=PackedVector2Array()
 for p in poly:thickness.append(p+Vector2(0.3,1));uv.append((p-r.position)/r.size)
 node.draw_colored_polygon(thickness,paper_color.darkened(0.22))
 node.draw_colored_polygon(poly,paper_color)
 Paper.Fibre.polygon(node,poly,uv,.22 if data.get("book_print",false) else .14)
 node.draw_line(r.position+Vector2(1,0.7),Vector2(r.end.x-1,r.position.y+0.7),Color(1,1,0.96,0.35),0.7,true)
