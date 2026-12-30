extends Control
## Accessories on the normal street drawing. Points are in the source
## walk frames, before the movie's upper-body registration and foot anchor.
const UI=preload("res://scripts/ui/paper_ui.gd")
const GLASS_SHADER=preload("res://scripts/campaign/lantern_glass.gdshader")
const LIGHT=preload("res://scripts/campaign/lantern_light.gdshader")
const LAMP_EDGE:=92.0
var reflection:ShaderMaterial
const FAR:=[Vector2(631,1199),Vector2(626,1178),Vector2(926,1251),Vector2(1009,1226)]
const NEAR:=[Vector2(987,1153),Vector2(893,1311),Vector2(757,1376),Vector2(552,1340)]
const BAIL:=Vector2(.494,.094)
const GLASS:=Vector2(.494,.626)
const LOOP:=Vector2(38.5,-16)
const PACKET_SIZE:=Vector2(77,64)
var actor
var lamp:TextureRect
var bundle:TextureRect
var pose:=3
var registration:=Vector2.ZERO
var source_anchor:Vector2
var light_hand:Vector2
var bag_hand:Vector2
var pendulum:=0.0
var swing_speed:=0.0
var packet_angle:=0.0
var prev_speed:=0.0
var speed:=0.0
var last_side:=1.0
var scale_px:=1.0

func equip(walker,icon:String)->void:
    actor=walker
    name="LanternCarrier"
    mouse_filter=MOUSE_FILTER_IGNORE
    show_behind_parent=true
    walker.add_child(self)
    walker.lantern_in_hand=true
    walker.queue_redraw()
    reflection=ShaderMaterial.new()
    reflection.shader=LIGHT
    texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    lamp=UI.texture(self,icon,Rect2(0,0,LAMP_EDGE,LAMP_EDGE))
    lamp.name="CarriedVioletLamp"
    lamp.pivot_offset=lamp.size*BAIL
    lamp.show_behind_parent=true
    lamp.material=ShaderMaterial.new()
    lamp.material.shader=GLASS_SHADER
    lamp.mouse_filter=MOUSE_FILTER_IGNORE
    add_glow(lamp)
    advance(0.0)

func release()->void:
    if is_instance_valid(actor):
        actor.lantern_in_hand=false
        actor._walk_material.set_shader_parameter("lamp_power",0.0)
        actor.queue_redraw()
    hide()
    queue_free()

static func tie(packet:TextureRect)->void:
    var cord:=Line2D.new()
    cord.name="Twine"
    cord.points=PackedVector2Array([Vector2(12,4),Vector2(22,-7),LOOP,Vector2(54,-8),Vector2(65,4)])
    cord.width=3.6
    cord.joint_mode=Line2D.LINE_JOINT_ROUND
    cord.antialiased=true
    cord.default_color=Color("e2b580")
    cord.show_behind_parent=true
    packet.add_child(cord)
    packet.pivot_offset=LOOP

func take(packet:TextureRect)->void:
    bundle=packet
    packet.reparent(self,false)
    packet.z_index=1
    packet.show_behind_parent=false
    var cord:=packet.get_node("Twine") as Line2D
    # The outside arm and bag pass in front of the boots. The loop enters
    # the fist at both sides and its centre is obscured by the fingers.
    cord.points=PackedVector2Array([Vector2(12,4),Vector2(22,-7),Vector2(30,-10)])
    var far:=cord.duplicate() as Line2D
    far.name="TwineEnd"
    far.points=PackedVector2Array([Vector2(47,-10),Vector2(54,-7),Vector2(65,4)])
    packet.add_child(far)
    # Its new parent already carries the same night tint as the street.
    packet.modulate=Color.WHITE
    packet.position=bag_hand-LOOP
    packet.rotation=0.0
    packet_angle=0.0

func socket(point:Vector2)->Vector2:
    # Invert the upper registration applied by courier_walk.gdshader.
    var uv:=point.y/1920.0
    var shift:=registration*(1.0-smoothstep(.58,.80,uv))
    return (point+shift-source_anchor)*scale_px*Vector2(actor._facing,1.0)

func advance(delta:float)->void:
    position=actor.foot
    var side:float=actor._facing
    var v:float=actor.velocity.x
    var dt:=minf(delta,.05)
    var t:float=actor.carry_time()
    var cycle:float=TAU*3.0*t/actor._cycle_seconds
    pose=actor._frame_for_time(t)
    var geometry:Dictionary=actor._frame_geometry[actor._walk_keys[pose]]
    source_anchor=Vector2(geometry.foot_anchor_px[0],geometry.foot_anchor_px[1])
    scale_px=actor.actor_height/float(geometry.reference_height_px)
    registration=actor.walk_shift(t)
    speed=move_toward(speed,clampf(absf(v)/230.0,0,1),dt*7)
    light_hand=socket(FAR[pose%4])
    bag_hand=socket(NEAR[pose%4])
    if side!=last_side:
        prev_speed=v
        swing_speed=0
        pendulum=0
        packet_angle=0
    last_side=side
    # Damped pendulum responds to acceleration and braking. Pivots stay
    # exactly under the two painted fists even when the carrier reverses.
    swing_speed+=clampf((v-prev_speed)*.009,-2.8,2.8)
    swing_speed+=(-102.0*pendulum-8.5*swing_speed+sin(cycle)*side*speed*6.4)*dt
    pendulum=clampf(pendulum+swing_speed*dt,-.32,.32)
    packet_angle=lerpf(packet_angle,pendulum*.66,1.0-exp(-13.0*dt))
    prev_speed=v
    lamp.position=light_hand-lamp.pivot_offset
    lamp.rotation=pendulum
    if is_instance_valid(bundle):
        bundle.position=bag_hand-LOOP
        bundle.rotation=packet_angle
    queue_redraw()

func cast_light(power:float)->void:
    var wick:Vector2=lamp.get_global_transform()*(lamp.size*GLASS)
    actor._walk_material.set_shader_parameter("wick",wick)
    actor._walk_material.set_shader_parameter("lamp_power",power)
    reflection.set_shader_parameter("wick",wick)
    reflection.set_shader_parameter("strength",power)

static func add_glow(glass:TextureRect)->void:
    var glow:=ColorRect.new()
    glow.name="WickLight"
    glow.mouse_filter=MOUSE_FILTER_IGNORE
    glow.show_behind_parent=true
    glass.add_child(glow)
    glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    glow.anchor_left=GLASS.x-1.44
    glow.anchor_right=GLASS.x+1.44
    glow.anchor_top=GLASS.y-1.44
    glow.anchor_bottom=GLASS.y+1.44
    glow.material=ShaderMaterial.new()
    glow.material.shader=preload("res://scripts/campaign/wick_light.gdshader")

func flame()->Vector2:
    return position+lamp.get_transform()*(lamp.size*GLASS)
