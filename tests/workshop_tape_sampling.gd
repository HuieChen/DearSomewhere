extends "res://tests/cut_paper_edge.gd"
## Reuse the five-day chair route and real pointer delivery through both viewports.
## Exercise the shared two-page desk, including the resident's letter on day two.
var retained:=PackedVector2Array()

func run()->void:
    if not OS.get_user_data_dir().contains("letter-office-qa") or FileAccess.file_exists("user://postal_writing_desk.json"):
        push_error("A fresh letter-office-qa profile is required")
        quit(2)
        return
    await super.run()

func mounted_path(d,index:int)->PackedVector2Array:
    var layer:Dictionary=d.leaf().layers[index]
    return d.front.pose(layer)*d.front.centerline(layer)

func same_path(a:PackedVector2Array,b:PackedVector2Array)->bool:
    if a.size()!=b.size():return false
    for i in a.size():
        if a[i].distance_to(b[i])>.04:return false
    return true

func check_saved_tape(d,stage:String)->void:
    var saved=JSON.parse_string(FileAccess.get_file_as_string(d.SAVE))
    if not verify(saved is Dictionary and saved.get("active_letter","own")==d.active_letter(),"saved letter "+stage):return
    var draft:Dictionary=saved.draft
    if d.is_story_job():
        var pieces:Array=draft.get("pieces",[])
        verify(pieces==JSON.parse_string(JSON.stringify(d.composer.serialize())),"same pieces, order and poses "+stage)
        verify(draft.get("loose_tape",[]).is_empty(),"no extra loose end "+stage)
        return
    var page:int=draft.get("current",0)
    var layers:Array=draft.pages[page].layers
    if not verify(page==d.page_index() and layers.size()==d.leaf().layers.size(),"saved layer count "+stage):return
    for i in layers.size():
        var stored:Dictionary=layers[i]
        if not d.front.is_tape(d.leaf().layers[i]):continue
        if not verify(d.front.is_tape(stored),"saved tape order "+stage):return
        verify(same_path(mounted_path(d,i),d.front.pose(stored)*d.front.centerline(stored)),"saved tape coordinates "+stage)

func lay_bend(d,step:int)->PackedVector2Array:
    var n:int=d.leaf().layers.size()
    var start:Vector2=d.PAGE.position+Vector2(114,237)
    var path:Array[Vector2]=[]
    for x in range(0,145,step):path.append(start+Vector2(x,0))
    for y in range(step,121,step):path.append(start+Vector2(144,y))
    await press("tape")
    await outline(path)
    if not verify(d.leaf().layers.size()==n+1 and d.front.is_tape(d.leaf().layers[n]),"release once, mount once"):return PackedVector2Array()
    var line:=mounted_path(d,n)
    if not verify(line.size()>6,"a slow elbow does not collapse to a diagonal"):return PackedVector2Array()
    verify(line[0].distance_to(Vector2(114,237))<1.5 and line[-1].distance_to(Vector2(258,357))<1.5,"both contacts stay under the pointer")
    verify(d.front.pick(Vector2(162,237))==n and d.front.pick(Vector2(258,314))==n,"both arms remain pickable")
    verify(d.front.pick(Vector2(186,297))!=n,"no invisible adhesive across empty space")
    return line

