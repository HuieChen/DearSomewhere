extends SceneTree
const Recorder=preload("res://scripts/ui/field_recorder.gd")
const Metadata=preload("res://scripts/ui/media_metadata.gd")
class Sound extends Node:
    var recorder_focus:=false
    var recorder_playback:=false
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
func clip(seconds:float)->AudioStreamWAV:
    var wave:=AudioStreamWAV.new();wave.mix_rate=22050;wave.stereo=true;wave.format=AudioStreamWAV.FORMAT_16_BITS
    var bytes:=PackedByteArray();bytes.resize(int(seconds*22050)*4);wave.data=bytes;return wave
func press(control:Control,down:bool)->void:
    var event:=InputEventMouseButton.new()
    event.position=control.get_global_transform_with_canvas()*(control.size*.5)
    event.global_position=event.position
    event.button_index=MOUSE_BUTTON_LEFT
    event.pressed=down
    root.push_input(event,true)
    await process_frame

func replay_recovery(good:String,first:String,other:String)->void:
    var sound:=Sound.new();root.add_child(sound)
    var recorder:=Recorder.new()
    recorder.sound=sound;recorder.directory=good;recorder.locale="en";recorder.library_only=true
    root.add_child(recorder)
    var original:=FileAccess.get_sha256(first)
    var old_title:=str(Metadata.read(first+".json").get("name",""))
    var draft:="Late ferry · 夜渡"
    check(recorder.open_library(first),"open the earlier take by filename")
    var blocked:=first+".json.tmp"
    check(DirAccess.make_dir_recursive_absolute(blocked)==OK,"only the isolated name file is blocked")
    recorder.toggle_playback()
    check(recorder._replay_preparing,"queue a replay before the rejected switch")
    recorder.title_edit.text=draft
    var target:=recorder.paths.find(other)
    recorder.library.select(target)
    recorder._select(target)
    recorder._activate_take(target)
    check(recorder.selected_path==first and recorder.library.is_selected(recorder.paths.find(first)) and recorder.title_edit.text==draft,"a rejected switch restores the original row and draft")
    check(not recorder._replay_preparing and recorder._replay_job==null,"a rejected switch cancels the first load")
    await create_timer(.16).timeout
    check(not sound.recorder_playback and not recorder.playback.playing and recorder.status.text=="Name not saved","a delayed load cannot mask the failed rename")
    recorder.stop_playback()
    recorder.toggle_playback()
    recorder.request_close()
    check(not recorder._closing and not recorder._replay_preparing and recorder._replay_job==null,"close stops preparation even when the editor must stay open")
    await create_timer(.16).timeout
    check(not sound.recorder_playback and not recorder.playback.playing and recorder.status.text=="Name not saved" and recorder.title_edit.text==draft,"failed close remains quiet and keeps the typed name")
    check(Metadata.read(first+".json").get("name","")==old_title,"failed rename leaves the saved name intact")
    check(DirAccess.rename_absolute(blocked,first+".unblocked")==OK,"release isolated name file")
    recorder.request_close()
    check(recorder._closing and Metadata.read(first+".json").get("name","")==draft,"retry closes only after the name reaches disk")
    recorder.queue_free()
    await process_frame;await process_frame

    # A later visit starts with a new player, no shared decoded audio or editor.
    recorder=Recorder.new()
    recorder.sound=sound;recorder.directory=good;recorder.locale="zh";recorder.library_only=true
    root.add_child(recorder)
    check(recorder.open_library(first) and recorder.title_edit.text==draft and not sound.recorder_playback,"reopen in another language with the same title and no autoplay")
    recorder.toggle_playback()
    var previous:=recorder._replay_job
    check(recorder.open_library(other),"switch takes before the first load can finish")
    recorder.toggle_playback()
    var active:=recorder._replay_job
    if is_instance_valid(previous):previous.emit_signal("completed",{})
    check(is_instance_valid(active) and recorder._replay_job==active and recorder._replay_preparing,"late completion from the cancelled take cannot cancel its replacement")
    var limit:=Time.get_ticks_msec()+2000
    while recorder._replay_preparing and Time.get_ticks_msec()<limit:await process_frame
    check(recorder.playback.playing and sound.recorder_playback and recorder.selected_path==other and absf(recorder.playback.stream.get_length()-3.4)<.01,"only the requested second clip starts")
    recorder.stop_playback()
    check(not sound.recorder_playback and not recorder.playback.playing,"stop restores ambient sound")
    var away:=other+".away"
    check(DirAccess.rename_absolute(other,away)==OK,"take disappears after the player has cached it")
    check(DirAccess.rename_absolute(other+".json",away+".json")==OK,"the matching note moves with the temporary recording")
    check(recorder._save_name() and not FileAccess.file_exists(other+".json"),"leaving an untouched editor cannot recreate the missing note")
    recorder.toggle_playback()
    await process_frame;await process_frame
    check(not recorder.playback.playing and not sound.recorder_playback and recorder._replay_cache.is_empty(),"missing media cannot replay from memory")
    check(recorder.selected_path.is_empty() and recorder.library.get_selected_items().is_empty() and other not in recorder.paths and first in recorder.paths,"the missing row is dropped without choosing a substitute")
    check(not recorder.title_edit.editable and recorder.title_edit.text.is_empty() and not recorder.play_button.visible and recorder.clock_label.text=="00:00","the missing take has no stale name, duration or play action")
    check(recorder.status.text=="无法打开录音" and recorder.open_library(first) and recorder.title_edit.text==draft,"another recording remains accessible without closing the notebook")
    check(DirAccess.rename_absolute(away+".json",other+".json")==OK and DirAccess.rename_absolute(away,other)==OK and recorder.open_library(other) and recorder.title_edit.text=="Last tram","restored file reopens with its own original title")
    check(DirAccess.rename_absolute(first,first+".away")==OK,"another row vanishes after the list opened")
    var stale:=recorder.paths.find(first)
    recorder.library.select(stale)
    recorder._select(stale)
    recorder._activate_take(stale)
    check(recorder.selected_path.is_empty() and not recorder._replay_preparing and first not in recorder.paths,"activating a vanished row cannot play the item that slid into its place")
    check(DirAccess.rename_absolute(first+".away",first)==OK,"restore the first temporary recording")
    # Pause only the main-thread handoff. The actual decoder must finish and
    # release its file handle before we move the file on Windows.
    check(recorder.open_library(first),"load the restored recording again")
    recorder.toggle_playback()
    var prepared=recorder._replay_job
    check(is_instance_valid(prepared),"the restored file requires a fresh decode")
    if is_instance_valid(prepared):
        prepared.set_process(false)
        limit=Time.get_ticks_msec()+2000
        while prepared.thread.is_alive() and Time.get_ticks_msec()<limit:await process_frame
        var moved:bool=not prepared.thread.is_alive() and DirAccess.rename_absolute(first,first+".away")==OK
        check(moved,"move the decoded WAV before its completion signal")
        prepared.set_process(true)
        await process_frame;await process_frame
        check(not recorder._replay_preparing and not sound.recorder_playback and not recorder.playback.playing and recorder.selected_path.is_empty(),"a completed decode cannot start audio that was removed in the meantime")
        if moved:check(DirAccess.rename_absolute(first+".away",first)==OK,"restore decoded fixture after completion")
    check(not original.is_empty() and FileAccess.get_sha256(first)==original,"the rename, retry and switch never rewrite the sound")
    recorder.request_close();recorder.queue_free();sound.queue_free()
    await process_frame;await process_frame

