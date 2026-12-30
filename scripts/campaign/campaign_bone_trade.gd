extends Control
## The first mayor letter uses the same supplied bone across the counter, bag and handoff.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Portrait = preload("res://scripts/rebuild/authored_dialogue_art.gd")
const Dialogue = preload("res://scripts/rebuild/scene_dialogue.gd")
const Handwriting = preload("res://scripts/rebuild/character_handwriting.gd")
const State = preload("res://scripts/campaign/five_day_state.gd")
const BONE = preload("res://assets/authoring/nanxing_bone_20261204/bone.jpg")
const QUANTITY = preload("res://assets/authoring/nanxing_bone_20261204/quantity.png")
const HANDOFF = preload("res://assets/authoring/nanxing_bone_20261204/handoff.png")
const SUBMITTED = preload("res://assets/authoring/nanxing_bone_20261204/submitted.png")
const BONE_MATTE = preload("res://scripts/campaign/bone_matte.gdshader")
const ROW_SOURCE := Rect2(499,429,923,222)
const QUANTITY_SLOT := Rect2(662,38,231,146)
const HANDOFF_SLOT := Rect2(425,38,456,146)
const PURCHASE_PAPER := Color("f4ebd8")
const HANDOFF_PAPER := Color("f0ebe0")

var campaign:Node
var expected_token:String
var purchase:bool
var quantity := 1
var locked := false
var sheet:Control
var amount:Label
var decrease:Button
var increase:Button
var carried:TextureRect
var bone_in_slot:TextureRect
var resident:TextureRect
var notice:Label

func configure(controller:Node,at_truck:bool)->void:
    campaign = controller
    expected_token = campaign.journey.token()
    purchase = at_truck
    mouse_filter = Control.MOUSE_FILTER_STOP
    for control:Control in [campaign.target,campaign.supplied_actor]:
        if is_instance_valid(control) and control.visible:
            campaign.host._closeup_hidden_residents.append(weakref(control))
            control.hide()
    _render(false)

func _render(bone_given:bool)->void:
    if is_instance_valid(sheet):
        remove_child(sheet)
        sheet.queue_free()
    sheet = Control.new()
    sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
    UI.place(sheet,self,Rect2(0,0,1600,900))
    _figure("Courier","courier_source.jpg",Dialogue.ANNE_PORTRAIT)
    if purchase:
        _figure("Chef","chef_source.jpg",Dialogue.resident_bounds("chef_source.jpg"))
        _purchase_controls()
    else:
        var pose := "supplied/nanxing_happy" if bone_given else "supplied/nanxing_neutral"
        resident = _figure("Nanxing",pose,Dialogue.resident_bounds(pose))
        if bone_given:
            _bone_given_controls()
        else:
            _handoff_controls()

func _figure(node_name:String,key:String,bounds:Rect2)->TextureRect:
    var portrait := Portrait.portrait(key)
    portrait.name = node_name
    portrait.material = null
    UI.place(portrait,sheet,bounds)
    return portrait

func _purchase_controls()->void:
    var card := Rect2(556,300,488,117.5)
    var item := item_row(sheet,card,quantity)
    item.name = "PurchaseItem"
    item.self_modulate = PURCHASE_PAPER
    amount = item.get_node("ItemQuantity")
    amount.add_theme_font_size_override("font_size",27)
    var stepper := amount.get_rect().get_center() + card.position
    var offset := amount.size.x*.30
    var button_size := Vector2(34,42)
    decrease = Dialogue.paper_button(sheet,"−",Rect2(stepper-Vector2(offset,0)-button_size*.5,button_size))
    increase = Dialogue.paper_button(sheet,"+",Rect2(stepper+Vector2(offset,0)-button_size*.5,button_size))
    for button:Button in [decrease,increase]:
        button.add_theme_font_size_override("font_size",21)
        button.add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
        button.add_theme_color_override("font_disabled_color",Color("997f64"))
        button.size=button_size
    decrease.pressed.connect(_change_quantity.bind(-1))
    increase.pressed.connect(_change_quantity.bind(1))
    decrease.name = "BoneDecrease"
    increase.name = "BoneIncrease"
    decrease.accessibility_name = _tr("减少一根","One fewer bone")
    increase.accessibility_name = _tr("增加一根","One more bone")
    _change_quantity(0)
    _dialogue(_tr("咸鱼","Xianyu"),_tr("给南星的？小骨头就行。你要几根？","For Star South? A small bone will do. How many would you like?"))
    var buy := _paper_action(_tr("买下","Buy"),_confirm)
    buy.name = "BuyBones"
    buy.grab_focus()

