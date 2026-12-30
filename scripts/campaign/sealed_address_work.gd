extends Control
## All marks and paper pieces belong to the outside of the delivered envelope.
signal checkpoint(progress:Dictionary)
signal restored
const UI=preload("res://scripts/ui/paper_ui.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const Dust=preload("res://scripts/campaign/mail_dust.gd")
const TornMail=preload("res://scripts/campaign/torn_mail.gd")
const KINDS={"mayor:0":"dust","cici_forward:0":"mask","returned_mayor:0":"flap","rae:0":"pieces"}
const CUES={
    "dust":["用刷子轻轻扫掉地址上的灰。","Brush the dust off the address."],
    "letters":["顺着路线找写得特别醒目的字母，背面也有。","Follow the route and jot down the big letters. Check the back too."],
    "mask":["把转递签叠上去，再上下移动纸条，让邮戳的波纹连起来。","Lay the slip on the address. Slide the strips to join the postmark."],
    "flap":["展开纸角，抚平信封。","Unfold the corners and smooth the envelope."],
    "pieces":["撕口对得上的两片，可以先在桌上拼起来。","Match torn edges on the desk, then lift the joined scraps together."]
}
const INK:=Color("4a423b")
const PAPER:=Color("f4e3bd")
const ORIGIN:=Vector2(165,107)
const PLATE:=Vector2(346,142)
const Folds=preload("res://scripts/campaign/return_folds.gd")
signal paper_moved
signal fragment_contact(cue_name:String)
const FRAGMENT_FIT := 25.0
var fragment_return:Tween
var returning_fragment:=-1
var folds:Folds
var start_grip:Vector2
var carrying_corner:=false
var pulled_corner:=false
const MASK_HOME:=Vector2(560,245)
const BRUSH_HOME:=Vector2(677,132)
const BRISTLES:=Vector2(-9,5)
var mode:String
var en:bool
var progress:Dictionary
var stamp:Control
var pointer:=Vector2.ZERO
var grabbed:=false
var selected:=0
var brush:=BRUSH_HOME
var brush_lift:=0.0:
    set(value):
        brush_lift=value
        stamp.queue_redraw()
var brush_motion:Tween
var sweep_credit:=0.0
var mask_aligned:=false
var docked:=false
var rails:Array[int]=[1,1,0,0]
var active_strip:=-1
var strip_grip:=0.0
var shift:=0.0
var strip_over:=-1
var focus_strip:=0
var rail_help:Label
const STRIP_INK:=Color("9e4834")
const OUTSIDE:=Color("634d3a")
const STRIDE:=63.0

func _lift_brush(amount:float)->void:
    if brush_motion:brush_motion.kill()
    brush_motion=create_tween().set_trans(Tween.TRANS_SINE)
    brush_motion.tween_property(self,"brush_lift",amount,.16)

func _invite_brush()->void:
    if grabbed or over_handle or finished or not progress.done.is_empty() or brush_motion:return
    _lift_brush(1.0)
    brush_motion.tween_property(self,"brush_lift",0.0,.32)
var mask_at:=MASK_HOME
var mask_from:=MASK_HOME
var over_handle:=false
const SNAP:=24.0
var pieces:Array[Vector2]=[]
var offset:=Vector2.ZERO
var mask_image:ImageTexture
var finished:=false
var cue:Label
var using_keyboard:=false
var dust_layer:Control
var dust_amount:Array[float]=[]
var mouse_drag:=false
var torn_mail:TornMail


func configure(token:String,saved:Dictionary,english:bool)->void:
    name="SealedAddressWork"
    mode=KINDS[token]
    en=english
    progress=saved.duplicate(true)
    progress.done=progress.get("done",[])
    progress.back=progress.get("back",false)
    progress.letters=int(progress.get("letters",0))
    if mode=="mask":
        if progress.get("mask") is Array and progress.mask.size()==2:
            mask_at=Vector2(progress.mask[0],progress.mask[1])
        if not mask_at.is_finite() or not mask_area().has_point(mask_at):mask_at=MASK_HOME
        mask_at=confine_mask(mask_at)
        docked=progress.get("registered",false) and mask_at.is_equal_approx(ORIGIN)
        var positions=progress.get("strips",[])
        if docked and positions is Array and positions.size()==4:
            for i in 4:
                if positions[i] is int or positions[i] is float:rails[i]=clampi(int(positions[i]),0,1)
        mouse_exited.connect(func():hover_at(Vector2(-500,-500)))
    mouse_filter=MOUSE_FILTER_STOP
    focus_mode=FOCUS_ALL
    var placement := Mail.RAE_ENVELOPE if mode == "pieces" else Rect2(18,0,616,374)
    if mode=="flap":
        const Desk=preload("res://scripts/campaign/inspection_desk.gd")
        placement=Rect2(Desk.OBJECT.position+Desk.LETTER_BOX.position,Desk.LETTER_BOX.size)
    var original:=Mail.place(self,Mail.sealed_for(token.get_slice(":",0)),placement,mode=="pieces")
    original.mouse_filter=MOUSE_FILTER_IGNORE
    if mode=="dust":
        dust_amount=Dust.remaining(progress)
        # JSON round-trips turn stored indices into floats. Rebuild once so
        # clearing a resumed patch cannot add a second copy of its index.
        progress.done=[]
        for i in Dust.PATCH_COUNT:
            if dust_amount[i]<=0.0:progress.done.append(i)
        dust_layer=Dust.attach(original,dust_amount,en,str(progress.get("bristles","")))
    if mode=="pieces":
        Mail.place_rae_enclosure(self,Mail.RAE_ENCLOSURE)
        torn_mail=TornMail.new()
        add_child(torn_mail)
        torn_mail.configure(original)
        torn_mail.arrange(pieces,progress,size)
        for i in pieces.size():
            if i not in progress.done:
                selected=i
                break
        place_fragments()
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
    if mode=="mask":
        make_mask()
        rail_help=UI.label(self,"",Rect2(25,376,627,66),23,Color("fff2d6"))
        rail_help.add_theme_constant_override("outline_size",5)
        rail_help.add_theme_color_override("font_outline_color",INK)
        rail_help.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        rail_help.mouse_filter=MOUSE_FILTER_IGNORE
        if docked:
            explain_strips()
            if continuous():complete.call_deferred()
    if mode=="flap":
        folds=Folds.new()
        add_child(folds)
        folds.setup(original,progress,en)
        folds.save_into(progress)
        if folds.flat():complete.call_deferred()
    pointer=strip_centre(0) if docked else home()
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
        "mask":return mask_at+PLATE*.5
        "flap":return folds.home()
        _:return pieces[selected]

func dust_at(i:int)->Vector2:
    if is_instance_valid(dust_layer):
        return Vector2(18,0)+dust_layer.position+Dust.patch(i)*dust_layer.scale
    return Vector2(18,0)+Dust.patch(i)
func glyph_at(i:int)->Vector2:return Vector2(215+i*93,181)
func piece_target(i:int)->Vector2:return torn_mail.targets[i]
static func hole(i:int)->Vector2:return Vector2(43+i*77,37+(i%2)*63)

# Keep all four windows and both registration marks on the playable desk.
func mask_area()->Rect2:
    return Rect2(Vector2.ZERO,(size-PLATE).max(Vector2.ZERO)+Vector2.ONE)

func confine_mask(pos:Vector2)->Vector2:
    return pos.clamp(Vector2.ZERO,(size-PLATE).max(Vector2.ZERO))

func hover_at(pos:Vector2)->void:
    var hot:=false
    match mode:
        "mask":
            var col:=strip_at(pos) if docked else -1
            if col!=strip_over:
                strip_over=col
                stamp.queue_redraw()
            hot=col>=0 if docked else Rect2(mask_at,PLATE).has_point(pos)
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
        "pieces":
            for i in pieces.size():
                if i not in progress.done and torn_mail.holds_point(i,pos):hot=true
    if hot==over_handle:return
    over_handle=hot
    if mode=="dust" and not grabbed:_lift_brush(.7 if hot else 0.0)
    mouse_default_cursor_shape=(CURSOR_POINTING_HAND if mode=="letters" else CURSOR_DRAG) if hot else CURSOR_ARROW
    stamp.queue_redraw()

# Only the paper pixels are shared. Position, drag and discovery remain
# private to the open letter, including after reopening an older save.
static var _grain:Image
static var _grain_rows:=0
static var _pierced:ImageTexture

static func prepare_mask(rows:int=8)->bool:
    if _pierced!=null:return true
    if _grain==null:
        _grain=Image.create(int(PLATE.x),int(PLATE.y),false,Image.FORMAT_RGBA8)
    var end:=mini(_grain_rows+rows,_grain.get_height())
    for y in range(_grain_rows,end):
        for x in _grain.get_width():
            var fleck:=sin(x*12.98+y*4.14)*.011+sin(y*.07+x*.016)*.009
            _grain.set_pixel(x,y,Color(.91+fleck,.865+fleck,.756+fleck,.97))
    _grain_rows=end
    if end<_grain.get_height():return false
    for i in 4:
        var p:=Vector2i(hole(i))
        # Both rows of ink are on the envelope. A moving shutter covers
        # one of them. No new letters are painted on solving the postmark.
        _grain.fill_rect(Rect2i(p.x-18,17,36,104),Color.TRANSPARENT)
    _pierced=ImageTexture.create_from_image(_grain)
    _grain=null
    return true

func make_mask()->void:
    # A direct resume can precede the third morning's background work.
    prepare_mask(int(PLATE.y))
    mask_image=_pierced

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
func strip_at(pos:Vector2)->int:
    var local:=pos-mask_at
    if local.y<0 or local.y>PLATE.y:return -1
    return clampi(floori((local.x-4)/77.0),0,3) if local.x>=3 and local.x<=315 else -1

func strip_centre(i:int)->Vector2:
    return mask_at+Vector2(hole(i).x,71)

func explain_strips()->void:
    rail_help.text="Slide the strips to join the wavy lines." if en else "上下拨动纸条，把邮戳的波纹接起来。"
    accessibility_description=rail_help.text
    pointer=strip_centre(focus_strip)

# A single cancellation, printed across all four bands before they slipped.
# The same curve is used both on the fixed ink and on each cut paper band.
func wave(x:float)->float:
    return 69.0+5.4*sin(x*TAU/89.0+.34)

func draw_waves(left:float,right:float,dy:float)->void:
    for row in [-3.0,3.0]:
        var pts:=PackedVector2Array()
        for k in 23:
            var x:=lerpf(left,right,k/22.0)
            pts.append(mask_at+Vector2(x,wave(x)+dy+row))
        stamp.draw_polyline(pts,STRIP_INK,1.85,true)

func slid(i:int)->float:
    return rails[i]*STRIDE+(shift if active_strip==i else 0.0)

func joint(i:int)->float:
    # Ink on the top side of a low window, or below a high one.
    return (slid(i)-float(i%2)*STRIDE)*.67

func continuous()->bool:
    if not docked:return false
    var previous:=0.0
    for i in 4:
        var height:=joint(i)
        if absf(height-previous)>1.0:return false
        previous=height
    return absf(previous)<1.0

func show_label()->void:
    var base:=Rect2(ORIGIN-Vector2(30,11),PLATE+Vector2(60,22))
    stamp.draw_rect(base,Color("ead5ae"))
    stamp.draw_rect(base.grow(-5),Color("ac8865"),false,1.5,true)
    for i in 4:
        for row in 2:
            var pos:=ORIGIN+Vector2(hole(i).x,37+STRIDE*row)
            var letter:="CICI"[i] if row==i%2 else "VOID"[i]
            stamp.draw_string(UI.ACTION_FONT,pos+Vector2(-19,11),letter,HORIZONTAL_ALIGNMENT_CENTER,38,30,INK)
    for side in [-1,1]:
        var x:float=-16 if side<0 else PLATE.x+15
        var stop:=ORIGIN+Vector2(x,68)
        for ring in [22,27]:stamp.draw_arc(stop,ring,0,TAU,56,STRIP_INK,1.7,true)
        for offset_y in [-3,3]:
            stamp.draw_line(stop+Vector2(0,offset_y),stop-Vector2(20*side,0)+Vector2(0,offset_y),STRIP_INK,2,true)
    var colour:=Color("976943")
    var shade:=Vector2(5,8) if grabbed and not mask_aligned else Vector2(2,3)
    stamp.draw_texture(mask_image,mask_at+shade,Color(.17,.12,.09,.24))
    stamp.draw_texture(mask_image,mask_at)
    stamp.draw_rect(Rect2(mask_at,PLATE),colour,false,1.5,true)
    for i in 4:
        var x:=hole(i).x
        var y:=37+slid(i)
        var hot:=i==active_strip or (docked and (i==strip_over or (using_keyboard and i==focus_strip)))
        var tint:=Color("f9edd4") if hot else Color("ecdfc3")
        var slab:=Rect2(mask_at+Vector2(x-36,3),Vector2(72,136))
        stamp.draw_rect(slab,Color("94724c") if hot else Color("c1a67f"),false,1.3,true)
        var lip:=mask_at+Vector2(x-18,17)
        stamp.draw_rect(Rect2(lip,Vector2(36,maxf(0,y-37))),tint)
        stamp.draw_rect(Rect2(mask_at+Vector2(x-18,y+20),Vector2(36,maxf(0,101-y))),tint)
        var window:=Rect2(mask_at+Vector2(x-18,y-20),Vector2(36,40))
        stamp.draw_rect(window,colour,false,1.8,true)
        draw_waves(x-36,x+36,joint(i))
        if docked and not finished:
            var knob:=mask_at+Vector2(x+26,y)
            for step in [-3,0,3]:
                stamp.draw_line(knob+Vector2(-4,step),knob+Vector2(4,step),OUTSIDE,1.4,true)
            var v:=1.0 if rails[i]==0 else -1.0
            var head:=mask_at+Vector2(x,126 if v>0 else 14)
            stamp.draw_polyline(PackedVector2Array([head+Vector2(-6,-3*v),head+Vector2(0,2*v),head+Vector2(6,-3*v)]),colour,2,true)
    draw_waves(0,7,0)
    draw_waves(310,346,0)
    if not docked:
        for corner in [Vector2(4,6),PLATE-Vector2(6,6)]:
            for at in [ORIGIN,mask_at]:
                stamp.draw_circle(at+corner,4.6,colour,false,1.6,true)
    if grabbed or over_handle and not docked:
        stamp.draw_rect(Rect2(mask_at,PLATE),Color("ffedaf"),false,2.3)

func finish_slide(row:int)->void:
    var index:=active_strip
    if index<0:return
    active_strip=-1
    shift=0.0
    rails[index]=row
    progress.strips=rails.duplicate()
    save_progress()
    fragment_contact.emit("letter_slide")
    if continuous():
        rail_help.text="CICI"
        complete()
    queue_ink()

func abort_strip()->void:
    active_strip=-1
    shift=0
    queue_ink()

func strip_input(event:InputEvent)->void:
    if event is InputEventMouseMotion:
        using_keyboard=false
        if active_strip<0:hover_at(event.position)
        else:
            shift=clampf(event.position.y-strip_grip,-STRIDE*rails[active_strip],STRIDE*(1-rails[active_strip]))
            stamp.queue_redraw()
    elif event is InputEventMouseButton:
        using_keyboard=false
        if event.button_index==MOUSE_BUTTON_RIGHT:
            abort_strip()
        elif event.button_index==MOUSE_BUTTON_LEFT:
            if event.pressed:
                grab_focus()
                active_strip=strip_at(event.position)
                if active_strip<0:return
                focus_strip=active_strip
                strip_grip=event.position.y
                shift=0
                fragment_contact.emit("paper_touch")
            elif active_strip>=0:
                if event.canceled:abort_strip()
                else:
                    var dy:float=event.position.y-strip_grip
                    finish_slide(1-rails[active_strip] if absf(dy)<6 else int(dy>0))
            stamp.queue_redraw()
        else:return
    elif event is InputEventKey and event.pressed and active_strip<0:
        using_keyboard=true
        match event.keycode:
            KEY_LEFT,KEY_RIGHT:
                focus_strip=posmod(focus_strip+(1 if event.keycode==KEY_RIGHT else -1),4)
            KEY_SPACE,KEY_ENTER,KEY_UP,KEY_DOWN:
                if event.echo:return
                active_strip=focus_strip
                finish_slide(int(event.keycode==KEY_DOWN) if event.keycode in [KEY_UP,KEY_DOWN] else 1-rails[active_strip])
            _:return
        pointer=strip_centre(focus_strip)
        stamp.queue_redraw()
    else:return
    accept_event()

func paint()->void:
    if mode=="letters":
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
        "mask":show_label()

    if using_keyboard and has_focus() and not grabbed:
        stamp.draw_arc(pointer,9,0,TAU,18,Color("8a6551"),2,true)


func place_fragments()->void:
    torn_mail.display(selected if grabbed else -1)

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
    if mode=="pieces":place_fragments()
    stamp.queue_redraw()

func _gui_input(event:InputEvent)->void:
    if finished:return
    if mode=="mask" and docked:
        strip_input(event)
        return
    if mode=="flap" and event is InputEventMouseMotion and grabbed:
        if event.position.distance_to(start_grip)>7.0:pulled_corner=true
        move_to(event.position)
        accept_event()
        return
    if event is InputEventMouseMotion and not grabbed:
        using_keyboard=false
        hover_at(event.position)
        return
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed and mode in ["mask","flap"] and grabbed:
        if mode=="mask":cancel_mask()
        else:cancel_fold()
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
            mouse_drag=mode in ["dust","pieces"] and grabbed
        elif mode=="flap" and grabbed and not event.canceled and not pulled_corner and event.position.distance_to(start_grip)<=7.0:
            # A tap lifts and holds the same corner until a second tap.
            carrying_corner=true
            mouse_default_cursor_shape=CURSOR_DRAG
            folds.rewind()
        elif mode in ["mask","flap"] and grabbed:
            if event.canceled:
                if mode=="mask":cancel_mask()
                else:cancel_fold()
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
            move_to((pointer+dir*(3 if event.shift_pressed else 16)).clamp(Vector2.ZERO,size if mode in ["mask","pieces"] else Vector2(765,375)))
        elif code in [KEY_SPACE,KEY_ENTER]:
            if grabbed:drop()
            else:take(pointer)
        else:return
        accept_event()
    queue_ink()

func _input(event:InputEvent)->void:
    if mode=="mask" and event.is_action_pressed("ui_cancel") and (grabbed or active_strip>=0):
        if grabbed:cancel_mask()
        else:abort_strip()
        get_viewport().set_input_as_handled()
        return
    if mode=="pieces" and grabbed and (event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed)):
        return_fragment()
        get_viewport().set_input_as_handled()
        return
    if mode=="flap" and grabbed and event.is_action_pressed("ui_cancel"):
        cancel_fold()
        get_viewport().set_input_as_handled()
        return
    if not mouse_drag:return
    if event is InputEventMouseMotion:
        move_to(make_input_local(event).position)
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
        if event.canceled and mode=="pieces":
            return_fragment()
        else:
            if not event.canceled:move_to(make_input_local(event).position)
            drop()
    else:return
    get_viewport().set_input_as_handled()

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and active_strip>=0:abort_strip()
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and grabbed:
        if mode=="dust":drop()
        elif mode=="mask":cancel_mask()
        elif mode=="flap":cancel_fold()
        elif mode=="pieces":return_fragment()

