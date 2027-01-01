extends Control
## Small counter jobs. The same transformed polygons drive picking, contact and drawing.
const UI=preload("res://scripts/ui/paper_ui.gd")
const P=preload("res://scripts/ui/town_stationery.gd")
const Desk=preload("res://scripts/campaign/daily_mail_desk.gd")
const Photo=preload("res://scripts/campaign/gift_photo.gd")
const Letter=preload("res://scripts/rebuild/character_handwriting.gd")
const SIZE:=Vector2(680,544)
const STEP:=136.0
const TANGRAM:=[
    [[0,0],[4,0],[2,2]],[[0,0],[2,2],[0,4]],[[2,4],[4,2],[4,4]],
    [[2,2],[3,1],[4,2],[3,3]],[[4,0],[4,2],[3,1]],[[1,3],[3,3],[2,2]],
    [[0,4],[1,3],[3,3],[2,4]]]
const WOOD:=["ac5137","437a76","d0903e","d9b879","cd7350","659b91","65728a"]
const Lighting=preload("res://scripts/rebuild/room_light.gd")
const NONE:=Vector2.INF
const CONTACT:=22.0
var catch_at:=NONE
var lift_from:=Vector2.ZERO
var pickup_offset:=Vector2.ZERO
var over_piece:=-1
const WORK:=Rect2(42,114,1486,645)
# The first incoming envelope on DailyMailDesk is centred at (800,476).
# Frame the two trays as one object between the parcel and the telephone.
const OPEN_CENTRE:=Vector2(810,431)
const OPEN_SCALE:=.91
const CLOSED_SCALE:=1.03
var game
var photo:=false
var sheet:SubViewport
var table:Control
var tray:Rect2
var tiles:Array=[]
var pivot:Array=[]
var shapes:Array=[]
var stack:Array=[]
var joined_tick:=false
var hint_piece:=-1
var hint_level:=0
var clue:Button
var held:=-1
var picked:=-1
var last:Vector2
var phase:="lid"
var lid_position:=0.0
var lid_sound_pending := false
var motion:Tween
var number:int
var notice:Label
var inscription:Label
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
    if not photo_job:
        if int(state.day)!=4:return
        # The public reply now arrives tomorrow. Mingming can still leave
        # today's optional box after the counter has opened for the day.
        if preload("res://scripts/sharing/week.gd").active(state):
            if not preload("res://scripts/sharing/week.gd").unlocked(state):return
        elif int(state.events.solmere.step)<2:return
    var key:="south_box" if photo_job else "school_box"
    if state.get(key,{}).get("phase","") in ["sent","sealed"]:return
    var text:String=host._tr("透明盒","Clear case") if photo_job else host._tr("冥冥的七巧板","Mingming’s tangram")
    # Rest against the front edge of the painted desk, clear of Jo’s letter
    # at x1074 and the mail tray. The foreshortened top is lower than the lid
    # in the overhead view. Keep the sender’s identifying mark on the rim.
    var tab:=Desk.bare(UI.button(host.stage,"",Rect2(644,693,198,113),open_job.bind(host,room,photo_job)))
    tab.accessibility_name=text
    tab.tooltip_text=text
    tab.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    tab.draw.connect(draw_miniature.bind(tab,photo_job))
    for event:Signal in [tab.mouse_entered,tab.mouse_exited,tab.focus_entered,tab.focus_exited]:
        event.connect(tab.queue_redraw)
    tab.name="ParcelJob"
    tab.visible=host.post_office_room_index==1
    room.room_changed.connect(func(index:int):
        tab.visible=index==1 and host.campaign.journey.state.get(key,{}).get("phase","") not in ["sent","sealed"])

static func draw_miniature(tab:Button,photo_job:bool)->void:
    if not tab.is_visible_in_tree():return
    var edge:=Color("70402b")
    var raised:=tab.has_focus() or tab.is_hovered()
    var front:=Rect2(7,79,177,21)
    var top:=PackedVector2Array([Vector2(23,5),Vector2(178,5),Vector2(184,81),Vector2(7,81)])
    tab.draw_colored_polygon(Transform2D(0,Vector2(5,26))*top,Color("4622148e"))
    tab.draw_rect(front,edge)
    tab.draw_rect(front.grow(-3),Color("a66743"))
    tab.draw_colored_polygon(top,Color("693b2b"))
    var rim:=top.duplicate()
    rim.append(top[0])
    tab.draw_polyline(rim,Color("ffda81") if raised else Color("cd905b"),6,true)
    if photo_job:
        # Small fragments of the original photograph, never a separate address.
        var dog:=Photo.Supplied.texture("nanxing_happy")
        var scatter:=[8,11,1,13,16,4,17,7,6,19,9,0,10,12,2,3,5,18,14,15]
        for j in 20:
            var part:int=scatter[j]
            var at:=Vector2(27+29*(j%5),10+(j/5)*16)
            var clip:=Rect2(Vector2(part%5,part/5)*Vector2(342,427),Vector2(342,427))
            tab.draw_rect(Rect2(at,Vector2(28,15)),Color("bb4e36" if part<5 else ("ebdcb3" if part>14 else "8baf99")))
            tab.draw_texture_rect_region(dog,Rect2(at,Vector2(28,15)),clip)
        tab.draw_colored_polygon(top,Color("bfddd73e"))
        tab.draw_polyline(rim,Color("ecf8ecc0"),2,true)
        for offset in [0,9]:tab.draw_line(Vector2(103+offset,76),Vector2(148+offset,12),Color("fbf8dc85"),4,true)
    else:
        tab.draw_colored_polygon(top,Color("ae6940"))
        tab.draw_colored_polygon(top,Color(1.55,1.43,1.36,1),PackedVector2Array([Vector2(.12,.21),Vector2(.86,.21),Vector2(.86,.73),Vector2(.12,.73)]),P.WOOD)
        tab.draw_set_transform(Vector2(49,16),0,Vector2(.21,.102))
        cutter(tab)
        tab.draw_set_transform_matrix(Transform2D.IDENTITY)
        # The label stays tied to the same catch when unfolded.
        tab.draw_line(Vector2(179,50),Vector2(151,48),Color("b68854"),2,true)
        tab.draw_set_transform(Vector2(143,37),.07)
        tab.draw_texture_rect(P.stock(),Rect2(0,0,54,27),false,Color("ffedca"))
        tab.draw_circle(Vector2(5,6),2,Color("774227"))
        for y in [8,14,19]:
            tab.draw_line(Vector2(11,y),Vector2(42 if y<19 else 32,y),Color("825233a8"),1)
        tab.draw_set_transform_matrix(Transform2D.IDENTITY)
    for x in [29,146]:
        tab.draw_rect(Rect2(x,78,17,19),edge)
        tab.draw_rect(Rect2(x+2,79,13,14),Color("f5c876"))
    tab.draw_line(Vector2(10,81),Vector2(181,81),Color("ffde916d"),3,true)

