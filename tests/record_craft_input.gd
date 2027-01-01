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
func pointer_button(at:Vector2,down:bool,button:=MOUSE_BUTTON_LEFT):
    var event:=InputEventMouseButton.new()
    event.position=at;event.global_position=at
    event.button_index=button;event.pressed=down
    root.push_input(event,true)

func overlapping_tapes():
    var timeline=studio.timeline
    var transform:Transform2D=timeline.get_global_transform()
    var lower:Rect2=timeline.clip_rect(studio.model.clips[0])
    var upper:Rect2=timeline.clip_rect(studio.model.clips[1])
    var grab:Vector2=transform*lower.get_center()
    var delta:=Vector2(0,66)
    var initial:Dictionary=studio._snapshot()
    var revision:int=studio._revision
    await move(grab,false)
    # No mouse motion or process frame between the press and release.
    pointer_button(grab,true)
    pointer_button(grab+delta,false)
    await process_frame
    verify(studio.model.clips[0].track==1 and studio._revision==revision+1,"release-only drag moves the strip and saves once")
    var overlap:Vector2=transform*Rect2(lower.position+delta,lower.size).intersection(upper).get_center()
    await move(overlap,false)
    verify(timeline.hovered_clip==0 and timeline.selected==0,"the selected older tape remains on top of a later overlapping tape")
    await shot("02-overlap")
    await click(overlap)
    verify(timeline.selected==0 and studio._revision==revision+1,"a click on the overlap picks the visible strip without writing")
    var handle:Vector2=transform*(lower.position+delta+Vector2(2,27))
    await move(handle,false)
    verify(timeline.hovered_clip==0 and timeline.mouse_default_cursor_shape==Control.CURSOR_HSIZE,"the visible handle owns the trim cursor")
    var before:Dictionary=studio._snapshot()
    pointer_button(handle,true)
    await move(handle+Vector2(24,0),true)
    verify(timeline.drag_mode=="left" and studio.model.clips[0].start>0,"drag trims the selected tape above the overlap")
    pointer_button(handle,true,MOUSE_BUTTON_RIGHT)
    pointer_button(handle,false,MOUSE_BUTTON_RIGHT)
    pointer_button(handle+Vector2(24,0),false)
    await process_frame
    verify(timeline.drag_mode.is_empty() and before==studio._snapshot() and studio._revision==revision+1,"cancel restores the original strip and ignores the stale release")
    studio.undo_edit()
    verify(initial==studio._snapshot() and not studio.redo_stack.is_empty(),"one undo reverses the whole fast drag and keeps redo after a cancelled trim")

func pixel_at(frame:Image,at:Vector2)->Color:
    var point:=Vector2i(at*Vector2(frame.get_size())/Vector2(1600,900))
    return frame.get_pixelv(point)

