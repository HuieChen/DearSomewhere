extends Control
## Two leaves on the same sheet. Only a written heading earns a tab.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Finish = preload("res://scripts/ui/postal_finish.gd")
var body:RichTextLabel
var heading:Label
var toggle:Button
var english:bool
var reading:bool
var texts:Array[String]
var sections:Array[Dictionary]
var offsets:Array[float]
var tabs:Array[Button]=[]
var selected:=-1
var ruling:MarginInk
var original_font:Font
var writing_height:float
var type_key:Button
var reader:Control
var receipt_links:Array[Button]=[]

# The margin travels with the actual paragraphs, even after wrapping or resize.
# Keep the original text selectable and free of rich text markup.
class MarginInk extends Control:
    var text:RichTextLabel
    var starts:PackedInt32Array

    func line_up(source:String, en:bool, chat:bool)->void:
        starts.clear()
        var n:=0
        for line in source.split("\n"):
            if line.begins_with("Day " if en else "第 ") or (en and line.begins_with("Night ")) or (n==0 and not chat and line.contains(" · ")):
                starts.append(n)
            n+=1
        queue_redraw()

    func _draw()->void:
        var bar:=text.get_v_scroll_bar()
        draw_line(Vector2(29,0), Vector2(29,size.y), Color("af54443d"),1.4,true)
        for index in starts:
            if index>=text.get_paragraph_count():continue
            var y:=text.get_paragraph_offset(index)-bar.value
            if y< -40.0:continue
            if y>size.y:break
            draw_circle(Vector2(16,y+18),5,Color("995041"),true,-1,true)
            draw_line(Vector2(16,y+18),Vector2(29,y+18),Color("995041"),1.6,true)
            var baseline:=text.get_paragraph_offset(index+1)-bar.value if index+1<text.get_paragraph_count() else text.get_content_height()-bar.value
            if baseline<=size.y:draw_line(Vector2(36,baseline-2),Vector2(size.x-10,baseline-2),Color("97704a40"),1.2,true)

func mount(owner_node:Control,paper:Control,ink:RichTextLabel,marks:Dictionary,chat:String,chat_marks:Dictionary,en:bool,notes_y:float,in_chat:bool,chat_y:float)->void:
    name="MailRecordTabs"
    mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(self,paper,Rect2(0,0,paper.size.x,paper.size.y))
    paper.move_child(self,0)
    Finish.journal(paper)
    reader=owner_node
    body=ink
    writing_height=body.size.y
    original_font=body.get_theme_font("normal_font")
    heading=paper.get_node("MailRecordsHeading")
    heading.position=Vector2(44,33)
    heading.add_theme_color_override("font_color",Finish.RUST)
    heading.size=Vector2(165,50)
    heading.add_theme_font_size_override("font_size",24)
    UI.contain_caption(heading)
    type_key=UI.paper_action(paper,"",Rect2(218,31,80,52),_change_type)
    type_key.name="NotesType"
    type_key.add_theme_font_size_override("font_size",22)
    Finish.link(type_key,Finish.INK)
    ruling=MarginInk.new()
    ruling.text=body
    ruling.mouse_filter=MOUSE_FILTER_IGNORE
    ruling.clip_contents=true
    UI.place(ruling,paper,Rect2(29,body.position.y,body.size.x+36,body.size.y))
    paper.move_child(ruling,body.get_index())
    english=en
    texts=[body.text,chat]
    sections=[marks,chat_marks]
    offsets=[notes_y,chat_y]
    reading=in_chat and not chat.is_empty()
    if not chat.is_empty():
        toggle=UI.tool_action(paper,"",Rect2(308,31,203,52),_swap)
        toggle.name="MorningChat"
        Finish.link(toggle)
    # Changing type can signal the scrollbar while RichTextLabel is still
    # reshaping paragraphs. Read offsets after that layout pass has finished.
    body.get_v_scroll_bar().changed.connect(_update_tabs,CONNECT_DEFERRED)
    body.get_v_scroll_bar().value_changed.connect(_update_tabs,CONNECT_DEFERRED)
    _show_leaf()

func _type_setting()->String:
    return "briefing_large_print" if reading else "notes_large_print"