static func open_job(host,room,photograph:bool)->void:
    if host.busy or room.transitioning or is_instance_valid(host.modal):return
    var overlay:Control=host._overlay(false,.2,false)
    overlay.name="ParcelTable"
    var puzzle:=new()
    puzzle.name="PackingPuzzle"
    puzzle.photo=photograph
    puzzle.game=host
    UI.place(puzzle,overlay,Rect2(0,0,1600,900))

static func print_icon(parent:Control,bounds:Rect2,en:bool)->Control:
    var width:=minf(bounds.size.x,bounds.size.y*1.25)
    var size:=Vector2(width,width*.8)
    var frame:=Control.new()
    P.quiet(frame,parent,Rect2(bounds.get_center()-size*.5,size))
    frame.draw.connect(func():
        frame.draw_rect(Rect2(Vector2.ZERO,size).grow(4),Color("83502d"))
        frame.draw_set_transform(Vector2.ZERO,0,size/(SIZE*2))
        paint_print(frame,en)
        for i in 20:
            var poly:=shape(i)
            poly.append(poly[0])
            frame.draw_polyline(Transform2D(0,Vector2.ZERO).scaled(Vector2.ONE*2)*poly,Color("72453870"),4,true))
    return frame

static func check_address(host,back:Callable)->void:
    if host.campaign.journey.state.get("south_box",{}).get("phase","")!="sealed":return
    var root:Control=host._overlay(true,.48,true)
    root.name="CheckClearCase"
    root.set_meta("on_dismiss",back)
    print_icon(root,Rect2(370,80,860,688),host.preferences.values.language=="en")
    P.close_tab(root,Rect2(1280,66,72,72),host._dismiss_modal.bind(true)).name="CloseClearCase"
    UI.paper_action(root,host._tr("放回邮袋","Back to my bag"),Rect2(631,801,333,62),host._dismiss_modal.bind(true)).name="ReturnClearCase"

static func mount_delivery(host)->void:
    if host.view!="world" or not host.campaign.active():return
    show_kept_gift(host)
    if host.stage.has_node("PresentPuzzle"):return
    var state:Dictionary=host.campaign.journey.state
    if int(state.day)!=5 or state.get("south_box",{}).get("phase","")!="sealed":return
    var button:=UI.paper_action(host.stage,host._tr("交给南星","Give to Star South"),Rect2(640,733,320,63),deliver.bind(host))
    button.name="PresentPuzzle"
    button.hide()
    var timer:=Timer.new()
    timer.wait_time=.18
    timer.timeout.connect(func():
        button.visible=host.campaign.journey.state.get("south_box",{}).get("phase","")=="sealed" and _recipients_here(host))
    button.add_child(timer)
    timer.start()

static func _recipients_here(host)->bool:
    if host.busy or is_instance_valid(host.modal) or not host.campaign.at("community_center"):return false
    # cici reacts to the dog at the lid. Neither can be elsewhere on a
    # resumed visit, even if Anne is standing on the right street.
    var south:=host._street_road.world.get_node_or_null("NanxingWorld") as Control
    return host.SpeechArt.painted(south) and host.SpeechArt.painted(host.resident_portrait("cici","community"))

static func deliver(host)->void:
    if not _recipients_here(host):return
    var journey=host.campaign.journey
    var parcel:Dictionary=journey.state.get("south_box",{})
    if parcel.get("phase","")!="sealed":return
    parcel.phase="sent"
    if not journey.save():
        parcel.phase="sealed"
        host._show_save_problem(journey.last_error)
        return
    var button:=host.stage.get_node_or_null("PresentPuzzle") as Button
    if button:button.hide()
    host.sound.play("paper")
    show_kept_gift(host)
    var d=preload("res://scripts/chess_corner/visitor.gd").new_dialogue(host,"SouthThanks")
    d.light_source=host.walker
    d.configure("cici",host._tr("南星，别舔！你看，盖子上又多了个鼻印。","Star South, don’t lick it! Now there’s a nose print on the lid."),[],"courier_source.jpg","cast/community_portrait.png")
    d.advanced.connect(d.finish)

