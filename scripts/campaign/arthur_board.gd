extends Control
## Optional untimed five-in-a-row. Opponent prioritizes wins, then blocks threats.
const UI=preload("res://scripts/ui/paper_ui.gd")
const AXES=[Vector2i(1,0),Vector2i(0,1),Vector2i(1,1),Vector2i(1,-1)]
const ORIGIN=Vector2(568,206)
const CELL=58.0
const FRAME := [Vector2(519,150),Vector2(1075,152),Vector2(1092,168),Vector2(1088,702),Vector2(1076,719),Vector2(526,721),Vector2(508,705),Vector2(509,168)]
const BED := [Vector2(537,176),Vector2(1063,175),Vector2(1067,695),Vector2(536,697)]
var controller:Node
var sound:Node
var moves:Array=[]
var grid:Dictionary={}
var result:=0
var thinking:=false
var preview := Vector2i(-1, -1)
var caption:Label
func configure(value:Node)->void:
    controller=value;sound=controller.host.sound;name="ArthurBoard"
    var shade:=ColorRect.new();shade.color=Color(0.12,0.16,0.16,.31);UI.place(shade,self,Rect2(0,0,1600,900))
    var title_leaf:=UI.paper_leaf(self,Rect2(520,88,276,52))
    var title:=Label.new()
    title.name="ChessTitle"
    title.text=controller.host._tr("树下 · 五子棋","Five in a row")
    title.add_theme_font_size_override("font_size",28)
    title.add_theme_color_override("font_color",UI.INK)
    title.mouse_filter=MOUSE_FILTER_IGNORE
    title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    UI.place(title,title_leaf,Rect2(22,0,232,52))
    var close:=UI.paper_action(self,"×",Rect2(1036,90,53,48),request_close)
    close.name="CloseChess"
    close.accessibility_name=controller.host._tr("收起棋盘","Put the board away")
    var footer:=UI.paper_leaf(self,Rect2(511,746,578,60))
    caption=UI.label(footer,"",Rect2(22,9,535,44),21)
    caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    UI.paper_action(self,controller.host._tr("再下一盘","Play again"),Rect2(1110,749,172,53),_reset).name="ChessReset"
    moves=controller.journey.state.get("chess",[]).duplicate(true)
    _restore()
    for y in 9:
        for x in 9:
            var hit:=UI.button(self,"",Rect2(ORIGIN+Vector2(x,y)*CELL-Vector2.ONE*26,Vector2.ONE*52),_player.bind(Vector2i(x,y)))
            hit.name="Chess_%d_%d"%[x,y]
            var point := Vector2i(x,y)
            hit.accessibility_name = "%s%d" % [String.chr(65+x), y+1]
            hit.mouse_entered.connect(_preview.bind(point))
            hit.mouse_exited.connect(_clear_preview.bind(point))
            hit.focus_entered.connect(_preview.bind(point))
            hit.focus_exited.connect(_clear_preview.bind(point))
            for style:String in ["normal","hover","pressed","focus"]:hit.add_theme_stylebox_override(style,StyleBoxEmpty.new())
    if moves.size()%2==1 and result==0:_opponent.call_deferred()
    _refresh()
func _preview(point: Vector2i) -> void:
    preview = point
    queue_redraw()

func _clear_preview(point: Vector2i) -> void:
    if preview == point:
        preview = Vector2i(-1,-1)
        queue_redraw()

func _restore()->void:
    grid.clear();result=0
    for move:Array in moves:
        var point:=Vector2i(int(move[0]),int(move[1]));grid[point]=int(move[2])
        if _line(point,int(move[2]))>=5:result=int(move[2])
    if result==0 and grid.size()==81:result=3
func _line(point:Vector2i,side:int)->int:
    var best:=1
    for axis:Vector2i in AXES:
        var length:=1
        for direction in [-1,1]:
            for offset in range(1,5):
                if grid.get(point+axis*offset*direction,0)!=side:break
                length+=1
        best=maxi(best,length)
    return best
func _score(point:Vector2i,side:int)->int:
    grid[point]=side;var length:=_line(point,side);grid.erase(point)
    return [0,1,8,70,600,100000,100000,100000,100000,100000][mini(9,length)]
func _commit(point:Vector2i,side:int)->bool:
    moves.append([point.x,point.y,side]);controller.journey.state.chess=moves.duplicate(true)
    if not controller.persist():
        moves.pop_back();controller.journey.state.chess=moves.duplicate(true);caption.text=controller.journey.last_error;return false
    _restore();sound.play("wood");_refresh();return true
