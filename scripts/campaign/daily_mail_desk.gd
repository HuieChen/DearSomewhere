extends Control
## Incoming mail and the inspection camera both look down at the actual post-office counter.
const UI = preload("res://scripts/ui/paper_ui.gd")
const AuthoredMail = preload("res://scripts/campaign/authored_mail.gd")
const Loupe = preload("res://scripts/ui/inspection_loupe.gd")
const COUNTER = preload("res://assets/authoring/postal_sorting_20261208/sorting_counter_closeup.png")
const CounterProjection = preload("res://scripts/campaign/counter_projection.gd")
const INK := Color("fff0cf")
const LOUPE_REST := Rect2(Vector2(1230, 194), Loupe.DESK_SIZE)
const MAIL_SURFACE := Rect2(94, 187, 1412, 542)
const SLOT_DEPTH := [720,752,722,755]
const SLOT_YAW := [-.085,.058,-.043,.091]
const BATCHES := [
    ["mayor","offer"],
    ["returned_mayor","cat_letter","food_application"],
    ["war_letter","cici_forward","blank"],
    ["old_quarrel","visible","solmere"],
    ["music_home"]
]
# Only the marks visible from the outside are written on the unstamped pile.
const LABELS := {
    "mayor":["回执附后","Receipt enclosed"],
    "offer":["红色广告单","Red flyer"], "returned_mayor":["退回件","Returned"],
    "cat_letter":["豆包家收","For Doubao’s family"], "food_application":["食物申请","Food request"],
    "war_letter":["艾琳寄","From Irene"], "cici_forward":["再次转递","Forward again"],
    "blank":["",""],
    "old_quarrel":["旧退件","Undelivered"], "visible":["Visible","Visible"],
    "solmere":["致 Solmere","To Solmere"],"music_home":["音乐贺卡","Musical card"]
}
var controller:Node
var small:=false
var lifting:=false
var _keyboard_pickup_available_at:=0
var _room_day:=0
var _room_language:=""
var _working_token:=""
var _address_dust:Array[float]=[]
var _address_trail:=""

class DeskLetter extends Button:
    var face:Control
    var shadow:Control
    var hover_motion:Tween
    var picked_up:=false
    var footprint:=PackedVector2Array()
    var counter:Button

    func _has_point(point:Vector2)->bool:
        if footprint.is_empty():return Rect2(Vector2.ZERO,size).has_point(point)
        return Geometry2D.is_point_in_polygon(point,footprint)

    func track_contact(front:Control,cast:Control)->void:
        face=front
        shadow=cast
        for change:Signal in [mouse_entered,mouse_exited,focus_entered,focus_exited,button_down,button_up]:
            change.connect(rest_pose)
        get_window().focus_exited.connect(_put_down)

    # The wood leads to a physical object. Let that object respond to
    # pointer and keyboard focus instead of tinting the entire hit area.
    func follow_counter(table:Button)->void:
        if counter==table:return
        if is_instance_valid(counter):
            for change:Signal in _table_signals(counter):change.disconnect(rest_pose)
        counter=table
        if is_instance_valid(counter):
            for change:Signal in _table_signals(counter):change.connect(rest_pose)

    func _table_signals(table:Button)->Array:
        return [table.mouse_entered,table.mouse_exited,table.focus_entered,table.focus_exited,table.button_down,table.button_up]

    func _put_down()->void:
        if picked_up:return
        if hover_motion:hover_motion.kill()
        face.position.y=0.0
        shadow.position=Vector2(2,4)
        shadow.modulate.a=.31

    func rest_pose()->void:
        if picked_up:return
        if hover_motion: hover_motion.kill()
        var pressed_now:=get_draw_mode() in [DRAW_PRESSED,DRAW_HOVER_PRESSED]
        var indicated:=is_instance_valid(counter) and (counter.has_focus(true) or counter.is_hovered())
        var raised:=(indicated or has_focus(true) or is_hovered()) and not pressed_now and not disabled
        var offset:=-8.0 if raised else (1.0 if pressed_now else 0.0)
        var depth:=Vector2(4,9) if raised else (Vector2(1,2) if pressed_now else Vector2(2,4))
        var duration:=.065 if pressed_now else .13
        hover_motion=create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        hover_motion.tween_property(face,"position:y",offset,duration)
        hover_motion.tween_property(shadow,"position",depth,duration)
        hover_motion.tween_property(shadow,"modulate:a",.21 if raised else .31,duration)