func _handoff_controls()->void:
    var row := _art(sheet,HANDOFF,ROW_SOURCE,Rect2(580,287,440,106))
    row.name = "HandoffItem"
    row.self_modulate = HANDOFF_PAPER
    var inset := row.size/ROW_SOURCE.size
    var slot := Rect2(HANDOFF_SLOT.position*inset,HANDOFF_SLOT.size*inset)
    _caption(row,_tr("骨头","Bone"),Rect2(16,slot.position.y,slot.position.x-32,slot.size.y),25).name = "BoneName"
    bone_in_slot = _bone(row,slot.grow_individual(-18,-7,-18,-7))
    bone_in_slot.name = "BoneInSlot"
    if campaign.journey.bone_count()>0:
        bone_in_slot.mouse_filter = MOUSE_FILTER_STOP
        bone_in_slot.mouse_default_cursor_shape = CURSOR_DRAG
        bone_in_slot.gui_input.connect(_handle_bone)
        bone_in_slot.accessibility_name = _tr("把骨头递给南星","Offer the bone to Star South")
    _dialogue(_tr("安妮","Anne"),_tr("南星，你闻见啦？来，给你。","You smelled it, didn’t you, Star South? Here you go."))
    var give := _paper_action(_tr("交给南星","Give to Star South"),_confirm)
    give.name = "GiveBone"
    give.disabled = campaign.journey.bone_count()<1
    if give.disabled:
        notice.text = _tr("先去餐车买一根骨头。","Pick up a bone at the food truck first.")
    else:
        give.grab_focus()

# The supplied portrait is aspect-fitted inside a taller control. Place the prop
# against the painted muzzle, using coordinates within the cropped portrait.
func _dog_art_rect()->Rect2:
    # The saved handoff can continue even if the expression failed to load.
    if resident.texture==null:return resident.get_rect()
    var pixels := resident.texture.get_size()
    var drawn := pixels*minf(resident.size.x/pixels.x,resident.size.y/pixels.y)
    return Rect2(resident.position+(resident.size-drawn)*.5,drawn)

func _handle_bone(event:InputEvent)->void:
    if locked:return
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if event.pressed and not event.canceled:
            if is_instance_valid(carried):return
            resident.texture=Portrait.texture("supplied/nanxing_smile")
            carried = _bone(sheet,Rect2(Vector2.ZERO,Vector2(106,44)))
            carried.name = "CarriedBone"
            carried.mouse_filter = MOUSE_FILTER_IGNORE
            carried.z_index = 4
            bone_in_slot.self_modulate.a = 0.0
            _move_bone(event.position)
        elif is_instance_valid(carried):
            var point:Vector2 = sheet.get_global_transform().affine_inverse()*(bone_in_slot.get_global_transform()*event.position)
            var dog := _dog_art_rect()
            var relative:Vector2 = (point-dog.position)/dog.size
            var in_reach := Rect2(.14,.03,.55,.60).has_point(relative)
            _put_back()
            if in_reach and not event.canceled:
                _confirm()
        accept_event()
    elif event is InputEventMouseMotion and is_instance_valid(carried):
        _move_bone(event.position)
        accept_event()

func _move_bone(local_pointer:Vector2)->void:
    carried.position = sheet.get_global_transform().affine_inverse()*(bone_in_slot.get_global_transform()*local_pointer)-carried.size*.5

func _put_back()->void:
    if not is_instance_valid(carried):return
    resident.texture=Portrait.texture("supplied/nanxing_neutral")
    carried.hide()
    carried.queue_free()
    carried = null
    bone_in_slot.self_modulate.a = 1.0

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        _put_back()

