extends Control
## A map is a working surface. A drag tests a route, never a delivery.
# Fragmentary outside inscriptions. Witnesses and the Wednesday notice add
# the precise habits only after Anne has actually asked or looked.
const ADDRESS=[
    ["给总替她空出一截的人","For the one who leaves a space for her"],
    ["我又要晚了。还给我留一份吗？","I’ll be late again. Save me some?"],
    ["换桌子那天，一张也别落下。","When you change tables, don’t leave a single one behind."]]
const SLIPS=[
    ["两个人都用布。一块缠着铁栏杆，省得录音时碰响。另一块要摊开了用。",
     "Two use cloth. One wraps a railing to keep it quiet during recordings. The other lays it flat."],
    ["收摊时，一位把东西收进蓝布，另一位却把那一份留在柜台下面。",
     "At closing time one packs things in blue cloth. Another leaves a portion under the counter."],
    ["铺蓝布的那位，周三下午会换个地方。平常坐的那张桌上，兴许留了话。",
     "The one with the blue cloth moves on Wednesdays. There might be word on the usual table."]]

const Transfer=preload("res://scripts/campaign/postal_object_transfer.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Desk=preload("res://scripts/campaign/daily_mail_desk.gd")
const HAND=preload("res://scripts/campaign/envelope_trace.gd").HAND

var host
var map:Control
var page:Control
var token:String
var rebuild:Callable
var switching:=false
var sorting:=false

func configure(game,chart:Control,surface:Control,multiple:bool,refresh:Callable)->void:
    name="WorkingMail"
    mouse_filter=MOUSE_FILTER_IGNORE
    host=game
    map=chart
    page=surface
    token=host.campaign.journey.token()
    rebuild=refresh
    sorting=multiple
    if multiple:
        var remaining:Array=host.campaign.journey.unsigned_remaining()
        for slot in remaining.size():
            _habit(remaining[slot],slot,remaining.size())
    else:
        for child in page.get_children():
            if not child.has_meta("map_mail"):continue
            var source:=_source(0,child.get_rect())
            source.accessibility_name=host._tr("在地图上试放这封信","Place this letter on the map")
            child.reparent(source.get_node("Face"),false)
            child.position=Vector2.ZERO
            source.pressed.connect(func():page.get_node("MapHunch").pressed.emit())
            break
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
    var item:=Transfer.Source.new()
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
    var raise:=func():face.position.y=-6.0
    var rest:=func():
        if not item.has_focus() and not item.is_hovered():face.position.y=0
    item.mouse_entered.connect(raise)
    item.focus_entered.connect(raise)
    item.mouse_exited.connect(rest)
    item.focus_exited.connect(rest)
    item.picked.connect(func():host.sound.play("paper",-6.0))
    return item

func _habit(index:int,slot:int,total:int)->void:
    var journey=host.campaign.journey
    var front:bool=journey.token()=="anonymous:"+str(index)
    var box:=Rect2(58 if front else 34,25+slot*219+(3-total)*104,368,210)
    var item:=_source(index,box)
    var face:Control=item.get_node("Face")
    var sheet:=Mail.place(face,Mail.sealed_for("anonymous"),Rect2(Vector2.ZERO,box.size))
    var paper:=ShaderMaterial.new()
    paper.shader=preload("res://scripts/campaign/claim_envelope.gdshader")
    paper.set_shader_parameter("paper_colour",Color("ffe4b4"))
    sheet.get_child(0).material=paper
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
    if sorting:
        _choose(int(data.get_meta("number")),place)
    elif host.campaign.remember_map_guess(place):
        page.set_meta("pinning_hunch",false)
        page.get_node("MapHunch").text=host._hunch_caption(false)
        map.mark_letter_destination(place)
        host.sound.play("paper")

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