static func show_kept_gift(host)->void:
    if not is_instance_valid(host._street_road) or host._street_road.family!="community":return
    if host.campaign.journey.state.get("south_box",{}).get("phase","")!="sent":return
    var world=host._street_road.world
    if world.has_node("DisplayedPuzzle"):return
    var frame:=print_icon(world,Rect2(2958,617,102,82),host.preferences.values.language=="en")
    frame.name="DisplayedPuzzle"

static func paint_print(canvas:Control,english:bool)->void:
    # This is the same courtyard and the same South as the garden print.
    # Do not add the second subject of cici's separate paired gift.
    var bg:=Photo.Supplied.world_texture(Photo.STREET,Photo.COURTYARD)
    var crop:=bg.get_size()
    var view:=SIZE*minf(crop.x/SIZE.x,crop.y/SIZE.y)
    canvas.draw_texture_rect_region(bg,Rect2(Vector2.ZERO,SIZE*2),Rect2((crop-view)*.5,view))
    var south:=Photo.Supplied.texture("nanxing_happy")
    canvas.draw_texture_rect_region(south,Rect2(191,107,978,978),Rect2(0,0,1710,1710))
    canvas.draw_rect(Rect2(0,0,1360,151),Color("ad4037"))
    canvas.draw_rect(Rect2(0,137,1360,6),Color("e2b971"))
    canvas.draw_string(UI.ACTION_FONT,Vector2(0,103),"Congratulations!" if english else "恭喜！",HORIZONTAL_ALIGNMENT_CENTER,1360,85,Color("fff0c4"))
    canvas.draw_rect(Rect2(0,881,1360,207),Color("f9e7cbf8"))
    canvas.draw_string(Letter.font_for("cici",english),Vector2(0,1009),"Star South, Community Center" if english else "社区中心　南星 收",HORIZONTAL_ALIGNMENT_CENTER,1360,76,Color("473539"))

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
    elif not photo:phase="check"
    if photo and phase in ["play","read"]:lid_position=1.0
    prior=snapshot()
    # Opening and closing the lid without taking a piece must not reroll the print.
    if saved.is_empty():
        var journey=game.campaign.journey
        journey.state[key()]=prior.duplicate(true)
        if not journey.save():
            journey.state.erase(key())
            status=words("还没能记下摆法。挪动后再试一次。","Couldn’t save this layout. Moving a piece will try again.")
    table=Control.new()
    UI.place(table,self,Rect2(0,0,1600,900))
    if not photo:
        var hour:=float(game.core.state.minute)
        table.modulate=Lighting.color_at(hour,Lighting.ROOM_COLORS).lerp(Color("ffdeb3"),Lighting.lamp_level(hour)*.20)
    table.draw.connect(paint)
    table.gui_input.connect(pointer)
    inscription=UI.paper_heading(self,"",Rect2(279,131,729,58),28)
    inscription.add_theme_color_override("font_color",Desk.INK)
    UI.tool_close(self,Vector2(1330,132),game._dismiss_modal.bind(true)).name="LeaveBox"
    P.paper(self,Rect2(51,782,850,82),-.006).name="ActionPaper"
    notice=UI.label(self,"",Rect2(79,783,794,80),25,P.INK)
    notice.clip_text=true
    notice.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    actions.append(UI.paper_action(self,words("旋转","Turn"),Rect2(942,792,130,62),turn))
    actions.append(UI.paper_action(self,words("分开","Separate") if photo else words("翻面","Flip"),Rect2(1080,792,157,62),split_or_flip))
    actions.append(UI.paper_action(self,words("撤销","Undo"),Rect2(1246,792,120,62),undo))
    go=UI.paper_action(self,"",Rect2(1374,792,183,62),advance,true)
    go.name="BoxLid"
    actions[0].name="TurnTile"
    actions[1].name="SeparateTile"
    actions[2].name="UndoTile"
    clue=UI.paper_action(self,"",Rect2(1041,132,265,56),edge_hint)
    clue.name="EdgeHint"
    sync()

func make_photo()->void:
    sheet=SubViewport.new()
    sheet.size=Vector2i(SIZE*2)
    sheet.disable_3d=true
    sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
    add_child(sheet)
    var print_face:=Control.new()
    UI.place(print_face,sheet,Rect2(Vector2.ZERO,SIZE*2))
    print_face.draw.connect(paint_print.bind(print_face,en))

func clear_hint()->void:
    if hint_level>0:status=""
    hint_piece=-1
    hint_level=0

