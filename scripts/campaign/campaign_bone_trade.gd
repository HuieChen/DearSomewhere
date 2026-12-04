extends Control
## The first mayor letter uses the same supplied bone across the counter, bag and handoff.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Portrait = preload("res://scripts/rebuild/authored_dialogue_art.gd")
const State = preload("res://scripts/campaign/five_day_state.gd")
const BONE = preload("res://assets/authoring/nanxing_bone_20261204/bone.jpg")
const QUANTITY = preload("res://assets/authoring/nanxing_bone_20261204/quantity.png")
const HANDOFF = preload("res://assets/authoring/nanxing_bone_20261204/handoff.png")
const SUBMITTED = preload("res://assets/authoring/nanxing_bone_20261204/submitted.png")
const COMPLETE = preload("res://assets/authoring/nanxing_bone_20261204/complete.png")
const BONE_MATTE = preload("res://scripts/campaign/bone_matte.gdshader")
const ROW_SOURCE := Rect2(499,429,923,222)
const QUANTITY_SLOT := Rect2(662,38,231,146)
const PURCHASE_PAPER := Color("f4ebd8")
const HANDOFF_PAPER := Color("eef5ed")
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

func _render(success:bool)->void:
    if is_instance_valid(sheet):
        remove_child(sheet)
        sheet.queue_free()
    sheet = Control.new()
    sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
    UI.place(sheet,self,Rect2(0,0,1600,900))
    if purchase:
        _stand("Chef", "chef_source.jpg", Vector2(1370,855), 546, 0.44, 43)
        _purchase_controls()
    else:
        _stand("Courier", "courier_source.jpg", Vector2(157,856), 485, 0.43, 42)
        _stand("Nanxing", "supplied/nanxing_smile", Vector2(1411,846), 348, 0.48, 71)
        if success:
            _success_controls()
        else:
            _handoff_controls()

func _stand(node_name:String,key:String,feet:Vector2,height:float,foot_fraction:float,shadow_radius:float)->void:
    var shadow := Control.new()
    shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
    UI.place(shadow,sheet,Rect2(feet,Vector2.ZERO))
    shadow.draw.connect(func():
        shadow.draw_set_transform(Vector2.ZERO,0.0,Vector2(1,0.16))
        shadow.draw_circle(Vector2.ZERO,shadow_radius,Color(0.26,0.20,0.14,0.13),true,-1,true)
        shadow.draw_circle(Vector2.ZERO,shadow_radius*0.76,Color(0.26,0.20,0.14,0.10),true,-1,true))
    var portrait := Portrait.portrait(key)
    var width := height*float(portrait.texture.get_width())/portrait.texture.get_height()
    portrait.name = node_name
    UI.place(portrait,sheet,Rect2(feet-Vector2(width*foot_fraction,height),Vector2(width,height)))

func _purchase_controls()->void:
    var card := Rect2(220,268,536,129)
    var item := item_row(sheet,card,quantity)
    item.name = "PurchaseItem"
    item.self_modulate = PURCHASE_PAPER
    amount = item.get_node("ItemQuantity")
    amount.add_theme_font_size_override("font_size",27)
    var stepper := amount.get_rect().get_center() + card.position
    decrease = UI.button(sheet,"−",Rect2(stepper+Vector2(-68,-21),Vector2(42,42)),_change_quantity.bind(-1))
    increase = UI.button(sheet,"+",Rect2(stepper+Vector2(26,-21),Vector2(42,42)),_change_quantity.bind(1))
    UI.apply_button_style(decrease,true)
    UI.apply_button_style(increase,true)
    decrease.name = "BoneDecrease"
    increase.name = "BoneIncrease"
    decrease.accessibility_name = _tr("减少一根","One fewer bone")
    increase.accessibility_name = _tr("增加一根","One more bone")
    _change_quantity(0)
    _dialogue(_tr("咸鱼","Xianyu"),_tr("给南星的？小骨头就行。你要几根？","For Nanxing? A small bone will do. How many would you like?"))
    var buy := UI.paper_action(sheet,_tr("买下","Buy"),Rect2(1061,765,196,49),_confirm,true)
    buy.name = "BuyBones"
    buy.grab_focus()

func _handoff_controls()->void:
    var row := _art(sheet,HANDOFF,ROW_SOURCE,Rect2(580,287,440,106))
    row.name = "HandoffItem"
    row.self_modulate = HANDOFF_PAPER
    _caption(row,_tr("骨头","Bone"),Rect2(0,0,203,106),25).name = "BoneName"
    _bone(row,Rect2(233,23,154,60)).name = "BoneInSlot"
    _dialogue(_tr("南星","Nanxing"),_tr("南星闻了闻你的邮袋，尾巴摇了起来。","Nanxing sniffs your bag. His tail starts to wag."))
    var give := UI.paper_action(sheet,_tr("交给南星","Give to Nanxing"),Rect2(1061,765,196,49),_confirm,true)
    give.name = "GiveBone"
    give.disabled = campaign.journey.bone_count()<1
    if give.disabled:
        notice.text = _tr("先去餐车买一根骨头。","Pick up a bone at the food truck first.")
    else:
        give.grab_focus()

func _success_controls()->void:
    var rays := _art(sheet,SUBMITTED,Rect2(499,250,922,554),Rect2(600,218,400,240))
    rays.name = "SubmissionRays"
    rays.self_modulate = GOLD_INK
    _bone(sheet,Rect2(678,287,244,102)).name = "SubmittedBone"
    var next := UI.button(sheet,"",Rect2(721,477,158,54),campaign.open_current)
    next.name = "BoneHandoffContinue"
    next.accessibility_name = _tr("已交给南星，继续签收","Bone given. Continue to the receipt.")
    UI.apply_button_style(next,true)
    var mark := _art(next,COMPLETE,Rect2(506,359,860,293),Rect2(2,2,154,50))
    mark.self_modulate = GOLD_INK
    _dialogue(_tr("南星","Nanxing"),_tr("南星叼住骨头，坐了下来。现在可以摊开回执了。","Nanxing takes the bone and sits. You can unfold the receipt now."))
    next.grab_focus()

func _dialogue(speaker:String,line:String)->void:
    var paper := UI.stationery(sheet,Rect2(250,714,1100,154),Color("fff9ef") if purchase else Color("f8fff7"))
    paper.name = "TradeDialoguePaper"
    var close := UI.paper_action(sheet,"×",Rect2(1270,729,52,45),campaign.host._dismiss_modal.bind(true))
    close.name = "CloseBoneTrade"
    close.accessibility_name = _tr("关闭","Close")
    var tag_tone := Color("e0caa7") if purchase else Color("cfdfce")
    var name_slip := UI.paper_slip(sheet,Rect2(301,694,142,42),tag_tone)
    _caption(name_slip,speaker,Rect2(0,0,142,42),22)
    UI.label(sheet,line,Rect2(306,754,716,60),24)
    notice = UI.label(sheet,"",Rect2(306,819,960,29),18,Color("903a29"))

func _change_quantity(delta:int)->void:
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
        campaign.host.sound.play("deliver")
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
