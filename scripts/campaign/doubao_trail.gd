extends Control
## Tuesday's detour belongs to the cat's envelope. It is never a second
## delivery and it never seals the stairs, the diary or a later chapter.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Carry=preload("res://scripts/campaign/lantern_carry.gd")
const Beam=preload("res://scripts/campaign/violet_lantern.gd")
const INVITATION:={"speaker":"闹闹","speaker_en":"Naonao",
    "zh":"我也想给年糕回封信。你收工了还打这儿过吗？帮我看看写得行不行。","en":"I’d like to write back to Niangao. If you’re passing after work, could you read it and tell me what you think?"}
const PACKET:="res://assets/authoring/night_walk_1231/doubao.png"
const TROT:="res://assets/authoring/night_walk_1231/doubao_trot.png"
# All poses share a single world-space reference at the feet. The actual
# distance covered drives the stride, including the last few steps to a halt.
const POSES:=[Rect2(64,86,480,460),Rect2(680,90,480,460),Rect2(60,720,480,460),Rect2(680,720,480,460)]
const STEPS:=["asked","ink","lit","carrying","door","fed"]
const DISTANCE:=1530.0

static func available(j)->bool:
    if not j.active() or int(j.state.day)!=2 or int(j.state.minute)<1140:return false
    if not j.state.events.cat_letter.done or j.state.flags.get("cat_open","")!="naonao":return false
    return j.state.flags.get("doubao","") in ["asked","ink","lit","carrying","door"] and j.day_complete()

static func reminder(c)->bool:
    return c.host.view!="postal_loft" and available(c.journey) and c.journey.current_id().is_empty() and c.journey.state.attic.get("2",[]).is_empty()

static func caption(c,brief:bool)->String:
    var g=c.host
    if c.journey.state.flags.doubao in ["door","carrying"]:
        if brief:return g._tr("把鱼干带回\n海阶", "Take the fish\nto Sea Steps")
        return g._tr("带豆包回海阶，闹闹还在家门口等着。","Take Doubao home to Sea Steps. Naonao’s waiting at the door.")
    if c.journey.state.flags.doubao in ["ink","lit"]:
        if brief:return g._tr("去海阶\n找豆包","Sea Steps\nFind Doubao")
        return g._tr("豆包叼走了鱼干。闹闹把灯留在海阶的家门口了。","Doubao ran off with the fish. Naonao has the lantern at her door at Sea Steps.")
    if c.at("residential"):
        if brief:return g._tr("找闹闹\n或回邮局","Naonao or\nthe post office")
        return g._tr("闹闹想让我看一眼回信。她就在门口。","Naonao wanted me to read her reply. There she is at the door.")
    if brief:return g._tr("海阶找闹闹\n或回阁楼","Sea Steps\nor the attic")
    return g._tr("闹闹想让我看看她给年糕的回信。可以绕去海阶，也可以回邮局休息。","Naonao asked me to read her reply to Niangao. I could stop at Sea Steps or head back to the post office.")

static func change(j,step:String)->bool:
    if not available(j) or STEPS.find(step)!=STEPS.find(j.state.flags.doubao)+1:return false
    var before:Dictionary=j.state.duplicate(true)
    j.state.flags.doubao=step
    if step=="fed":
        for entry:Dictionary in j.state.journal:
            if entry.id=="cat_letter":entry.text=j.journal_note("cat_letter",false)
    if j.save():return true
    j.state=before
    return false