func edge_hint()->void:
    if phase!="play" or held>=0:return
    if picked<0:
        status=words("先选一块。按 Tab 也能从下面找出来。","Choose a piece. Tab also picks up pieces underneath.")
        sync()
        return
    if hint_piece!=picked:clear_hint()
    hint_piece=picked
    hint_level+=1
    if hint_level>4:
        clear_hint()
    elif fits():
        status=words("都放平了。再看一眼，就可以合盖了。","Everything lies flat. One last look, then close the lid.")
        hint_level=4
    elif photo:
        match hint_level:
            1:
                status=words("先找直边和断开的笔画。拿不准的，先搁在右边盖子上。","Look for flat edges and broken strokes. Set spare pieces on the lid.")
            2:
                if picked>=15:status=words("这一片带着地址。试着把字转正，看看哪一笔能接上。","Turn the writing upright. Look for a stroke that continues across the edge.")
                elif picked<5:status=words("红横幅两端的那道金线，可以接起来。","Follow the gold stripe on the red banner.")
                elif picked%5 in [0,4]:status=words("这一块有条直边。贴着盒沿试试。","This piece has a flat side. Try it against the rim.")
                else:status=words("留心耳朵和屋檐交界的颜色。","Look where the ears meet the roofline.")
            3:
                var n:int=(4-int(tiles[picked].angle))%4
                status=words("方向对了。沿着这行找相邻的边。","Right way up. Look along the row for a matching edge.") if n==0 else words("这片再顺时针转 %d 次就正了。","Turn this piece clockwise %d more time(s).")%n
            4:status=words("铜线圈出这片在盒底的位置。仍由你来放。","The brass outline marks just this piece. Place it when you’re ready.")
    else:
        match hint_level:
            1:status=words("七块正好铺满盒底。先看看两块最大的三角形。","The seven pieces fill the base. Start with the two biggest triangles.")
            2:status=words("大三角形的长边，和盒子的一条边一样长。","The longest side of either large triangle spans one whole side of the box.")
            3:
                if picked==6:status=words("斜着的这块，翻面才会换方向。旋转不会。","Flip the slanted piece to reverse its slope. Turning it won’t do that.")
                elif picked in [0,1]:status=words("试着把这块的直角朝向盒子正中。","Try putting its right angle at the centre of the box.")
                elif picked==3:status=words("让小正方形的一个角碰到盒子中心。","Try touching one corner of the square to the centre.")
                else:status=words("可以让小三角形和方块共用一条边。","A little triangle can share an edge with the square.")
            4:status=words("铜线是一种摆法里的位置，别的拼法也可以。","The brass outline is one possibility. Other arrangements work too.")
    sync()

func draw_clue()->void:
    if hint_level!=4 or hint_piece<0 or phase!="play" or fits():return
    var outline:PackedVector2Array=Transform2D(0,tray.position)*shapes[hint_piece]
    outline.append(outline[0])
    table.draw_polyline(outline,Color("593014c2"),6.0,true)
    table.draw_polyline(outline,Color("ffdb78"),3.0,true)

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
            rest=tray.position+Vector2(k%5+.5,k/5+.5)*STEP+Vector2(rng.randf_range(-17,17),rng.randf_range(-17,17))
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
            tiles[i].lean=rng.randi_range(-140,140)/1000.0
            # Keep the raised tabs under the transparent lid, including rotated edge pieces.
            var bounds:=Rect2(rest,Vector2.ZERO)
            for v in polygon(i):bounds=bounds.expand(v)
            tiles[i].p+=Vector2.ZERO.clamp(tray.position-bounds.position,tray.end-bounds.end)
        translate([i],Vector2.ZERO)

func snapshot()->Dictionary:
    var pieces:=[]
    for piece in tiles:pieces.append([piece.p.x,piece.p.y,piece.angle,piece.flip,piece.group,roundi(float(piece.get("lean",0.0))*1000.0)/1000.0])
    return {"phase":phase,"seed":number,"tiles":pieces,"stack":stack.duplicate()}

func restore(saved:Dictionary)->void:
    phase=saved.phase
    stack=saved.stack.map(func(i):return int(i))
    for i in tiles.size():
        var values:Array=saved.tiles[i]
        tiles[i]={"p":Vector2(values[0],values[1]),"angle":int(values[2]),"flip":values[3],"group":int(values[4]),"lean":float(values[5]) if values.size()>5 else 0.0}

func commit(record:=true)->void:
    clear_hint()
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
    var closing_lid: bool = prior.phase == "read" and phase in ["sealed", "sent"]
    var save:=next.duplicate(true)
    save.history=past
    journey.state[key()]=save
    if journey.save():
        prior=next
        history=past
        status=""
        if closing_lid:
            if photo:
                lid_sound_pending = true
            else:
                game.sound.play("parcel_lid_close")
        else:
            game.sound.play("chess_wood" if joined_tick or not photo else "paper_stop", -6)
        joined_tick=false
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
    return tiles[i].angle*(PI*.5 if photo else PI*.25)+float(tiles[i].get("lean",0))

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
    if picked<0 or phase!="play" or (photo and held>=0):return
    var ids:=members(picked)
    var origin:Vector2=tiles[picked].p
    for i in ids:
        tiles[i].lean=0.0
        tiles[i].angle=(int(tiles[i].angle)+1)%(4 if photo else 8)
        tiles[i].p=origin+(tiles[i].p-origin).rotated(PI*.5 if photo else PI*.25)
    if held>=0:
        pickup_offset=pickup_offset.rotated(PI*.25)
        move_wood(last)
        game.sound.play("chess_lift",-11)
        return
    translate(ids,Vector2.ZERO)
    snap(picked)
    commit()

func split_or_flip()->void:
    if picked<0 or phase!="play" or (photo and held>=0):return
    var ids:=members(picked)
    if photo:
        for i in ids:tiles[i].group=i
        translate([picked],Vector2(28,26))
    else:
        tiles[picked].flip=not tiles[picked].flip
        if held>=0:
            var local:=pickup_offset.rotated(-angle(picked))
            pickup_offset=Vector2(-local.x,local.y).rotated(angle(picked))
            move_wood(last)
            game.sound.play("chess_lift",-11)
            return
        translate([picked],Vector2.ZERO)
        snap(picked)
    commit()

# A grip remains attached to one material point even while the block
# touches the edge of the work area or turns under the mouse.
func move_wood(at:Vector2)->void:
    last=at
    translate([held],at-pickup_offset-tiles[held].p)
    catch_at=wood_rest(held)
    table.queue_redraw()

func top_at(at:Vector2)->int:
    for n in range(stack.size()-1,-1,-1):
        var i:int=stack[n]
        if Geometry2D.is_point_in_polygon(at,polygon(i)):return i
    return -1