func _apply_type()->void:
    var large:bool=reader.get_meta(_type_setting(),false)
    type_key.text=("Ink" if english else "手写") if large else ("Aa" if english else "大字")
    type_key.accessibility_name=("Handwriting" if english else "恢复手写") if large else ("Large print" if english else "切换到大字")
    body.add_theme_font_override("normal_font",UI.ACTION_FONT if large else original_font)
    body.add_theme_font_size_override("normal_font_size",30 if large else 26)
    # Align the lower paper edge to a whole line on entry and when switching
    # faces. Free scrolling and the saved reading position stay continuous.
    var height:=writing_height
    if body.get_content_height()>writing_height:
        for i in range(1,body.get_line_count()):
            var top:=body.get_line_offset(i)
            if top>writing_height:break
            if top>0:height=top
    body.size.y=height
    ruling.size.y=height
    ruling.queue_redraw()

func _change_type()->void:
    # Pin the current paragraph, not a pixel offset calculated in another font.
    var bar:=body.get_v_scroll_bar()
    var paragraph:=0
    for i in body.get_paragraph_count():
        if body.get_paragraph_offset(i)>bar.value+1:break
        paragraph=i
    var top:=body.get_paragraph_offset(paragraph)
    var until:=body.get_paragraph_offset(paragraph+1) if paragraph+1<body.get_paragraph_count() else float(body.get_content_height())
    var fraction:=clampf((bar.value-top)/maxf(until-top,1),0,1)
    reader.set_meta(_type_setting(),not reader.get_meta(_type_setting(),false))
    _apply_type()
    body.get_content_height()
    top=body.get_paragraph_offset(paragraph)
    until=body.get_paragraph_offset(paragraph+1) if paragraph+1<body.get_paragraph_count() else float(body.get_content_height())
    bar.value=lerpf(top,until,fraction)
    _remember()
    _update_tabs()

func _remember()->void:
    offsets[int(reading)]=body.get_v_scroll_bar().value

func return_to(callback:Callable)->Callable:
    _remember()
    # The map replaces this sheet. Bind only values, never the outgoing nodes.
    return callback.bind(offsets[0],reading,offsets[1])

func _swap()->void:
    _remember()
    reading=not reading
    _show_leaf()