static func visit(c,via_cue:bool)->void:
    var j=c.journey
    var g=c.host
    match j.state.flags.doubao:
        "asked":
            c._talk({"speaker":"闹闹","ambient":true,"turns":[
                {"speaker":"闹闹","zh":"安妮！我跟豆包谈好了，拿袋鱼干赔给年糕。可我一转身……","en":"Anne! Doubao and I had our little chat. A bag of dried fish for Niangao, we agreed. Then I turned my back…"},
                {"speaker":"Anne","zh":"鱼干呢？","en":"Where’s the bag?"},
                {"speaker":"闹闹","zh":"豆包叼跑了。临走还在回信上踩了一脚。","en":"Doubao ran off with it. Stepped right on my letter on the way out."},
                {"speaker":"Anne","zh":"这是白天那只信封。你写在哪儿了？","en":"That’s the envelope I brought you. Where did you write it?"},
                {"speaker":"闹闹","zh":"背面。我用荧光粉写的，想给年糕一封密信。用这盏灯就能看见啦。","en":"On the back. I used fluorescent powder so it’d be a secret letter, just for Niangao. Here, try my lantern."}
            ]},func()->bool:
                if not change(j,"ink"):return false
                begin(g)
                return true,via_cue)
        "ink","lit":begin(g)
        "carrying","door":
            if j.state.flags.doubao=="carrying" and not change(j,"door"):
                g._show_save_problem(c.localized_error(j.last_error))
                return
            c._talk({"speaker":"闹闹","ambient":true,"turns":[
                {"speaker":"Anne","zh":"喏，袋子都没咬破。回信我也看了，能寄了。","en":"Here you go. Not a single tooth mark. And I think your letter’s ready to send."},
                {"speaker":"闹闹","zh":"可我还没替它签名呢。","en":"But I haven’t signed his name yet."},
                {"speaker":"Anne","zh":"那枚大爪印呀。豆包自己签了。","en":"See that big paw print? Doubao signed it himself."},
                {"speaker":"闹闹","zh":"……也是。来，豆包，坐我脚边。咱俩等年糕吃完。","en":"Oh! He did. Here, Doubao. Sit by me. We’ll wait till Niangao’s finished."}
            ]},func()->bool:
                if not change(j,"fed"):return false
                g._close(true)
                c.refresh_street_residents()
                c._refresh_task_caption()
                return true,via_cue)

static func begin(g)->void:
    g._close()
    var trail=load("res://scripts/campaign/doubao_trail.gd").new()
    trail.name="DoubaoTrail"
    trail.host=g
    g.modal=trail
    UI.place(trail,g,Rect2(0,0,1600,900))
    trail.setup()

var host
var desk:Control
var caption_line:Label
var holder:Carry
var reaching:=-1.0
var quiet:=0.0
var offered_help:=false
var walking_started:=false
var changing:=false
var close:Button
var road:Control
var bounds:Rect2
var gate:float
var dog:TextureRect
var costume:Control
var features:TextureRect
var original_loop:Vector2
var bag:TextureRect
var ground:Control
var last_x:float
var sitting:Texture2D
var stride:Array[AtlasTexture]=[]
var trot:=0.0
var pause:=0.0
var near:=false
var returning:=false
var advancing:=false
var walked:=0.0
var hidden_hud:Array[CanvasItem]=[]
var behind_paper:Array[CanvasItem]=[]
var tip_time:=0.0

func setup()->void:
    road=host._street_road
    var walker=host.walker
    walker.cancel()
    walker.manual_enabled=false
    bounds=walker.walk_bounds
    gate=host.campaign._anchor("residential")+64
    for item:CanvasItem in [road.get_node_or_null("RoadMapReturn"),host.stage.get_node_or_null("AuthoredQuickbar")]:
        if is_instance_valid(item) and item.visible:
            item.hide()
            hidden_hud.append(item)
    z_index=10
    mouse_filter=MOUSE_FILTER_STOP
    close=UI.tool_close(self,Vector2(1484,40),request_close)
    close.name="SetDownLamp"
    close.accessibility_name=host._tr("放下紫光灯","Set down the lantern")
    caption_line=UI.label(self,"",Rect2(140,40,1320,64),30,Color("fff6df"))
    caption_line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption_line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    caption_line.mouse_filter=MOUSE_FILTER_IGNORE
    caption_line.add_theme_constant_override("outline_size",8)
    caption_line.add_theme_color_override("font_outline_color",Color("212441"))
    if host.campaign.journey.state.flags.doubao=="lit":
        follow()
    else:
        # As in the letter close-ups, keep the street but clear the two
        # figures whose shoes would otherwise stick out below the paper.
        for person:CanvasItem in [walker,road.world.get_node_or_null("Naonao")]:
            if is_instance_valid(person) and person.visible:
                behind_paper.append(person)
                person.hide()
        desk=Beam.new()
        desk.name="VioletEnvelope"
        UI.place(desk,self,Rect2(0,0,1600,900))
        desk.prepare(host,depart)
        move_child(close,-1)
        move_child(caption_line,-1)
        desk.modulate.a=0.0
        var arrive:=desk.create_tween()
        arrive.tween_property(desk,"modulate:a",1.0,.28).set_trans(Tween.TRANS_SINE)

