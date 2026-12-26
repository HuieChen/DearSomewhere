extends Control
## One local transform for print, hand, drop tests and keyboard targets.
const Stock = preload("res://scripts/ui/paper_ui.gd")
const FibreLayer = preload("res://scripts/ui/paper_fibre.gd")
const KRAFT=preload("res://assets/authoring/campaign_mail_20261204/ordinary_closed.png")
const POSTAL_STOCK=preload("res://assets/authoring/campaign_mail_20261204/catalog.json")

static func envelope(canvas:CanvasItem,mid:Vector2,width:float,visible_height:float=1.0)->void:
    var crop:Array=POSTAL_STOCK.data.ordinary_closed.crop
    var src:=Rect2(crop[0],crop[1],crop[2],crop[3])
    var span:=src.size*width/src.size.x
    var dst:=Rect2(mid-span*.5,span)
    # The near lip hides the bottom of an inserted envelope without changing its scale.
    src.size.y*=visible_height
    dst.size.y*=visible_height
    canvas.draw_texture_rect_region(KRAFT,Rect2(dst.position+Vector2(1,3),dst.size),src,Color("27150455"))
    canvas.draw_texture_rect_region(KRAFT,dst,src)

var d:Dictionary = {}
var english := false
var held := ""
var pointer := Vector2.ZERO
var grab := Vector2.ZERO
var _hits:Array[Dictionary] = []
var _textures := {}
var _cursor := ""
var _down := ""
var _by_keys := false
var _dragging := false
var _result := ""
var _feedback := ""
var _showing_hint := false
var _cue := ""
var _stage := 0
var assisting:=false
var _past:Array[Dictionary] = []
var _ink_font:Font = Stock.ACTION_FONT
var _under := ""
var write_back:Callable
var audio:Callable
signal changed
signal finished

func paint()->void:pass
func preview(_key:String,_at:Vector2)->void:pass
func act(_key:String,_at:Vector2,_drag:bool)->void:pass
func hints()->Array:return []
func assist()->void:pass
func prompt()->String:return ""
func shadow_enabled()->bool:return true
func tr2(zh:String,en:String)->String:return en if english else zh

func setup(saved:Dictionary,lang:bool,save_action:Callable,play:Callable)->void:
    english=lang
    d=saved.duplicate(true)
    write_back=save_action
    audio=play
    mouse_filter=MOUSE_FILTER_STOP
    focus_mode=FOCUS_ALL
    focus_exited.connect(cancel_hand)
    mouse_exited.connect(func():_under="";queue_redraw())
    get_window().focus_exited.connect(cancel_hand)
    queue_redraw()

func ink(rect:Rect2,text:String,px:int=25,col:Color=Color("392c25"),center:bool=true)->void:
    var font:=_ink_font
    while px>13 and (font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>rect.size.x or font.get_height(px)>rect.size.y+4):
        px-=1
    var base:=rect.position+Vector2(0,(rect.size.y-font.get_height(px))*.5+font.get_ascent(px))
    draw_string(font,base,text,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,rect.size.x,px,col)

func sheet(rect:Rect2,col:Color=Color("f6e6bf"))->void:
    if not rect.has_area():return
    var cut:=minf(4.0,minf(rect.size.x,rect.size.y)*.06)
    var a:=rect.position
    var b:=rect.end
    var points:=PackedVector2Array([a+Vector2(cut,0),Vector2(b.x-cut,a.y+.5),Vector2(b.x,a.y+cut),b-Vector2(0,cut),b-Vector2(cut,0),Vector2(a.x+cut,b.y-.6),Vector2(a.x,b.y-cut),a+Vector2(0,cut)])
    for offset in [Vector2(1,4),Vector2(0,2)]:
        draw_colored_polygon(Transform2D(0,offset)*points,Color(.21,.12,.06,.17*col.a))
    draw_colored_polygon(points,col)
    var uv:=PackedVector2Array()
    for p:Vector2 in points:uv.append((p-a)/rect.size)
    FibreLayer.polygon(self,points,uv,col.a)
    draw_polyline(points+PackedVector2Array([points[0]]),Color(.32,.17,.08,.4*col.a),1.2,true)
    draw_line(points[0]+Vector2.DOWN,points[1]+Vector2.DOWN,Color(1,.99,.9,.56*col.a),1.3,true)

func pic(rect:Rect2,path:String)->void:
    if not _textures.has(path):_textures[path]=load(path)
    var tex:Texture2D=_textures[path]
    if not tex:return
    var factor:=rect.size/tex.get_size()
    var span:=tex.get_size()*minf(factor.x,factor.y)
    draw_texture_rect(tex,Rect2(rect.get_center()-span*.5,span),false)

func hot(key:String,rect:Rect2,move:bool=false)->void:
    _hits.append({"key":key,"rect":rect,"move":move})

func target(at:Vector2)->String:
    for i in range(_hits.size()-1,-1,-1):
        if _hits[i].rect.has_point(at):return _hits[i].key
    return ""

func _index(key:String)->int:
    for i in range(_hits.size()-1,-1,-1):
        if _hits[i].key==key:return i
    return -1

func _draw()->void:
    _hits.clear()
    paint()
    var i:=_index(_cursor if _by_keys and has_focus() else _under)
    if i>=0 and not _dragging:
        var r:Rect2=_hits[i].rect
        if _by_keys:draw_rect(r.grow(2),Color("23554c"),false,3,true)
        else:
            var e:=r.end-Vector2(2,2)
            draw_colored_polygon(PackedVector2Array([e,e-Vector2(13,0),e-Vector2(0,13)]),Color("995938"))
            draw_line(e-Vector2(12,0),e-Vector2(0,12),Color("fff1cf"),2,true)
    if _dragging and shadow_enabled():
        i=_index(held)
        if i>=0:
            var r:Rect2=_hits[i].rect
            r.position+=pointer-grab
            draw_rect(r,Color("875637"),false,2.0,true)
            draw_rect(r.grow(-2),Color("fff7d1"),false,1.4,true)

