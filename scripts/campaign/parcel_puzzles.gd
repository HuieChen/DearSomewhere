extends Control
## Small counter jobs. The same transformed polygons drive picking, contact and drawing.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Desk=preload("res://scripts/campaign/daily_mail_desk.gd")
const Photo=preload("res://scripts/campaign/gift_photo.gd")
const Letter=preload("res://scripts/rebuild/character_handwriting.gd")
const SIZE:=Vector2(680,544)
const STEP:=136.0
const TANGRAM:=[
    [[0,0],[4,0],[2,2]],[[0,0],[2,2],[0,4]],[[2,4],[4,2],[4,4]],
    [[2,2],[3,1],[4,2],[3,3]],[[4,0],[4,2],[3,1]],[[1,3],[3,3],[2,2]],
    [[0,4],[1,3],[3,3],[2,4]]]
const WOOD:=["bc7653","e1ac69","a96548","e8c193","bb7e54","f1d091","c99164"]
const WORK:=Rect2(42,114,1486,645)
var game
var photo:=false
var sheet:SubViewport
var table:Control
var tray:Rect2
var tiles:Array=[]
var pivot:Array=[]
var shapes:Array=[]
var stack:Array=[]
var held:=-1
var picked:=-1
var last:Vector2
var phase:="lid"
var lid_position:=0.0
var motion:Tween
var number:int
var notice:Label
var go:Button
var actions:=[]
var history:=[]
var prior:Dictionary
var status:=""
var en:=false

static func mount(host,room)->void:
    if not host.campaign.active():return
    var state:Dictionary=host.campaign.journey.state
    var photo_job:=int(state.day)==5
    if not photo_job and (int(state.day)!=4 or int(state.events.solmere.step)<2):return
    var key:="south_box" if photo_job else "school_box"
    if state.get(key,{}).get("phase","") in ["sent","sealed"]:return
    var text:String=host._tr("透明盒","Clear case") if photo_job else host._tr("冥冥的七巧板","Mingming’s tangram")
    var tab:=UI.paper_action(host.stage,text,Rect2(548,757,308,62),open_job.bind(host,room,photo_job))
    tab.name="ParcelJob"
    tab.visible=host.post_office_room_index==1
    room.room_changed.connect(func(index:int):
        tab.visible=index==1 and host.campaign.journey.state.get(key,{}).get("phase","") not in ["sent","sealed"])

static func open_job(host,room,photograph:bool)->void:
    if host.busy or room.transitioning or is_instance_valid(host.modal):return
    var overlay:Control=host._overlay(false,.2,false)
    overlay.name="ParcelTable"
    var puzzle:=new()
    puzzle.name="PackingPuzzle"
    puzzle.photo=photograph
    puzzle.game=host
    UI.place(puzzle,overlay,Rect2(0,0,1600,900))

static func mount_delivery(host)->void:
    if host.view!="world" or not host.campaign.active():return
    if host.stage.has_node("PresentPuzzle"):return
    var state:Dictionary=host.campaign.journey.state
    if int(state.day)!=5 or state.get("south_box",{}).get("phase","")!="sealed":return
    var button:=UI.paper_action(host.stage,host._tr("交给南星","Give to Star South"),Rect2(640,733,320,63),deliver.bind(host))
    button.name="PresentPuzzle"
    button.hide()
    var timer:=Timer.new()
    timer.wait_time=.18
    timer.timeout.connect(func():
        button.visible=not host.busy and not is_instance_valid(host.modal) and host.campaign.at("community_center") and host.campaign.journey.state.get("south_box",{}).get("phase","")=="sealed")
    button.add_child(timer)
    timer.start()

static func deliver(host)->void:
    if host.busy or is_instance_valid(host.modal) or not host.campaign.at("community_center"):return
    var journey=host.campaign.journey
    var parcel:Dictionary=journey.state.get("south_box",{})
    if parcel.get("phase","")!="sealed":return
    parcel.phase="sent"
    if not journey.save():
        parcel.phase="sealed"
        host._show_save_problem(journey.last_error)
        return
    host.sound.play("paper")
    var root:Control=host._overlay(true,.36,false)
    UI.paper_leaf(root,Rect2(330,280,940,320))
    var reply:=UI.label(root,"",Rect2(410,338,776,116),29)
    reply.text=host._tr("cici　南星，别舔！你看，盖子上又多了个鼻印。","Cici   Star South, don’t lick it! Now there’s a nose print on the lid.")
    UI.paper_close(root,Rect2(1170,298,64,64),host._dismiss_modal.bind(true))
    UI.paper_action(root,host._tr("收好回执","Keep receipt"),Rect2(670,480,265,61),host._dismiss_modal.bind(true))