func depart()->void:
    if not is_instance_valid(desk) or not desk.is_inside_tree() or not desk.readable():return
    if changing or not advance("lit"):return
    changing=true
    desk.next.disabled=true
    host.sound.play("paper")
    follow()
    host.walker.manual_enabled=false
    holder.lamp.hide()
    # Light reaches the cobbles only as the lantern settles into her hand.
    ground.modulate.a=0.0
    var glass:TextureRect=desk.glass
    var grip:Vector2=get_global_transform().affine_inverse()*holder.get_global_transform()*holder.light_hand
    glass.reparent(self)
    glass.pivot_offset=glass.size*Carry.BAIL
    glass.mouse_filter=MOUSE_FILTER_IGNORE
    var lift:=create_tween().set_parallel()
    lift.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    create_tween().tween_property(ground,"modulate:a",1.0,.23).set_delay(.37).set_trans(Tween.TRANS_SINE)
    lift.tween_property(desk,"modulate:a",0.0,.35)
    lift.tween_property(desk,"position:y",64.0,.38)
    lift.tween_property(glass,"position",grip-glass.pivot_offset,.46)
    lift.tween_property(glass,"scale",holder.lamp.size/glass.size,.46)
    # The last fraction of the glow can overlap the first step.
    await lift.finished
    glass.queue_free()
    desk.queue_free()
    desk=null
    holder.lamp.show()
    changing=false
    host.walker.manual_enabled=true

func advance(step:String)->bool:
    if change(host.campaign.journey,step):
        host._clear_save_problem()
        return true
    host._show_save_problem(host.campaign.localized_error(host.campaign.journey.last_error))
    return false

func show_neighbours()->void:
    for person:CanvasItem in behind_paper:
        if is_instance_valid(person):person.show()
    behind_paper.clear()

func follow()->void:
    show_neighbours()
    var walker=host.walker
    last_x=walker.foot.x
    walker.walk_bounds=Rect2(gate-305,872,DISTANCE+380,0)
    close.focus_mode=FOCUS_CLICK
    walker.manual_enabled=true
    ground=Control.new()
    ground.name="VioletPrints"
    ground.mouse_filter=MOUSE_FILTER_IGNORE
    ground.z_index=0
    UI.place(ground,road.world,Rect2(Vector2.ZERO,road.world.size))
    ground.draw.connect(paint_road)
    var sheet:=load(PACKET) as Texture2D
    dog=sprite("Doubao",sheet,Rect2(60,60,750,803),Rect2(gate+DISTANCE+162,692,164,176))
    sitting=dog.texture
    var side:=load(TROT) as Texture2D
    for area:Rect2 in POSES:
        var pose:=AtlasTexture.new()
        pose.atlas=side
        pose.region=area
        pose.filter_clip=true
        stride.append(pose)
    bag=sprite("DriedFish",sheet,Rect2(1010,215,632,524),Rect2(Vector2(gate+DISTANCE+54,808),Carry.PACKET_SIZE))
    bag.z_index=walker.z_index+3
    Carry.tie(bag)
    holder=Carry.new()
    holder.equip(walker,Beam.ICON)
    dog.material=holder.reflection
    costume=Control.new()
    costume.name="LittleGhost"
    costume.mouse_filter=MOUSE_FILTER_IGNORE
    costume.material=ShaderMaterial.new()
    costume.material.shader=Carry.LIGHT
    costume.material.set_shader_parameter("cotton",true)
    dog.add_child(costume)
    costume.draw.connect(drape)
    features=TextureRect.new()
    features.name="EarsEyesNose"
    features.mouse_filter=MOUSE_FILTER_IGNORE
    features.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    features.material=ShaderMaterial.new()
    features.material.shader=Carry.LIGHT
    features.material.set_shader_parameter("features",true)
    dog.add_child(features)
    bag.material=holder.reflection
    bag.get_node("Twine").material=holder.reflection
    aim()
    say("")