static func counter(parent:Control,minute:int)->void:
    var wood := TextureRect.new()
    wood.name = "PostalCounter"
    wood.texture = COUNTER
    wood.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    wood.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    wood.mouse_filter = Control.MOUSE_FILTER_IGNORE
    UI.place(wood,parent,Rect2(0,0,1600,900))
    preload("res://scripts/rebuild/room_light.gd").attach(wood,"sorting_counter",minute)

static func bare(button:Button)->Button:
    var empty := StyleBoxEmpty.new()
    for state:String in ["normal","pressed","hover","hover_pressed","disabled"]:
        button.add_theme_stylebox_override(state,empty)
    for state:String in ["font_color","font_focus_color"]:
        button.add_theme_color_override(state,INK)
    for state:String in ["font_hover_color","font_pressed_color","font_hover_pressed_color"]:
        button.add_theme_color_override(state,Color("ffdaa1"))
    button.add_theme_color_override("font_disabled_color",Color("ad917b"))
    button.add_theme_color_override("font_outline_color",Color("513425"))
    button.add_theme_constant_override("outline_size",3)
    button.add_theme_stylebox_override("focus",UI.ink_focus(Color("fff0d72c")))
    return button

# Only the unopened faces. Content, dust, handwriting and hit areas are
# still composed by the actual desk using the current save and language.
static func morning_art(day:int)->Array[String]:
    var paths:Array[String]=[]
    if day<2 or day>BATCHES.size():return paths
    for id:String in BATCHES[day-1]:
        var role:=AuthoredMail.sealed_for(id)
        if role=="music_folded":continue # Preloaded moving card cover.
        var entry:Dictionary=AuthoredMail.CATALOG.data[role]
        var path:=AuthoredMail.ROOT+str(entry.get("cutout",entry.file))
        if path not in paths:paths.append(path)
    return paths

func _remaining(batch:Array)->Array[String]:
    var pending:Array[String]=[]
    for id:String in batch:
        var state:Dictionary=controller.journey.state.events[id]
        if not state.done and not state.get("collected",false) and int(state.step)==0:
            pending.append(id)
    return pending

# An underway item can be examined by touching the wood. Show that very
# item on both views without putting a second collectible into the batch.
func _work_on_counter()->String:
    if not controller._morning_seen() or controller._awaiting_pickup():return ""
    var step:Dictionary=controller.journey.current_step()
    if step.get("place")!="post_office":return ""
    if step.get("kind")=="inspect" or controller.reads_at_counter() or not controller.counter_work_label().is_empty():
        return controller.journey.token()
    return ""

