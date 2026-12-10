extends Control

const UI=preload("res://scripts/ui/paper_ui.gd")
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
    func _get_drag_data(grip:Vector2)->Variant:
        if disabled:return null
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
        return not disabled and data is Dictionary and data.get("box_id")==box.get_instance_id()
    func _drop_data(_p:Vector2,data:Variant)->void:
        box.move_strip(int(data.heirloom_strip),index)
    func _gui_input(e:InputEvent)->void:
        if e is InputEventKey and e.pressed and e.shift_pressed and e.keycode in [KEY_UP,KEY_DOWN]:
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
    if state.open:UI.painted_stock(desk)
    var title:=UI.label(desk,tr2("外婆的遗物箱","Grandma’s keepsake box"),Rect2(68,41,790,64),43,INK)
    if not state.open:scene_text(title)
    title.mouse_filter=MOUSE_FILTER_IGNORE
    var close:=UI.paper_close(desk,Rect2(1246,33,52,52),close_view)
    close.name="CloseHeirloom"
    if not state.open:close.add_theme_color_override("font_color",Color("fff2d6"))
    if state.open:
        contents(desk)
        close.grab_focus()
        return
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
    message=UI.label(desk,tr2("锁扣上的刻字只剩「…HERE」。拖动右侧磁条，看看左边的字窗跟着怎样变。","Only “…HERE” is legible on the latch. Move a strip on the right and watch the initials on the left."),Rect2(68,626,664,104),22,INK)
    message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    scene_text(message)
    var heading:=UI.label(desk,tr2("收集的磁条","Magnetic strips")+"    %d / 9"%state.words.size(),Rect2(810,40,392,55),29,INK)
    scene_text(heading)
    for i in 9:
        var row:=Strip.new()
        row.name="WordStrip"+str(i+1)
        row.box=self
        row.index=i
        var have:bool=i<state.order.size()
        row.text=state.order[i] if have else "·   ·   ·"
        row.visible=have
        row.mouse_default_cursor_shape=CURSOR_DRAG
        row.disabled=not have
        UI.apply_button_style(row,true)
        UI.apply_stationery_action(row,false)
        for look in ["normal","hover","pressed","hover_pressed","disabled"]:
            row.add_theme_stylebox_override(look,UI.label_stock(Color("fff4dc") if look=="hover" else Color("efe0c4"),Vector2(10,2)))
        row.add_theme_font_size_override("font_size",26)
        UI.place(row,desk,Rect2(789,108+i*60,424,49))
        if i==focus_index:row.grab_focus()
    var next:String=Words.trail(host.campaign.journey,host.preferences.values.language=="en") if state.words.size()<9 else ""
    var guide:=UI.label(desk,next if not next.is_empty() else tr2("拖动磁条换序。","Drag the strips into order."),Rect2(780,113+state.order.size()*60,476,83),21,INK)
    guide.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    scene_text(guide)
    if focus_index<0:latch.grab_focus()

func exterior()->void:
    var art:=TextureRect.new()
    art.name="KeepsakeCase"
    art.texture=CLOSED
    art.mouse_filter=MOUSE_FILTER_IGNORE
    art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    UI.place(art,page,CASE_RECT)
    var lock:=Button.new()
    lock.name="LookAtKeepsakeLock"
    lock.flat=true
    lock.tooltip_text=tr2("查看箱顶的密码锁","Examine the combination lock")
    lock.accessibility_name=lock.tooltip_text
    lock.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    for style in ["normal","hover","pressed","hover_pressed"]:
        lock.add_theme_stylebox_override(style,StyleBoxEmpty.new())
    UI.place(lock,art,Rect2(Vector2(116,48)*CASE_RECT.size/CLOSED.get_size(),Vector2(132,50)*CASE_RECT.size/CLOSED.get_size()))
    lock.pressed.connect(func():
        at_lock=true
        host.sound.play("paper",-7.0)
        render())
    var tag:=UI.paper_action(page,tr2("翻看行李签","Turn luggage tag"),Rect2(962,375,245,55),func():
        message.text=tr2("行李签上写着「寄往 SOME…」。后半截磨掉了。锁扣上还有字。","The tag reads “To SOME…”. The rest has rubbed away. There’s lettering on the latch, too.")
        host.sound.play("flip"))
    tag.name="ReadCaseTag"
    var close:=UI.paper_close(page,Rect2(1415,80,52,52),close_view)
    close.name="CloseHeirloom"
    close.add_theme_color_override("font_color",Color("fff2d6"))
    var slips:=UI.label(page,tr2("收集的磁条","Magnetic strips")+"  %d / %d"%[state.words.size(),Words.WORDS.size()],Rect2(590,100,420,46),24,INK)
    slips.name="KeepsakeStripCount"
    slips.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    scene_text(slips)
    message=UI.label(page,tr2("箱顶有一把锁，提手旁系着旧行李签。","There’s a lock on top and a worn luggage tag by the handle."),Rect2(336,697,928,104),25,Color("fff2d6"))
    message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    scene_text(message)
    if int(host.campaign.journey.state.day)>=2 and "Observe" not in state.words:
        var inspect:=UI.paper_action(page,tr2("拿起放大镜","Pick up the lens"),Rect2(1100,482,240,50),inspect_case)
        inspect.name="InspectCaseMark"

