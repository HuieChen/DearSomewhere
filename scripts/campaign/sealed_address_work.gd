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
    "dust":["拿起刷子，轻扫地址上的浮土。","Pick up the brush and sweep the address."],
    "letters":["顺着车票两面的路线，记下写得特别大的字母。","Follow the route on both faces of the ticket. Pick out the large letters."],
    "mask":["把孔纸的两个套准点对在信封的小圆点上。","Match the two registration dots on the pierced paper to the envelope."],
    "flap":["捏住翘起的纸角，向左下方展平。","Pull the bent corner down and left to flatten it."],
    "pieces":["顺着断边和花纹，把三块信封纸拼回去。","Match the torn edges and floral print to mend the envelope."]
}
const INK:=Color("4a423b")
const PAPER:=Color("f4e3bd")
const ORIGIN:=Vector2(165,107)
const PLATE:=Vector2(346,142)
# Keep the wax and the address on the fixed face. Only the actual lower
# left triangle, measured from the authored cutout, turns around this seam.
const Trace=preload("res://scripts/campaign/envelope_trace.gd")
const REACH:=Trace.CORNER_SIDE
const OUT:=Vector2(-.70710678,.70710678)
var FOLD:Vector2
var corner:Polygon2D
var corner_shape:PackedVector2Array
var start_fold:=0.0
var start_grip:Vector2
var carrying_corner:=false
var pulled_corner:=false
var guide:Control
var invitation:Tween
var invitation_step:=0.0
var grip_depth:float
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
var mask_at:=MASK_HOME
var mask_from:=MASK_HOME
var over_handle:=false
const SNAP:=24.0
var fold:=0.0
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
    progress.fold=clampf(float(progress.get("fold",0)),0,1)
    fold=progress.fold
    if mode=="mask":
        if progress.get("mask") is Array and progress.mask.size()==2:
            mask_at=Vector2(progress.mask[0],progress.mask[1])
        if not mask_at.is_finite() or not mask_area().has_point(mask_at):mask_at=MASK_HOME
        mask_at=confine_mask(mask_at)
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
        for i in Dust.PATCH_COUNT:
            if dust_amount[i]<=0.0 and i not in progress.done:progress.done.append(i)
        dust_layer=Dust.attach(original,dust_amount,en)
    if mode=="pieces":
        Mail.place_rae_enclosure(self,Mail.RAE_ENCLOSURE)
        torn_mail=TornMail.new()
        add_child(torn_mail)
        torn_mail.configure(original)
        pieces.assign(TornMail.RESTING)
        for i in 3:
            if i in progress.done:pieces[i]=piece_target(i)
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
    if mode=="mask":make_mask()
    if mode=="flap":make_fold_ink(original)
    pointer=home()
    accessibility_name=cue.text
    grab_focus()
    if mode=="dust" and dust_amount.max()<=0.0:complete.call_deferred()

func home()->Vector2:
    match mode:
        "dust":return brush
        "letters":return glyph_at(int(progress.letters)%3)
        "mask":return mask_at+PLATE*.5
        "flap":return FOLD+OUT*lerpf(-82,82,fold)
        _:return pieces[selected]

func dust_at(i:int)->Vector2:
    if is_instance_valid(dust_layer):
        return Vector2(18,0)+dust_layer.position+Dust.patch(i)*dust_layer.scale
    return Vector2(18,0)+Dust.patch(i)
func glyph_at(i:int)->Vector2:return Vector2(215+i*93,181)
func piece_target(i:int)->Vector2:return torn_mail.targets[i]
func hole(i:int)->Vector2:return Vector2(43+i*77,37+(i%2)*63)

# Keep all four windows and both registration marks on the playable desk.
func mask_area()->Rect2:
    return Rect2(Vector2.ZERO,(size-PLATE).max(Vector2.ZERO)+Vector2.ONE)

func confine_mask(pos:Vector2)->Vector2:
    return pos.clamp(Vector2.ZERO,(size-PLATE).max(Vector2.ZERO))

