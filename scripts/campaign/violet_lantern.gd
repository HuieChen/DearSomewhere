extends Control
## The wax and whiskers are the ones already on Niangao's envelope.
## Two runs of powder, left and right of the seal, retain their afterglow.
const UI=preload("res://scripts/ui/paper_ui.gd")
const ICON:="res://assets/authoring/night_walk_1231/violet_lantern.png"
const CAT:="res://assets/authoring/campaign_mail_20261204/cat_closed.png"
const LEFT:=Vector2(654,610)
const RIGHT:=Vector2(873,596)
const SEAL:=Vector2(810,454)
const Hand=preload("res://scripts/rebuild/character_handwriting.gd")
const UV_PAPER=preload("res://scripts/campaign/lantern_paper.gdshader")
const SIGNATURE:=Vector2(1056,589)
var stock:TextureRect
var paper_light:ShaderMaterial
var beam:=SEAL
var found:=[false,false]
var script_lines:Array[PowderLine]=[]
var light:Control
var glass:TextureRect
var next:Button
var hint:Label
var host
var still:=0.0
var held_out:=false
var slide:Tween

# Keep a single, gently rising baseline under the wax. The two pieces
# are independently discoverable, but together form one handwritten line.
class PowderLine extends Control:
    var text:String
    var pen:Font
    var point:int
    var run:int
    func _draw()->void:
        var colour:=Color("4a3358")
        var advance:=pen.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x
        var x:float=(size.x-advance)*.5
        for i:int in text.length():
            var c:=text[i]
            var n:int=i+run
            var dx:=pen.get_string_size(c,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x
            var at:=Vector2(x+dx*.5,size.y*.5+sin(n*2.24)*2.5)
            draw_set_transform(at,.043*sin(n*1.76+.5),Vector2.ONE*(1.0+.019*cos(n*1.45)))
            colour.a=.88+.093*sin(n*1.85+.6)
            draw_string(pen,Vector2(-dx*.5,point*.35),c,HORIZONTAL_ALIGNMENT_LEFT,-1,point,colour)
            x+=dx
        draw_set_transform(Vector2.ZERO)

# Paw in local coordinates points up. A bilobed heel, four tapered toes
# and broken powder edges are shared by the signature and the stone path.
const HEEL:=[Vector2(-10,6),Vector2(-8,2),Vector2(-4,-1),Vector2(-1,-3),Vector2(3,-2),Vector2(6,1),Vector2(9,3),Vector2(10,7),Vector2(8,10),Vector2(5,11),Vector2(1,10),Vector2(-2,10),Vector2(-6,11),Vector2(-9,10)]
const TOE:=[Vector2(-3,0),Vector2(-2.4,-3.2),Vector2(-.5,-5),Vector2(1.6,-4),Vector2(3,-1),Vector2(3.1,1.4),Vector2(2.1,3.8),Vector2(-.8,4.6),Vector2(-2.7,2.6)]
const DIGITS:=[Vector2(-11,-3),Vector2(-4.6,-9.4),Vector2(3.6,-10.6),Vector2(10.6,-4.1)]
const DIGIT_ANGLES:=[-.57,-.18,.16,.55]

static func print_pad(p:Control,at:Vector2,angle:float,strength:float,scale_factor:float,road:=false,mark:=0)->void:
    var width:=scale_factor*(-1.0 if mark%2 else 1.0)
    var t:=Transform2D(0.0,Vector2(1,.61 if road else 1.0),0,at)*Transform2D(angle,Vector2(width,scale_factor),0,Vector2.ZERO)
    var dye:=Color("dbd0fd") if road else Color("664780")
    dye.a=strength
    p.draw_set_transform_matrix(t)
    p.draw_colored_polygon(PackedVector2Array(HEEL),dye)
    for i:int in 4:
        var press:=.81 if i==0 or i==3 else 1.0
        var toe:Vector2=DIGITS[i]+Vector2(.55*sin(i*7.0+mark),.4*cos(mark*3.0+i))
        p.draw_set_transform_matrix(t*Transform2D(DIGIT_ANGLES[i],Vector2.ONE*press,0,toe))
        dye.a=strength*(.83+.14*sin(i*3.47+mark))
        p.draw_colored_polygon(PackedVector2Array(TOE),dye)
    p.draw_set_transform_matrix(t)
    dye.a=.47*strength
    p.draw_circle(Vector2(-9.8,11.6),1.1,dye)
    p.draw_circle(Vector2(8.6,12.3),.8,dye)
    p.draw_set_transform(Vector2.ZERO)

func prepare(game,go:Callable)->void:
    host=game
    var shade:=ColorRect.new()
    shade.color=Color("14132a92")
    shade.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(shade,self,Rect2(Vector2.ZERO,size))
    stock=UI.texture(self,CAT,Rect2(46,57,1508,848))
    stock.name="NiangaoEnvelope"
    stock.modulate=game.walker.modulate.lerp(Color("ffebd7"),.31)
    paper_light=ShaderMaterial.new()
    paper_light.shader=UV_PAPER
    stock.material=paper_light
    light=Control.new()
    light.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(light,self,Rect2(Vector2.ZERO,size))
    light.draw.connect(paint)
    var en:bool=game.preferences.values.language=="en"
    for i:int in 2:
        var center:=LEFT if i==0 else RIGHT
        var ink:=PowderLine.new()
        ink.text=host._tr("年糕，","Niangao,") if i==0 else host._tr("对不起。","I’m sorry.")
        ink.pen=Hand.LATIN if en else Hand.PEN
        ink.point=59 if en else 61
        ink.run=0 if i==0 else 3
        ink.name="PowderInk"+str(i)
        ink.accessibility_name=ink.text
        ink.mouse_filter=MOUSE_FILTER_IGNORE
        UI.place(ink,self,Rect2(center-Vector2(144,50),Vector2(288,100)))
        ink.pivot_offset=ink.size*.5
        ink.rotation=-.062
        ink.hide()
        ink.modulate.a=0
        script_lines.append(ink)
    glass=UI.texture(self,ICON,Rect2(0,0,159,159))
    glass.name="VioletGlass"
    glass.material=ShaderMaterial.new()
    glass.material.shader=preload("res://scripts/campaign/lantern_glass.gdshader")
    preload("res://scripts/campaign/lantern_carry.gd").add_glow(glass)
    glass.pivot_offset=Vector2(79,15)
    glass.rotation=.10
    next=Button.new()
    next.name="LiftVioletLamp"
    next.accessibility_name=host._tr("提起紫光灯","Pick up the lantern")
    next.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    preload("res://scripts/campaign/daily_mail_desk.gd").bare(next)
    next.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    UI.place(next,self,Rect2(1212,498,209,218))
    next.pressed.connect(func():
        held_out=true
        if slide!=null:slide.kill()
        go.call())
    next.hide()
    hint=UI.label(self,"",Rect2(170,797,1260,62),27,Color("fff8de"))
    hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    hint.mouse_filter=MOUSE_FILTER_IGNORE
    hint.add_theme_constant_override("outline_size",6)
    hint.add_theme_color_override("font_outline_color",Color("282038"))
    illuminate(SEAL)

func _process(delta:float)->void:
    if held_out:return
    still+=delta
    if still<3.25:return
    if readable():hint.text=host._tr("提起紫光灯  ·  Enter","Pick up the lantern  ·  Enter")
    elif found[0] or found[1]:hint.text=host._tr("封蜡另一边也有粉。","There’s powder on the other side of the seal, too.")
    else:hint.text=host._tr("移动灯光，或按左右方向键。","Move the light, or use the left and right arrows.")

func readable()->bool:
    return found[0] and found[1]

func paint()->void:
    # A trace of dust on either side of the flap catches the first pass.
    # Preserve the paper colour between the strokes and keep the wax clear.
    if not readable():
        for i:int in 2:
            var spot:=LEFT if i==0 else RIGHT
            for j:int in 12:
                var point:=SEAL.lerp(spot,.53+j*.042)+Vector2(17*sin(j*5.77+i),10*cos(j*2.87))
                var power:=1.0-smoothstep(80,198,point.distance_to(beam))
                if power>0.0:light.draw_circle(point,1.1+j%3*.55,Color(.87,.83,1,power*.72))
    else:
        print_pad(light,SIGNATURE,.46,.69,1.64)
        for i:int in 22:
            var pos:=SIGNATURE+Vector2(15+i*5.6,sin(i*2.67)*6+i*1.2+10)
            light.draw_circle(pos,2.4-i*.073,Color(.40,.29,.59,.53-i*.017))

func illuminate(point:Vector2)->void:
    if readable():return
    if point.distance_to(beam)>6:
        still=0.0
        hint.text=""
    beam=point.clamp(Vector2(420,212),Vector2(1190,715))
    glass.position=beam+Vector2(30,-202)
    for i:int in 2:
        var dist:=beam.distance_to(LEFT if i==0 else RIGHT)
        if not found[i] and dist<116:
            found[i]=true
            host.sound.play("paper")
        script_lines[i].modulate.a=1.0 if found[i] else (1.0-smoothstep(111,148,dist))*.95
        script_lines[i].visible=script_lines[i].modulate.a>.001
    var focus:Vector2=Vector2(813,606) if readable() else beam
    paper_light.set_shader_parameter("spot",focus-stock.position)
    paper_light.set_shader_parameter("span",Vector2(489,232) if readable() else Vector2(273,194))
    light.queue_redraw()
    if readable():
        next.show()
        next.grab_focus()
        still=0
        hint.text=host._tr("咦，爪印上的粉一路蹭到了信封边上……","There’s a streak of powder from that paw print to the edge…")
        slide=create_tween().set_parallel()
        slide.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
        slide.tween_property(glass,"rotation",0.0,.24)
        slide.tween_property(glass,"position",next.position+Vector2(10,7),.24)
        slide.tween_property(glass,"size",Vector2(192,192),.24)

func _gui_input(event:InputEvent)->void:
    if event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed):
        illuminate(event.position)
        accept_event()

func _input(event:InputEvent)->void:
    if readable() or not event is InputEventKey or not event.pressed or event.alt_pressed or event.ctrl_pressed:return
    if event.keycode in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
        get_viewport().set_input_as_handled()
        illuminate(LEFT if event.keycode in [KEY_LEFT,KEY_A] else RIGHT)
