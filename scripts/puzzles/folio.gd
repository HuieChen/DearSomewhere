extends Control
## Backed by the existing inspection answer. A finding cannot file a receipt,
## advance a day, or make a sealed sheet readable.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Leaf=preload("res://scripts/puzzles/leaf.gd")
const CASES={
    "offer:0":["A2","repair","拼好红单","Mend the flyer","红单右下角印着一支铅笔。海阶楼下常有人坐着画画……","A pencil in the corner… Someone’s always sketching outside the Sea Steps flats."],
    "cici_forward:0":["H1","register","查转递簿","Route register","孔纸上的四个字母对应转递登记 47。","The four windows match forwarding record 47."],
}
var paper:Control
var note_paper:Control
var leaf:Leaf
var heading:Label
var detail:Label
var undo:Button
var guide:Button
var reset:Button
var exit_tab:Button
var viewing:Control
var zoom:Button
var panning:=false
var item:Array
var idle:Timer
var _pending_move:Dictionary={}
var repair_failed:=false
const SCENES={
    "repair":preload("res://scripts/puzzles/repair.gd"),
    "register":preload("res://scripts/puzzles/register.gd"),
}

static func finding(token:String,answer:Dictionary,en:bool)->String:
    if not CASES.has(token) or not answer.get("case_verified",false):return ""
    return CASES[token][4+int(en)]

static func pending_title(token:String,answer:Dictionary,en:bool)->String:
    if not CASES.has(token) or answer.get("case_verified",false):return ""
    if not answer.get("seen",[]).is_empty() or answer.get("exterior_restored",false):return ""
    if not answer.get("exterior",{}).is_empty() and answer.get("leaf",{}).is_empty():return ""
    return CASES[token][2+int(en)]

static func attach(owner_paper)->Button:
    var token:String=owner_paper.expected_token
    if not CASES.has(token) or owner_paper.kept_letter:return null
    var info:Array=CASES[token]
    var a:Dictionary=owner_paper.answer
    if token=="cici_forward:0" and a.get("exterior_restored",false):return null
    var label:String=owner_paper._tr(info[2],info[3])
    if a.get("case_verified",false):
        label=owner_paper._tr("重看 · ","Revisit · ")+label
    elif not a.get("leaf",{}).is_empty():label=owner_paper._tr("继续 · ","Resume · ")+label
    var pin:=Vector2(80,115)
    var tab:=UI.paper_action(owner_paper.surface,label,Rect2(pin-owner_paper.surface.position,Vector2(315,64)),take_out.bind(owner_paper))
    tab.name="ObjectTab"+info[0]
    UI.fit_action(tab,25)
    return tab

static func take_out(owner_paper)->void:
    if owner_paper.locked or is_instance_valid(owner_paper.case_page):return
    var view=load("res://scripts/puzzles/folio.gd").new()
    owner_paper.case_page=view
    UI.place(view,owner_paper,Rect2(0,0,1600,900))
    view.open_leaf(owner_paper,CASES[owner_paper.expected_token])

