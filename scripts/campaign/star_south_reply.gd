extends Control
## One outgoing reply, one incoming invitation. Both use the original decision
## and save slot. A hand in motion never counts as posted mail.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const Ink=preload("res://scripts/campaign/letter_ink.gd")
const FRAME=Rect2(472,184,456,304)
var page:Control
var frame:Control
var prints:Dictionary={}
var origin:Dictionary={}
var moving:Button
var offset:Vector2
var down:Vector2
var dragging:=false
var choosing:=false

func configure(paper:Control)->void:
    page=paper
    name="StarSouthPost"
    mouse_filter=MOUSE_FILTER_IGNORE
    if page.event_id=="returned_mayor":
        _drafts()
    else:
        _photographs()

func _caption(message:String,bounds:Rect2)->Label:
    var label:=UI.paper_heading(self,message,bounds,27)
    label.add_theme_stylebox_override("normal",UI.label_stock(Color("fff0cf"),Vector2(20,5)))
    label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    label.mouse_filter=MOUSE_FILTER_IGNORE
    return label

func _target(option:Dictionary,box:Rect2)->Button:
    var id:String=option.id
    var button:=UI.ink_action(self,"",box,func():_pick(id))
    button.name="Choice_"+id
    button.accessibility_name=page._localized(option,"label")
    button.pivot_offset=button.size*.5
    button.draw.connect(func():
        var shadow:=Rect2(Vector2(2,5),button.size)
        button.draw_rect(shadow.grow(3),Color(0.12,.045,.017,.13))
        button.draw_rect(shadow,Color(0.12,.045,.017,.25)))
    prints[id]=button
    origin[button]=box.position
    button.focus_entered.connect(_emphasis.bind(button,true))
    button.focus_exited.connect(_emphasis.bind(button,false))
    button.mouse_entered.connect(_emphasis.bind(button,true))
    button.mouse_exited.connect(_emphasis.bind(button,false))
    return button

func _emphasis(button:Button,on:bool)->void:
    if choosing or moving==button:return
    button.scale=Vector2.ONE*(1.035 if on or button.has_focus() else 1.0)

func _drafts()->void:
    _caption(page._tr("邻镇的相亲邀请，南星想怎么回？","How should Star South reply to the invitation?"),Rect2(358,26,684,64))
    for i in page.step.options.size():
        var option:Dictionary=page.step.options[i]
        var paper:=Mail.place(self,"cici_sheet",Rect2(0,0,426,374))
        var crop:=Mail.stock_bounds(paper)
        var x:=700.0+(-1 if i==0 else 1)*(crop.size.x*.5+35)
        var card:=_target(option,Rect2(Vector2(x,299)-crop.size*.5,crop.size))
        paper.reparent(card,false)
        paper.position=-crop.position
        paper.mouse_filter=MOUSE_FILTER_IGNORE
        var line:=UI.label(card,"",Rect2(crop.size*Vector2(.08,.092),crop.size*Vector2(.84,.625)),26,Color("533c31"))
        line.name="ReplyText"
        line.text=page._localized(option,"label")
        line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        line.mouse_filter=MOUSE_FILTER_IGNORE
        line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        while line.get_minimum_size().y>crop.size.y*.62 and line.get_theme_font_size("font_size")>20:
            line.add_theme_font_size_override("font_size",line.get_theme_font_size("font_size")-1)
        line.size=crop.size*Vector2(.84,.625)
        var stamp:=Ink.impression(card,"dog",crop.size*Vector2(.77,.824),crop.size.x*.15,-11,.15)
        stamp.name="Paw"
        card.rotation=-.046 if i==0 else .046

