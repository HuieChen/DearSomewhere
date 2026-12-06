extends SceneTree
const Camera=preload("res://scripts/ui/field_camera.gd")
var checks:=0
var failures:Array[String]=[]
var folder:=""
var travel:=Vector2.ZERO
func _initialize():
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):folder=arg.trim_prefix("--qa-out=")
    run.call_deferred()
func check(ok:bool,label:String):
    checks+=1
    if not ok:failures.append(label);printerr(label)
func run():
    root.unfocusable=true;root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900)
    var camera:=Camera.new();camera.save_directory=folder.path_join("qa/photos")
    camera.pan_provider=func(amount:Vector2):travel+=amount
    root.add_child(camera);camera.size=Vector2(1600,900)
    camera.lab._toggle_panel();camera.shutter.grab_focus()
    var down:=InputEventKey.new();down.keycode=KEY_RIGHT;down.physical_keycode=KEY_RIGHT;down.pressed=true
    root.push_input(down,true);await create_timer(.08).timeout
    check(travel.x<0,"arrow starts composing from the camera")
    var slider:Control=camera.lab.sliders.exposure
    slider.grab_focus();await process_frame
    var settled:=travel
    await create_timer(.12).timeout
    check(travel.is_equal_approx(settled),"focusing exposure stops a previously held composition key")
    var point:=InputEventMouseButton.new();point.button_index=MOUSE_BUTTON_LEFT;point.pressed=true;point.position=Vector2(800,420)
    camera._pan_surface_input(point);await process_frame
    check(root.gui_get_focus_owner()==camera.shutter,"returning to the scene releases the exposure control")
    var up:=InputEventKey.new();up.keycode=KEY_RIGHT;up.physical_keycode=KEY_RIGHT;up.pressed=false;root.push_input(up,true)
    point.pressed=false;camera._pan_surface_input(point)
    var before:=travel
    root.push_input(down,true);await create_timer(.08).timeout;root.push_input(up,true)
    check(travel.x<before.x,"arrow composes again after clicking the scene")
    camera.queue_free();await process_frame;await process_frame
    var report:={"checks":checks,"failures":failures}
    FileAccess.open(folder.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("CAMERA_HANDOFF "+JSON.stringify(report));quit(0 if failures.is_empty() else 1)
