extends Control
## Tuesday's detour belongs to the cat's envelope. It is never a second
## delivery and it never seals the stairs, the diary or a later chapter.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Beam=preload("res://scripts/campaign/violet_lantern.gd")
const INVITATION:={"speaker":"闹闹","speaker_en":"Naonao",
    "zh":"咦，刚才还趴在这儿呢。你送完信能陪我找找它吗？我一喊，它就当我在跟它捉迷藏。",
    "en":"He was right here a minute ago. Will you help me look for him after your round? He thinks we’re playing hide-and-seek when I call."}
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
    if c.at("residential"):
        if brief:return g._tr("找闹闹\n或回邮局","Naonao or\nthe post office")
        return g._tr("闹闹在家门口等我。也可以先回邮局休息。","Naonao’s at her door. I can also go back to the post office to rest.")
    if brief:return g._tr("海阶找闹闹\n或回阁楼","Sea Steps\nor the attic")
    return g._tr("闹闹约我去海阶找豆包。累了就回邮局上阁楼。","I can help Naonao find Doubao at Sea Steps, or turn in upstairs at the post office.")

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
                {"speaker":"闹闹","zh":"我正给门牌描夜光字，豆包突然蹿出来，踩翻了粉盒，还叼走了年糕的鱼干！","en":"I was painting glow-in-the-dark numbers on our door when Doubao dashed out, stepped in the powder and ran off with Niangao’s dried fish!"},
                {"speaker":"闹闹","zh":"袋子外头全是荧光粉。年糕也拿爪子蘸了点，在你送来的信封上写了几个字。","en":"There’s fluorescent powder all over the bag. Niangao dipped a paw in it and wrote something on the envelope you brought."},
                {"speaker":"闹闹","zh":"来，拿这盏紫光灯照照。","en":"Here, shine this violet lantern on it."}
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
                {"speaker":"Anne","zh":"袋子还没咬破。喏，年糕，拿好。","en":"No holes in the bag. Here you go, Niangao."},
                {"speaker":"闹闹","zh":"豆包，我喊你半天，你倒肯跟着一个纸袋回家。","en":"I called and called, Doubao. And you came all the way home for a paper bag."},
                {"speaker":"闹闹","zh":"来，坐我脚边。今天咱俩一起等年糕吃完。","en":"Come sit by my feet. You and I are going to wait till she’s finished."}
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
var lamp:TextureRect
var close:Button
var road:Control
var bounds:Rect2
var gate:float
var dog:TextureRect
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
var painted_x:float=INF
var painted_side:=0.0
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
        caption_line.text=host._tr("移动紫光灯，看看猫爪旁边。","Move the violet light around the paw seal.")

func depart()->void:
    if not is_instance_valid(desk) or not desk.is_inside_tree() or not desk.readable():return
    if not advance("lit"):return
    remove_child(desk)
    desk.queue_free()
    desk=null
    host.sound.play("paper")
    follow()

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
    walker.walk_bounds=Rect2(gate-305,872,DISTANCE+318,0)
    close.focus_mode=FOCUS_CLICK
    walker.manual_enabled=true
    ground=Control.new()
    ground.name="VioletPrints"
    ground.mouse_filter=MOUSE_FILTER_IGNORE
    ground.z_index=1
    UI.place(ground,road.world,Rect2(Vector2.ZERO,road.world.size))
    ground.draw.connect(paint_road)
    var sheet:=load(PACKET) as Texture2D
    dog=sprite("Doubao",sheet,Rect2(60,60,750,803),Rect2(gate+DISTANCE+123,692,164,176))
    sitting=dog.texture
    var side:=load(TROT) as Texture2D
    for area:Rect2 in POSES:
        var pose:=AtlasTexture.new()
        pose.atlas=side
        pose.region=area
        pose.filter_clip=true
        stride.append(pose)
    dog.modulate=Color("a9adda")
    bag=sprite("DriedFish",sheet,Rect2(1010,215,632,524),Rect2(gate+DISTANCE+48,784,106,88))
    bag.z_index=3
    lamp=UI.texture(road.world,Beam.ICON,Rect2(0,0,82,82))
    lamp.name="CarriedVioletLamp"
    lamp.z_index=4
    lamp.modulate=Color("c1b6ef")
    aim()
    say(host._tr("点地面或按方向键，沿着脚印走。","Click the ground or use the arrow keys to follow the prints."),4.5)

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
    return is_instance_valid(ground) and not advancing