func sprite(id:String,sheet:Texture2D,region:Rect2,rect:Rect2)->TextureRect:
    var texture:=AtlasTexture.new()
    texture.atlas=sheet
    texture.region=region
    texture.filter_clip=true
    var item:=UI.texture(road.world,"",rect)
    item.name=id
    item.texture=texture
    item.z_index=1
    return item

func say(words:String,seconds:float=0.0)->void:
    caption_line.text=words
    caption_line.modulate.a=1.0
    tip_time=seconds

func allows_world_walk()->bool:
    return is_instance_valid(ground) and not advancing and not changing and reaching<0.0

func _exit_tree()->void:
    show_neighbours()
    for item:CanvasItem in hidden_hud:
        if is_instance_valid(item):item.show()
    if is_instance_valid(host.walker):
        host.walker.cancel()
        host.walker.walk_bounds=bounds
    if is_instance_valid(holder):holder.release()
    for item:Control in [ground,dog,bag]:
        if is_instance_valid(item):
            item.hide()
            item.queue_free()

func request_close()->void:
    if advancing:return
    host._close(true)
    host.campaign._refresh_task_caption()


func follow_bag(target:float,delta:float)->void:
    var previous:=dog.position.x
    var x:=move_toward(previous,target,delta*304.0)
    var step:=absf(x-previous)
    if step>.001:
        pause=0
        trot=fmod(trot+step,124.0)
        dog.flip_h=x>previous
        dog.texture=stride[int(trot/31.0)]
        dog.size=Vector2(170,163)
        dog.position=Vector2(x,705)
    else:
        pause+=delta
        if pause>.44 and dog.texture!=sitting:
            dog.texture=sitting
            dog.flip_h=false
            dog.size=Vector2(164,176)
            dog.position=Vector2(x,692)

func _process(delta:float)->void:
    if changing and is_instance_valid(holder):
        holder.advance(delta)
        holder.cast_light(0.0)
        return
    if is_instance_valid(holder) and not changing:
        if reaching>=0.0:
            reaching+=delta
            holder.advance(delta)
            if not returning:
                # Raise only the loose handle. The paper packet remains
                # on the paving until the original fist meets the loop.
                var lift:=smoothstep(.08,.21,reaching)
                var wrist:Vector2=holder.position+holder.bag_hand
                bag.position=original_loop.lerp(wrist,lift)-Carry.LOOP
            if reaching>=.22 and not returning:
                if not advance("carrying"):
                    bag.position=original_loop-Carry.LOOP
                    reaching=-1
                    host.walker.manual_enabled=true
                    return
                holder.take(bag)
                returning=true
                host.sound.play("paper")
                say("")
                quiet=0
            if reaching>=.44:
                reaching=-1
                host.walker.manual_enabled=true
            aim()
            return
        holder.advance(delta)
    if not allows_world_walk():return
    if tip_time>0:
        tip_time=maxf(0.0,tip_time-delta)
        caption_line.modulate.a=minf(1.0,tip_time*2.5)
    var foot:Vector2=host.walker.foot
    var dx:=absf(foot.x-last_x)
    # Discontinuous scene placement must not count as a step on this road.
    if dx<75.0:walked+=dx
    if dx>.1:
        quiet=0
        if offered_help or not walking_started:say("")
        walking_started=true
        offered_help=false
    else:
        quiet+=delta
        if near and not returning and not offered_help and quiet>1.0:
            offered_help=true
            say(host._tr("拿起鱼干袋  ·  E","Pick up the dried fish  ·  E"),3.0)
        if not offered_help and quiet>3.5 and (returning or not near):
            offered_help=true
            if returning:say(host._tr("豆包在等我带它回家。","Doubao’s waiting for me to lead him home."),3.0)
            else:say(host._tr("点路面或按方向键走动。","Click the road or use the arrow keys to walk."),3.0)
    last_x=foot.x
    if returning:
        follow_bag(foot.x+104,delta)
        if foot.x<=gate+33 and dog.position.x<=gate+175:
            host.walker.cancel()
            if advance("door"):
                advancing=true
                finish.call_deferred()
            else:
                returning=false
                advancing=true
                # Keep the carrier in view on failure. The packet has already
                # been saved, so leaving here can be retried at the doorstep.
                host._close()
            return
    else:
        var reached:=foot.x>gate+DISTANCE-155 and walked>DISTANCE-300
        if reached!=near:
            near=reached
            if near:
                host.sound.play("dog")
                quiet=0
                offered_help=false
                say("")
            else:say("",.1)
        if foot.x<gate-153 and dx>0.0:
            say(host._tr("脚印到这儿就断了。","The prints stop here."),2.0)
    aim()