func words(zh:String,english:String)->String:return english if en else zh
func key()->String:return "south_box" if photo else "school_box"

func _ready()->void:
    en=game.preferences.values.language=="en"
    Desk.counter(self,int(game.core.state.minute))
    tray=Rect2(117,159,680,544) if photo else Rect2(139,167,544,544)
    if photo:make_photo()
    number=randi_range(1,999999)
    var saved:Dictionary=game.campaign.journey.state.get(key(),{})
    if not saved.is_empty():number=int(saved.seed)
    generate()
    if not saved.is_empty():
        restore(saved)
        history=saved.get("history",[]).duplicate(true)
    elif not photo:phase="play"
    if photo and phase in ["play","read"]:lid_position=1.0
    prior=snapshot()
    table=Control.new()
    UI.place(table,self,Rect2(0,0,1600,900))
    table.draw.connect(paint)
    table.gui_input.connect(pointer)
    var title:=UI.label(self,"",Rect2(146,20,1240 if en else 805,84),26,Color("49322a"))
    title.add_theme_stylebox_override("normal",UI.label_stock(Color("fff3da"),Vector2(22,4)))
    title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    title.text=words("透明盖松了，盒面上的地址散了。","The lid came loose. The address is in pieces.") if photo else words("冥冥　寄给学校的七巧板，点过七块了。能帮我装回盒里吗？","Mingming   All seven pieces are here. Could you pack them back in the box for school?")
    UI.paper_close(self,Rect2(1440,31,68,68),game._dismiss_modal.bind(true)).name="LeaveBox"
    notice=UI.label(self,"",Rect2(78,766,882,100),23,Desk.INK)
    notice.clip_text=true
    notice.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    actions.append(UI.paper_action(self,words("旋转","Turn"),Rect2(942,786,130,62),turn))
    actions.append(UI.paper_action(self,words("分开","Separate") if photo else words("翻面","Flip"),Rect2(1080,786,157,62),split_or_flip))
    actions.append(UI.paper_action(self,words("撤销","Undo"),Rect2(1246,786,120,62),undo))
    go=UI.paper_action(self,"",Rect2(1374,786,183,62),advance,true)
    go.name="BoxLid"
    sync()

func make_photo()->void:
    sheet=SubViewport.new()
    sheet.size=Vector2i(SIZE*2)
    sheet.disable_3d=true
    sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
    add_child(sheet)
    var print_face:=Control.new()
    UI.place(print_face,sheet,Rect2(Vector2.ZERO,SIZE*2))
    print_face.draw.connect(func():
        Photo.draw_pair(print_face,Rect2(Vector2.ZERO,SIZE*2),true)
        print_face.draw_rect(Rect2(0,0,1360,128),Color("a54236"))
        print_face.draw_string(UI.ACTION_FONT,Vector2(0,92),words("恭喜！","Congratulations!"),HORIZONTAL_ALIGNMENT_CENTER,1360,80,Color("fff0c4"))
        print_face.draw_rect(Rect2(0,890,1360,198),Color("f9e7cbea"))
        print_face.draw_string(Letter.font_for("cici",en),Vector2(0,1013),words("社区中心　南星 收","Star South, Community Center"),HORIZONTAL_ALIGNMENT_CENTER,1360,76,Color("473539")))

# A shared boundary is sampled once in canonical left-to-right or top-to-bottom order.
static func edge(a:Vector2,b:Vector2,flat:bool,polarity:int)->PackedVector2Array:
    var result:=PackedVector2Array([a])
    if not flat:
        var tangent:=b-a
        var normal:=tangent.orthogonal()*polarity
        for pair in [[.38,0],[.412,.022],[.405,.062],[.37,.104],[.374,.157],[.404,.19],[.45,.208],[.5,.212],[.55,.208],[.596,.19],[.626,.157],[.63,.104],[.595,.062],[.588,.022],[.62,0]]:
            result.append(a+tangent*pair[0]+normal*pair[1])
    result.append(b)
    return result

static func shape(i:int)->PackedVector2Array:
    var x:=i%5
    var y:=i/5
    var a:=Vector2(x,y)*STEP
    var b:=a+Vector2.RIGHT*STEP
    var c:=a+Vector2.ONE*STEP
    var d:=a+Vector2.DOWN*STEP
    var side:=1 if (x+y)%2==0 else -1
    var polygon:=PackedVector2Array()
    var borders:=[edge(a,b,y==0,side),edge(b,c,x==4,-side),edge(d,c,y==3,-side),edge(a,d,x==0,side)]
    for k in 4:
        var seg:PackedVector2Array=borders[k]
        if k>=2:seg.reverse()
        polygon.append_array(seg.slice(0,seg.size()-1))
    return polygon