func _show_leaf()->void:
    for tab in tabs:
        remove_child(tab)
        tab.queue_free()
    tabs.clear()
    selected=-1
    var leaf:=int(reading)
    if toggle:
        var titles:=["Journal","Morning chat"] if english else ["随信手记","交班对话"]
        heading.text=titles[leaf]
        toggle.text=titles[1-leaf]
        UI.fit_action(toggle,22)
        var points:=26
        while points>20 and UI.ACTION_FONT.get_string_size(heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>heading.size.x-3:
            points-=1
        heading.add_theme_font_size_override("font_size",points)
    body.text=texts[leaf]
    _apply_type()
    ruling.line_up(body.text,english,reading)
    body.grab_focus()
    var marks:=sections[leaf]
    if marks.size()>1:
        for key in marks:
            var words:=("Day %s" if english else "第%s天")%key
            if key==0:words="In hand" if english else "这封信"
            if key==-2:words="Receipt" if english else "回执"
            if key==-1:words="Attic" if english else "阁楼"
            var tab:=UI.paper_action(self,words,Rect2(600,103+tabs.size()*62,148,53),_jump.bind(marks[key]))
            tab.name="RecordTab_"+str(key)
            tab.accessibility_name=heading.text+" · "+words
            tab.add_theme_font_size_override("font_size",22)
            tab.set_meta("paragraph",marks[key])
            for state in ["normal","hover","pressed","hover_pressed"]:
                var tint:=Color("eddaaf") if state=="normal" else Color("ffedca")
                var stock:=UI.Fittings.stock("ribbon",tint,Vector2(8,6))
                stock.content_margin_left=32
                stock.content_margin_right=26
                tab.add_theme_stylebox_override(state,stock)
            tab.add_theme_stylebox_override("focus",UI.Fittings.stock("ribbon",Color("8a5b393b"),Vector2.ZERO))
            tabs.append(tab)
    _restore.call_deferred(leaf)

func _restore(leaf:int)->void:
    if not is_inside_tree() or leaf!=int(reading):return
    body.get_v_scroll_bar().value=offsets[leaf]
    _update_tabs()

func _jump(paragraph:int)->void:
    body.scroll_to_paragraph(paragraph)
    body.grab_focus()
    _update_tabs()

func _update_tabs(_value:=0.0)->void:
    if not is_inside_tree() or not is_instance_valid(body):return
    var bar:=body.get_v_scroll_bar()
    ruling.queue_redraw()
    for link in receipt_links:
        var paragraph:=int(link.get_meta("paragraph"))
        if reading or paragraph>=body.get_paragraph_count():
            link.hide()
            continue
        var y:=body.get_paragraph_offset(paragraph)-bar.value
        link.visible=y>=-2 and y+34<=body.size.y
        if link.visible:link.position.y=body.position.y+y-3
    visible=bar.max_value-bar.page>1.0
    if not visible or tabs.is_empty():return
    var current:=0
    for i in tabs.size():
        var paragraph:=int(tabs[i].get_meta("paragraph"))
        if paragraph<body.get_paragraph_count() and body.get_paragraph_offset(paragraph)<=bar.value+2.0:
            current=i
    if bar.value>=bar.max_value-bar.page-.5:current=tabs.size()-1
    if current==selected:return
    selected=current
    for i in tabs.size():
        var tab:=tabs[i]
        var active:=i==current
        var target:=608.0 if active else 597.0
        if tab.has_meta("slide"):
            var previous:Tween=tab.get_meta("slide")
            previous.kill()
        var slide:=tab.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        slide.tween_property(tab,"position:x",target,.11)
        tab.set_meta("slide",slide)
        var stock:=tab.get_theme_stylebox("normal") as StyleBoxTexture
        stock.modulate_color=Color("9ccbb8") if active else Color("edce99")
        tab.add_theme_color_override("font_color",Color("244c42") if active else Color("6e5238"))
        tab.queue_redraw()

# The original delivery stays final. Open only the paper the player has earned.
func add_receipts(kept:Dictionary,journal:Array,reopen:Callable)->void:
    if kept.is_empty():return
    var stack:Array[Dictionary]=[]
    # Respect the order in which the player visited residents. An unfiled paw slip or
    # an older save without the journal entry still has its committed signature.
    for entry:Dictionary in journal:
        var id:=str(entry.get("id",""))
        if kept.has(id):
            stack.push_front(kept[id])
            kept.erase(id)
    for id:String in kept:stack.push_front(kept[id])
    var host:Control=reader
    var paper:=get_parent() as Control
    var review:=func(start:int,source:String):
        var come_back:=return_to(reopen)
        var label:String=host._tr("回到交班对话","Back to chat") if reading else host._tr("放回手记","Back to journal")
        var root:Control=host._overlay(false,0.0,true)
        root.name="FiledReceipts"
        var bundle:=ReceiptBundle.new()
        UI.place(bundle,root,Rect2(0,0,1600,900))
        bundle.show_stack(host,stack,come_back,label,start,source)
    for i in stack.size():
        var record:Dictionary=stack[i].record
        var id:=str(record.token).get_slice(":",0)
        var link:=UI.paper_action(paper,"",Rect2(14,0,42,40),review.bind(i,"SlipFor_"+id),true)
        link.name="SlipFor_"+id
        link.set_meta("paragraph",stack[i].paragraph)
        link.accessibility_name=host._tr("查看%s的回执","View receipt for %s")%(record.recipient_en if english else record.recipient)
        link.draw.connect(func():UI.draw_check(link,link.size*.5,1.2))
        link.hide()
        receipt_links.append(link)
    var open:=UI.paper_action(paper,host._tr("回执","Receipts"),Rect2(-132,113,157,58),review.bind(0,"ReviewReceipts"))
    open.name="ReviewReceipts"
    open.accessibility_name=host._tr("翻看签收回执","Review signed receipts")
    paper.move_child(open,0)
    for state:String in ["normal","hover","pressed","hover_pressed","focus"]:
        var stock:=UI.label_stock(Color("eab897") if state=="normal" else Color("ffd6ac"),Vector2(8,6))
        if state=="focus":stock.modulate_color=Color("75423042")
        stock.content_margin_right=34
        open.add_theme_stylebox_override(state,stock)
        if state!="normal":open.add_theme_color_override("font_"+state+"_color",Color("663624"))
    open.add_theme_color_override("font_color",Color("663624"))
    UI.fit_action(open,23)

class ReceiptBundle extends Control:
    const Slip=preload("res://scripts/campaign/delivery_receipt.gd")
    var host:Control
    var stack:Array[Dictionary]
    var cursor:=0
    var back:Callable
    var slip:Slip
    var return_label:String
    var return_focus:String

    func show_stack(owner_node:Control,records:Array[Dictionary],restore:Callable,label:String,start:int,source:String)->void:
        return_label=label
        return_focus=source
        cursor=start
        host=owner_node
        stack=records
        back=restore
        _show_receipt(0)

    func _show_receipt(direction:int)->void:
        if not is_inside_tree() or cursor+direction<0 or cursor+direction>=stack.size():return
        if slip:
            remove_child(slip)
            slip.queue_free()
        cursor+=direction
        slip=Slip.new()
        UI.place(slip,self,Rect2(Vector2.ZERO,size))
        slip.configure(host,stack[cursor].record,stack[cursor].day)
        slip.acknowledged.connect(_return_to_notes,CONNECT_ONE_SHOT)
        var page:=slip.paper
        # Only the edges of actual remaining slips show beneath this one.
        for i in mini(2,stack.size()-cursor-1):
            var offset:=Vector2(5,3) if i==0 else Vector2(0,14)
            var edge:=UI.stationery(page,Rect2(offset,Slip.CARD.size/.56))
            edge.name="UnderlyingReceipt"+str(i)
            edge.scale=Vector2.ONE*.56
            edge.rotation=.012 if i==0 else -.017
            edge.modulate=Color("ebdbc9") if i==0 else Color("dcc6b5")
            edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
            page.move_child(edge,0)
        var return_button:=UI.paper_action(page,return_label,Rect2(468,289,213,54),_return_to_notes,true)
        return_button.name="ReturnReceipt"
        if stack.size()>1:
            var previous:=UI.ink_action(page,"◀",Rect2(40,289,64,54),_show_receipt.bind(-1))
            previous.name="PreviousReceipt"
            previous.disabled=cursor==0
            previous.accessibility_name=host._tr("上一张回执","Previous receipt")
            var number:=UI.paper_heading(page,"%d / %d"%[cursor+1,stack.size()],Rect2(104,289,100,54),22)
            number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
            number.name="ReceiptNumber"
            var following:=UI.ink_action(page,"▶",Rect2(204,289,64,54),_show_receipt.bind(1))
            following.name="NextReceipt"
            following.disabled=cursor+1==stack.size()
            following.accessibility_name=host._tr("下一张回执","Next receipt")
            if direction:
                (previous if following.disabled or direction<0 and not previous.disabled else following).grab_focus()
        if not direction:return_button.grab_focus()
        else:
            # The paper slides into the stack under fixed navigation controls.
            var stock:=page.get_node("ReceiptStock") as Control
            stock.position.x+=direction*12
            var turn:=stock.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
            turn.tween_property(stock,"position:x",0.0,.13)

    func _input(event:InputEvent)->void:
        if not is_visible_in_tree() or not is_instance_valid(slip):return
        var direction:=UI.paper_step(event,slip.paper)
        if not direction:return
        if event is InputEventMouseButton:
            var proof:=slip.paper.get_node("DeliveryNextStep") as RichTextLabel
            if proof.scroll_active and proof.get_global_rect().has_point(event.position):return
        get_viewport().set_input_as_handled()
        if cursor+direction>=0 and cursor+direction<stack.size():
            host.sound.play("paper")
            _show_receipt(direction)

    func _return_to_notes()->void:
        if not is_inside_tree():return
        back.call()
        # The chosen paragraph becomes visible once the new leaf restores
        # its scrollbar. Restore keyboard focus on that same margin mark.
        var tab:=host.modal.find_child(return_focus,true,false) as Button
        if tab:tab.grab_focus.call_deferred()
