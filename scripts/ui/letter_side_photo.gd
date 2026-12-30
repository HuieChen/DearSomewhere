extends Control
## A personal photograph, set down beside the paper. It never enters the envelope.
const UI = preload("res://scripts/ui/paper_ui.gd")
const View = preload("res://scripts/ui/kept_photo_view.gd")
const Photos = preload("res://scripts/campaign/grandma_photos.gd")
const Desk = preload("res://scripts/campaign/daily_mail_desk.gd")
const Hand = preload("res://scripts/campaign/first_letter_sheet.gd")

var host: Control
var photo_id: String
var prints: Array[String]
var editor: TextEdit
var paper: Button
var art: TextureRect
var note: Label
var clip: Control
var behind: TextureRect
var flipped := false
var turning := false
var pointer_action := false
var slide: Tween

static func put_down(parent: Control, game: Control, writing: TextEdit = null, folding := false) -> void:
    var id := Photos.beside_letter(game.campaign.journey.state)
    if id.is_empty(): return
    var item = (load("res://scripts/ui/letter_side_photo.gd") as GDScript).new()
    item.name = "BesideLetter"
    item.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(item,parent,Rect2(48,341,260,248) if not folding else Rect2(12,356,260,248))
    if folding: item.scale = Vector2.ONE*.84
    item.configure(game,id,writing)

func configure(game: Control, id: String, writing: TextEdit) -> void:
    host = game
    photo_id = id
    editor = writing
    prints = Photos.owned(game.campaign.journey.state)
    paper = _target("TurnDeskPhoto","",Rect2(),_turn)
    paper.rotation = -.085
    _layout()
    if is_instance_valid(editor) and prints.size()>1:
        _target("PreviousDeskPhoto","◀",Rect2(62,201,60,46),_choose.bind(-1))
        _target("NextDeskPhoto","▶",Rect2(138,201,60,46),_choose.bind(1))
    _localize_arrows()
    host.preferences.changed.connect(_preference_changed)

func _localize_arrows()->void:
    if has_node("PreviousDeskPhoto"):
        $PreviousDeskPhoto.accessibility_name=host._tr("上一张照片","Previous photograph")
        $NextDeskPhoto.accessibility_name=host._tr("下一张照片","Next photograph")

func _preference_changed(key:String,_value:Variant)->void:
    if key!="language" or not is_inside_tree():return
    _localize_arrows()
    _inscription()
    _describe_side()

func _inscription()->void:
    var en:bool=host.preferences.values.language=="en"
    note.add_theme_font_override("font",Hand.EN_HAND if en else Hand.ZH_HAND)
    note.text=Photos.text(photo_id,"note",en)
    var right:=ceilf(paper.size.y*.20)+6.0 if photo_id=="xanni_photo" else 16.0
    note.size=paper.size-Vector2(16+right,30)

func _target(id:String,glyph:String,bounds:Rect2,action:Callable)->Button:
    var button := Desk.bare(Button.new())
    button.text=glyph
    button.name=id
    button.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    # The handwriting face lacks both arrows. Use an already loaded face
    # that contains them so the first proof needs no OS font fallback.
    button.add_theme_font_override("font",preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf"))
    button.add_theme_font_size_override("font_size",30)
    button.set_meta("owns_interaction_feedback",true)
    UI.place(button,self,bounds)
    button.gui_input.connect(func(event:InputEvent):
        if event is InputEventMouseButton and event.pressed: pointer_action=true
        elif event is InputEventKey: pointer_action=false)
    button.pressed.connect(action)
    return button

func _layout()->void:
    if is_instance_valid(behind):
        remove_child(behind)
        behind.queue_free()
    clip=null
    for child in paper.get_children():
        paper.remove_child(child)
        child.queue_free()
    var space:=Rect2(10,10,240,177)
    if is_instance_valid(editor) and prints.size()>1:
        var next_id:=prints[(prints.find(photo_id)+1)%prints.size()]
        behind=View.place(self,next_id,space)
        behind.name="NextPrintUnderneath"
        behind.mouse_filter=MOUSE_FILTER_IGNORE
        behind.pivot_offset=behind.size*.5
        behind.rotation=.079
        behind.position+=Vector2(9,4)
        move_child(behind,0)
    art=View.place(paper,photo_id,space)
    paper.size=art.size
    paper.position=art.position
    paper.pivot_offset=paper.size*.5
    art.position=Vector2.ZERO
    art.mouse_filter=MOUSE_FILTER_IGNORE
    var shadow:=ColorRect.new()
    shadow.color=Color("2d1d1861")
    shadow.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(shadow,paper,Rect2(Vector2(2,4),paper.size))
    paper.move_child(shadow,0)
    # Set the final font and wrapping width before shaping the inscription.
    var ink_size:=paper.size-Vector2(32,30)
    note=UI.label(paper,"",Rect2(Vector2(16,15),ink_size),19,Color("5b4937"))
    note.name="DeskPhotoNote"
    note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    note.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    note.mouse_filter=MOUSE_FILTER_IGNORE
    _inscription()
    _show_side()

func _show_side()->void:
    View.turn_print(art,photo_id,flipped)
    note.visible=flipped
    if is_instance_valid(clip):
        paper.remove_child(clip)
        clip.queue_free()
    clip=View.paper_clip(paper,flipped,.57)
    _describe_side()

func _describe_side()->void:
    paper.accessibility_name=note.text if flipped else Photos.text(photo_id,"title",host.preferences.values.language=="en")
    paper.accessibility_description=host._tr("翻回正面","Turn face up") if flipped else host._tr("翻看背面","Turn over")

func _resume_writing()->void:
    if pointer_action and is_instance_valid(editor):
        editor.grab_focus.call_deferred()
    pointer_action=false

func _turn()->void:
    _resume_writing()
    if turning:return
    turning=true
    host.sound.play("paper",-8.0)
    var motion:=create_tween().set_trans(Tween.TRANS_SINE)
    motion.tween_property(paper,"scale:x",.035,.11).set_ease(Tween.EASE_IN)
    motion.tween_callback(func():
        flipped=not flipped
        _show_side())
    motion.tween_property(paper,"scale:x",1.0,.13).set_ease(Tween.EASE_OUT)
    motion.tween_callback(func():turning=false)

func _choose(direction:int)->void:
    _resume_writing()
    if turning:return
    var pick:=prints[posmod(prints.find(photo_id)+direction,prints.size())]
    var j=host.campaign.journey
    if not Photos.place_beside_letter(j,pick):
        host._show_save_problem(host.campaign.localized_error(j.last_error))
        return
    host._clear_save_problem()
    photo_id=pick
    flipped=false
    if slide:slide.kill()
    _layout()
    host.sound.play("sheet_turn",-6.0)
    var rest:=paper.position
    paper.position+=Vector2(25*direction,-9)
    slide=create_tween()
    slide.tween_property(paper,"position",rest,.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