func generate()->void:
    var rng:=RandomNumberGenerator.new()
    rng.seed=number
    var count:=20 if photo else 7
    stack=range(count)
    var mix:=stack.duplicate()
    for i in range(count-1,0,-1):
        var j:=rng.randi_range(0,i)
        var tmp=mix[i]
        mix[i]=mix[j]
        mix[j]=tmp
    var rests:=[Vector2(852,390),Vector2(1006,254),Vector2(927,607),Vector2(1254,252),Vector2(1299,479),Vector2(1209,571),Vector2(1450,439)]
    for i in count:
        var poly:=PackedVector2Array()
        var center:=Vector2.ZERO
        var rest:Vector2
        var angle:=0
        if photo:
            poly=shape(i)
            center=Vector2(i%5+.5,i/5+.5)*STEP
            var k:int=mix[i]
            rest=tray.position+Vector2(k%5+.5,k/5+.5)*STEP
            angle=rng.randi_range(0,3)
        else:
            for point in TANGRAM[i]:
                var v:=Vector2(point[0],point[1])*STEP
                poly.append(v)
                center+=v
            center/=poly.size()
            rest=rests[i]
            angle=[1,7,1,1,3,5,2][i]
        pivot.append(center)
        shapes.append(poly)
        tiles.append({"p":rest,"angle":angle,"flip":i==6 and not photo,"group":i})
        if photo:
            # Keep the raised tabs under the transparent lid, including rotated edge pieces.
            var bounds:=Rect2(rest,Vector2.ZERO)
            for v in polygon(i):bounds=bounds.expand(v)
            tiles[i].p+=Vector2.ZERO.clamp(tray.position-bounds.position,tray.end-bounds.end)
        translate([i],Vector2.ZERO)

func snapshot()->Dictionary:
    var pieces:=[]
    for piece in tiles:pieces.append([piece.p.x,piece.p.y,piece.angle,piece.flip,piece.group])
    return {"phase":phase,"seed":number,"tiles":pieces,"stack":stack.duplicate()}

func restore(saved:Dictionary)->void:
    phase=saved.phase
    stack=saved.stack.map(func(i):return int(i))
    for i in tiles.size():
        var values:Array=saved.tiles[i]
        tiles[i]={"p":Vector2(values[0],values[1]),"angle":int(values[2]),"flip":values[3],"group":int(values[4])}

func commit(record:=true)->void:
    var next:=snapshot()
    if next==prior:
        sync()
        return
    var past:=history.duplicate()
    if record:
        past.append(prior)
        if past.size()>20:past.pop_front()
    var journey=game.campaign.journey
    var old:Dictionary=journey.state.get(key(),{})
    var save:=next.duplicate(true)
    save.history=past
    journey.state[key()]=save
    if journey.save():
        prior=next
        history=past
        status=""
        game.sound.play("wood",-5)
    else:
        journey.state[key()]=old
        restore(prior)
        history=old.get("history",[]).duplicate()
        status=words("保存失败，请重试。","Couldn’t save. Try again.")
    sync()

func undo()->void:
    if held>=0 or history.is_empty() or phase!="play":return
    restore(history.pop_back())
    picked=-1
    commit(false)

func members(i:int)->Array:
    return stack.filter(func(j):return tiles[j].group==tiles[i].group)

func angle(i:int)->float:
    return tiles[i].angle*(PI*.5 if photo else PI*.25)

func polygon(i:int)->PackedVector2Array:
    var poly:PackedVector2Array=shapes[i].duplicate()
    for j in poly.size():
        var v:Vector2=poly[j]-pivot[i]
        if tiles[i].flip:v.x=-v.x
        poly[j]=tiles[i].p+v.rotated(angle(i))
    return poly

func translate(ids:Array,delta:Vector2)->void:
    var box:=Rect2(tiles[ids[0]].p,Vector2.ZERO)
    for i in ids:
        for v in polygon(i):box=box.expand(v)
    var bounds:=WORK.grow_individual(0,26,0,18) if box.size.y>WORK.size.y else WORK
    delta=delta.clamp(bounds.position-box.position,bounds.end-box.end)
    for i in ids:tiles[i].p+=delta

