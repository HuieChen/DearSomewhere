extends "res://tests/five_day_playthrough.gd"
## Replay through the real chair and both writing surfaces, with a fresh profile.
var observe:=false
var page_corner:=Vector2(578,143)
var tape_count:=0
var tear_count:=0

func press_tool(id:String)->void:
    var b=node(id)
    if not verify(is_instance_valid(b) and b.is_visible_in_tree(),"visible "+id):return
    await click_at(b.get_global_rect().get_center()*1600/1440)

func pointer(p:Vector2,mode:int)->void:
    var event:InputEventMouse
    if mode==0:event=InputEventMouseMotion.new()
    else:
        event=InputEventMouseButton.new()
        event.button_index=MOUSE_BUTTON_LEFT
        event.pressed=mode==1
    event.button_mask=0 if mode<0 else 1
    event.position=root.get_final_transform()*(p*1600/1440)
    event.global_position=event.position
    Input.parse_input_event(event)
    await process_frame

func gesture(path:Array,hold:="",wait_end:=.16)->void:
    for i in path.size():
        await pointer(path[i],1 if i==0 else 0)
    if hold!="":
        await process_frame
        await shot(hold)
    await pointer(path[-1],-1)
    await settle(wait_end)

func strip(d,coords:Array,id:String)->void:
    var path:Array=[]
    for p in coords:path.append(p+page_corner)
    var count:int=d.leaf().layers.size()
    for i in path.size():await pointer(path[i],1 if i==0 else 0)
    await process_frame
    if id!="":await shot(id+"-drag")
    var while_held:PackedVector2Array=d.front.stroke.duplicate()
    await pointer(path[-1],-1)
    await settle(.19)
    tape_count+=1
    if id!="":await shot(id+"-down")
    if not verify(d.leaf().layers.size()==count+1,"single release "+id):return
    var last:Dictionary=d.leaf().layers[-1]
    print("STRIP ",id," samples ",last.ink.size()," area ",last.dims)
    if not observe:
        verify(last.get("tape",false),"real ribbon "+id)
        var fitted:PackedVector2Array=d.front.centerline(last)
        var placed:PackedVector2Array=d.front.pose(last)*fitted
        var equal:=placed.size()==while_held.size()
        for i in mini(placed.size(),while_held.size()):
            equal=equal and placed[i].distance_to(while_held[i])<.03
        verify(equal,"no rerouting on release "+id)
        verify(d.front.pick(placed[0])==count,"start can be lifted "+id)

