extends SceneTree
const Studio=preload("res://scripts/town_sound/record_shop/postal_studio.gd")
var studio
var checks:=0
var errors:Array[String]=[]
var out:="user://qa/record_craft"
var locale:="zh"
func _initialize():
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--out="):out=arg.trim_prefix("--out=")
        if arg=="--english":locale="en"
    run.call_deferred()
func verify(ok:bool,label:String):
    checks+=1
    if not ok:errors.append(label);push_error(label)
func wait(seconds:=.25):await create_timer(seconds).timeout
func click(at:Vector2):
    await move(at,false)
    for down:bool in [true,false]:
        var e:=InputEventMouseButton.new();e.position=at;e.global_position=e.position
        e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
        root.push_input(e,true);await process_frame
    await wait()
func move(at:Vector2,held:bool):
    var e:=InputEventMouseMotion.new();e.position=at;e.global_position=e.position
    e.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0
    root.push_input(e,true);await process_frame
func drag(a:Vector2,b:Vector2,hold:=0.0):
    await move(a,false)
    var e:=InputEventMouseButton.new();e.position=a;e.global_position=e.position;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true
    root.push_input(e,true);await process_frame
    for n in range(1,9):await move(a.lerp(b,n/8.0),true)
    await wait(hold)
    e=InputEventMouseButton.new();e.position=b;e.global_position=e.position;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false
    root.push_input(e,true);await process_frame
    await wait()
func shortcut(code:Key):
    for pressed:bool in [true,false]:
        var event:=InputEventKey.new()
        event.keycode=code;event.physical_keycode=code;event.ctrl_pressed=true;event.pressed=pressed
        root.push_input(event,true)
        await process_frame
    await wait()