func turn()->void:
    if picked<0 or phase!="play" or held>=0:return
    var ids:=members(picked)
    var origin:Vector2=tiles[picked].p
    for i in ids:
        tiles[i].angle=(int(tiles[i].angle)+1)%(4 if photo else 8)
        tiles[i].p=origin+(tiles[i].p-origin).rotated(PI*.5 if photo else PI*.25)
    translate(ids,Vector2.ZERO)
    snap(picked)
    commit()

func split_or_flip()->void:
    if picked<0 or phase!="play" or held>=0:return
    var ids:=members(picked)
    if photo:
        for i in ids:tiles[i].group=i
        translate([picked],Vector2(28,26))
    else:
        tiles[picked].flip=not tiles[picked].flip
        translate([picked],Vector2.ZERO)
    commit()

func pointer(event:InputEvent)->void:
    if phase=="lid" and event is InputEventMouseButton and event.pressed and tray.has_point(event.position):
        advance()
        return
    if phase!="play":return
    if event is InputEventMouseButton:
        if event.pressed and held<0:
            for n in range(stack.size()-1,-1,-1):
                var i:int=stack[n]
                if not Geometry2D.is_point_in_polygon(event.position,polygon(i)):continue
                picked=i
                if event.button_index==MOUSE_BUTTON_RIGHT:
                    turn()
                    return
                if event.button_index!=MOUSE_BUTTON_LEFT:return
                held=i
                last=event.position
                for j in members(i):
                    stack.erase(j)
                    stack.append(j)
                sync()
                break
        elif not event.pressed and held>=0 and event.button_index==MOUSE_BUTTON_LEFT:
            if event.canceled:restore(prior)
            else:snap(held)
            held=-1
            commit()
    elif event is InputEventMouseMotion and held>=0:
        translate(members(held),event.position-last)
        last=event.position
        table.queue_redraw()

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and held>=0:
        restore(prior)
        held=-1
        sync()

func _input(event:InputEvent)->void:
    if not is_visible_in_tree() or phase!="play" or not event is InputEventKey or not event.pressed or event.echo:return
    if event.keycode==KEY_R:turn()
    elif event.keycode==KEY_F:split_or_flip()
    elif event.keycode==KEY_Z and event.ctrl_pressed:undo()
    elif event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN] and picked>=0 and held<0:
        var step:Vector2={KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}[event.keycode]
        translate(members(picked),step*(2 if event.shift_pressed else 26))
        if photo:snap(picked)
        commit()
    elif event.keycode==KEY_TAB:
        if held>=0:return
        picked=(picked+1)%tiles.size()
        for i in members(picked):
            stack.erase(i)
            stack.append(i)
        sync()
    else:return
    get_viewport().set_input_as_handled()

func snap(i:int)->void:
    if not photo:
        var delta:=Vector2(15,15)
        var points:=[tray.position,tray.end,Vector2(tray.position.x,tray.end.y),Vector2(tray.end.x,tray.position.y)]
        for j in tiles.size():
            if i!=j:points.append_array(polygon(j))
        for v in polygon(i):
            for p in points:
                if v.distance_to(p)<delta.length():delta=p-v
        if delta.length()<18:translate([i],delta)
        return
    var joined:=true
    while joined:
        joined=false
        var ids:=members(i)
        for a in ids:
            for b in stack:
                if b in ids or tiles[a].angle!=tiles[b].angle:continue
                if absf(pivot[a].distance_to(pivot[b])-STEP)>.1:continue
                var target:Vector2=tiles[b].p+(pivot[a]-pivot[b]).rotated(angle(a))
                if target.distance_to(tiles[a].p)>23:continue
                for j in ids:
                    tiles[j].p=target+(pivot[j]-pivot[a]).rotated(angle(a))
                    tiles[j].group=tiles[b].group
                translate(members(i),Vector2.ZERO)
                joined=true
                break
            if joined:break
    if members(i).size()==20 and tiles[i].angle==0:
        for j in 20:tiles[j].p=tray.position+pivot[j]

func fits()->bool:
    if photo:
        for i in 20:
            if tiles[i].angle!=0 or tiles[i].p.distance_to(tray.position+pivot[i])>1:return false
        return true
    var polys:=[]
    for i in 7:
        var poly:=polygon(i)
        for p in poly:
            if not tray.grow(3).has_point(p):return false
        for other in polys:
            for common in Geometry2D.intersect_polygons(poly,other):
                if area(common)>120:return false
        polys.append(poly)
    return true

static func area(poly:PackedVector2Array)->float:
    var sum:=0.0
    for i in poly.size():sum+=poly[i].cross(poly[(i+1)%poly.size()])
    return absf(sum*.5)