# The far view uses fixed batch slots. Keep the projected paper and glass
# where they are. Rebuild on a different batch, a restored item or new ink.
func refresh_room_pile()->bool:
    if not small or not has_node("CounterMagnifier") or _room_day!=controller.journey.state.day:return false
    if _room_language!=controller.host.preferences.values.language:return false
    var batch:Array=BATCHES[_room_day-1]
    var pending:=_remaining(batch)
    var next:=_work_on_counter()
    if "mayor" in pending or next=="mayor:0":
        const Dust=preload("res://scripts/campaign/mail_dust.gd")
        if _address_dust!=Dust.saved_coverage(controller.journey,"mayor"):return false
        if _address_trail!=Dust.saved_trail(controller.journey):return false
    for id:String in pending:
        if not has_node("DeskLetter_"+id):return false
    # A newly collected, unchanged envelope still lies in its painted slot.
    # Transfer the wood's focus and click route instead of baking the entire
    # pile into new viewports in the frame which opens the full-size sheet.
    if (_working_token=="portfolio:1" and next=="portfolio:2") or (_working_token=="dog_gift:2" and next=="dog_gift:3"):
        # The lid goes onto the same box. Its remote view, label and hit
        # area are unchanged. Keep the other envelopes and their projections.
        if not has_node("CounterWork_"+next.get_slice(":",0)):return false
        _working_token=next
    elif _working_token!=next and _working_token.begins_with("old_quarrel:") and next.begins_with("old_quarrel:"):
        # Pulling out the letter and striking words change the open desk only.
        var letter:=get_node_or_null("CounterWork_old_quarrel") as DeskLetter
        if letter==null:return false
        var caption:String=controller.counter_work_label()
        letter.accessibility_name=caption if not caption.is_empty() else LABELS.old_quarrel[int(_room_language=="en")]
        _working_token=next
    elif next.is_empty() and not _working_token.is_empty():
        var id:=_working_token.get_slice(":",0)
        # The outgoing gift takes a temporary slot beside the music card.
        # The card can also be in the bag already. Only remove the box once
        # the dispatch has been committed and there is no new desk action.
        var gift:=_room_day==5 and _working_token=="dog_gift:3"
        # Maya's reply replaces the already collected return in its slot.
        # The remaining two letters have not moved and still own their ink.
        var reply:=_room_day==4 and _working_token=="maya_private:1" and pending.size()<batch.size()
        if (id not in batch and not gift and not reply) or id in pending:return false
        var letter:=get_node_or_null("CounterWork_"+id) as DeskLetter
        if letter==null:return false
        if gift and not pending.is_empty():
            if pending!=["music_home"] or batch!=["music_home"]:return false
            var card:=get_node_or_null("DeskLetter_music_home") as DeskLetter
            if card==null or card.picked_up:return false
            var size_on_wood:=AuthoredMail.envelope_size(AuthoredMail.sealed_for("music_home"))
            card.footprint=CounterProjection.reposition(card,size_on_wood,Vector2(726,SLOT_DEPTH[0]),SLOT_YAW[0])
            card.rest_pose()
        letter.follow_counter(null)
        remove_child(letter)
        letter.queue_free()
        _working_token=""
        var glass:DeskLetter=$CounterMagnifier
        glass.follow_counter($ApproachSortingTable)
        glass.rest_pose()
    elif _working_token!=next:
        var id:=next.get_slice(":",0)
        if not _working_token.is_empty() or id not in batch or id in pending:return false
        # The dusty envelope is reusable only while its coverage and trail match above.
        var letter:=get_node_or_null("DeskLetter_"+id) as DeskLetter
        if letter==null:return false
        var caption:String=controller.counter_work_label()
        if not caption.is_empty():letter.accessibility_name=caption
        _working_token=next
        letter.name="CounterWork_"+id
        var glass:DeskLetter=$CounterMagnifier
        glass.follow_counter(null)
        letter.follow_counter($ApproachSortingTable)
        glass.rest_pose()
        letter.rest_pose()
    for id:String in batch:
        if id in pending:continue
        var old:=get_node_or_null("DeskLetter_"+id)
        if old!=null:
            remove_child(old)
            old.queue_free()
    return true

# Reserve only the blank render target. No ledger, clue or interaction
# exists until the conversation has been committed. It belongs to this room.
static func reserve_ledger(room:Node,dialogue:Control)->void:
    var tree:=room.get_tree()
    for i in 4:await tree.process_frame
    if not is_instance_valid(room) or not room.is_inside_tree() or room.has_node("ClaimPageTarget"):return
    if not is_instance_valid(dialogue) or not dialogue.is_inside_tree():return
    var target:=CounterProjection.paper_target(AuthoredMail.envelope_size(AuthoredMail.COMMON_SHEET))
    target.name="ClaimPageTarget"
    room.add_child(target)

