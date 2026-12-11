extends Control
## Reread the actual words, with no second copy of the draft and no required
## confirmation. The pencil leaves this side of the desk when the flap closes.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const Desk=preload("res://scripts/campaign/daily_mail_desk.gd")
const Handling=preload("res://scripts/campaign/letter_handling.gd")
var desk:Control
var hand:Handling
var page:=0
var pages:=1
var lines:=0
var ink:Label
var number:Label
var previous:Button
var following:Button
var paper_rect:Rect2
var edge:Control
var mouth_y:float
var grip:Vector2
var dragged:=false
var pulling:=false
const EXPOSED:=24.0

func configure(owner_desk:Control,handling:Handling,draft:Dictionary,count:int)->void:
    mouse_filter=MOUSE_FILTER_IGNORE
    desk=owner_desk
    hand=handling
    var words:String=desk._tr("再写几句","Keep writing")
    if count==1:words=desk._tr("展开修改","Unfold and edit")
    if count==2:words=desk._tr("取出修改","Take out and edit")
    var pen:=Desk.bare(Button.new())
    UI.place(pen,self,Rect2(-144,354,184,99))
    pen.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    pen.pressed.connect(desk.revise_letter.bind(hand))
    pen.name="ReviseLetter"
    pen.accessibility_name=words
    pen.set_meta("owns_interaction_feedback",true)
    var art:=hand.place_pencil(pen,Vector2(92,30))
    var caption:=UI.label(pen,"",Rect2(0,57,184,35),19,Desk.INK)
    caption.autowrap_mode=TextServer.AUTOWRAP_OFF
    caption.text=words
    caption.name="PencilCaption"
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    var lift:=func():art.position.y=17
    var rest:=func():art.position.y=22
    pen.mouse_entered.connect(lift)
    pen.mouse_exited.connect(rest)
    pen.focus_entered.connect(lift)
    pen.focus_exited.connect(rest)
    set_process(count==2)
    if count==2:_leave_edge(words)
    if count!=0:return
    var paper:=hand.fold_art
    var stock:=Mail.stock_bounds(paper.get_child(0))
    paper_rect=Rect2(stock.position+paper.position,stock.size)
    var face:=Control.new()
    face.name="OwnLetterFace"
    face.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(face,paper,stock)
    var cutout:=str(draft.get("cutout",""))
    var attached:bool=desk.LETTER_CUTOUTS.has(cutout)
    var bounds:=Rect2(Vector2.ZERO,stock.size).grow_individual(-26,-26,-26,-79 if attached else -27)
    ink=UI.label(face,"",bounds,21,Color("534739"))
    ink.name="OwnLetterInk"
    ink.clip_text=true
    ink.add_theme_font_override("font",desk._anne_hand())
    ink.add_theme_constant_override("line_spacing",2)
    ink.text=str(draft.get("text",""))
    # Let the same Label that shapes the player's words determine the page
    # breaks. A line may contain mixed scripts, spaces, emoji or literal tags.
    lines=maxi(1,floori(bounds.size.y/(ink.get_line_height()+2.0)))
    ink.max_lines_visible=lines
    ink.size=bounds.size
    pages=maxi(1,ceili(float(ink.get_line_count())/lines))
    if attached:desk._draw_cutout(face,Rect2(stock.size-Vector2(80,72),Vector2(53,56)),cutout)
    if pages==1:return
    number=UI.label(self,"",Rect2(458,406,120,47),21,Desk.INK)
    number.name="OwnLetterPageNumber"
    number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    number.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    previous=_arrow(-1,398)
    following=_arrow(1,578)
    _show_page(clampi(int(desk.answer.get("proof_page",0)),0,pages-1))

# The same opening used for insertion clips the lower half of the print.
# Grip only the visible paper. The flap above it still closes the envelope.
func _leave_edge(words:String)->void:
    var outline:=hand._mail_outline(hand.fold_art)
    var width:=outline.size.x*.80
    # Follow the slightly tilted mouth in the authored collage envelope.
    mouth_y=hand.fold_art.position.y+hand.fold_line-outline.size.y*.012-width*.010
    edge=ColorRect.new()
    edge.name="UnsealedPaperEdge"
    edge.accessibility_name=words
    edge.mouse_default_cursor_shape=CURSOR_DRAG
    # Control clipping uses the screen axes and leaves a sliver over the lip.
    edge.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
    UI.place(edge,self,Rect2(outline.get_center().x-width*.5,mouth_y-EXPOSED,width,EXPOSED))
    var sheet:=Mail.place(edge,Mail.COMMON_SHEET,Rect2(0,0,width,width*1.30))
    sheet.position-=Mail.stock_bounds(sheet).position
    sheet.modulate=Color("fbf3e6")
    edge.rotation=.020
    edge.gui_input.connect(_grip)

