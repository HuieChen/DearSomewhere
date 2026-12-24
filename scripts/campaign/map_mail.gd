extends Control
## A map is a working surface. A drag tests a route, never a delivery.
# Desk notes are keyed to the postal reference, never written on the flap.
const SLIPS=[
    ["01　傍晚送。收件人带望远镜，在栏杆旁。", "01   Evening delivery. Look for the person with binoculars by the railing."],
    ["02　收摊前送到取餐口。柜台下层有预留餐。", "02   Deliver to the pickup window before closing. Reserved meals on the bottom shelf."],
    ["03　周三下午不在店内。蓝布摊位，地点待查。", "03   Away from the shop on Wednesday afternoons. Blue tablecloth. Verify stall location."]]

const Trail=preload("res://scripts/campaign/letter_trail.gd")
const Held=preload("res://scripts/campaign/held_post.gd")
const Transfer=preload("res://scripts/campaign/postal_object_transfer.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Desk=preload("res://scripts/campaign/daily_mail_desk.gd")
const HAND=preload("res://scripts/campaign/envelope_trace.gd").HAND

class MapLetter extends Transfer.Source:
    func _can_drop_data(_at:Vector2,data:Variant)->bool:
        return data is MapLetter and data.station==station and station._can_exchange(data,self)

    func _drop_data(at:Vector2,data:Variant)->void:
        if _can_drop_data(at,data):station._exchange(data,self)

    func _get_drag_data(at:Vector2)->Variant:
        if not station._live():return null
        grip=at
        Held.lift(self,at,true)
        picked.emit()
        return self

var host
var map:Control
var page:Control
var token:String
var rebuild:Callable
var switching:=false
var lifted:Button
var hovered:Button
var drop_targets:Dictionary={}
var in_hand:=false
var preview_target:Button
var carried:Button
var voice:=Trail.LandmarkVoice.new()

func configure(game,chart:Control,surface:Control,refresh:Callable)->void:
    name="WorkingMail"
    mouse_filter=MOUSE_FILTER_IGNORE
    set_process(false)
    host=game
    add_child(voice)
    voice.bus=host.sound.SFX_BUS
    map=chart
    map.spread_mail=true
    page=surface
    token=host.campaign.journey.token()
    rebuild=refresh
    var remaining:Array=host.campaign.journey.unsigned_remaining()
    for slot in remaining.size():
        _habit(remaining[slot],slot,remaining.size())
    for item in map.get_children():
        if not item is Button:continue
        if String(item.name).begins_with("Map_"):
            _bind_drop(item,item)
        elif String(item.name).begins_with("Pet_"):
            # The bookshop cat and fountain dog keep their own click sounds.
            # A letter held over one belongs to the building beneath it.
            _bind_drop(item,map._hotspot_at(item.get_global_rect().get_center()))
    _bind_captions.call_deferred()

func _bind_drop(hit:Button,landmark:Button)->void:
    if not is_instance_valid(landmark):return
    drop_targets[hit]=landmark
    hit.set_drag_forwarding(Callable(),_accept,_drop.bind(String(landmark.name).trim_prefix("Map_")))

func _bind_captions()->void:
    if not _live():return
    if is_instance_valid(map._name_hit):
        map._name_hit.set_drag_forwarding(Callable(),_accept,_on_caption)
    if is_instance_valid(map._postal_hit):
        _bind_drop(map._postal_hit,map.get_node("Map_post_office"))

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
    var raise:=func():
        if lifted!=item:_lift(face,-6.0)
    var rest:=func():
        if lifted!=item and not item.has_focus() and not item.is_hovered():_lift(face,0.0)
    item.mouse_entered.connect(raise)
    item.focus_entered.connect(raise)
    item.mouse_exited.connect(rest)
    item.focus_exited.connect(rest)
    item.picked.connect(func():
        host.sound.play("paper",-6.0)
        _put_down()
        carried=item
        in_hand=true
        set_process(true))
    return item

static func tint_outside(sheet:Control)->void:
    var paper:=ShaderMaterial.new()
    paper.shader=preload("res://scripts/campaign/claim_envelope.gdshader")
    paper.set_shader_parameter("paper_colour",Color("ffe4b4"))
    sheet.get_child(0).material=paper

# Use the same paper coordinates at the desk, on the map and during handoff.
# The small red file number stays distinct from the player's pencil mark.
static func address_outside(sheet:Control,index:int,address:String,on_map:=false)->void:
    var native:=Mail.envelope_size(Mail.sealed_for("anonymous"))
    var ratio:=minf(sheet.size.x/native.x,sheet.size.y/native.y)
    var offset:=(sheet.size-native*ratio)*.5
    var ref:=UI.label(sheet,"",Rect2(offset+Vector2(68,98)*ratio,Vector2(54,40)),22,Color("884732"))
    ref.name="SortingNumber"
    ref.text="%02d"%index
    ref.scale=Vector2.ONE*ratio
    ref.mouse_filter=MOUSE_FILTER_IGNORE
    var ink:=UI.label(sheet,"",Rect2(offset+Vector2(49,146)*ratio,Vector2(318,70)),23,Color("342418"))
    ink.name="Habit" if on_map else "OutsideAddress"
    ink.scale=Vector2.ONE*ratio
    ink.add_theme_font_override("font",HAND)
    ink.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    ink.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    ink.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    ink.mouse_filter=MOUSE_FILTER_IGNORE
    ink.text=address

func _habit(index:int,slot:int,total:int)->void:
    var journey=host.campaign.journey
    var front:bool=journey.token()=="anonymous:"+str(index)
    var box:=Rect2(58 if front else 34,25+slot*219+(3-total)*104,368,210)
    var item:=_source(index,box)
    var face:Control=item.get_node("Face")
    var sheet:=Mail.place(face,Mail.sealed_for("anonymous"),Rect2(Vector2.ZERO,box.size))
    tint_outside(sheet)
    var address:Array=journey.event("anonymous").steps[index].outside
    item.accessibility_name=host._tr(address[0],address[1])
    address_outside(sheet,index,item.accessibility_name,true)
    var hunch:String=journey.state.events.anonymous.work.get(str(index),{}).get("hypothesis","")
    _pencil(sheet,item,hunch)
    item.pressed.connect(func():
        if not _live():return
        if lifted:
            var previous:=lifted
            _put_down()
            if previous==item:return
            if _can_exchange(previous,item):
                _exchange(previous,item)
                return
        if front:
            lifted=item
            _lift(face,-18.0)
            host.sound.play("letter_lift")
        else:_choose(index,""))

func _put_down()->void:
    if not lifted:return
    _lift(lifted.get_node("Face"),0.0)
    lifted=null

func _guess(letter:Button)->String:
    if not is_instance_valid(letter):return ""
    var work:Dictionary=host.campaign.journey.state.events.anonymous.work
    return work.get(str(letter.get_meta("number")),{}).get("hypothesis","")

func _can_exchange(a:Button,b:Button)->bool:
    if not _live() or not is_instance_valid(a) or not is_instance_valid(b) or a==b:return false
    var left:=_guess(a)
    var right:=_guess(b)
    return left!=right and map.DESTINATION_NAMES.has(left) and map.DESTINATION_NAMES.has(right)

func _exchange(a:Button,b:Button)->void:
    _preview_exchange(null)
    if not _can_exchange(a,b):return
    if not host.campaign.journey.exchange_unsigned_guesses(a.get_meta("number"),b.get_meta("number")):
        host._show_save_problem(host.campaign.localized_error(host.campaign.journey.last_error))
        return
    for item:Button in [a,b]:
        _pencil(item.get_node("Face").get_child(0),item,_guess(item))
    host.sound.play("letter_slide")

# Show the proposed exchange in the original handwriting. Until release,
# only the visible ink changes; no notes, guesses or selection are saved.
func _preview_exchange(target:Button)->void:
    if target==preview_target:return
    var grip:=get_node_or_null("HeldPost")
    var held_ink:=grip.find_child("PlaceInPencil",true,false) as Label if grip else null
    if is_instance_valid(preview_target):
        var old_ink:=preview_target.find_child("PlaceInPencil",true,false) as Label
        if old_ink:old_ink.text=preview_target.accessibility_description
        if held_ink and is_instance_valid(carried):held_ink.text=carried.accessibility_description
    preview_target=target
    if target==null:return
    var ink:=target.find_child("PlaceInPencil",true,false) as Label
    if ink:ink.text=carried.accessibility_description
    if held_ink:held_ink.text=target.accessibility_description

func _pencil(sheet:Control,item:Button,hunch:String)->void:
    var old:=sheet.get_node_or_null("PlaceInPencil")
    if old:
        sheet.remove_child(old)
        old.queue_free()
    item.accessibility_description=""
    if map.DESTINATION_NAMES.has(hunch):
        var words:Array=map.DESTINATION_NAMES[hunch]
        var remark:String=host._tr(words[0]+"？",words[1]+"?")
        item.accessibility_description=remark
        var pencil:=UI.label(sheet,remark,Rect2(53,17,262,41),20,Color("394748"))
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
    var index:=int(data.get_meta("number"))
    if token=="anonymous:"+str(index):
        # Revising the same letter should not close the map, lose the
        # witness page, or rebuild the room under the player's pointer.
        if _guess(data)==place:
            host.sound.play("paper_touch")
        else:
            _revise(data,place)
        return
    _choose(index,place)

func _revise(item:Button,destination:String)->void:
    if not host.campaign.remember_map_guess(destination):return
    var sheet:Control=item.get_node("Face").get_child(0)
    _pencil(sheet,item,destination)
    var note:=sheet.get_node_or_null("PlaceInPencil") as Label
    if note:
        note.visible_ratio=0.0
        note.create_tween().tween_property(note,"visible_ratio",1.0,.18)
    host.sound.play("letter_return" if destination.is_empty() else "note_write")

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
    # Returning to page one on every pencil stroke loses the comparison.
    # Restore by exact text: another envelope may have different witnesses.
    var reading:=page.get_node_or_null("MapSourcePaper/MapLetterLead") as Label
    var words:=reading.text if reading else ""
    host.campaign.mount()
    rebuild.call()
    if is_instance_valid(host.modal):
        var next:Control=host.modal.find_child("WorkingMail",true,false)
        if next and not words.is_empty():
            var prior:int=next.map._sources.find(words)
            if prior>=0:next.map.turn_source(prior-next.map._source_index)
        var picked:=host.modal.find_child("MapEnvelope%d"%index,true,false) as Button
        if picked:picked.grab_focus.call_deferred()

func _lift(face:Control,y:float)->void:
    if not face.is_inside_tree():return
    var last:Tween=face.get_meta("lift") if face.has_meta("lift") else null
    if last and last.is_valid():last.kill()
    var motion:=face.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_property(face,"position:y",y,.11)
    face.set_meta("lift",motion)

# Keep the input point on the building. Only the paper in Anne's hand
# yields to a name strip, including when the pointer is over the strip.
func _clear_sightline(landmark:Button)->void:
    var grip:=get_node_or_null("HeldPost") as Held
    if grip==null or not grip.is_visible_in_tree():return
    grip.exchange_with=preview_target.get_global_rect() if is_instance_valid(preview_target) else Rect2()
    var caption:Control=map._caption
    if landmark and landmark.name==&"Map_post_office":caption=map._postal_hit
    grip.clear_caption=caption.get_global_rect() if is_instance_valid(caption) and caption.modulate.a>.1 else Rect2()

func _process(delta:float)->void:
    if not in_hand or not _live():return
    var viewport:=get_viewport()
    var hit:=viewport.gui_get_hovered_control()
    var target:=hit as MapLetter
    _preview_exchange(target if _can_exchange(carried,target) else null)
    var landmark:Button=drop_targets.get(hit)
    if hit!=null and hit==map._name_hit:landmark=map._caption_target
    voice.sample(host.sound,String(landmark.name).trim_prefix("Map_") if landmark else "",delta)
    _clear_sightline(landmark)
    hovered=landmark

func _notification(what:int)->void:
    if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
        _put_down()
        if in_hand and get_viewport().gui_is_dragging():get_viewport().gui_cancel_drag()
    if what==NOTIFICATION_DRAG_END and in_hand:
        _preview_exchange(null)
        carried=null
        voice.finish()
        in_hand=false
        set_process(false)
        hovered=null

func _input(event:InputEvent)->void:
    if not _live():return
    var right:bool=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT
    var interrupted:bool=event is InputEventMouseButton and event.canceled and event.button_index==MOUSE_BUTTON_LEFT
    if not (interrupted or right or event.is_action_pressed("ui_cancel")):return
    var viewport:=get_viewport()
    if in_hand and viewport.gui_is_dragging():
        viewport.gui_cancel_drag()
        viewport.set_input_as_handled()
    elif lifted:
        _put_down()
        viewport.set_input_as_handled()

func before_travel(place:String)->bool:
    if not _live():return false
    var journey=host.campaign.journey
    # The active envelope is also the keyboard alternative to dragging.
    # Only its handwritten destination changes. The town map stays clear.
    if lifted:
        var item:=lifted
        _put_down()
        var next:="" if _guess(item)==place else place
        _revise(item,next)
        return false
    if token=="anonymous:0" or host.campaign.current_hunch()==place:return true
    # The destination on the envelope, never the solution, decides which piece comes along.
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
