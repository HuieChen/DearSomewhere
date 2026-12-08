extends Control

const UI=preload("res://scripts/ui/paper_ui.gd")
const Words=preload("res://scripts/campaign/heirloom_words.gd")
const Reader=preload("res://scripts/campaign/kept_letter_viewer.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const Glass=preload("res://scripts/ui/inspection_loupe.gd")
const CLOSED=preload("res://assets/authoring/heirloom/closed.png")
const OPEN=preload("res://assets/authoring/heirloom/open.png")
const INK=Color("493c32")
const AGES=["self_first","self_second","self_third","last_letter"]
var host
var state:Dictionary
var page:Control
var selected:=-1
var message:Label
var lens:Control
var look_time:=0.0

class Strip extends Button:
    var box
    var index:int
    func _get_drag_data(_p:Vector2)->Variant:
        if disabled:return null
        var preview:=Label.new()
        preview.text=text
        preview.add_theme_font_size_override("font_size",30)
        set_drag_preview(preview)
        return {"heirloom_strip":index,"box_id":box.get_instance_id()}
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
    if not game.campaign.active():return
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
    var desk:=UI.paper_leaf(page,Rect2(128,70,1344,760))
    var title:=UI.label(desk,tr2("外婆的遗物盒","Grandma’s keepsake box"),Rect2(68,41,790,64),43,INK)
    title.mouse_filter=MOUSE_FILTER_IGNORE
    var close:=UI.paper_close(desk,Rect2(1246,33,52,52),host._dismiss_modal.bind(true))
    close.name="CloseHeirloom"
    if state.open:
        contents(desk)
        close.grab_focus()
        return
    var art:=TextureRect.new()
    art.name="KeepsakeCase"
    art.texture=CLOSED
    art.mouse_filter=MOUSE_FILTER_IGNORE
    art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    UI.place(art,desk,Rect2(64,254,665,269))
    for i in 9:
        var wheel:=UI.paper_action(desk,state.order[i].left(1) if i<state.order.size() else "·",Rect2(111+i*63,430,55,62),select_strip.bind(i))
        wheel.name="LetterWheel"+str(i+1)
        wheel.disabled=i>=state.order.size()
        wheel.add_theme_font_size_override("font_size",31)
        wheel.accessibility_name=tr2("字轮 ","Letter wheel ")+str(i+1)+" "+wheel.text
    var latch:=UI.paper_action(desk,tr2("拨开锁扣","Slide the latch"),Rect2(237,548,316,53),try_latch)
    latch.name="KeepsakeLatch"
    message=UI.label(desk,tr2("把词条的首字母连起来。外婆说，她要寄往「某处」。","Read the initials together. Grandma addressed it to “somewhere.”"),Rect2(68,630,633,84),22,INK)
    message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    if int(host.campaign.journey.state.day)>=2 and "Observe" not in state.words:
        var inspect:=UI.paper_action(desk,tr2("拿起放大镜","Pick up the lens"),Rect2(82,154,260,49),inspect_case)
        inspect.name="InspectCaseMark"
    UI.label(desk,tr2("收集的词条","Collected words")+"    %d / 9"%state.words.size(),Rect2(810,40,392,55),29,INK)
    for i in 9:
        var row:=Strip.new()
        row.name="WordStrip"+str(i+1)
        row.box=self
        row.index=i
        var have:bool=i<state.order.size()
        row.text=state.order[i] if have else "·   ·   ·"
        row.disabled=not have
        UI.apply_button_style(row,true)
        UI.apply_stationery_action(row,true)
        row.add_theme_font_size_override("font_size",26)
        UI.place(row,desk,Rect2(789,108+i*60,424,49))
        if have:row.pressed.connect(select_strip.bind(i))
        if i==selected:row.modulate=Color("d9b97a")
        if i==focus_index:row.grab_focus()
    var next:=""
    for word:String in Words.WORDS:
        if word not in state.words:
            var index:=Words.WORDS.find(word)
            next=tr2("第%d天 · ","Day %d · ")%Words.DAYS[index]+Words.HINTS[index][int(host.preferences.values.language=="en")]
            break
    var guide:=UI.label(desk,next if not next.is_empty() else tr2("拖动词条换位，或依次点两行。","Drag a slip, or select two rows to reorder."),Rect2(780,658,476,83),21,INK)
    guide.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    if focus_index<0:latch.grab_focus()

func select_strip(i:int)->void:
    if i>=state.order.size():return
    if selected<0:
        selected=i
        render(i)
        message.text=tr2("把这张放在哪一行？","Where should this slip go?")
    elif selected==i:
        selected=-1
        render(i)
    else:move_strip(selected,i)

func move_strip(a:int,b:int)->void:
    if not Words.move(host.campaign.journey,a,b):
        message.text=tr2("词条未能收好，请再试一次。","Couldn’t save the slips. Try again.")
        return
    selected=-1
    host.sound.play("paper")
    render(b)

func try_latch()->void:
    if state.words.size()!=9 or Words.initials(state)!=Words.PASSWORD:
        message.text=tr2("还有词条散落在镇上。","There are still word slips out in town.") if state.words.size()<9 else tr2("锁舌顶住了。再读一遍这九个首字母。","The latch catches. Read the nine initials again.")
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
    message.text=tr2("沿着盒盖找那片叶子的叶脉。方向键也可以移动镜片。","Find the veins on the lid’s leaf. Arrow keys also move the lens.")
    set_process(true)

func _input(e:InputEvent)->void:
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
    # Coordinates of the leaf on the generated lid in the desk's local frame.
    var target:=Vector2(128+64+665*.5,70+254+269*.21)
    look_time=look_time+dt if center.distance_to(target)<37 else 0.0
    lens.set_reading_progress(look_time/.52 if look_time>0 else -1.0)
    if look_time>=.52:
        Words.earn(host.campaign,"Observe")
        render()

func contents(desk:Control)->void:
    var art:=TextureRect.new()
    art.texture=OPEN
    art.name="OpenCase"
    art.mouse_filter=MOUSE_FILTER_IGNORE
    art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    UI.place(art,desk,Rect2(158,105,1028,622))
    for i in 4:
        var card:=Button.new()
        card.flat=true
        card.name="BoxLetter"+str(i+1)
        var caption:String=[tr2("青年","Youth"),tr2("中年","Middle age"),tr2("老年","Later years"),tr2("给 Anne","For Anne")][i]
        card.accessibility_name=caption
        UI.place(card,desk,Rect2(239+i*148,397+(i%2)*19,145,99))
        var face:=Mail.place(card,"ordinary_closed",Rect2(0,0,145,99))
        face.modulate=[Color("fff0ca"),Color("d6dfc8"),Color("e3c5b9"),Color.WHITE][i]
        UI.label(card,caption,Rect2(9,31,131,39),20,INK).mouse_filter=MOUSE_FILTER_IGNORE
        card.pressed.connect(read_letter.bind(i))
    var disc:=Disc.new()
    disc.name="BoxRecord"
    disc.flat=true
    disc.accessibility_name=tr2("取出唱片","Lift the record")
    UI.place(disc,desk,Rect2(870,360,203,194))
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