func note(text:String,cue:String="paper")->void:
    _showing_hint=false
    _feedback=text
    _cue=cue
    queue_redraw()

func solve(text:String)->void:
    _result=text
    note(text,"stamp")

func message()->String:
    return prompt() if _feedback.is_empty() else _feedback

# Temporary pencil marks live in paper coordinates and never become hit areas.
func pencil_loop(mid:Vector2,radii:Vector2)->void:
    var line:=PackedVector2Array()
    for i in 57:
        var t:=i*TAU/52.0-1.15
        var drift:=Vector2(1.3*sin(t*3.0),1.6*cos(t*2.0)) + Vector2(.05*i-1.4,0)
        line.append(mid+Vector2.from_angle(t)*radii+drift)
    draw_polyline(line,Color("fff1bfd9"),5.5,true)
    draw_polyline(line,Color("a64e30"),2.6,true)

func help_next()->void:
    cancel_hand()
    var steps:=hints()
    if _stage<steps.size():
        _showing_hint=true
        _feedback=steps[_stage]
        _stage+=1
        queue_redraw()
        audio.call("flip")
        changed.emit()
    else:
        assisting=true
        run(assist)
        assisting=false

func relabel_feedback()->void:
    if _showing_hint and _stage>0 and _stage<=hints().size():
        _feedback=hints()[_stage-1]
    else:
        _feedback=_result

func undo_one()->void:
    cancel_hand()
    if _past.is_empty():return
    var before:=d.duplicate(true)
    reset_transient()
    d=_past.back().duplicate(true)
    if _commit(before,false):_past.pop_back()
    changed.emit()

func reset_leaf()->void:
    cancel_hand()
    reset_transient()
    var stage_before:=_stage
    _stage=0
    run(func():d.clear();note("","flip"))
    if not d.is_empty():
        _stage=stage_before
        changed.emit()

func run(action:Callable)->void:
    if not _result.is_empty():return
    var before:=d.duplicate(true)
    var old_help:=hints()
    _showing_hint=false
    _feedback=""
    _cue=""
    action.call()
    if before!=d or not _result.is_empty():
        if _commit(before,true) and old_help!=hints() and not assisting:_stage=0
    if _cue!="":audio.call(_cue)
    changed.emit()
    queue_redraw()
    if not _result.is_empty():finished.emit()

func _commit(before:Dictionary,remember:bool)->bool:
    if not write_back.call(d.duplicate(true),not _result.is_empty()):
        reset_transient()
        d=before
        _result=""
        note(tr2("保存失败，请重试。","Couldn’t save. Try again."),"")
        return false
    if remember:
        _past.append(before)
        if _past.size()>40:_past.pop_front()
    else:
        _stage=0
        note("","flip")
        audio.call("flip")
    return true

func reset_transient()->void:pass

func cancel_hand()->void:
    if _dragging:preview("",Vector2.ZERO)
    held=""
    _down=""
    _dragging=false
    queue_redraw()

# A fast drag can deliver the final position only on button-up. Keep the
# press anchor, and commit the same position we would preview on motion.
func _track_drag()->void:
    if _down.is_empty():return
    if not _dragging:
        var index:=_index(_down)
        if index<0 or not _hits[index].move or pointer.distance_squared_to(grab)<=25.0:return
        held=_down
        _dragging=true
        audio.call("paper")
    preview(held,pointer)

func _gui_input(event:InputEvent)->void:
    if not _result.is_empty():return
    if event is InputEventKey:
        if not event.pressed or _hits.is_empty():return
        var i:=_index(_cursor)
        if event.keycode in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:
            var direction:=-1 if event.keycode in [KEY_LEFT,KEY_UP] else 1
            _cursor=_hits[posmod(i+direction,_hits.size()) if i>=0 else 0].key
            _by_keys=true
            if scale.x>1.0:
                var box:Rect2=_hits[_index(_cursor)].rect
                position=(size*.5-box.get_center()*scale).clamp(size-size*scale,Vector2.ZERO)
            queue_redraw()
        elif event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and not event.echo:
            if i<0:i=0
            _by_keys=true
            _cursor=_hits[i].key
            grab=_hits[i].rect.get_center()
            pointer=grab
            run(act.bind(_cursor,grab,false))
        else:return
        accept_event()
        return
    if not (event is InputEventMouseMotion or event is InputEventMouseButton):return
    pointer=event.position
    _by_keys=false
    _under=target(pointer)
    var idx:=_index(_under)
    mouse_default_cursor_shape=CURSOR_ARROW if idx<0 else (CURSOR_DRAG if _hits[idx].move else CURSOR_POINTING_HAND)
    queue_redraw()
    if event is InputEventMouseMotion:
        if not _down.is_empty() and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
            cancel_hand()
            return
        _track_drag()
    elif event.button_index==MOUSE_BUTTON_RIGHT:
        cancel_hand()
    elif event.button_index==MOUSE_BUTTON_LEFT:
        if event.canceled:cancel_hand()
        elif event.pressed:
            grab_focus()
            grab=pointer
            _down=_under
            _cursor=_down
        elif _down!="":
            _track_drag()
            var key:=_down
            var moved:=_dragging
            if moved or _under==key:run(act.bind(key,pointer,moved))
            cancel_hand()
        accept_event()
