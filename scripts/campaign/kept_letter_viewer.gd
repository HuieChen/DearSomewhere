extends Control
## A carried object, independent of the postal workbench and campaign checkpoints.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Seal = preload("res://scripts/campaign/first_letter_seal.gd")
const Sheet = preload("res://scripts/campaign/first_letter_sheet.gd")
const Mail = preload("res://scripts/campaign/authored_mail.gd")
enum Phase { SEALED, INSIDE, FOLDED, READING }
var host: Control
var phase := Phase.SEALED
var page := 0
var pages: Array = []
var letter_id := "grandmother"
var original: Dictionary
var area: Control
var stack: Control
var english := false
var close_button: Button

static func show_grandma(game: Control, id := "grandmother") -> void:
    # Ownership is earned by reading this letter, not by selecting a future task.
    if id == "grandmother":
        if game.view!="postal_loft" or not game.campaign.journey.state.evidence.has("notebook"):return
    elif id == "last_letter":
        var location:String=game.campaign.journey.state.flags.get("last_letter_place","")
        if location!="bag" and (location!="attic" or game.view!="postal_loft"):return
    else:
        return
    var overlay: Control = game._overlay(true, .39)
    overlay.name = "KeptLetterViewer"
    if game.view=="postal_loft":
        var desk_focus:=Vector2(1062,371) if id=="grandmother" else Vector2(974,367)
        var zoom:=2.65
        var room:=UI.texture(overlay,str(preload("res://scripts/campaign/campaign_art.gd").get_binding("loft_background")),Rect2(Vector2(800,452)-desk_focus*zoom,Vector2(1600,900)*zoom))
        room.name="AtticWritingDesk"
        room.mouse_filter=MOUSE_FILTER_IGNORE
    var viewer = (load("res://scripts/campaign/kept_letter_viewer.gd") as GDScript).new()
    viewer.name = "KeptLetterObject"
    UI.place(viewer, overlay, Rect2(0, 0, 1600, 900))
    viewer.configure(game,id)
    game.sound.play("paper", -6.0)

func configure(game: Control, id: String) -> void:
    host = game
    english = host.preferences.values.language == "en"
    letter_id = id
    original = host.campaign.journey.event(id).steps[3 if id=="grandmother" else 1]
    pages = original.get("pages_en", original.pages) if english else original.pages
    mouse_filter = MOUSE_FILTER_IGNORE
    close_button=UI.paper_action(self,"×",Rect2(1200,42,54,50),request_close)
    close_button.name="KeptLetterClose"
    close_button.z_index=3
    _update_frame_text()
    area = Control.new()
    area.name = "KeptLetterContent"
    area.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(area, self, Rect2(344, 182, 1036, 685))
    area.scale = Vector2(.9, .9)
    _build()
    host.preferences.changed.connect(_preference_changed)

func _update_frame_text()->void:
    close_button.accessibility_name=host._tr("收好信件","Put the letter away")

func _preference_changed(key:String, value:Variant)->void:
    if key!="language" or not is_inside_tree():return
    english=str(value)=="en"
    pages=original.get("pages_en",original.pages) if english else original.pages
    page=clampi(page,0,pages.size()-1)
    _update_frame_text()
    if phase==Phase.READING:
        var focus=get_viewport().gui_get_focus_owner()
        var focus_name:String=focus.name if is_instance_valid(focus) else ""
        _build()
        var previous_focus:=find_child(focus_name,true,false) as Control if not focus_name.is_empty() else null
        if previous_focus and previous_focus.focus_mode!=FOCUS_NONE:previous_focus.grab_focus()
        return
    var object:=area.get_child(0) as Control
    if object is Seal:object.accessibility_name=host._tr("解开信绳","Unwind the envelope cord")
    elif object is Sheet:
        object.accessibility_name=host._tr("抽出信纸","Draw out the letter") if phase==Phase.INSIDE else host._tr("展开信纸","Unfold the letter")
    else:object.set_language(english)

func _build() -> void:
    for child in area.get_children():
        area.remove_child(child)
        child.queue_free()
    close_button.position=Vector2(1200,42)
    if phase == Phase.SEALED and letter_id=="last_letter":
        var pocket:=preload("res://scripts/campaign/letter_pull.gd").new()
        UI.place(pocket,area,Rect2(88,0,860,520))
        pocket.configure(Mail.sealed_for(letter_id),original.pull_sheet,english,false,Mail.letter_tint(letter_id))
        pocket.rustled.connect(host.sound.play.bind("paper"))
        pocket.unsealed.connect(host.sound.play.bind("letter_fold"))
        pocket.extracted.connect(func():host.sound.play("flip");_advance(Phase.READING))
        pocket.grab_focus()
    elif phase == Phase.SEALED:
        var seal := Seal.new()
        seal.name = "FirstLetterSeal"
        UI.place(seal, area, Sheet.ENVELOPE)
        seal.focus_mode = FOCUS_ALL
        seal.accessibility_name = host._tr("解开信绳", "Unwind the envelope cord")
        seal.cue.connect(host.sound.play)
        seal.opened.connect(_advance.bind(Phase.INSIDE))
        seal.grab_focus()
    elif phase in [Phase.INSIDE, Phase.FOLDED]:
        var sheet := Sheet.new()
        sheet.name = "FirstLetterSheet"
        UI.place(sheet, area, Rect2(Vector2.ZERO, Vector2(1036, 685)))
        sheet.configure(Sheet.Phase.INSIDE if phase == Phase.INSIDE else Sheet.Phase.FOLDED,pages.size())
        sheet.focus_mode = FOCUS_ALL
        sheet.accessibility_name = host._tr("抽出信纸", "Draw out the letter") if phase == Phase.INSIDE else host._tr("展开信纸", "Unfold the letter")
        sheet.cue.connect(host.sound.play)
        sheet.finished.connect(_advance.bind(Phase.FOLDED if phase == Phase.INSIDE else Phase.READING))
        sheet.grab_focus()
    else:
        area.scale=Vector2.ONE
        area.position=Vector2.ZERO
        stack=preload("res://scripts/campaign/loose_letter_pages.gd").new()
        UI.place(stack,area,Rect2(0,0,1600,900))
        stack.configure(pages,letter_id,original.get("pull_sheet",""),english,page)
        stack.changed.connect(func(index:int):page=index;host.sound.play("flip"))
        close_button.position=Vector2(1172,53)

func _advance(next_phase: Phase) -> void:
    phase = next_phase
    _build()

func _input(event: InputEvent) -> void:
    if phase != Phase.READING or not is_instance_valid(host.modal) or get_parent()!=host.modal:return
    if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
        stack.turn(-1 if event.is_action_pressed("ui_left") else 1)
        get_viewport().set_input_as_handled()

func request_close() -> void:
    host._dismiss_modal(true)
