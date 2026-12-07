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

static func paint(canvas:CanvasItem,id:String,rect:Rect2)->void:
	canvas.draw_texture_rect(ART[id],rect,false)

func _draw()->void:
	for id:String in AREAS:paint(self,id,AREAS[id])