func scene_text(label:Label)->void:
    label.add_theme_color_override("font_color",Color("fff2d6"))
    label.add_theme_color_override("font_shadow_color",Color("30281fe0"))
    label.add_theme_constant_override("shadow_offset_y",2)
    label.add_theme_constant_override("shadow_outline_size",3)

func close_view()->void:
    if at_lock and not state.open:
        at_lock=false
        render()
        page.find_child("LookAtKeepsakeLock",true,false).grab_focus()
    else:
        host._dismiss_modal(true)

func move_strip(a:int,b:int)->void:
    if a==b:return
    if not Words.move(host.campaign.journey,a,b):
        message.text=tr2("词条未能收好，请再试一次。","Couldn’t save the slips. Try again.")
        return
    host.sound.play("paper")
    render(b)

func try_latch()->void:
    if state.words.size()!=9 or Words.initials(state)!=Words.PASSWORD:
        message.text=tr2("还有空着的字窗。看看右边的线索。","Some windows are empty. Check the lead beside the strips.") if state.words.size()<9 else tr2("锁舌顶住了。把箱签上的开头、锁扣上的结尾和九个字窗对一对。","The latch catches. Compare the start on the tag and the ending on the latch with the nine windows.")
        var latch:Control=page.find_child("KeepsakeLatch",true,false)
        var x:=latch.position.x
        var tween:=latch.create_tween()
        tween.tween_property(latch,"position:x",x+5,.06)
        tween.tween_property(latch,"position:x",x,.10)
        return
    if not Words.unlock(host.campaign.journey):
        message.text=tr2("没能保存开锁进度。","Couldn’t save the open lock.")
        return
    host.sound.play("snap")
    render()
    var case_art:=page.find_child("OpenCase",true,false) as Control
    case_art.modulate.a=.45
    case_art.create_tween().tween_property(case_art,"modulate:a",1,.24)

func inspect_case()->void:
    if is_instance_valid(lens):return
    lens=Glass.new()
    UI.place(lens,page,Rect2(570,250,190,190))
    lens.mouse_filter=MOUSE_FILTER_IGNORE
    message.text=tr2("用镜片看看箱子左下的柠檬切片。","Look closely at the lemon slice near the bottom left.")
    set_process(true)

func _input(e:InputEvent)->void:
    if at_lock and not state.open and e.is_action_pressed("ui_cancel"):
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
        Words.earn(host.campaign,"Observe")
        render()

func contents(desk:Control)->void:
    var art:=TextureRect.new()
    art.texture=CLOSED
    art.name="OpenCase"
    art.mouse_filter=MOUSE_FILTER_IGNORE
    art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    UI.place(art,desk,Rect2(64,173,450,448))
    for i in 4:
        var card:=Button.new()
        card.flat=true
        card.name="BoxLetter"+str(i+1)
        var caption:String=[tr2("青年","Youth"),tr2("中年","Middle age"),tr2("老年","Later years"),tr2("给 Anne","For Anne")][i]
        card.accessibility_name=caption
        UI.place(card,desk,Rect2(544+(i%2)*236,217+floori(i/2.0)*189,218,140))
        var face:=Mail.place(card,"ordinary_closed",Rect2(Vector2.ZERO,card.size))
        face.modulate=[Color("fff0ca"),Color("d6dfc8"),Color("e3c5b9"),Color.WHITE][i]
        var label:=UI.label(card,caption,Rect2(14,80,190,39),22,INK)
        label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        label.mouse_filter=MOUSE_FILTER_IGNORE
        card.pressed.connect(read_letter.bind(i))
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
    UI.label(desk,tr2("唱片已装好，可以带去唱片店。","Record packed for the record shop.") if state.disc else tr2("四封信，一张唱片。","Four letters and a record."),Rect2(248,633,845,49),25,INK)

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