func hover_at(pos:Vector2)->void:
    var hot:=false
    match mode:
        "mask":hot=Rect2(mask_at,PLATE).has_point(pos)
        "flap":hot=_holds_corner(pos)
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
    mouse_default_cursor_shape=(CURSOR_POINTING_HAND if mode=="letters" else CURSOR_DRAG) if hot else CURSOR_ARROW
    stamp.queue_redraw()

func make_mask()->void:
    var raster:=Image.create(int(PLATE.x),int(PLATE.y),false,Image.FORMAT_RGBA8)
    raster.fill(Color("e9debf"))
    for y in raster.get_height():
        for x in raster.get_width():
            var fleck:=sin(x*12.98+y*4.14)*.011+sin(y*.07+x*.016)*.009
            raster.set_pixel(x,y,Color(.91+fleck,.865+fleck,.756+fleck,.97))
    for i in 4:
        var p:=Vector2i(hole(i))
        raster.fill_rect(Rect2i(p-Vector2i(17,19),Vector2i(34,40)),Color.TRANSPARENT)
    mask_image=ImageTexture.create_from_image(raster)

func make_fold_ink(original:Control)->void:
    var face:=original.get_child(0) as Polygon2D
    var v:=face.polygon
    var uv:=face.uv
    var a:=REACH/v[3].distance_to(v[0])
    var b:=REACH/v[3].distance_to(v[2])
    var left:=v[3].lerp(v[0],a)
    var foot:=v[3].lerp(v[2],b)
    var l_uv:=uv[3].lerp(uv[0],a)
    var f_uv:=uv[3].lerp(uv[2],b)
    face.polygon=PackedVector2Array([v[0],v[1],v[2],foot,left])
    face.uv=PackedVector2Array([uv[0],uv[1],uv[2],f_uv,l_uv])
    var base:=original.position
    FOLD=base+(left+foot)*.5
    corner_shape=PackedVector2Array([base+left,base+foot,base+v[3]])
    corner=Polygon2D.new()
    corner.name="ReturnedCorner"
    corner.texture=face.texture
    corner.texture_filter=face.texture_filter
    corner.material=face.material
    corner.antialiased=true
    corner.polygon=corner_shape
    corner.uv=PackedVector2Array([l_uv,f_uv,uv[3]])
    add_child(corner)
    corner.draw.connect(_corner_print.bind(corner,true))
    # Show the same cancelled address, paw and number as the checking desk.
    var trace:=Trace.new()
    UI.place(trace,self,Rect2(base+v[0],v[2]-v[0]))
    trace.bent_corner=true
    trace.configure("returned",true,original,en)
    trace.name="ReturnedEnvelopeInk"
    guide=Control.new()
    guide.name="CornerGrip"
    guide.mouse_filter=MOUSE_FILTER_IGNORE
    add_child(guide)
    guide.draw.connect(_draw_grip)
    _pose_corner()
    _invite_corner()

func _corner_print(surface:CanvasItem,moving:bool)->void:
    if moving and fold<=.5:return
    Trace.print_corner(surface,corner_shape[2],moving,en)

func _pose_corner()->void:
    # Project the cutout and its ink together. The two crease endpoints stay
    # fixed even when the paper is turned completely edge on.
    var k:=2.0*fold-1.0
    corner.visible=absf(k)>.007
    var along:=Vector2(.5+.5*k,.5-.5*k)
    var across:=Vector2(along.y,along.x)
    var projection:=Transform2D(along,across,Vector2.ZERO)
    projection.origin=FOLD-projection*FOLD
    corner.transform=projection
    corner.modulate=Color("efb7c2") if k<0 else Color.WHITE
    corner.queue_redraw()

func _holds_corner(pos:Vector2)->bool:
    var tri:=corner.transform*corner_shape
    if Geometry2D.is_point_in_polygon(pos,tri):return true
    for i in 3:
        if Geometry2D.get_closest_point_to_segment(pos,tri[i],tri[(i+1)%3]).distance_to(pos)<17:return true
    return false

func _paint_corner()->void:
    _corner_print(stamp,false)
    var tri:=corner.transform*corner_shape
    if corner.visible and not finished:
        var shade:=tri.duplicate()
        shade[2]+=Vector2(5,6+9*sin(PI*fold))
        stamp.draw_colored_polygon(shade,Color("63223742"))
    stamp.draw_line(tri[0],tri[1],Color("9d535742") if finished else Color("9d53578c"),1.8,true)
