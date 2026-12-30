extends SceneTree
const Walker=preload("res://scripts/rebuild/final_walker.gd")
var checks:=0
var failures:Array[String]=[]
var walker:Control
var results:Array=[]
var out:=""
func _initialize()->void:
    for a:String in OS.get_cmdline_user_args():
        if a.begins_with("--qa-out="):out=a.trim_prefix("--qa-out=")
    run.call_deferred()
func key(code:Key,down:bool)->void:
    var e:=InputEventKey.new()
    e.keycode=code;e.physical_keycode=code;e.pressed=down
    Input.parse_input_event(e);Input.flush_buffered_events()
func reset()->void:
    key(KEY_A,false);key(KEY_D,false)
    walker.manual_enabled=false
    walker.configure(null,Rect2(0,0,6000,1000),Vector2(2000,872))
    walker._notification(Control.NOTIFICATION_WM_WINDOW_FOCUS_IN)
    walker.manual_enabled=true
    walker.set_process(false)
func run()->void:
    root.unfocusable=true
    root.size=Vector2i(1280,720)
    walker=Walker.new()
    root.add_child(walker);walker.actor_height=295
    root.unfocusable=false
    for frame_rate:float in [30,60,144]:
        var frame_delta:=1.0/frame_rate
        for kind in ["key","click"]:
            reset()
            if kind=="key":key(KEY_D,true)
            else:walker.walk_to(walker.foot+Vector2(800,0));walker.set_process(false)
            var origin:Vector2=walker.foot
            var first:=-1.0;var first_pixel:=-1.0
            for i in ceili(frame_rate):
                walker._process(frame_delta)
                if first<0 and walker.foot.x>origin.x+.0001:first=(i+1)*frame_delta
                if first_pixel<0 and walker.foot.x>=origin.x+1:first_pixel=(i+1)*frame_delta
            var previous:float=walker.foot.x
            if kind=="key":key(KEY_D,false);key(KEY_A,true)
            else:walker.walk_to(walker.foot-Vector2(800,0));walker.set_process(false)
            var reverse:=-1.0
            for i in ceili(frame_rate*.75):
                walker._process(frame_delta)
                if reverse<0 and walker.foot.x<previous-.0001:reverse=(i+1)*frame_delta
                previous=walker.foot.x
            check(first>0 and first<=frame_delta+.00001,"starts on the input frame at "+str(frame_rate)+"fps via "+kind)
            check(first_pixel>0 and first_pixel<=.10,"moves a pixel within 100ms at "+str(frame_rate)+"fps via "+kind)
            check(reverse>0 and reverse<=.12,"opposite travel within 120ms at "+str(frame_rate)+"fps via "+kind)
            results.append({"fps":frame_rate,"input":kind,"first_motion_ms":first*1000,"first_pixel_ms":first_pixel*1000,"reversal_ms":reverse*1000})
        for distance:float in [1,3,8,24,100]:
            reset()
            walker._turn_position=0;walker._pose_mix=1
            walker.walk_to(walker.foot+Vector2(distance,0));walker.set_process(false)
            var elapsed:=0.0
            while walker.walking and elapsed<4:
                walker._process(frame_delta);elapsed+=frame_delta
            check(not walker.walking and elapsed<=({1.0:.04,3.0:.16,8.0:.25,24.0:.40,100.0:.80}[distance]),"approach completes within budget "+str(distance)+" at "+str(frame_rate))
            results.append({"fps":frame_rate,"approach_px":distance,"arrival_ms":elapsed*1000})
    for distance:float in [0.0,.5,1.0]:
        reset()
        var calls:Array=[]
        walker.walk_to(walker.foot+Vector2(distance,0),func():calls.append(true))
        walker.set_process(false)
        walker._process(1.0/60.0)
        check(calls.size()==1 and not walker.walking,"nearby interaction answers in one frame "+str(distance))
        walker._process(.3)
        check(calls.size()==1,"nearby callback never repeats "+str(distance))
    for empty_delta:float in [0.0,0.000001]:
        for code:Key in [KEY_D,KEY_RIGHT,KEY_A,KEY_LEFT,KEY_W,KEY_UP,KEY_S,KEY_DOWN]:
            reset()
            var queued_origin:Vector2=walker.foot
            key(code,true);key(code,false)
            walker._process(empty_delta)
            check(walker.foot.distance_to(queued_origin)<.0001,"a zero-step update does not invent travel "+str(code))
            walker._process(1.0/60.0)
            check(walker.foot.distance_to(queued_origin)>.01,"queued input survives a zero-step update "+str(code))
        for boundary:String in ["cancel","disabled","focus","new-click"]:
            reset()
            var queued_origin:Vector2=walker.foot
            key(KEY_D,true);key(KEY_D,false)
            walker._process(empty_delta)
            match boundary:
                "cancel":walker.cancel()
                "disabled":walker.manual_enabled=false;walker.manual_enabled=true
                "focus":
                    walker._notification(Control.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
                    walker._notification(Control.NOTIFICATION_WM_WINDOW_FOCUS_IN)
                "new-click":walker.walk_to(queued_origin-Vector2(300,0));walker.set_process(false)
            walker._process(1.0/60.0)
            check(walker.foot.x<queued_origin.x if boundary=="new-click" else walker.foot.distance_to(queued_origin)<.0001,"zero-step input obeys the next ownership boundary: "+boundary)
        reset()
        var opposed_origin:Vector2=walker.foot
        key(KEY_A,true);key(KEY_D,true);key(KEY_A,false);key(KEY_D,false)
        walker._process(empty_delta);walker._process(1.0/60.0)
        key(KEY_D,true);key(KEY_D,false);walker._process(1.0/60.0)
        check(walker.foot.x>opposed_origin.x+.01,"opposing queued inputs leave no stale block")
    for code:Key in [KEY_D,KEY_RIGHT,KEY_A,KEY_LEFT,KEY_W,KEY_UP,KEY_S,KEY_DOWN]:
        reset()
        var tap_origin:Vector2=walker.foot
        key(code,true)
        key(code,false)
        walker._process(1.0/60.0)
        var direction:Vector2={KEY_D:Vector2.RIGHT,KEY_RIGHT:Vector2.RIGHT,KEY_A:Vector2.LEFT,KEY_LEFT:Vector2.LEFT,KEY_W:Vector2.UP,KEY_UP:Vector2.UP,KEY_S:Vector2.DOWN,KEY_DOWN:Vector2.DOWN}[code]
        check((walker.foot-tap_origin).dot(direction)>0,"a press and release between frames still moves "+OS.get_keycode_string(code))
        for frame in 30:walker._process(1.0/60.0)
        var resting:Vector2=walker.foot
        walker._process(.2)
        check(walker.foot.is_equal_approx(resting) and not walker._manual_active,"a short tap stops without latching "+OS.get_keycode_string(code))
        var normal:Vector2=resting-tap_origin
        for stall:float in [0.10,0.65431]:
            reset()
            var origin:Vector2=walker.foot
            key(code,true);key(code,false)
            walker._process(stall)
            for frame in 30:walker._process(1.0/60.0)
            var recovered:Vector2=walker.foot-origin
            if code==KEY_D:print("TAP_RECOVERY ",stall," normal ",normal," recovered ",recovered)
            check(normal.distance_to(recovered)<.01 and not walker._manual_active,"released tap after "+str(stall)+" s "+OS.get_keycode_string(code))
    reset()
    key(KEY_D,true)
    key(KEY_D,false)
    walker.walk_to(walker.foot-Vector2(300,0))
    walker.set_process(false)
    var selected_origin:Vector2=walker.foot
    walker._process(1.0/60.0)
    check(walker.walking and not walker._manual_active and walker.foot.x<selected_origin.x,"a newer mouse destination owns an earlier buffered tap")
    reset()
    key(KEY_D,true)
    key(KEY_D,false)
    walker.cancel()
    walker._process(.1)
    check(walker.velocity.is_zero_approx(),"cancel discards a direction buffered on the same frame")
    reset()
    for modifier:Key in [KEY_CTRL,KEY_ALT,KEY_META]:
        for code:Key in [KEY_A,KEY_D,KEY_S,KEY_W,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
            reset()
            var origin:Vector2=walker.foot
            var combo:=InputEventKey.new()
            combo.keycode=code
            combo.physical_keycode=code
            combo.ctrl_pressed=modifier==KEY_CTRL
            combo.alt_pressed=modifier==KEY_ALT
            combo.meta_pressed=modifier==KEY_META
            combo.pressed=true
            key(modifier,true)
            Input.parse_input_event(combo)
            Input.flush_buffered_events()
            walker._process(.05)
            var stayed:bool=walker.foot==origin
            key(modifier,false)
            walker._process(.05)
            key(code,false)
            var label:=OS.get_keycode_string(modifier)+"+"+OS.get_keycode_string(code)
            check(stayed and walker.foot==origin,"shortcut stays still through modifier release "+label)
            key(code,true)
            key(code,false)
            walker._process(.05)
            check(walker.foot!=origin,"fresh movement after "+label)
    reset()
    walker.set_tool_movement(KEY_D,true)
    walker.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    var before_loss:Vector2=walker.foot
    walker._process(.05)
    walker.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
    walker._process(.05)
    check(walker.foot==before_loss,"a forwarded direction cannot survive switching applications")
    walker.set_tool_movement(KEY_D,false)
    reset()
    key(KEY_SHIFT,true)
    key(KEY_D,true)
    walker._process(.05)
    check(walker.velocity.x>0 and walker._shift_blend>0,"shift still accelerates a normal step")
    key(KEY_D,false)
    key(KEY_SHIFT,false)
    reset()
    var stale:Array=[]
    walker.walk_to(walker.foot+Vector2(600,0),func():stale.append("old"))
    walker.set_process(false)
    walker._process(.05)
    walker.walk_to(walker.foot,func():stale.append("new"))
    walker.set_process(false)
    walker._process(1.0/60.0)
    check(stale==["new"],"fresh adjacent interaction replaces the old route")
    reset()
    walker.walk_to(walker.foot+Vector2(600,0))
    walker.set_process(false)
    for frame in 4:walker._process(.1)
    check(absf(walker.velocity.x-200.0)<.01,"ordinary walking retains 200 world pixels per second")
    var before:float=walker._walk_time
    var origin:Vector2=walker.foot
    walker._process(.05)
    var expected:float=fposmod(before+walker.foot.distance_to(origin)/walker._walk_cycle_distance()*walker._cycle_seconds,walker._cycle_seconds)
    check(is_equal_approx(walker._walk_time,expected),"supplied gait advances by real foot travel")
    var supplied:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/authoring/courier_walk_20261110/walk.json"))
    check(supplied.frames.size()==12 and walker._walk_keys.size()==12,"all current supplied walking frames remain")
    for frame:Dictionary in supplied.frames:
        check(FileAccess.get_sha256(frame.path)==frame.sha256,"original frame bytes "+str(frame.source_frame))
    check(walker._turn_keys.size()==7,"all five supplied turn images remain between their endpoints")
    reset()
    var rng:=RandomNumberGenerator.new()
    rng.seed=20261212
    for i in 1000:
        match rng.randi_range(0,4):
            0:walker.walk_to(walker.foot+Vector2(rng.randf_range(-600,600),0))
            1:walker.cancel()
            2:key(KEY_A,true);key(KEY_D,false)
            3:key(KEY_A,false);key(KEY_D,true)
            4:key(KEY_A,false);key(KEY_D,false)
        walker.set_process(false)
        walker._process(rng.randf_range(.002,.10))
        check(walker.foot.is_finite() and walker.velocity.is_finite() and walker.foot.x>=walker.walk_bounds.position.x and walker.foot.x<=walker.walk_bounds.end.x,"seeded navigation remains finite and bounded "+str(i))
    reset()
    var repeated:Array=[]
    for i in 100:
        walker.walk_to(walker.foot+Vector2(300,0),func():repeated.append("stale"))
        walker.set_process(false)
        walker._process(.02)
        walker.walk_to(walker.foot,func():repeated.append("current"))
        walker.set_process(false)
        walker._process(1.0/60.0)
        check(repeated.size()==i+1 and repeated.back()=="current","rapid reroute preserves one owner "+str(i))
    key(KEY_A,false);key(KEY_D,false)
    var report:={"results":results,"renderer":RenderingServer.get_video_adapter_name(),"source_sha256":FileAccess.get_sha256("res://scripts/rebuild/final_walker.gd"),"checks":checks,"failures":failures,"method":"GPU renderer with routed engine keys and fixed numerical solver steps; wall-clock frames and native input are measured separately"}
    if not out.is_empty():
        DirAccess.make_dir_recursive_absolute(out)
        FileAccess.open(out+"/response.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("WALK_RESPONSE ",checks," checks / ",failures.size()," failures")
    walker.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)

func check(ok:bool,label:String)->void:
    checks+=1
    if not ok:failures.append(label);push_error(label)