func _process(_delta:float)->void:
    if not is_instance_valid(edge):return
    edge.visible=not (hand.held or hand.committing or hand.hinge_amount>.01)

func _expose(height:float)->void:
    edge.position.y=mouth_y-height
    edge.size.y=height

func _grip(event:InputEvent)->void:
    if hand.committing or hand.tracking or desk.locked:return
    if event is InputEventMouseMotion and pulling:
        var travel:Vector2=grip-edge.get_transform()*event.position
        dragged=dragged or travel.length()>5
        _expose(EXPOSED+clampf(travel.y,0.0,130.0))
        edge.accept_event()
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        edge.accept_event()
        if event.pressed:
            pulling=true
            grip=edge.get_transform()*event.position
            dragged=false
            desk.sound.play("letter_lift")
        elif pulling:
            pulling=false
            var travel:Vector2=grip-edge.get_transform()*event.position
            _expose(EXPOSED)
            if not event.canceled and (travel.y>=34 or (not dragged and travel.length()<=5)):
                desk.revise_letter(hand)
            else:desk.sound.play("letter_return")

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and pulling:
        pulling=false
        _expose(EXPOSED)

func _arrow(direction:int,x:float)->Button:
    var back:=direction<0
    var button:=Desk.bare(Button.new())
    UI.place(button,self,Rect2(x,405,59,49))
    button.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    preload("res://scripts/ui/navigation_mark.gd").caption(button,"◀" if back else "▶",22)
    button.pressed.connect(_turn.bind(direction))
    for state in ["icon_normal_color","icon_focus_color"]:button.add_theme_color_override(state,Desk.INK)
    button.add_theme_color_override("icon_disabled_color",Color("ffe9cc54"))
    button.add_theme_color_override("icon_hover_color",Color("ffcc84"))
    button.name="ProofPrevious" if back else "ProofNext"
    button.accessibility_name=desk._tr("上一页","Previous page") if back else desk._tr("下一页","Next page")
    button.set_meta("owns_interaction_feedback",true)
    return button

func _show_page(index:int)->void:
    page=index
    desk.answer.proof_page=index
    # A missed fold can leave two clipped halves. Both carry the same page.
    for label:Label in hand.find_children("OwnLetterInk","Label",true,false):
        label.lines_skipped=page*lines
    for piece:TextureRect in hand.find_children("LetterCutout","TextureRect",true,false):
        piece.visible=page==pages-1
    number.text="%d / %d"%[page+1,pages]
    previous.disabled=page==0
    following.disabled=page==pages-1

func _turn(direction:int)->void:
    if hand.committing or hand.tracking or desk.locked:return
    var next:=page+direction
    if next<0 or next>=pages:return
    if hand.held:hand._return_piece(false)
    _show_page(next)
    desk.sound.play("sheet_turn",-6.0)
    for label:Label in hand.find_children("OwnLetterInk","Label",true,false):
        label.modulate.a=.45
        label.create_tween().tween_property(label,"modulate:a",1.0,.12)

func _input(event:InputEvent)->void:
    if pulling and event.is_action_pressed("ui_cancel"):
        pulling=false
        _expose(EXPOSED)
        get_viewport().set_input_as_handled()
        return
    if pages<2 or desk.controller.host.modal!=desk:return
    var direction:=0
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode==KEY_PAGEUP:direction=-1
        if event.keycode==KEY_PAGEDOWN:direction=1
    elif event is InputEventMouseButton and event.pressed and paper_rect.has_point(get_global_transform_with_canvas().affine_inverse()*event.position):
        if event.button_index==MOUSE_BUTTON_WHEEL_UP:direction=-1
        if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:direction=1
    if direction:
        get_viewport().set_input_as_handled()
        _turn(direction)