func finish()->void:
    if is_inside_tree() and host.modal==self:
        var c=host.campaign
        host._close()
        visit(c,true)

func aim()->void:
    var street:Color=host.walker.modulate
    dog.self_modulate=street
    features.modulate=street
    if features.texture!=dog.texture or features.flip_h!=dog.flip_h:
        features.texture=dog.texture
        features.flip_h=dog.flip_h
        features.size=dog.size
        costume.queue_redraw()
    costume.material.set_shader_parameter("night",street)
    for layer:CanvasItem in [costume,features]:
        layer.material.set_shader_parameter("strength",ground.modulate.a)
        layer.material.set_shader_parameter("wick",holder.lamp.get_global_transform()*(holder.lamp.size*Carry.GLASS))
    if not returning:bag.modulate=street
    holder.cast_light(ground.modulate.a)
    ground.queue_redraw()

func cotton(points:Array,tint:String)->void:
    var points_2d:=PackedVector2Array()
    for index in range(0,points.size(),2):points_2d.append(Vector2(points[index],points[index+1]))
    costume.draw_colored_polygon(points_2d,Color(tint))

func drape()->void:
    # A loose white handkerchief, cut around the ears. Use the actual
    # atlas pose underneath for the eyes, muzzle, ears, feet and tail.
    var x:float=dog.size.x if dog.flip_h else 0.0
    costume.draw_set_transform(Vector2(x,0),0,Vector2(-1 if dog.flip_h else 1,1))
    if dog.texture==sitting:
        cotton([18,80,24,43,35,22,53,8,78,0,101,4,125,17,137,40,143,79,140,97,145,126,158,150,145,156,131,151,116,160,102,156,91,162,72,158,58,162,44,155,32,157,14,150,5,152,15,126,20,96],"fff5de")
        cotton([19,90,30,109,57,124,41,139,31,157,15,150,5,152,15,126],"cac8cd")
        cotton([128,110,140,94,145,127,158,150,145,156,132,151,116,160,125,144],"c6c2cb")
        cotton([48,114,67,119,92,124,117,118,105,127,82,130,63,125],"dfdce0")
        cotton([60,134,57,162,44,155],"d7d6d9")
        cotton([101,134,109,158,99,156,90,162],"d5d2d7")
    else:
        var h:float=[3,0,-3,-1][stride.find(dog.texture)]
        cotton([10,69,23,34,41,16,62,8,81,7,100,15,119,32,126,60,135,92,149,100,158,114,165,128+h,151,135+h,135,130+h,118,137,106,134,88,141,71,136,58,140,45,133+h,51,114,32,106,17,93],"fff5de")
        cotton([31,104,59,109,87,103,68,115,57,130,45,133+h,51,114],"d3d2d6")
        cotton([86,141,104,110,102,130,115,136,104,134],"d3d1d6")
        cotton([131,104,151,118,165,128+h,151,135+h,135,130+h],"c5c4cb")
    costume.draw_set_transform(Vector2.ZERO)

# All footprints have fixed positions on the road. A dog runs in paired
# strides, leaving less of the powder as it gets farther from the door.
const STRIDE:=[0,61,127,185,259,320,396,456,521,578,651,719,783,842,916,987,1064,1129,1201,1265,1336,1396,1452,1502]

func patch(at:Vector2,radii:Vector2,tint:Color)->void:
    ground.draw_set_transform(at,0,radii)
    var shade:=tint
    # A feathered pool on the same scale as the paving stones.
    for i:int in 9:
        shade.a=tint.a*(.045+.018*i)
        ground.draw_circle(Vector2.ZERO,1.0-.091*i,shade)
    ground.draw_set_transform(Vector2.ZERO)