# Changing languages while staying in the office must also reprint the
# envelopes visible behind Settings. Leave any open letter and save alone.
func refresh_room_language()->void:
    if not small or not is_inside_tree() or _room_language==controller.host.preferences.values.language:return
    var focus:=get_viewport().gui_get_focus_owner()
    var previous:=focus.name if focus!=null and focus.get_parent()==self else &""
    for item in get_children():
        remove_child(item)
        item.queue_free()
    configure(controller,true)
    if previous!=&"" and has_node(NodePath(previous)):
        get_node(NodePath(previous)).grab_focus()

func configure(owner_node:Node,room_view:bool=false,spread_arrival:bool=false)->void:
    controller=owner_node
    small=room_view
    mouse_filter=MOUSE_FILTER_IGNORE if small else MOUSE_FILTER_STOP
    if small:
        var table:=bare(Button.new())
        table.name="ApproachSortingTable"
        # This hit area covers the painted wood, not a paper label.
        table.set_meta("owns_interaction_feedback",true)
        table.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
        table.mouse_default_cursor_shape=CURSOR_POINTING_HAND
        table.accessibility_name=controller.host._tr("走近分信柜台","Approach the sorting counter")
        UI.place(table,self,Rect2(712,641,498,160))
        table.pressed.connect(controller.approach_sorting_counter)
    var day:int=controller.journey.state.day
    var batch:Array=BATCHES[day-1]
    var pending:=_remaining(batch)
    _working_token=_work_on_counter()
    var working_id:=_working_token.get_slice(":",0)
    var slots:=batch.duplicate()
    if not working_id.is_empty():
        if not slots.has(working_id):
            var free:=slots.find_custom(func(id:String)->bool:return not pending.has(id))
            if free<0:slots.append(working_id)
            else:slots[free]=working_id
        if not pending.has(working_id):pending.append(working_id)
    if small:
        _room_day=day
        _room_language=controller.host.preferences.values.language
        if "mayor" in pending:
            const Dust=preload("res://scripts/campaign/mail_dust.gd")
            _address_dust=Dust.saved_coverage(controller.journey,"mayor")
            _address_trail=Dust.saved_trail(controller.journey)
    if small:
        pending.sort_custom(func(a:String,b:String)->bool:return SLOT_DEPTH[slots.find(a)]<SLOT_DEPTH[slots.find(b)])
    # Allocate only the first target in the otherwise empty mount frame.
    # The desk owns it even if the transition is cancelled before drawing.
    var first:SubViewport
    # A returned item may be a box or a claims book. Size it from the
    # actual artwork in _letter, not the original sealed envelope.
    if small and spread_arrival and not pending.is_empty() and pending[0]!=working_id:
        var role:=AuthoredMail.sealed_for(pending[0])
        var print_size:=AuthoredMail.envelope_size(role)
        first=CounterProjection.room_target(controller,slots.find(pending[0]),print_size)
        if first==null:
            first=CounterProjection.paper_target(print_size)
            add_child(first)
    for id:String in pending:
        if spread_arrival:
            # Render the loading sheet between each envelope's texture bake.
            await get_tree().process_frame
        _letter(id,slots.find(id),slots.size(),first,id==working_id)
        first=null
    if spread_arrival:
        await get_tree().process_frame
    if small:
        var tool:=DeskLetter.new()
        tool.name="CounterMagnifier"
        bare(tool)
        tool.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
        add_child(tool)
        tool.mouse_default_cursor_shape=CURSOR_POINTING_HAND
        tool.accessibility_name=controller.host._tr("拿起放大镜","Pick up the magnifier")
        var centre:=Vector2(1126,708)
        CounterProjection.mount_loupe(tool,controller,Loupe.FRAME,Loupe.DESK_SIZE,centre)
        tool.track_contact(tool.get_node("LetterFace"),tool.get_node("ContactShadow"))
        var tool_face:=tool.get_node("LetterFace") as CanvasItem
        tool.focus_entered.connect(func():tool_face.modulate=Color(1.12,1.10,1.02))
        tool.focus_exited.connect(func():tool_face.modulate=Color.WHITE)
        for uv:Vector2 in Loupe.silhouette():
            var offset:Vector2=(uv-Vector2(.5,.5))*Loupe.DESK_SIZE
            tool.footprint.append(CounterProjection.project(offset,centre,0.0)-tool.position)
        tool.pressed.connect(controller.take_counter_loupe)
        var next:=get_node_or_null("CounterWork_"+working_id) as DeskLetter
        if next==null:next=tool
        next.follow_counter(get_node("ApproachSortingTable") as Button)
        return
    var close:=UI.tool_close(self,Vector2(1458,735),request_close)
    close.name="DeskClose"
    close.accessibility_name=controller.host._tr("离开柜台","Leave the counter")
    # Let a newly mounted pile acquire focus without reusing a quick repeat
    # of the key that confirmed the preceding dialogue or opened the desk.
    _keyboard_pickup_available_at=Time.get_ticks_msec()+180

