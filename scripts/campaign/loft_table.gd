extends Control
## One box in Anne's loft. A saved placement is never evidence or an unlock.
const P=preload("res://scripts/ui/town_stationery.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Spread=preload("res://scripts/campaign/photo_spread.gd")
const Photos=preload("res://scripts/campaign/grandma_photos.gd")
const Print=preload("res://scripts/ui/kept_photo_view.gd")
const Hand=preload("res://scripts/campaign/first_letter_sheet.gd")
const Copy=preload("res://data/campaign/inspection_pages.json")
const BoxArt=preload("res://assets/authoring/heirloom/open.png")
var host
var journey
var en:=false
var entries:Array
var undo_stack:Array=[]
var prints:Dictionary={}
var chosen:=""
var dragging:=""
var hand:=Vector2.ZERO
var press_at:=Vector2.ZERO
var lifted:=false
var layer:Control
var viewer:Control
var note:Label
var prompt:Label
var turn:Button
var pack:Button
var pin:Button
var compare:Button
var undo_button:Button
var last_boxed:=""
var label:Label
var lid:TextureRect
var selected_note:Control
var collect_button:Button
const PRINT_SIZE=Vector2(438,339)
const BOX=Rect2(36,130,417,431)
const FIELD=Rect2(479,54,1072,623)
var quiet:=false
var tap_id:=""
var tap_index:=-1

static func open(game)->void:
    var root:Control=game._overlay(true,.42,true)
    root.set_script(load("res://scripts/campaign/loft_table.gd"))
    root.configure(game)

func configure(game)->void:
    name="LoftSorting"
    # The script is attached after the overlay enters the tree.
    set_process_input(true)
    host=game
    journey=game.campaign.journey
    en=game.preferences.values.language=="en"
    entries=Spread.layout(journey.state)
    chosen=entries.back().id
    quiet=game.preferences.values.get("reduced_motion",false)
    # Lay out a few prints only on the first unrecorded visit. No change to
    # the room, the evidence or the saved arrangement until the player acts.
    if not journey.state.has("loft_spread"):first_look()
    P.picture(self,preload("res://modules/letter_office/writing_table.webp"),Rect2(-2,-2,1604,976))
    lid=P.picture(self,BoxArt,BOX)
    lid.name="PhotoCase"
    var tag:=UI.paper_leaf(self,Rect2(99,159,289,72))
    tag.rotation=-.018
    label=P.text(tag,"",Rect2(5,4,279,62),32,P.INK,true,hand_font())
    label.name="PhotoCount"
    prompt=P.text(self,"",Rect2(482,4,980,51),23,P.IVORY,true)
    layer=Control.new()
    P.quiet(layer,self,Rect2(0,0,1600,687))
    var catalog:=UI.paper_leaf(self,Rect2(42,602,411,217))
    catalog.rotation=-.022
    pack=P.ink_button(catalog,"BoxToggle","",Rect2(12,16,201,57),take_or_pack)
    collect_button=P.ink_button(catalog,"CollectPrints",tr2("全部收好","Pack all"),Rect2(215,16,184,57),collect)
    P.ink_button(catalog,"PreviousPrint",tr2("下一张","Next photo"),Rect2(12,78,201,57),cycle)
    undo_button=P.ink_button(catalog,"Unplace",tr2("撤销","Undo"),Rect2(215,78,184,57),undo)
    P.paint(catalog,Rect2(25,140,359,2),Color("94764a72"),0)
    pin=P.ink_button(catalog,"PinPrint","",Rect2(21,150,368,55),clip)
    Print.paper_clip(catalog,true,.57)
    selected_note=UI.paper_leaf(self,Rect2(489,692,1060,156))
    selected_note.rotation=.004
    note=P.text(selected_note,"",Rect2(30,6,1000,79),33,P.INK,true,hand_font())
    note.name="AnneAtTable"
    P.paint(selected_note,Rect2(37,88,987,2),Color("9576456e"),0)
    turn=P.ink_button(selected_note,"TurnPrint","",Rect2(54,93,180,56),flip)
    P.ink_button(selected_note,"RotatePrint",tr2("转一转","Rotate"),Rect2(254,93,170,56),rotate_print)
    P.ink_button(selected_note,"InspectPrint",tr2("凑近看","Look closer"),Rect2(442,93,230,56),inspect)
    compare=P.ink_button(selected_note,"InterviewPages",tr2("重读两份稿子","Read both copies"),Rect2(700,95,330,51),read_copies,true)
    P.close_tab(self,Rect2(1507,8,70,64),request_close).name="LeaveTable"
    build()
    host.sound.play("flip",-6)

func first_look()->void:
    var count:=entries.size() if entries.size()<=2 else mini(4,entries.size()-1)
    var points:=[Vector2(753,223),Vector2(1197,217),Vector2(863,520),Vector2(1316,501)]
    if count==1:points=[Vector2(980,347)]
    if count==2:points=[Vector2(754,251),Vector2(1220,447)]
    for i in count:
        var row:Dictionary=entries[i]
        row.box=false
        row.x=points[i].x
        row.y=points[i].y
        row.r=[-1,1,1,-1][i]
    chosen=entries.back().id

func tr2(zh:String,english:String)->String:
    return english if en else zh

func hand_font()->Font:
    return Hand.EN_HAND if en else Hand.ZH_HAND

func current()->Dictionary:
    for row in entries:
        if row.id==chosen:return row
    return entries.back()

func print_art(parent:Control,row:Dictionary,rect:Rect2,large:bool)->TextureRect:
    var art:=Print.place(parent,row.id,rect)
    art.mouse_filter=MOUSE_FILTER_IGNORE
    art.pivot_offset=art.size*.5
    Print.turn_print(art,row.id,row.back)
    if row.back:
        var edge:=art.size*.104
        var extent:=art.size-edge*2
        if row.id=="xanni_photo":extent.x-=maxf(0.0,art.size.y*.20+6.0-edge.x)
        P.text(art,Photos.text(row.id,"note",en),Rect2(edge,extent),34 if large else 22,P.INK,true,hand_font())
    if row.id==Photos.beside_letter(journey.state):
        Print.paper_clip(art,row.back,1.0 if large else .56)
    return art

func build()->void:
    for item in layer.get_children():
        layer.remove_child(item)
        item.queue_free()
    prints.clear()
    for row in entries:
        var node:=Control.new()
        node.name="Loose_"+str(row.id)
        var art:=print_art(node,row,Rect2(Vector2.ZERO,PRINT_SIZE),false)
        var shadow:=P.paint(node,Rect2(Vector2(1,4),art.size),Color("31190f93"),3,6)
        var outline:=P.paint(node,Rect2(Vector2.ZERO,art.size).grow(4),Color("edc07f"),3)
        outline.name="SelectedPrint"
        node.move_child(outline,0)
        shadow.name="Shade"
        node.move_child(shadow,0)
        art.position=Vector2.ZERO
        P.quiet(node,layer,Rect2(Vector2.ZERO,art.size))
        node.pivot_offset=node.size*.5
        prints[row.id]=node
    settle(false)

func within(node:Control,where:Vector2)->Vector2:
    var half:=(node.size*absf(cos(node.rotation))+Vector2(node.size.y,node.size.x)*absf(sin(node.rotation)))*.5
    return where.clamp(FIELD.position+half,FIELD.end-half)

func settle(motion:=true)->void:
    var stack:=0
    last_boxed=""
    lid.self_modulate=Color.WHITE
    for row in entries:
        var node:Control=prints[row.id]
        var middle:=Vector2(row.x,row.y)
        node.rotation=row.r*.071
        if row.box:
            last_boxed=row.id
            middle=BOX.get_center()+Vector2((stack%3-1)*9,64-stack*5)
            node.rotation=[-.052,.057,-.018,.032][stack%4]
            stack+=1
        else:
            middle=within(node,middle)
            row.x=middle.x
            row.y=middle.y
        var goal:=middle-node.size*.5
        stop(node)
        var size_factor:=.765 if row.box else 1.0
        node.move_to_front()
        node.get_node("Shade").position=Vector2(1,4)
        if motion and not quiet and goal.distance_to(node.position)>2:
            var tween:=node.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
            tween.tween_property(node,"position",goal,.18)
            tween.parallel().tween_property(node,"scale",Vector2.ONE*size_factor,.18)
            node.set_meta("t",tween)
        else:
            node.position=goal
            node.scale=Vector2.ONE*size_factor
    update_text()

func stop(node:Control)->void:
    if node.has_meta("t"):
        var t:Tween=node.get_meta("t")
        if t.is_valid():t.kill()
        node.remove_meta("t")

func update_text()->void:
    var row:=current()
    var id:=chosen
    var words:=""
    var nearest:=497.0
    if not row.box:
        for other in entries:
            if other.box or other.id==id:continue
            var d:=Vector2(other.x-row.x,other.y-row.y).length()
            if d<139 or d>nearest:continue
            var copy:=Spread.remember(journey.state,row,other,en)
            if copy!="":
                words=copy
                nearest=d
    if words=="":
        words=Photos.text(id,"note" if row.back else "title",en)
    note.text=words
    P.fit(note,33)
    var packed:=entries.filter(func(item):return item.box).size()
    label.text=tr2("盒里还有 %d 张","%d in the box")%packed if packed else tr2("旧相片","Photographs")
    collect_button.disabled=packed==entries.size()
    for photo_id in prints:
        var print_node:Control=prints[photo_id]
        print_node.get_node("SelectedPrint").visible=photo_id==id and not row.box
        print_node.get_node("Shade").self_modulate=Color.WHITE if photo_id==id else Color(1,1,1,.55)
    prompt.text=tr2("拖动摆放　·　轻点翻面　·　双击细看","Drag to arrange   ·   Click to turn over   ·   Double-click to look closer")
    compare.visible=Spread.can_compare(journey.state,id)
    turn.position.x=54 if compare.visible else 156
    selected_note.get_node("RotatePrint").position.x=254 if compare.visible else 431
    selected_note.get_node("InspectPrint").position.x=442 if compare.visible else 677
    turn.text=tr2("看正面","Front") if row.back else tr2("翻过来","Flip")
    pack.text=tr2("取出这张","Take out") if row.box else tr2("放回盒里","Put back")
    pin.text=tr2("从信纸边取下","Unclip from letter") if id==Photos.beside_letter(journey.state) else tr2("留在写信的地方","Keep by my letter")
    undo_button.disabled=undo_stack.is_empty()
    for b in [turn,pack,pin]:UI.fit_action(b,25,17)

func commit(before:Array,rebuild:=false,remember_edit:=true)->bool:
    tap_id=""
    var had:bool=journey.state.has("loft_spread")
    var previous:Variant=journey.state.get("loft_spread")
    journey.state.loft_spread=entries.duplicate(true)
    if not journey.save():
        if had:journey.state.loft_spread=previous
        else:journey.state.erase("loft_spread")
        entries=before
        build()
        note.text=tr2("刚才那一步没存上。照片还在原处。","That move didn’t save. The prints are where you left them.")
        return false
    if remember_edit:
        undo_stack.append(before)
        if undo_stack.size()>36:undo_stack.pop_front()
    if rebuild:build()
    else:settle()
    host.sound.play("sheet_turn" if rebuild else "paper_stop",-7.0)
    return true

func bring_forward(row:Dictionary)->void:
    entries.erase(row)
    entries.append(row)
    chosen=row.id

func undo()->void:
    if undo_stack.is_empty():return
    var before:=entries
    var saved:Array=undo_stack.pop_back()
    entries=saved
    if not commit(before,true,false):undo_stack.append(saved)
    update_text()

func collect()->void:
    if entries.all(func(row):return row.box):return
    var before:=entries.duplicate(true)
    for row in entries:row.box=true
    bring_forward(current())
    commit(before)

func clip()->void:
    var next:="" if chosen==Photos.beside_letter(journey.state) else chosen
    if not Photos.place_beside_letter(journey,next):
        note.text=tr2("没夹好。再试一次吧。","The clip didn’t hold. Please try again.")
        return
    build()
    host.sound.play("paper",-5)
    note.text=tr2("写信的地方空出来了。","The space by the letter is clear.") if next=="" else tr2("写信的时候，就让这张陪着我。","I’ll keep this one beside me when I write.")

func cycle()->void:
    var before:=entries.duplicate(true)
    var row:Dictionary=entries.front()
    bring_forward(row)
    commit(before)

func take_or_pack()->void:
    var before:=entries.duplicate(true)
    var row:=current()
    if row.box:
        var best:=-1.0
        var point:=Vector2.ZERO
        for pos in [Vector2(717,243),Vector2(1312,236),Vector2(722,501),Vector2(1310,490),Vector2(1012,365),Vector2(1030,508)]:
            var gap:=900.0
            for other in entries:
                if not other.box:gap=minf(gap,pos.distance_to(Vector2(other.x,other.y)))
            if gap>best:
                point=pos
                best=gap
        if best<45.0:
            point+=Vector2(51,23)
        row.x=point.x
        row.y=point.y
        row.r=[-1,1,0][entries.find(row)%3]
    row.box=not row.box
    bring_forward(row)
    commit(before)

func flip()->void:
    var before:=entries.duplicate(true)
    var row:=current()
    row.back=not row.back
    bring_forward(row)
    if not commit(before,true) or quiet:return
    var node:Control=prints[chosen]
    var width:=node.scale.x
    node.scale.x=.035
    node.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(node,"scale:x",width,.22)

func rotate_print()->void:
    var row:=current()
    if row.box:
        take_or_pack()
        return
    var before:=entries.duplicate(true)
    row.r=wrapi(int(row.r)+1,-3,4)
    bring_forward(row)
    commit(before)

func overlay()->void:
    if is_instance_valid(viewer):
        remove_child(viewer)
        viewer.queue_free()
    viewer=Control.new()
    viewer.name="Detail"
    viewer.mouse_filter=MOUSE_FILTER_STOP
    UI.place(viewer,self,Rect2(0,0,1600,900))
    P.paint(viewer,Rect2(0,0,1600,900),Color("1c1411c5"))
    P.close_tab(viewer,Rect2(1486,20,71,68),request_close).name="BackToSpread"
    host.sound.play("flip",-7)

func inspect()->void:
    overlay()
    var art:=print_art(viewer,current(),Rect2(210,35,1180,711),true)
    if not quiet:P.arrive(art)
    UI.paper_action(viewer,tr2("翻面","Turn over"),Rect2(460,775,306,70),func():
        flip()
        inspect()).name="TurnLarge"
    UI.paper_action(viewer,tr2("放回原处","Put it back"),Rect2(814,775,327,70),request_close).name="PutDownLarge"

func read_copies()->void:
    if not Spread.can_compare(journey.state,chosen):return
    overlay()
    viewer.name="InterviewSpread"
    var pages:Array=Copy.data["maya_truth:1"].pages
    for i in 2:
        var sheet:=P.paper(viewer,Rect2(92+i*722,135,695,581),-.034 if not i else .021)
        P.text(sheet,pages[i].header[int(en)],Rect2(59,49,578,65),34,P.TEAL)
        P.paint(sheet,Rect2(58,125,570,2),Color("a59c7a"),0)
        var body:=P.text(sheet,pages[i].ink[int(en)],Rect2(59,151,578,379),30,P.INK)
        body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
        body.name="Original" if not i else "InPrint"
        if not quiet:P.arrive(sheet,Vector2(-49 if not i else 49,21))
    UI.paper_action(viewer,tr2("放回原处","Put them back"),Rect2(633,773,334,69),request_close).name="CloseCopies"

func request_close()->void:
    if is_instance_valid(viewer):
        remove_child(viewer)
        viewer.queue_free()
        viewer=null
    elif dragging!="":cancel_lift()
    else:
        set_process_input(false)
        host._dismiss_modal(true)

func cancel_lift()->void:
    tap_id=""
    dragging=""
    lifted=false
    settle()

func _notification(what:int)->void:
    if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and dragging!="":cancel_lift()

func _input(event:InputEvent)->void:
    if not is_visible_in_tree() or host==null or host.modal!=self or is_instance_valid(viewer):return
    var point:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position if event is InputEventMouse else Vector2.ZERO
    if event is InputEventMouseMotion and dragging!="":
        if not (event.button_mask&MOUSE_BUTTON_MASK_LEFT):
            cancel_lift()
        elif lifted or point.distance_to(press_at)>6:
            lifted=true
            var paper:Control=prints[dragging]
            paper.position=(point-hand).clamp(-paper.size*.45,Vector2(1600,694)-paper.size*.55)
            paper.get_node("Shade").position=Vector2(5,17)
            lid.self_modulate=Color(1.16,1.12,1.04) if BOX.has_point(point) else Color.WHITE
        get_viewport().set_input_as_handled()
        return
    if event is InputEventMouseButton:
        if event.pressed and dragging=="" and event.button_index in [1,2]:
            # During a flip the visible print is almost edge-on. Resolve the
            # second tap against its first contact before hit-testing the stack.
            if event.button_index==1 and event.double_click and tap_id!="" and tap_id==chosen and tap_index==undo_stack.size() and point.distance_to(press_at)<18:
                get_viewport().set_input_as_handled()
                undo()
                tap_id=""
                inspect()
                return
            for i in range(entries.size()-1,-1,-1):
                var node:Control=prints[entries[i].id]
                if not Rect2(Vector2.ZERO,node.size).has_point(node.get_global_transform_with_canvas().affine_inverse()*event.position):continue
                get_viewport().set_input_as_handled()
                chosen=entries[i].id
                update_text()
                if event.button_index==2 or event.double_click:
                    tap_id=""
                    inspect()
                    return
                stop(node)
                dragging=chosen
                node.move_to_front()
                press_at=point
                hand=point-node.position
                lifted=false
                host.sound.play("letter_lift",-12)
                return
        elif not event.pressed and event.button_index==1 and dragging!="":
            get_viewport().set_input_as_handled()
            dragging=""
            if event.canceled:
                tap_id=""
                cancel_lift()
                return
            if not lifted:
                var previous:bool=current().back
                flip()
                if previous!=current().back:
                    tap_id=chosen
                    tap_index=undo_stack.size()
                return
            lifted=false
            var before:=entries.duplicate(true)
            var row:=current()
            var node:Control=prints[chosen]
            var middle:=point-hand+node.size*.5
            if not Rect2(0,0,1600,692).has_point(point):
                cancel_lift()
                return
            row.box=BOX.grow(14).has_point(middle) or BOX.has_point(point)
            if not row.box:
                node.rotation=row.r*.071
                middle=within(node,middle)
                row.x=middle.x
                row.y=middle.y
            bring_forward(row)
            commit(before)
        return
    if not event is InputEventKey or not event.pressed or event.echo or dragging!="":return
    match event.keycode:
        KEY_F:flip()
        KEY_R:rotate_print()
        KEY_N:cycle()
        KEY_Z:
            if not event.ctrl_pressed:return
            undo()
        KEY_I:inspect()
        KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
            if current().box or not event.shift_pressed:return
            var before:=entries.duplicate(true)
            var row:=current()
            var node:Control=prints[chosen]
            var delta:=Vector2(int(event.keycode==KEY_RIGHT)-int(event.keycode==KEY_LEFT),int(event.keycode==KEY_DOWN)-int(event.keycode==KEY_UP))
            var shifted:=within(node,Vector2(row.x,row.y)+delta*32)
            row.x=shifted.x
            row.y=shifted.y
            bring_forward(row)
            commit(before)
        _:return
    get_viewport().set_input_as_handled()