func cut_again(d)->void:
    if d.folio.closed:
        await tap(Vector2(268,355))
        await settle(.33)
    await tap(Vector2(506,246))
    var tile:=await print_center(d.folio,"aic_25825")
    if tile==Vector2.INF:return
    await drag(tile,d.PAGE.get_center())
    if not verify(d.front.item().get("id","")=="aic_25825","placed album print"):return
    var print_at:Vector2=d.front.vec(d.front.item().at)
    await press("layers")
    verify(node("group").disabled and node("down").disabled and node("up").disabled,"a single print has no layer neighbour")
    await press("ExitLayer")
    await press("Deselect")
    retained=await lay_bend(d,2)
    if retained.is_empty():return
    await shot("slow-bend")
    await press("move")
    var grip:Vector2=d.PAGE.position+Vector2(162,237)
    await tap(grip)
    if not verify(d.front.selected==1,"pick the tape over the print"):return
    await press("layers")
    await press("group")
    await press("ExitLayer")
    var delta:=Vector2(38,25)
    await drag(grip,grip+delta)
    verify(d.front.vec(d.leaf().layers[0].at).distance_to(print_at+delta)<1.5,"paired print follows the hand")
    verify(mounted_path(d,1)[0].distance_to(retained[0]+delta)<1.5,"paired tape moves by the same amount")
    await press("Undo")
    await press("Undo")
    verify(same_path(retained,mounted_path(d,1)) and d.front.vec(d.leaf().layers[0].at).distance_to(print_at)<.04,"undo move and pairing without drift")
    await tap(grip)
    await press("layers")
    var before:int=d.history.size()
    await press("up")
    verify(node("up").disabled and d.history.size()==before and d.future.size()==2,"top layer cannot discard redo")
    await press("ExitLayer")
    await press("Redo")
    verify(d.leaf().layers[1].get("group",0)!=0,"redo still pairs tape and print")
    await press("Undo")
    await tap(grip)
    await press("larger")
    await press("right")
    var whole:=mounted_path(d,1)
    var seam:=whole[0].lerp(whole[1],.58)
    var across:=whole[0].direction_to(whole[1]).orthogonal()*32
    await press("cut")
    var history_size:int=d.history.size()
    await roll_pointer(d.PAGE.position+seam-across,true,MOUSE_BUTTON_LEFT)
    await roll_pointer(d.PAGE.position+seam+across,true)
    if not verify(d.front.active and d.front.tool=="tear","cut held before losing focus"):return
    d.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    await roll_pointer(d.PAGE.position+seam+across,false,MOUSE_BUTTON_LEFT)
    verify(not d.front.active and d.history.size()==history_size and d.leaf().layers.size()==2 and same_path(whole,mounted_path(d,1)),"focus loss discards a pending cut")
    check_saved_tape(d,"focus loss")
    await drag(d.PAGE.position+seam-across,d.PAGE.position+seam+across)
    if not verify(d.leaf().layers.size()==3,"one cut makes two pieces"):return
    await press("SaveDraft")
    check_saved_tape(d,"split")
    var a:=mounted_path(d,1)
    var b:=mounted_path(d,2)
    verify(a[0].distance_to(whole[0])<.04 and b[-1].distance_to(whole[-1])<.04,"outer ends fixed")
    verify(a[-1].distance_to(seam)<1.5 and b[0].distance_to(a[-1])<.04,"both edges meet under scissors")
    verify(d.front.tool=="move" and d.front.mouse_default_cursor_shape==Control.CURSOR_ARROW,"tear returns to the move cursor")
    var handle:Vector2=d.PAGE.position+b[-1]
    await drag(handle,handle+delta)
    verify(same_path(a,mounted_path(d,1)) and mounted_path(d,2)[-1].distance_to(b[-1]+delta)<1.5,"move just the torn half")
    await shot("one-half-lifted")
    await press("Undo")
    await press("Undo")
    if not verify(d.leaf().layers.size()==2 and same_path(whole,mounted_path(d,1)),"undo restores transformed strip"):return
    await press("SaveDraft")
    check_saved_tape(d,"undo")
    await press("Redo")
    verify(d.leaf().layers.size()==3 and same_path(a,mounted_path(d,1)) and same_path(b,mounted_path(d,2)),"redo restores the cut at the same spot")
    await press("SaveDraft")
    check_saved_tape(d,"redo")
    for i in 3:await press("Undo")
    verify(same_path(retained,mounted_path(d,1)),"restore the original elbow")
    await press("SaveDraft")

func try_saved_cut(d,day:int)->void:
    if not verify(d.leaf().layers.size()==2 and same_path(retained,mounted_path(d,1)),"same path after re-entry on day "+str(day)):return
    var n:int=d.leaf().layers.size()
    var step:int=[0,0,1,4,8,12][day]
    var trial:=await lay_bend(d,step)
    if trial.is_empty():return
    verify(trial.size()==retained.size(),"smooth turn at spacing "+str(step))
    await press("Undo")
    var p:Vector2=d.PAGE.position+Vector2(62,74)
    await press("tape")
    await outline([p,p+Vector2(96,0),p+Vector2(96,72),p+Vector2(96,0),p])
    verify(d.leaf().layers.size()==n,"full rewind leaves no ghost")
    await press("Redo")
    verify(d.leaf().layers.size()==n+1 and same_path(trial,mounted_path(d,n)),"rewind preserves redo")
    await press("Undo")
    if day==4:
        var ring:Array[Vector2]=[]
        for i in 145:ring.append(p+Vector2.from_angle(TAU*i/144.0)*42)
        await press("tape")
        await outline(ring)
        if not verify(d.leaf().layers.size()==n+1,"slow loop is not mistaken for rewinding"):return
        var loop:=mounted_path(d,n)
        verify(loop.size()>8 and loop[0].distance_to(loop[-1])<.04,"loop stays closed")
        verify(d.front.pick(Vector2(62,74))!=n,"middle of the loop stays clear")
        await shot("slow-loop")
        await press("Undo")
    if day==2:await commission_roll(d)
    verify(not d.is_story_job() and d.leaf().layers.size()==2 and same_path(retained,mounted_path(d,1)),"private draft preserved")