func shot(name:String):
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out+"/"+name+".png")
func run():
    DirAccess.make_dir_recursive_absolute(out)
    root.unfocusable=true;root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    studio=Studio.new();studio.locale=locale;root.add_child(studio)
    await wait(.4)
    verify(studio.model.clips.is_empty() and not studio.press_button.visible and not studio.undo_button.visible,"empty desk contains no inactive press/remove actions")
    await shot("01-sound-desk")
    await click(studio.find_child("AddRecordSample",true,false).get_global_rect().get_center())
    verify(studio.model.clips.size()==1 and studio.undo_button.visible and studio.press_button.visible,"placing a sample reveals real playback, undo and pressing")
    var original:Dictionary=studio.model.clips[0].duplicate(true)
    await click(studio.undo_button.get_global_rect().get_center())
    verify(studio.model.clips.is_empty() and studio.redo_button.visible,"undo removes the added sample")
    await click(studio.redo_button.get_global_rect().get_center())
    verify(studio.model.clips.size()==1 and studio.model.clips[0]==original,"redo preserves the original source and exact trim")
    studio.timeline.playhead=0
    studio.track.select(1);studio.samples.select(1)
    await click(studio.find_child("AddRecordSample",true,false).get_global_rect().get_center())
    verify(studio.model.clips.size()==2 and studio.model.clips[1].track==1,"a second source goes to the selected tape")
    await click(studio.mute_button.get_global_rect().get_center())
    verify(studio.model.muted[1],"the selected tape can be muted")
    await click(studio.mute_button.get_global_rect().get_center())
    verify(not studio.model.muted[1],"the same tape can be heard again")
    studio.gain_options.select(2);studio.gain_options.item_selected.emit(2)
    verify(is_equal_approx(studio.model.gains[1],.5),"the tape level actually changes the saved mix gain")
    studio.undo_edit()
    verify(is_equal_approx(studio.model.gains[1],1.0),"undo restores the previous tape level")
    studio.timeline.grab_focus()
    await shortcut(KEY_Z)
    verify(studio.model.muted[1],"Ctrl+Z reverses the previous tape operation")
    await shortcut(KEY_Y)
    verify(not studio.model.muted[1],"Ctrl+Y restores it without changing the source")
    studio.model.gains[1]=.6;studio._sync_track_controls()
    verify(is_equal_approx(float(studio.gain_options.get_item_metadata(studio.gain_options.selected)),.6),"an older custom track level remains exact when displayed")
    studio.model.gains[1]=1.0;studio._sync_track_controls()
    var strip:Rect2=studio.timeline.clip_rect(studio.model.clips[1])
    var a:Vector2=studio.timeline.get_global_transform()*strip.get_center()
    await drag(a,a+Vector2(80,-66))
    verify(studio.model.clips[1].track==0 and studio.model.clips[1].start>0,"strip drag moves both time and tape")
    studio.undo_edit()
    verify(studio.model.clips[1].track==1 and studio.model.clips[1].start==0,"undo restores a dragged strip")
    studio.timeline.selected=1;studio._sync_actions()
    studio.remove_clip();verify(studio.model.clips.size()==1,"selected strip can be removed")
    studio.undo_edit();verify(studio.model.clips.size()==2,"deleted strip can be restored")
    var split_model=studio.Arrangement.new()
    split_model.clips.assign([{"start":3.0,"length":4.0,"source_start":1.0,"source_end":10.0,"speed":1.0,"phase":2.0,"loop":false}])
    var trim=studio.Timeline.new()
    trim.arrangement=split_model;trim.size=Vector2(600,318);trim.view_seconds=60
    trim.selected=0;trim.original=split_model.clips[0].duplicate(true);trim.down=Vector2(30,70);trim.drag_mode="left"
    trim._apply_drag(Vector2(20,70))
    verify(split_model.clips[0].source_start==2.0 and split_model.clips[0].phase==0.0 and split_model.clips[0].length==5.0,"left trim of an older split clip preserves the actual source offset")
    trim.free()
    await studio.audition_sample()
    verify(studio.player.playing and not studio._playing_mix,"a source can be auditioned before changing the mix")
    await studio.play_mix()
    verify(studio.player.playing and studio._playing_mix,"mix playback replaces a source audition with one action")
    await studio.play_mix()
    verify(not studio.player.playing,"the mix transport stops on its next action")
    await studio.audition_sample()
    await studio.audition_sample()
    verify(not studio.player.playing,"source audition toggles off independently")
    await studio.play_mix()
    verify(studio.player.playing and studio._playing_mix,"mix preview plays the actual mixed PCM")
    studio._seek(.2)
    await wait(.1)
    verify(studio.timeline.playhead>=.19,"mix playhead follows playback and seeking")
    studio.player.stop()
    verify(studio.timeline.clip_caption({"sample_id":"shop_wind","name":"风"})==("Wind" if locale=="en" else "风"),"shop sound captions follow the interface language")
    verify(studio.timeline.clip_caption({"sample_id":"field_mine.wav","name":"风"})=="风","a player recording name is never translated")
    await shot("02-tape-arrangement")
    var data:Dictionary=studio._snapshot()
    var restored=studio.Arrangement.new();restored.project_path=studio.model.project_path
    verify(restored.load_project() and same_clips(restored.clips,data.clips),"the arrangement survives a project reload")
    await studio.begin_press()
    var p=studio.press
    verify(is_instance_valid(p) and not studio.mixer.visible,"the same mixed audio moves to the workbench")
    p.title_input.text="海风来信" if locale=="zh" else "Letters in the sea breeze"
    p.artist_input.text="Anne"
    await shot("03-title-card")
    await click(p.next_button.get_global_rect().get_center())
    verify(p.step==1,"naming hands over to cover framing")
    await shot("04-cover")
    verify(p.cover_sources.get_child(0).size.x>=252 and p.cover_sources.get_child(1).size.x>=252,"both cover source choices have readable click targets")
    p.crop_slider.value=.75
    verify(p._cover_region(Vector2i(400,800))==Rect2i(0,300,400,400),"portrait crop follows the visible vertical framing")
    verify(p._cover_region(Vector2i(800,400))==Rect2i(300,0,400,400),"landscape crop follows the visible horizontal framing")
    p.crop_slider.value=.5
    await click(p.COVER_VIEW.get_center())
    var deadline:=Time.get_ticks_msec()+10000
    while p.step==1 and Time.get_ticks_msec()<deadline:await process_frame
    verify(p.step==2 and p.texture!=null,"cover is printed from the selected frame")
    for stage in range(2,11):
        if p.step!=stage:break
        await shot("press-%02d"%stage)
        if stage==2:await click(p.PRINT_BUTTON.get_center())
        elif stage==4:
            var grip:Vector2=p._grab_area().get_center()
            await drag(grip,grip+Vector2(0,35),.75)
            verify(p.step==4 and not p.holding,"a partial lever pull does not press a record")
            await drag(grip,grip+Vector2(0,130),.75)
        else:
            var source:Vector2=p.source_rect().get_center()
            if stage==5:source+=Vector2(104,0)
            if stage==3:
                await drag(source,source+Vector2(30,0))
                await wait(.35)
                verify(p.step==3 and not p.dragging and not p.returning,"a missed label placement returns without advancing")
            await drag(source,p.target_rect().get_center()+(source-p.source_rect().get_center()))
        deadline=Time.get_ticks_msec()+12000
        while p.step==stage and p.locked and Time.get_ticks_msec()<deadline:await process_frame
        verify(p.step==stage+1,"physical stage "+str(stage)+" completes once")
    verify(p.step==11 and studio.library.list_records().size()==1,"exactly one playable record is shelved")
    await shot("05-finished-record")
    var records=studio.library.list_records()
    if not records.is_empty():
        verify(AudioStreamWAV.load_from_file(records[0].final_audio_path)!=null and FileAccess.file_exists(records[0].cover_path),"saved record includes actual audio and jacket art")
    await p.advance();verify(studio.press==null and studio.mixer.visible,"return restores the unchanged sound desk")
    studio.open_shelf();await wait();await shot("06-record-shelf")
    var sleeve:=studio.drawer.find_child("RecordSleeve",true,false) as Button
    if sleeve==null:
        for item in studio.drawer.find_children("*","BaseButton",true,false):
            if item.name.begins_with("RecordSleeve"):sleeve=item;break
    verify(sleeve!=null,"the shelf offers the saved record")
    if sleeve!=null:
        await click(sleeve.get_global_rect().get_center())
        verify(studio.player.playing,"the shelved record can really be heard")
        await click(sleeve.get_global_rect().get_center())
        verify(not studio.player.playing,"clicking the same sleeve stops playback")
    studio.close_drawer()
    FileAccess.open(out+"/result.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"errors":errors,"language":locale},"  "))
    print("RECORD_CRAFT checks=",checks," errors=",errors)
    studio.queue_free();await process_frame;quit(0 if errors.is_empty() else 1)

func same_clips(left:Array,right:Array)->bool:
    if left.size()!=right.size():return false
    for i in left.size():
        for field in ["sample_id","name","loop"]:
            if left[i][field]!=right[i][field]:return false
        if int(left[i].track)!=int(right[i].track):return false
        for field in ["start","length","source_start","source_end","speed","volume","fade_in","fade_out","phase"]:
            if not is_equal_approx(float(left[i].get(field,0)),float(right[i].get(field,0))):return false
    return true