func pointer(event:InputEvent)->void:
    if phase in ["lid","check"] and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and tray.has_point(event.position):
        advance()
        return
    if phase!="play":return
    if photo and lid_position<1.0:
        if event is InputEventMouseButton and event.pressed:
            if motion:motion.kill()
            move_lid(1.0)
        return
    if not photo and event is InputEventMouseMotion and held<0:
        var over:=top_at(event.position)
        if over!=over_piece:
            over_piece=over
            table.mouse_default_cursor_shape=CURSOR_POINTING_HAND if over>=0 else CURSOR_ARROW
            table.queue_redraw()
    if event is InputEventMouseButton:
        if not photo and held>=0 and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
            turn()
            return
        if event.pressed and held<0 and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
            for n in range(stack.size()-1,-1,-1):
                var i:int=stack[n]
                if not Geometry2D.is_point_in_polygon(event.position,polygon(i)):continue
                picked=i
                if event.button_index==MOUSE_BUTTON_RIGHT:
                    turn()
                    return
                if event.button_index!=MOUSE_BUTTON_LEFT:return
                held=i
                lift_from=tiles[i].p
                pickup_offset=event.position-lift_from
                catch_at=NONE
                if not photo:table.mouse_default_cursor_shape=CURSOR_DRAG
                if photo:tiles[i].lean=0.0
                game.sound.play("letter_lift" if photo else "chess_lift",-9)
                last=event.position
                for j in members(i):
                    stack.erase(j)
                    stack.append(j)
                sync()
                break
        elif not event.pressed and held>=0 and event.button_index==MOUSE_BUTTON_LEFT:
            if event.canceled:restore(prior)
            elif not photo:
                move_wood(event.position)
                if tiles[held].p.distance_to(lift_from)<3 and prior.tiles[held][2]==tiles[held].angle and prior.tiles[held][3]==tiles[held].flip:
                    restore(prior)
                elif catch_at!=NONE:
                    tiles[held].p=catch_at
                elif touches_box(held):
                    # Never file a piece through a neighbour or a raised lip.
                    restore(prior)
                    game.sound.play("chess_wood",-12)
                catch_at=NONE
            else:
                translate(members(held),event.position-last)
                snap(held)
            held=-1
            table.mouse_default_cursor_shape=CURSOR_ARROW
            commit()
    elif event is InputEventMouseMotion and held>=0:
        if not photo:
            move_wood(event.position)
            return
        translate(members(held),event.position-last)
        last=event.position
        table.queue_redraw()

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and held>=0:
        restore(prior)
        held=-1
        catch_at=NONE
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

func touches_box(i:int)->bool:
    for poly in Geometry2D.intersect_polygons(polygon(i),box_outline()):
        if area(poly)>1.0:return true
    return false

func box_outline()->PackedVector2Array:
    return PackedVector2Array([tray.position,Vector2(tray.end.x,tray.position.y),tray.end,Vector2(tray.position.x,tray.end.y)])

func wood_rest(i:int)->Vector2:
    var origin:Vector2=tiles[i].p
    if not tray.grow(CONTACT).has_point(origin):return NONE
    var face:=polygon(i)
    var fixed:=[box_outline()]
    for j in tiles.size():
        if j!=i and tray.has_point(tiles[j].p):fixed.append(polygon(j))
    # Corner to corner and corner to seam. Two vertices on a long edge
    # can seat even when neither reaches a corner. No solution map is used.
    var candidates:={Vector2.ZERO:0}
    for target:PackedVector2Array in fixed:
        for k in target.size():
            var a:=target[k]
            var b:=target[(k+1)%target.size()]
            for v in face:
                var end:Vector2=a-v
                if end.length()<=CONTACT:candidates[end]=4
                var along:=Geometry2D.get_closest_point_to_segment(v,a,b)-v
                if along.length()<=CONTACT:
                    candidates[along]=int(candidates.get(along,0))+1
    var best:=NONE
    var cost:=INF
    for d:Vector2 in candidates:
        var price:float=d.length()-minf(4,float(candidates[d]))*6.0
        if price>=cost:continue
        var valid:=true
        for v in face:
            if not tray.grow(.25).has_point(v+d):
                valid=false
                break
        if not valid:continue
        var moved:=Transform2D(0,d)*face
        for k in range(1,fixed.size()):
            for clash in Geometry2D.intersect_polygons(moved,fixed[k]):
                if area(clash)>.8:
                    valid=false
                    break
            if not valid:break
        if valid:
            best=origin+d
            cost=price
    return best

func snap(i:int)->void:
    if not photo:
        var place:=wood_rest(i)
        if place!=NONE:tiles[i].p=place
        return
    # The lid is a resting surface only. A group must return to the box
    # before it can join other pieces or be accepted as the finished print.
    var group:=members(i)
    for j in group:tiles[j].lean=0.0
    if not tray.grow(23).has_point(tiles[i].p):return
    var gap:Vector2=tray.position+pivot[i]-tiles[i].p
    if tiles[i].angle==0 and gap.length()<=23:
        for j in group:tiles[j].p=tray.position+pivot[j]
    var joined:=true
    while joined:
        joined=false
        var ids:=members(i)
        for a in ids:
            if not tray.has_point(tiles[a].p):continue
            for b in stack:
                if b in ids or tiles[a].angle!=tiles[b].angle:continue
                if not tray.has_point(tiles[b].p) or absf(tiles[b].get("lean",0.0))>.001:continue
                if absf(pivot[a].distance_to(pivot[b])-STEP)>.1:continue
                var target:Vector2=tiles[b].p+(pivot[a]-pivot[b]).rotated(angle(a))
                if target.distance_to(tiles[a].p)>23:continue
                if not tray.has_point(target):continue
                # A large joined group resting on the lid must come back inside too.
                var delta_to_match:Vector2=target-tiles[a].p
                var inside:=true
                for j in ids:
                    if not tray.has_point(tiles[j].p+delta_to_match):
                        inside=false
                        break
                if not inside:continue
                for j in members(b):
                    if not tray.has_point(tiles[j].p):
                        inside=false
                        break
                if not inside:continue
                if tiles[a].p.distance_to(tray.position+pivot[a])<1 and target.distance_to(tiles[a].p)>1:continue
                for j in ids:
                    tiles[j].p=target+(pivot[j]-pivot[a]).rotated(angle(a))
                    tiles[j].group=tiles[b].group
                translate(members(i),Vector2.ZERO)
                joined_tick=true
                joined=true
                break
            if joined:break
    if members(i).size()==20 and tiles[i].angle==0 and tiles[i].p.distance_to(tray.position+pivot[i])<=28:
        for j in 20:tiles[j].p=tray.position+pivot[j]

