extends StyleBoxTexture
## The same painted paper edge used by the town's menus.
const UI = preload("res://scripts/ui/paper_ui.gd")

func _init() -> void:
	texture = UI.PAINTED_PAPER
	region_rect = UI.PAINTED_PAPER_REGION
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		set_texture_margin(side, 32)
		set_content_margin(side, 28)
