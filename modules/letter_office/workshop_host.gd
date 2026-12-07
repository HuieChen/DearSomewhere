extends Control
signal closed

var desk
var room_view: SubViewport
var exit_button: Button


func open(kind: String, locale: String, day: int) -> void:
	set_meta("owns_viewport_focus",true)
	var letters := kind in ["letters","collage"]
	var dimensions := Vector2i(1440,810) if letters else Vector2i(1600,900)
	var surface := SubViewportContainer.new()
	surface.name = "WorkshopSurface"
	surface.size = dimensions
	surface.scale = Vector2(1600,900) / Vector2(dimensions)
	add_child(surface)
	room_view = SubViewport.new()
	room_view.size = dimensions
	room_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	surface.add_child(room_view)
	if letters:
		desk = preload("res://modules/letter_office/postal_desk.gd").new()
		desk.set_meta("workshop_locale",locale)
		room_view.add_child(desk)
		if kind=="letters":desk.open_typewriter()
	else:
		desk = preload("res://scripts/town_sound/record_shop/postal_studio.gd").new()
		desk.locale = locale
		desk.day = day
		room_view.add_child(desk)
	exit_button = Button.new()
	exit_button.name = "LeaveWorkshop"
	exit_button.text = "×"
	exit_button.tooltip_text = ("回到邮局" if letters else "回到唱片店") if locale=="zh" else ("Back to the post office" if letters else "Back to the record shop")
	exit_button.accessibility_name = exit_button.tooltip_text
	exit_button.position = Vector2(1536,10)
	exit_button.size = Vector2(50,48)
	exit_button.add_theme_font_size_override("font_size",32)
	exit_button.pressed.connect(request_close)
	var styling=load("res://scripts/ui/paper_ui.gd")
	styling.apply_button_style(exit_button,true)
	exit_button.add_theme_stylebox_override("focus",styling.ink_focus())
	add_child(exit_button)

func request_close() -> void:
	if desk.step_back(): return
	leave()

func leave() -> void:
	if desk.save_game(): closed.emit()

