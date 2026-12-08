extends Control
## All marks and paper pieces belong to the outside of the delivered envelope.
signal checkpoint(progress:Dictionary)
signal restored
const UI=preload("res://scripts/ui/paper_ui.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const KINDS={"mayor:0":"dust","blank:0":"letters","cici_forward:0":"mask","returned_mayor:0":"flap","rae:0":"pieces"}
const CUES={
    "dust":["拿起刷子，轻扫地址上的浮土。","Pick up the brush and sweep the address."],
    "letters":["顺着车票两面的路线，记下写得特别大的字母。","Follow the route on both faces of the ticket. Pick out the large letters."],
    "mask":["把孔纸的两个套准点对在信封的小圆点上。","Match the two registration dots on the pierced paper to the envelope."],
    "flap":["沿旧折线把翻到背面的外角折回来。","Fold the bent outer corner back along its crease."],
    "pieces":["把日期签的三片断边拼回信封。","Fit the three torn edges of the date label back on the envelope."]
}
const INK:=Color("4a423b")
const PAPER:=Color("f4e3bd")
const ORIGIN:=Vector2(165,107)
const PLATE:=Vector2(346,142)
const FOLD:=Vector2(317,222)
const MASK_HOME:=Vector2(560,245)
const BRUSH_HOME:=Vector2(677,132)
var mode:String
var en:bool
var progress:Dictionary
var stamp:Control
var pointer:=Vector2.ZERO
var grabbed:=false
var selected:=0
var brush:=BRUSH_HOME
var mask_at:=MASK_HOME
var fold:=0.0
var folded_ink:Control
var pieces:Array[Vector2]=[Vector2(647,54),Vector2(640,173),Vector2(656,289)]
var offset:=Vector2.ZERO
var mask_image:ImageTexture
var finished:=false
var cue:Label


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
    if progress.get("mask") is Array:mask_at=Vector2(progress.mask[0],progress.mask[1])
    for i in 3:
        if i in progress.done:pieces[i]=piece_target(i)
    mouse_filter=MOUSE_FILTER_STOP
    focus_mode=FOCUS_ALL
    var original:=Mail.place(self,Mail.sealed_for(token.get_slice(":",0)),Rect2(18,0,616,374))
    original.mouse_filter=MOUSE_FILTER_IGNORE
    stamp=Control.new()
    UI.place(stamp,self,Rect2(0,0,777,383))
    stamp.mouse_filter=MOUSE_FILTER_IGNORE
    stamp.draw.connect(paint)
    cue=UI.label(self,CUES[mode][int(en)],Rect2(17,383,736,67),22,Color("fff1d8"))
    cue.add_theme_constant_override("outline_size",5)
    cue.add_theme_color_override("font_outline_color",INK)
    cue.mouse_filter=MOUSE_FILTER_IGNORE
    if mode=="letters":
        var flip:=UI.paper_action(self,("Turn ticket" if en else "翻车票"),Rect2(549,285,200,50),turn)
        flip.name="TurnAddressTicket"
    if mode=="mask":make_mask()
    if mode=="flap":make_fold_ink()
    pointer=home()
    accessibility_name=cue.text
    grab_focus()

func home()->Vector2:
    match mode:
        "dust":return brush
        "letters":return glyph_at(int(progress.letters)%3)
        "mask":return mask_at+PLATE*.5
        "flap":return FOLD+Vector2(0,-66+fold*132)
        _:return pieces[selected]+Vector2(48,33)

func dust_at(i:int)->Vector2:return Vector2(190+i*47,175+sin(i*1.9)*6)
func glyph_at(i:int)->Vector2:return Vector2(215+i*93,181)
func piece_target(i:int)->Vector2:return Vector2(178+i*94,154)
func hole(i:int)->Vector2:return Vector2(43+i*77,37+(i%2)*63)

func make_mask()->void:
    var raster:=Image.create(int(PLATE.x),int(PLATE.y),false,Image.FORMAT_RGBA8)
    raster.fill(Color("dbc89f"))
    for i in 4:
        var p:=Vector2i(hole(i))
        raster.fill_rect(Rect2i(p-Vector2i(17,19),Vector2i(34,40)),Color.TRANSPARENT)
    mask_image=ImageTexture.create_from_image(raster)

func make_fold_ink()->void:
    for half in 2:
        var clip:=Control.new()
        clip.clip_contents=true
        clip.mouse_filter=MOUSE_FILTER_IGNORE
        UI.place(clip,self,Rect2(FOLD+Vector2(-110,-24+24*half),Vector2(220,24)))
        var line:=UI.label(clip,"DUTY DESK",Rect2(0,-24*half,220,48),32,INK)
        line.mouse_filter=MOUSE_FILTER_IGNORE
        line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        if half==1:
            folded_ink=clip
            folded_ink.scale.y=fold*2.0-1.0

func ink(value:String,point:Vector2,height:int,color:=INK)->void:
    stamp.draw_string(get_theme_default_font(),point,value,HORIZONTAL_ALIGNMENT_LEFT,-1,height,color)
func marks(pos:Vector2,color:Color)->void:
    for p:Vector2 in [pos+Vector2(10,11),pos+PLATE-Vector2(11,10)]:
        stamp.draw_arc(p,5,0,TAU,18,color,2,true)
func paint()->void:
    if mode not in ["flap","pieces"]:
        stamp.draw_rect(Rect2(ORIGIN,PLATE),PAPER)
    match mode:
        "dust":
            ink("N A N X I N G",Vector2(168,190),35)
            for i in 7:
                if i in progress.done:continue
                for k in 13:
                    var angle:=k*2.4+i*.69
                    var v:=Vector2(cos(angle)*1.4,sin(angle))*(k%5)*4.3
                    var grain:=Color("b39976") if k%3 else Color("a98b68")
                    var radius:=float(10+((k+i)%4)*2) if k<9 else 2.2
                    if k>=9:v*=1.35
                    stamp.draw_circle(dust_at(i)+v,radius,grain,true,-1,true)
            var end:=brush+Vector2(43,-43)
            stamp.draw_line(brush,end,Color("795444"),13,true)
            stamp.draw_line(brush-Vector2(12,-13),brush+Vector2(3,-3),Color("ccaa70"),21,true)
            for i in 4:
                var p:=brush+Vector2(i*3-10,i*3-6)
                stamp.draw_line(p,p+Vector2(-11,13),Color("976f4b"),2,true)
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
            marks(ORIGIN,INK)
            if mask_image!=null:stamp.draw_texture(mask_image,mask_at)
            marks(mask_at,INK)
        "flap":
            var d:float=lerpf(-89,89,fold)
            var shape:=PackedVector2Array([FOLD+Vector2(-136,0),FOLD+Vector2(136,0),FOLD+Vector2(0,d)])
            stamp.draw_rect(Rect2(FOLD-Vector2(143,53),Vector2(287,54)),PAPER)
            if is_instance_valid(folded_ink):folded_ink.scale.y=d/89.0
            if absf(d)>1:stamp.draw_colored_polygon(shape,Color("e4cda4"))
            stamp.draw_dashed_line(FOLD+Vector2(-136,0),FOLD+Vector2(136,0),Color("956f58"),2,8,true)
            # Both halves share the same baseline when the outer corner lies flat.
        "pieces":
            stamp.draw_rect(Rect2(piece_target(0),Vector2(282,66)),Color("bfaa8c"))
            for i in 3:
                var points:=PackedVector2Array([Vector2(0,0),Vector2(94,0),Vector2(94+(8 if i!=2 else 0),18),Vector2(94-(7 if i!=2 else 0),44),Vector2(94,66),Vector2(0,66),Vector2(-7 if i>0 else 0,44),Vector2(8 if i>0 else 0,18)])
                stamp.draw_set_transform(pieces[i],0,Vector2.ONE)
                stamp.draw_colored_polygon(points,PAPER)
                ink(["TH","URS","DAY"][i],Vector2(13,44),29)
            stamp.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
    if has_focus() and not grabbed and Input.get_last_mouse_velocity().length()<1:
        stamp.draw_arc(pointer,9,0,TAU,18,Color("8a6551"),2,true)

func turn()->void:
    progress.back=not progress.back
    save_progress()
    queue_ink()
func queue_ink()->void:stamp.queue_redraw()

func _gui_input(event:InputEvent)->void:
    if finished:return
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        pointer=event.position
        if event.pressed:
            grab_focus()
            take(pointer)
        else:drop()
        accept_event()
    elif event is InputEventMouseMotion and grabbed:
        move_to(event.position)
        accept_event()
    elif event is InputEventKey and event.pressed:
        var dir:Vector2={KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}.get(event.keycode,Vector2.ZERO)
        if dir!=Vector2.ZERO:
            move_to((pointer+dir*(3 if event.shift_pressed else 16)).clamp(Vector2.ZERO,Vector2(765,375)))
        elif event.keycode in [KEY_SPACE,KEY_ENTER]:
            if grabbed:drop()
            else:take(pointer)
        else:return
        accept_event()
    queue_ink()

func take(pos:Vector2)->void:
    match mode:
        "dust":grabbed=pos.distance_to(brush)<69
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
            offset=mask_at-pos
        "flap":grabbed=Rect2(FOLD-Vector2(135,101),Vector2(270,202)).has_point(pos)
        "pieces":
            for i in 3:
                if i not in progress.done and Rect2(pieces[i],Vector2(102,66)).has_point(pos):
                    selected=i
                    offset=pieces[i]-pos
                    grabbed=true
                    break

func move_to(pos:Vector2)->void:
    var start:=pointer
    pointer=pos
    if grabbed:
        match mode:
            "dust":
                brush=pos
                for i in 7:
                    if i not in progress.done and Geometry2D.get_closest_point_to_segment(dust_at(i),start,pos).distance_to(dust_at(i))<25:
                        progress.done.append(i)
                if progress.done.size()==7:complete()
            "mask":mask_at=pos+offset
            "flap":fold=clampf((pos.y-FOLD.y+89)/178,0,1)
            "pieces":pieces[selected]=pos+offset
    queue_ink()

func drop()->void:
    if not grabbed:return
    grabbed=false
    match mode:
        "dust":brush=BRUSH_HOME
        "mask":
            if mask_at.distance_to(ORIGIN)<=18:
                mask_at=ORIGIN
                complete()
            progress.mask=[mask_at.x,mask_at.y]
        "flap":
            if fold>=.93:
                fold=1.0
                complete()
            progress.fold=fold
        "pieces":
            if pieces[selected].distance_to(piece_target(selected))<25:
                pieces[selected]=piece_target(selected)
                progress.done.append(selected)
                if progress.done.size()==3:complete()
            else:pieces[selected]=[Vector2(647,54),Vector2(640,173),Vector2(656,289)][selected]
    if not finished:save_progress()
    queue_ink()

func save_progress()->void:checkpoint.emit(progress.duplicate(true))

func complete()->void:
    if finished:return
    finished=true
    grabbed=false
    cue.text=["NANXING","BUS STOP","CICI","DUTY DESK","THURSDAY"][["dust","letters","mask","flap","pieces"].find(mode)]
    cue.add_theme_font_size_override("font_size",30)
    queue_ink()
    # Leave the aligned holes and joined lettering visible before recording the clue.
    get_tree().create_timer(.75).timeout.connect(func():
        if is_inside_tree():restored.emit(),CONNECT_ONE_SHOT)
