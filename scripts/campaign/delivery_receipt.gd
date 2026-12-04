extends Control
## Use the existing dialogue leaf and a real envelope; no extra backing card.
signal acknowledged
const UI=preload("res://scripts/ui/paper_ui.gd")
const Art=preload("res://scripts/campaign/campaign_art.gd")
const Cast=preload("res://scripts/rebuild/supplied_character_art.gd")
const Dialogue=preload("res://scripts/rebuild/scene_dialogue.gd")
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
    for actor:Control in [host.campaign.target,host.campaign.supplied_actor]:
        if is_instance_valid(actor) and actor.visible:
            host._closeup_hidden_residents.append(weakref(actor));actor.hide()
    if is_instance_valid(host.actors):host.actors.hide()
    var person:String=str(record.recipient).get_slice(" · ",0)
    var portrait:String=str(Art.get_binding("portraits",{}).get(person,""))
    if Cast.PORTRAITS.has(person):portrait="supplied/"+str(Cast.PORTRAITS[person])
    var who:String=str(record.recipient_en if _english() else record.recipient)
    var item:String=str(record.item_en if _english() else record.item)
    var proof:String=str(record.proof_en if _english() else record.proof)
    var next:String=str(record.get("next_en" if _english() else "next",_tr("回执已记在本子里。","The receipt is in the journal.")))
    var line:String=_tr("已送达：%s。","Delivered: %s.")%item+"\n"+proof+"\n"+next
    var dialogue:=Dialogue.new();dialogue.name="DeliveryConversation"
    dialogue.authored_text_enabled=true;dialogue.locale=host.preferences.values.language
    dialogue.light_source=host.walker;dialogue.advance_name="DeliveryContinue"
    UI.place(dialogue,self,Rect2(0,0,1600,900))
    dialogue.configure(who,line,[],"courier_source.jpg",portrait)
    dialogue.set_text_rate(0.0)
    dialogue.get_node("ConversationShade").hide()
    dialogue._speaker_label.text=who;dialogue._speaker_label.name="DeliveryRecipient"
    dialogue._spoken.name="DeliveryNextStep"
    dialogue._close_button.name="CloseDeliveryReceipt"
    paper=dialogue._leaf;paper.name="DeliveryReceiptPaper"
    dialogue.advanced.connect(_acknowledge);dialogue.closed.connect(_acknowledge)
    dialogue.cue.connect(host.sound.play)
    var envelope:=UI.texture(dialogue,"",Rect2(650,370,300,202))
    envelope.texture=Art.texture("envelope");envelope.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    envelope.name="DeliveredEnvelope"
    mark=UI.texture(dialogue,"",Rect2(867,481,92,71));mark.name="DeliveryCheck"
    var source:=AtlasTexture.new();source.atlas=COMPLETE;source.region=Rect2(820,420,230,180);source.filter_clip=true
    mark.texture=source
    var pigment:=ShaderMaterial.new();pigment.shader=CheckShader;mark.material=pigment
    envelope.modulate.a=0.0;envelope.position.x-=36.0
    mark.modulate.a=0.0;mark.pivot_offset=mark.size*.5;mark.scale=Vector2.ONE*1.18
    var entrance:=create_tween().set_parallel(true)
    entrance.tween_property(envelope,"modulate:a",1.0,.16)
    entrance.tween_property(envelope,"position:x",650.0,.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    var stamp:=create_tween();stamp.tween_interval(.20)
    stamp.tween_callback(func():host.sound.play("stamp"))
    stamp.tween_property(mark,"modulate:a",1.0,.10)
    stamp.parallel().tween_property(mark,"scale",Vector2.ONE,.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _english()->bool:return host.preferences.values.language=="en"
func _tr(zh:String,en:String)->String:return host._tr(zh,en)
func _acknowledge()->void:
    if accepted:return
    accepted=true;acknowledged.emit()