func _invite_corner()->void:
    if finished or grabbed:return
    if invitation and invitation.is_valid():invitation.kill()
    invitation_step=0.0
    invitation=guide.create_tween().set_loops(2)
    invitation.tween_interval(.35)
    invitation.tween_method(func(t:float):
        invitation_step=t
        guide.queue_redraw(),0.0,1.0,.85)
    invitation.tween_interval(.4)

func _draw_grip()->void:
    if finished or (grabbed and not carrying_corner):return
    # Begin on paper and end at its real, unfolded corner. A ring identifies
    # the grip. No letter, seal or saved progress moves in this demonstration.
    var at:=home()
    var end:=corner_shape[2]-OUT*10.0
    var accent:=Color("98494b")
    if not carrying_corner:
        guide.draw_circle(at,10,Color("fff7dc"),false,5,true)
        guide.draw_circle(at,10,accent,false,2.4,true)
    if (end-at).dot(OUT)<20:return
    var from:=at+OUT*15
    var length:=from.distance_to(end)
    if not grabbed and invitation_step<1:
        var dot:=from.lerp(end,smoothstep(.0,1.0,invitation_step))
        var strength:=sin(PI*invitation_step)
        guide.draw_circle(dot,6,Color(accent,strength),true,-1,true)
        guide.draw_circle(dot,4,Color(Color("fff7dc"),strength),true,-1,true)
    var head:=PackedVector2Array([end-Vector2(0,14),end,end+Vector2(14,0)])
    guide.draw_line(end-OUT*minf(length,29),end,Color("ffebbf"),3.5,true)
    guide.draw_polyline(head,Color("ffebbf"),3.5,true)

func _release_corner()->void:
    carrying_corner=false
    pulled_corner=false
    mouse_default_cursor_shape=CURSOR_ARROW
    over_handle=false

func cancel_fold()->void:
    _release_corner()
    grabbed=false
    fold=start_fold
    pointer=home()
    queue_ink()

func ink(value:String,point:Vector2,height:int,color:=INK)->void:
    stamp.draw_string(get_theme_default_font(),point,value,HORIZONTAL_ALIGNMENT_LEFT,-1,height,color)
func marks(pos:Vector2,color:Color)->void:
    for p:Vector2 in [pos+Vector2(10,11),pos+PLATE-Vector2(11,10)]:
        # Two fine printer's marks stay visible through the overlay.
        var graphite:=Color(color,.78 if finished else (.56 if grabbed or over_handle else .36))
        stamp.draw_line(p-Vector2(3.3,0),p+Vector2(3.3,0),graphite,1.25,true)
        stamp.draw_line(p-Vector2(0,3.3),p+Vector2(0,3.3),graphite,1.25,true)
func paint()->void:
    if mode not in ["flap","pieces","dust"]:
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
        "mask":
            for i in 4:
                var p:=ORIGIN+hole(i)
                ink("CICI"[i],p+Vector2(-10,12),31)
                ink("LUMA"[i],ORIGIN+Vector2(hole(i).x-10,112 if i%2==0 else 49),31)
            var matched:=mask_at.is_equal_approx(ORIGIN)
            var colour:=Color("26634d") if matched else Color("964324") if grabbed or over_handle else INK
            marks(ORIGIN,colour)
            if mask_image!=null:
                var shade:=Vector2(5,8) if grabbed and not matched else Vector2(3,5) if over_handle and not matched else Vector2(1.5,2.5)
                stamp.draw_texture(mask_image,mask_at+shade,Color(.17,.12,.09,.22))
                stamp.draw_texture(mask_image,mask_at)
            if over_handle or grabbed or finished:
                stamp.draw_rect(Rect2(mask_at,PLATE),Color("fff0c2") if not matched else colour,false,2.5)
            marks(mask_at,colour)
        "flap":_paint_corner()
    if using_keyboard and has_focus() and not grabbed:
        stamp.draw_arc(pointer,9,0,TAU,18,Color("8a6551"),2,true)


