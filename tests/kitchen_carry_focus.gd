extends SceneTree
## Engine-routed focus regression only. This is not a native cooking run.
const Adapter = preload("res://scripts/campaign/food_truck_cooking.gd")
class TestCore extends RefCounted:
    var save_path := "user://qa/carry-focus/save.json"
    var state := {"minute":780}
class TestPreferences extends RefCounted:
    var values := {"language":"zh"}
class TestHost extends Control:
    var core := TestCore.new()
    var preferences := TestPreferences.new()
    var stage := Control.new()
    func _init()->void:add_child(stage)
    func _tr(zh:String,en:String)->String:return en if preferences.values.language=="en" else zh
var host:Control
var view:Control
var out := ""
var checks:Array=[]
var facts:Array=[]
func _initialize()->void:
    out=OS.get_environment("RESPONSE_QA_OUT")
    if out.is_empty():quit(2);return
    create_timer(35).timeout.connect(func():quit(3))
    run.call_deferred()
func check(ok:bool,label:String)->void:
    checks.append({"ok":ok,"label":label})
    if not ok:printerr(label)
func snapshot(w:Node,label:String)->void:
    facts.append({"label":label,"time_us":Time.get_ticks_usec(),"pointer":str(w.hand_pointer()),"target":str(w.held_grip.target),"viewport_mouse":str(w.get_global_mouse_position()),"held":is_instance_valid(w._held),"body":str(w._held.position) if is_instance_valid(w._held) else "none","dragging":w._dragging,"pending":w._pending_drop})
func motion(point:Vector2)->void:
    var event:=InputEventMouseMotion.new()
    event.position=point
    event.global_position=point
    view.viewport.push_input(event,true)
    await process_frame
func run()->void:
    root.mode=Window.MODE_WINDOWED
    root.unfocusable=true
    root.size=Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=TestHost.new()
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    root.add_child(host)
    host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    view=Adapter.new()
    view.host=host
    host.add_child(view)
    view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await create_timer(.65).timeout
    var game=view.kitchen
    var w=game.world
    w.set_controls_enabled(true)
    var board:Vector2=w.cutting_board.rect().get_center()
    w._event_pointer=w.to_global(board-Vector2(0,140))
    check(w.spawn_ingredient(game._definition("carrot")),"prepare the same click-carried carrot")
    var food:RigidBody2D=w._held
    if not is_instance_valid(food):await finish();return
    w._dragging=false
    food.global_position=w._event_pointer
    w.held_grip.begin(food,food.global_position)
    for i in 8:await physics_frame
    var aim:Vector2=w.held_grip.target
    var initial:Vector2=food.position
    check(not w._dragging and not w._pending_drop,"click-carry has no active press or queued drop")
    # Change only this offscreen viewport's pointer while the world cannot
    # receive its events, as happens when the OS gives another app the mouse.
    w.set_process_input(false)
    w.set_process_unhandled_input(false)
    var outside:Vector2=w.get_global_transform_with_canvas()*(board+Vector2(440,-140))
    await motion(outside)
    w.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    snapshot(w,"lost-focus")
    check(w.get_global_mouse_position().distance_to(aim)>100,"the independent viewport pointer really moved away")
    check(w.hand_pointer().distance_to(aim)<.01,"focus loss retains the last valid wrist target")
    for i in 30:await physics_frame
    snapshot(w,"background-physics")
    check(w._held==food and not w._pending_drop,"background motion cannot drop or replace the food")
    check(w.held_grip.target.distance_to(aim)<.01,"the physical hand ignores the outside pointer")
    check(food.position.distance_to(initial)<12.0,"the carried food stays at its retained physical hold")
    w.set_process_input(true)
    w.set_process_unhandled_input(true)
    w.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
    var resume:Vector2=board-Vector2(30,95)
    await motion(w.get_global_transform_with_canvas()*resume)
    for i in 6:await physics_frame
    check(w.held_grip.target.distance_to(w.to_global(resume))<.01,"a new in-window pointer resumes the same hand")
    await motion(w.get_global_transform_with_canvas()*board)
    for i in 30:await physics_frame
    for down:bool in [true,false]:
        var click:=InputEventMouseButton.new()
        click.button_index=MOUSE_BUTTON_LEFT
        click.pressed=down
        click.position=w.get_global_transform_with_canvas()*board
        view.viewport.push_input(click,true)
        await process_frame
    await create_timer(.8).timeout
    check(not is_instance_valid(w._held) and food.get_meta("on_board",false),"returning to the window still allows a normal board set-down")
    w._pickup(food)
    check(w._held==food,"the same food can still be picked back up")
    w.begin_food_drag(food.position)
    w.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    check(not w._dragging and not w._pending_drop,"a genuinely held drag still cancels on focus loss")
    check(not w._knife_held and not w._squeezing,"focus cancellation leaves neither cutting nor pouring active")
    await finish()
func finish()->void:
    var failed:=checks.filter(func(row):return not row.ok)
    FileAccess.open(out+"/focus-result.json",FileAccess.WRITE).store_string(JSON.stringify({"scope":"Engine-routed regression, not native play","checks":checks,"facts":facts,"failed":failed.size()},"  "))
    view.queue_free()
    await process_frame
    host.queue_free()
    await process_frame
    await create_timer(.1).timeout
    print("FOCUS_CARRY ",checks.size()," / ",failed.size())
    quit(0 if failed.is_empty() else 1)