func _exit_tree()->void:
    show_neighbours()
    for item:CanvasItem in hidden_hud:
        if is_instance_valid(item):item.show()
    if is_instance_valid(host.walker):
        host.walker.cancel()
        host.walker.walk_bounds=bounds
    for item:Control in [ground,dog,bag,lamp]:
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
    if not allows_world_walk():return
    if tip_time>0:
        tip_time=maxf(0.0,tip_time-delta)
        caption_line.modulate.a=minf(1.0,tip_time*2.5)
    var foot:Vector2=host.walker.foot
    var dx:=absf(foot.x-last_x)
    # Discontinuous scene placement must not count as a step on this road.
    if dx<75.0:walked+=dx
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
                say(host._tr("豆包！  点一下鱼干袋，或按 E 拿回来。","Doubao!  Click the bag or press E to pick it up."))
            else:say("",.1)
        if foot.x<gate-153 and dx>0.0:
            say(host._tr("这边没有脚印。","No prints this way."),2.5)
    aim()

func finish()->void:
    if is_inside_tree() and host.modal==self:
        var c=host.campaign
        host._close()
        visit(c,true)

func aim()->void:
    var foot:Vector2=host.walker.foot
    var sign_x:=1.0 if host.walker._facing>=0 else -1.0
    var sway:float=sin(foot.x*.043)*clampf(absf(host.walker.velocity.x)/180.0,0,1)
    lamp.pivot_offset=Vector2(41,8)
    lamp.position=foot+Vector2(51*sign_x-41,-127+sway*3)
    lamp.rotation=sway*.12
    if returning:
        bag.position=foot+Vector2(-43*sign_x-39,-118)
    else:
        bag.modulate=Color("8c91b0").lerp(Color("ffecd7"),clampf((foot.x-gate-DISTANCE+330.0)/160.0,0,1))
        dog.modulate=Color("8c91b0").lerp(Color("ede0dd"),clampf((foot.x-gate-DISTANCE+300.0)/220.0,0,1))
    if painted_x!=foot.x or painted_side!=sign_x or (returning and dog.position.x!=foot.x+104):
        painted_x=foot.x
        painted_side=sign_x
        ground.queue_redraw()

func paint_road()->void:
    if not is_instance_valid(lamp):return
    var origin:=lamp.position+Vector2(41,46)
    var here:=Vector2(origin.x,854)
    Beam.pool(ground,here,Vector2(312,53))
    ground.draw_colored_polygon(PackedVector2Array([origin+Vector2(-17,0),origin+Vector2(17,0),here+Vector2(180,5),here+Vector2(-180,5)]),Color("c19df516"))
    for i:int in 18:
        var print_at:=Vector2(gate+96+i*83,850+sin(i*.71)*10+(-12 if i%2 else 12))
        var intensity:=1.0-smoothstep(98,290,absf(print_at.x-here.x))
        if intensity<.01:continue
        if returning:intensity*=.35
        Beam.print_pad(ground,print_at,1.55+sin(i*.7)*.19,intensity,1.0 if i<12 else .86)
    if near and not returning:
        Beam.pool(ground,bag.position+Vector2(55,76),Vector2(88,20))
    ground.draw_set_transform(Vector2(dog.position.x+82,862),0,Vector2(1,.18))
    ground.draw_circle(Vector2.ZERO,91,Color("13183359"))
    ground.draw_set_transform(Vector2.ZERO)

func pickup()->void:
    if not near or returning or not advance("carrying"):return
    host.walker.cancel()
    returning=true
    bag.size=Vector2(78,65)
    aim()
    host.sound.play("paper")
    say(host._tr("跟上来啦。带豆包回闹闹家。","He’s following! Walk him home to Naonao."),5.0)

func _gui_input(event:InputEvent)->void:
    if not allows_world_walk():return
    if event is InputEventMouseButton and event.pressed and not event.canceled:
        if event.button_index==MOUSE_BUTTON_RIGHT:
            host.walker.cancel()
        elif event.button_index==MOUSE_BUTTON_LEFT:
            var point:Vector2=road.world.get_global_transform().affine_inverse()*(get_global_transform()*event.position)
            if not returning and (bag.get_rect().grow(34).has_point(point) or dog.get_rect().has_point(point)):
                if near:pickup()
                else:host.walker.walk_to(Vector2(gate+DISTANCE-30,872),pickup)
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

