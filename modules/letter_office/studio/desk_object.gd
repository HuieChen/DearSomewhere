extends Button
## Individually interactive original stationery silhouettes, not an image of a desk.
const Desk = preload("res://modules/letter_office/desk_view.gd")
var kind: String="folio"
var caption: String=""
var font: Font
func _ready() -> void:
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus"]:add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw);mouse_exited.connect(queue_redraw)
	button_down.connect(queue_redraw);button_up.connect(queue_redraw)
func _draw() -> void:
	var lift:=Vector2(0,-3 if is_hovered() else 0)
	draw_set_transform(lift)
	if kind=="folio":
		draw_folio(size.x,size.y)
	else:
		draw_stationery_box(Rect2(Vector2.ZERO,size),false)

func draw_folio(w: float,h: float) -> void:
	draw_texture_rect(Desk.Bitmap.texture(Desk.ART + "scrap_folio.webp"), Rect2(0,0,w,h), false)

func draw_stationery_box(rect:Rect2,opened:bool) -> void:
	preload("res://modules/letter_office/studio/stationery_box.gd").paint(self,rect,opened)