func cancel_mask()->void:
    grabbed=false
    mask_at=mask_from
    pointer=home()
    hover_at(get_local_mouse_position())
    queue_ink()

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
        "mask":
            grabbed=Rect2(mask_at,PLATE).has_point(pos)
            mask_from=mask_at
            offset=mask_at-pos
            mask_aligned=mask_at.is_equal_approx(ORIGIN)
            fragment_contact.emit("letter_lift" if grabbed else "paper_stop")
        "flap":
            grabbed=folds.begin(pos)
            if grabbed:
                start_grip=pos
                pulled_corner=false
                paper_moved.emit()
            else:
                fragment_contact.emit("paper_stop")
                if using_keyboard:pointer=home()
        "pieces":
            for i in range(pieces.size()-1,-1,-1):
                if i not in progress.done and torn_mail.holds_point(i,pos):
                    if returning_fragment>=0:
                        if torn_mail.together(returning_fragment,i):
                            fragment_return.kill()
                            returning_fragment=-1
                        else:fragment_return.custom_step(1.0)
                    selected=i
                    var grip:=torn_mail.scraps[i].to_local(get_global_transform()*pos)
                    offset=-grip*torn_mail.scale
                    grabbed=true
                    torn_mail.shift_group(i,pos+offset)
                    fragment_contact.emit("letter_lift")
                    break
            if not grabbed:fragment_contact.emit("paper_stop")

