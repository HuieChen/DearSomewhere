extends "res://tests/grandma_photos_20261206.gd"
var last_status:=""
func _initialize():
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):folder=arg.trim_prefix("--qa-out=")
    if folder.is_empty() or not folder.replace("\\","/").contains("/qa/"):quit(2);return
    DirAccess.make_dir_recursive_absolute(folder)
    create_timer(600).timeout.connect(func():quit(0))
    run.call_deferred()
func run():
    root.size=Vector2i(1280,720);root.position=Vector2i(100,70)
    root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.title="Dear Somewhere · Photo patina native QA"
    host=Host.new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
    host.core.save_path=folder.path_join("qa/world.json");host.campaign.journey.path=folder.path_join("qa/campaign.json");host.preferences.path=folder.path_join("qa/preferences.json")
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.core.new_game();host.campaign.journey.new_journey();host.campaign.journey.state.intro_seen=true
    for id:String in Photos.all():host.campaign.journey.state.evidence[id]=Photos.info(id).note
    host._post_office_room(0 if "--loupe" in OS.get_cmdline_user_args() else 1)
    await create_timer(.7).timeout
    if "--loupe" in OS.get_cmdline_user_args():
        host.stage.find_child("CounterMagnifier",true,false).grab_focus()
    else:host._bag("campaign:childhood_photo",false,true)
    while is_instance_valid(host):
        await create_timer(.25).timeout
        var status:String=host.preferences.values.language+" | "+(str(host.modal.name) if is_instance_valid(host.modal) else "room")
        if is_instance_valid(host.modal) and host.modal.name=="KeptPhotoViewer":
            status+=" | "+host.modal.photo_id+" flipped="+str(host.modal.flipped)
            var note:RichTextLabel=host.modal.find_child("PhotoProvenance",true,false)
            if note!=null:status+=" | "+note.get_parsed_text()
        if status!=last_status:
            last_status=status;print("NATIVE_PATINA ",status)
            await shot("native_"+str(Time.get_ticks_msec()))