func roll_pointer(at:Vector2,down:bool,button:MouseButton=MOUSE_BUTTON_NONE)->void:
    var event:InputEventMouse
    if button==MOUSE_BUTTON_NONE:event=InputEventMouseMotion.new()
    else:
        event=InputEventMouseButton.new()
        event.button_index=button
        event.pressed=down
    event.position=root.get_final_transform()*(at*1600.0/1440.0)
    event.global_position=event.position
    event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
    if button==MOUSE_BUTTON_RIGHT and down:event.button_mask|=MOUSE_BUTTON_MASK_RIGHT
    Input.parse_input_event(event)
    await process_frame

func enter_job(d)->bool:
    await press("ResidentLetters")
    await settle(.24)
    await press("TakeLetter")
    return verify(d.is_story_job() and is_instance_valid(d.tape_work),"commission uses its own tape roll")

func commission_roll(d)->void:
    if not await enter_job(d):return
    var roll=d.tape_work
    var start:Vector2=roll.Tools.AREAS.tape.get_center()
    var contact:Vector2=d.PAGE.position+Vector2(118,182)
    var count:int=d.composer.fragments.size()
    await roll_pointer(start,true,MOUSE_BUTTON_LEFT)
    await roll_pointer(contact,true)
    await roll_pointer(contact+Vector2(75,0),true)
    if not verify(roll.holding=="tape" and roll.path.size()>1,"drawing from the actual roll"):return
    await roll_pointer(contact+Vector2(92,0),true,MOUSE_BUTTON_RIGHT)
    await roll_pointer(contact,false,MOUSE_BUTTON_RIGHT)
    await roll_pointer(contact,false,MOUSE_BUTTON_LEFT)
    verify(roll.holding=="" and not roll.anchored and roll.path.is_empty(),"right click cancels before release")

    await press("SaveDraft")
    var path:Array[Vector2]=[start]
    for x in range(0,129,2):path.append(contact+Vector2(x,0))
    for y in range(2,93,2):path.append(contact+Vector2(128,y))
    await outline(path)
    if not verify(roll.anchored and roll.path.size()>6,"slow turn sticks but remains on the roll"):return
    var stuck:PackedVector2Array=roll.path.duplicate()
    var hint:String=d.status.text
    await settle(3.3)
    verify(not hint.is_empty() and d.status.is_visible_in_tree() and d.status.text==hint,"old save timer cannot hide the tear hint")
    var grip:Vector2=roll.loose_path()[16]
    var side:Vector2=roll.roll_tip().direction_to(stuck[0]).orthogonal()
    await roll_pointer(grip,true,MOUSE_BUTTON_LEFT)
    if not verify(roll.holding=="tear","pinch the middle of the loose span"):return
    await roll_pointer(grip+side*44,false)
    await roll_pointer(grip+side*44,false,MOUSE_BUTTON_LEFT)
    verify(roll.holding=="" and roll.anchored and same_path(stuck,roll.path) and d.composer.fragments.size()==count,"lost button cannot tear tape")
    var blade:Vector2=roll.Tools.AREAS.knife.get_center()
    await roll_pointer(blade,true,MOUSE_BUTTON_LEFT)
    if not verify(roll.holding=="knife" and roll.drawing,"knife picked up for the loose end"):return
    await roll_pointer(grip,false)
    await roll_pointer(grip,false,MOUSE_BUTTON_LEFT)
    verify(roll.holding=="" and roll.anchored and same_path(stuck,roll.path) and d.status.text==hint,"a hover cannot cut the span or leave a knife prompt")
    await press("PersonalLetter")
    if not verify(not d.is_story_job() and same_path(retained,mounted_path(d,1)),"private letter has its original strip"):return
    if not await enter_job(d):return
    roll=d.tape_work
    if not verify(roll.anchored and same_path(stuck,roll.path),"re-opened roll keeps its contact points"):return
    grip=roll.loose_path()[16]
    await roll_pointer(grip,true,MOUSE_BUTTON_LEFT)
    await roll_pointer(grip+side*21,true)
    verify(roll.loose_path()[16].distance_to(grip+side*21)<2,"loose span follows the pinch")
    await shot("resident-pinch")
    await roll_pointer(grip+side*43,false,MOUSE_BUTTON_LEFT)
    await settle(.24)
    if not verify(not roll.anchored and d.composer.fragments.size()==count+1,"one hand tear mounts one strip"):return
    var piece=d.composer.fragments[-1]
    verify(same_path(stuck,piece.get_global_transform()*piece.tape_line),"tear leaves every contact in place")
    await press("SaveDraft")
    check_saved_tape(d,"hand tear")
    await knife_edges(d,blade,contact)
    if not errors.is_empty():return
    var saved:=JSON.stringify(d.composer.serialize())
    await press("PersonalLetter")
    if not await enter_job(d):return
    verify(JSON.stringify(d.composer.serialize())==saved,"both cuts survive switching letters")
    check_saved_tape(d,"reopened commission")
    await press("PersonalLetter")