func personal(d)->void:
    await click_at(Vector2(268,355)*1600/1440)
    await settle(.4)
    await click_at(Vector2(506,246)*1600/1440)
    await gesture([Vector2(136,346),Vector2(322,346),Vector2(610,382),Vector2(774,409)])
    if not verify(d.front.selected==0,"printed picture on page"):return
    await press_tool("Deselect")
    d.editor.insert_text_at_caret("Dear Anne,\nWe kept your place by the window." if "--english" in OS.get_cmdline_user_args() else "安妮，\n窗边的位子还给你留着。")
    await settle(.15)
    await press_tool("tape")
    await strip(d,[Vector2(80,228),Vector2(98,215),Vector2(126,188),Vector2(153,167),Vector2(177,145)],"01-corner")
    await strip(d,[Vector2(247,174),Vector2(302,174),Vector2(302,219),Vector2(298,235)],"02-turn")
    var slow:Array=[]
    for i in 48:slow.append(Vector2(65+i*2,375-i*.46+sin(i*2.2)*1.5))
    await strip(d,slow,"03-slow")
    await strip(d,[Vector2(230,345),Vector2(273,357),Vector2(330,374),Vector2(363,384),Vector2(319,371)],"04-return")
    await strip(d,[Vector2(45,470),Vector2(104,432),Vector2(171,433),Vector2(191,465),Vector2(158,503),Vector2(88,506),Vector2(45,470)],"05-loop")
    await strip(d,[Vector2(220,505),Vector2(247,451),Vector2(282,442),Vector2(298,487),Vector2(338,493),Vector2(367,445)],"06-wave")
    if observe:return
    var total:int=d.leaf().layers.size()
    var front=d.front
    verify(front.centerline(d.leaf().layers[3]).size()==2,"slow straight pull has no beads")
    var ret:Dictionary=d.leaf().layers[4]
    verify((front.pose(ret)*front.centerline(ret)[-1]).distance_to(Vector2(319,371))<1.6,"take up to last contact")
    verify(front.centerline(ret).size()<=3,"no triangular spike after pulling back")
    var loop:=PackedVector2Array(front.centerline(d.leaf().layers[5]))
    verify(loop[0].distance_to(loop[-1])<.1,"a loop has no loose corner")
    var turn:=PackedVector2Array(front.centerline(d.leaf().layers[2]))
    var worst:=0.0
    for i in range(1,turn.size()-1):
        worst=maxf(worst,absf((turn[i]-turn[i-1]).angle_to(turn[i+1]-turn[i])))
    verify(worst<.56 and turn.size()>6,"hard turn spread over a smooth bend")
    await gesture([page_corner+Vector2(35,317),page_corner+Vector2(36,317)])
    verify(d.leaf().layers.size()==total,"a tap leaves no dot")
    await gesture([page_corner+Vector2(38,330),page_corner+Vector2(90,330),page_corner+Vector2(38,330)])
    verify(d.leaf().layers.size()==total,"full backtrack cancels")
    await pointer(page_corner+Vector2(41,96),1)
    await pointer(page_corner+Vector2(91,125),0)
    await key(KEY_ESCAPE)
    await pointer(page_corner+Vector2(94,128),-1)
    verify(not front.active and total==d.leaf().layers.size(),"escape during drag leaves no tape")
    await press_tool("move")
    await click_at((page_corner+Vector2(111,364))*1600/1440)
    if not verify(front.selected==3,"choose the strip to tear"):return
    await press_tool("larger")
    await press_tool("right")
    var before:Dictionary=d.leaf().layers[3]
    var line:=PackedVector2Array(front.centerline(before))
    var from:Vector2=front.pose(before)*line[0]
    var to:Vector2=front.pose(before)*line[-1]
    var mid:Vector2=page_corner+from.lerp(to,.5)
    await press_tool("cut")
    verify(front.tool=="tear","cut on tape prepares a tear")
    await gesture([mid+Vector2.UP*26,mid+Vector2.DOWN*32])
    if not verify(d.leaf().layers.size()==total+1,"split a mounted strip"):return
    var left:Dictionary=d.leaf().layers[3]
    var right:Dictionary=d.leaf().layers[4]
    var path_l:=PackedVector2Array(front.centerline(left))
    var path_r:=PackedVector2Array(front.centerline(right))
    verify((front.pose(left)*path_l[0]).distance_to(from)<.03 and (front.pose(right)*path_r[-1]).distance_to(to)<.03,"outer ends stay fixed after a tear")
    verify((front.pose(left)*path_l[-1]).distance_to(front.pose(right)*path_r[0])<.03,"two ends share one cut")
    await shot("10-split")
    var pick_up:=page_corner+from.lerp(to,.75)
    var right_start:Vector2=front.vec(right.at)
    await gesture([pick_up,pick_up+Vector2(15,11),pick_up+Vector2(32,22)])
    verify(front.vec(right.at).distance_to(right_start+Vector2(32,22))<2,"lift only one half")
    await shot("11-move")
    await press_tool("Undo")
    await press_tool("Undo")
    verify(d.leaf().layers.size()==total,"undo restores the whole strip")
    await press_tool("Redo")
    verify(d.leaf().layers.size()==total+1,"redo restores both pieces")
    await press_tool("Undo")
    await press_tool("Undo")
    await press_tool("Undo")
    await press_tool("SaveDraft")
    verify(not d.changed_since_save,"saved")
    await press_tool("CampaignFinish")
    await settle(.25)
    verify(d.review,"tape in the finished letter")
    await shot("12-review")
    await press_tool("Edit")
    await press_tool("ink")
    await gesture([page_corner+Vector2(51,110),page_corner+Vector2(104,102)])
    verify(not front.is_tape(front.layers()[-1]) and front.layers()[-1].width==3,"pen colour and size preserved")
    await press_tool("Undo")
    var old:={"ink":[[-35,0],[-20,-1],[0,0],[24,1],[35,0]],"dims":[82,12],"at":[91,231],"zoom":1,"angle":0,"width":20,"color":"e8c26788"}
    var raw:=JSON.stringify(old)
    verify(front.is_tape(old) and front.centerline(old).size()==2 and JSON.stringify(old)==raw,"read old tape without rewriting samples")
    var json:=JSON.stringify(d.leaf().layers)
    await press_tool("SaveDraft")
    await click_at(host.modal.exit_button.get_global_rect().get_center())
    await settle(.32)
    await click("WindowWritingChair")
    await settle(.38)
    var restored=host.modal.desk
    verify(restored.leaf().layers.size()==total and restored.leaf().layers[-1].tape,"draft restored")
    var saved_layers:Array=JSON.parse_string(json)
    for i in range(1,total):
        var saved:Dictionary=saved_layers[i]
        var returned:Dictionary=restored.leaf().layers[i]
        var a:=PackedVector2Array(restored.front.centerline(saved))
        var b:=PackedVector2Array(restored.front.centerline(returned))
        verify(a==b and restored.front.pose(saved).is_equal_approx(restored.front.pose(returned)),"same placement after reopening "+str(i))
    await shot("13-restored")

