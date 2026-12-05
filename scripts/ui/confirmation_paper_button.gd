extends Button
## An inset name-slip action for the game's shared paper prompts.
const UI=preload("res://scripts/ui/paper_ui.gd")
func _ready()->void:
	UI.apply_button_style(self)
	UI.apply_stationery_action(self,false)
	add_theme_font_size_override("font_size",23)
	autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_child(preload("res://scripts/ui/button_press_feedback.gd").new())
	mouse_entered.connect(UI._play_sound.bind(self,"title_hover"))
	pressed.connect(UI._play_sound.bind(self,"paper"))