func place_fragments()->void:
    for i in pieces.size():
        torn_mail.move_scrap(i,pieces[i],i in progress.done,grabbed and selected==i)

func paint_brush()->void:
    stamp.draw_set_transform(brush,deg_to_rad(-39),Vector2.ONE)
    var shadow:=PackedVector2Array()
    for i in 28:
        shadow.append(Vector2(23,8)+Vector2.from_angle(float(i)*TAU/28.0)*Vector2(44,12))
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
    if mode=="flap":
        _pose_corner()
        guide.queue_redraw()
    if mode=="pieces":place_fragments()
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
                _invite_corner()
            mouse_drag=mode=="dust" and grabbed
        elif mode=="flap" and grabbed and not event.canceled and not pulled_corner and event.position.distance_to(start_grip)<=7.0:
            # A tap lifts and holds the same corner until a second tap.
            carrying_corner=true
            mouse_default_cursor_shape=CURSOR_DRAG
            fold=start_fold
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
    if mode=="flap" and grabbed and event.is_action_pressed("ui_cancel"):
        cancel_fold()
        get_viewport().set_input_as_handled()
        return
    if mode!="dust" or not mouse_drag:return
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
        elif mode=="mask":cancel_mask()
        elif mode=="flap":cancel_fold()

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
        "flap":
            grabbed=_holds_corner(pos)
            if grabbed:
                if invitation and invitation.is_valid():invitation.kill()
                invitation_step=1.0
                start_fold=fold
                start_grip=pos
                pulled_corner=false
                grip_depth=clampf(absf((pos-FOLD).dot(OUT))/maxf(.08,absf(2*fold-1)),52,124)
        "pieces":
            for i in range(pieces.size()-1,-1,-1):
                if i not in progress.done and torn_mail.holds_point(i,pos):
                    selected=i
                    var grip:=torn_mail.scraps[i].to_local(get_global_transform()*pos)
                    offset=-grip*torn_mail.scale
                    grabbed=true
                    break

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
            "flap":
                var travelled:float=(pos-start_grip).dot(OUT)
                fold=clampf(start_fold+travelled/(2*grip_depth),0,1)
            "pieces":pieces[selected]=pos+offset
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
        dust_amount[i]=maxf(0.0,dust_amount[i]-cleared/72.0)
        if dust_amount[i]<=0.0 and i not in progress.done:progress.done.append(i)
    progress.dust=dust_amount.duplicate()
    if is_instance_valid(dust_layer):dust_layer.refresh()

func drop()->void:
    if not grabbed:return
    grabbed=false
    mouse_drag=false
    match mode:
        "dust":
            brush=BRUSH_HOME
            if progress.done.size()==Dust.PATCH_COUNT:
                save_progress()
                complete()
        "mask":
            progress.mask=[mask_at.x,mask_at.y]
            if mask_at.is_equal_approx(ORIGIN):complete()
            elif using_keyboard:pointer=home()
            else:hover_at(get_local_mouse_position())
        "flap":
            _release_corner()
            if fold>=.79:
                fold=1.0
                progress.fold=fold
                complete()
            else:
                if absf(fold-.5)<.09:fold=.40 if fold<.5 else .60
                progress.fold=fold
                _invite_corner()
            pointer=home()
        "pieces":
            if pieces[selected].distance_to(piece_target(selected))<25:
                pieces[selected]=piece_target(selected)
                progress.done.append(selected)
                if progress.done.size()==3:complete()
            else:pieces[selected]=TornMail.RESTING[selected]
    if not finished:save_progress()
    queue_ink()

func save_progress()->void:checkpoint.emit(progress.duplicate(true))

func complete()->void:
    if finished:return
    finished=true
    grabbed=false
    cue.text=["Star South" if en else "南星","BUS STOP","CICI","DUTY DESK","THURSDAY"][["dust","letters","mask","flap","pieces"].find(mode)]
    cue.add_theme_font_size_override("font_size",30)
    queue_ink()
    if mode=="pieces":save_progress()
    # Leave the aligned holes and joined lettering visible before recording the clue.
    get_tree().create_timer(.75).timeout.connect(func():
        if is_inside_tree():restored.emit(),CONNECT_ONE_SHOT)
