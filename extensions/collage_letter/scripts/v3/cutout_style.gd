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
 var stock:="cut%d" % v
 if data.get("reader_leaf",false) and v==2:stock="cut7"
 Paper.Art.place(node,stock,r,2.0+lift*.3)