func commission(d)->void:
    await press_tool("ResidentLetters")
    await press_tool("TakeLetter")
    await settle(.4)
    if not verify(d.is_story_job() and is_instance_valid(d.tape_work),"commission desk"):return
    var t=d.tape_work
    var start:Vector2=t.Tools.AREAS.tape.get_center()
    var center:Vector2=d.composer.get_global_transform()*d.composer.PAGE.get_center()
    for i in 3:
        var a:=center+Vector2(-91,-141+108*i)
        var b:=a+Vector2(172,28 if i==1 else -26)
        var outline:=[start,a,a+Vector2(40,-19),b]
        if i==1:outline=[start,a,a+Vector2(87,0),a+Vector2(87,51),b+Vector2(0,23)]
        if i==2:outline=[start,b,a+Vector2(63,-4),a]
        await gesture(outline)
        if not verify(t.anchored and t.path.size()>1,"strip on spool "+str(i)):return
        var track:PackedVector2Array=t.path.duplicate()
        var n:Vector2=t.roll_tip().direction_to(track[0]).orthogonal()
        var pinch:Vector2=t.roll_tip().lerp(track[0],[.27,.5,.72][i]) if observe else t.loose_path()[[8,16,23][i]]
        await pointer(pinch,1)
        if not verify(t.holding=="tear","grab at "+str(i)):return
        await pointer(pinch+n*22,0)
        await process_frame
        await shot("07-grip-"+str(i))
        if not observe:
            var pulled:PackedVector2Array=t.loose_path()
            verify(pulled[0].is_equal_approx(t.roll_tip()) and pulled[-1].distance_to(track[0])<.01,"fixed ends under strain")
            verify(pulled[[8,16,23][i]].distance_to(pinch+n*22)<2,"follow the pinch without teleporting")
        await pointer(pinch+n*43,0)
        await process_frame
        await shot("08-rip-"+str(i))
        await pointer(pinch+n*44,-1)
        await settle(.22)
        await shot("09-rest-"+str(i))
        if not verify(not t.anchored and d.composer.fragments.size()==i+1,"separate strip "+str(i)):return
        tear_count+=1
        var strip_item=d.composer.fragments[-1]
        var stable:bool=strip_item.tape_line.size()==track.size()
        for k in mini(track.size(),strip_item.tape_line.size()):
            stable=stable and (strip_item.get_global_transform()*strip_item.tape_line[k]).distance_to(track[k])<.04
        verify(stable,"strip did not jump "+str(i))
    if observe:return
    var blade:Vector2=t.Tools.AREAS.knife.get_center()
    var p:=center+Vector2(-70,146)
    var q:=center+Vector2(96,146)
    await gesture([start,p,q+Vector2(24,0),q])
    verify(t.anchored and t.path.size()==2 and t.path[0].distance_to(q)<1,"return on the roll")
    var arc:PackedVector2Array=t.loose_path()
    var cut:=arc[15]
    await gesture([blade,cut-Vector2(0,42),cut+Vector2(0,42)])
    verify(not t.anchored and d.composer.fragments.size()==4 and t.holding=="","knife on loose tape")
    var middle:=p.lerp(q,.5)
    await gesture([blade,middle+Vector2(0,33),middle-Vector2(0,24)])
    verify(d.composer.fragments.size()==5,"knife across mounted tape")
    await gesture([start,p-Vector2(0,30),q-Vector2(0,30)])
    if not verify(t.anchored,"last lift anchored"):return
    arc=t.loose_path()
    var normal:Vector2=t.roll_tip().direction_to(t.path[0]).orthogonal()
    await pointer(arc[16],1)
    await pointer(arc[16]+normal*42,-1)
    await settle(.25)
    verify(not t.anchored and t.remnant.is_empty() and t.holding=="","fast tear without a final motion")
    await shot("14-knife")

