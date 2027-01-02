extends "res://tests/five_day_playthrough.gd"
## Use a clean, isolated user:// only. All four interactions go through
## viewport input, starting each from its production object.
var album_sounds:Array[String]=[]

func album_cue(kind:String,sample:String)->void:
    if not sample.is_empty():album_sounds.append(kind)

func reading_text(id:String,en:bool)->String:
    var line:=node(id) as Label
    if not verify(is_instance_valid(line) and line.is_visible_in_tree(),id+" present"):return ""
    verify(not line.text.strip_edges().is_empty() and line.get_line_count()==line.get_visible_line_count(),id+" fits on the page")
    var has_hanzi:=false
    for i in line.text.length():
        var point:=line.text.unicode_at(i)
        if point>=0x3400 and point<=0x9fff:has_hanzi=true;break
    verify(has_hanzi!=en,id+" follows the selected language")
    return line.text

func check_message_side(reply:bool,en:bool)->String:
    var image:=node("FamilyOriginal") as TextureRect
    var turn:=node("TurnMessage") as Button
    var translation:=node("FamilyTranslation") as Label
    if not verify(image!=null and image.texture!=null and turn!=null and translation!=null,"original, translation and page turn present"):return ""
    var expected:="herz_reply.jpg" if reply else "herz_front.jpg"
    verify(image.texture.resource_path.get_file()==expected and image.texture.get_width()>0,"correct side of the family message")
    verify(image.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(image.modulate.a,1.),"original is fully visible after turning")
    verify(not image.get_global_rect().intersects(translation.get_global_rect()) and not translation.get_global_rect().intersects(turn.get_global_rect()),"translation clears the scan and turn button")
    verify(turn.accessibility_name==turn.text and not turn.text.is_empty(),"turn button has a spoken label")
    reading_text("FamilyHeading",en)
    return reading_text("FamilyTranslation",en)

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
    var was_reduced:bool=host.preferences.values.get("reduced_motion",false)
    host.preferences.values.reduced_motion=false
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
    host.sound.cue_played.connect(album_cue)
    if not await click("PostalAlbumTab"):quit(1);return
    var album=node("ReadingAlbum")
    if not verify(is_instance_valid(album),"album opens beside mail"):quit(1);return
    verify(not paper.surface.visible and not album.has_message_form and not album.reduced,"the first day exposes only the three postal sheets")
    verify("letter_lift" in album_sounds,"opening lifts the paper")
    for n in 3:
        verify(album.index==n and not album.reverse,"front before answer")
        verify(album.original.texture.atlas.get_width()==1400,"original file loaded")
        var front:=reading_text("PostalObservation",en)
        var recto:Texture2D=album.original.texture.atlas
        if n==0:
            await click("Pencil0")
            verify(album.guesses[n]==0 and node("Pencil0").text.begins_with("✓"),"the pencil mark is visible")
            await click("Pencil0")
            verify(album.guesses[n]==-1 and not node("Pencil0").text.begins_with("✓"),"tap again erases just this mark")
            verify("note_write" in album_sounds and "brush_pass" in album_sounds,"marking and rubbing out have separate sounds")
        await click("Pencil2")
        verify(album.guesses[n]==2,"allow missing evidence")
        var note:=node("PostalObservation") as Label
        verify(note.size.y<=171 and note.get_line_count()==note.get_visible_line_count(),"all annotation lines visible")
        await shot("front%d"%n)
        await click("ZoomOriginal")
        var left:float=album.original.position.x
        await key(KEY_RIGHT)
        verify(album.enlarged and album.original.position.x<left,"zoom + keyboard pan")
        if n==0:
            var clip:=node("Facsimile").get_global_rect()
            var start:Vector2=album.original.position
            await slide_on_desk(clip.get_center(),clip.get_center()+Vector2(90,-54))
            verify(not album.moving and album.original.position.x>start.x and album.original.position.y<start.y,"drag the enlarged original and release")
            await key(KEY_Z)
            verify(not album.enlarged and album.original.position==Vector2.ZERO and album.original.size==clip.size,"fit resets pan and scale")
            await click_at(clip.get_center())
            verify(album.enlarged and not album.moving and "paper_touch" in album_sounds,"tap the scan to enlarge it again")
            await shot("original-detail")
        await click("TurnOriginal")
        verify(album.reverse and not album.enlarged,"turn to clerk entry")
        verify(album.original.texture.atlas!=recto and reading_text("PostalObservation",en)!=front,"back has its own scan and observation")
        verify(node("Pencil0")==null and album.guesses[n]==2,"turning removes the choice buttons but keeps the pencil mark")
        await shot("back%d"%n)
        if n<2:await click("NextLetter")
    verify("flip" in album_sounds and "book_flip" in album_sounds,"turning the scan and changing folios both sound")
    await key(KEY_PAGEDOWN)
    verify(album.index==2 and node("PracticeMessage")==null and not node("NextLetter").visible,"the third sheet ends day one")
    await key(KEY_PAGEUP)
    verify(album.index==1 and not album.reverse and album.guesses[1]==2,"page up restores previous front with pencil mark")
    await key(KEY_PAGEDOWN)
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
    var wartime_before:=JSON.stringify(paper.answer)
    if not await click("PostalAlbumTab"):quit(1);return
    album=node("ReadingAlbum")
    verify(album.index==2 and album.has_message_form,"the third day opens at the final envelope")
    await click("NextLetter")
    var form:=node("PracticeMessage") as TextEdit
    if not verify(is_instance_valid(form),"wartime note is optional only here"):quit(1);return
    var recto_copy:=check_message_side(false,en)
    verify(node("EraseMessage").disabled and node("MessageLength").text=="0 / 25","a blank note starts with no erase action")
    await shot("family-front")
    album_sounds.clear()
    var draft:="One two. ".repeat(12)+"夏"
    form.insert_text_at_caret(draft)
    await process_frame
    verify(node("MessageLength").text=="25 / 25" and "note_write" in album_sounds,"mixed words and characters at the exact limit with pencil sound")
    draft+="天"
    form.insert_text_at_caret("天")
    await process_frame
    verify(node("MessageLength").text.begins_with("26 / 25") and form.text==draft,"counting never truncates")
    await shot("short-message")
    await click("TurnMessage")
    verify(check_message_side(true,en)!=recto_copy and "flip" in album_sounds,"reply has distinct translated text and turn sound")
    verify(form.text==draft and node("MessageLength").text.begins_with("26 / 25"),"reading the reply preserves the draft")
    await shot("family-reply")
    await click("TurnMessage")
    verify(check_message_side(false,en)==recto_copy and form.text==draft,"turning back restores the original and keeps the draft")
    await click("BackToAlbum")
    verify(album.index==2 and node("PracticeMessage")==null,"return to the envelope")
    await click("NextLetter")
    form=node("PracticeMessage") as TextEdit
    if not verify(form!=null and form.text==draft and not node("EraseMessage").disabled,"return from the envelope with draft intact"):quit(1);return
    await click("EraseMessage")
    await process_frame
    verify(form.text.is_empty() and album.sample_message.is_empty() and node("MessageLength").text=="0 / 25","clear local scratch message and reset counter")
    verify(form.has_focus() and node("EraseMessage").disabled and "brush_pass" in album_sounds,"erase restores writing focus and makes a rubbing sound")
    form.insert_text_at_caret("Private draft")
    await process_frame
    verify(album.sample_message==form.text and not form.text.is_empty(),"there is an unsent note to discard")
    await click("PutAlbumAway")
    verify(paper.surface.visible and node("ReadingAlbum")==null and node("PostalAlbumTab").has_focus(),"closing returns control to the desk")
    host.preferences.values.reduced_motion=true
    await click("PostalAlbumTab")
    album=node("ReadingAlbum")
    form=node("PracticeMessage") as TextEdit
    if not verify(album.reduced and form!=null and form.text.is_empty() and node("MessageLength").text=="0 / 25","reopening remembers the page but discards the private note"):quit(1);return
    album_sounds.clear()
    await click("TurnMessage")
    verify(not node("FamilyOriginal").has_meta("turn") and check_message_side(true,en)!=recto_copy,"reduce motion keeps the reply legible without the turn tween")
    verify("flip" in album_sounds,"reduced motion keeps the sound cue")
    await key(KEY_PAGEUP)
    verify(album.index==2 and not album.reverse and not album.enlarged,"leave the trial page by keyboard")
    await click("TurnOriginal")
    verify(album.reverse and album.original.scale==Vector2.ONE and album.original.modulate.a==1.0,"reduced motion still flips to the full-size back")
    await click("PutAlbumAway")
    host.sound.cue_played.disconnect(album_cue)
    host.preferences.values.reduced_motion=was_reduced
    verify(paper.surface.visible and wartime_before==JSON.stringify(paper.answer),"family reading and private notes cannot alter the wartime inspection")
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
    await retire_fixture()
    print("DEEP_READING ",checks," ",errors)
    quit(0 if errors.is_empty() else 1)