func move_to(pos:Vector2)->void:
    pointer=pos
    if grabbed:
        match mode:
            "dust":
                var start:=brush
                brush=pos+offset
                _sweep(start+BRISTLES,brush+BRISTLES)
            "mask":
                var next:=confine_mask(pos+offset)
                mask_at=ORIGIN if next.distance_to(ORIGIN)<=SNAP else next
                var aligned:=mask_at.is_equal_approx(ORIGIN)
                if aligned and not mask_aligned:fragment_contact.emit("paper_touch")
                mask_aligned=aligned
            "flap":
                folds.follow(pos)
            "pieces":
                if torn_mail.follow(selected,pos+offset,FRAGMENT_FIT):
                    fragment_contact.emit("paper_touch")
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
        "mask":
            progress.mask=[mask_at.x,mask_at.y]
            if mask_at.is_equal_approx(ORIGIN):
                docked=true
                progress.registered=true
                explain_strips()
                fragment_contact.emit("letter_slide")
                if continuous():complete()
            elif using_keyboard:pointer=home()
            else:hover_at(get_local_mouse_position())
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
        "pieces":
            if not torn_mail.set_down(selected,FRAGMENT_FIT):
                return_fragment()
                return
            if progress.done.size()==3:complete()
            else:
                fragment_contact.emit("letter_slide")
                if using_keyboard:
                    for i in pieces.size():
                        if i not in progress.done and not torn_mail.together(i,selected):
                            selected=i
                            break
                    pointer=home()
    if not finished:save_progress()
    queue_ink()

func save_progress()->void:checkpoint.emit(progress.duplicate(true))

func return_fragment()->void:
    grabbed=false
    mouse_drag=false
    if returning_fragment>=0:
        fragment_return.custom_step(1.0)
    var index:=selected
    torn_mail.clear_pull()
    var back:=torn_mail.last_place(index)
    if using_keyboard:pointer=back
    returning_fragment=index
    fragment_return=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    fragment_return.tween_method(func(at:Vector2):
        torn_mail.shift_group(index,at)
        place_fragments(),pieces[index],back,.20)
    fragment_return.tween_callback(func():
        returning_fragment=-1
        fragment_contact.emit("letter_return"))
    queue_ink()

func complete()->void:
    if finished:return
    finished=true
    grabbed=false
    cue.text=["Star South" if en else "南星","BUS STOP","CICI","DUTY DESK","THURSDAY"][["dust","letters","mask","flap","pieces"].find(mode)]
    cue.add_theme_font_size_override("font_size",30)
    queue_ink()
    if mode in ["pieces","mask"]:save_progress()
    # Leave the aligned holes and joined lettering visible before recording the clue.
    get_tree().create_timer(.75).timeout.connect(func():
        if is_inside_tree():restored.emit(),CONNECT_ONE_SHOT)