func run():
    root.unfocusable=true;root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900)
    var original_buses:=AudioServer.bus_count
    for name:String in ["SolmereAmbience","SolmereFoley"]:
        if AudioServer.get_bus_index(name)<0:AudioServer.add_bus();AudioServer.set_bus_name(AudioServer.bus_count-1,name)
    # Every invocation starts in an empty directory, even when --qa-out is reused.
    var good:=folder.path_join("qa/recordings-%s-%d"%[str(Time.get_unix_time_from_system()),OS.get_process_id()])
    DirAccess.make_dir_recursive_absolute(good)
    var empty:=Recorder.new()
    var empty_sound:=Sound.new()
    root.add_child(empty_sound)
    empty.sound=empty_sound
    empty.directory=good
    root.add_child(empty)
    check(not empty.play_button.visible and not empty.library_button.visible,"empty recorder offers recording without dead playback or an empty library")
    empty.queue_free()
    empty_sound.queue_free()
    await process_frame
    var first:=good.path_join("Recording_first.wav");clip(1.2).save_to_wav(first)
    Metadata.write(first+".json",{"name":"my / 自己写的名字","location":"社区中心","seconds":1.2})
    var sound:=Sound.new();root.add_child(sound)
    var recorder:=Recorder.new();recorder.sound=sound;recorder.directory=good;recorder.locale="en";root.add_child(recorder)
    recorder.size=Vector2(1600,900);await process_frame
    check(recorder.play_button.visible and recorder.library_button.visible,"saved audio restores playback and library synchronously")
    var empty_directory:=good.path_join("empty")
    var saved_directory:=recorder.directory
    recorder.directory=empty_directory
    recorder._refresh_library()
    check(not recorder.play_button.visible and not recorder.library_button.visible,"returning to an empty source removes playback controls")
    recorder.directory=saved_directory
    recorder._refresh_library()
    check(recorder.play_button.visible and recorder.library_button.visible,"reopening the saved source restores both actions")

    check(recorder.library.get_item_text(0).contains("Community center") and not recorder.library.get_item_text(0).contains("社区中心"),"old recording place follows current English language")
    check(recorder.library.get_item_text(0).contains("my / 自己写的名字"),"player-written title is never translated")
    recorder.locale="zh"
    Metadata.write(first+".json",{"name":"my / 自己写的名字","location":"Community center","seconds":1.2})
    recorder._refresh_library()
    check(recorder.library.get_item_text(0).contains("社区中心") and not recorder.library.get_item_text(0).contains("Community center"),"legacy English place follows current Chinese language")
    check(recorder.library.get_item_tooltip(0)==recorder.library.get_item_text(0),"long recording title and place remain available in tooltip")
    recorder.locale="en"
    recorder.pending_audio=clip(3.4)
    recorder.location_caption="社区中心";recorder.visited_locations=["社区中心"]
    var exact:=recorder.pending_audio.data
    var blocked:=folder.path_join("qa/not-a-directory");FileAccess.open(blocked,FileAccess.WRITE).store_string("block")
    recorder.directory=blocked
    recorder.toggle_recording();await process_frame;await process_frame
    check(not recorder.recording and recorder.pending_audio!=null and recorder.pending_audio.data==exact,"save failure retains exact stopped recording")
    check(recorder.clock_label.text=="00:03","failed recording keeps its own duration on the display")
    check(recorder.play_button.disabled,"unsaved recording cannot pretend to replay the prior clip")
    var replay:=InputEventKey.new()
    replay.keycode=KEY_P;replay.physical_keycode=KEY_P;replay.pressed=true;replay.unicode=112
    root.push_input(replay,true)
    check(not recorder._replay_preparing and not recorder.playback.playing and recorder._replay_job==null,"P cannot bypass the disabled playback button and play the previous take")
    replay.pressed=false;replay.unicode=0;root.push_input(replay,true)
    check(recorder.status.text=="Not saved. Retry.","a blocked playback leaves the unsaved warning intact")
    recorder.stop_playback()
    check(recorder.record_hint.text=="R · Retry" and recorder.mode_label.text=="UNSAVED","retained take visibly offers retry instead of new recording")
    recorder.location_caption="Food truck";recorder.visited_locations=["Food truck"]
    recorder.directory=good;recorder.toggle_recording();await process_frame
    check(not recorder.recording and recorder.pending_audio==null,"retry saves without starting a second recording")
    var saved:=recorder.last_path
    check(saved!=first and AudioStreamWAV.load_from_file(saved).data==exact,"retry saves the retained audio once")
    var saved_details:=Metadata.read(saved+".json")
    check(saved_details.location_id=="community_center" and saved_details.location=="社区中心" and saved_details.locations==["社区中心"],"walking away before retry never changes the take's original place")
    if recorder.recording:recorder.stop_recording()
    var before:=recorder.paths.size()
    recorder._pending_metadata={"name":"","location":"邮局","seconds":3.4}
    recorder._pending_metadata_path=saved
    DirAccess.make_dir_recursive_absolute(saved+".json.tmp")
    recorder.toggle_recording()
    check(not recorder.recording and not recorder._pending_metadata_path.is_empty(),"blocked details stay pending")
    recorder.title_edit.text="Station steps"
    check(not recorder._save_name(),"title stays in the editor when the sidecar is blocked")
    DirAccess.rename_absolute(saved+".json.tmp",saved+".blocked")
    recorder.toggle_recording();await process_frame
    check(not recorder.recording and recorder._pending_metadata_path.is_empty(),"details retry does not silently start recording")
    check(recorder.title_edit.text=="Station steps" and Metadata.read(saved+".json").get("name","")=="Station steps","retry keeps a name typed while notes could not be saved")
    check(Metadata.read(saved+".json").get("location","")=="邮局" and AudioStreamWAV.load_from_file(saved).data==exact,"retry preserves the original place and audio")
    check(recorder.paths.size()==before,"details retry never creates another WAV")
    if recorder.recording:recorder.stop_recording()
    var paper:Control=recorder.library.get_parent()
    check(paper.size.y<330 and paper.get_rect().end.y<520,"two takes use the short leaf")
    for i in 12:
        clip(.25).save_to_wav(good.path_join("Recording_more%d.wav"%i))
    recorder._refresh_library()
    check(recorder.open_library(saved),"reopen a saved take in the longer notebook")
    await create_timer(.3).timeout
    check(paper.size.y<=550 and recorder.library.get_v_scroll_bar().visible,"long lists scroll on the page")
    check(recorder.library.get_rect().end.y<recorder.title_edit.position.y and recorder.title_edit.get_rect().end.y<=paper.size.y,"renaming never covers the last row")
    check(recorder.selected_path==saved and recorder.library.is_selected(recorder.paths.find(saved)),"selection survives the longer list")
    # Recoverable note write: moving focus to Retry also submits the new name.
    recorder._pending_metadata=Metadata.read(saved+".json")
    recorder._pending_metadata_path=saved
    await press(recorder.title_edit,true)
    await press(recorder.title_edit,false)
    recorder.title_edit.text="Last tram"
    check(recorder.title_edit.has_focus() and recorder._retry_displayed,"editing the pending name with Retry visible")
    await press(recorder.record_button,true)
    await press(recorder.record_button,false)
    check(not recorder.recording and not recorder._save_waiting() and Metadata.read(saved+".json").get("name","")=="Last tram","saving the name on focus loss does not turn Retry into Record")
    if recorder.recording:recorder.stop_recording()
    await press(recorder.record_button,true)
    await press(recorder.record_button,false)
    check(recorder.recording,"a new click still starts recording")
    await create_timer(.12).timeout
    await press(recorder.record_button,true)
    recorder.elapsed=Recorder.MAX_SECONDS
    await process_frame;await process_frame
    check(not recorder.recording,"the duration limit stops the take before mouse release")
    await press(recorder.record_button,false)
    check(not recorder.recording,"releasing Stop after automatic completion never records another take")
    if recorder.recording:recorder.stop_recording()
    recorder.queue_free();sound.queue_free();await process_frame;await process_frame
    await replay_recovery(good,first,saved)
    while AudioServer.bus_count>original_buses:AudioServer.remove_bus(AudioServer.bus_count-1)
    var report:={"checks":checks,"failures":failures}
    FileAccess.open(folder.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("RECORDER_DETAIL "+JSON.stringify(report));quit(0 if failures.is_empty() else 1)