func paint_road()->void:
    if not is_instance_valid(holder):return
    var origin:=holder.flame()
    var here:=Vector2(origin.x+41.0*host.walker._facing,855)
    patch(here,Vector2(273,62),Color("c3a1ff81"))
    patch(origin,Vector2(84,68),Color("cea3ff57"))
    # Shadows stay grounded when the lamp swings. The penumbra shifts
    # away from the wick, while the small contact patch stays underfoot.
    var dog_x:=dog.position.x+dog.size.x*.5
    var offset:=clampf((dog_x-origin.x)*.12,-23,23)
    patch(Vector2(dog_x+offset,862),Vector2(113,21),Color("1d193b77"))
    patch(Vector2(dog_x,862),Vector2(83,12),Color("16133081"))
    patch(Vector2(host.walker.foot.x,869),Vector2(77,13),Color("1e19395a"))
    if not returning:
        patch(Vector2(bag.position.x+38,868),Vector2(62,14),Color("251932b9"))
    for i:int in STRIDE.size():
        var across:float=1.0 if i%2 else -1.0
        var foot:=Vector2(gate+93+STRIDE[i],853+sin(i*.54)*8.0+across*(9+cos(i*.85)*3))
        var range_x:=absf(foot.x-here.x)
        if range_x>=253:continue
        var intensity:float=(1.0-smoothstep(68.0,253.0,range_x))*(.90-.24*i/STRIDE.size())
        if returning:intensity*=.38
        var angle:=PI*.5+across*.11+sin(i*.72)*.08
        Beam.print_pad(ground,foot,angle,intensity,1.06+sin(i*1.67)*.084,true,i)

func pickup()->void:
    if not near or returning or not allows_world_walk():return
    # The near hand closes on the loop at the ground, not at the point
    # where the player first spots Doubao. The approach can be cancelled.
    host.walker.walk_to(Vector2(bag.position.x+3,872),reach_for_loop)

func reach_for_loop()->void:
    if not allows_world_walk() or returning or not near:return
    mouse_default_cursor_shape=CURSOR_ARROW
    if absf(host.walker.foot.x-bag.position.x-3)>5.0:return
    host.walker.manual_enabled=false
    host.walker.face_towards(Vector2(gate,872))
    original_loop=bag.position+Carry.LOOP
    reaching=0.0
    say("")

func _gui_input(event:InputEvent)->void:
    if not allows_world_walk():return
    if event is InputEventMouseMotion and not returning:
        var hover:Vector2=road.world.get_global_transform().affine_inverse()*(get_global_transform()*event.position)
        mouse_default_cursor_shape=CURSOR_POINTING_HAND if bag.get_rect().grow(25).has_point(hover) or dog.get_rect().has_point(hover) else CURSOR_ARROW
    if event is InputEventMouseButton and event.pressed and not event.canceled:
        if event.button_index==MOUSE_BUTTON_RIGHT:
            host.walker.cancel()
        elif event.button_index==MOUSE_BUTTON_LEFT:
            var point:Vector2=road.world.get_global_transform().affine_inverse()*(get_global_transform()*event.position)
            if not returning and (bag.get_rect().grow(34).has_point(point) or dog.get_rect().has_point(point)):
                host.walker.walk_to(Vector2(bag.position.x+3,872),reach_for_loop)
            else:
                host.walker.walk_to(Vector2(point.x,872))
        accept_event()

func _input(event:InputEvent)->void:
    if not is_inside_tree() or not event is InputEventKey or not event.pressed or event.echo:return
    if event.keycode==KEY_ESCAPE:
        get_viewport().set_input_as_handled()
        request_close()
    elif allows_world_walk() and event.keycode in [KEY_E,KEY_ENTER,KEY_SPACE] and near and not returning:
        get_viewport().set_input_as_handled()
        pickup()
    elif allows_world_walk() and event.keycode==KEY_M:
        get_viewport().set_input_as_handled()
        say(host._tr("放下灯再展开地图。","Set down the lantern to open the map."),2.5)