func _bone_given_controls()->void:
    var dog := _dog_art_rect()
    var mouth := dog.position+dog.size*Vector2(.36,.243)
    var rays := _art(sheet,SUBMITTED,Rect2(499,250,922,554),Rect2(mouth-Vector2(68,40),Vector2(136,80)))
    rays.name = "SubmissionRays"
    rays.modulate.a = .52
    var settle := rays.create_tween()
    settle.tween_property(rays,"modulate:a",0.0,.32)
    settle.tween_callback(rays.queue_free)
    var accepted := _bone(sheet,Rect2(mouth-Vector2(45,17),Vector2(90,34)))
    accepted.name = "SubmittedBone"
    accepted.pivot_offset = accepted.size*.5
    accepted.rotation = -.12
    _dialogue(_tr("安妮","Anne"),_tr("慢点吃，回执我来拿。","Easy, Star South. I’ll get the receipt."))
    var next := _paper_action(_tr("摊开回执","Unfold receipt"),campaign.open_current)
    next.name = "BoneHandoffContinue"
    next.accessibility_name = _tr("已交给南星，继续签收","Bone given. Continue to the receipt.")
    next.grab_focus()

func _dialogue(speaker:String,line:String)->void:
    var frame:Rect2 = Dialogue.PAPER_RECT
    var paper := Dialogue.paper_art(sheet)
    paper.name = "TradeDialoguePaper"
    var close_at := Dialogue.paper_point(frame,Dialogue.CLOSE_CENTER)
    var close := Dialogue.paper_button(sheet,"×",Rect2(close_at-Vector2(23,22),Vector2(46,44)))
    close.name = "CloseBoneTrade"
    close.accessibility_name = _tr("关闭","Close")
    close.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
    close.add_theme_font_size_override("font_size",31)
    close.pressed.connect(campaign.host._dismiss_modal.bind(true))
    var speaker_at := Dialogue.paper_point(frame,Dialogue.SPEAKER_CENTER)
    var name_label := _caption(sheet,speaker,Rect2(speaker_at-Vector2(63,17),Vector2(126,34)),23)
    name_label.name = "TradeSpeaker"
    var line_at := Dialogue.paper_point(frame,Vector2(250,198))
    var body := UI.body(sheet,line,Rect2(line_at,Vector2(824,100)),28)
    body.name = "TradeLine"
    body.selection_enabled = false
    body.scroll_active = false
    body.mouse_filter = Control.MOUSE_FILTER_IGNORE
    Handwriting.apply(body,name_label,"咸鱼" if purchase else "安妮",line)
    body.add_theme_font_size_override("normal_font_size",26)
    body.add_theme_constant_override("line_separation",6)
    notice = _caption(sheet,"",Rect2(line_at.x,787,824,24),18)
    notice.add_theme_color_override("font_color",Color("903a29"))

func _paper_action(caption:String,callback:Callable)->Button:
    var arrow := Dialogue.paper_point(Dialogue.PAPER_RECT,Dialogue.CONTINUE_CENTER)
    var button := Dialogue.paper_button(sheet,caption,Rect2(arrow-Vector2(140,43),Vector2(280,64)))
    button.add_theme_font_size_override("font_size",22)
    var inset := StyleBoxEmpty.new()
    inset.content_margin_bottom = 27.0
    for state:String in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
        button.add_theme_stylebox_override(state,inset)
    button.pressed.connect(callback)
    return button

func _change_quantity(delta:int)->void:
    if delta!=0:
        campaign.host.sound.play("paper")
    quantity = clampi(quantity+delta,1,State.MAX_BONE_QUANTITY)
    amount.text = "× %d"%quantity
    decrease.disabled = quantity<=1
    increase.disabled = quantity>=State.MAX_BONE_QUANTITY

static func purchase_words(count:int,en:bool)->String:
    if count<2:return ""
    if count<=3:return "A big customer, eh!" if en else "大客户来了！"
    return "Well, well! Where’d you strike it rich?" if en else "哟，去哪儿发财了？"

