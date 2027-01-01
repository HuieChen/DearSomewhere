extends Control

const UI=preload("res://scripts/ui/paper_ui.gd")
const P=preload("res://scripts/ui/town_stationery.gd")
const Words=preload("res://scripts/campaign/heirloom_words.gd")
const Reader=preload("res://scripts/campaign/kept_letter_viewer.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const Glass=preload("res://scripts/ui/inspection_loupe.gd")
const CLOSED=preload("res://assets/authoring/heirloom/suitcase.png")
const LOCK=preload("res://assets/authoring/heirloom/lock_top.png")
const CASE_RECT:=Rect2(540,145,520,517)
const LOCK_REGION:=Rect2(375,814,3089,531)
const LOCK_LEFT:=Vector2(17,295)
const LOCK_SCALE:=0.245
const WHEEL_LEFT:=[725,998,1273,1546,1819,2092,2367,2640,2914]
const INK=Color("493c32")
const AGES=["self_first","self_second","self_third","last_letter"]
var host
var state:Dictionary
var page:Control
var message:Label
var lens:Control
var look_time:=0.0
var at_lock:=false

class Strip extends Button:
    var box
    var index:int
    var reverse:Control
    var origin:PackedStringArray
    var plate_tween:Tween
    func _draw()->void:
        # A bent paper corner hints at turning the strip, without a new target.
        if disabled or (is_instance_valid(reverse) and reverse.visible):return
        var v:=Vector2(size.x-9,7)
        draw_colored_polygon(PackedVector2Array([v,v+Vector2(-12,0),v+Vector2(0,12)]),Color("c5ab80"))
        draw_line(v+Vector2(-12,0),v+Vector2(0,12),Color("8d7551"),1.4,true)
    func flip(to_back:bool)->void:
        if not is_instance_valid(reverse):return
        if plate_tween:plate_tween.kill()
        reverse.visible=to_back
        if to_back and not box.host.preferences.values.get("reduced_motion",false):
            reverse.pivot_offset=Vector2(size.x*.5,size.y*.5)
            reverse.scale.y=.12
            plate_tween=create_tween()
            plate_tween.tween_property(reverse,"scale:y",1.0,.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        else:reverse.scale.y=1.0
        queue_redraw()
    func _get_drag_data(grip:Vector2)->Variant:
        if disabled or box.state.open:return null
        var ghost:=Control.new()
        var preview:=Label.new()
        preview.text=text
        preview.size=size
        preview.position=-grip
        preview.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        preview.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        preview.add_theme_font_override("font",get_theme_font("font"))
        preview.add_theme_font_size_override("font_size",get_theme_font_size("font_size"))
        preview.add_theme_color_override("font_color",get_theme_color("font_color"))
        preview.add_theme_stylebox_override("normal",get_theme_stylebox("normal"))
        ghost.add_child(preview)
        set_drag_preview(ghost)
        self_modulate.a=.4
        return {"heirloom_strip":index,"box_id":box.get_instance_id()}
    func _notification(what:int)->void:
        if what==NOTIFICATION_DRAG_END:self_modulate.a=1.0
    func _can_drop_data(_p:Vector2,data:Variant)->bool:
        return not disabled and not box.state.open and data is Dictionary and data.get("box_id")==box.get_instance_id()
    func _drop_data(_p:Vector2,data:Variant)->void:
        box.move_strip(int(data.heirloom_strip),index)
    func _gui_input(e:InputEvent)->void:
        if not box.state.open and e is InputEventKey and e.pressed and e.shift_pressed and e.keycode in [KEY_UP,KEY_DOWN]:
            accept_event()
            box.move_strip(index,clampi(index+(-1 if e.keycode==KEY_UP else 1),0,box.state.order.size()-1))

class Disc extends Button:
    var spinning:=false
    var angle:=0.0
    func _process(dt:float)->void:
        if spinning:
            angle=fmod(angle+dt*2.6,TAU)
            queue_redraw()
    func _draw()->void:
        var r:=minf(size.x,size.y)*.46
        draw_set_transform(size*.5,angle,Vector2.ONE)
        draw_circle(Vector2.ZERO,r,Color("313b43"),true,-1,true)
        for m in [.48,.64,.79,.89]:
            draw_arc(Vector2.ZERO,r*m,.25,5.2,60,Color("52606a"),1.6,true)
        draw_circle(Vector2.ZERO,r*.32,Color("ba7563"),true,-1,true)
        draw_circle(Vector2.ZERO,r*.058,Color("f2d9a6"),true,-1,true)
        if has_focus() or is_hovered():draw_arc(Vector2.ZERO,r+3,0,TAU,70,Color("fae3b7"),2,true)

static func show_box(game)->void:
    if not game.campaign.active() or not Words.collected(game.campaign.journey):return
    var root:Control=game._overlay(true,.52)
    root.name="HeirloomBox"
    var view=load("res://scripts/campaign/heirloom_box.gd").new()
    UI.place(view,root,Rect2(0,0,1600,900))
    view.host=game
    view.render()

func tr2(zh:String,en:String)->String:return host._tr(zh,en)

func render(focus_index:=-1)->void:
    if is_instance_valid(page):
        remove_child(page)
        page.queue_free()
    lens=null
    look_time=0
    page=Control.new()
    UI.place(page,self,Rect2(0,0,1600,900))
    state=Words.read(host.campaign.journey)
    if not state.open and not at_lock:
        exterior()
        return
    var desk:=Control.new()
    UI.place(desk,page,Rect2(128,70,1344,760))
    var table:=P.tabletop(page,Color("c9b497") if at_lock else Color.WHITE)
    page.move_child(table,0)
    if at_lock:
        for n in 9:
            P.paint(desk,Rect2(788,109+n*60,428,55),Color("38201967"),9)
    else:
        var card:=P.paper(desk,Rect2(30,17,492,107),-.028)
        P.picture(card,P.emblem(1),Rect2(353,2,124,100))
        P.paper(desk,Rect2(155,643,1040,89),.007)
    var title:=UI.paper_heading(desk,tr2("外婆的遗物箱","Grandma’s keepsake box"),Rect2(62,41,715 if at_lock else 312,64),34 if at_lock else 27)
    if at_lock:scene_text(title)
    else:P.fit(title,27)
    title.mouse_filter=MOUSE_FILTER_IGNORE
    var close:=P.close_tab(desk,Rect2(1246,33,70,70),close_view)
    close.name="CloseHeirloom"
    if state.open and not at_lock:
        contents(desk)
        close.grab_focus()
        return
    if state.get("tag_read",false):
        # Keep the inspected tag tied to the rim, with the cord behind the paper.
        var cord:=Line2D.new()
        cord.points=PackedVector2Array([Vector2(118,299),Vector2(124,278),Vector2(141,263),Vector2(171,250),Vector2(185,222)])
        cord.width=3.5
        cord.default_color=Color("80633e")
        cord.antialiased=true
        cord.joint_mode=Line2D.LINE_JOINT_ROUND
        desk.add_child(cord)
        var tag_stock:=UI.paper_leaf(desk,Rect2(169,190,252,71),Color("f2dfb7"))
        tag_stock.name="LockLuggageTag"
        tag_stock.rotation=-.04
        var eyelet:=Control.new()
        eyelet.mouse_filter=Control.MOUSE_FILTER_IGNORE
        UI.place(eyelet,tag_stock,Rect2(9,26,12,12))
        eyelet.draw.connect(func():
            eyelet.draw_circle(Vector2(6,6),5,Color("98794b"),true,-1,true)
            eyelet.draw_circle(Vector2(6,6),2.5,Color("4c4233"),true,-1,true))
        var to:=UI.label(tag_stock,tr2("寄往","To"),Rect2(33,4,193,24),17,INK)
        var ink:=UI.label(tag_stock,"SOME…",Rect2(33,25,206,39),29,INK)
        for label in [to,ink]:label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var art:=TextureRect.new()
    art.name="KeepsakeLockFace"
    var crop:=AtlasTexture.new()
    crop.atlas=LOCK
    crop.region=LOCK_REGION
    crop.filter_clip=true
    art.texture=crop
    art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    art.mouse_filter=MOUSE_FILTER_IGNORE
    art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    UI.place(art,desk,Rect2(LOCK_LEFT,LOCK_REGION.size*LOCK_SCALE))
    for i in 9:
        var slot:=Rect2(WHEEL_LEFT[i],892,200,376)
        var wheel:=UI.label(desk,state.order[i].left(1) if i<state.order.size() else "",
                Rect2(LOCK_LEFT+(slot.position-LOCK_REGION.position)*LOCK_SCALE,slot.size*LOCK_SCALE),31,Color("fff0c8"))
        wheel.name="LetterWheel"+str(i+1)
        wheel.mouse_filter=MOUSE_FILTER_IGNORE
        wheel.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        wheel.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        wheel.accessibility_name=tr2("第 %d 个首字母","Initial %d")%(i+1)+" "+wheel.text
    var latch:=UI.paper_action(desk,tr2("拨开锁扣","Slide the latch"),Rect2(237,548,316,53),try_latch)
    latch.name="KeepsakeLatch"
    latch.visible=not state.open
    message=UI.label(desk,tr2("锁扣上还能看清「…HERE」。","I can still make out “…HERE” on the latch."),Rect2(68,626,664,104),22,INK)
    message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    scene_text(message)
    var heading:=UI.paper_heading(desk,tr2("磁条","Word strips")+"    %d / 9"%state.words.size(),Rect2(810,40,392,55),28)
    scene_text(heading)
    for i in 9:
        var row:=Strip.new()
        row.name="WordStrip"+str(i+1)
        row.box=self
        row.index=i
        var have:bool=i<state.order.size()
        row.text=state.order[i] if have else "·   ·   ·"
        row.visible=have
        row.mouse_default_cursor_shape=CURSOR_POINTING_HAND if state.open else CURSOR_DRAG
        row.disabled=not have
        UI.apply_button_style(row,true)
        UI.apply_stationery_action(row,false)
        for look in ["normal","hover","pressed","hover_pressed","disabled"]:
            row.add_theme_stylebox_override(look,UI.label_stock(Color("fff4dc") if look=="hover" else Color("efe0c4"),Vector2(10,2)))
        row.add_theme_font_size_override("font_size",26)
        UI.place(row,desk,Rect2(789,108+i*60,424,54))
        if have:
            row.reverse=UI.paper_leaf(row,Rect2(Vector2.ZERO,row.size),Color("fff0ce"))
            row.reverse.name="WordBack"
            var stamp:=P.text(row.reverse,"",Rect2(16,1,393,22),16,Color("825744"))
            var imprint:=P.text(row.reverse,"",Rect2(16,22,393,31),20,INK)
            stamp.name="SlipDate"
            imprint.name="SlipOrigin"
            row.reverse.hide()
            _set_strip(row,row.text)
            row.pressed.connect(turn_slip.bind(row))
        if i==focus_index:row.grab_focus()
    var guide:=UI.label(desk,(tr2("点纸角翻面","Click a strip to turn it over") if state.open else tr2("点一下翻面，拖动换位（Shift + ↑ / ↓）","Click to flip · Drag to move (Shift + ↑ / ↓)")),Rect2(780,113+state.order.size()*60,476,83),21,INK)
    guide.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    scene_text(guide)
    if focus_index<0:
        if state.open:close.grab_focus()
        else:latch.grab_focus()

func _set_strip(row:Strip,word:String)->void:
    row.text=word
    row.origin=Words.back_of(state,word,host.preferences.values.language=="en")
    var stamp:=row.reverse.get_node("SlipDate") as Label
    var imprint:=row.reverse.get_node("SlipOrigin") as Label
    stamp.text=row.origin[0]+"  ·  "+word if not row.origin[0].is_empty() else word
    imprint.text=row.origin[1]
    for label in [stamp,imprint]:
        label.mouse_filter=Control.MOUSE_FILTER_IGNORE
        label.autowrap_mode=TextServer.AUTOWRAP_OFF
        label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        var start:=16 if label==stamp else 20
        for pt in range(start,13,-1):
            label.add_theme_font_size_override("font_size",pt)
            if label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x<392:break
    row.accessibility_name=word+" · "+tr2("翻看","Turn over")

func turn_slip(row:Strip)->void:
    var info:=row.origin
    var turning:bool=not row.reverse.visible
    for other in page.find_children("WordStrip*","Button",true,false):
        if other!=row and other is Strip and is_instance_valid(other.reverse) and other.reverse.visible:
            other.flip(false)
            other.accessibility_name=other.text+" · "+tr2("翻看","Turn over")
    row.flip(turning)
    if turning and message:
        message.text="  ·  ".join(info) if not info[0].is_empty() else info[1]
        P.fit(message,25)
    elif message:
        message.text=tr2("锁扣上还留着「…HERE」。","The latch still reads ‘…HERE’.")
        P.fit(message,25)
    row.accessibility_name=(row.text+" · "+(" ".join(info)).strip_edges()) if turning else row.text+" · "+tr2("翻看","Turn over")
    host.sound.play("flip",-8.0)


func exterior()->void:
    var art:=TextureRect.new()
    art.name="KeepsakeCase"
    art.texture=CLOSED
    art.mouse_filter=MOUSE_FILTER_IGNORE
    art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    UI.place(art,page,CASE_RECT)
    lock_target(art,"LookAtKeepsakeLock")
    var tag:=UI.paper_action(page,tr2("翻看行李签","Turn luggage tag"),Rect2(962,375,245,55),func():
        if not state.get("tag_read",false):
            var updated:=Words.read(host.campaign.journey)
            updated.tag_read=true
            if not Words.write(host.campaign.journey,updated):
                host._show_save_problem(host.campaign.localized_error(host.campaign.journey.last_error))
                return
            state=updated
            host._clear_save_problem()
        message.text=tr2("行李签上写着「寄往 SOME…」。后半截磨掉了。","The tag reads “To SOME…”. The rest has rubbed away.")
        host.sound.play("flip"))
    tag.name="ReadCaseTag"
    var close:=UI.paper_close(page,Rect2(1415,80,52,52),close_view)
    close.name="CloseHeirloom"
    close.add_theme_color_override("font_color",Color("fff2d6"))
    var slips:=UI.label(page,tr2("磁条","Word strips")+"  %d / %d"%[state.words.size(),Words.WORDS.size()],Rect2(590,100,420,46),24,INK)
    slips.name="KeepsakeStripCount"
    slips.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    scene_text(slips)
    message=UI.label(page,tr2("箱顶有一把锁，提手旁系着旧行李签。","There’s a lock on top and a worn luggage tag by the handle."),Rect2(336,697,928,104),25,Color("fff2d6"))
    message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    scene_text(message)
    if int(host.campaign.journey.state.day)>=2 and "Observe" not in state.words:
        var inspect:=UI.paper_action(page,tr2("拿起放大镜","Use lens"),Rect2(1100,482,240,50),inspect_case)
        inspect.name="InspectCaseMark"

func lock_target(art:TextureRect,id:String)->void:
    var lock:=Button.new()
    lock.name=id
    lock.flat=true
    lock.tooltip_text=tr2("翻看锁上的词条","Revisit the word strips") if state.open else tr2("查看箱顶的密码锁","Examine the combination lock")
    lock.accessibility_name=lock.tooltip_text
    lock.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    for style in ["normal","hover","pressed","hover_pressed"]:
        lock.add_theme_stylebox_override(style,StyleBoxEmpty.new())
    lock.add_theme_stylebox_override("focus",UI.ink_focus())
    UI.place(lock,art,Rect2(Vector2(116,48)*art.size/CLOSED.get_size(),Vector2(132,50)*art.size/CLOSED.get_size()))
    lock.pressed.connect(func():
        at_lock=true
        host.sound.play("paper",-7.0)
        render())

func scene_text(label:Label)->void:
    label.add_theme_color_override("font_color",Color("fff2d6"))
    label.add_theme_color_override("font_shadow_color",Color("30281fe0"))
    label.add_theme_constant_override("shadow_offset_y",2)
    label.add_theme_constant_override("shadow_outline_size",3)

func close_view()->void:
    if at_lock:
        at_lock=false
        render()
        page.find_child("RevisitKeepsakeLock" if state.open else "LookAtKeepsakeLock",true,false).grab_focus()
    else:
        host._dismiss_modal(true)

func move_strip(a:int,b:int)->void:
    if a==b:return
    if not Words.move(host.campaign.journey,a,b):
        message.text=tr2("磁条没放好，再试一次。","Couldn’t save the order. Try again.")
        return
    host.sound.play("paper")
    # Keep the lock and all nine live drop
    # targets, text metrics and keyboard order, refreshing both faces in place.
    state=Words.read(host.campaign.journey)
    for i in state.order.size():
        var row:=page.find_child("WordStrip"+str(i+1),true,false) as Strip
        if row.reverse.visible:
            row.flip(false)
            row.accessibility_name=row.text+" · "+tr2("翻看","Turn over")
        if row.text!=state.order[i]:
            _set_strip(row,state.order[i])
            var wheel:=page.find_child("LetterWheel"+str(i+1),true,false) as Label
            wheel.text=row.text.left(1)
            wheel.accessibility_name=tr2("第 %d 个首字母","Initial %d")%(i+1)+" "+wheel.text
        if i==b:row.grab_focus()
    message.add_theme_font_size_override("font_size",22)
    message.text=tr2("锁扣上还能看清「…HERE」。","I can still make out “…HERE” on the latch.")

func try_latch()->void:
    if state.words.size()==9 and int(host.campaign.journey.state.day)<5:
        message.text=tr2("还没到第五天。","It isn’t the fifth day yet.")
        return
    message.add_theme_font_size_override("font_size",23)
    if state.words.size()!=9 or Words.initials(state)!=Words.PASSWORD:
        if state.words.size()<Words.WORDS.size():
            var next:=Words.trail(host.campaign.journey,host.preferences.values.language=="en")
            message.text=tr2("还缺 %d 张。","%d still missing.")%(Words.WORDS.size()-state.words.size())
            if not next.is_empty():message.text+="\n"+next
        else:
            message.text=tr2("锁舌顶住了。","The latch catches.")
        var latch:Control=page.find_child("KeepsakeLatch",true,false)
        if host.preferences.values.get("reduced_motion",false):return
        var x:=latch.position.x
        var tween:=latch.create_tween()
        tween.tween_property(latch,"position:x",x+5,.06)
        tween.tween_property(latch,"position:x",x,.10)
        return
    if not Words.unlock(host.campaign.journey):
        message.text=tr2("没能保存开锁进度。","Couldn’t save the open lock.")
        return
    at_lock=false
    host.campaign._refresh_task_caption()
    host.sound.play("snap")
    render()
    var case_art:=page.find_child("OpenCase",true,false) as Control
    if host.preferences.values.get("reduced_motion",false):return
    for i in 4:
        var letter:=page.find_child("BoxLetter"+str(i+1),true,false) as Button
        P.arrive(letter,Vector2(-91,25),.18+.04*i)
    case_art.modulate.a=.45
    case_art.create_tween().tween_property(case_art,"modulate:a",1,.24)

func inspect_case()->void:
    if is_instance_valid(lens):return
    lens=Glass.new()
    UI.place(lens,page,Rect2(570,250,190,190))
    lens.mouse_filter=MOUSE_FILTER_IGNORE
    message.text=tr2("左下角那片柠檬上，好像有字。","Is that writing on the lemon slice at the bottom left?")
    set_process(true)

func _input(e:InputEvent)->void:
    if at_lock and e.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        close_view()
        return
    if not is_instance_valid(lens):return
    if e is InputEventMouseMotion:
        lens.position=page.get_global_transform_with_canvas().affine_inverse()*e.position-lens.size*Glass.CENTER
    elif e is InputEventKey and e.pressed and e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
        var dir:Vector2={KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}[e.keycode]
        lens.position+=dir*12
        get_viewport().set_input_as_handled()

func _process(dt:float)->void:
    if not is_instance_valid(lens):return
    var center:=lens.position+lens.size*Glass.CENTER
    var target:=CASE_RECT.position+Vector2(111,318)*CASE_RECT.size/CLOSED.get_size()
    look_time=look_time+dt if center.distance_to(target)<37 else 0.0
    lens.set_reading_progress(look_time/.52 if look_time>0 else -1.0)
    if look_time>=.52:
        Words.earn(host.campaign,"Observe","case_mark")
        render()

func contents(desk:Control)->void:
    P.paint(desk,Rect2(100,579,396,33),Color("34251652"),17,8)
    var art:=TextureRect.new()
    art.texture=CLOSED
    art.name="OpenCase"
    art.mouse_filter=MOUSE_FILTER_IGNORE
    art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    UI.place(art,desk,Rect2(64,173,450,448))
    lock_target(art,"RevisitKeepsakeLock")
    for i in 4:
        var card:=Button.new()
        card.flat=true
        card.mouse_default_cursor_shape=CURSOR_POINTING_HAND
        for style in ["normal","hover","pressed","hover_pressed"]:card.add_theme_stylebox_override(style,StyleBoxEmpty.new())
        card.name="BoxLetter"+str(i+1)
        var caption:String=[tr2("青年","Youth"),tr2("中年","Middle age"),tr2("老年","Later years"),tr2("给 Anne","For Anne")][i]
        card.accessibility_name=caption
        UI.place(card,desk,Rect2(535+(i%2)*242,157+floori(i/2.0)*224,218,140))
        card.pivot_offset=card.size*.5
        card.rotation=[-.031,.045,.029,-.043][i]
        P.paint(card,Rect2(10,11,198,130),Color("321f1454"),6,7)
        var face:=Mail.place(card,"ordinary_closed",Rect2(Vector2.ZERO,card.size))
        face.modulate=[Color("fff0ca"),Color("d6dfc8"),Color("e3c5b9"),Color.WHITE][i]
        var flap:=P.paper(card,Rect2(13,145,189,47),-.019,Color("fff3d7"))
        var label:=P.text(flap,caption,Rect2(5,2,179,42),23,INK,true)
        label.name="AgeLabel"
        label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        label.mouse_filter=MOUSE_FILTER_IGNORE
        card.mouse_entered.connect(func():label.add_theme_color_override("font_color",P.VERMILION))
        card.mouse_exited.connect(func():label.add_theme_color_override("font_color",INK))
        card.pressed.connect(read_letter.bind(i))
    if not state.disc:
        var sleeve:=P.paper(desk,Rect2(1053,212,249,270),.09,Color("cadec9"))
        P.picture(sleeve,P.emblem(2),Rect2(74,4,118,100))
        P.paint(sleeve,Rect2(11,105,227,3),P.TEAL,0)
    var disc:=Disc.new()
    disc.name="BoxRecord"
    disc.flat=true
    disc.accessibility_name=tr2("取出唱片","Lift the record")
    UI.place(disc,desk,Rect2(1034,277,222,222))
    disc.visible=not state.disc
    disc.pressed.connect(func():
        var updated:=Words.read(host.campaign.journey)
        updated.disc=true
        if Words.write(host.campaign.journey,updated):
            host.sound.play("paper")
            render()
        else:host._show_save_problem(host.campaign.localized_error(host.campaign.journey.last_error)))
    var invitation:=tr2("去找 Xanni 听听吧。","Let’s go listen with Xanni.")
    if state.disc:invitation=tr2("唱片收好了。去找 Xanni 听听吧。","The record’s in my bag. Let’s go listen with Xanni.")
    var hint:=P.text(desk,invitation,Rect2(171,650,1007,70),27,INK,true)
    disc.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    hint.name="HeirloomRecordHint"

func read_letter(i:int)->void:
    var game=host
    var root:Control=game._overlay(true,.46)
    root.name="BoxLetterReader"
    root.set_meta("on_dismiss",show_box.bind(game))
    var reader:=Reader.new()
    if i<3:
        reader.manuscripts=[AGES[i]]
        reader.on_finished=func(_read:Array):game._dismiss_modal(true)
    UI.place(reader,root,Rect2(0,0,1600,900))
    reader.configure(game,"future_self" if i<3 else "last_letter")
