extends "res://tests/five_day_playthrough.gd"

func _initialize()->void:
    evidence="user://qa/opening-to-mailbag-evidence-"+str(Time.get_ticks_usec())+"/"
    super._initialize()

func run()->void:
    root.unfocusable = true
    root.size = Vector2i(1600,900)
    root.content_scale_size = Vector2i(1600,900)
    DirAccess.make_dir_recursive_absolute(evidence)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    host.size = Vector2(1600,900)
    var profile := "user://qa/opening-mailbag/"+str(Time.get_ticks_usec())+"/"
    host.core.save_path = profile+"legacy.json"
    host.campaign.journey.path = profile+"journey.json"
    host.preferences.path = profile+"preferences.json"
    var english:bool="--english" in OS.get_cmdline_user_args()
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    await settle(.9)
    var capture_mix:AudioEffectRecord
    if DisplayServer.get_name()!="headless" and "--qa-record-opening-mix" in OS.get_cmdline_user_args():
        capture_mix=AudioEffectRecord.new()
        capture_mix.format=AudioStreamWAV.FORMAT_16_BITS
        AudioServer.add_bus_effect(0,capture_mix)
        capture_mix.set_recording_active(true)
    if not await click("NewShift"):
        quit(1)
        return
    var deadline:=Time.get_ticks_msec()+150000
    var title_blend := false
    var film_to_paper := false
    var paper_to_room := false
    var early_swap := false
    var expected_words:Array[String]=[]
    var film_script=preload("res://scripts/ui/opening_cinematic.gd")
    for group:Array in (film_script.EN_LINES if english else film_script.ZH_LINES):
        for line:String in group:expected_words.append(line)
    var movie_seen:=false
    var loft_seen:=false
    var resumed:=false
    var desk_pages: Dictionary = {}
    var desk_sampled := false
    var title_sampled := false
    var paper_on_black := false
    var last_frame_had_paper := false
    var story_seen:Dictionary={}
    var paper_samples:Array[String]=[]
    var captions_fit := true
    var playback_size := Vector2.ZERO
    var surf_continued := false
    var skip_visible := false
    host.sound.cue_played.connect(func(kind:String,sample:String):
        if kind=="paper":paper_samples.append(sample))
    var sound_peaks:Dictionary={"film":-200.0,"loft":-200.0,"resumed":-200.0,"paper":-200.0}
    var reading_peak:=-200.0
    var late_reading_samples:=0
    var mixed_guitar:=false
    var backwards:=false
    var last_score_position:=0.0
    var source_score_length:=0.0
    var loft_first:=-1.0
    var loft_last:=-1.0
    var loft_start := -1
    var loft_ms := -1
    var blank_seen:=false
    var bookshop_blend:=false
    var sunset_started := -1
    var sunset_ms := -1
    var sunset_speed := 1.0
    var night_speed := 0.0
    var light_shots := {"lookout-sunset": 7.0, "lookout-brush": 8.20, "lookout-night": 9.35, "writing-desk": 12.50}
    var music_bus:=AudioServer.get_bus_index("SolmereMusic")
    var paper_bus:=AudioServer.get_bus_index("SolmereFoley")
    while Time.get_ticks_msec()<deadline:
        var film := node("OpeningCinematic")
        var passage: Control = host._opening_passage
        var blank:=node("BeforeFirstWord") as TextureRect
        if film and blank and film.modulate.a>=.999:
            if not blank_seen and blank.modulate.a>=.999:
                blank_seen=true
                verify(blank.texture!=null and not node("SkipOpening").visible and node("LetterHeldForAnne")==null and node("RestoredScroll").modulate.a==0 and node("OpeningMemoryText").modulate.a==0,"first page has no ink or controls")
                await shot("before-first-word")
            elif not bookshop_blend and blank.modulate.a>.25 and blank.modulate.a<.75:
                bookshop_blend=true
                var footage:=node("SuppliedOpeningVideo") as VideoStreamPlayer
                verify(node("LetterHeldForAnne")==null and footage.self_modulate.a>=.999 and not footage.paused,"dissolve directly to the bookshop")
                await shot("paper-to-bookshop")
        if is_instance_valid(film) and is_instance_valid(passage):
            if film.modulate.a > 0.02 and film.modulate.a < 0.98 and not passage.visible:
                title_blend = host.view == "title" and node("UserCoverArt") != null
            if passage.visible and passage.coverage < 0.45 and passage._caption.modulate.a > 0.01:
                early_swap = true
            if passage.visible and passage.coverage > 0.02 and passage.coverage < 0.98:
                if film.visible:
                    early_swap = early_swap or host.view != "title"
                    if not film_to_paper and passage.coverage >= 0.4:
                        film_to_paper = true
                        await shot("title-to-loading-paper")
                else:
                    early_swap = early_swap or node("OpeningMossnerBubble") == null or not host.busy
                    if not paper_to_room and passage.coverage <= 0.6:
                        paper_to_room = true
                        await shot("loading-paper-to-counter")
        var video:=node("SuppliedOpeningVideo") as VideoStreamPlayer
        var loft:=node("LoftMemoryScene") as TextureRect
        var copy:=node("OpeningMemoryText") as Label
        var music:=root.find_child("OriginalOpeningMusic",true,false) as AudioStreamPlayer
        if is_instance_valid(video) and is_instance_valid(copy):
            if video.stream_position > .4:
                playback_size = video.get_video_texture().get_size()
                var skip := node("SkipOpening") as Button
                if skip and skip.visible and "Esc" in skip.text:skip_visible=true
            var desk := node("ClosingDeskStill") as TextureRect
            var title := node("OpeningEndTitle") as TextureRect
            var scroll := node("RestoredScroll") as TextureRect
            if loft.modulate.a>.95 and loft_start < 0:
                loft_start = Time.get_ticks_msec()
            elif loft.modulate.a<.95 and loft_start >= 0 and loft_ms < 0:
                loft_ms = Time.get_ticks_msec() - loft_start
            if video.stream_position >= 7.8 and sunset_started < 0:
                sunset_started = Time.get_ticks_msec()
            if video.stream_position >= 8.7 and sunset_started >= 0 and sunset_ms < 0:
                sunset_ms = Time.get_ticks_msec() - sunset_started
            if video.stream_position > 8.0 and video.stream_position < 8.6:
                sunset_speed = minf(sunset_speed, video.speed_scale)
            if video.stream_position > 9.2 and video.stream_position < 10:
                night_speed = video.speed_scale
            for label: String in light_shots.keys():
                if video.stream_position >= light_shots[label]:
                    light_shots.erase(label)
                    await shot(label)
            var final_pages: Array = host.get_node("OpeningCinematic").EN_LINES[-1] if english else host.get_node("OpeningCinematic").ZH_LINES[-1]
            if copy.text in final_pages and copy.modulate.a > 0.8:
                desk_pages[copy.text] = true
            if video.stream_position >= 17.27 and scroll.modulate.a > 0.5 and not desk.visible:
                paper_on_black = true
            if desk.visible and copy.text == final_pages[-1] and copy.modulate.a > 0.9 and not desk_sampled:
                last_frame_had_paper = scroll.modulate.a > 0.9
                desk_sampled = true
                await shot("closing-desk")
            if title.modulate.a > 0.95 and not title_sampled:
                title_sampled = true
                verify(scroll.modulate.a < 0.02 and copy.modulate.a < 0.02 and desk.modulate.a < 0.02,"the desk, paper and ink have dissolved before the title settles")
                await shot("end-title")
                if DisplayServer.get_name() != "headless":
                    var image := root.get_texture().get_image()
                    var blue := image.get_pixel(image.get_width()/8, image.get_height()/2)
                    verify(blue.to_html(false) == "60d6d3", "the rendered title field matches the loading figure's ink")
            if is_instance_valid(music):
                var phase:="loft" if loft.modulate.a>.95 else ("resumed" if loft_seen else "film")
                sound_peaks[phase]=maxf(sound_peaks[phase],AudioServer.get_bus_peak_volume_left_db(music_bus,0))
                sound_peaks.paper=maxf(sound_peaks.paper,AudioServer.get_bus_peak_volume_left_db(paper_bus,0))
                if film.visible and host.sound.music.playing:mixed_guitar=true
                var bed:=film.get_node_or_null("OpeningReadingMusic") as AudioStreamPlayer
                if not music.playing and last_score_position>1.0 and film.visible and bed and bed.playing and bed.volume_linear>.1:
                    late_reading_samples+=1
                    reading_peak=maxf(reading_peak,AudioServer.get_bus_peak_volume_left_db(music_bus,0))
                source_score_length=music.stream.get_length()
                if music.playing:
                    var score_position:=music.get_playback_position()
                    if score_position+.1<last_score_position:backwards=true
                    last_score_position=score_position
                    if loft.modulate.a>.95:
                        if loft_first<0:loft_first=score_position
                        loft_last=score_position
            if copy.modulate.a>.75 and not copy.text.is_empty():
                story_seen[copy.text]=true
                captions_fit = captions_fit and copy.get_visible_line_count() == copy.get_line_count()
            if desk.visible and not music.playing:
                surf_continued = surf_continued or (host.sound.ambience.playing and
                    not host.sound.ambience.stream_paused and host.sound.ambience.volume_db > -36.0)
            if not movie_seen and video.stream_position>.5 and music.playing and copy.modulate.a>.75:
                movie_seen=true
                await shot("opening-film")
            elif not loft_seen and loft.modulate.a>.95 and video.paused and copy.modulate.a>.85:
                loft_seen=true
                await shot("loft-memory")
            elif loft_seen and not resumed and not video.paused and video.stream_position>6.0:resumed=true
        if node("OpeningMossnerBubble")!=null and node("OpeningCinematic")==null:break
        await process_frame
    verify(blank_seen and bookshop_blend,"blank opening leads straight to the bookshop")
    if capture_mix:
        capture_mix.set_recording_active(false)
        var recording:=capture_mix.get_recording()
        verify(recording!=null and recording.get_length()>20 and recording.save_to_wav(evidence+"opening-mix.wav")==OK,"actual master mix saved from Start through arrival")
        for index in range(AudioServer.get_bus_effect_count(0)-1,-1,-1):
            if AudioServer.get_bus_effect(0,index)==capture_mix:AudioServer.remove_bus_effect(0,index)
    verify(title_blend, "the first film frames dissolve over the live cover")
    verify(film_to_paper and paper_to_room and not early_swap, "the loading paper fully covers the film-to-counter swap and input stays guarded")
    verify(loft_ms >= (13500 if english else 7000) and loft_ms < (20000 if english else 11500), "both loft pages receive their localized reading time: %d ms" % loft_ms)
    verify(sunset_speed < 0.75 and night_speed > 0.0 and sunset_ms >= 1050, "the filmed sunset eases through at %.3f speed over %d ms and night reads at %.3f" % [sunset_speed, sunset_ms, night_speed])
    verify(desk_pages.size() == 3 and desk_sampled and last_frame_had_paper, "all three final pages appear and the last is readable over the supplied desk")
    verify(title_sampled and not paper_on_black, "the film hands off to the title without paper on its black tail")
    verify(movie_seen and loft_seen and resumed,"film and supplied score start, loft appears, then the movie resumes")
    verify(not mixed_guitar and host.sound.music.playing,"only the supplied cue owns the opening and the guitar starts in the post office")
    verify(not backwards and source_score_length>19.0 and last_score_position>=source_score_length-.35,"the score runs to its own ending independently of page holds")
    verify(late_reading_samples>=5 and reading_peak>-65.0,"music remains audible beyond the one-shot cue during later reading pages: %d samples, %.1f dB"%[late_reading_samples,reading_peak])
    verify(sound_peaks.film>-90 and (english or sound_peaks.loft>-90),"original score reaches its bus during the film")
    verify(paper_samples.size()>=expected_words.size()-2 and sound_peaks.paper>-90,"scroll transitions trigger mixed paper samples")
    verify(story_seen.size()==expected_words.size() and expected_words.all(func(words:String)->bool:return story_seen.has(words)),"only the memory pages appear in the selected language")
    verify(captions_fit,"all larger captions fit on the supplied scroll")
    verify(playback_size.is_equal_approx(Vector2(1600,900)),"window-sized video is the active playback source")
    verify(skip_visible,"the opening names its Esc skip action")
    verify(surf_continued and is_equal_approx(host.sound.music.pitch_scale,.94),"surf reaches the tail before the slower town score")
    if not verify(node("OpeningMossner")!=null and node("OpeningMossnerBubble")!=null,"the actual opening reveals the chibi and its interaction"):
        quit(1)
        return
    var actor := node("OpeningMossner") as TextureRect
    var actor_layer := actor.get_parent() as Control
    var bubble := node("OpeningMossnerBubble") as TextureButton
    var counter := node("CounterForeground")
    var cues := bubble.find_children("*","Label",false,false)
    if not verify(cues.size()==1,"the dialogue bubble contains its painted ellipsis label"):
        quit(1)
        return
    var cue := cues[0] as Label
    verify(cue.text=="...","opening uses the original ellipsis")
    verify(absf(actor.get_rect().get_center().x-960.0)<.1 and actor.size.y>=675.0,"actor is centered and enlarged on the 1920 room canvas")
    var clipped_row := (actor_layer.size.y-actor.position.y)*actor.texture.get_height()/actor.size.y
    verify(actor_layer.clip_contents and actor_layer.get_index()==counter.get_index()+1 and absf(actor_layer.size.y-759.0)<1.0 and clipped_row>=630.0 and clipped_row<=660.0,"the painted desk conceals the lower half of the legs")
    verify(actor.position.y>=195.0 and actor.position.y<=224.0,"head stays just below the top of the door")
    verify(bubble.size.is_equal_approx(Vector2(146,97)) and bubble.texture_click_mask!=null and cue.get_theme_font_size("font_size")==38,"the invitation and its live click mask scale together")
    verify(not actor.get_rect().intersects(bubble.get_rect()) and absf(cue.get_rect().get_center().x-bubble.size.x*.5)<.1,"bubble clears the silhouette and centers the cue")
    for viewport:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440)]:
        root.size = viewport
        await settle(.18)
        verify(absf(actor.get_global_rect().get_center().x-800.0)<1.0 and actor.is_visible_in_tree(),"actor stays centered in "+str(viewport))
        await shot("mossner_"+str(viewport.x))
    await click("ToWorkroom")
    await _wait_for_postal_room(1)
    verify(not actor.is_visible_in_tree() and not bubble.is_visible_in_tree(),"Mossner stays at the counter when the player enters the workroom")
    await click("ToCounter")
    await _wait_for_postal_room(0)
    verify(actor.is_visible_in_tree() and bubble.is_visible_in_tree(),"returning from the workroom restores the centered opening actor and his invitation")
    await click("OpeningMossnerBubble")
    await settle(.45)
    var dialogue := node("CampaignConversation")
    var leaf := node("DialogueLeaf")
    if not verify(dialogue!=null and leaf!=null,"the speech bubble opens the regular dialogue"):
        quit(1)
        return
    var portrait := dialogue.get("_right_portrait") as TextureRect
    var original := preload("res://scripts/rebuild/supplied_character_art.gd").texture("mossner_portrait")
    verify(portrait!=null and portrait.texture==original and portrait.get_parent()==dialogue,"the original full-size Mossner portrait draws directly in the dialogue layer")
    verify(actor.is_visible_in_tree(),"the centered chibi remains in the painted scene behind the dialogue")
    verify(portrait!=null and portrait.get_rect().get_center().x>1200.0 and portrait.get_rect().end.y>=900.0,"the unmasked portrait uses the original right-hand position")
    verify(leaf.get_rect().is_equal_approx(preload("res://scripts/rebuild/scene_dialogue.gd").PAPER_RECT),"the original paper returns to its fixed centered position")
    verify(portrait!=null and leaf.get_index()>portrait.get_index(),"the authored conversation paper draws in front of the right portrait")
    await shot("mossner-counter-dialogue")
    for page in 90:
        if node("AdvanceDialogue")==null:break
        await key(KEY_SPACE)
        await settle(.12)
    await wait_ready()
    if not host.campaign.journey.state.events.grandmother.get("collected",false):
        if not await open_current():
            quit(1)
            return
    if not verify(host.campaign.journey.state.events.grandmother.get("collected",false),"Anne lifts her letter at the counter before opening the bag"):
        quit(1)
        return
    if is_instance_valid(host.modal):await key(KEY_ESCAPE)
    await settle(.55)
    await key(KEY_B)
    var bag:=node("OpenedBackpackArtwork") as TextureRect
    if not verify(is_instance_valid(bag) and bag.texture!=null and host._bag_slots.size()==host._bag_entries.size(),"the illustrated backpack contains only actual carried objects"):
        quit(1)
        return
    var preview := host._bag_slots[host._bag_selected_index] as Control
    verify(preview != null and bag.get_global_rect().encloses(preview.get_global_rect()),"the letter is picked up from inside the illustrated bag")
    var artwork := node("SelectedItemArtwork") as Control
    if not verify(artwork!=null,"the bag displays the collected artwork"):
        quit(1)
        return
    var envelope := artwork.get_child(0).get("texture") as AtlasTexture if artwork.get_child_count() == 1 else null
    verify(envelope != null and envelope.atlas == preload("res://scripts/campaign/campaign_art.gd").texture("grandmother_closed"),"Anne's bag uses the same sealed letter as the desk")
    if node("BagLettersTab")!=null:
        node("BagLettersTab").grab_focus()
        await settle(.15)
        verify(not node("BagItemTitle").text.is_empty() and node("BagItemDescription").text==host.campaign.mailbag_note(),"letter has its own title and preserves the current brief mailbag note")
        await shot("bag-after-opening")
        await click_at(preview.get_global_rect().get_center())
        verify(node("CampaignSatchel")==null,"opening the selected item returns to the current letter")
    else:verify(false,"first letter remains selectable")
    print("OPENING_TO_MAILBAG checks=%d failures=%d"%[checks,errors.size()])
    var result := FileAccess.open(evidence+"receipt.json",FileAccess.WRITE)
    if result!=null:result.store_string(JSON.stringify({"checks":checks,"failures":errors,"late_reading_samples":late_reading_samples,"late_reading_peak_db":reading_peak,"audio_bus_peak_db":sound_peaks,"paper_cues":paper_samples.size(),"loft_score_first":loft_first,"loft_score_last":loft_last,"loft_ms":loft_ms,"sunset_ms":sunset_ms}))
    host.sound.shutdown()
    var audio_deadline := Time.get_ticks_msec() + 1000
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec() < audio_deadline:
        await process_frame
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

func _wait_for_postal_room(index:int)->void:
    var room := node("PostOfficeInterior")
    var deadline := Time.get_ticks_msec()+4000
    while is_instance_valid(room) and (room.get("transitioning") or room.get("room_index")!=index) and Time.get_ticks_msec()<deadline:
        await process_frame

