extends Control
## Only the outside of the envelope is handled here.
signal checkpoint(progress:Dictionary)
signal restored
const UI=preload("res://scripts/ui/paper_ui.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const Dust=preload("res://scripts/campaign/mail_dust.gd")
const KINDS={"mayor:0":"dust","returned_mayor:0":"flap"}
const CUES={
    "dust":["用刷子轻轻扫掉地址上的灰。","Brush the dust off the address."],
    "letters":["顺着路线找写得特别醒目的字母，背面也有。","Follow the route and jot down the big letters. Check the back too."],
    "flap":["展开纸角，抚平信封。","Unfold the corners and smooth the envelope."],
}
const INK:=Color("4a423b")
const PAPER:=Color("f4e3bd")
const ORIGIN:=Vector2(165,107)
const PLATE:=Vector2(346,142)
const Folds=preload("res://scripts/campaign/return_folds.gd")
signal paper_moved
signal fragment_contact(cue_name:String)
var folds:Folds
var start_grip:Vector2
var carrying_corner:=false
var pulled_corner:=false
const BRUSH_HOME:=Vector2(677,132)
const BRISTLES:=Vector2(-9,5)
var mode:String
var en:bool
var progress:Dictionary
var stamp:Control
var pointer:=Vector2.ZERO
var grabbed:=false
var brush:=BRUSH_HOME
var brush_lift:=0.0:
    set(value):
        brush_lift=value
        stamp.queue_redraw()
var brush_motion:Tween
var sweep_credit:=0.0

func _lift_brush(amount:float)->void:
    if brush_motion:brush_motion.kill()
    brush_motion=create_tween().set_trans(Tween.TRANS_SINE)
    brush_motion.tween_property(self,"brush_lift",amount,.16)

func _invite_brush()->void:
    if grabbed or over_handle or finished or not progress.done.is_empty() or brush_motion:return
    _lift_brush(1.0)
    brush_motion.tween_property(self,"brush_lift",0.0,.32)
var over_handle:=false
var offset:=Vector2.ZERO
var finished:=false
var cue:Label
var using_keyboard:=false
var dust_layer:Control
var dust_amount:Array[float]=[]
var mouse_drag:=false


func configure(token:String,saved:Dictionary,english:bool)->void:
    name="SealedAddressWork"
    mode=KINDS[token]
    en=english
    progress=saved.duplicate(true)
    progress.done=progress.get("done",[])
    progress.back=progress.get("back",false)
    progress.letters=int(progress.get("letters",0))
    mouse_filter=MOUSE_FILTER_STOP
    focus_mode=FOCUS_ALL
    var placement := Rect2(18,0,616,374)
    if mode=="flap":
        const Desk=preload("res://scripts/campaign/inspection_desk.gd")
        placement=Rect2(Desk.OBJECT.position+Desk.LETTER_BOX.position,Desk.LETTER_BOX.size)
    var original:=Mail.place(self,Mail.sealed_for(token.get_slice(":",0)),placement,false)
    original.mouse_filter=MOUSE_FILTER_IGNORE
    if mode=="dust":
        dust_amount=Dust.remaining(progress)
        # JSON round-trips turn stored indices into floats. Rebuild once so
        # clearing a resumed patch cannot add a second copy of its index.
        progress.done=[]
        for i in Dust.PATCH_COUNT:
            if dust_amount[i]<=0.0:progress.done.append(i)
        dust_layer=Dust.attach(original,dust_amount,en,str(progress.get("bristles","")))
    stamp=Control.new()
    UI.place(stamp,self,Rect2(0,0,777,383))
    stamp.mouse_filter=MOUSE_FILTER_IGNORE
    stamp.draw.connect(paint)
    cue=UI.label(self,CUES[mode][int(en)],Rect2(17,383,736,67),22,Color("fff1d8"))
    cue.add_theme_constant_override("outline_size",5)
    cue.add_theme_color_override("font_outline_color",INK)
    cue.mouse_filter=MOUSE_FILTER_IGNORE
    cue.hide()
    if mode=="letters":
        var flip:=UI.paper_action(self,("Turn ticket" if en else "翻车票"),Rect2(549,285,200,50),turn)
        flip.name="TurnAddressTicket"
    if mode=="flap":
        folds=Folds.new()
        add_child(folds)
        folds.setup(original,progress,en)
        folds.save_into(progress)
        if folds.flat():complete.call_deferred()
    pointer=home()
    accessibility_name=cue.text
    grab_focus()
    if mode=="dust":
        mouse_exited.connect(func():hover_at(Vector2(-500,-500)))
        if dust_amount.max()<=0.0:complete.call_deferred()
        else:create_tween().tween_interval(.76).finished.connect(_invite_brush)

func home()->Vector2:
    match mode:
        "dust":return brush
        "letters":return glyph_at(int(progress.letters)%3)
        "flap":return folds.home()
        _:return Vector2.ZERO

func dust_at(i:int)->Vector2:
    if is_instance_valid(dust_layer):
        return Vector2(18,0)+dust_layer.position+Dust.patch(i)*dust_layer.scale
    return Vector2(18,0)+Dust.patch(i)
func glyph_at(i:int)->Vector2:return Vector2(215+i*93,181)
func hover_at(pos:Vector2)->void:
    var hot:=false
    match mode:
        "flap":
            var point:=folds.hit(pos)
            hot=point>=0
            if point!=folds.hovering:
                folds.hovering=point
                folds.hint.queue_redraw()
        "dust":hot=Rect2(-26,-19,100,38).has_point((pos-brush).rotated(deg_to_rad(39)))
        "letters":
            for i in (4 if progress.back else 3):
                var p:=Vector2(204+i*75,181) if progress.back else glyph_at(i)
                if pos.distance_to(p)<36:hot=true
    if hot==over_handle:return
    over_handle=hot
    if mode=="dust" and not grabbed:_lift_brush(.7 if hot else 0.0)
    mouse_default_cursor_shape=(CURSOR_POINTING_HAND if mode=="letters" else CURSOR_DRAG) if hot else CURSOR_ARROW
    stamp.queue_redraw()

func _release_corner()->void:
    carrying_corner=false
    pulled_corner=false
    mouse_default_cursor_shape=CURSOR_ARROW
    over_handle=false

func cancel_fold()->void:
    _release_corner()
    grabbed=false
    folds.finish(false)
    pointer=home()
    queue_ink()

func ink(value:String,point:Vector2,height:int,color:=INK)->void:
    stamp.draw_string(get_theme_default_font(),point,value,HORIZONTAL_ALIGNMENT_LEFT,-1,height,color)
func paint()->void:
    if mode not in ["flap","dust"]:
        stamp.draw_rect(Rect2(ORIGIN,PLATE),PAPER)
    match mode:
        "dust":
            paint_brush()
        "letters":
            var text:String="STOP" if progress.back else "BUS"
            ink("←  loop line  ·  Wednesday" if progress.back else "Wednesday  ·  loop line  →",ORIGIN+Vector2(14,26),17)
            for i in text.length():
                var p:=glyph_at(i) if not progress.back else Vector2(204+i*75,181)
                ink("via",p+Vector2(-16,-18),13)
                ink(text[i],p+Vector2(-6,14),35,Color("875144"))
                ink("·",p+Vector2(34,8),17)
            ink("BUSSTOP".substr(0,progress.letters),ORIGIN+Vector2(38,124),22)
    if using_keyboard and has_focus() and not grabbed:
        stamp.draw_arc(pointer,9,0,TAU,18,Color("8a6551"),2,true)


func paint_brush()->void:
    var lift:=0.0 if grabbed else brush_lift
    stamp.draw_set_transform(brush+Vector2(0,-5.0*lift),deg_to_rad(-39-5*lift),Vector2.ONE)
    var shadow:=PackedVector2Array()
    for i in 28:
        shadow.append(Vector2(23,8+6*lift)+Vector2.from_angle(float(i)*TAU/28.0)*Vector2(44,12))
    stamp.draw_colored_polygon(shadow,Color(.25,.14,.08,.14))
    stamp.draw_colored_polygon(PackedVector2Array([Vector2(-20,-16),Vector2(12,-11),Vector2(24,-7),Vector2(24,7),Vector2(12,11),Vector2(-20,16),Vector2(-24,9),Vector2(-24,-9)]),Color("c6a171"))
    stamp.draw_line(Vector2(23,0),Vector2(64,0),Color("975f3c"),14.0,true)
    stamp.draw_circle(Vector2(64,0),7,Color("975f3c"),true,-1.0,true)
    stamp.draw_line(Vector2(24,-3),Vector2(64,-3),Color("bc8456"),3.0,true)
    stamp.draw_colored_polygon(PackedVector2Array([Vector2(7,-12),Vector2(23,-8),Vector2(23,8),Vector2(7,12)]),Color("a79063"))
    for i in 6:
        var y:=float(i-2)*4
        stamp.draw_line(Vector2(-20,y),Vector2(6,y*.68),Color("ae895c"),1.0,true)
    stamp.draw_set_transform(Vector2.ZERO)

func turn()->void:
    progress.back=not progress.back
    save_progress()
    queue_ink()
func queue_ink()->void:
    if mode=="flap":folds.refresh()
    stamp.queue_redraw()

func _gui_input(event:InputEvent)->void:
    if finished:return
    if mode=="flap" and event is InputEventMouseMotion and grabbed:
        if event.position.distance_to(start_grip)>7.0:pulled_corner=true
        move_to(event.position)
        accept_event()
        return
    if event is InputEventMouseMotion and not grabbed:
        using_keyboard=false
        hover_at(event.position)
        return
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed and mode=="flap" and grabbed:
        cancel_fold()
        accept_event()
        return
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        using_keyboard=false
        pointer=event.position
        if event.pressed and carrying_corner:
            move_to(pointer)
            drop()
        elif event.pressed:
            grab_focus()
            take(pointer)
            if mode=="flap" and not grabbed:
                pointer=home()
                folds.invite()
            mouse_drag=mode=="dust" and grabbed
        elif mode=="flap" and grabbed and not event.canceled and not pulled_corner and event.position.distance_to(start_grip)<=7.0:
            # A tap lifts and holds the same corner until a second tap.
            carrying_corner=true
            mouse_default_cursor_shape=CURSOR_DRAG
            folds.rewind()
        elif mode=="flap" and grabbed:
            if event.canceled:
                cancel_fold()
            else:
                move_to(event.position)
                drop()
        else:drop()
        accept_event()
    elif event is InputEventMouseMotion and grabbed:
        move_to(event.position)
        accept_event()
    elif event is InputEventKey and event.pressed:
        using_keyboard=true
        var code:int=event.keycode if event.keycode!=0 else event.physical_keycode
        var dir:Vector2={KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}.get(code,Vector2.ZERO)
        if dir!=Vector2.ZERO:
            move_to((pointer+dir*(3 if event.shift_pressed else 16)).clamp(Vector2.ZERO,Vector2(765,375)))
        elif code in [KEY_SPACE,KEY_ENTER]:
            if grabbed:drop()
            else:take(pointer)
        else:return
        accept_event()
    queue_ink()

func _input(event:InputEvent)->void:
    if mode=="flap" and grabbed and event.is_action_pressed("ui_cancel"):
        cancel_fold()
        get_viewport().set_input_as_handled()
        return
    if not mouse_drag:return
    if event is InputEventMouseMotion:
        move_to(make_input_local(event).position)
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
        if not event.canceled:move_to(make_input_local(event).position)
        drop()
    else:return
    get_viewport().set_input_as_handled()

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and grabbed:
        if mode=="dust":drop()
        elif mode=="flap":cancel_fold()

func take(pos:Vector2)->void:
    match mode:
        "dust":
            var contact:Vector2=(pos-brush).rotated(deg_to_rad(39))
            grabbed=Rect2(-26,-19,100,38).has_point(contact)
            offset=brush-pos
            if grabbed:
                fragment_contact.emit("paper_touch")
                sweep_credit=.7
                _lift_brush(0.0)
            else:
                fragment_contact.emit("paper_stop")
                _lift_brush(1.35)
                brush_motion.tween_property(self,"brush_lift",0.0,.34)
        "letters":
            var idx:int=progress.letters
            if idx>=7 or progress.back!=(idx>=3):return
            var at:=Vector2(204+(idx-3)*75,181) if idx>=3 else glyph_at(idx)
            if pos.distance_to(at)<36:
                progress.letters=idx+1
                if idx==6:complete()
                else:save_progress()
        "flap":
            grabbed=folds.begin(pos)
            if grabbed:
                start_grip=pos
                pulled_corner=false
                paper_moved.emit()
            else:
                fragment_contact.emit("paper_stop")
                if using_keyboard:pointer=home()

func move_to(pos:Vector2)->void:
    pointer=pos
    if grabbed:
        match mode:
            "dust":
                var start:=brush
                brush=pos+offset
                _sweep(start+BRISTLES,brush+BRISTLES)
            "flap":
                folds.follow(pos)
    queue_ink()

func _sweep(from:Vector2,to:Vector2)->void:
    var distance:=from.distance_to(to)
    if distance<.5:return
    # Integrate over travelled distance so identical strokes clean the same
    # amount even when the pointer reports fewer motion events.
    var samples:=maxi(1,ceili(distance/6.0))
    for i in Dust.PATCH_COUNT:
        if dust_amount[i]<=0.0:continue
        var cleared:=0.0
        for sample in samples:
            var at:=from.lerp(to,(float(sample)+.5)/samples)
            cleared+=(1.0-smoothstep(5.0,34.0,at.distance_to(dust_at(i))))*distance/samples
        sweep_credit+=minf(dust_amount[i],cleared/72.0)
        dust_amount[i]=maxf(0.0,dust_amount[i]-cleared/72.0)
        if dust_amount[i]<=0.0 and i not in progress.done:progress.done.append(i)
    # No sound when the bristles are in the air or retracing clean paper.
    if sweep_credit>=.95:
        fragment_contact.emit("brush_pass")
        sweep_credit=0.0
    progress.dust=dust_amount.duplicate()
    if is_instance_valid(dust_layer):
        dust_layer.sweep(from-Vector2(18,0),to-Vector2(18,0))
        dust_layer.refresh()
        if dust_amount.max()<=0.0:progress.erase("bristles")
        elif dust_layer.brushed:progress.bristles=Marshalls.raw_to_base64(dust_layer.residue)

func drop()->void:
    if not grabbed:return
    grabbed=false
    mouse_drag=false
    match mode:
        "dust":
            brush=BRUSH_HOME
            over_handle=false
            pointer=home()
            if not using_keyboard:hover_at(get_local_mouse_position())
            if dust_amount.max()<=0.0:
                save_progress()
                complete()
        "flap":
            _release_corner()
            folds.finish(true)
            folds.save_into(progress)
            pointer=home()
            if folds.flat():
                complete()
            else:
                if folds.index<3 and folds.turns[folds.index]==1:paper_moved.emit()
                if folds.open_paper():
                    accessibility_name="Smooth the creases." if en else "抚平折痕。"
    if not finished:save_progress()
    queue_ink()

func save_progress()->void:checkpoint.emit(progress.duplicate(true))

func complete()->void:
    if finished:return
    finished=true
    grabbed=false
    cue.text=["Star South" if en else "南星","BUS STOP","DUTY DESK"][["dust","letters","flap"].find(mode)]
    cue.add_theme_font_size_override("font_size",30)
    queue_ink()
    # Leave the address visible before recording the clue.
    get_tree().create_timer(.75).timeout.connect(func():
        if is_inside_tree():restored.emit(),CONNECT_ONE_SHOT)
