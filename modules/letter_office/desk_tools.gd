extends Node2D

const ART := {
	"beads": preload("res://modules/letter_office/wax_pellets.png"),
	"spoon": preload("res://modules/letter_office/wax_spoon.png"),
	"candle": preload("res://modules/letter_office/tarot_candle.png"),
	"seal": preload("res://modules/letter_office/wax_stamp.png"),
	"tape": preload("res://modules/letter_office/desk_tape.png"),
	"knife": preload("res://modules/letter_office/craft_knife.png")
}
# All positions share the writing-table crop and the near edge of its painted wood.
const AREAS := {
	"beads": Rect2(960,358,126,53),
	"spoon": Rect2(978,423,177,54),
	"candle": Rect2(1101,277,83,130),
	"seal": Rect2(915,312,43,79),
	"tape": Rect2(196,384,88,47),
	"knife": Rect2(209,436,165,25)
}

# The source wick sits at (58, 68) in the 146 × 229 tarot-shop cutout.
static func paint_candle(canvas:CanvasItem,rect:Rect2,lit:bool)->void:
	var texture:Texture2D=ART.candle
	if lit:
		canvas.draw_texture_rect(texture,rect,false)
		return
	var size:=texture.get_size()
	var fraction:=66.0/size.y
	var against_wax:=Rect2(rect.position+Vector2(0,rect.size.y*fraction),rect.size*Vector2(1,1-fraction))
	canvas.draw_texture_rect_region(texture,against_wax,Rect2(0,66,size.x,size.y-66))
	var wick:=rect.position+rect.size*Vector2(58.0/size.x,70.0/size.y)
	canvas.draw_line(wick,wick-Vector2(0,rect.size.y*.036),Color("614535"),maxf(1,rect.size.x*.022),true)

static func paint(canvas:CanvasItem,id:String,rect:Rect2)->void:
	canvas.draw_texture_rect(ART[id],rect,false)

func _draw()->void:
	for id:String in AREAS:
		if id=="candle":paint_candle(self,AREAS[id],false)
		else:paint(self,id,AREAS[id])

