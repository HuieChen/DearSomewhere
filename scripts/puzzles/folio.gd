extends Control
## Backed by the existing inspection answer. A finding cannot file a receipt,
## advance a day, or make a sealed sheet readable.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Leaf=preload("res://scripts/puzzles/leaf.gd")
const PublicRoute=preload("res://scripts/puzzles/public_route.gd")
const CASES={
    "war_letter:1":["W","public","门牌变更单","Address changes",PublicRoute.NOTE[0],PublicRoute.NOTE[1]],
    "offer:0":["A2","repair","补好破角","Mend the corner","断角接上了铅笔和邮戳。","The tear runs through the pencil and the postmark."],
    "food_application:0":["S1","comic","袋里的漫画","Comic in the bag","申请袋里夹着两则动物漫画。","Two animal comics were tucked into the bag."],
    "cici_forward:0":["H1","register","查转递簿","Route register","孔纸上的四个字母对应转递登记 47。","The four windows match forwarding record 47."],
    "maya_fracture:0":["R1","archive","找演出节目单","Find the programme","票根和节目单都指向周四晚场。","The stub and the programme agree on Thursday’s late show."],
    "maya_truth:1":["G1","album","相册夹页","Album insert","书店的合照与 Maya 的访谈原稿收在一起。","The bookshop photograph was filed with Maya’s interview draft."]
}
var paper:Control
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
const SCENES={
    "repair":preload("res://scripts/puzzles/repair.gd"),
    "register":preload("res://scripts/puzzles/register.gd"),
    "album":preload("res://scripts/puzzles/album.gd"),
    "archive":preload("res://scripts/puzzles/archive.gd"),
    "comic":preload("res://scripts/puzzles/comic.gd")
}

static func finding(token:String,answer:Dictionary,en:bool)->String:
    if not CASES.has(token) or not answer.get("case_verified",false):return ""
    if token=="war_letter:1":return ""
    return CASES[token][4+int(en)]

static func attach(owner_paper)->Button:
    var token:String=owner_paper.expected_token
    if not CASES.has(token) or owner_paper.kept_letter:return null
    if token=="maya_truth:1" and not owner_paper.controller.journey.state.evidence.has("maya_photo"):return null
    var info:Array=CASES[token]
    var a:Dictionary=owner_paper.answer
    if token=="war_letter:1":return null
    if token=="cici_forward:0" and a.get("exterior_restored",false):return null
    if token=="food_application:0" and (not owner_paper.controller.journey.may_extract(token) or not (a.get("extracted",false) or not a.get("seen",[]).is_empty()) or owner_paper.manuscript_page>=0):return null
    var label:String=owner_paper._tr(info[2],info[3])
    if a.get("case_verified",false):
        label=owner_paper._tr("重看 · ","Revisit · ")+label
    elif not a.get("leaf",{}).is_empty():label=owner_paper._tr("继续 · ","Resume · ")+label
    # Attach the album tab to the free margin above both manuscript layouts.
    var pin:=Vector2(298,73) if info[0]=="G1" else Vector2(80,115)
    var tab:=UI.paper_action(owner_paper.surface,label,Rect2(pin-owner_paper.surface.position,Vector2(315,64)),func():
        if owner_paper.locked or is_instance_valid(owner_paper.case_page):return
        var view=load("res://scripts/puzzles/folio.gd").new()
        owner_paper.case_page=view
        UI.place(view,owner_paper,Rect2(0,0,1600,900))
        view.open_leaf(owner_paper,info))
    tab.name="ObjectTab"+info[0]
    UI.fit_action(tab,25)
    return tab

func open_leaf(parent_paper,info:Array)->void:
    name="EvidenceFolio"
    paper=parent_paper
    item=info
    paper.surface.process_mode=Node.PROCESS_MODE_DISABLED
    paper.surface.hide()
    mouse_filter=MOUSE_FILTER_STOP
    var back:=UI.paper_leaf(self,Rect2(59,30,1482,837),Color("f4e5c9"))
    back.name="WorkPaper"
    heading=UI.paper_heading(self,"",Rect2(108,54,1090,60),30)
    exit_tab=UI.tool_close(self,Vector2(1430,50),put_back)
    exit_tab.name="CloseFolio"
    zoom=UI.paper_action(self,"",Rect2(1220,54,183,56),func():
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
    var filed_already:bool=paper.answer.get("case_verified",false) and item[0]!="S1"
    if filed_already:leaf._result=finding(paper.expected_token,paper.answer,leaf.english)
    localize()
    if filed_already:filed()
    else:leaf.grab_focus()
    play("flip")

func localize()->void:
    leaf.english=paper.controller.host.preferences.values.language=="en"
    heading.text=paper._tr(item[2],item[3])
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
    if cue!="":paper.sound.play(cue,-5.0 if cue!="stamp" else -2.0)

func refresh()->void:
    detail.text=leaf.message()
    detail.add_theme_font_size_override("font_size",21 if detail.text.length()>(115 if leaf.english else 62) else 24)
    guide.text=paper._tr("帮我一步","Help me") if leaf._stage>=3 else paper._tr("提示","Hint")+("  %d/3"%leaf._stage if leaf._stage else "")
    undo.disabled=leaf._past.is_empty()
    reset.disabled=leaf.d.is_empty()
    for b in [guide,undo,reset]:UI.fit_action(b,23)
    idle.start(35)

func checkpoint(data:Dictionary,complete:bool)->bool:
    if paper.controller.journey.token()!=paper.expected_token:return false
    var old:Dictionary=paper.answer.duplicate(true)
    # A replay may alter the artwork without losing the original evidence.
    if old.get("case_verified",false) and item[0]!="S1" and not complete:return true
    if leaf.assisting:paper.answer.case_assisted=true
    paper.answer.leaf=data
    if complete:
        paper.answer.case_verified=true
        if item[0]=="H1":paper.answer.exterior_restored=true
        if item[0] in ["A2","R1"] and 0 not in paper.answer.seen:
            paper.answer.seen.append(0)
    if paper._persist():return true
    paper.answer=old
    return false

func filed()->void:
    idle.stop()
    for control in [undo,guide,reset]:control.hide()
    var done:=UI.paper_action(self,_done_label(),Rect2(1196,752,286,64),_return_record,true)
    done.name="FileFinding"
    done.grab_focus()

func _done_label()->String:
    match item[0]:
        "S1":return paper._tr("合上漫画","Close comic")
        "R1":return paper._tr("收好节目单","Keep programme")
        "G1":return paper._tr("对照刊印本","Compare in print")
        "H1":return paper._tr("核对迁出日期","Check move date")
    return paper._tr("放回原件","Put back")

func _return_record()->void:
    put_back()

func put_back()->void:
    if not is_instance_valid(paper) or paper.case_page!=self:return
    leaf.cancel_hand()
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