func advance()->void:
    if held>=0:return
    if phase=="lid":
        phase="play"
    elif phase=="play":
        if not fits():
            status=words("还有没接上的边，或整幅图还没转正。","Check the joins and turn the picture upright.") if photo else words("还有木块重叠或伸出盒沿。","Some pieces overlap or extend beyond the rim.")
            sync()
            return
        phase="read"
    elif phase=="read":phase="sealed" if photo else "sent"
    else:
        game._dismiss_modal(true)
        return
    commit()
    if phase in ["sent","sealed"]:
        var tab:Control=game.stage.get_node_or_null("ParcelJob")
        if tab:tab.hide()

func sync()->void:
    if photo:
        var target:=1.0 if phase in ["play","read"] else 0.0
        if not is_equal_approx(target,lid_position):
            if motion:motion.kill()
            motion=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
            motion.tween_method(move_lid,lid_position,target,.28)
    for button in actions:button.visible=phase=="play"
    actions[0].disabled=picked<0
    actions[1].disabled=picked<0 or (photo and members(picked).size()<2)
    actions[2].disabled=history.is_empty()
    go.text={"lid":words("打开盖子","Lift lid"),"play":words("看地址","Read") if photo else words("检查","Check"),"read":words("合盖","Close lid") if photo else words("合盖寄出","Seal & post"),"sealed":words("带上","Take it"),"sent":words("收好","Done")}[phase]
    UI.fit_action(go,22,17)
    var line:=words("拖动拼片或整组。右键或 R 旋转，Tab 换片。","Drag a piece or group. Right click or R to turn. Tab cycles pieces.") if photo else words("拖动木块。R 旋转 45°，F 翻面，Tab 换块。","Drag to move. R rotates 45°, F flips. Tab cycles pieces.")
    if phase=="lid":line=words("透过盖子看得见字，却读不出地址。","I can see the writing through the lid, but the words are jumbled.")
    elif phase=="read":line=words("看清收件人后，把透明盖合好。","Read the address, then close the lid.") if photo else words("七块都平放进去了。","All seven lie flat.")
    elif phase=="sealed":line=words("盖好啦。带去社区中心，亲手交给南星。","Ready to take to Star South at the Community Center.")
    elif phase=="sent":line=words("寄给学校的七巧板已经放进发信格。","The school’s tangram is in the outgoing tray.")
    notice.text=status if status else line
    table.queue_redraw()

func move_lid(position_ratio:float)->void:
    lid_position=position_ratio
    table.queue_redraw()

func paint()->void:
    var wood:=Color("815136")
    table.draw_rect(tray.grow(16),Color("472e26"))
    table.draw_rect(tray.grow(12),Color("dfa367"))
    table.draw_rect(tray.grow(5),wood)
    table.draw_rect(tray,Color("edc591"))
    var border:=Color("714832")
    if photo and lid_position>=1:draw_lid(wood)
    for i in stack:
        var poly:=polygon(i)
        var moving:bool=held>=0 and tiles[held].group==tiles[i].group
        var shade:=Transform2D(0,Vector2(5,10) if moving else Vector2(1,3))*poly
        table.draw_colored_polygon(shade,Color("4026138c"))
        if photo:
            var uv:PackedVector2Array=shapes[i].duplicate()
            for j in uv.size():uv[j]/=SIZE
            table.draw_colored_polygon(poly,Color.WHITE,uv,sheet.get_texture())
        else:
            table.draw_colored_polygon(Transform2D(0,Vector2(0,7))*poly,Color("663924"))
            table.draw_colored_polygon(poly,Color(WOOD[i]))
            var inset:=PackedVector2Array()
            for v in poly:inset.append(v.lerp(tiles[i].p,.032))
            inset.append(inset[0])
            table.draw_polyline(inset,Color("ffedba66"),2.5,true)
        poly.append(poly[0])
        table.draw_polyline(poly,Color("fff5d1") if picked==i and phase=="play" else border,4 if picked==i and phase=="play" else 1.4,true)
    if (photo and lid_position<1) or phase=="sent":draw_lid(wood)

func draw_lid(wood:Color)->void:
    var lid:=Rect2(tray.position.lerp(Vector2(836,159),lid_position),tray.size)
    table.draw_rect(lid,Color("b9deed28") if photo else wood)
    table.draw_rect(lid,Color("edd9bdad"),false,5)
    table.draw_line(lid.position+Vector2(6,8),lid.position+Vector2(lid.size.x-8,8),Color("ffffff88"),3)
    table.draw_line(lid.end-Vector2(132,6),lid.end-Vector2(6,132),Color("ffffff22"),22)
