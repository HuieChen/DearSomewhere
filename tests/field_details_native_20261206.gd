extends SceneTree
const Host=preload("res://scripts/rebuild/final_playable.gd")
class Controls extends Node:
    var action:Callable
    func _input(event:InputEvent):
        if event is InputEventKey and event.pressed and not event.echo:
            var key:int=event.physical_keycode if event.physical_keycode else event.keycode
            if key in [KEY_F7,KEY_F8]:action.call(key);get_viewport().set_input_as_handled()
var game:Control
var folder:=""
var previous:=""
var good_directory:=""
var blocked:=""
func _initialize():
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):folder=arg.trim_prefix("--qa-out=")
    if not folder.replace("\\","/").contains("/qa/"):quit(2);return
    run.call_deferred()
func run():
    root.size=Vector2i(1280,720);root.position=Vector2i(70,45)
    root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.title="Dear Somewhere · Field details native QA"
    game=Host.new();game.allow_display_changes=false;root.add_child(game);game.size=Vector2(1600,900)
    game.core.save_path=folder.path_join("qa/world.json");game.campaign.journey.path=folder.path_join("qa/campaign.json");game.preferences.path=folder.path_join("qa/preferences.json")
    game.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    game.core.new_game();game.campaign.journey.new_journey();game.campaign.journey.state.intro_seen=true
    game.core.state.location="community_center";game._world("community_center")
    await create_timer(.7).timeout
    game._recorder();good_directory=game.modal.directory
    blocked=folder.path_join("qa/not-a-directory");FileAccess.open(blocked,FileAccess.WRITE).store_string("controlled failure")
    var controls:=Controls.new();controls.action=_test_key;root.add_child(controls)
    create_timer(600).timeout.connect(func():quit())
    while is_instance_valid(game):
        await create_timer(.2).timeout
        var state:String=game.view+" | "+(str(game.modal.name) if is_instance_valid(game.modal) else "room")
        if is_instance_valid(game.modal) and game.modal.name=="FieldRecorder":
            state+=" | recording="+str(game.modal.recording)+" pending="+str(game.modal.pending_audio!=null)+" | "+game.modal.last_path
        if state!=previous:
            previous=state;print("NATIVE_FIELD ",state)
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png(folder.path_join("native_"+str(Time.get_ticks_msec())+".png"))
func _test_key(code:int):
    if not is_instance_valid(game.modal) or game.modal.name!="FieldRecorder":return
    game.modal.directory=blocked if code==KEY_F7 else good_directory
    print("NATIVE_TEST_IO ","BLOCKED" if code==KEY_F7 else "RESTORED")