func start_knife(blade:Vector2,point:Vector2)->void:
    await roll_pointer(blade,true,MOUSE_BUTTON_LEFT)
    await roll_pointer(blade,false,MOUSE_BUTTON_LEFT)
    await roll_pointer(point,true,MOUSE_BUTTON_LEFT)

func knife_edges(d,blade:Vector2,contact:Vector2)->void:
    var roll=d.tape_work
    # Overlap two strips, then bring the older one in front by picking its
    # exposed end. Their creation order now differs from the saved draw order.
    var original=d.composer.fragments[-1]
    var start:Vector2=roll.Tools.AREAS.tape.get_center()
    await outline([start,contact+Vector2(10,0),contact+Vector2(60,0)])
    if not verify(roll.anchored,"overlap from the roll"):return
    var grip:Vector2=roll.loose_path()[16]
    var side:Vector2=roll.roll_tip().direction_to(roll.path[0]).orthogonal()
    await roll_pointer(grip,true,MOUSE_BUTTON_LEFT)
    await roll_pointer(grip+side*43,false,MOUSE_BUTTON_LEFT)
    await settle(.2)
    var under=d.composer.fragments[-1]
    if not verify(under!=original and not roll.anchored,"place second strip"):return
    await tap(contact+Vector2(78,0))
    if not verify(original.get_index()>under.get_index(),"lift the earlier strip to the front"):return
    var count:int=d.composer.fragments.size()
    var first:=contact+Vector2(31,0)
    await start_knife(blade,first+Vector2.UP*14)
    await roll_pointer(first+Vector2.UP*3,true)
    if not verify(roll.drawing and not roll.sliced,"blade has not reached the tape"):return
    roll.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    await roll_pointer(first+Vector2.DOWN*14,false,MOUSE_BUTTON_LEFT)
    verify(roll.holding=="" and d.composer.fragments.size()==count,"release after blur cannot finish a cut")
    await start_knife(blade,first+Vector2.UP*14)
    for y in range(-13,15):await roll_pointer(first+Vector2(0,y),true)
    if not verify(roll.sliced and d.composer.fragments.size()==count+1,"crossing commits before mouse-up"):return
    roll.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    await roll_pointer(first+Vector2.DOWN*14,false,MOUSE_BUTTON_LEFT)
    if not verify(d.composer.fragments.size()==count+1 and roll.holding=="","blur after crossing keeps exactly one cut"):return
    if not verify(is_instance_valid(under) and under in d.composer.fragments and not is_instance_valid(original),"cut only the visible strip"):return
    var second:=contact+Vector2(69,0)
    await start_knife(blade,second+Vector2.UP*17)
    await roll_pointer(second+Vector2.UP*4,true)
    await roll_pointer(second+Vector2.DOWN*12,false,MOUSE_BUTTON_LEFT)
    if not verify(d.composer.fragments.size()==count+2 and roll.holding=="","the release segment cuts exactly once"):return
    for seam:Vector2 in [first,second]:
        var ends:=0
        for part in d.composer.fragments:
            if part.data.get("kind","")!="tape":continue
            var path:PackedVector2Array=part.get_global_transform()*part.tape_line
            for endpoint:Vector2 in [path[0],path[-1]]:
                if endpoint.distance_to(seam)<1.5:ends+=1
        verify(ends==2,"two ends meet at "+str(seam))
    await press("SaveDraft")
    check_saved_tape(d,"knife")