func _photographs()->void:
    var tip:=_caption(page._tr("挑一张装进相框，另一张留给 cici。","Frame one photo to send. Cici keeps the other."),Rect2(324,35,752,68))
    tip.name="PhotoDestination"
    frame=Control.new()
    frame.name="GiftFrame"
    frame.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(frame,self,FRAME)
    frame.draw.connect(page._draw_gift_print.bind(frame,false,false,true))
    var caption:=UI.label(frame,"",Rect2(28,114,400,76),28,Color("60402e"))
    caption.name="GiftDedication"
    caption.text=page._tr("寄往邻镇","To the next town")
    match page.controller.journey.state.flags.get("mayor_reply",""):
        "ask":caption.text=page._tr("我带一个人，cici。","One guest. Cici.")
        "decline":caption.text=page._tr("野餐见！","See you at the picnic!")
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    caption.mouse_filter=MOUSE_FILTER_IGNORE
    Ink.impression(frame,"dog",Vector2(228,84),54,-11,.66)
    for i in page.step.options.size():
        var option:Dictionary=page.step.options[i]
        var box:=FRAME.grow(-FRAME.size.y*.073)
        box.position.x=10 if i==0 else size.x-box.size.x-10
        var photo:=_target(option,box)
        # Keep keyboard activation. The pointer can also take the actual print
        # outside its Button, so handle only the left mouse gesture ourselves.
        photo.button_mask=0
        photo.gui_input.connect(_handle.bind(photo,option.id))
        photo.draw.connect(page._draw_gift_print.bind(photo,option.id=="garden",true))
        photo.rotation=-.047 if i==0 else .05
        photo.mouse_default_cursor_shape=CURSOR_DRAG

func _handle(event:InputEvent,photo:Button,id:String)->void:
    if choosing or page.locked:return
    if not (event is InputEventMouseButton or event is InputEventMouseMotion):return
    var here:Vector2=photo.get_transform()*event.position
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if event.canceled:
            _put_back()
        elif event.pressed and moving==null:
            moving=photo
            offset=here-photo.position
            down=here
            photo.z_index=2
        elif not event.pressed and photo==moving:
            if (not dragging and here.distance_to(down)<12.0) or _at_frame(here):
                _pick(id)
            else:
                _put_back()
        photo.accept_event()
    elif event is InputEventMouseMotion and moving==photo:
        if not event.button_mask&MOUSE_BUTTON_MASK_LEFT:
            _put_back()
            return
        if here.distance_to(down)>=12:dragging=true
        if dragging:
            photo.position=(here-offset).clamp(Vector2.ZERO,size-photo.size)
            frame.modulate=Color(1.14,1.10,1) if _at_frame(here) else Color.WHITE

func _at_frame(point:Vector2)->bool:
    return FRAME.grow(18).has_point(point) or (dragging and FRAME.has_point(moving.position+moving.pivot_offset))

func _put_back()->void:
    if moving==null:return
    moving.position=origin[moving]
    moving.z_index=0
    moving.scale=Vector2.ONE
    moving=null
    dragging=false
    frame.modulate=Color.WHITE

func _notification(what:int)->void:
    if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT] and not choosing:_put_back()

func _pick(id:String)->void:
    if choosing or page.locked or (moving!=null and moving!=prints[id]):return
    choosing=true
    var chosen:Button=prints[id]
    if frame!=null:frame.modulate=Color.WHITE
    chosen.z_index=2
    var hand:=create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    hand.tween_property(chosen,"rotation",0.0,.14)
    hand.tween_property(chosen,"scale",Vector2.ONE,.14)
    if frame!=null:
        page.sound.play("paper")
        hand.tween_property(chosen,"position",FRAME.get_center()-chosen.pivot_offset,.18)
    else:
        page.sound.play("paper")
        var paw:Control=chosen.get_node("Paw")
        paw.scale=Vector2.ONE*1.24
        hand.tween_property(paw,"scale",Vector2.ONE,.13)
        hand.tween_property(paw,"modulate:a",.91,.08)
        hand.tween_interval(.20)
    await hand.finished
    if not is_inside_tree() or page.locked or page.controller.host.modal!=page:return
    page.answer.choice=id
    page._submit()
    # The journey refused the save. Restore both originals, with no false stamp.
    if is_inside_tree() and not page.locked:
        var failure:String=page.notice.text
        page.answer.erase("choice")
        page._build()
        page.notice.text=failure
        page.notice.add_theme_stylebox_override("normal",UI.label_stock(Color("f4e9d4"),Vector2(16,6)))
        page.notice.show()
