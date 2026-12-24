extends "res://tests/puzzles/folio_route.gd"
## Run with --qa-v5. Measure wall time, even during an accelerated route.
## Keep screenshots out of the sample and log slow frames with the active step.

var _last_tick: int
var _previous_step := ""
var _samples: Dictionary = {}
var _capture := false
var _crossed_fountain := false
var _hotspots: Dictionary = {}
var _return_route := ""
var _return_start := 0
var _return_peak := 0

func click(id: String) -> bool:
    if id == "Map_community_center" and not _crossed_fountain:
        _crossed_fountain = true
        var fountain := node("Map_statue")
        var civic := node(id)
        if not verify(fountain != null and civic != null, "both neighbouring stops exist"): return false
        var motion := InputEventMouseMotion.new()
        motion.position = root.get_final_transform() * fountain.get_global_rect().get_center()
        motion.global_position = motion.position
        Input.parse_input_event(motion)
        await settle(.18)
        var label := node("DestinationNameHit")
        if not verify(label != null and label.is_visible_in_tree() and fountain.get_parent()._caption_target == fountain,
            "fountain caption appears before crossing to the centre"): return false
        await shot("fountain-crossing")
        verify(not label.get_global_rect().has_point(civic.get_global_rect().get_center()),
            "a visible fountain label cannot intercept the community centre")
    return await super.click(id)

func enter_story_shop(place: String) -> bool:
    if not host.campaign.has_mail_to_present() and host.campaign.at(place):
        var purpose: String = host.campaign.map_letter_note()
        var summary: String = host.campaign._task_summary()
        var preview: String = host.campaign._short_task(summary)
        var slip = node("OpenTasks")
        if not verify(slip != null and slip.is_visible_in_tree(), "task slip is visible at " + place): return false
        verify(not purpose.is_empty() and summary == purpose and slip.get_meta("current_task") == purpose,
            "the doorway retains the errand at " + host.campaign.journey.token())
        verify(host.campaign.task_hud_text == preview, "short form matches the errand at " + place)
        if host.campaign.journey.token() in ["xanni:0", "tarot_damage:0", "maya_fracture:0", "maya_truth:1"]:
            # The preceding visit may still be getting its tick. A correct
            # queued string alone does not prove the player can read it.
            for frame in 90:
                if not slip.transition: break
                await process_frame
            var printed := ""
            for row: Label in slip.rows:
                if row.is_visible_in_tree() and row.modulate.a > 0.9:
                    printed += row.text
            verify(not slip.tick.visible and printed.replace(" ", "").replace("\n", "") == preview.replace(" ", "").replace("\n", ""),
                "after the check mark, the printed slip shows the complete visit at " + place)
            await shot("door-" + host.campaign.journey.token().replace(":", "-"))
    return await super.enter_story_shop(place)

func play_one_visit(language: String, quarrel_choice: String, check_map: bool, toured: Array[int]) -> bool:
    var journey = host.campaign.journey
    var step: Dictionary = journey.current_step()
    verify(journey.step_place() == step.get("place", ""), "street matches " + journey.token())
    verify(journey.step_place("sound") == (step.get("place", "") if step.get("kind") == "sound" else ""),
        "sound belongs to this stop " + journey.token())
    if journey.token()=="music_home:0":
        verify(host.campaign.street_guest("residential")=="宇星晴" and host.campaign.street_guest("community").is_empty(),"prepare the lookout guest only on her street")
    if journey.token()=="performance:0":
        verify(host.campaign.street_guest("residential").is_empty(),"Rae has her usual lookout in the evening")
    return await super.play_one_visit(language, quarrel_choice, check_map, toured)

func run() -> void:
    _check_street_queries()
    process_frame.connect(_observe_frame)
    await super.run()
    process_frame.disconnect(_observe_frame)
    for token in _hotspots:
        print("FLOW_VISIT ", token, " frames=", _hotspots[token].count, " max_us=", _hotspots[token].peak, " at=", _hotspots[token].where)
    for day in _samples:
        var sorted: Array = _samples[day]
        sorted.sort()
        var thresholds := [0, 0, 0]
        for usec in sorted:
            if usec >= 50000: thresholds[0] += 1
            if usec >= 100000: thresholds[1] += 1
            if usec >= 250000: thresholds[2] += 1
        print("FLOW_DAY ", day, " frames=", sorted.size(), " median_us=", sorted[sorted.size() / 2],
            " p95_us=", sorted[int(sorted.size() * 0.95)], " max_us=", sorted[-1], " over_50_100_250_ms=", thresholds)

