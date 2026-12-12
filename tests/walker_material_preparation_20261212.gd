extends SceneTree
## GPU regression for preparation before the first visible movement.
const Walker=preload("res://scripts/rebuild/final_walker.gd")
var output:=""
var checks:=0
var failures:Array[String]=[]
var requests_done:=0
var intervals:Array[float]=[]
func _initialize()->void:
    for argument:String in OS.get_cmdline_user_args():
        if argument.begins_with("--qa-out="):output=argument.trim_prefix("--qa-out=")
    run.call_deferred()
func check(ok:bool,label:String)->void:
    checks+=1
    if not ok:
        failures.append(label)
        push_error(label)
func prepare_request()->void:
    await Walker.prepare_street(self)
    check(Walker._materials_ready and not Walker._materials_warming,"preparation completes after both materials have rendered")
    requests_done+=1
func run()->void:
    if DisplayServer.get_name()=="headless":
        push_error("This preparation check requires a GPU renderer")
        quit(1)
        return
    root.unfocusable=true
    root.size=Vector2i(1280,720)
    Engine.max_fps=60
    DirAccess.make_dir_recursive_absolute(output)
    for request in 3:prepare_request.call_deferred()
    var deadline:=Time.get_ticks_msec()+90000
    while requests_done<3 and Time.get_ticks_msec()<deadline:
        await process_frame
    check(requests_done==3,"concurrent arrivals share a complete preparation")
    await process_frame
    check(root.find_child("CourierMaterialPreparation",true,false)==null,"the preparation viewport releases itself")
    var figure:Control=Walker.new()
    figure.actor_height=295.0
    root.add_child(figure)
    figure.manual_enabled=false
    for attempt in 12:
        figure.configure(null,Rect2(60,600,1160,0),Vector2(300,600))
        await process_frame
        await RenderingServer.frame_post_draw
        var started:=Time.get_ticks_usec()
        figure.walk_to(Vector2(900,600))
        await process_frame
        await RenderingServer.frame_post_draw
        var elapsed:float=(Time.get_ticks_usec()-started)/1000.0
        intervals.append(elapsed)
        check(figure.foot.x>300 and figure._turn_position==0.0,"a fresh command draws the moving source pose on its first frame")
        check(elapsed<100.0,"the first moving frame remains below 100ms after preparation")
        figure.cancel()
    var actor_id:=figure.get_instance_id()
    await Walker.prepare_street(self)
    await process_frame
    check(is_instance_valid(figure) and figure.get_instance_id()==actor_id,"a revisit preserves the live actor")
    check(root.find_child("CourierMaterialPreparation",true,false)==null,"a revisit creates no extra preparation surface")
    figure.queue_free()
    await process_frame
    FileAccess.open(output+"/receipt.json",FileAccess.WRITE).store_string(JSON.stringify({
        "checks":checks,"failures":failures,"first_moving_frame_ms":intervals,
        "method":"GPU-rendered preparation and first-movement frames with isolated saves; no native input claim"
    },"  "))
    print("WALK_MATERIAL_PREPARATION ",checks," checks / ",failures.size()," failures")
    quit(0 if failures.is_empty() else 1)