func fits()->bool:
    if photo:
        for i in 20:
            if absf(angle(i))>.001 or tiles[i].p.distance_to(tray.position+pivot[i])>1:return false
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
    clear_hint()
    if phase in ["lid","check"]:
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
    clue.visible=phase=="play"
    if picked!=hint_piece and hint_level>0:clear_hint()
    clue.text=[words("看看边缘","Edges") if photo else words("看看形状","Shapes"),words("再看一眼","A closer look"),words("怎么看方向？","Orientation"),words("看这一块的位置","Show one spot"),words("收起提示","Hide hint")][hint_level]
    UI.fit_action(clue,22,17)
    if photo:
        var target:=1.0 if phase in ["play","read"] else 0.0
        if game.preferences.values.get("reduced_motion",false):
            if motion:motion.kill()
            move_lid(target)
        elif not is_equal_approx(target,lid_position):
            if motion:motion.kill()
            motion=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
            motion.tween_method(move_lid,lid_position,target,.28)
    for button in actions:button.visible=phase=="play"
    actions[0].disabled=picked<0
    actions[1].disabled=picked<0 or (photo and members(picked).size()<2)
    actions[2].disabled=history.is_empty()
    go.text={"check":words("取出清点","Take out"),"lid":words("打开盖子","Lift lid"),"play":words("看地址","Read") if photo else words("检查","Check"),"read":words("合盖","Close lid") if photo else words("合盖寄出","Seal & post"),"sealed":words("带上","Take it"),"sent":words("收好","Done")}[phase]
    UI.fit_action(go,22,17)
    var line:=words("在左边盒里拼，右边暂放。右键或 R 旋转，Tab 换片。","Assemble inside the left case. Rest pieces on the right. R rotates, Tab selects.") if photo else words("拖进盒里。右键或 R 旋转，F 翻面，Tab 换块。","Drag into the box. Right-click or R turns, F flips, Tab selects.")
    if phase=="check":line=words("先把木片取出来，数一数。","Take out the wooden pieces and count them.")
    elif phase=="read":line=words("看清收件人后，把透明盖合好。","Read the address, then close the lid.") if photo else words("七块都平放进去了。","All seven lie flat.")
    elif phase=="sealed":line=words("盖紧了。路上想再看地址，就从邮袋里拿出来。","The lid fits. You can check the address in your bag.")
    elif phase=="sent":line=words("寄给学校的七巧板已经放进发信格。","The school’s tangram is in the outgoing tray.")
    if photo:
        inscription.text=words("收件人的名字写在这几片上。","The name runs across several pieces.")
        if phase=="play" and picked>=0 and members(picked).size()>1:
            inscription.text=words("已经连在一起了。试着整块挪一挪。","They fit. I can move them together now.")
        if phase in ["read","sealed"]:
            inscription.text=words("原来是给南星的。","It’s for Star South.")
    else:
        inscription.text=words("冥冥的七巧板","Mingming’s tangram")
        if phase=="play":inscription.text=words("学校的七巧板","The school’s tangram")
        if phase in ["read","sent"]:inscription.text=words("一块也没少。","All seven. Not a single one missing.")
    var closed:=((photo and phase in ["lid","sealed"]) or (not photo and phase=="check")) and status.is_empty()
    get_node("ActionPaper").visible=not closed
    notice.visible=not closed
    go.position=Vector2(672,801) if closed else Vector2(1374,792)
    go.size=Vector2(256,62) if closed else Vector2(183,62)
    go.pivot_offset=go.size*.5
    inscription.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if closed else HORIZONTAL_ALIGNMENT_LEFT
    # The stack of pale envelopes ends at the left edge of the window.
    # Keep the light lettering entirely on the unobstructed wood.
    inscription.position=Vector2(384,126) if closed else Vector2(279,131)
    inscription.size=Vector2(832,42) if closed else Vector2(729,58)
    if closed and phase=="lid":inscription.text=words("透明盖松了。","The lid has come loose.")
    if closed and not photo:inscription.text=""
    P.fit(inscription,28)
    notice.text=status if status else line
    P.fit(notice,25)
    frame_case()
    table.queue_redraw()

func frame_case()->void:
    # Transform the same control used for drawing and gui_input. All saved
    # positions, undo states, keyboard steps and join tolerances stay local.
    var near:=1.0-lid_position if photo else 0.0
    table.pivot_offset=OPEN_CENTRE.lerp(tray.get_center(),near)
    table.position=Vector2(Desk.MAIL_SURFACE.get_center().x,476)-table.pivot_offset
    table.scale=Vector2.ONE*lerpf(OPEN_SCALE,CLOSED_SCALE,near)
    table.mouse_default_cursor_shape=CURSOR_DRAG if held>=0 else (CURSOR_POINTING_HAND if phase in ["check","lid"] else CURSOR_ARROW)