func _purchase_reply(count:int)->void:
    var words:=purchase_words(count,_tr("zh","en")=="en")
    if campaign.journey.can_ask_about_flyer():
        # The sale is complete. Only Anne can change the subject, and
        # the ordinary continue arrow leaves the flyer in her bag.
        var greeting:=purchase_words(count,false)
        var hello:=purchase_words(count,true)
        if greeting.is_empty():
            greeting="喏，给南星的那根。"
            hello="Here you go. One for Star South."
        campaign._start_conversation({
            "speaker":"咸鱼","ambient":true,"flyer_at_truck":true,
            "optional_question":["问问红单上的铅笔","Ask about the pencil"],
            "turns":[
                {"speaker":"咸鱼","zh":greeting,"en":hello,"round_line":true},
                {"speaker":"Anne","zh":"对了，帮我看一眼这张红单。你见谁用过这种铅笔吗？","en":"Oh, have a look at this flyer. Have you seen anyone using a pencil like this?","asked_line":true},
                {"speaker":"咸鱼","zh":"见过。有个姑娘等餐的时候，拿它在纸袋上画了辆小餐车，跟我这辆一模一样。","en":"A girl had one the other day. While she waited for her food, she drew my truck on the bag. Got every little detail right.","asked_line":true},
                {"speaker":"Anne","zh":"我上哪儿能碰见她呀？","en":"Where could I find her?","asked_line":true},
                {"speaker":"咸鱼","zh":"海阶居民楼下。她常坐在那儿画画。","en":"Outside the Sea Steps flats. She often sits there sketching.","asked_line":true}
            ]})
        return
    if words.is_empty():return
    # The purchase is already saved. Let Anne move straight on or open the bag.
    var reply:=_caption(campaign.host.stage,_tr("咸鱼　","Xianyu   ")+words,Rect2(),26)
    reply.name="BonePurchaseReply"
    reply.add_theme_font_override("font",UI.ACTION_FONT)
    reply.add_theme_stylebox_override("normal",UI.Fittings.stock("ticket",UI.STOCK_TINT,Vector2(28,12)))
    reply.reset_size()
    reply.position=Vector2(800-reply.size.x*.5,352)
    reply.z_index=8
    reply.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var tween:=reply.create_tween()
    tween.tween_property(reply,"position:y",336.0,.18).set_trans(Tween.TRANS_SINE)
    # Walking and shortcuts can both leave the truck without a scene reload.
    var owner=campaign
    var duration:=3.0
    tween.tween_method(func(_elapsed:float):
        if not is_instance_valid(owner) or not owner.at("food_truck"):
            reply.hide()
            reply.queue_free(),0.0,duration,duration)
    tween.tween_property(reply,"modulate:a",0.0,.24)
    tween.tween_callback(reply.queue_free)

func _confirm()->void:
    if locked:
        return
    locked = true
    if purchase:
        var error:String = campaign.complete(expected_token,{"quantity":quantity},"food_truck")
        if error.is_empty():
            _purchase_reply(quantity)
            return
    elif campaign.at("community_center") and campaign.journey.give_bone(expected_token,"community_center"):
        campaign.host.sound.play("paper")
        _render(true)
        return
    notice.text = _tr("没能存下来，再试一次。","Couldn’t save. Try again.")
    locked = false

func _tr(zh:String,en:String)->String:
    return campaign.host._tr(zh,en)

static func item_row(parent:Node,rect:Rect2,count:int)->TextureRect:
    var row := _art(parent,QUANTITY,ROW_SOURCE,rect)
    var scale_from_source := rect.size/ROW_SOURCE.size
    _bone(row,Rect2(Vector2(114,46)*scale_from_source,Vector2(350,130)*scale_from_source)).name = "BoneInSlot"
    var counter := _caption(row,"× %d"%count,Rect2(QUANTITY_SLOT.position*scale_from_source,QUANTITY_SLOT.size*scale_from_source),24)
    counter.name = "ItemQuantity"
    return row

static func _caption(parent:Node,value:String,rect:Rect2,font_size:int)->Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size",font_size)
    label.add_theme_color_override("font_color",UI.INK)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    UI.place(label,parent,rect)
    return label

static func _bone(parent:Node,rect:Rect2)->TextureRect:
    var bone := _art(parent,BONE,Rect2(234,408,630,263),rect)
    bone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    var matte := ShaderMaterial.new()
    matte.shader = BONE_MATTE
    bone.material = matte
    return bone

static func _art(parent:Node,texture:Texture2D,region:Rect2,rect:Rect2)->TextureRect:
    var atlas := AtlasTexture.new()
    atlas.atlas = texture
    atlas.region = region
    atlas.filter_clip = true
    var node := UI.texture(parent,"",rect)
    node.texture = atlas
    node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    return node
