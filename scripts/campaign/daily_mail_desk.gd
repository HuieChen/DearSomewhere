extends Control
## Incoming mail and the inspection camera both look down at the actual post-office counter.
const UI = preload("res://scripts/ui/paper_ui.gd")
const AuthoredMail = preload("res://scripts/campaign/authored_mail.gd")
const Loupe = preload("res://scripts/ui/inspection_loupe.gd")
const Art = preload("res://scripts/campaign/campaign_art.gd")
const COUNTER = preload("res://assets/authoring/postal_sorting_20261208/sorting_counter_closeup.png")
const FirstSeal = preload("res://scripts/campaign/first_letter_seal.gd")
const CounterProjection = preload("res://scripts/campaign/counter_projection.gd")
const INK := Color("fff0cf")
const LOUPE_REST := Rect2(Vector2(1230, 194), Loupe.DESK_SIZE)
const MAIL_SURFACE := Rect2(94, 187, 1412, 542)
const SLOT_DEPTH := [720,752,722,755]
const BATCHES := [
    ["grandmother","mayor","offer"],
    ["returned_mayor","cat_letter","food_application"],
    ["war_letter","cici_forward","blank"],
    ["old_quarrel","visible","solmere"],
    ["music_home"]
]
# Only the marks visible from the outside are written on the unstamped pile.
const LABELS := {
    "grandmother":["Anne","Anne"], "mayor":["回执附后","Receipt enclosed"],
    "offer":["红色广告单","Red flyer"], "returned_mayor":["退回件","Returned"],
    "cat_letter":["",""], "food_application":["食物申请","Food request"],
    "war_letter":["旧址转交","Please forward"], "cici_forward":["再次转递","Forward again"],
    "blank":["",""],
    "old_quarrel":["旧退件","Undelivered"], "visible":["Visible","Visible"],
    "solmere":["致 Solmere","To Solmere"],"music_home":["音乐贺卡","Musical card"]
}
var controller:Node
var small:=false
var lifting:=false
var handoff_pending:=0

class DeskLetter extends Button:
    var face:Control
    var shadow:Control
    var hover_motion:Tween
    var picked_up:=false
    var footprint:=PackedVector2Array()

    func _has_point(point:Vector2)->bool:
        if footprint.is_empty():return Rect2(Vector2.ZERO,size).has_point(point)
        return Geometry2D.is_point_in_polygon(point,footprint)

    func rest_pose()->void:
        if picked_up:return
        if hover_motion: hover_motion.kill()
        var raised:=has_focus() or is_hovered()
        var offset := -2.0 if button_pressed else (-8.0 if raised else 0.0)
        hover_motion=create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
        hover_motion.tween_property(face,"position:y",offset,.12)
        hover_motion.tween_property(shadow,"position",Vector2(4,9) if raised else Vector2(1,3),.12)
        hover_motion.tween_property(shadow,"modulate:a",.21 if raised else .30,.12)

static func counter(parent:Control)->void:
    var wood := TextureRect.new()
    wood.name = "PostalCounter"
    wood.texture = COUNTER
    wood.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    wood.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    wood.mouse_filter = Control.MOUSE_FILTER_IGNORE
    UI.place(wood,parent,Rect2(0,0,1600,900))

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

