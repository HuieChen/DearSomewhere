extends Control
## The dust is attached to the envelope's face in paper coordinates.
const AREA := Vector2(616,374)
const PATCH_COUNT := 7
const Mail = preload("res://scripts/campaign/authored_mail.gd")
const HAND = preload("res://scripts/campaign/envelope_trace.gd").HAND
const ADDRESS := "NANXING"
var coverage: Array[float] = []
var powder:ColorRect

static func remaining(saved:Dictionary)->Array[float]:
    var cleaned: Array = saved.get("done",[])
    var amount: Array = saved.get("dust",[])
    var result: Array[float] = []
    for i in PATCH_COUNT:
        result.append(0.0 if i in cleaned else clampf(float(amount[i]),0.0,1.0) if i<amount.size() else 1.0)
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

static func attach(face:Control,amount:Array[float])->Control:
    if amount.is_empty():return null
    var dust:Control=load("res://scripts/campaign/mail_dust.gd").new()
    dust.name="EnvelopeDust"
    dust.mouse_filter=MOUSE_FILTER_IGNORE
    dust.coverage=amount
    var bounds:=Mail.stock_bounds(face)
    dust.position=bounds.position
    dust.size=AREA
    dust.scale=bounds.size/AREA
    face.add_child(dust)
    return dust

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

func refresh()->void:
    if is_instance_valid(powder):
        powder.visible=coverage.max()>0.0
        powder.material.set_shader_parameter("coverage",PackedFloat32Array(coverage))
    queue_redraw()

func _draw()->void:
    for i in coverage.size():
        var opacity:=coverage[i]
        var centre:=patch(i)
        var ink:=Color("694d3d")
        ink.a=lerpf(.03,.88,smoothstep(.0,.85,1.0-opacity))
        draw_char(HAND,centre+Vector2(-10,11),ADDRESS[i],34,ink)
