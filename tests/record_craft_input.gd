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
func write_title(field:LineEdit,value:String):
    await click(field.get_global_rect().get_center())
    # Deliver key events. insert_text_at_caret neither replaces a selection nor
    # notifies text_changed observers, unlike user input.
    await shortcut(KEY_A)
    for character:String in value:
        var event:=InputEventKey.new()
        event.pressed=true
        event.unicode=character.unicode_at(0)
        event.keycode=KEY_SPACE if character==" " else KEY_UNKNOWN
        root.push_input(event,true)
        var release:=event.duplicate()
        release.pressed=false
        root.push_input(release,true)
    await process_frame
    await wait(.1)

func shot(name:String):
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out+"/"+name+".png")
func run():
    DirAccess.make_dir_recursive_absolute(out)
    root.unfocusable=true;root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    if not OS.get_user_data_dir().contains("workshop-qa"):
        push_error("Use isolated workshop-qa userdata");quit(2);return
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
    var before_click:int=studio._revision
    await click(studio.timeline.get_global_transform()*studio.timeline.clip_rect(studio.model.clips[0]).get_center())
    verify(studio.player.playing and studio._revision==before_click and studio.track.selected==0,"selecting a clip keeps playback running without writing a project")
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
    verify(p.title_input.text.is_empty() and p.title_input.has_focus(),"new record opens with a blank focused name")
    await shot("03-empty-name")
    await click(p.next_button.get_global_rect().get_center())
    verify(p.step==0 and p.missing_title and p.title_input.has_focus(),"blank title focuses the writer instead of inventing a name")
    await write_title(p.title_input," 　\u200b ")
    await click(p.next_button.get_global_rect().get_center())
    verify(p.step==0 and p.title_input.text.is_empty() and studio.library.list_records().is_empty(),"spaces and invisible characters cannot name a record")
    var chosen:="潮声停在三点" if locale=="zh" else "Between  Two Tides"
    var renamed:="风停以后" if locale=="zh" else "After the Wind"
    await write_title(p.title_input,"  "+chosen+"  ")
    await write_title(p.artist_input,"Anne")
    verify(not p.missing_title and p.get_meta("album_record").title==chosen,"centre label carries the player's literal title")
    await shot("03-title-card")
    await click(p.next_button.get_global_rect().get_center())
    verify(p.step==1,"naming hands over to cover framing")
    var picker=p.picker
    verify(picker.title_line.text==chosen and p.title_input.text==chosen,"player title reaches the sleeve")
    await write_title(picker.title_line," ")
    await click(p.next_button.get_global_rect().get_center())
    verify(p.step==1 and p.missing_title and picker.title_line.has_focus(),"blank proof cannot be printed")
    if p.step!=1:quit(1);return
    await write_title(picker.title_line,chosen)
    verify(picker.choices.get_child(0).size.x>=252 and picker.choices.get_child(1).size.x>=252,"both cover sources have readable click targets")
    await click(picker.choices.get_child(1).get_global_rect().get_center())
    verify(is_instance_valid(studio.drawer) and studio.drawer.find_child("CoverPhoto_0",true,false)==null,"an empty album offers a return path without bogus photos")
    studio.close_drawer()
    var img:Image=load("res://scripts/rebuild/raw_art.gd").read("res://assets/authoring/coastal_shop_interiors_20261206/record_store.webp")
    var file:="DearSomewhere_20261215_120000_1.png"
    DirAccess.make_dir_recursive_absolute(studio.photo_directory)
    img.save_png(studio.photo_directory.path_join(file))
    studio.Camera.Metadata.write(studio.photo_directory.path_join(file)+".json",{"location_id":"record_store","caption":"Anne","favorite":true})
    await click(picker.choices.get_child(1).get_global_rect().get_center())
    var item=studio.drawer.find_child("CoverPhoto_0",true,false)
    if item==null:verify(false,"camera photo visible");quit(1);return
    var ready:=Time.get_ticks_msec()+6000
    while item.get_node("PhotoPrint").image==null and Time.get_ticks_msec()<ready:await process_frame
    verify(item.get_node("PhotoPrint").image!=null and item.get_node("PhotoPrint/PhotoCaption").text.contains("Anne"),"camera photo and sidecar are displayed")
    await shot("04-album")
    await click(item.get_global_rect().get_center())
    verify(p.cover_source=="photo" and p.source_photo_id==file and p.pending_photo!=null,"camera photo applied to sleeve")
    await drag(picker.PROOF.get_center(),picker.PROOF.get_center()+Vector2(102,0))
    verify(p.step==1 and picker.slider.value<.49,"dragging a landscape proof moves its crop without printing")
    await shot("04-photo")
    verify(picker.PRINTS.size()==30,"five groups of six works")
    var ids:Dictionary={}
    var kandinsky_count:=0
    for i in picker.PRINTS.size():
        if i>0 and i%6==0:
            var kept:int=p.source_art_id
            await click(picker.get_node("NextPrints").get_global_rect().get_center())
            verify(picker.page==int(i/6) and p.source_art_id==kept,"turn a page without changing the chosen proof")
        await click(picker._tiles[i].get_global_rect().get_center())
        verify(p.source_art_id==picker.PRINTS[i][0] and p.cover_source=="print" and p.source_photo_id=="","switch to public print "+str(i))
        verify(not ids.has(p.source_art_id),"unique saved artwork ID "+str(i))
        ids[p.source_art_id]=true
        if picker.PRINTS[i][5]=="Kandinsky":kandinsky_count+=1
        if i<6:
            verify(picker.whole_art and not picker.slider.visible and picker.proof.crop.size==picker.proof.picture.get_size(),"complete composition "+str(i))
            verify(picker.PRINTS[i][5]=="Kandinsky" and picker.framing.visible,"first spread credits Kandinsky "+str(i))
        if i%6==0:
            verify(picker.caption.text.contains("Kandinsky" if locale=="en" else "康定斯基"),"Kandinsky credit")
            await shot("art-page-"+str(picker.page+1))
    await click(picker.get_node("NextPrints").get_global_rect().get_center())
    verify(kandinsky_count==12,"twelve distinct Kandinsky prints")
    verify(picker.page==0,"last page wraps to the first")
    await click(picker.get_node("PrevPrints").get_global_rect().get_center())
    verify(picker.page==4,"back from the first sheet wraps to the last")
    await click(picker.get_node("NextPrints").get_global_rect().get_center())
    await click(picker.get_node("NextPrints").get_global_rect().get_center())
    await click(picker._tiles[6].get_global_rect().get_center())
    verify(p.source_art_id==-8987 and not picker.whole_art,"former first print retains its saved ID and framing")
    await click(picker._tiles[8].get_global_rect().get_center())
    var old_crop:float=picker.slider.value
    await drag(picker.PROOF.get_center(),picker.PROOF.get_center()+Vector2(0,78))
    verify(picker.slider.value<old_crop,"portrait drag moves the vertical crop")
    await click(picker.choices.get_child(0).get_global_rect().get_center())
    verify(p.cover_source=="visual" and p.pending_photo==null and p.source_art_id==0,"return to the sound visual without leaving stale credit")
    await click(picker._tiles[7].get_global_rect().get_center())
    verify(p.source_art_id==36721,"original museum IDs remain selectable")
    await click(picker.get_node("PrevPrints").get_global_rect().get_center())
    await click(picker._tiles[0].get_global_rect().get_center())
    verify(p.source_art_id==20000001 and picker.caption.text.contains("Composition 8" if locale=="en" else "构成八号"),"Composition 8 is first")
    await click(picker.framing.get_global_rect().get_center())
    verify(picker.slider.visible and not picker.whole_art,"crop mode exposes the adjuster")
    await drag(picker.PROOF.get_center(),picker.PROOF.get_center()+Vector2(50,0))
    var moved:float=picker.slider.value
    verify(moved<.49 and picker.proof.crop.size.x<picker.proof.picture.get_width(),"move the crop without shrinking a circle")
    await shot("04-detail")
    await click(picker._tiles[1].get_global_rect().get_center())
    await click(picker._tiles[0].get_global_rect().get_center())
    verify(not picker.whole_art and is_equal_approx(picker.slider.value,moved),"per-print crop remembered")
    await click(picker.framing.get_global_rect().get_center())
    verify(picker.whole_art and picker.proof.crop.size==picker.proof.picture.get_size(),"restore both edges")
    await shot("04-cover")
    await click(p.next_button.get_global_rect().get_center())
    var deadline:=Time.get_ticks_msec()+10000
    while p.step==1 and Time.get_ticks_msec()<deadline:await process_frame
    verify(p.step==2 and p.texture!=null,"cover is printed from the selected frame")
    await click(p.change_button.get_global_rect().get_center())
    verify(p.step==1 and p.source_art_id==20000001 and picker.whole_art,"return from printer preserves artwork and title")
    await click(p.next_button.get_global_rect().get_center())
    await wait(.25)
    for stage in range(2,11):
        if p.step!=stage:break
        if stage==10:
            verify(not p.helper.get_global_rect().intersects(p.source_rect()),"help leaves the whole jacket available for dragging")
            verify(p.source_rect().size.x>=480 and p.target_rect().size.x>=560,"the final drop uses a large jacket and full rack")
        await shot("press-%02d"%stage)
        if stage==2:await click(p.PRINT_BUTTON.get_center())
        elif stage==4:
            var grip:Vector2=p._grab_area().get_center()
            await drag(grip,grip+Vector2(0,35),.75)
            verify(p.step==4 and not p.holding,"a partial lever pull does not press a record")
            await drag(grip,grip+Vector2(0,130),.75)
        else:
            var source:Vector2=p.source_rect().get_center()
            if stage==5:source+=Vector2(164,0)
            if stage==3:
                await drag(source,source+Vector2(45,0))
                await wait(.35)
                verify(p.step==3 and not p.dragging and not p.returning,"a missed label placement returns without advancing")
            var allowance:=Vector2(36,83) if stage in [5,7] else (Vector2(-62,30) if stage==6 else Vector2.ZERO)
            await drag(source,p.target_rect().get_center()+(source-p.source_rect().get_center())+allowance)
            if stage in [5,6,7,10]:await shot("insertion-%02d"%stage)
        deadline=Time.get_ticks_msec()+12000
        while p.step==stage and p.locked and Time.get_ticks_msec()<deadline:await process_frame
        verify(p.step==stage+1,"physical stage "+str(stage)+" completes once")
    verify(p.step==11 and studio.library.list_records().size()==1,"exactly one playable record is shelved")
    await wait(.6)
    await shot("05-finished-record")
    await click(p.Artwork.FINISHED.get_center())
    verify(studio.player.playing,"the finished jacket plays the master")
    await click(p.replay.get_global_rect().get_center())
    verify(not studio.player.playing,"stop the master without leaving the enlarged result")
    var records=studio.library.list_records()
    verify(records.size()==1 and records[0].title==chosen and records[0].spine_title==chosen,"shelf and spine use the player title")
    if not records.is_empty():
        verify(AudioStreamWAV.load_from_file(records[0].final_audio_path)!=null and FileAccess.file_exists(records[0].cover_path),"saved record includes actual audio and jacket art")
    await p.advance();verify(studio.press==null and studio.mixer.visible,"return restores the unchanged sound desk")
    studio.open_shelf();await wait();await shot("06-record-shelf")
    var sleeve:=studio.drawer.find_child("RecordSleeve",true,false) as Button
    if sleeve==null:
        for candidate in studio.drawer.find_children("*","BaseButton",true,false):
            if candidate.name.begins_with("RecordSleeve"):sleeve=candidate;break
    verify(sleeve!=null,"the shelf offers the saved record")
    if sleeve!=null:
        await click(sleeve.get_global_rect().get_center())
        verify(studio.player.playing,"the shelved record can really be heard")
        await click(sleeve.get_global_rect().get_center())
        verify(not studio.player.playing,"clicking the same sleeve stops playback")
    var money:int=studio.library.money()
    var master_hash:=FileAccess.get_sha256(records[0].final_audio_path)
    var cover_hash:=FileAccess.get_sha256(records[0].cover_path)
    var change=studio.drawer.find_child("ReviseSleeve",true,false)
    await click(change.get_global_rect().get_center())
    var revision=studio.press
    verify(revision.step==1 and revision.source_art_id==20000001 and revision.picker.whole_art,"shelf opens the stored print in the cover editor")
    await write_title(revision.picker.title_line,"  "+renamed+"  ")
    await shot("06-rename-proof")
    await click(revision.next_button.get_global_rect().get_center())
    await wait(.35)
    var disk=preload("res://scripts/town_sound/network/LocalRecordLibrary.gd").new()
    disk.root_path=studio.library.root_path
    var persisted=disk.list_records()
    verify(persisted.size()==1 and persisted[0].record_id==records[0].record_id and persisted[0].title==renamed and persisted[0].spine_title==renamed,"renamed record survives a fresh library read")
    verify(disk.money()==money and FileAccess.get_sha256(persisted[0].final_audio_path)==master_hash,"renaming preserves payment and master")
    var front:=Image.load_from_file(records[0].cover_path)
    var after:=Image.load_from_file(persisted[0].cover_path)
    verify(front.get_region(Rect2i(0,0,512,418)).get_data()==after.get_region(Rect2i(0,0,512,418)).get_data() and FileAccess.get_sha256(persisted[0].cover_path)!=cover_hash,"rename reprints lettering but preserves the artwork")
    verify(studio.drawer.find_child("SleeveTitle",true,false).text==renamed,"player-selected title appears on shelf")
    await shot("06-renamed")
    await click(studio.drawer.find_child("ReviseSleeve",true,false).get_global_rect().get_center())
    revision=studio.press
    verify(revision.picker.title_line.text==renamed,"renamed jacket can be edited again")
    await write_title(revision.picker.title_line,"discard")
    studio.step_back()
    await wait(.25)
    verify(disk.list_records()[0].title==renamed,"cancel discards an uncommitted rename")
    await click(studio.drawer.find_child("ReviseSleeve",true,false).get_global_rect().get_center())
    revision=studio.press
    await click(revision.picker.framing.get_global_rect().get_center())
    await click(revision.next_button.get_global_rect().get_center())
    await wait(.4)
    var cropped=studio.library.list_records()
    verify(cropped.size()==1 and not cropped[0].whole_art and cropped[0].source_art_id==20000001 and FileAccess.get_sha256(cropped[0].cover_path)!=cover_hash,"saved crop updates the jacket")
    await click(studio.drawer.find_child("ReviseSleeve",true,false).get_global_rect().get_center())
    revision=studio.press
    verify(not revision.picker.whole_art and is_equal_approx(revision.picker.slider.value,moved),"saved crop reopens in the same position")
    await click(revision.picker.choices.get_child(1).get_global_rect().get_center())
    item=studio.drawer.find_child("CoverPhoto_0",true,false)
    await click(item.get_global_rect().get_center())
    await click(revision.next_button.get_global_rect().get_center())
    await wait(.4)
    var reload=studio.library.list_records()
    verify(reload.size()==1 and reload[0].record_id==records[0].record_id and studio.library.money()==money,"new jacket does not issue another payment or record")
    verify(reload[0].cover_source=="photo" and reload[0].source_photo_id==file and FileAccess.get_sha256(reload[0].cover_path)!=cover_hash,"new photograph persists in the library")
    verify(FileAccess.get_sha256(reload[0].final_audio_path)==master_hash,"replacing a sleeve leaves the audio byte-identical")
    verify(reload[0].title==renamed and reload[0].spine_title==renamed,"switching from museum print to photo does not overwrite the name")
    await shot("07-replaced")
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