func move_lid(position_ratio:float)->void:
    lid_position=position_ratio
    if lid_sound_pending and is_zero_approx(lid_position):
        lid_sound_pending = false
        game.sound.play("parcel_lid_close")
    frame_case()
    table.queue_redraw()

func paint()->void:
    var wood:=Color("815136")
    if not photo:
        wood_box()
    else:
        table.draw_rect(Rect2(tray.position+Vector2(2,17),tray.size).grow(21),Color("321d177b"))
        table.draw_rect(Rect2(tray.position+Vector2(0,12),tray.size).grow(18),Color("55311f"))
        table.draw_rect(tray.grow(19),Color("472e26"))
        table.draw_rect(tray.grow(12),Color("dfa367"))
        table.draw_rect(tray.grow(5),wood)
        table.draw_rect(tray,Color("d8a46f"))
        for dx in [4,8,12]:
            table.draw_rect(tray.grow(dx),Color("efbe8060"),false,2)
        table.draw_rect(Rect2(tray.position,tray.size*Vector2(1,0)+Vector2(0,10)),Color("683b2588"))
        table.draw_rect(Rect2(tray.position,Vector2(6,tray.size.y)),Color("683b2560"))
        for pt in [tray.position,Vector2(tray.end.x,tray.position.y),tray.end,Vector2(tray.position.x,tray.end.y)]:
            var offset:Vector2=(pt-tray.get_center()).sign()
            table.draw_line(pt,pt+offset*17,Color("85431d"),2,true)
    if phase in ["check","sent"]:
        draw_lid(wood)
        school_tag()
        return
    if not photo and held>=0 and catch_at!=NONE and tray.has_point(catch_at):
        var seat:=Transform2D(0,catch_at-tiles[held].p)*polygon(held)
        table.draw_colored_polygon(seat,Color("edc98f68"))
        seat.append(seat[0])
        table.draw_polyline(seat,Color("ffe4a8"),3,true)
    var complete:=photo and fits()
    if complete:table.draw_texture_rect(sheet.get_texture(),tray,false)
    var border:=Color("714832")
    if photo and lid_position>=1:draw_lid(wood)
    for i in stack:
        var poly:=polygon(i)
        var moving:bool=held>=0 and tiles[held].group==tiles[i].group
        var active:bool=phase=="play" and picked>=0 and tiles[i].group==tiles[picked].group
        var rim:=poly.duplicate()
        rim.append(poly[0])
        if complete and not moving:
            table.draw_polyline(rim,Color("542b2237"),1.1,true)
            continue
        var rise:=Vector2(0,-8 if photo else -4) if moving else Vector2.ZERO
        var top:=Transform2D(0,rise)*poly
        var depth:=6 if photo or tray.has_point(tiles[i].p) else 10
        var shade:=Transform2D(0,Vector2(9,depth+10) if moving else Vector2(3,depth+4))*poly
        table.draw_colored_polygon(shade,Color("361a127a"))
        table.draw_colored_polygon(Transform2D(0,Vector2(0,depth))*top,Color("532e22"))
        table.draw_colored_polygon(Transform2D(0,Vector2(0,depth-2))*top,Color("ba8354" if photo else "864326"))
        table.draw_colored_polygon(Transform2D(0,Vector2(0,2))*top,Color("edd5a9" if photo else "c47947"))
        poly=top
        if photo:
            var uv:PackedVector2Array=shapes[i].duplicate()
            for j in uv.size():uv[j]/=SIZE
            table.draw_colored_polygon(poly,Color.WHITE,uv,sheet.get_texture())
        else:
            var tint:=Color(WOOD[i])
            if over_piece==i and held<0:tint=tint.lightened(.07)
            table.draw_colored_polygon(poly,tint)
            var uv:=PackedVector2Array()
            for v:Vector2 in shapes[i]:
                uv.append(Vector2(.12+v.x*.0012,.212+v.y*.00089))
            table.draw_colored_polygon(poly,Color(2.13,2.97,3.9,.38),uv,P.WOOD)
        poly.append(poly[0])
        for n in range(1,poly.size()):
            var a:=poly[n-1]
            var b:=poly[n]
            var normal:=(b-a).orthogonal().normalized()
            var highlight:=normal.dot(Vector2(-.4,-.9))>0
            table.draw_line(a-normal*1.6,b-normal*1.6,Color("ffffedbe") if highlight else Color("6b391755"),2.8,true)
        table.draw_polyline(poly,Color("ffe9ad") if active else border,3.1 if active else 1.2,true)
    draw_clue()
    if photo and lid_position<1:draw_lid(wood)
    elif not photo and phase=="read":school_tag()

# A small boat printed from seven pieces on the lid of the school set.
# Reuse this same print in the foreshortened view across the counter.
static func cutter(canvas:CanvasItem)->void:
    var blocks:=[
        [0,138,76,138,76,214],[76,138,154,138,76,214],
        [76,214,154,138,231,138,153,214],[153,214,231,138,231,214],
        [231,138,305,138,231,214],[34,125,154,5,154,125],[166,32,259,125,166,125]]
    for i in blocks.size():
        var points:=PackedVector2Array()
        for j in range(0,blocks[i].size(),2):
            points.append(Vector2(blocks[i][j],blocks[i][j+1]))
        canvas.draw_colored_polygon(points,Color(["e4ad61","cf7553","547878","e4ad61","cf7553","ffe4ae","efbb72"][i]))
        points.append(points[0])
        canvas.draw_polyline(points,Color("875437"),3,true)