func _check_street_queries() -> void:
    # A separate, unsaved catalogue walk also covers the branches the route
    # won't choose. Run the timed comparison outside the frame sample.
    const Rules = preload("res://scripts/campaign/postal_reconciliation_rules.gd")
    var saved := {"cards":["c4","m7","c6","c7","m4","m5","m6",""],"held":1,"gap":7}
    var resumed := Rules.initial("inventory",saved,{})
    verify(resumed.cards==saved.cards and resumed.held==1 and resumed.gap==-1 and saved.gap==7,
        "restore a lifted card without filing the stale gap or changing the old checkpoint")
    saved.held = -1
    verify(Rules.initial("inventory",saved,{}).gap==7,
        "leave a player's tentative count alone if no card is in hand")
    var j := State.new()
    const Loft = preload("res://scripts/campaign/postal_loft.gd")
    const Prints = preload("res://scripts/campaign/grandma_photos.gd")
    for morning in range(1,6):
        j.state=j._first_morning()
        j.state.day=morning
        verify(Loft.passage_images(j).size()==1,"without a key no photograph is fetched on day %d"%morning)
        j.state.evidence.attic_key=true
        var before:=JSON.stringify(j.state)
        var paths:=Loft.passage_images(j)
        for id:String in ["young_photo","departure_photo","rae_photo"]:
            var available:bool=morning>int({"young_photo":1,"departure_photo":2,"rae_photo":4}[id])
            verify(paths.has(Prints.info(id).path)==available,"only past nights in the morning "+str(morning)+" "+id)
        verify(JSON.stringify(j.state)==before,"preparing a room never awards a print")
    var original := JSON.stringify(j.catalog)
    var counts := [0, 0, 0, 0, 0]
    for story: Dictionary in j.catalog.events:
        j.state = j._first_morning()
        j.state.day = int(story.day)
        j.state.selected = story.id
        for prior: String in story.get("after", []): j.state.events[prior].done = true
        for i in story.steps.size():
            j.state.events[story.id].step = i
            if story.id == "maya_truth" and i == 1:
                verify(j.step_place() == "bookstore", "permission before desk access")
                j.state.flags.maya_letter_permission = true
                verify(j.step_place() == "post_office", "letter available on Jo's desk")
                j.state.flags.maya_letter_read = true
            var raw: Dictionary = story.steps[i]
            verify(j.step_place() == raw.get("place", ""), "authored location " + j.token())
            verify(j.step_place("sound") == (raw.get("place", "") if raw.kind == "sound" else ""),
                "only the music card changes the sound " + j.token())
            counts[int(story.day) - 1] += 1
            if story.id == "anonymous" and i == 3:
                j.state.day = 4
                verify(j.step_place() == "tarot_shop", "the Wednesday stall moves back")
                j.state.day = 3
            if story.id == "war_letter" and i == 2:
                var begin := Time.get_ticks_usec()
                for trial in 500: j.current_step().get("place")
                var full := Time.get_ticks_usec() - begin
                begin = Time.get_ticks_usec()
                for trial in 500: j.step_place()
                _route_log(str("FLOW_LOOKUP_500_US full=", full, " place=", Time.get_ticks_usec() - begin))
    verify(JSON.stringify(j.catalog) == original, "permission, labels and shop hours leave the original catalogue intact")
    _route_log(str("FLOW_SLOTS ", counts))

var _ready_at_fold := false

