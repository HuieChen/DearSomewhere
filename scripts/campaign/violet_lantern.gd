extends Control
## The wax and whiskers are the ones already on Niangao's envelope.
## Two runs of powder, left and right of the seal, retain their afterglow.
const UI=preload("res://scripts/ui/paper_ui.gd")
const ICON:="res://assets/authoring/night_walk_1231/violet_lantern.png"
const CAT:="res://assets/authoring/campaign_mail_20261204/cat_closed.png"
const LEFT:=Vector2(592,476)
const RIGHT:=Vector2(1036,441)
const SEAL:=Vector2(810,454)
const HAND=preload("res://scripts/campaign/envelope_trace.gd").HAND
var beam:=SEAL
var found:=[false,false]
var script_lines:Array[Label]=[]
var light:Control
var glass:TextureRect
var next:Button
var hint:Label
var host

static func pool(p:Control,pos:Vector2,radii:Vector2)->void:
    p.draw_set_transform(pos,0,radii)
    for i:int in 18:
        p.draw_circle(Vector2.ZERO,1.0-i*.05,Color(.70,.49,1.0,.014+i*.0012))
    p.draw_set_transform(Vector2.ZERO)

static func print_pad(p:Control,at:Vector2,angle:float,alpha:float,scale_factor:float)->void:
    p.draw_set_transform(at,angle,Vector2.ONE*scale_factor)
    var pearl:=Color(.89,.97,1.0,alpha)
    var lilac:=Color(.76,.63,1.0,alpha*.32)
    p.draw_circle(Vector2(0,3),19,lilac)
    p.draw_circle(Vector2(0,4),9,pearl)
    p.draw_circle(Vector2(-5,7),6,pearl)
    p.draw_circle(Vector2(5,7),6,pearl)
    for toe:Vector2 in [Vector2(-13,-4),Vector2(-6,-13),Vector2(5,-14),Vector2(13,-5)]:
        p.draw_circle(toe,4.5,pearl)
    p.draw_circle(Vector2(20,7),1.9,pearl)
    p.draw_circle(Vector2(-16,17),1.2,pearl)
    p.draw_set_transform(Vector2.ZERO)

func prepare(game,go:Callable)->void:
    host=game
    var shade:=ColorRect.new()
    shade.color=Color("14132a92")
    shade.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(shade,self,Rect2(Vector2.ZERO,size))
    var stock:=UI.texture(self,CAT,Rect2(46,57,1508,848))
    stock.name="NiangaoEnvelope"
    stock.modulate=Color("d6c7d6")
    light=Control.new()
    light.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(light,self,Rect2(Vector2.ZERO,size))
    light.draw.connect(paint)
    for i:int in 2:
        var text:String=host._tr("豆包","Doubao") if i==0 else host._tr("往右跑了","went right")
        var center:=LEFT if i==0 else RIGHT
        var ink:=UI.label(self,text,Rect2(center-Vector2(146,50),Vector2(292,100)),53,Color("f8ffff"))
        ink.name="PowderInk"+str(i)
        ink.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        ink.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        ink.add_theme_font_override("font",HAND)
        ink.add_theme_color_override("font_outline_color",Color("43345d"))
        ink.add_theme_constant_override("outline_size",5)
        ink.autowrap_mode=TextServer.AUTOWRAP_OFF
        ink.size=Vector2(292,100)
        ink.position=center-ink.size*.5
        ink.pivot_offset=ink.size*.5
        ink.rotation=-.092 if i==0 else -.052
        ink.mouse_filter=MOUSE_FILTER_IGNORE
        ink.hide()
        ink.modulate.a=0
        script_lines.append(ink)
    glass=UI.texture(self,ICON,Rect2(0,0,137,137))
    glass.name="VioletGlass"
    glass.pivot_offset=Vector2(68,15)
    glass.rotation=.10
    next=Button.new()
    next.name="LiftVioletLamp"
    next.accessibility_name=host._tr("提灯跟上脚印","Take the lantern and follow the prints")
    next.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    preload("res://scripts/campaign/daily_mail_desk.gd").bare(next)
    next.add_theme_stylebox_override("focus",UI.ink_focus(Color("d8c5fa0c")))
    UI.place(next,self,Rect2(1212,529,185,190))
    next.pressed.connect(go)
    next.hide()
    hint=UI.label(self,host._tr("左右移动光斑，也可以按方向键。","Sweep the light left and right, or use the arrow keys."),Rect2(170,797,1260,62),27,Color("fff8de"))
    hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    hint.mouse_filter=MOUSE_FILTER_IGNORE
    hint.add_theme_constant_override("outline_size",6)
    hint.add_theme_color_override("font_outline_color",Color("282038"))
    illuminate(SEAL)

func readable()->bool:
    return found[0] and found[1]

func paint()->void:
    var origin:=SEAL if readable() else beam
    pool(light,origin,Vector2(400,151) if readable() else Vector2(204,156))
    for i:int in 2:
        var spot:=LEFT if i==0 else RIGHT
        var direction:float=-1 if i==0 else 1
        for j:int in 16:
            var point:=SEAL.lerp(spot,.37+j*.045)+Vector2(sin(j*7.8)*17,cos(j*3.45)*11+30)
            var power:=1.0-smoothstep(74,208,point.distance_to(origin))
            if power>0.0:light.draw_circle(point,1.5+j%3,Color(.87,.89,1,power*.82))
        if found[i]:print_pad(light,spot+Vector2(60*direction,72),direction*.45,.92,.76)

func illuminate(point:Vector2)->void:
    if readable():return
    beam=point.clamp(Vector2(420,212),Vector2(1190,715))
    glass.position=beam+Vector2(50,-163)
    for i:int in 2:
        var dist:=beam.distance_to(LEFT if i==0 else RIGHT)
        if not found[i] and dist<116:
            found[i]=true
            host.sound.play("paper")
        script_lines[i].modulate.a=1.0 if found[i] else (1.0-smoothstep(80,195,dist))*.8
        script_lines[i].visible=script_lines[i].modulate.a>.001
    light.queue_redraw()
    if readable():
        glass.rotation=0
        glass.size=Vector2(180,180)
        glass.position=next.position+Vector2(3,3)
        next.show()
        next.grab_focus()
        get_parent().caption_line.text=""
        hint.text=host._tr("提起灯，跟上脚印。","Take the lantern and follow the prints.")
    elif found[0] or found[1]:
        hint.text=host._tr("封蜡另一边也有粉。","There’s powder on the other side of the seal, too.")

func _gui_input(event:InputEvent)->void:
    if event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed):
        illuminate(event.position)
        accept_event()

func _input(event:InputEvent)->void:
    if readable() or not event is InputEventKey or not event.pressed or event.alt_pressed or event.ctrl_pressed:return
    if event.keycode in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
        get_viewport().set_input_as_handled()
        illuminate(LEFT if event.keycode in [KEY_LEFT,KEY_A] else RIGHT)
