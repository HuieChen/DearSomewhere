extends Control
## Only the lamp walk uses this stance. The courier in the supplied clip
## has both fists closed in pose 03. Keep those arms free of the mail
## held by the ordinary idle, with the same painted steps and expressions.
const UI=preload("res://scripts/ui/paper_ui.gd")
const GLASS_SHADER=preload("res://scripts/campaign/lantern_glass.gdshader")
const WALK=preload("res://scripts/rebuild/courier_walk.gdshader")
# Registration in the original 1200 x 1920 walk film. Join in the nape
# and the solid green of the shorts. Never stretch the face or boots.
const NECK:=[Vector2(804,946),Vector2(770,904),Vector2(766,862),Vector2(786,959)]
const FOOT:=Vector2(770,1905)
const HIP:=Vector2(740,1450)
const PALM:=Vector2(1009,1226)
const KNUCKLES:=Vector2(552,1340)
const BAIL:=Vector2(.494,.094)
const GLASS:=Vector2(.494,.626)
const LOOP:=Vector2(38.5,-16)
const PACKET_SIZE:=Vector2(77,64)
var actor
var lamp:TextureRect
var bundle:TextureRect
var arms:Texture2D
var step:Texture2D
var face:Texture2D
var head_frame:=2
var pose:=2
var old_tint:Color
var torso:Transform2D
var legs:Transform2D
var light_hand:Vector2
var bag_hand:Vector2
var pendulum:=0.0
var swing_speed:=0.0
var packet_angle:=0.0
var prev_speed:=0.0
var speed:=0.0
var lean:=0.0
var last_side:=1.0
var night_air:=0.0
var scale_px:=1.0

func equip(walker,icon:String)->void:
    actor=walker
    name="LanternCarrier"
    mouse_filter=MOUSE_FILTER_IGNORE
    z_index=2
    walker.add_child(self)
    old_tint=walker.self_modulate
    walker.self_modulate=Color(1,1,1,0)
    # self_modulate hides only the empty-handed drawing. Children keep the
    # actor's normal night palette, camera and world transform.
    arms=walker._poses["supplied_walk_03"]
    scale_px=walker.actor_height/1830.0
    material=ShaderMaterial.new()
    material.shader=WALK
    texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    lamp=UI.texture(self,icon,Rect2(0,0,76,76))
    lamp.name="CarriedVioletLamp"
    lamp.pivot_offset=lamp.size*BAIL
    lamp.show_behind_parent=true
    lamp.material=ShaderMaterial.new()
    lamp.material.shader=GLASS_SHADER
    lamp.mouse_filter=MOUSE_FILTER_IGNORE
    # A small amount of light is coming from inside the glass.
    lamp.self_modulate=Color(1.27,1.17,1.04)
    advance(0.0)

func release()->void:
    if is_instance_valid(actor):actor.self_modulate=old_tint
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
    packet.z_index=0
    packet.show_behind_parent=false
    var cord:=packet.get_node("Twine") as Line2D
    # The outside arm and bag pass in front of the boots. The loop enters
    # the fist at both sides and its centre is obscured by the fingers.
    cord.points=PackedVector2Array([Vector2(12,4),Vector2(22,-7),Vector2(30,-10)])
    var far:=cord.duplicate() as Line2D
    far.name="TwineEnd"
    far.points=PackedVector2Array([Vector2(47,-10),Vector2(54,-7),Vector2(65,4)])
    packet.add_child(far)
    packet.modulate=Color(1.29,1.15,.96)
    packet.position=bag_hand-LOOP
    packet.rotation=0.0
    packet_angle=0.0

func advance(delta:float,reach:float=0.0)->void:
    position=actor.foot
    var side:float=actor._facing
    var v:float=actor.velocity.x
    var dt:=minf(delta,.05)
    var moving:=absf(v)>1
    var t:float=actor._walk_time
    var cycle:float=TAU*3.0*t/actor._cycle_seconds
    night_air+=dt
    var idle_blink:=fmod(night_air,4.35)>4.21
    pose=actor._frame_for_time(t) if moving else 2
    head_frame=pose%4 if moving else (1 if idle_blink else 2)
    face=actor._poses[actor._walk_keys[pose if moving else head_frame]]
    step=actor._poses[actor._walk_keys[pose]]
    speed=move_toward(speed,clampf(absf(v)/230.0,0,1),dt*7)
    lean=lerpf(lean,(.046+.028*sin(cycle))*speed,1.0-exp(-15.0*dt))
    # Rotation about the hips lowers the near fist onto the twine before
    # the packet is reparented. Both sockets follow this same transform.
    var mirror:=Transform2D(0.0,Vector2(side,1.0)*scale_px,0,Vector2.ZERO)
    legs=mirror*Transform2D(0,-FOOT)
    var bob:float=sin(night_air*2.8)*3.0+cos(cycle*2.0)*speed*6.0
    torso=mirror*Transform2D(lean+reach*.054,HIP-FOOT+Vector2(0,bob+reach*78.0))*Transform2D(0,-HIP)
    light_hand=torso*PALM
    bag_hand=torso*KNUCKLES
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

func flame()->Vector2:
    return position+lamp.get_transform()*(lamp.size*GLASS)

func part(transform:Transform2D,art:Texture2D,source:Rect2)->void:
    draw_set_transform_matrix(transform)
    draw_texture_rect_region(art,source,source)

func _draw()->void:
    if not is_instance_valid(step):return
    part(legs,step,Rect2(0,1428,1200,492))
    part(torso,arms,Rect2(0,956,1200,509))
    var offset:Vector2=NECK[3]-NECK[head_frame]
    part(torso*Transform2D(0,offset),face,Rect2(0,0,1200,NECK[head_frame].y+1))
    draw_set_transform(Vector2.ZERO)