func check_bookshop()->void:
    # The same workshop as the bookshop, with an isolated in-memory outbox.
    var session=load("res://modules/letter_office/workshop_host.gd").new()
    var stored:Dictionary={}
    session.book_data={"body":"Anne"}
    session.save_parcel=func(parcel:Dictionary):
        stored["letter"]=parcel.duplicate(true)
        return true
    root.add_child(session)
    session.open("bookshop","en" if "--english" in OS.get_cmdline_user_args() else "zh",1)
    await settle(.5)
    var d=session.desk
    await press_tool("tape")
    await strip(d,[Vector2(35,98),Vector2(85,125),Vector2(127,120)],"15-shop")
    await press_tool("SaveDraft")
    verify(stored.has("letter") and stored.letter.workbench.pages[0].layers.size()==1,"bookshop draft")
    session.queue_free()
    await settle(.25)

func run()->void:
    if not OS.get_user_data_dir().contains("letter-office-qa"):quit(2);return
    observe="--observe" in OS.get_cmdline_user_args()
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(960,540) if en else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if en else "zh"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/unified.json"
    j.new_journey()
    j.state.intro_seen=true
    for day in ([1,5] if observe else [1,2,3,4,5]):
        j.state.day=day
        j.state.briefings={str(day):true}
        j.state.selected=""
        host._post_office_room(1)
        await wait_ready()
        await settle(.35)
        if day==1:await shot("00-room")
        await click("WindowWritingChair")
        await settle(.4)
        if not verify(is_instance_valid(host.modal),"chair day "+str(day)):break
        var d=host.modal.desk
        if not verify(host.modal.context=="personal_compose" and is_instance_valid(d.front),"personal "+str(day)):break
        if day==1:await personal(d)
        if not errors.is_empty():break
        d=host.modal.desk
        if day==5:await commission(d)
        if day>1 and day<5:
            await press_tool("tape")
            await strip(d,[Vector2(72,74+day*4),Vector2(127,82),Vector2(164,108)],"")
            await press_tool("Undo")
        if day==4 and not observe:
            await click_at(host.modal.exit_button.get_global_rect().get_center())
            await settle(.45)
            await check_bookshop()
        elif day!=5:
            await click_at(host.modal.exit_button.get_global_rect().get_center())
            await settle(.4)
            if not verify(not is_instance_valid(host.modal),"exit day "+str(day)):break
        if not errors.is_empty():break
    print("TAPE_QA placements=",tape_count," tears=",tear_count," checks=",checks," failures=",errors.size())
    quit(0 if errors.is_empty() else 1)