func _observe_frame() -> void:
    if not is_instance_valid(host) or not is_instance_valid(host.campaign) or _capture: return
    var now := Time.get_ticks_usec()
    var day := int(host.campaign.journey.state.get("day", 0))
    # The title can precede the first journey, or follow a cleared save.
    var token: String = host.campaign.journey.token() if host.campaign.journey.state.has("events") else ""
    var step := "%d %s %s" % [day, host.view, token]
    if is_instance_valid(host.modal): step += " " + str(host.modal.name)
    if token == "grandmother:2":
        var cue:AudioStreamPlayer = host.sound.emotional_music
        _ready_at_fold = cue.stream != null and not cue.playing
    if token == "grandmother:3" and " grandmother:2 " in _previous_step:
        _route_log(str("FIRST_UNFOLD_US ", now - _last_tick, " ready_before=", _ready_at_fold))
        verify(_ready_at_fold and host.sound.emotional_music.playing, "first score is silent until the sheet opens")
    if _last_tick:
        var elapsed := now - _last_tick
        if not _samples.has(day): _samples[day] = []
        _samples[day].append(elapsed)
        # Include the full reveal, so moving a stall one frame later cannot
        # count as a win. Count through the first frame accepting input.
        if host.view == "post_office_room" and (" world " in _previous_step or " postal_loft " in _previous_step):
            _return_route = _previous_step
            _return_start = _last_tick
            _return_peak = 0
        if not _return_route.is_empty():
            _return_peak = maxi(_return_peak, elapsed)
            if not host.busy or host.view != "post_office_room":
                verify(host.view == "post_office_room" and host.stage.has_node("CounterMailPile/CounterMagnifier"),
                    "office input restored only after desk and magnifier are in place from " + _return_route)
                _route_log(str("OFFICE_RETURN ", _return_route, " peak_us=", _return_peak, " ready_us=", now - _return_start))
                _return_route = ""
        for key in ["theo:1","maya_fracture:0","dog_gift:2","future_self:1","cover_letter:0","cover_letter:3"]:
            if key != token and not (" "+key) in _previous_step: continue
            if not _hotspots.has(key): _hotspots[key] = {"count":0, "peak":0, "where":""}
            _hotspots[key].count += 1
            if elapsed > _hotspots[key].peak:
                _hotspots[key].peak = elapsed
                _hotspots[key].where = _previous_step + " -> " + step
        if token=="music_home:0" and "MapInspection" in _previous_step and not "MapInspection" in step:
            _route_log(str("LOOKOUT_ARRIVAL_US ",elapsed))
        if token=="old_quarrel:1" and "ShowCarriedLetter" in _previous_step and "CampaignConversation" in step:
            _route_log(str("NAONAO_DIALOGUE_US ",elapsed))
        if token=="dog_gift:1" and "CampaignPaper" in step and not "CampaignPaper" in _previous_step:
            _route_log(str("GIFT_PHOTOS_US ",elapsed))
        if "DailyMailDesk" in _previous_step and "CampaignPaper" in step:
            _route_log(str("COUNTER_TO_PAPER_US ",token," ",elapsed))
        if "KeptPhotoViewer" in step and "KeptPhotoViewer" not in _previous_step:
            _route_log(str("PRINT_OPEN_US ",host.modal.photo_id," ",elapsed))
        if "SaturdayComic" in step and "SaturdayComic" not in _previous_step:
            _route_log(str("COMIC_LOAD_US ", elapsed))
        if "ArthurRadioTuner" in step and "ArthurRadioTuner" not in _previous_step:
            _route_log(str("DIAL_OPEN_US ",elapsed))
        if elapsed >= 50000:
            _route_log(str("FLOW_GAP ", elapsed, " ", _previous_step, " -> ", step))
    _previous_step = step
    _last_tick = now

func extract_sheet() -> void:
    if host.campaign.journey.token() == "future_self:0":
        var pocket = node("DrawOutLetter")
        verify(is_instance_valid(pocket) and pocket.face.is_visible_in_tree() and not pocket.sheet.is_visible_in_tree(),
            "the first sealed letter in the loft shows its original wax before input")
        await shot("loft-seal")
    await super.extract_sheet()

func shot(label: String) -> void:
    if label.begins_with("irene-") and label.trim_prefix("irene-").is_valid_int() and host.preferences.values.language == "en":
        var sheet := node("WarFacsimile") as TextureRect
        var scan := sheet.texture as AtlasTexture if sheet != null else null
        var original := "res://assets/authoring/campaign_mail_20261204/war_facsimile_%s.png" % label.trim_prefix("irene-")
        verify(scan != null and scan.atlas != null and sheet.is_visible_in_tree() and scan.atlas == load(original),
            "the numbered original is visible on " + label)
    if label == "mode_manuscript":
        verify(node("FirstLetterSheet") != null and node("KeptLetterDocument") == null,
            "a separate folded sheet is ready to unfold before reading")
    if label.begins_with("mode_") or label.begins_with("door-") or label in [
        "opening-006", "opening-020", "opening-handoff", "arrival", "stairs_3", "stairs_5", "cover", "ending", "fountain-crossing", "loft-seal", "irene-1", "irene-7"]:
        _capture = true
        await super.shot(label)
        if label == "stairs_5" and host.campaign.journey.state.get("finished",false) and host.campaign.journey.current_id().is_empty():
            var preview := node("TaskPreview0") as Label
            var expected:String = host._tr("最后一封写好了","Letter written")
            verify(preview != null and preview.is_visible_in_tree() and preview.text == expected and preview.get_line_count() == 1,
                "the last letter fits the first printed row by the stairs")
            for row:int in [1,2]:
                var extra := node("TaskPreview%d"%row) as Label
                verify(extra != null and extra.text.is_empty(), "no trailing word or punctuation looks like a new task")
            verify(host.campaign._task_summary() == host._tr("最后一封信写好了。","Your letter is finished."),
                "the expanded record still has the full sentence")
        _last_tick = 0
        _capture = false
    elif DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
