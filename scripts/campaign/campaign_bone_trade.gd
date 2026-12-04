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
const GOLD_INK := Color("e3e2c7")

var campaign:Node
var expected_token:String
var purchase:bool
var quantity := 1
var locked := false
var sheet:Control
var amount:Label
var decrease:Button
var increase:Button
var notice:Label

func configure(controller:Node,at_truck:bool)->void:
    campaign = controller
    expected_token = campaign.journey.token()
    purchase = at_truck
    mouse_filter = Control.MOUSE_FILTER_STOP
    campaign.hide_journey_note_for_closeup()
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
        _figure("Nanxing","supplied/nanxing_smile",Dialogue.resident_bounds("supplied/nanxing_smile"))
        if bone_given:
            _bone_given_controls()
        else:
            _handoff_controls()

func _figure(node_name:String,key:String,bounds:Rect2)->void:
    var portrait := Portrait.portrait(key)
    portrait.name = node_name
    portrait.material = null
    UI.place(portrait,sheet,bounds)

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
    _dialogue(_tr("咸鱼","Xianyu"),_tr("给南星的？小骨头就行。你要几根？","For Nanxing? A small bone will do. How many would you like?"))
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
    _bone(row,slot.grow_individual(-18,-7,-18,-7)).name = "BoneInSlot"
    _dialogue(_tr("南星","Nanxing"),_tr("南星闻了闻你的邮袋，尾巴摇了起来。","Nanxing sniffs your bag. His tail starts to wag."))
    var give := _paper_action(_tr("交给南星","Give to Nanxing"),_confirm)
    give.name = "GiveBone"
    give.disabled = campaign.journey.bone_count()<1
    if give.disabled:
        notice.text = _tr("先去餐车买一根骨头。","Pick up a bone at the food truck first.")
    else:
        give.grab_focus()

func _bone_given_controls()->void:
    var rays := _art(sheet,SUBMITTED,Rect2(499,250,922,554),Rect2(600,218,400,240))
    rays.name = "SubmissionRays"
    rays.self_modulate = GOLD_INK
    _bone(sheet,Rect2(678,287,244,102)).name = "SubmittedBone"
    _dialogue(_tr("南星","Nanxing"),_tr("南星叼住骨头，坐了下来。现在可以摊开回执了。","Nanxing takes the bone and sits. You can unfold the receipt now."))
    var next := _paper_action(_tr("摊开回执","Unfold receipt"),campaign.open_current)
    next.name = "BoneHandoffContinue"
    next.accessibility_name = _tr("已交给南星，继续签收","Bone given. Continue to the receipt.")
    next.grab_focus()

func _dialogue(speaker:String,line:String)->void:
    var frame:Rect2 = Dialogue.PAPER_RECT
    var paper := UI.texture(sheet,"",frame)
    paper.texture = Portrait.texture("paper_dialogue.png",false)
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
    Handwriting.apply(body,name_label,"咸鱼" if purchase else "南星",line)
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

func _confirm()->void:
    if locked:
        return
    locked = true
    if purchase:
        var error:String = campaign.complete(expected_token,{"quantity":quantity},"food_truck")
        if error.is_empty():
            return
    elif campaign.at("community_center") and campaign.journey.give_bone(expected_token,"community_center"):
        campaign.host.sound.play("paper")
        _render(true)
        return
    notice.text = _tr("这一步没有保存。请重试。","This step could not be saved. Please try again.")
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