func _input(event:InputEvent)->void:
    if not small and is_visible_in_tree() and event.is_action_pressed("ui_accept",true):
        if event.is_echo() or Time.get_ticks_msec()<_keyboard_pickup_available_at:
            get_viewport().set_input_as_handled()

func _letter(id:String,index:int,total:int,prepared:SubViewport=null,working:=false)->Button:
    var btn:=DeskLetter.new()
    btn.name=("CounterWork_" if working else "DeskLetter_")+id
    btn.flat=true
    bare(btn)
    btn.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    btn.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    var english:bool=controller.host.preferences.values.language=="en"
    var ink:String=LABELS.get(id,["",""])[1 if english else 0]
    btn.accessibility_name=ink if not ink.is_empty() else controller.host._tr("未署名的信","Unmarked envelope")
    var spacing:=minf(160,355.0/maxi(total-1,1)) if small else minf(451.0,1050.0/maxi(total-1,1))
    var x:=(726.0 if small else 800.0)+(index-(total-1)*.5)*spacing
    var role := AuthoredMail.sealed_for(id)
    if role == "cloth_closed":
        btn.accessibility_name=controller.host._tr("布面信封","Cloth envelope")
    var parcel:=working and id in ["dog_gift","portfolio","cover_letter"]
    var ledger:=working and id in ["theo","radio"]
    if working:
        var caption:String=controller.counter_work_label()
        if not caption.is_empty():btn.accessibility_name=caption
        if ledger:role=AuthoredMail.COMMON_SHEET
        elif id=="maya_private":role="thanks_closed"
    var physical_size := Vector2(362,268) if parcel else AuthoredMail.envelope_size(role)
    var w:=physical_size.x
    var h:=physical_size.y
    var y:float=SLOT_DEPTH[index%4] if small else 476.0+[0,36,93,32][index%4]
    UI.place(btn,self,Rect2(x-w*.5,y-h*.5,w,h))
    btn.pivot_offset=Vector2(w,h)*.5
    var yaw:float=SLOT_YAW[index%4]
    if not small:btn.rotation=yaw
    var face:=Control.new()
    face.name="LetterFace"
    face.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(face,btn,Rect2(0,0,w,h))
    btn.set_meta("owns_interaction_feedback",true)
    var shadow:Control
    if parcel:
        var carton:=preload("res://scripts/campaign/gift_parcel.gd").place(face,Rect2(0,0,w,h),1)
        if not small:shadow=carton.duplicate() as Control
    else:
        var paper:=AuthoredMail.place(face,role,Rect2(0,0,w,h),false,english)
        if not small:
            # Reuse the exact cut and material. Do not load and fit a second
            # envelope or copy dust, inspection marks and handwritten labels.
            shadow=paper.duplicate(0) as Control
            UI.place(shadow,btn,Rect2(2,4,w,h))
        if ledger:
            var title:Array=preload("res://scripts/campaign/claim_book.gd").TITLE[id]
            var heading:=UI.label(face,controller.host._tr(title[0],title[1]),Rect2(0,78,w,66),17,Color("49382b"))
            heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
            heading.mouse_filter=Control.MOUSE_FILTER_IGNORE
        if id=="mayor":
            const Dust = preload("res://scripts/campaign/mail_dust.gd")
            Dust.on_carried(paper,controller.journey,id,english)
        if role == "ordinary_closed" and not ink.is_empty():
            var label := UI.label(face,ink,Rect2(83,143,237,48),22,Color("49382b"))
            label.add_theme_font_override("font",preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf"))
    if small:
        if prepared==null and not working:
            prepared=CounterProjection.room_target(controller,index,physical_size)
        if ledger and prepared==null:
            prepared=controller.host.stage.get_node_or_null("ClaimPageTarget") as SubViewport
        btn.footprint=CounterProjection.mount(btn,face,Vector2(x,y),yaw,prepared)
        face=btn.get_node("LetterFace")
        shadow=btn.get_node("ContactShadow")
    else:
        shadow.name="ContactShadow"
        btn.move_child(shadow,0)
        shadow.modulate=Color(.16,.09,.04,.31)
    # Keep focus on the paper itself in both pointer and keyboard navigation.
    btn.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    btn.track_contact(face,shadow)
    btn.pressed.connect(func():
        if lifting or controller.host.busy:return
        if working or (small and _working_token.get_slice(":",0)==id):
            if _work_on_counter()!=_working_token:return
            if small:controller.approach_sorting_counter()
            else:controller.open_current()
            return
        if small:
            if not is_instance_valid(controller.host.modal):controller.approach_sorting_counter(id)
            return
        if not controller._morning_seen():
            controller.open_desk()
            return
        lifting=true
        if id=="war_letter":controller.prepare_irene_stock(btn)
        var home:=btn.position
        var angle:=btn.rotation
        btn.picked_up=true
        if btn.hover_motion:btn.hover_motion.kill()
        btn.z_index=1
        var lift:=create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        lift.tween_property(btn,"position:y",btn.position.y-22.0,.16)
        lift.tween_property(btn,"rotation",0.0,.16)
        lift.tween_property(shadow,"position",Vector2(7,15),.16)
        await lift.finished
        lifting=false
        if not is_inside_tree() or controller.host.modal!=self:return
        await controller.pick_desk_letter(id)
        # A rejected write leaves this very same desk on screen. Restore its
        # original slot immediately so repeated attempts cannot drift upwards.
        if is_inside_tree() and controller.host.modal==self and is_instance_valid(btn):
            btn.position=home
            btn.rotation=angle
            btn.z_index=0
            btn.picked_up=false
            btn.rest_pose())
    if small:btn.focus_mode=Control.FOCUS_NONE
    return btn

func invite(id:String)->void:
    var letter := get_node_or_null("DeskLetter_"+id) as DeskLetter
    if not is_instance_valid(letter) or letter.picked_up or letter.is_hovered() or letter.has_focus():return
    if letter.hover_motion:letter.hover_motion.kill()
    var nudge := create_tween().set_trans(Tween.TRANS_SINE)
    letter.hover_motion = nudge
    nudge.tween_property(letter.face,"position:y",-6.0,.19).set_ease(Tween.EASE_OUT)
    nudge.tween_property(letter.face,"position:y",0.0,.22).set_ease(Tween.EASE_IN_OUT)

func request_close()->void:
    controller.host._close(true)