func open_leaf(parent_paper,info:Array)->void:
    name="EvidenceFolio"
    paper=parent_paper
    item=info
    paper.surface.process_mode=Node.PROCESS_MODE_DISABLED
    paper.surface.hide()
    mouse_filter=MOUSE_FILTER_STOP
    var on_counter:bool=item[0] in ["H1","A2"]
    if on_counter:
        # The actual postal counter is already under the inspection. Leave the
        # wood visible between the book, return and index, as on the next page.
        UI.paper_leaf(self,Rect2(105,45,343,67))
        note_paper=UI.paper_leaf(self,Rect2(104,739,880,85))
    else:
        var back:=UI.paper_leaf(self,Rect2(59,30,1482,837),Color("f4e5c9"))
        back.name="WorkPaper"
    heading=UI.paper_heading(self,"",Rect2(126,48,310,60) if on_counter else Rect2(108,54,1090,60),28 if on_counter else 30)
    if on_counter:heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    # Putting the register down exposes the return label. Make that existing
    # action discoverable without putting two exits on the same desk.
    var register:bool=item[0]=="H1"
    if register:exit_tab=UI.paper_action(self,"",Rect2(1196,54,302,56),put_back)
    else:exit_tab=UI.tool_close(self,Vector2(1430,50),put_back)
    exit_tab.name="CloseFolio"
    zoom=UI.paper_action(self,"",Rect2(987 if register else 1220,54,183,56),func():
        _magnify(viewing.size*.5,1.6 if leaf.scale.x==1.0 else 1.0)
        leaf.grab_focus())
    zoom.name="ExaminePrint"
    viewing=Control.new()
    viewing.clip_contents=true
    UI.place(viewing,self,Rect2(100,120,1400,610))
    leaf=SCENES[item[1]].new()
    leaf.name="Object"+item[0]
    UI.place(leaf,viewing,Rect2(Vector2.ZERO,viewing.size))
    var state:Dictionary=paper.answer.get("leaf",{})
    leaf.setup(state,paper.controller.host.preferences.values.language=="en",checkpoint,play)
    detail=UI.label(self,"",Rect2(110,737,872,92),24,Color("38271d"))
    detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    detail.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    detail.add_theme_font_override("font",UI.ACTION_FONT)
    undo=UI.ink_action(self,"",Rect2(1004,757,131,57),leaf.undo_one)
    reset=UI.ink_action(self,"",Rect2(1148,757,133,57),leaf.reset_leaf)
    guide=UI.paper_action(self,"",Rect2(1294,757,198,57),leaf.help_next,true)
    if on_counter:
        detail.position.x+=17
        detail.size.x-=34
        for action in [undo,reset]:UI.apply_button_style(action)
    guide.pivot_offset=guide.size*.5
    guide.rotation=-.016
    undo.name="UndoMove"
    reset.name="ReplaceObjects"
    guide.name="Hint"
    idle=Timer.new()
    idle.one_shot=true
    add_child(idle)
    idle.timeout.connect(func():
        if leaf._result.is_empty():
            var pulse:=guide.create_tween()
            pulse.tween_property(guide,"position:y",751.0,.28)
            pulse.tween_property(guide,"position:y",757.0,.32))
    leaf.changed.connect(refresh)
    get_window().focus_exited.connect(func():panning=false)
    leaf.finished.connect(filed)
    var filed_already:bool=paper.answer.get("case_verified",false)
    if filed_already:leaf._result=finding(paper.expected_token,paper.answer,leaf.english)
    localize()
    if filed_already:filed()
    else:leaf.grab_focus()
    play("flip")

func localize()->void:
    leaf.english=paper.controller.host.preferences.values.language=="en"
    heading.text=paper._tr(item[2],item[3])
    if item[0]=="H1":
        exit_tab.text=paper._tr("看信封上的旧签","Check the old label")+"    ×"
        UI.fit_action(exit_tab,23,16)
    undo.text=paper._tr("撤销","Undo")
    _zoom_title()
    reset.text=paper._tr("重置","Reset")
    if not leaf._result.is_empty():
        leaf._result=finding(paper.expected_token,paper.answer,leaf.english)
        var done:=get_node_or_null("FileFinding") as Button
        if done:done.text=_done_label()
    leaf.relabel_feedback()
    leaf.queue_redraw()
    refresh()

func play(cue:String)->void:
    if cue=="stamp" and not _pending_move.is_empty():return
    if cue!="":paper.sound.play(cue,-5.0 if cue!="stamp" else -2.0)

func refresh()->void:
    # changed fires after the leaf updates its undo stack. Associate it with
    # this exact move, including a reset or undo made during the last write.
    if not _pending_move.is_empty() and not _pending_move.has("history"):
        _pending_move.history=leaf._past.duplicate()
        _pending_move.stage=leaf._stage
    var confirming:bool=_pending_move.get("complete",false)
    detail.text="" if confirming else leaf.message()
    if is_instance_valid(note_paper):note_paper.visible=not detail.text.is_empty()
    detail.add_theme_font_size_override("font_size",21 if detail.text.length()>(115 if leaf.english else 62) else 24)
    guide.text=paper._tr("帮我一步","Help me") if leaf._stage>=3 else paper._tr("提示","Hint")+("  %d/3"%leaf._stage if leaf._stage else "")
    undo.disabled=confirming or leaf._past.is_empty()
    reset.disabled=confirming or leaf.d.is_empty()
    guide.disabled=confirming
    for b in [guide,undo,reset]:UI.fit_action(b,23)
    idle.start(35)

func checkpoint(data:Dictionary,complete:bool)->bool:
    if paper.controller.journey.token(paper.event_id if paper.waiting_mail else "")!=paper.expected_token:return false
    var old:Dictionary=paper.answer.duplicate(true)
    # A replay may alter the artwork without losing the original evidence.
    if old.get("case_verified",false) and not complete:return true
    if leaf.assisting:paper.answer.case_assisted=true
    paper.answer.leaf=data
    if complete:
        paper.answer.case_verified=true
        if item[0]=="H1":paper.answer.exterior_restored=true
        if item[0]=="A2" and 0 not in paper.answer.seen:
            paper.answer.seen.append(0)
    if item[0]=="A2" and not paper.kept_letter:
        var running:=not _pending_move.is_empty()
        _pending_move={"answer":paper.answer.duplicate(true),"complete":complete}
        if not running:_save_moves(old)
        return true
    if paper._persist():return true
    paper.answer=old
    return false

