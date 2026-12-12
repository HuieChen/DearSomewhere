extends Control
## A map is a working surface. A drag tests a route, never a delivery.
# Fragmentary outside inscriptions. Witnesses and the Wednesday notice add
# the precise habits only after Anne has actually asked or looked.
const ADDRESS=[
    ["风声里有你笑。我没舍得剪。","I left your laugh in the wind recording."],
    ["我又要晚了。还给我留一份吗？","I’ll be late again. Save me some?"],
    ["换桌子别落下那一张。茶照旧？","New table, same deck. Tea as usual?"]]
const SLIPS=[
    ["两个人都用布。一块缠在栏杆上，免得录音时碰响。另一块摊在桌上。",
     "Two use cloth. One pads a railing to keep it quiet during recordings. The other covers a table."],
    ["收摊时，一位把东西收进蓝布，另一位却把那一份留在柜台下面。",
     "At closing time one packs things in blue cloth. Another leaves a portion under the counter."],
    ["铺蓝布的那位，周三下午会换个地方。平常坐的那张桌上，兴许留了话。",
     "The one with the blue cloth moves on Wednesdays. There might be word on the usual table."]]

const Transfer=preload("res://scripts/campaign/postal_object_transfer.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Desk=preload("res://scripts/campaign/daily_mail_desk.gd")
const HAND=preload("res://scripts/campaign/envelope_trace.gd").HAND

class MapLetter extends Transfer.Source:
    func _get_drag_data(at:Vector2)->Variant:
        if not station._live():return null
        grip=at
        var preview:=Control.new()
        preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
        var paper:=get_node("Face").duplicate(0) as Control
        preview.add_child(paper)
        paper.position-=at
        # Keep the building and the tip of the pencil in view even when
        # the player grabbed the middle of an envelope at a small scale.
        set_drag_preview(preview)
        var lift:=preview.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        lift.tween_property(paper,"scale",Vector2.ONE*.52,.12)
        lift.tween_property(paper,"position",Vector2(-paper.size.x*.52+8,-paper.size.y*.52-9),.12)
        get_node("Face").modulate.a=.32
        picked.emit()
        return self

var host
var map:Control
var page:Control
var token:String
var rebuild:Callable
var switching:=false
var trial:Line2D
var hovered:Button
var in_hand:=false

func configure(game,chart:Control,surface:Control,refresh:Callable)->void:
    name="WorkingMail"
    mouse_filter=MOUSE_FILTER_IGNORE
    set_process(false)
    host=game
    map=chart
    page=surface
    token=host.campaign.journey.token()
    rebuild=refresh
    var remaining:Array=host.campaign.journey.unsigned_remaining()
    for slot in remaining.size():
        _habit(remaining[slot],slot,remaining.size())
    for item in map.get_children():
        if item is Button and String(item.name).begins_with("Map_"):
            item.set_drag_forwarding(Callable(),_accept,_drop.bind(String(item.name).trim_prefix("Map_")))
    _bind_captions.call_deferred()

func _bind_captions()->void:
    if not _live():return
    if is_instance_valid(map._name_hit):
        map._name_hit.set_drag_forwarding(Callable(),_accept,_on_caption)
    if is_instance_valid(map._postal_hit):
        map._postal_hit.set_drag_forwarding(Callable(),_accept,_drop.bind("post_office"))

func _source(index:int,box:Rect2)->Transfer.Source:
    var item:=MapLetter.new()
    item.name="MapEnvelope%d"%index
    item.station=self
    item.set_meta("number",index)
    item.set_meta("owns_interaction_feedback",true)
    item.mouse_default_cursor_shape=CURSOR_DRAG
    Desk.bare(item)
    item.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    UI.place(item,self,box)
    var face:=Control.new()
    face.name="Face"
    face.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(face,item,Rect2(Vector2.ZERO,box.size))
    var raise:=func():_lift(face,-6.0)
    var rest:=func():
        if not item.has_focus() and not item.is_hovered():_lift(face,0.0)
    item.mouse_entered.connect(raise)
    item.focus_entered.connect(raise)
    item.mouse_exited.connect(rest)
    item.focus_exited.connect(rest)
    item.picked.connect(func():
        host.sound.play("paper",-6.0)
        in_hand=true
        set_process(true))
    return item

static func tint_outside(sheet:Control)->void:
    var paper:=ShaderMaterial.new()
    paper.shader=preload("res://scripts/campaign/claim_envelope.gdshader")
    paper.set_shader_parameter("paper_colour",Color("ffe4b4"))
    sheet.get_child(0).material=paper

func _habit(index:int,slot:int,total:int)->void:
    var journey=host.campaign.journey
    var front:bool=journey.token()=="anonymous:"+str(index)
    var box:=Rect2(58 if front else 34,25+slot*219+(3-total)*104,368,210)
    var item:=_source(index,box)
    var face:Control=item.get_node("Face")
    var sheet:=Mail.place(face,Mail.sealed_for("anonymous"),Rect2(Vector2.ZERO,box.size))
    tint_outside(sheet)
    var habit:String=host._tr(ADDRESS[index-1][0],ADDRESS[index-1][1])
    item.accessibility_name=habit
    var ink:=UI.label(sheet,"",Rect2(50,125,268,77),19,Color("35251d"))
    ink.name="Habit"
    ink.add_theme_font_override("font",HAND)
    ink.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    ink.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    ink.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    ink.mouse_filter=MOUSE_FILTER_IGNORE
    ink.text=habit
    var hunch:String=journey.state.events.anonymous.work.get(str(index),{}).get("hypothesis","")
    _pencil(sheet,item,hunch)
    item.pressed.connect(func():
        if not _live():return
        if front:
            page.get_node("MapHunch").pressed.emit()
        else:_choose(index,""))

func refresh_pencil(place:String)->void:
    var item:=get_node("MapEnvelope"+token.get_slice(":",1)) as Button
    _pencil(item.get_node("Face").get_child(0),item,place)

func _pencil(sheet:Control,item:Button,hunch:String)->void:
    var old:=sheet.get_node_or_null("PlaceInPencil")
    if old:
        sheet.remove_child(old)
        old.queue_free()
    item.accessibility_description=""
    if map.DESTINATION_NAMES.has(hunch):
        var words:Array=map.DESTINATION_NAMES[hunch]
        var remark:String=host._tr(words[0],words[1])+" ?"
        item.accessibility_description=remark
        var pencil:=UI.label(sheet,remark,Rect2(53,17,262,41),20,Color("503228"))
        pencil.name="PlaceInPencil"
        pencil.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        pencil.add_theme_font_override("font",HAND)
        pencil.mouse_filter=MOUSE_FILTER_IGNORE

func _live()->bool:
    return not switching and is_inside_tree() and host.modal==page and host.campaign.journey.token()==token

func _accept(_point:Vector2,data:Variant)->bool:
    return _live() and data is Transfer.Source and data.station==self

func _on_caption(point:Vector2,data:Variant)->void:
    if is_instance_valid(map._caption_target):
        _drop(point,data,String(map._caption_target.name).trim_prefix("Map_"))

func _drop(point:Vector2,data:Variant,place:String)->void:
    if not _accept(point,data) or not map.DESTINATION_NAMES.has(place):return
    _choose(int(data.get_meta("number")),place)

func _choose(index:int,place:String)->void:
    if not _live():return
    var journey=host.campaign.journey
    if not journey.sort_unsigned(index,place):
        host._show_save_problem(host.campaign.localized_error(journey.last_error))
        return
    switching=true
    host.sound.play("paper")
    # Never destroy drag data while a drop is still being dispatched.
    _refresh.call_deferred(index)

func _refresh(index:int)->void:
    if host.modal!=page:return
    host.campaign.mount()
    rebuild.call()
    if is_instance_valid(host.modal):
        var picked:=host.modal.find_child("MapEnvelope%d"%index,true,false) as Button
        if picked:picked.grab_focus.call_deferred()

func _lift(face:Control,y:float)->void:
    if not face.is_inside_tree():return
    var last:Tween=face.get_meta("lift") if face.has_meta("lift") else null
    if last and last.is_valid():last.kill()
    var motion:=face.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_property(face,"position:y",y,.11)
    face.set_meta("lift",motion)

func _process(_delta:float)->void:
    if not in_hand or not _live():return
    var viewport:=get_viewport()
    var hit:=viewport.gui_get_hovered_control()
    var landmark:Button
    if is_instance_valid(hit):
        if hit.get_parent()==map and String(hit.name).begins_with("Map_"):landmark=hit as Button
        elif hit==map._name_hit:landmark=map._caption_target
        elif hit==map._postal_hit:landmark=map.get_node_or_null("Map_post_office") as Button
    if landmark==hovered:return
    _clear_trial()
    if landmark==null:return
    # Pencil follows the current drop target, including an incorrect guess.
    # Only the map itself draws the continuous stroke after a successful save.
    hovered=landmark
    trial=Line2D.new()
    trial.name="PencilTrial"
    trial.default_color=Color("704536cc")
    trial.width=3.0
    trial.antialiased=true
    trial.begin_cap_mode=Line2D.LINE_CAP_ROUND
    trial.end_cap_mode=Line2D.LINE_CAP_ROUND
    var box:=landmark.get_rect().grow(6)
    for i in 33:
        var a:=lerpf(.06,PI-.05,float(i)/32)
        trial.add_point(box.get_center()+Vector2.from_angle(a)*box.size*.5)
    map.add_child(trial)

func _clear_trial()->void:
    if is_instance_valid(trial):
        trial.hide()
        trial.queue_free()
    trial=null
    hovered=null

func _notification(what:int)->void:
    if what==NOTIFICATION_DRAG_END and in_hand:
        in_hand=false
        set_process(false)
        _clear_trial()

func _input(event:InputEvent)->void:
    if not _live():return
    var right:bool=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT
    if not (right or event.is_action_pressed("ui_cancel")):return
    var viewport:=get_viewport()
    if in_hand and viewport.gui_is_dragging():
        viewport.gui_cancel_drag()
        viewport.set_input_as_handled()
    elif page.get_meta("pinning_hunch",false):
        page.get_node("MapHunch").pressed.emit()
        viewport.set_input_as_handled()

func before_travel(place:String)->bool:
    if not _live():return false
    var journey=host.campaign.journey
    if token=="anonymous:0" or host.campaign.current_hunch()==place:return true
    # The player's mark, never the solution, decides which piece comes along.
    var matching:Array[int]=[]
    for idx in journey.unsigned_remaining():
        if journey.state.events.anonymous.work.get(str(idx),{}).get("hypothesis","")==place:
            matching.append(idx)
    if matching.size()!=1:return true
    if not journey.sort_unsigned(matching[0]):
        host._show_save_problem(host.campaign.localized_error(journey.last_error))
        return false
    host.campaign.mount()
    return true
