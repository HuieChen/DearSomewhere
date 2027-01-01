extends Control
## The exposed edge of each sheet remains reachable in the pile.
signal changed(index:int)
signal paper_contact(cue:String)
signal lift_changed(active:bool)
const UI=preload("res://scripts/ui/paper_ui.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const Sheet=preload("res://scripts/campaign/first_letter_sheet.gd")
const PAGE:=Vector2(628,812)
const REST:=Vector2(486,44)
var leaves:Array[Control]=[]
var current:=0
var held:Control
var start:=Vector2.ZERO
var at_rest:=Vector2.ZERO
var grip_offset:=Vector2.ZERO
const REVERSE_TRAVEL:=24.0
var swipe_trail:=0.0
var direction:=0
var motion:Tween
var returning:Control
var documents:Array[RichTextLabel]=[]
var active_document:StringName

const Ink=preload("res://scripts/campaign/letter_ink.gd")
var thin_stack:=false
var _waiting_ink:Dictionary={}
var tucked_edges:=false
var resting:=Rect2(REST,PAGE)
var folios:Array[Label]=[]
var active_folio:StringName=&"PageNumber"
var turn_motion:Tween
var turning_step:=0
var queued_step:=0
var queued_sheet:Control
var landing_drag:=Vector2.ZERO
var page_actions:Array[Control]=[]
var lifted:=false
var scan_layout:Callable
var scroll_origin:=0
var scan_axis:=-1
var scroll_travel:=0

# The folio is printed on the moving sheet. Don't leave its buttons on the wood.
func _lift(active:bool)->void:
    if lifted==active:return
    lifted=active
    lift_changed.emit(active)
    for action in page_actions:
        action.modulate.a=0.0 if active else 1.0
        action.mouse_filter=MOUSE_FILTER_IGNORE if active else MOUSE_FILTER_STOP

func configure(pages:Array,id:String,role:String,english:bool,index:int,document_name:StringName=&"KeptLetterDocument",well:=Rect2(REST,PAGE),period:=0)->void:
    active_document=document_name
    thin_stack=id=="war_letter"
    tucked_edges=id in ["grandmother","last_letter","future_self","maya_truth","visible"]
    mouse_filter=MOUSE_FILTER_IGNORE
    var manuscript:=id in ["maya_truth","future_self"]
    var physical_role:="jo_sheet" if role.is_empty() else role
    for i in pages.size():
        var leaf:=Control.new()
        leaf.name="Leaf_"+str(i)
        add_child(leaf)
        var stock:=Mail.place_reading_sheet(leaf,physical_role,Rect2(Vector2.ZERO,well.size),Mail.letter_tint(id,period if manuscript else i))
        var surface:=leaf.get_child(0) as Control
        surface.position-=stock.position
        if id=="future_self":surface.get_child(0).material=Mail.period_finish(period)
        resting=Rect2(well.position+stock.position,stock.size)
        leaf.size=stock.size
        leaf.pivot_offset=leaf.size*.5
        leaf.mouse_default_cursor_shape=CURSOR_DRAG
        var bounds:=Rect2(Vector2.ZERO,stock.size)
        var shadow:=surface.duplicate() as Control
        leaf.add_child(shadow)
        leaf.move_child(shadow,0)
        shadow.name="PaperShadow"
        shadow.position+=Vector2(2.3,3.5)
        shadow.modulate=Color(.12,.075,.045,.18)
        var box:=bounds.grow_individual(-36,-40,-36,-83) if manuscript else bounds.grow_individual(-32,-35,-32,-69)
        if thin_stack and not english:box=bounds.grow_individual(-24,-24,-22,-56)
        # Only the blank margins of deeper sheets are exposed. Leave
        # the current and adjacent sheets ready even for an immediate drag.
        var copy:=str(pages[i])
        if thin_stack and id=="war_letter" and not english and is_inside_tree() \
                and absi(i-clampi(index,0,pages.size()-1))>1 and copy.to_lower()==copy.to_upper():
            _waiting_ink[i]=copy
            copy=""
        var words:=UI.body(leaf,copy,box,25 if english or thin_stack else 26)
        words.name="LetterText"
        words.mouse_filter=MOUSE_FILTER_IGNORE
        words.scroll_active=false
        words.add_theme_font_override("normal_font",Sheet.EN_HAND if english else Sheet.ZH_HAND)
        words.add_theme_color_override("default_color",Color("423a34"))
        words.add_theme_constant_override("line_separation",1 if thin_stack else 2)
        if id in Ink.WRITERS:Ink.apply(words,leaf,bounds,id,str(pages[i]),english,i)
        else:Ink.set_writer(words,id,english)
        var mark:=Label.new()
        mark.text="%d / %d"%[i+1,pages.size()]
        mark.add_theme_font_override("font",Sheet.EN_HAND)
        mark.add_theme_font_size_override("font_size",23)
        mark.add_theme_color_override("font_color",UI.INK)
        mark.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        mark.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        mark.mouse_filter=MOUSE_FILTER_IGNORE
        UI.place(mark,leaf,Rect2(0,bounds.end.y-58,bounds.size.x,36))
        mark.visible=pages.size()>1
        leaf.accessibility_name=("Sheet %d of %d" if english else "第 %d 张，共 %d 张")%[i+1,pages.size()]
        folios.append(mark)
        documents.append(words)
        leaves.append(leaf)
        leaf.gui_input.connect(_handle.bind(i))
    current=clampi(index,0,leaves.size()-1)
    _arrange()
    if not _waiting_ink.is_empty() and is_inside_tree():_print_beneath()

func _print_sheet(i:int)->void:
    if not _waiting_ink.has(i):return
    documents[i].text=_waiting_ink[i]
    _waiting_ink.erase(i)

func _print_beneath()->void:
    while not _waiting_ink.is_empty():
        await get_tree().process_frame
        if not is_inside_tree() or is_queued_for_deletion():return
        if not _waiting_ink.is_empty():_print_sheet(_waiting_ink.keys()[0])

func configure_scans(scans:Array[ScrollContainer],index:int,layout:Callable)->void:
    # Keep each original scroll container alive so it retains its own offset.
    mouse_filter=MOUSE_FILTER_IGNORE
    scan_layout=layout
    for i in scans.size():
        leaves.append(scans[i])
        scans[i].gui_input.connect(_handle.bind(i))
        scans[i].mouse_default_cursor_shape=CURSOR_DRAG
    current=clampi(index,0,leaves.size()-1)
    _arrange()

func _arrange()->void:
    if scan_layout.is_valid():
        scan_layout.call(current)
        return
    if not _waiting_ink.is_empty():
        for index in range(current-1,current+2):_print_sheet(index)
    var step:=minf(32.0,92.0/maxi(1,leaves.size()-1))
    for i in leaves.size():
        var leaf:=leaves[i]
        var depth:=i-current
        if depth<0:
            # Leave a handhold without covering the photograph or competing with the current text.
            leaf.position=resting.position+Vector2(-resting.size.x*.18+(depth+1)*step,14+(depth+1)*3)
            leaf.rotation=deg_to_rad(-3.0+(depth+1)*.45)
        else:
            leaf.position=resting.position+Vector2(step,-step*.19)*depth
            leaf.rotation=deg_to_rad(minf(3.5,1.15*depth))
        if tucked_edges:
            # Only the unprinted margins of the other two sheets should show.
            var edge:=10.0*depth if depth>=0 else -21.0+(depth+1)*5.0
            leaf.position=resting.position+Vector2(edge,-depth*2.0)
            leaf.rotation=deg_to_rad(depth*.26)
        if thin_stack:
            leaf.position=resting.position+(Vector2(1.6,.55)*depth if depth>=0 else Vector2(-14+depth*1.1,2))
            leaf.rotation=0
        var shadow:=leaf.get_node("PaperShadow") as Control
        var face:=leaf.get_child(1) as Control
        shadow.position=face.position+Vector2(2.0,4.0 if depth==0 else 2.0)
        shadow.modulate=Color(.14,.09,.06,.24 if depth==0 else .15)
        leaf.scale=Vector2.ONE
        leaf.modulate=Color.WHITE.darkened(minf(.11,.038*absf(depth)))
        leaf.mouse_filter=MOUSE_FILTER_STOP if i==current or i==current-1 else MOUSE_FILTER_IGNORE
        leaf.focus_mode=FOCUS_ALL if i==current or i==current-1 else FOCUS_NONE
        documents[i].name=active_document if i==current else &"LetterText"
        folios[i].name=active_folio if i==current else &"PageNumber"
    _stack_in_order()
    leaves[current].grab_focus()

func _stack_in_order()->void:
    # Sibling order governs both painting and pointer hits within this stack.
    for index in current:
        move_child(leaves[index],-1)
    for index in range(leaves.size()-1,current-1,-1):
        move_child(leaves[index],-1)

func _finish_return()->void:
    if motion and motion.is_valid():
        motion.kill()
    if is_instance_valid(returning):
        returning.position=at_rest
        returning=null
        _stack_in_order()
        _lift(false)

func turn(step:int)->void:
    if held!=null:return
    _turn_sheet(step,null)

func _turn_sheet(step:int,dragged:Control)->void:
    if turn_motion and turn_motion.is_running():
        # Remember one change of mind, never accumulate a burst of wheel ticks.
        if queued_sheet!=null:return
        queued_step=signi(step) if step*turning_step<0 else 0
        return
    var next:=clampi(current+step,0,leaves.size()-1)
    if next==current:return
    _finish_return()
    # A rightward pull on the current page slides it off the previous
    # page. Pulling the exposed left edge still moves that actual sheet.
    var moving:=dragged if dragged!=null else leaves[current if step>0 else next]
    var from:=moving.position
    var angle:=moving.rotation
    var revealed:=leaves[next] if moving!=leaves[next] else leaves[current]
    var under_from:=revealed.position
    var under_angle:=revealed.rotation
    turning_step=step
    current=next
    _arrange()
    var landing:=moving.position
    var tilt:=moving.rotation
    var under_to:=revealed.position
    var under_tilt:=revealed.rotation
    move_child(moving,-1)
    _lift(true)
    turn_motion=create_tween()
    var travel:=func(t:float):
        var lift:=sin(PI*t)
        var side:=1.0 if step<0 and moving!=leaves[current] else -1.0
        moving.position=from.lerp(landing,t)+Vector2(side*30,-22)*lift
        moving.rotation=lerpf(angle,tilt,t)+side*.045*lift
        revealed.position=under_from.lerp(under_to,t)
        revealed.rotation=lerpf(under_angle,under_tilt,t)
        # Swap the top sheet once at the crossing. Reordering the entire
        # stack every frame also dirties the hit order of the page controls.
        if t>.58 and get_child(-1)!=leaves[current]:_stack_in_order()
    travel.call(0.0)
    # The printed arrows are inactive while the page is airborne. Land
    # before the next deliberate quarter-second tap, without queuing repeats.
    var duration:=.18 if scan_layout.is_valid() else (.23 if dragged!=null else .21)
    turn_motion.tween_method(travel,0.0,1.0,duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    turn_motion.tween_callback(_stack_in_order)
    turn_motion.tween_callback(_settled)
    changed.emit(current)

func _settled()->void:
    turn_motion=null
    var step:=queued_step
    var sheet:=queued_sheet
    queued_step=0
    queued_sheet=null
    if held!=null:
        # A second press landed before the first sheet did. Start from
        # the incoming sheet's final position, never the departing edge.
        at_rest=held.position
        _lift(false)
        if landing_drag!=Vector2.ZERO:_preview(current,landing_drag)
        return
    if step and is_visible_in_tree() and not is_queued_for_deletion():
        # A rightward swipe moves the sheet in hand to the right. A key
        # press instead brings the preceding sheet up from underneath.
        _turn_sheet(step,sheet)
    else:
        _lift(false)

func _pull_direction(index:int,delta:Vector2)->int:
    if delta.x>0 and current>0:return -1
    if delta.x<0 and index==current and current+1<leaves.size():return 1
    return 0

func _preview(index:int,delta:Vector2)->void:
    if not lifted:paper_contact.emit("paper_touch")
    var side:=_pull_direction(index,delta)
    if not lifted or direction!=side:
        direction=side
        _lift(true)
        _stack_in_order()
        if index==current and side<0:move_child(leaves[current-1],-1)
        if index==current or side!=0:move_child(held,-1)
    # At either end the stack gives a little without exposing a blank desk.
    var dx:=clampf(delta.x,-260,260) if direction else 18.0*tanh(delta.x/95.0)
    var dy:=grip_offset.y+(delta.y-grip_offset.y)*.32
    held.position=at_rest+Vector2(dx,clampf(dy,-26,26))

func _spring_back(card:Control)->void:
    returning=card
    motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_property(card,"position",at_rest,.16)
    motion.tween_callback(func():
        returning=null
        _stack_in_order()
        _lift(false)
        paper_contact.emit("paper_stop"))

# Lock on the first deliberate movement, even when catching a returning sheet.
func _scroll_scan(delta:Vector2,canceled:=false)->bool:
    if not scan_layout.is_valid():return false
    if scan_axis<0:
        if maxf(absf(delta.x),absf(delta.y))<6.0:return false
        scan_axis=delta.abs().max_axis_index()
        if scan_axis==Vector2.AXIS_Y and lifted and turn_motion==null:_spring_back(held)
    if scan_axis!=Vector2.AXIS_Y:return false
    var sheet:=held as ScrollContainer
    # Incremental travel lets a reversal move immediately at either limit,
    # and keeps any wheel movement made while the sheet is held.
    var travel:=roundi(delta.y)
    sheet.scroll_vertical=scroll_origin if canceled else sheet.scroll_vertical+scroll_travel-travel
    scroll_travel=travel
    return true

# Land a queued swipe before Godot picks the target for the next press.
# Changing the outgoing leaf to IGNORE inside gui_input breaks capture
# and drops the corresponding release on both paper and scanned letters.
func _input(event:InputEvent)->void:
    if queued_sheet==null or not event is InputEventMouseButton:return
    if not event.pressed or event.canceled or event.button_index!=MOUSE_BUTTON_LEFT:return
    if not is_visible_in_tree() or not turn_motion or not turn_motion.is_running():return
    for leaf in leaves:
        if leaf.mouse_filter==MOUSE_FILTER_IGNORE:continue
        var point:Vector2=leaf.get_global_transform_with_canvas().affine_inverse()*event.position
        if Rect2(Vector2.ZERO,leaf.size).has_point(point):
            turn_motion.custom_step(1.0)
            return

func _handle(event:InputEvent,index:int)->void:
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if event.canceled and event.pressed:
            _release_grip()
            accept_event()
            return
        if event.pressed:
            grip_offset=Vector2.ZERO
            swipe_trail=0.0
            if turn_motion and turn_motion.is_running():
                # The outgoing page can still be on top under the pointer.
                # Let it land quickly without snapping or dropping a new swipe.
                index=current
                queued_step=0
                queued_sheet=null
                landing_drag=Vector2.ZERO
                turn_motion.set_speed_scale(2.0)
            elif returning==leaves[index]:
                if motion and motion.is_valid():motion.kill()
                grip_offset=returning.position-at_rest
                returning=null
            else:
                _finish_return()
                at_rest=leaves[index].position
                direction=0
            held=leaves[index]
            scan_axis=-1
            scroll_travel=0
            if scan_layout.is_valid():scroll_origin=(held as ScrollContainer).scroll_vertical
            start=get_global_transform().affine_inverse()*event.global_position
        elif held!=null:
            accept_event()
            var gesture:Vector2=get_global_transform().affine_inverse()*event.global_position-start
            if _scroll_scan(gesture,event.canceled):
                held=null
                return
            var delta:=gesture+grip_offset
            direction=_pull_direction(leaves.find(held),delta)
            var card:=held
            held=null
            var horizontal:=absf(gesture.x)>maxf(4.0,absf(gesture.y))
            # A new grip keeps the paper's offset, not the previous turn's intent.
            # Both the hand and its last deliberate movement must lead
            # away from rest. Tiny changes on release don't undo a turn.
            var pulling_out:=gesture.x*delta.x>0.0 and (gesture.x-swipe_trail)*delta.x>0.0
            var commit:bool=not event.canceled and horizontal and pulling_out and direction!=0 and absf(delta.x)>77
            if turn_motion!=null:
                # Only a complete second swipe may request one more page.
                # A tap, cancellation or push back leaves the first turn alone.
                queued_step=direction if commit else 0
                queued_sheet=card if commit else null
            elif commit:
                _turn_sheet(direction,card)
            elif not lifted:
                return
            else:
                _spring_back(card)
            return
        accept_event()
    elif event is InputEventMouseMotion and held!=null:
        if not (event.button_mask&MOUSE_BUTTON_MASK_LEFT):
            _release_grip()
            accept_event()
            return
        var delta:Vector2=get_global_transform().affine_inverse()*event.global_position-start
        if _scroll_scan(delta):
            accept_event()
            return
        if scan_layout.is_valid():
            if scan_axis<0:return
        elif not lifted and absf(delta.x)<maxf(4.0,absf(delta.y)):return
        swipe_trail=clampf(swipe_trail,delta.x-REVERSE_TRAVEL,delta.x+REVERSE_TRAVEL)
        if turn_motion!=null:
            landing_drag=delta if absf(delta.x)>maxf(4.0,absf(delta.y)) else Vector2.ZERO
            if landing_drag!=Vector2.ZERO:turn_motion.set_speed_scale(4.0)
        else:
            _preview(leaves.find(held),delta+grip_offset)
        accept_event()
    elif event.is_action_pressed("ui_accept") and not event.is_echo():
        accept_event()
        turn(1 if index==current else -1)

func _release_grip()->void:
    if held==null:return
    if scan_axis==Vector2.AXIS_Y:_scroll_scan(Vector2.ZERO,true)
    if turn_motion!=null:
        held=null
        return
    _finish_return()
    held.position=at_rest
    held=null
    grip_offset=Vector2.ZERO
    direction=0
    _lift(false)
    _arrange()

func _notification(what:int)->void:
    if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
        queued_step=0
        queued_sheet=null
        _release_grip()


static func paginate_stock(parent:Control, paragraphs:Array, id:String, role:String, well:Rect2, en:bool)->Array:
    var specimen:=Control.new()
    parent.add_child(specimen)
    var paper:=Mail.place_reading_sheet(specimen,role,Rect2(Vector2.ZERO,well.size))
    var manuscript:=id in ["maya_truth","future_self"]
    var box:=paper.grow_individual(-36,-40,-36,-83) if manuscript else paper.grow_individual(-32,-35,-32,-69)
    var measure:=UI.body(specimen,"",box,25 if en else 26)
    measure.add_theme_font_override("normal_font",Sheet.EN_HAND if en else Sheet.ZH_HAND)
    Ink.set_writer(measure,id,en)
    measure.add_theme_constant_override("line_separation",2)
    # On Jo's last draft the sentence addressed to the reader belongs
    # with the answer. Keep the two paragraphs intact across page breaks.
    var source:=paragraphs
    if id=="future_self" and en and paragraphs.size()>=8 and str(paragraphs[-8]).begins_with("If you’re reading this"):
        source=paragraphs.duplicate()
        source[-8]=str(source[-8])+"\n\n"+str(source[-7])
        source.remove_at(source.size()-7)
    var result:=paginate(measure,source)
    specimen.free()
    return result

# Measure on the very same RichTextLabel that draws the ink. Paragraphs are
# indivisible here; even the longest supplied paragraph fits on a fresh leaf.
static func paginate(document:RichTextLabel,paragraphs:Array)->Array:
    var groups:Array[String]=[]
    for item:String in paragraphs:
        if item in ["Jo","7月26日","艾琳"] and not groups.is_empty():groups[-1]+="\n\n"+item
        else:groups.append(item)
    # Each group starts on its own line on a fixed-width page. Shape it only
    # once. Measure the blank line with the actual font, including its leading.
    var count:=groups.size()
    if count<=1:return groups
    var heights:=PackedInt32Array()
    for group in groups:
        document.text=group
        heights.append(document.get_content_height())
    document.text=groups[0]+"\n\n"+groups[1]
    var spacing:=document.get_content_height()-heights[0]-heights[1]
    var costs:=PackedFloat64Array()
    costs.resize(count+1)
    costs.fill(INF)
    costs[count]=0
    var ends:=PackedInt32Array()
    ends.resize(count)
    for start in range(count-1,-1,-1):
        var height:=0
        for end in range(start+1,count+1):
            if end>start+1:height+=spacing
            height+=heights[end-1]
            if height>document.size.y-5 and end>start+1:break
            var cost:=pow(height/document.size.y-.84,2)+costs[end]
            if cost<costs[start]:
                costs[start]=cost
                ends[start]=end
    var result:Array=[]
    var start:=0
    while start<count:
        var end:=ends[start]
        result.append("\n\n".join(groups.slice(start,end)))
        start=end
    return result