# Like the register, preserve the last verified position while the player
# handles the next piece. Only one worker owns the journey file at a time.
func _save_moves(stable:Dictionary)->void:
    var history:=leaf._past.duplicate()
    var stage:=leaf._stage
    repair_failed=false
    paper.table_saving=true
    # Leaf.run updates the undo stack after its checkpoint callback returns.
    await get_tree().process_frame
    while is_inside_tree():
        var move:=_pending_move
        var saved:bool=await paper.controller.journey.remember_table(get_tree(),paper.event_id,paper.expected_token,move.answer,paper.waiting_mail)
        if not is_inside_tree():return
        if not saved:
            _pending_move={}
            paper.table_saving=false
            paper.close_after_table=false
            repair_failed=true
            paper.answer=stable
            leaf.cancel_hand()
            leaf.reset_transient()
            leaf.d=stable.get("leaf",{}).duplicate(true)
            leaf._result=""
            leaf._past=history
            leaf._stage=stage
            leaf.note(paper._tr("保存失败，请重试。","Couldn’t save. Try again."),"")
            refresh()
            return
        stable=move.answer
        history=move.history
        stage=move.stage
        if not is_same(move,_pending_move):continue
        _pending_move={}
        paper.table_saving=false
        if move.complete:
            play("stamp")
            refresh()
            filed()
        if paper.close_after_table:
            paper.close_after_table=false
            put_back()
        return

func filed()->void:
    if not _pending_move.is_empty():return
    idle.stop()
    for control in [undo,guide,reset]:control.hide()
    var done:=UI.paper_action(self,_done_label(),Rect2(1196,752,286,64),_return_record,true)
    done.name="FileFinding"
    done.grab_focus()

func _done_label()->String:
    match item[0]:
        "H1":return paper._tr("核对收件人","Check recipient")
    return paper._tr("放回原件","Put back")

func _return_record()->void:
    put_back()

func put_back()->void:
    if not is_instance_valid(paper) or paper.case_page!=self:return
    leaf.cancel_hand()
    if not _pending_move.is_empty():
        paper.close_after_table=true
        return
    paper.case_page=null
    paper.surface.process_mode=Node.PROCESS_MODE_INHERIT
    paper.surface.show()
    play("flip")
    hide()
    process_mode=Node.PROCESS_MODE_DISABLED
    queue_free()
    paper.refresh_language()
    if is_instance_valid(paper.case_tab):paper.case_tab.grab_focus()

func _zoom_title()->void:
    zoom.text=paper._tr("放大","Zoom in") if leaf.scale.x==1.0 else paper._tr("还原","Zoom out")
    UI.fit_action(zoom,23)

func _magnify(at:Vector2,factor:float)->void:
    if leaf._down!="":return
    var paper_point:=(at-leaf.position)/leaf.scale
    leaf.scale=Vector2.ONE*clampf(factor,1.0,2.25)
    leaf.position=(at-paper_point*leaf.scale).clamp(viewing.size-leaf.size*leaf.scale,Vector2.ZERO)
    _zoom_title()

func _input(event:InputEvent)->void:
    if event is InputEventMouseButton:
        var at:Vector2=viewing.get_global_transform_with_canvas().affine_inverse()*event.position
        if event.button_index==MOUSE_BUTTON_MIDDLE:
            panning=event.pressed and Rect2(Vector2.ZERO,viewing.size).has_point(at)
            get_viewport().set_input_as_handled()
        if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and Rect2(Vector2.ZERO,viewing.size).has_point(at):
            _magnify(at,leaf.scale.x+(.25 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -.25))
            get_viewport().set_input_as_handled()
    elif event is InputEventMouseMotion and panning:
        panning=(event.button_mask & MOUSE_BUTTON_MASK_MIDDLE)!=0
        if panning:
            leaf.position=(leaf.position+event.relative).clamp(viewing.size-leaf.size*leaf.scale,Vector2.ZERO)
            get_viewport().set_input_as_handled()
    elif event is InputEventKey and event.pressed and event.keycode in [KEY_EQUAL,KEY_MINUS,KEY_KP_ADD,KEY_KP_SUBTRACT]:
        _magnify(viewing.size*.5,leaf.scale.x+(.25 if event.keycode in [KEY_EQUAL,KEY_KP_ADD] else -.25))
        get_viewport().set_input_as_handled()
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        if leaf.held!="":leaf.cancel_hand()
        else:put_back()
