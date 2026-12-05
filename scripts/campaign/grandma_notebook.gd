extends RefCounted
## The carried notebook is distinct from Anne's general town journal.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Letter = preload("res://scripts/campaign/first_letter_sheet.gd")
const CLOSED = preload("res://assets/authoring/grandma_notebook_20261205/closed.png")
const OPEN = preload("res://assets/authoring/grandma_notebook_20261205/open.png")
const LEFT_PAGE := Rect2(273, 174, 457, 511)
const RIGHT_PAGE := Rect2(866, 174, 450, 511)

static func show_book(host: Control) -> void:
	if not host.campaign.journey.state.evidence.has("notebook"):
		return
	var root: Control = host._overlay()
	root.name = "GrandmaNotebook"
	host.campaign.hide_journey_note_for_closeup()
	var size := Vector2(1200.0, 1200.0 * OPEN.get_height() / OPEN.get_width())
	var art := UI.texture(root, "", Rect2((Vector2(1600, 900) - size) * .5, size))
	art.texture = OPEN
	art.name = "GrandmaNotebookArtwork"
	var english: bool = host.preferences.values.language == "en"
	var hand: Font = Letter.EN_HAND if english else Letter.ZH_HAND
	var title := UI.label(root, host._tr("外婆的本子", "Grandma’s notebook"), Rect2(273, 110, 457, 54), 34)
	title.name = "GrandmaNotebookTitle"
	title.add_theme_font_override("font", hand)
	_write(root, "GrandmaNotebookEntry", _record(host, "notebook"), LEFT_PAGE, hand)
	# Related writing appears only after the player has actually obtained it.
	var related := _record(host, "arthur_thursday")
	if not related.is_empty():
		_write(root, "GrandmaNotebookRelated", related, RIGHT_PAGE, hand)
	var close := UI.button(root, "×", Rect2(1333, 77, 54, 54), host._dismiss_modal.bind(true))
	close.name = "CloseGrandmaNotebook"
	close.accessibility_name = host._tr("合上外婆的本子", "Close Grandma’s notebook")
	close.flat = true
	for state: String in ["normal", "hover", "pressed"]:
		close.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	close.grab_focus()
	host.sound.play("paper")

static func _record(host: Control, key: String) -> String:
	var evidence: Dictionary = host.campaign.journey.state.evidence
	if not evidence.has(key):
		return ""
	var value: Variant = evidence[key]
	var text: String = str(value.get("text", value.get("description", ""))) if value is Dictionary else str(value)
	if host.preferences.values.language == "en":
		for event: Dictionary in host.campaign.journey.catalog.events:
			for step: Dictionary in event.steps:
				if step.get("gives_en", {}).has(key):
					return str(step.gives_en[key])
	return text

static func _write(root: Control, node_name: String, text: String, rect: Rect2, hand: Font) -> void:
	var writing := UI.body(root, text, rect, 30)
	writing.name = node_name
	writing.add_theme_font_override("normal_font", hand)
	writing.add_theme_color_override("default_color", Color("59464b"))
	writing.clip_contents = true
	writing.focus_mode = Control.FOCUS_ALL
