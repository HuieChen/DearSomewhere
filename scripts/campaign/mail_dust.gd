extends Control
## The dust is attached to the envelope's face in paper coordinates.
const AREA := Vector2(616,374)
const PATCH_COUNT := 7
const Mail = preload("res://scripts/campaign/authored_mail.gd")
var english := false
var coverage: Array[float] = []
var powder:ColorRect
var writing:Label
# Three paper pixels per texel. Only the address strip needs a history.
const STRIP := Rect2(120,127,384,96)
const WIDTH := 128
const HEIGHT := 32
var residue := PackedByteArray()
var mask:ImageTexture
var brushed:=false
var settling:=false

static func remaining(saved:Dictionary)->Array[float]:
    var cleaned: Array = saved.get("done",[])
    var amount: Array = saved.get("dust",[])
    var old_wipes:=Marshalls.base64_to_raw(str(saved.get("wipes","")))
    var result: Array[float] = []
    for i in PATCH_COUNT:
        var value:=1.0
        if i in cleaned:value=0.0
        elif i<amount.size():value=clampf(float(amount[i]),0.0,1.0)
        elif old_wipes.size()==260*128:
            var sample:=Vector2i((patch(i)+Vector2(18,0))/3.0)
            value=float(old_wipes[sample.y*260+sample.x])/255.0
        result.append(value)
    return result

static func patch(i:int)->Vector2:
    return Vector2(172+i*47,175+sin(i*1.9)*6)

static func saved_coverage(journey,id:String)->Array[float]:
    if id!="mayor":return []
    var record:Dictionary=journey.state.events.get(id,{})
    var answer:Dictionary=record.get("work",{}).get("0",{}).get("answer",{})
    if int(record.get("step",0))>0 or record.get("done",false) or answer.get("exterior_restored",false) or 0 in answer.get("seen",[]):
        return [0.0,0.0,0.0,0.0,0.0,0.0,0.0]
    return remaining(answer.get("exterior",{}))

static func saved_trail(journey)->String:
    var entry:Dictionary=journey.state.events.get("mayor",{})
    var answer:Dictionary=entry.get("work",{}).get("0",{}).get("answer",{})
    return str(answer.get("exterior",{}).get("bristles",""))

static func on_carried(face:Control,journey,id:String,en:bool)->void:
    if id=="mayor":attach(face,saved_coverage(journey,id),en,saved_trail(journey))

static func attach(face:Control,amount:Array[float],en:bool,history:String="")->Control:
    if amount.is_empty():return null
    if amount.max()<=0.0:
        Mail.add_civic_address(face,en)
        return null
    var dust:Control=load("res://scripts/campaign/mail_dust.gd").new()
    dust.name="EnvelopeDust"
    dust.mouse_filter=MOUSE_FILTER_IGNORE
    dust.english=en
    dust.coverage=amount
    var bounds:=Mail.stock_bounds(face)
    dust.position=bounds.position
    dust.size=AREA
    dust.scale=bounds.size/AREA
    dust.residue=Marshalls.base64_to_raw(history)
    dust.brushed=dust.residue.size()==WIDTH*HEIGHT
    if not dust.brushed:
        dust._seed_legacy_strip()
    if dust.brushed or amount.min()<1.0:dust._place_ink(face)
    face.add_child(dust)
    return dust

# Only historical saves lack the two-dimensional trail. Reconstruct once,
# never let the seven completion samples uncover untouched rows on a new wipe.
func _seed_legacy_strip()->void:
    residue.resize(WIDTH*HEIGHT)
    residue.fill(255)
    if coverage.min()>=1.0:return
    for x in WIDTH:
        var lane:=clampf((STRIP.position.x+x*3+1.5-patch(0).x)/47.0,0.0,PATCH_COUNT-1)
        var left:=floori(lane)
        var value:=lerpf(coverage[left],coverage[mini(left+1,PATCH_COUNT-1)],smoothstep(0.0,1.0,lane-left))
        for y in HEIGHT:residue[y*WIDTH+x]=roundi(value*255.0)

func _ready()->void:
    powder=ColorRect.new()
    powder.name="PowderOnPaper"
    powder.size=AREA
    powder.mouse_filter=MOUSE_FILTER_IGNORE
    var surface:=ShaderMaterial.new()
    surface.shader=preload("res://scripts/campaign/mail_dust.gdshader")
    powder.material=surface
    add_child(powder)
    refresh()

# Integrate the tip of the brush in the same units as the seven completion
# checks. Keep these separately so a legacy save still completes normally.
func sweep(a:Vector2,b:Vector2)->void:
    var distance:=a.distance_to(b)
    var steps:=maxi(1,ceili(distance/6.0))
    var radius:=Vector2.ONE*34.0/scale
    var clip:=Rect2i(0,0,WIDTH,HEIGHT)
    if not Rect2(a,b-a).abs().grow(35.0).intersects(Rect2(position+STRIP.position*scale,STRIP.size*scale)):return
    for step in steps:
        var pos:Vector2=(a.lerp(b,(step+.5)/steps)-position)/scale-STRIP.position
        var box:=Rect2i(((pos-radius)/3.0).floor(),(radius*(2.0/3.0)).ceil()+Vector2.ONE).intersection(clip)
        for y in range(box.position.y,box.end.y):
            for x in range(box.position.x,box.end.x):
                var index:=y*WIDTH+x
                if residue[index]==0:continue
                var d:=((Vector2(x*3+1.5,y*3+1.5)-pos)*scale).length()
                var loss:=(1.0-smoothstep(5.0,34.0,d))*distance/steps
                var removed:=roundi(loss*255.0/72.0)
                if removed>0:
                    residue[index]=maxi(0,residue[index]-removed)
                    brushed=true

func _place_ink(face:Control)->void:
    # Share the address factory so the final ink never changes baseline.
    Mail.add_civic_address(face,english)
    writing=face.get_node("CivicAddress")
    writing.name="BrushedInk"
    writing.accessibility_name="Dust" if english else "浮灰"
    writing.material=ShaderMaterial.new()
    writing.material.shader=preload("res://scripts/campaign/mail_dust.gdshader")
    writing.material.set_shader_parameter("ink",true)

func refresh()->void:
    if settling:return
    if not writing and (coverage.min()<1.0 or brushed):
        _place_ink(get_parent())
        get_parent().move_child(writing,get_index())
    var image:=Image.create_from_data(WIDTH,HEIGHT,false,Image.FORMAT_R8,residue)
    if not mask:mask=ImageTexture.create_from_image(image)
    else:mask.update(image)
    for item in [powder,writing]:
        if not item:continue
        item.material.set_shader_parameter("trail",mask)
    if coverage.max()<=0.0:
        # The last loose grains lift off before the envelope changes hands.
        # Never swap in a second label or move the handwriting.
        settling=true
        writing.name="CivicAddress"
        writing.accessibility_name=""
        var lift:=create_tween().set_trans(Tween.TRANS_SINE)
        lift.tween_method(func(f:float):
            powder.material.set_shader_parameter("remaining",f)
            writing.material.set_shader_parameter("remaining",f),1.0,0.0,.24)
        lift.tween_callback(func():
            powder.hide()
            writing.material=null)
