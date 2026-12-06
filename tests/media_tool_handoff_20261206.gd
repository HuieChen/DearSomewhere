extends SceneTree
const Host=preload("res://scripts/rebuild/final_playable.gd")
const Metadata=preload("res://scripts/ui/media_metadata.gd")
const Places=preload("res://scripts/rebuild/final_paper_map.gd")
var checks:=0
var failures:Array[String]=[]
var folder:=""
func _initialize():
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):folder=arg.trim_prefix("--qa-out=")
    if folder.is_empty():quit(2);return
    run.call_deferred()
func check(ok:bool,label:String):
    checks+=1
    if not ok:failures.append(label);printerr(label)
func run():
    root.unfocusable=true;root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900)
    for id:String in Places.DESTINATION_NAMES:
        var names:Array=Places.DESTINATION_NAMES[id]
        check(Metadata.location_label({"location":names[0]},"en")==names[1],"old Chinese place localizes "+id)
        check(Metadata.location_label({"location":names[1]},"zh")==names[0],"old English place localizes "+id)
        check(Metadata.location_label({"location_id":id,"location":"old label"},"en")==names[1],"stable location identity localizes "+id)
    check(Metadata.location_label({"location":"My own corner / 我的角落"},"zh")=="My own corner / 我的角落","unknown and player-written locations remain verbatim")
    var game:=Host.new();game.allow_display_changes=false;root.add_child(game);game.size=Vector2(1600,900)
    game.core.save_path=folder.path_join("qa/core.json");game.campaign.journey.path=folder.path_join("qa/campaign.json");game.preferences.path=folder.path_join("qa/preferences.json")
    game.core.new_game();game._post_office_room(0)
    await create_timer(.3).timeout
    var room=game.stage.get_node("PostOfficeInterior")
    room.show_room(1)
    check(room.transitioning,"real room change has begun")
    game._recorder()
    check(not is_instance_valid(game.modal),"recorder waits for the postal room to settle")
    await create_timer(.7).timeout
    game._recorder();await process_frame
    check(is_instance_valid(game.modal) and game.modal.name=="FieldRecorder","recorder opens after room transition")
    game.modal.request_close();await process_frame
    var photos:=game._photo_directory();DirAccess.make_dir_recursive_absolute(photos)
    var photo:=photos.path_join("DearSomewhere_language.png")
    var image:=Image.create(64,36,false,Image.FORMAT_RGB8);image.fill(Color("789989"));image.save_png(photo)
    Metadata.write(photo+".json",{"caption":"我自己写的 / My own note","location":"餐车"})
    var audio_folder:String=game.core.save_path.get_base_dir().path_join("recordings");DirAccess.make_dir_recursive_absolute(audio_folder)
    var audio:String=audio_folder.path_join("Recording_language.wav")
    var wave:=AudioStreamWAV.new();wave.stereo=true;wave.mix_rate=22050;wave.format=AudioStreamWAV.FORMAT_16_BITS
    var bytes:=PackedByteArray();bytes.resize(22050*4);wave.data=bytes;wave.save_to_wav(audio)
    Metadata.write(audio+".json",{"name":"","location":"邮局","seconds":1.2})
    for locale:String in ["zh","en"]:
        game.preferences.values.language=locale
        var entries:Array=game._collect_bag_entries()
        var pictures:Array=entries.filter(func(item:Dictionary):return item.id==photo)
        check(pictures.size()==1 and pictures[0].description=="我自己写的 / My own note · "+("餐车" if locale=="zh" else "Food truck"),"bag photo localizes only its system location "+locale)
        var recordings:Array=entries.filter(func(item:Dictionary):return item.id==audio)
        check(recordings.size()==1 and recordings[0].label==("录音 1" if locale=="zh" else "Recording 1"),"unnamed bag recording has a human label "+locale)
        check(recordings.size()==1 and recordings[0].description.ends_with(("邮局" if locale=="zh" else "Post office")+" · 00:01"),"bag recording exposes localized place and matching clock duration "+locale)
    game.sound.shutdown();game.queue_free();await process_frame;await process_frame
    var report:={"checks":checks,"failures":failures}
    FileAccess.open(folder.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("MEDIA_HANDOFF "+JSON.stringify(report));quit(0 if failures.is_empty() else 1)