func insert_sleeve(p,stage:int,source:Vector2,allowance:Vector2):
    var start:Vector2=p.source_rect().get_center()
    var grip:=source-start
    var lip:Vector2=p.target_rect().get_center()
    var entry:Vector2=p.object_offset()+p.entry_point()*p.object_scale()
    var bounds:=Rect2(entry-p.source_rect().size*.5,p.source_rect().size)
    verify(Rect2(0,0,1600,900).encloses(bounds),"entire item fits outside the opening at step "+str(stage))
    var outside:float=bounds.position.x-lip.x if stage==6 else lip.y-bounds.end.y
    verify(outside>0 and outside<5 and p._on_target(entry),"the leading edge can be released at the real mouth "+str(stage))
    if stage==6:
        var paper:Image=root.get_texture().get_image()
        var label_ink:=pixel_at(paper,start+Vector2(22,0)*p.object_scale())
        var face:=pixel_at(paper,start+Vector2(67,0)*p.object_scale())
        verify(label_ink.r>label_ink.g+.12 and face.g>label_ink.g+.20,"the paper covers the grooves and the die cut exposes the centre label")
    var miss:Vector2=lip+Vector2(0,-168) if stage==6 else Vector2(lip.x,start.y)
    await move(source,false)
    pointer_button(source,true)
    await move(miss+grip,true)
    verify(p.dragging and not p.contact and not p.behind_lip(),"crossing a closed side stays in front "+str(stage))
    pointer_button(miss+grip,false)
    await wait(.32)
    verify(p.step==stage and not p.dragging and not p.returning,"a closed seam rejects the drop "+str(stage))
    var release:=lip+allowance+grip
    await move(source,false)
    pointer_button(source,true)
    await move(release,true)
    verify(p.dragging and p.contact and not p.behind_lip() and p.drag_position.distance_to(release-grip)<.5,"hovering over the opening never snaps or hides the held item "+str(stage))
    await shot("held-%02d"%stage)
    if stage==5:
        pointer_button(release,true,MOUSE_BUTTON_RIGHT)
        pointer_button(release,false,MOUSE_BUTTON_RIGHT)
        pointer_button(release,false)
        await wait(.32)
        verify(p.step==5 and not p.locked and not p.contact and not p.dragging and not p.returning,"cancelling at a valid lip returns the disc")
        await move(source,false)
        pointer_button(source,true)
        await move(release,true)
        await move(release,false)
        pointer_button(release,false)
        await wait(.32)
        verify(not p.dragging and not p.locked and p.step==5 and not p.returning,"missing the release at the mouth does not insert a disc")
        await move(source,false)
        pointer_button(source,true)
    pointer_button(release,false)
    verify(p.locked and p.action_origin.distance_to(release-grip)<.5 and not p.behind_lip(),"alignment starts from the exact release even without motion "+str(stage))
    var lining:Image
    var midway:Image
    var last_depth:=-1.0
    var continuous:=true
    var until:=Time.get_ticks_msec()+3500
    while p.locked and p.step==stage and Time.get_ticks_msec()<until:
        await RenderingServer.frame_post_draw
        if p.step!=stage:break
        if not p.behind_lip():
            if lining==null and p.progress>p.align_until*.35:lining=root.get_texture().get_image()
            continue
        var point:Vector2=p.packing_position()
        var depth:float=p.entry_point().x-point.x if stage==6 else point.y-p.entry_point().y
        var cross:float=absf(point.y-505) if stage==6 else absf(point.x-695)
        continuous=continuous and cross<.1 and depth>=last_depth-.01
        last_depth=depth
        if midway==null and depth>=84 and depth<205:midway=root.get_texture().get_image()
    verify(lining!=null and midway!=null and continuous,"alignment precedes a straight, progressive insertion "+str(stage))
    if lining!=null:lining.save_png(out+"/align-%02d.png"%stage)
    if midway!=null:midway.save_png(out+"/insertion-%02d.png"%stage)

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
    root.unfocusable=true;root.size=Vector2i(960,540) if locale=="en" else Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    if not OS.get_user_data_dir().contains("workshop-qa"):
        push_error("Use isolated workshop-qa userdata");quit(2);return
    if "--record-guard-only" in OS.get_cmdline_user_args():
        await check_project_guard()
        FileAccess.open(out+"/result.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"errors":errors,"language":locale},"  "))
        print("RECORD_GUARD checks=",checks," errors=",errors)
        quit(0 if errors.is_empty() else 1)
        return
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
    await overlapping_tapes()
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
    var note:="这段风声，是在邮局门口录的。" if locale=="zh" else "For the wind outside the post office."
    await write_title(p.artist_input,"Anne")
    await write_title(p.note_input,note)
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
    await check_proof_return(p,chosen,note)
    if not is_instance_valid(studio.press):quit(1);return
    var first_crop:float=picker.slider.value
    studio.step_back()
    studio.step_back()
    await reenter_shop(2)
    await studio.begin_press()
    p=studio.press
    if not is_instance_valid(p):verify(false,"day two reopens the project");quit(1);return
    picker=p.picker
    verify(p.title_input.text==chosen and p.artist_input.text=="Anne" and p.note_input.text==note,"day two restores all three fields from the same tape, not the shelf")
    await click(p.next_button.get_global_rect().get_center())
    verify(p.step==1 and p.source_photo_id==file and is_equal_approx(picker.slider.value,first_crop),"the camera photograph and exact crop survive leaving the shop")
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
    var accepted:Image=p.cover
    var accepted_crops:Dictionary=picker._memo.duplicate()
    var accepted_frames:Dictionary=picker._whole.duplicate()
    await click(picker._tiles[1].get_global_rect().get_center())
    await click(picker.framing.get_global_rect().get_center())
    await write_title(picker.title_line,renamed)
    await click(picker.get_node("NextPrints").get_global_rect().get_center())
    studio.step_back()
    await wait(.1)
    if not is_instance_valid(studio.press):verify(false,"cancel a replacement without leaving the printer");quit(1);return
    verify(p.step==2 and p.cover==accepted and p.source_art_id==20000001 and p.get_meta("album_record").title==chosen,"cancelling a different jacket restores both the accepted print and its label")
    verify(picker._memo==accepted_crops and picker._whole==accepted_frames,"cancel also discards the provisional framing of other prints")
    verify(not picker.visible and p.change_button.visible and not p.next_button.visible and studio.library.list_records().is_empty(),"cancel at printer neither shelves nor pays")
    await click(p.change_button.get_global_rect().get_center())
    verify(picker.page==0 and picker.title_line.text==chosen and picker.whole_art and is_equal_approx(picker.slider.value,moved),"return to the accepted page, artwork, hidden crop and name")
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
            if stage==5:source+=Vector2(140,0)
            if stage==6:source+=Vector2(54,-74)
            if stage==7:source+=Vector2(-68,60)
            if stage==3:
                await drag(source,source+Vector2(45,0))
                await wait(.35)
                verify(p.step==3 and not p.dragging and not p.returning,"a missed label placement returns without advancing")
            var allowance:=Vector2(36,83) if stage in [5,7] else (Vector2(-62,30) if stage==6 else Vector2.ZERO)
            if stage in [5,6,7]:
                await insert_sleeve(p,stage,source,allowance)
            else:
                await drag(source,p.target_rect().get_center()+(source-p.source_rect().get_center())+allowance)
                if stage==10:await shot("insertion-10")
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
    await reenter_shop(3)
    await studio.begin_press()
    var unfinished=studio.press
    if not is_instance_valid(unfinished):verify(false,"start another pressing");quit(1);return
    verify(unfinished.title_input.text.is_empty() and unfinished.artist_input.text.is_empty() and unfinished.note_input.text.is_empty(),"shelving clears the draft even after re-entry")
    await write_title(unfinished.title_input,chosen)
    await write_title(unfinished.artist_input,"Rae")
    await write_title(unfinished.note_input,"B-side")
    await click(unfinished.next_button.get_global_rect().get_center())
    await click(unfinished.picker._tiles[1].get_global_rect().get_center())
    studio.step_back()
    studio.step_back()
    var draft:Dictionary=studio.model.sleeve_draft.duplicate(true)
    verify(draft.get("artist")=="Rae" and draft.get("frame",{}).get("source_art_id")==20000002,"another record with the same name has its own signature and print")
    studio.open_shelf();await wait();await shot("06-record-shelf")
    var sleeve:=studio.drawer.find_child("RecordSleeve",true,false) as Button
    if sleeve==null:
        for candidate in studio.drawer.find_children("*","BaseButton",true,false):
            if candidate.name.begins_with("RecordSleeve"):sleeve=candidate;break
    verify(sleeve!=null,"the shelf offers the saved record")
    if sleeve!=null:
        await move(sleeve.get_global_rect().get_center(),false)
        verify(studio.shelf_status.visible and studio.shelf_status.text==note and sleeve.accessibility_description==note,"the player's note can be read on the shelf without starting playback")
        await shot("06-sleeve-note")
        await click(sleeve.get_global_rect().get_center())
        verify(studio.player.playing and studio.shelf_status.text.contains(chosen),"playing feedback takes over from the handwritten note")
        await click(sleeve.get_global_rect().get_center())
        verify(not studio.player.playing,"clicking the same sleeve stops playback")
    var money:int=studio.library.money()
    var master_hash:=FileAccess.get_sha256(records[0].final_audio_path)
    var cover_hash:=FileAccess.get_sha256(records[0].cover_path)
    var change=studio.drawer.find_child("ReviseSleeve",true,false)
    await click(change.get_global_rect().get_center())
    var revision=studio.press
    verify(revision.step==1 and revision.source_art_id==20000001 and revision.picker.whole_art,"shelf opens the stored print in the cover editor")
    verify(revision.picker.proof.artist=="Anne" and revision.note_input.text==note,"the same-titled draft cannot supply a saved jacket's byline or note")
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
    verify(studio.model.sleeve_draft==draft,"cancel on the shelf cannot overwrite the unfinished mix")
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
    var updated_sleeve:=studio.drawer.find_child("RecordSleeve",true,false) as Button
    updated_sleeve.grab_focus()
    await process_frame
    verify(reload[0].one_line_note==note and studio.shelf_status.text==note,"keyboard focus rereads the saved note after renaming and replacing the photo")
    await shot("07-replaced")
    verify(reload[0].artist=="Anne" and reload[0].spine_artist=="Anne" and studio.model.sleeve_draft==draft,"changing the picture preserves both signatures")
    check_old_proof(disk,persisted[0],reload[0])
    # Real library entries, only inside workshop-qa. Preserve the original jacket.
    studio.close_drawer()
    var shelf_root:String=studio.library.root_path
    studio.library.root_path="user://qa/shelf-pair"
    var names:=[chosen,renamed,"天刚亮的时候，最后一班船才回到堤岸" if locale=="zh" else "The Last Boat Came Back Just Before Dawn"]
    for i in names.size():
        var dir:String=studio.library.root_path.path_join(str(i))
        DirAccess.make_dir_recursive_absolute(dir)
        var copy:Dictionary=reload[0].duplicate()
        copy.title=names[i]
        copy.record_id=str(i)
        if i==0:copy.erase("one_line_note")
        if i==1:copy.one_line_note=("海" if locale=="zh" else "W").repeat(160)
        copy.cover_file="cover.png"
        copy.created_by="test"
        var sleeve_bytes:PackedByteArray=FileAccess.get_file_as_bytes(records[0].cover_path if i==0 else copy.cover_path)
        FileAccess.open(dir+"/cover.png",FileAccess.WRITE).store_buffer(sleeve_bytes)
        FileAccess.open(dir+"/record.json",FileAccess.WRITE).store_string(JSON.stringify(copy))
        if i==0:continue
        studio.open_shelf()
        await wait(.4)
        var tags:Array=studio.drawer.find_children("SleeveTitle","Label",true,false)
        verify(tags.size()==i+1,"one live title per jacket")
        for tag:Label in tags:
            var cell=tag.get_parent().get_parent()
            var change_button=cell.get_node("ReviseSleeve")
            verify(tag.text in names and tag.get_theme_font_size("font_size")>=26 and tag.has_theme_stylebox_override("normal"),"title on its own light stock")
            verify(not tag.get_global_rect().intersects(change_button.get_global_rect()) and tag.get_global_rect().end.y<712,"name clears the edit action and the player")
        if i==1:
            tags[1].get_parent().grab_focus()
            await wait(.12)
            var note_label:Label=studio.shelf_status
            verify(note_label.text.length()==160 and note_label.get_line_count()<=3 and note_label.get_global_rect().end.y<792,"long sleeve note stays above the return button")
            tags[0].get_parent().grab_focus()
            await process_frame
            verify(not note_label.visible,"older records without notes clear the previous reading")
        await shot("08-shelf-"+str(i+1))
        studio.close_drawer()
    await check_later_sleeve(reload[0],chosen)
    studio.library.root_path=shelf_root
    studio.close_drawer()
    await check_draft_reentry(chosen,renamed,file)
    FileAccess.open(out+"/result.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"errors":errors,"language":locale},"  "))
    print("RECORD_CRAFT checks=",checks," errors=",errors)
    studio.queue_free();await process_frame;quit(0 if errors.is_empty() else 1)

func open_guard_desk():
    studio=Studio.new()
    studio.locale=locale
    root.add_child(studio)
    await process_frame

func exit_guard_desk(expected:bool):
    var host=load("res://modules/letter_office/workshop_host.gd").new()
    host.desk=studio
    var closed:Array[bool]=[]
    host.closed.connect(func():closed.append(true))
    host.request_close()
    verify(closed.size()==int(expected),"host closes only when no unsaved edit needs another try")
    host.free()
    if expected:
        studio.queue_free()
        await process_frame

func write_guard_bytes(path:String,bytes:PackedByteArray):
    var file:=FileAccess.open(path,FileAccess.WRITE)
    file.store_buffer(bytes)
    file.close()

func check_project_guard():
    # Run only in a fresh, isolated workshop-qa profile. Never replace existing test data.
    if DirAccess.dir_exists_absolute(Studio.SAVED) or FileAccess.file_exists(Studio.SAVED):
        verify(false,"use a fresh workshop-qa profile for the project guard")
        return
    var path:=Studio.SAVED+"/arrangement.json"
    var temp:=path+".tmp"
    await open_guard_desk()
    verify(not studio.model.local_read_failed and studio.model.error.is_empty(),"a missing tape opens a normal empty desk")
    await exit_guard_desk(true)
    verify(not FileAccess.file_exists(path) and not FileAccess.file_exists(temp),"a first visit without edits creates no blank file")
    verify(DirAccess.make_dir_recursive_absolute(path)==OK,"simulate an unreadable path in the QA directory")
    await open_guard_desk()
    verify(studio.model.local_read_failed and not studio.model.save_project(),"a directory at the tape path cannot be treated as a first visit")
    await exit_guard_desk(true)
    verify(DirAccess.rename_absolute(path,Studio.SAVED+"/kept-directory")==OK,"release the temporary directory without deleting it")
    await open_guard_desk()
    await click(studio.add_button.get_global_rect().get_center())
    await exit_guard_desk(true)
    if not FileAccess.file_exists(path):
        verify(false,"first edit creates the local tape")
        return
    var legacy:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
    legacy.erase("sleeve_draft")
    var old_bytes:PackedByteArray=("  "+JSON.stringify(legacy,"  ")+"\n").to_utf8_buffer()
    write_guard_bytes(path,old_bytes)
    await open_guard_desk()
    verify(studio.model.clips.size()==1 and studio.model.sleeve_draft.is_empty(),"a valid older tape loads without a sleeve field")
    await exit_guard_desk(true)
    verify(FileAccess.get_file_as_bytes(path)==old_bytes,"a visit without edits preserves the old file byte for byte")
    var broken:=legacy.duplicate(true)
    broken.gains=[1,1,1]
    var bad_track:=legacy.duplicate(true)
    bad_track.clips[0].track=8
    for bad:PackedByteArray in ["{broken".to_utf8_buffer(),PackedByteArray(),JSON.stringify(bad_track).to_utf8_buffer(),JSON.stringify(broken).to_utf8_buffer()]:
        write_guard_bytes(path,bad)
        await open_guard_desk()
        verify(studio.model.local_read_failed and not studio.gain_options.visible and not studio.mute_button.visible,"unreadable tape offers retry instead of editing")
        studio.edited()
        verify(not studio.model.save_project() and studio._revision==0,"automatic and direct writes both stop on read failure")
        await click(studio.add_button.get_global_rect().get_center())
        verify(studio.model.local_read_failed and studio.model.clips.is_empty(),"another failed read adds no sample")
        await exit_guard_desk(true)
        verify(FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path)==bad and not FileAccess.file_exists(temp),"bad bytes survive retries and a normal exit without temp writes")
    verify(DirAccess.make_dir_absolute(temp)==OK,"reserve a temp directory in the test profile")
    var marker:=temp+"/keep.txt"
    write_guard_bytes(marker,"keep".to_utf8_buffer())
    await open_guard_desk()
    await exit_guard_desk(true)
    verify(FileAccess.get_file_as_string(marker)=="keep" and FileAccess.get_file_as_bytes(path)==JSON.stringify(broken).to_utf8_buffer(),"neither a bad tape nor the occupied temp directory changes on exit")
    await open_guard_desk()
    write_guard_bytes(path,old_bytes)
    await click(studio.add_button.get_global_rect().get_center())
    verify(not studio.model.local_read_failed and studio.model.error.is_empty() and studio.model.clips.size()==1 and studio.gain_options.visible,"retry restores exactly the repaired tape and clears the read error")
    verify(studio.save_game() and FileAccess.get_file_as_bytes(path)==old_bytes,"successful retry does not rewrite the source")
    await click(studio.add_button.get_global_rect().get_center())
    await exit_guard_desk(false)
    verify(studio.model.clips.size()==2 and FileAccess.get_file_as_bytes(path)==old_bytes and FileAccess.get_file_as_string(marker)=="keep","a failed write keeps the edit in memory and both originals on disk")
    verify(DirAccess.rename_absolute(temp,Studio.SAVED+"/kept-temp")==OK,"free the test temp path without erasing its contents")
    await exit_guard_desk(true)
    await open_guard_desk()
    verify(studio.model.clips.size()==2,"saving again after the obstruction clears keeps both clips")
    await exit_guard_desk(true)
    legacy.clips=[]
    var empty:=JSON.stringify(legacy).to_utf8_buffer()
    write_guard_bytes(path,empty)
    await open_guard_desk()
    verify(not studio.model.local_read_failed and studio.model.clips.is_empty() and studio.mute_button.visible,"a valid empty arrangement stays editable")
    await exit_guard_desk(true)
    verify(FileAccess.get_file_as_bytes(path)==empty,"empty tape survives a normal visit")

func reenter_shop(next_day:int):
    verify(not studio.step_back() and studio.save_game(),"save on normal shop exit before day "+str(next_day))
    studio.queue_free()
    await process_frame
    studio=Studio.new()
    studio.locale=locale
    studio.day=next_day
    root.add_child(studio)
    await wait()

func check_old_proof(disk,earlier:Dictionary,current:Dictionary):
    var info:String=current.cover_path.get_base_dir().path_join("record.json")
    var before:=FileAccess.get_sha256(info)
    var jacket:=Image.load_from_file(current.cover_path)
    var replacement:=current.duplicate(true)
    replacement.title="Out of date"
    var wrong_artist:=current.duplicate(true)
    wrong_artist.artist="Rae"
    for stale:Dictionary in [earlier,wrong_artist]:
        verify(not disk.replace_cover(stale,jacket,replacement) and disk.last_error==disk.STALE_SLEEVE,"an older print or another byline cannot replace the current sleeve")
        verify(FileAccess.get_sha256(info)==before and FileAccess.file_exists(current.cover_path),"stale attempts never publish or remove the confirmed print")

func check_draft_reentry(chosen:String,renamed:String,file:String):
    await reenter_shop(4)
    var saved=studio.library.list_records()
    verify(saved.size()==1 and saved[0].artist=="Anne" and saved[0].title==renamed and saved[0].source_photo_id==file,"day four has the revised jacket with the original artist")
    await studio.begin_press()
    var draft=studio.press
    if not is_instance_valid(draft):verify(false,"return to the unfinished mix");return
    verify(draft.title_input.text==chosen and draft.artist_input.text=="Rae" and draft.note_input.text=="B-side","the separate unfinished label survives shelf edits and re-entry")
    await click(draft.next_button.get_global_rect().get_center())
    verify(draft.source_art_id==20000002 and draft.picker.proof.artist=="Rae","day four restores the draft artwork and byline")
    await click(draft.picker.choices.get_child(1).get_global_rect().get_center())
    await click(studio.drawer.find_child("CoverPhoto_0",true,false).get_global_rect().get_center())
    studio.step_back()
    draft.artist_input.clear()
    studio.step_back()
    await reenter_shop(5)
    studio.photo_directory="user://qa/missing-album"
    await studio.begin_press()
    var resumed=studio.press
    if not is_instance_valid(resumed):verify(false,"resume the photo draft");return
    verify(resumed.artist_input.text.is_empty() and resumed.title_input.text==chosen,"an intentionally blank signature stays blank")
    await click(resumed.next_button.get_global_rect().get_center())
    verify(not resumed.next_button.visible and resumed.picker.proof.picture==null and not resumed.picker.caption.text.is_empty(),"an unavailable draft photo never silently becomes a sound image")
    studio.step_back()
    studio.step_back()
    verify(studio.model.sleeve_draft.get("frame",{}).get("source_photo_id")==file,"backing out keeps the missing photo reference")
    studio.photo_directory="user://photos"
    await studio.begin_press()
    await click(studio.press.next_button.get_global_rect().get_center())
    verify(studio.press.source_photo_id==file and studio.press.next_button.visible,"restoring the album recovers the selected photo")
    studio.step_back()
    studio.step_back()
    var tape_count:int=studio.model.clips.size()
    for i in tape_count:
        studio.timeline.selected=0
        studio.remove_clip()
    verify(studio.model.sleeve_draft.is_empty(),"a new tape cannot inherit the previous draft")
    studio.undo_edit()
    verify(studio.model.sleeve_draft.get("title")==chosen and studio.model.sleeve_draft.get("artist")=="","undo recovers the latest draft with the previous tape")
    studio.redo_edit()
    verify(studio.model.sleeve_draft.is_empty() and studio.library.list_records()[0].artist=="Anne","redo removes only the draft")

func check_proof_return(p,chosen:String,note:String):
    var picker=p.picker
    var at:Vector2=picker.PROOF.get_center()
    await move(at,false)
    var start:float=picker.slider.value
    pointer_button(at,true)
    pointer_button(at+Vector2(32,0),false)
    await process_frame
    var shifted:float=picker.slider.value
    verify(shifted<start and not picker.positioning,"release without a motion frame still adjusts the photo")
    pointer_button(at,true)
    await move(at-Vector2(24,0),true)
    verify(picker.positioning and picker.slider.value>shifted,"begin a second crop")
    studio.step_back()
    pointer_button(at-Vector2(24,0),false)
    await process_frame
    verify(p.step==1 and not picker.positioning and is_equal_approx(picker.slider.value,shifted),"cancel only the drag and ignore its late release")
    await write_title(picker.title_line,chosen+"!")
    await click(picker.get_node("NextPrints").get_global_rect().get_center())
    studio.step_back()
    await wait(.1)
    if not is_instance_valid(studio.press):verify(false,"back from first proof keeps the mixed master");return
    verify(p.step==0 and p.title_input.has_focus() and p.title_input.text==chosen+"!" and p.artist_input.text=="Anne" and p.note_input.text==note,"back returns to the editable label with all player text")
    verify(p.artist_input.editable and p.note_input.editable and not picker.visible and studio.library.list_records().is_empty(),"returning from the proof does not save an unfinished record")
    await write_title(p.title_input,chosen)
    await click(p.next_button.get_global_rect().get_center())
    verify(p.step==1 and p.cover_source=="photo" and picker.page==1 and is_equal_approx(picker.slider.value,shifted) and picker.title_line.text==chosen,"reopened draft keeps its photo crop and browsing page")
    await click(picker.get_node("PrevPrints").get_global_rect().get_center())

func returned_sleeve(title:String)->Button:
    if not is_instance_valid(studio.drawer):return null
    var scroll:=studio.drawer.get_node("BrowseSleeves") as ScrollContainer
    var grid:=scroll.get_child(0)
    if grid.get_child_count()!=4:return null
    var cell:=grid.get_child(3) as Control
    var tag:=cell.find_child("SleeveTitle",true,false) as Label
    if tag==null or tag.text!=title:return null
    var revise:=cell.get_node("ReviseSleeve") as Button
    verify(revise.has_focus(),"focus returns to the edited sleeve")
    verify(scroll.scroll_vertical>0 and scroll.get_global_rect().grow(1).encloses(cell.get_global_rect()),"the complete second-row jacket and edit action are visible")
    return revise

func check_later_sleeve(source:Dictionary,after:String):
    # Both titles also occur on the first row. The photo only survives on the printed jacket.
    var before:=str(source.title)
    var meta:=source.duplicate(true)
    meta.erase("cover_file")
    meta.title=before
    meta.artist="  "+"A".repeat(42)+"  "
    meta.spine_artist=meta.artist
    meta.source_photo_id="missing-camera-print.png"
    var original:=Image.load_from_file(source.cover_path)
    var record:Dictionary=studio.library.save_record(meta,AudioStreamWAV.load_from_file(source.final_audio_path),original)
    if record.is_empty():verify(false,"create a second row in the isolated library");return
    var file:String=record.cover_path.get_base_dir().path_join("record.json")
    var first_hash:=FileAccess.get_sha256(file)
    var money:int=studio.library.money()
    studio.open_shelf()
    await wait()
    var scroll:=studio.drawer.get_node("BrowseSleeves") as ScrollContainer
    scroll.scroll_vertical=int(scroll.get_v_scroll_bar().max_value)
    await wait()
    var change:=scroll.get_child(0).get_child(3).get_node("ReviseSleeve") as Button
    await click(change.get_global_rect().get_center())
    if not is_instance_valid(studio.press):verify(false,"open the lower row");return
    var picker=studio.press.picker
    verify(picker.proof.artist==meta.artist,"an older signature is never trimmed or limited by today's new-record form")
    verify(picker.title_line.text==before and not picker.slider.visible and picker.caption.text.is_empty(),"a printed-only sleeve does not promise a draggable photograph")
    await write_title(picker.title_line,after)
    await click(picker._tiles[0].get_global_rect().get_center())
    studio.step_back()
    await wait()
    change=returned_sleeve(before)
    verify(FileAccess.get_sha256(file)==first_hash,"cancel discards both the typed title and the temporary artwork")
    if change==null:verify(false,"return to the original after cancelling");return
    await click(change.get_global_rect().get_center())
    await click(studio.press.next_button.get_global_rect().get_center())
    await wait()
    change=returned_sleeve(before)
    verify(FileAccess.get_sha256(file)==first_hash,"save with no changes does not replace the sleeve file")
    if change==null:verify(false,"return to the same jacket without changes");return
    await click(change.get_global_rect().get_center())
    await write_title(studio.press.picker.title_line,after)
    await click(studio.press.next_button.get_global_rect().get_center())
    await wait()
    change=returned_sleeve(after)
    if change==null:verify(false,"return to the renamed jacket");return
    var updated:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(file))
    var image:=Image.load_from_file(updated.cover_path)
    var panel:=Rect2i(0,0,512,418)
    verify(updated.artist==meta.artist and updated.spine_artist==meta.artist,"editing the sleeve preserves the legacy byline")
    verify(updated.record_id==record.record_id and updated.title==after and updated.spine_title==after and studio.library.money()==money,"the right record was renamed once")
    verify(image.get_region(panel).get_data()==original.get_region(panel).get_data(),"renaming after losing a photo keeps the original art")
    verify(image.get_data()!=original.get_data(),"the new title is printed below the preserved image")
    await shot("09-lower-row-return")
    # A live sound picture and its saved still share source IDs. Picking it anew must reprint.
    await click(change.get_global_rect().get_center())
    await click(studio.press.picker.choices.get_child(1).get_global_rect().get_center())
    studio.step_back()
    await wait()
    verify(studio.press.picker.title_line.text==after and studio.press.source_photo_id==meta.source_photo_id,"putting away the photo album keeps the edited jacket")
    await click(studio.press.picker.choices.get_child(0).get_global_rect().get_center())
    await click(studio.press.next_button.get_global_rect().get_center())
    await wait()
    change=returned_sleeve(after)
    if change==null:verify(false,"find the sound-image jacket");return
    var visual:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(file))
    await click(change.get_global_rect().get_center())
    verify(visual.cover_source=="visual" and studio.press.pending_photo!=null,"reopening the sound image starts from its printed frame")
    await click(studio.press.picker.choices.get_child(0).get_global_rect().get_center())
    await click(studio.press.next_button.get_global_rect().get_center())
    await wait()
    var refreshed:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(file))
    verify(refreshed.title==after and refreshed.cover_file!=visual.cover_file,"explicitly choosing a new sound frame commits even with identical source IDs")

func same_clips(left:Array,right:Array)->bool:
    if left.size()!=right.size():return false
    for i in left.size():
        for field in ["sample_id","name","loop"]:
            if left[i][field]!=right[i][field]:return false
        if int(left[i].track)!=int(right[i].track):return false
        for field in ["start","length","source_start","source_end","speed","volume","fade_in","fade_out","phase"]:
            if not is_equal_approx(float(left[i].get(field,0)),float(right[i].get(field,0))):return false
    return true
