extends Control
## Only the live paper is tessellated. The finished craft is the original
## transparent painted sprite, also used for the distant pass.
const ART := preload("res://assets/authoring/ending_20261212/paper_plane.png")
const AIR := Rect2(77,214,1661,522)
const NOSE := Vector2(1718,313)
const BACK := preload("res://assets/authoring/campaign_mail_20261204/cutouts/thanks_sheet.png")
const PAPER_UV := Rect2(224.0/1080,60.0/1080,628.0/1080,797.0/1080)
var sheet:Texture2D
var bounds:Rect2
var seconds:=0.0
var last_pass:=false
var travel:=0.0
var lift:=0.0
var tail:=Vector2.ZERO
var tip:=Vector2.ZERO
var width:=0.0
var depth:=0.0

func _ready()->void:
    mouse_filter=MOUSE_FILTER_IGNORE
    texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func take_paper(paper:Control)->void:
    # Crop the live render in memory. It never goes to the photo album,
    # to disk or to a rendering service. The player keeps the scroll position.
    bounds=paper.area.get_global_transform()*paper.stock_rect
    if DisplayServer.get_name()!="headless":
        var viewport:=get_viewport()
        var image:=viewport.get_texture().get_image()
        if image and not image.is_empty():
            var rect:=Rect2i(viewport.get_final_transform()*bounds)
            rect=rect.intersection(Rect2i(Vector2i.ZERO,image.get_size()))
            if rect.has_area():
                var page:=image.get_region(rect)
                page.generate_mipmaps()
                sheet=ImageTexture.create_from_image(page)
    width=bounds.size.x
    depth=bounds.size.y*.5
    tip=Vector2(width*.5,0)
    tail=-tip

func pose(t:float)->void:
    seconds=t
    if t>=4.2:sheet=null
    queue_redraw()

func recede(amount:float)->void:
    last_pass=true
    travel=amount
    queue_redraw()

func _paint(points:PackedVector2Array,uv:PackedVector2Array,shade:float,reverse:=false,alpha:=1.0)->void:
    if absf((points[1]-points[0]).cross(points[2]-points[0]))<.02:return
    var coords:=PackedVector2Array()
    for p in uv:
        var f:Vector2=p/bounds.size+Vector2(.5,.5)
        if reverse or not sheet:
            f=PAPER_UV.position+PAPER_UV.size*Vector2(f.y,1.0-f.x)
        coords.append(f)
    draw_colored_polygon(points,Color(shade,shade,shade,alpha),coords,BACK if reverse or not sheet else sheet)

func _wing(point:Vector2)->Vector2:
    return (point-AIR.get_center())*width/AIR.size.x

func _crease(point:Vector2,axis:Vector2,turn:float)->Vector2:
    var foot:=tip+(point-tip).project(axis)
    return foot+(point-foot)*cos(PI*turn)

func _fold(sign_y:float,opacity:float)->void:
    var y:=depth*sign_y
    var first:=smoothstep(1.40,2.13,seconds)
    var second:=smoothstep(2.13,3.02,seconds)
    var third:=smoothstep(3.02,3.86,seconds)
    var far:=sign_y<0
    var rear:=tail+Vector2(0,y)
    var point:=tip+Vector2(0,y)
    var join:=point-Vector2(depth,0)
    var ridge:=Vector2(maxf(tail.x,tip.x-depth*(1.0+sqrt(2.0))),y)
    var spine:=_wing(Vector2(140,452) if far else Vector2(166,495))
    var outside:=_wing(Vector2(334,229) if far else Vector2(245,720))
    var head:=_wing(NOSE)
    # The centre crease closes and the wing opens back on its hinge.
    var t:=tail.lerp(spine,third)
    var a:=tip.lerp(head,third)
    var b:=rear.lerp(outside,third)
    var c:=ridge.lerp(outside.lerp(head,.055),third)
    var bend:=1.0-.26*sin(lift*PI)-.48*sin(third*PI)
    b.y*=bend
    c.y*=bend
    var shade:=1.0-(.12 if far else .05)*sin(lift*PI)
    if third>.001:
        # The slim underside emerges as the two wing roots separate.
        var low:=tail.lerp(_wing(Vector2(92,677)),third)
        _paint([t,low,a],[tail,rear,tip],.77,true,opacity)
    _paint([t,b,c,a],[tail,rear,ridge,tip],shade,false,opacity)
    if second<1.0:
        var hinged:=_crease(join,ridge-tip,second)
        hinged.y*=bend
        var raised:=_crease(point,join-tip,first)
        if second>0:raised=_crease(raised,ridge-tip,second)
        raised.y*=bend
        var original:=[tip,ridge,join]
        if second<.5:_paint([a,c,hinged],original,shade-.08*sin(PI*second),false,opacity)
        if first<1.0 or second>.5:
            if second<.5:_paint([a,hinged,raised],[tip,join,point],shade-.10*sin(PI*first),first>.5,opacity)
        if second>.5:_paint([a,c,hinged],original,.95-.13*sin(PI*second),true,opacity)
        if first>=1.0 and second<.5:
            _paint([a,hinged,raised],[tip,join,point],.96,true,opacity)
    if second>.56:
        _paint([t,b,c,a],[tail,rear,ridge,tip],.98 if far else 1.0,true,opacity*smoothstep(.56,1.0,second))
    if third>.001 and not far:
        _paint([tail.lerp(_wing(Vector2(140,452)),third),t,a],[tail,rear,tip],.81,true,opacity)

func _sprite(at:Vector2,angle:float,span:float,bank:float,opacity:=1.0)->void:
    draw_set_transform(at,angle,Vector2(1.0,bank)*span/AIR.size.x)
    draw_texture_rect_region(ART,Rect2(-AIR.size*.5,AIR.size),AIR,Color(1,1,1,opacity))

func _draw()->void:
    if last_pass:
        var t:=travel
        var start:=Vector2(-275,520)
        var p:=Vector2(370,95)
        var q:=Vector2(845,456)
        var end:=Vector2(1680,226)
        var at:=start.bezier_interpolate(p,q,end,t)
        var direction:=start.bezier_derivative(p,q,end,t).angle()
        at+=Vector2(13*sin(6.4*t),19*sin(t*8.0+1.2)*sin(PI*t))
        _sprite(at,direction+.10,430*pow(1-t,2.25)+31,.91+.08*cos(7.2*t))
        return
    if width<=0:return
    lift=smoothstep(.62,1.47,seconds)
    var center:=bounds.get_center().lerp(Vector2(799,413),lift)
    var meet:=smoothstep(3.55,4.03,seconds)
    if meet<1:
        draw_set_transform(center,.035*sin(lift*PI),Vector2.ONE*(1+.035*sin(PI*lift)))
        _fold(-1.0,1-meet)
        _fold(1.0,1-meet)
    if meet>0:
        var u:=clampf((seconds-4.15)/2.95,0.0,1.0)
        var t:=u*u
        var p:=Vector2(1095,394)
        var q:=Vector2(965,196)
        var end:=Vector2(2050,260)
        var at:=center.bezier_interpolate(p,q,end,t)
        var angle:=center.bezier_derivative(p,q,end,t).angle()
        var zoom:=smoothstep(.48,1.0,u)
        _sprite(at,(angle+.07)*smoothstep(0,.29,u),width*(1-.13*sin(u*PI)+2.5*zoom),1-.14*sin(t*4.6),meet)
