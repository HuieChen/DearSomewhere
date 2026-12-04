extends Control
## A saved recipient acknowledgement, never a reward for a prerequisite item.
signal acknowledged
const UI=preload("res://scripts/ui/paper_ui.gd")
const Art=preload("res://scripts/campaign/campaign_art.gd")
const COMPLETE=preload("res://assets/authoring/nanxing_bone_20261204/complete.png")
const CheckShader=preload("res://scripts/campaign/delivery_check.gdshader")
var host:Control
var paper:Control
var mark:TextureRect
var accepted:=false

func configure(value:Control,record:Dictionary)->void:
    host=value;name="DeliveryReceipt"
    set_meta("delivery_token",record.token)
    mouse_filter=MOUSE_FILTER_IGNORE
    host.campaign.hide_journey_note_for_closeup()
    paper=UI.stationery(self,Rect2(375,215,850,470));paper.name="DeliveryReceiptPaper"
    var heading:=UI.label(paper,_tr("投递回执","DELIVERY RECEIPT"),Rect2(52,31,620,40),21,UI.MUTED)
    heading.name="ReceiptHeading"
    var close:=UI.paper_action(paper,"×",Rect2(752,24,50,46),_acknowledge)
    close.name="CloseDeliveryReceipt";close.accessibility_name=_tr("收好回执","Put the receipt away")
    var envelope:=UI.texture(paper,"",Rect2(54,128,220,153))
    envelope.texture=Art.texture("envelope");envelope.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    envelope.name="DeliveredEnvelope"
    mark=UI.texture(paper,"",Rect2(211,174,103,79));mark.name="DeliveryCheck"
    var source:=AtlasTexture.new();source.atlas=COMPLETE;source.region=Rect2(820,420,230,180);source.filter_clip=true
    mark.texture=source
    var material:=ShaderMaterial.new();material.shader=CheckShader;mark.material=material
    var title:=UI.label(paper,_tr("信件已送达","Delivered"),Rect2(337,104,461,60),38,UI.INK)
    title.name="DeliveryTitle"
    UI.label(paper,str(record.get("item_en" if _english() else "item","")),Rect2(337,175,450,39),23,UI.INK)
    UI.label(paper,_tr("收件人：","To: ")+str(record.get("recipient_en" if _english() else "recipient","")),Rect2(337,220,450,40),23,UI.TEAL).name="DeliveryRecipient"
    UI.label(paper,str(record.get("proof_en" if _english() else "proof","")),Rect2(337,267,450,49),21,UI.MUTED).name="DeliveryProof"
    var rule:=ColorRect.new();rule.color=Color("b8b4a1");rule.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(rule,paper,Rect2(52,332,746,1))
    var next_text:String=str(record.get("next_en" if _english() else "next",_tr("回执已记下。","Recorded in the journal.")))
    var next:=UI.label(paper,next_text,Rect2(52,356,482,79),20,UI.INK)
    next.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;next.name="DeliveryNextStep"
    var proceed:=UI.paper_action(paper,_tr("收好回执","Continue"),Rect2(578,370,220,58),_acknowledge,true)
    proceed.name="DeliveryContinue";proceed.grab_focus()
    paper.modulate.a=0.0;paper.position.y+=12.0
    mark.modulate.a=0.0;mark.pivot_offset=mark.size*.5;mark.scale=Vector2.ONE*1.18
    var entrance:=create_tween().set_parallel(true)
    entrance.tween_property(paper,"modulate:a",1.0,.18)
    entrance.tween_property(paper,"position:y",215.0,.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    var stamp:=create_tween();stamp.tween_interval(.16)
    stamp.tween_callback(func():host.sound.play("stamp"))
    stamp.tween_property(mark,"modulate:a",1.0,.10)
    stamp.parallel().tween_property(mark,"scale",Vector2.ONE,.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _english()->bool:return host.preferences.values.language=="en"
func _tr(zh:String,en:String)->String:return host._tr(zh,en)
func _acknowledge()->void:
    if accepted:return
    accepted=true;acknowledged.emit()