func wood_box()->void:
    var base:=tray.grow(21)
    table.draw_rect(Rect2(base.position+Vector2(6,21),base.size),Color("28131266"))
    table.draw_rect(Rect2(base.position+Vector2(0,14),base.size),Color("743e26"))
    table.draw_rect(base,Color("c58954"))
    table.draw_rect(Rect2(base.position,Vector2(base.size.x,4)),Color("ecb974"))
    table.draw_rect(tray.grow(3),Color("865539"))
    table.draw_rect(tray,Color("c49865"))
    table.draw_texture_rect_region(P.WOOD,tray,Rect2(345,163,1280,367),Color(1.91,2.37,2.75,.42))
    table.draw_rect(Rect2(tray.position,Vector2(tray.size.x,12)),Color("673d2a66"))
    table.draw_rect(Rect2(tray.position,Vector2(7,tray.size.y)),Color("673d2a44"))
    for dx in [82,433]:
        var clasp:=Rect2(tray.position+Vector2(dx,548),Vector2(32,22))
        table.draw_rect(clasp,Color("79432e"))
        table.draw_rect(clasp.grow(-2),Color("d9a256"))
        table.draw_circle(clasp.get_center(),3.3,Color("875338"),true,-1,true)

func school_tag()->void:
    var ink:=Letter.font_for("冥冥",en)
    # A slack cotton string rests on the counter from the brass catch
    # to the punched corner. Neither end disappears behind a hard join.
    var tie:=Vector2(688,414)
    var tag:=Transform2D(-.047,Vector2(818,303))
    var eye:=tag*Vector2(36,46)
    var thread:=Curve2D.new()
    thread.add_point(tie,Vector2.ZERO,Vector2(57,73))
    thread.add_point(eye,Vector2(-76,8))
    var line:=thread.get_baked_points()
    table.draw_polyline(Transform2D(0,Vector2(1,4))*line,Color("4322157e"),6,true)
    table.draw_polyline(line,Color("d7ac75"),5,true)
    table.draw_circle(tie,8,Color("bc874e"),true,-1,true)
    table.draw_circle(tie,4,Color("824628"),true,-1,true)
    table.draw_set_transform_matrix(tag)
    var card:=PackedVector2Array([Vector2(0,35),Vector2(33,0),Vector2(559,2),Vector2(561,253),Vector2(34,255),Vector2(0,224)])
    table.draw_colored_polygon(Transform2D(0,Vector2(2,8))*card,Color("341a1566"))
    table.draw_colored_polygon(Transform2D(0,Vector2(0,3))*card,Color("ca9866"))
    var uv:=PackedVector2Array()
    for point:Vector2 in card:uv.append((Vector2(250,186)+point)/P.STOCK.get_size())
    table.draw_colored_polygon(card,Color("ffefce"),uv,P.STOCK)
    for k in 2:
        var msg:=words("给学校的孩子们。","For the children at school.") if k==0 else words("麻烦你数数，七块都在吗？","Are all seven pieces in there?")
        var pt:=33
        while pt>22 and ink.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>470:pt-=1
        table.draw_string(ink,Vector2(83-k*12,86+k*57),msg,HORIZONTAL_ALIGNMENT_LEFT,471,pt,Color("594b41"))
    table.draw_string(ink,Vector2(259,208),words("冥冥","Mingming"),HORIZONTAL_ALIGNMENT_RIGHT,235,32,Color("594b41"))
    table.draw_set_transform_matrix(Transform2D.IDENTITY)
    table.draw_circle(eye,12,Color("c79450"),true,-1,true)
    table.draw_circle(eye,7,Color("633e2b"),true,-1,true)
    table.draw_line(eye+Vector2(-40,8),eye,Color("d7ac75"),5,true)
    table.draw_circle(eye,4,Color("c69961"),true,-1,true)

func draw_lid(wood:Color)->void:
    var lid:=Rect2(tray.position.lerp(Vector2(836,159),lid_position),tray.size)
    if photo:
        table.draw_rect(Rect2(lid.position+Vector2(3,9),lid.size).grow(7),Color("36231b92"),false,8)
        table.draw_rect(lid.grow(6),Color("a4c7c385"),false,8)
        table.draw_line(lid.position+Vector2(3,2),Vector2(lid.position.x+4,lid.end.y),Color("fffceb88"),3)
        for x in [.13,.83]:
            var at:=lid.position+Vector2(lid.size.x*x,lid.size.y)
            table.draw_rect(Rect2(at-Vector2(0,6),Vector2(42,22)),Color("82482e"))
            table.draw_rect(Rect2(at-Vector2(0,7),Vector2(42,15)),Color("edbb70"))
        table.draw_rect(lid,Color("b9deed19"))
        table.draw_rect(lid,Color("edd9bdad"),false,5)
        table.draw_line(lid.position+Vector2(6,8),lid.position+Vector2(lid.size.x-8,8),Color("ffffff88"),3)
        table.draw_line(lid.end-Vector2(132,6),lid.end-Vector2(6,132),Color("ffffff22"),22)
    else:
        table.draw_rect(lid.grow(7),wood)
        table.draw_texture_rect_region(P.WOOD,lid.grow(5),Rect2(354,168,1340,355),Color(1.64,1.65,1.57))
        table.draw_set_transform(lid.get_center()-Vector2(153,107),0)
        cutter(table)
        table.draw_set_transform_matrix(Transform2D.IDENTITY)