func configure(owner_node:Node,room_view:bool=false,from_mossner:bool=false,mail_delivered:bool=true)->void:
    controller=owner_node
    small=room_view
    mouse_filter=MOUSE_FILTER_IGNORE if small else MOUSE_FILTER_STOP
    if small:
        var table:=bare(Button.new())
        table.name="ApproachSortingTable"
        table.mouse_default_cursor_shape=CURSOR_POINTING_HAND
        table.accessibility_name=controller.host._tr("走近分信柜台","Approach the sorting counter")
        UI.place(table,self,Rect2(712,641,498,160))
        table.pressed.connect(controller.approach_sorting_counter)
    var day:int=controller.journey.state.day
    var pending:Array=[]
    var batch:Array=BATCHES[day-1]
    for id:String in (batch if mail_delivered else []):
        var state:Dictionary=controller.journey.state.events[id]
        if not state.done and not state.get("collected",false) and int(state.step)<(2 if id=="grandmother" else 1):
            pending.append(id)
    if small:
        pending.sort_custom(func(a:String,b:String)->bool:return SLOT_DEPTH[batch.find(a)]<SLOT_DEPTH[batch.find(b)])
    # Let Mossner's handover settle before a new activation can pick a letter.
    # A quick second Enter from the final dialogue page must not collect the
    # first envelope merely because keyboard focus moved to the new surface.
    # Mossner sets Anne's personal letter down last. Only its own paper moves;
    # the other envelopes remain available after the handover.
    if from_mossner and day == 1 and "grandmother" in pending:
        pending.erase("grandmother")
        pending.append("grandmother")
    handoff_pending=pending.size() if from_mossner else 0
    for i in pending.size():
        var letter:=_letter(pending[i],batch.find(pending[i]),batch.size())
        if from_mossner:
            var rest:=letter.position
            letter.position+=Vector2(-26,-118-i*9)
            var deal:=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
            deal.tween_property(letter,"position",rest,.31).set_delay(.16*i if day==1 else .055*i)
            deal.finished.connect(func():
                handoff_pending=maxi(0,handoff_pending-1)
                if handoff_pending==0:
                    invite(str(controller.journey.current_id())))
            letter.set_meta("arrival_tween",deal)
    if from_mossner and not pending.is_empty():controller.host.sound.play("paper")
    if small:
        var tool:=DeskLetter.new()
        tool.name="CounterMagnifier"
        bare(tool)
        tool.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
        add_child(tool)
        tool.mouse_default_cursor_shape=CURSOR_POINTING_HAND
        tool.accessibility_name=controller.host._tr("拿起放大镜","Pick up the magnifier")
        var glass:=TextureRect.new()
        glass.texture=Loupe.FRAME
        glass.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        glass.mouse_filter=MOUSE_FILTER_IGNORE
        UI.place(glass,tool,Rect2(Vector2.ZERO,Loupe.DESK_SIZE))
        var centre:=Vector2(1126,708)
        CounterProjection.mount(tool,glass,centre,0.0)
        var tool_face:=tool.get_node("LetterFace") as CanvasItem
        tool.focus_entered.connect(func():tool_face.modulate=Color(1.12,1.10,1.02))
        tool.focus_exited.connect(func():tool_face.modulate=Color.WHITE)
        for uv:Vector2 in Loupe.silhouette():
            var offset:Vector2=(uv-Vector2(.5,.5))*Loupe.DESK_SIZE
            tool.footprint.append(CounterProjection.project(offset,centre,0.0)-tool.position)
        tool.pressed.connect(controller.take_counter_loupe)
        return
    var close:=bare(UI.button(self,"×",Rect2(1460,745,74,62),request_close))
    close.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    close.add_theme_color_override("font_focus_color",Color("ffdaa1"))
    close.name="DeskClose"
    close.add_theme_font_size_override("font_size",30)
    close.accessibility_name=controller.host._tr("离开柜台","Leave the counter")

