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
    var guide:Control = campaign.host.tutorial_card
    if is_instance_valid(guide) and guide.visible:
        campaign.host._closeup_hidden_residents.append(weakref(guide))
        guide.hide()
    if not purchase and is_instance_valid(campaign.supplied_actor) and campaign.supplied_actor.visible:
        campaign.host._closeup_hidden_residents.append(weakref(campaign.supplied_actor))
        campaign.supplied_actor.hide()
    _render(false)

func _render(success:bool)->void:
    if is_instance_valid(sheet):
        remove_child(sheet)
        sheet.queue_free()
    sheet = Control.new()
    sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
    UI.place(sheet,self,Rect2(0,0,1600,900))
    var close := UI.button(sheet,"×",Rect2(1486,47,60,60),campaign.host._dismiss_modal.bind(true))
    close.name = "CloseBoneTrade"
    close.accessibility_name = _tr("关闭","Close")
    if purchase:
        UI.place(Portrait.portrait("chef_source.jpg"),sheet,Rect2(905,89,570,730))
        _purchase_controls()
    else:
        UI.place(Portrait.portrait("courier_source.jpg"),sheet,Rect2(25,146,455,690))
        UI.place(Portrait.portrait("supplied/nanxing_smile"),sheet,Rect2(1060,270,490,480))
        if success:
            _success_controls()
        else:
            _handoff_controls()

func _purchase_controls()->void:
    var row := Rect2(124,241,715,172)
    item_row(sheet,row,quantity).name = "PurchaseItem"
    var item:Control = sheet.get_node("PurchaseItem")
    amount = item.get_node("ItemQuantity")
    amount.add_theme_font_size_override("font_size",29)
    decrease = UI.button(sheet,"−",Rect2(638,305,40,46),_change_quantity.bind(-1))
    increase = UI.button(sheet,"+",Rect2(767,305,40,46),_change_quantity.bind(1))
    decrease.name = "BoneDecrease"
    increase.name = "BoneIncrease"
    decrease.accessibility_name = _tr("减少一根","One fewer bone")
    increase.accessibility_name = _tr("增加一根","One more bone")
    _change_quantity(0)
    _dialogue(_tr("咸鱼","Xianyu"),_tr("给南星的？小骨头就行。你要几根？","For Nanxing? A small bone will do. How many would you like?"))
    var buy := UI.button(sheet,_tr("买下","Buy"),Rect2(1060,737,265,55),_confirm)
    buy.name = "BuyBones"
    buy.grab_focus()

func _handoff_controls()->void:
    var row := _art(sheet,HANDOFF,ROW_SOURCE,Rect2(470,243,660,159))
    row.name = "HandoffItem"
    _caption(row,_tr("骨头","Bone"),Rect2(20,35,276,87),28)
    _bone(row,Rect2(340,34,260,92)).name = "BoneInSlot"
    _dialogue(_tr("南星","Nanxing"),_tr("南星闻了闻你的邮袋，尾巴摇了起来。","Nanxing sniffs your bag. His tail starts to wag."))
    var give := UI.button(sheet,_tr("交给南星","Give to Nanxing"),Rect2(1060,737,265,55),_confirm)
    give.name = "GiveBone"
    give.disabled = campaign.journey.bone_count()<1
    if give.disabled:
        notice.text = _tr("先去餐车买一根骨头。","Pick up a bone at the food truck first.")
    else:
        give.grab_focus()

func _success_controls()->void:
    _art(sheet,SUBMITTED,Rect2(499,250,922,554),Rect2(500,135,600,360)).name = "SubmissionRays"
    _bone(sheet,Rect2(603,244,394,143)).name = "SubmittedBone"
    var next := UI.button(sheet,"",Rect2(676,525,248,86),campaign.open_current)
    next.name = "BoneHandoffContinue"
    next.accessibility_name = _tr("已交给南星，继续签收","Bone given. Continue to the receipt.")
    _art(next,COMPLETE,Rect2(506,359,860,293),Rect2(2,2,244,82))
    _dialogue(_tr("南星","Nanxing"),_tr("南星叼住骨头，坐了下来。现在可以摊开回执了。","Nanxing takes the bone and sits. You can unfold the receipt now."))
    next.grab_focus()

func _dialogue(speaker:String,line:String)->void:
    UI.painted_paper(sheet,Rect2(188,657,1224,196))
    UI.label(sheet,speaker,Rect2(260,679,320,38),23)
    UI.label(sheet,line,Rect2(260,728,758,74),24)
    notice = UI.label(sheet,"",Rect2(260,803,1060,40),19,Color("903a29"))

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
    var counter := _caption(row,"× %d"%count,Rect2(Vector2(662,38)*scale_from_source,Vector2(231,146)*scale_from_source),24)
    counter.name = "ItemQuantity"
    return row

static func _caption(parent:Node,value:String,rect:Rect2,font_size:int)->Label:
    var label := UI.label(parent,value,rect,font_size)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.autowrap_mode = TextServer.AUTOWRAP_OFF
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
