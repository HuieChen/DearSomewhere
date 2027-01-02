extends "res://tests/five_day_playthrough.gd"
## Use a clean, isolated user:// only. All four interactions go through
## viewport input, starting each from its production object.
func run()->void:
    if not OS.get_user_data_dir().replace("\\","/").contains("/isolated/"):
        push_error("Use isolated APPDATA")
        quit(2)
        return
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if en else "zh"
    host.core.save_path="user://qa/deep-core.json"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/post.json"
    j.new_journey()
    j.state.intro_seen=true
    j.state.briefings={"1":true}
    var story:Dictionary=j.event("mayor")
    for dep in story.get("after",[]):
        j.state.events[dep].step=j.event(dep).steps.size()
        j.state.events[dep].done=true
    j.state.events.mayor.collected=true
    j.state.selected="mayor"
    host._post_office_room(1)
    var paper=preload("res://scripts/campaign/campaign_paper.gd").new()
    host.modal=paper
    host.add_child(paper)
    paper.size=Vector2(1600,900)
    paper.configure(host.campaign,story.steps[0])
    await settle(.42)
    if node("SealedAddressWork"):
        verify(node("PostalAlbumTab")==null,"dust before references")
        await solve_address()
    await settle(.42)
    await shot("desk")
    var before:=JSON.stringify(paper.answer)
    if not await click("PostalAlbumTab"):quit(1);return
    var album=node("ReadingAlbum")
    if not verify(is_instance_valid(album),"album opens beside mail"):quit(1);return
    for n in 3:
        verify(album.index==n and not album.reverse,"front before answer")
        verify(album.original.texture.atlas.get_width()==1400,"original file loaded")
        await click("Pencil2")
        verify(album.guesses[n]==2,"allow missing evidence")
        var note:=node("PostalObservation") as Label
        verify(note.size.y<=171 and note.get_line_count()==note.get_visible_line_count(),"all annotation lines visible")
        await shot("front%d"%n)
        await click("ZoomOriginal")
        var left:float=album.original.position.x
        await key(KEY_RIGHT)
        verify(album.enlarged and album.original.position.x<left,"zoom + keyboard pan")
        await click("TurnOriginal")
        verify(album.reverse and not album.enlarged,"turn to clerk entry")
        await shot("back%d"%n)
        if n<2:await click("NextLetter")
    await key(KEY_ESCAPE)
    if not verify(is_instance_valid(paper) and paper.surface.visible and node("ReadingAlbum")==null,"cancel only closes the album"):quit(1);return
    verify(before==JSON.stringify(paper.answer),"browsing cannot inspect the player's mail")
    await click("PostalAlbumTab")
    verify(node("ReadingAlbum").index==2 and node("ReadingAlbum").guesses[2]==2,"within-visit pencil memory")
    await click("PutAlbumAway")
    # Verify the optional separate form on the actual day-three envelope.
    host._close()
    j.state.day=3
    j.state.briefings["3"]=true
    j.state.selected="war_letter"
    j.state.events.war_letter.collected=true
    host._post_office_room(1)
    paper=preload("res://scripts/campaign/campaign_paper.gd").new()
    host.modal=paper
    host.add_child(paper)
    paper.size=Vector2(1600,900)
    paper.configure(host.campaign,j.event("war_letter").steps[0])
    await settle(.35)
    if not await click("PostalAlbumTab"):quit(1);return
    await click("NextLetter")
    var form:=node("PracticeMessage") as TextEdit
    if not verify(is_instance_valid(form),"wartime note is optional only here"):quit(1);return
    form.insert_text_at_caret("One two. ".repeat(12)+"夏天")
    await process_frame
    verify(node("MessageLength").text.begins_with("26 / 25"),"counting never truncates")
    await shot("short-message")
    await click("EraseMessage")
    verify(form.text.is_empty(),"clear local scratch message")
    await click("BackToAlbum")
    await click("PutAlbumAway")
    host._close()
    var shop=preload("res://scripts/bookshop/desk.gd").new()
    shop.en=en
    host.modal=shop
    host.add_child(shop)
    shop.size=Vector2(1600,900)
    shop.inspect("090")
    await settle(.32)
    await shot("volume")
    if not await click("AliceSlip"):quit(1);return
    await shot("dedication")
    await click("Summer")
    var mark:String=shop.route.key
    var imprint:String=shop.sketch.design.inscription
    await click("Toolpaper")
    var stock:int=shop.sketch.design.paper
    await click("Flip")
    await click("Undo")
    verify(stock!=int(shop.sketch.design.paper),"turn preserves undo")
    await click("Redo")
    verify(stock==int(shop.sketch.design.paper),"undo across faces is reversible")
    await shot("credit")
    await click("LiftSlip")
    verify(not shop.sketch.design.has("inscription"),"detach slip")
    await click("Undo")
    await click("Flip")
    await shot("bookmark")
    await click("Finish")
    var profile=preload("res://scripts/bookshop/profile.gd").new()
    verify(profile.data.bookmarks[mark].design.inscription==imprint and not profile.data.bookmarks[mark].draft,"final design on disk")
    host._close()
    var sheet:=preload("res://scripts/ui/paper_ui.gd").paper_leaf(host,Rect2(461,285,678,259))
    host.modal=sheet
    var tape=preload("res://scripts/campaign/story_recording.gd").new()
    sheet.add_child(tape)
    tape.position=Vector2(32,47)
    tape.size=Vector2(600,158)
    tape.configure_copy(host.sound,"en" if en else "zh","Rae","Guitar")
    await click("RecordingProgress")
    verify(not tape.player.playing and tape.paused_at>10 and tape.paused_at<12,"silent seek")
    await click("ListenToggle")
    await settle(.45)
    verify(tape.player.playing and tape.progress.value>11,"play from selected mark")
    await click("ListenToggle")
    await settle(.2)
    verify(not tape.player.playing,"pause")
    await shot("voice")
    await tape.silence()
    host._close()
    var deck=preload("res://scripts/town_sound/record_shop/postal_studio.gd").new()
    host.modal=deck
    deck.locale="en" if en else "zh"
    host.add_child(deck)
    await settle(.4)
    verify(deck.beat_tab.get_global_rect().end.y<deck.timeline.get_global_rect().position.y,"the rhythm tool clears the timeline")
    await shot("cut")
    await click("OpenBeatSlip")
    var slip=deck.drawer
    verify(slip.place.disabled and slip.listen.disabled and slip.undo.disabled,"empty draft offers sound sources, no phantom actions")
    verify(slip.samples[0].id=="shop_wind" and slip.samples[1].id=="shop_fire","independent reels")
    for sample in slip.samples:
        var peaks:PackedFloat32Array=slip._cuts[sample.id].peaks
        verify(peaks.size()==76 and peaks.has(1.) and peaks[0]!=peaks[35],"PCM peaks, not placeholders")
    await shot("reels")
    await click("HearReel1")
    verify(slip.selected==2 and deck.player.stream==slip._cuts["shop_fire"].wav,"audition a real short fire cut")
    await click("Beat0")
    await slide_on_desk(node("HearReel0").get_global_rect().get_center(),node("Beat2").get_global_rect().get_center())
    verify(slip.beats==[2,0,1,0,0,0,0,0],"one sound from a tap and another from dragging")
    await slide_on_desk(node("Beat2").get_global_rect().get_center(),node("Beat0").get_global_rect().get_center())
    verify(slip.beats==[1,0,2,0,0,0,0,0],"switch two paper cuts")
    await slide_on_desk(node("Beat0").get_global_rect().get_center(),Vector2(78,621))
    verify(slip.beats==[1,0,2,0,0,0,0,0],"a drop outside the tape leaves it unchanged")
    var source:OptionButton=node("ReelSource0")
    source.select(1)
    source.item_selected.emit(1)
    verify(slip.samples[0].id=="shop_water" and slip.samples[1].id=="shop_fire" and slip.beats[0]==1,"replace the first recording without moving either cut")
    await click("UndoBeat")
    verify(source.selected==0 and slip.samples[0].id=="shop_wind","undo restores both the selector and the sound")
    await click("HearReel1")
    await click("Beat0")
    verify(slip.beats[0]==2,"the other reel replaces a piece")
    await click("UndoBeat")
    verify(slip.beats[0]==1 and slip.selected==2,"undo restores the overwritten piece and keeps the selected reel")
    await click("Beat2")
    verify(slip.beats[2]==0,"lifting a cut leaves a rest")
    await click("UndoBeat")
    node("Beat0").grab_focus()
    await key(KEY_DELETE)
    verify(slip.beats[0]==0,"keyboard removes a cut")
    await click("UndoBeat")
    await click("HearBeats")
    await settle(.4)
    verify(deck.player.playing and absf(deck.player.stream.get_length()-4.0)<.001 and slip.cursor.visible and slip.cursor.position.x>160,"preview includes rests, head is visible")
    var audio:PackedByteArray=deck.player.stream.data
    verify(audio.slice(0,slip._cuts["shop_wind"].wav.data.size())==slip._cuts["shop_wind"].wav.data,"same first cut")
    verify(audio.slice(22050,44100).count(0)==22050,"literal silence between cuts")
    verify(slip.note.get_line_count()==1 and slip.note.get_theme_font("font").get_string_size(slip.note.text,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x<slip.note.size.x,"caption fits")
    await shot("beats")
    await click("LeaveBeats")
    verify(deck.model.clips.is_empty() and not deck.player.playing and deck.undo_stack.is_empty() and deck.timeline.playhead==0 and deck.samples.selected==0,"cancel silent, no changes")
    await click("OpenBeatSlip")
    slip=deck.drawer
    await click("Beat1")
    await click("Beat6")
    await click("HearReel1")
    await click("Beat3")
    var target:OptionButton=node("BeatTrack")
    target.select(2)
    target.item_selected.emit(2)
    verify(deck.track.selected==0 and "3" in slip.place.text,"destination is shown, but not yet applied")
    await click("HearBeats")
    var heard:PackedByteArray=deck.player.stream.data
    await shot("pattern")
    await click("HearBeats")
    verify(not deck.player.playing and not slip.cursor.visible,"stopping retracts the head")
    await click("AddBeats")
    if not verify(deck.model.clips.size()==3 and deck.model.clips[0].start==.5 and deck.model.clips[1].start==1.5 and deck.model.clips[2].start==3,"clock and rests"):quit(1);return
    verify(deck.track.selected==2 and deck.timeline.active_track==2 and deck.timeline.playhead==4 and deck.undo_stack.size()==1,"one insertion at the chosen tape")
    for clip in deck.model.clips:
        verify(clip.track==2 and clip.source_start>=0 and absf(clip.source_end-clip.source_start-.41)<.001,"actual clip bounds and selected tape")
    verify(deck.model.clips[1].sample_id=="shop_fire" and deck.model.clips[0].sample_id=="shop_wind","both recordings survive placement")
    var rendered=deck.model.mix()
    if not verify(rendered!=null,"render committed tape"):quit(1);return
    var written:PackedByteArray=rendered.data
    if not verify(written.size()==heard.size(),"final half-beat of silence remains in the mix"):quit(1);return
    var delta_pcm:=0
    for pos in range(0,written.size(),2):
        delta_pcm=maxi(delta_pcm,absi(heard.decode_s16(pos)-written.decode_s16(pos)))
    verify(delta_pcm<=1,"same mix within one PCM quantization step")
    await shot("placed")
    var saved_bytes:=FileAccess.get_file_as_bytes(deck.model.project_path)
    await click("OpenBeatSlip")
    await click("Beat6")
    await click("LeaveBeats")
    verify(deck.model.clips.size()==3 and deck.timeline.playhead==4 and saved_bytes==FileAccess.get_file_as_bytes(deck.model.project_path),"a later cancelled edit leaves the previous take intact")
    await click("UndoRecordEdit")
    verify(deck.model.clips.is_empty(),"one undo removes one phrase")
    await click("RedoRecordEdit")
    verify(deck.model.clips.size()==3 and deck.save_game(),"redo and save")
    var loaded=preload("res://scripts/town_sound/studio/Arrangement.gd").new()
    loaded.project_path=deck.model.project_path
    verify(loaded.load_project() and loaded.clips.size()==3 and loaded.length()==4.0,"edits and final rest survive reload")
    verify(loaded.split(2,3.2) and is_equal_approx(loaded.length(),4.0) and not loaded.clips[2].has("beat_span"),"only the right piece carries the remaining rest")
    host._close()
    await retire_fixture()
    print("DEEP_READING ",checks," ",errors)
    quit(0 if errors.is_empty() else 1)
