extends "res://tests/grandma_photos_20261206.gd"
var last_status:=""
var native_keys:={}
func _initialize():
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):folder=arg.trim_prefix("--qa-out=")
    if folder.is_empty() or not str(OS.get_cmdline_user_args()).contains("/qa/"):quit(2);return
    DirAccess.make_dir_recursive_absolute(folder)
    create_timer(900).timeout.connect(func():quit(0))
    run.call_deferred()
func run():
    state_checks()
    root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.position=Vector2i(200,120);root.title="Dear Somewhere · Original photographs QA"
    host=Host.new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
    host.core.save_path=folder.path_join("qa/native.json");host.campaign.journey.path=folder.path_join("qa/native_campaign.json");host.preferences.path=folder.path_join("qa/preferences.json")
    for arg:String in OS.get_cmdline_user_args():
        if arg=="--english":host.preferences.values.language="en"
    host.core.new_game();host.campaign.journey.new_journey();host.campaign.journey.state.intro_seen=true
    for id:String in Photos.all():host.campaign.journey.state.evidence[id]=Photos.info(id).note
    host._post_office_room(1)
    await create_timer(.7).timeout
    if "--attic" in OS.get_cmdline_user_args():
        host.campaign.journey.state=checkpoints[2].duplicate(true);host.campaign.journey.save();host.campaign._build_loft()
    elif "--last-photo" in OS.get_cmdline_user_args():
        host.campaign.journey.state=checkpoints[4].duplicate(true);host.campaign.journey.state.day=5;host.campaign.journey.state.events.performance.step=1;host.campaign.journey.state.evidence.erase("last_photo");host.campaign.offer_last_photo()
    else:host._bag("campaign:theo_photo",false,true);host._bag_open_selected()
    while is_instance_valid(host):
        await create_timer(.25).timeout
        var modal_name:String=str(host.modal.name) if is_instance_valid(host.modal) else "none"
        var status:String=host.view+" | "+modal_name
        if is_instance_valid(host.modal) and host.modal.name=="KeptPhotoViewer":status+=" | "+host.modal.photo_id+" flipped="+str(host.modal.flipped)+" covered="+str(host.modal._covered)
        if status!=last_status:
            last_status=status;print("NATIVE_PHOTO ",status)
            await shot("native_"+str(Time.get_ticks_msec()))
func _process(_delta)->bool:
    if not is_instance_valid(host):return false
    if Input.is_physical_key_pressed(KEY_F7) and not native_keys.get(KEY_F7,false):
        host._close();host.campaign.journey.state=checkpoints[2].duplicate(true);host.campaign.journey.save();host.campaign._build_loft()
    if Input.is_physical_key_pressed(KEY_F8) and not native_keys.get(KEY_F8,false):
        host._close();host.campaign.journey.state=checkpoints[4].duplicate(true);host.campaign.journey.state.day=5;host.campaign.journey.state.events.performance.step=1;host.campaign.journey.state.evidence.erase("last_photo");host.campaign.offer_last_photo()
    for code:int in [KEY_F7,KEY_F8]:native_keys[code]=Input.is_physical_key_pressed(code)
    return false