func _letter(id:String,index:int,total:int)->Button:
    var btn:=DeskLetter.new()
    btn.name="DeskLetter_"+id
    btn.flat=true
    bare(btn)
    btn.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    btn.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    var english:bool=controller.host.preferences.values.language=="en"
    var ink:String=LABELS[id][1 if english else 0]
    btn.accessibility_name=ink if not ink.is_empty() else controller.host._tr("未署名的信","Unmarked envelope")
    var spacing:=minf(160,355.0/maxi(total-1,1)) if small else 451.0
    var x:=(726.0 if small else 800.0)+(index-(total-1)*.5)*spacing
    var role := AuthoredMail.sealed_for(id)
    if role == "cloth_closed":
        btn.accessibility_name=controller.host._tr("布面信封","Cloth envelope")
    var physical_size := AuthoredMail.envelope_size(role)
    var w:=physical_size.x
    var h:=physical_size.y
    var y:float=SLOT_DEPTH[index%4] if small else 476.0+[0,36,93,32][index%4]
    UI.place(btn,self,Rect2(x-w*.5,y-h*.5,w,h))
    btn.pivot_offset=Vector2(w,h)*.5
    var yaw:float=[-.085,.058,-.043,.091][index%4]
    if not small:btn.rotation=yaw
    var face:=Control.new()
    face.name="LetterFace"
    face.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(face,btn,Rect2(0,0,w,h))
    btn.set_meta("owns_interaction_feedback",true)
    var shadow:Control
    if id == "grandmother":
        btn.accessibility_name=controller.host._tr("写给 Anne 的信封","Envelope addressed to Anne")
        var atlas := AtlasTexture.new()
        atlas.atlas = Art.texture("grandmother_closed")
        atlas.region = FirstSeal.BODY.grow(3)
        atlas.filter_clip = true
        var cut := TextureRect.new()
        cut.name = "AnneEnvelopeArt"
        cut.texture = atlas
        AuthoredMail.filter_paper(cut)
        cut.mouse_filter = MOUSE_FILTER_IGNORE
        cut.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        cut.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        if not small:
            shadow = cut.duplicate() as TextureRect
            UI.place(shadow,btn,Rect2(2,4,w,h))
        UI.place(cut,face,Rect2(0,0,w,h))
        var image_width := atlas.get_width()*h/atlas.get_height()
        FirstSeal.add_address(face,Rect2((w-image_width)*.5,0,image_width,h),english)
    else:
        if not small:shadow = AuthoredMail.place(btn,role,Rect2(2,4,w,h))
        var paper:=AuthoredMail.place(face,role,Rect2(0,0,w,h))
        if id=="mayor":
            const Dust = preload("res://scripts/campaign/mail_dust.gd")
            Dust.attach(paper,Dust.saved_coverage(controller.journey,id),english)
        if role == "ordinary_closed" and not ink.is_empty():
            var label := UI.label(face,ink,Rect2(83,143,237,48),22,Color("49382b"))
            label.add_theme_font_override("font",preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf"))
    if small:
        btn.footprint=CounterProjection.mount(btn,face,Vector2(x,y),yaw)
        face=btn.get_node("LetterFace")
        shadow=btn.get_node("ContactShadow")
    else:
        shadow.name="ContactShadow"
        btn.move_child(shadow,0)
        shadow.modulate=Color(.16,.09,.04,.31)
    # Keep focus on the paper itself in both pointer and keyboard navigation.
    btn.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    btn.face=face
    btn.shadow=shadow
    btn.mouse_entered.connect(btn.rest_pose)
    btn.mouse_exited.connect(btn.rest_pose)
    btn.focus_entered.connect(btn.rest_pose)
    btn.focus_exited.connect(btn.rest_pose)
    btn.button_down.connect(btn.rest_pose)
    btn.button_up.connect(btn.rest_pose)
    btn.pressed.connect(func():
        if lifting or controller.host.busy or handoff_pending>0:return
        if small:
            if not is_instance_valid(controller.host.modal):controller.approach_sorting_counter(id)
            return
        lifting=true
        btn.picked_up=true
        if btn.hover_motion:btn.hover_motion.kill()
        if btn.has_meta("arrival_tween"):
            (btn.get_meta("arrival_tween") as Tween).kill()
        btn.z_index=1
        var lift:=create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        lift.tween_property(btn,"position:y",btn.position.y-22.0,.16)
        lift.tween_property(btn,"rotation",0.0,.16)
        lift.tween_property(shadow,"position",Vector2(7,15),.16)
        await lift.finished
        lifting=false
        controller.pick_desk_letter(id))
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