func _player(point:Vector2i)->void:
    if thinking or result!=0:return
    if moves.size()%2!=0:
        _opponent()
        return
    if grid.has(point):return
    if _commit(point,1) and result==0:_opponent()
func _opponent()->void:
    thinking=true;_refresh()
    await get_tree().create_timer(.45).timeout
    if not is_inside_tree():return
    var best:=Vector2i(-1,-1);var best_score:=-1
    for y in 9:
        for x in 9:
            var point:=Vector2i(x,y)
            if grid.has(point):continue
            var value:=_score(point,2)*2+_score(point,1)+8-absi(x-4)-absi(y-4)
            if value>best_score:best_score=value;best=point
    thinking=false
    if best.x>=0 and not _commit(best,2):
        caption.text=controller.host._tr("棋局未保存。点棋盘重试。","Game not saved. Click the board to retry.")
        return
    _refresh()
func _refresh()->void:
    if is_instance_valid(caption):caption.text=controller.host._tr("Arthur 在想下一步。","Arthur is thinking.") if thinking else controller.host._tr("轮到你 · 黑子先行，连成五子","Your turn. Black goes first. Make a line of five.")
    if result==1:caption.text=controller.host._tr("你连成了五子。Arthur 点点头。","Five in a row. Arthur nods.")
    elif result==2:caption.text=controller.host._tr("Arthur 连成了五子。再下一盘也不迟。","Arthur has five. There's time for another game.")
    elif result==3:caption.text=controller.host._tr("棋盘满了，这盘算和棋。","The board is full. It's a draw.")
    queue_redraw()
func _reset()->void:
    if thinking:return
    var previous:=moves.duplicate(true);moves=[];controller.journey.state.chess=[]
    if not controller.persist():
        moves=previous
        controller.journey.state.chess=previous
        caption.text=controller.host._tr("棋局未保存。请重试。","Game not saved. Please try again.")
        return
    _restore();_refresh()
func request_close()->void:controller.host._close(true)
func _draw()->void:
    # Draw above the paper child using a separate top-level drawing item below.
    pass
func _ready()->void:
    var ink:=Node2D.new();ink.z_index=5;add_child(ink)
    var frame:=PackedVector2Array(FRAME)
    var bed:=PackedVector2Array(BED)
    var shadow:=frame.duplicate()
    for index:int in shadow.size():shadow[index]+=Vector2(6,10)
    ink.draw.connect(func():
        ink.draw_colored_polygon(shadow,Color(0.16,0.09,0.05,.34))
        ink.draw_colored_polygon(frame,Color("926847"))
        ink.draw_colored_polygon(bed,Color("d7b27c"))
        ink.draw_polyline(PackedVector2Array([Vector2(522,158),Vector2(1075,159),Vector2(1084,171)]),Color("e3bb87"),3.0,true)
        ink.draw_polyline(PackedVector2Array([Vector2(516,705),Vector2(527,713),Vector2(1075,711)]),Color("704d35"),3.0,true)
        for i in 9:
            ink.draw_line(ORIGIN+Vector2(i*CELL,0),ORIGIN+Vector2(i*CELL,8*CELL),Color("805b40"),1.6,true)
            ink.draw_line(ORIGIN+Vector2(0,i*CELL),ORIGIN+Vector2(8*CELL,i*CELL),Color("805b40"),1.6,true)
        for point:Vector2 in [Vector2(2,2),Vector2(6,2),Vector2(4,4),Vector2(2,6),Vector2(6,6)]:
            ink.draw_circle(ORIGIN+point*CELL,3.0,Color("805b40"),true,-1.0,true)
        for point:Vector2i in grid:
            ink.draw_circle(ORIGIN+Vector2(point)*CELL+Vector2(2,3),22,Color(0,0,0,.12))
            ink.draw_circle(ORIGIN+Vector2(point)*CELL,21,Color("46524d") if grid[point]==1 else Color("fff9e9"))
        if not moves.is_empty():
            var last: Array = moves.back()
            var center := ORIGIN + Vector2(last[0],last[1])*CELL
            ink.draw_arc(center,12,0,TAU,32,Color("94714c"),2,true)
        if preview.x >= 0 and not grid.has(preview) and not thinking and result == 0 and moves.size()%2 == 0:
            ink.draw_circle(ORIGIN+Vector2(preview)*CELL,19,Color(0.22,0.28,0.26,0.34)))
    draw.connect(ink.queue_redraw)
