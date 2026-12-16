extends "res://tests/five_day_experience_smoke.gd"

func run() -> void:
    root.unfocusable = true
    root.size = Vector2i(1280, 720)
    root.content_scale_size = Vector2i(1600, 900)
    host = Host.new()
    host.allow_display_changes = false
    root.add_child(host)
    await settle()
    host.core.save_path = "user://qa/rae-lookout/core.json"
    host.preferences.values.text_speed = "instant"
    var manuscript := {}
    for row: Dictionary in preload("res://scripts/rebuild/supplied_dialogue.gd").catalog().records:
        if row.chapter == 24: manuscript[row.id] = row
    # The manuscript stays verbatim. Only the performed reading was revised.
    var ids := manuscript.keys()
    ids.sort()
    var transcript := PackedStringArray()
    for id: String in ids:
        transcript.append(id+"|"+manuscript[id].speaker+"|"+manuscript[id].text)
    verify("\n".join(transcript).sha256_text()=="355dd6de51e5ba46782ace4026d8156e0e0965286e79bf5d6121acd97b4705ff", "all 34 original lines, names and source IDs stay intact")
    var rae: Dictionary = host.campaign.journey.event("rae")
    var seen := {}
    var scenes: Array = rae.revisits.duplicate()
    scenes.append(rae.steps.back().turns)
    for scene: Array in scenes:
        for turn: Dictionary in scene:
            if not turn.has("source_id"): continue
            var original: Dictionary = manuscript[turn.source_id]
            verify(turn.speaker == original.speaker and not turn.zh.strip_edges().is_empty(), "spoken line belongs to its original speaker " + str(turn.source_id))
            if turn.source_id == "c24_0048":
                verify(turn.zh == original.text, "Anne's opening stays verbatim")
            else:
                verify(turn.zh != original.text, "edited performance stays separate from the manuscript " + str(turn.source_id))
            verify(not turn.en.is_empty() and not seen.has(turn.source_id), "one bilingual reading of " + str(turn.source_id))
            seen[turn.source_id] = true
    verify(manuscript.size() == 34, "the supplied manuscript is intact")
    var expected := [48,49,51,52,55,58,59,61,62,63,64,65,69,71,76]
    for n in expected:
        verify(seen.has("c24_%04d" % n), "retained chapter turn %s" % n)
    verify(seen.size() == expected.size(), "only selected source turns play in the campaign")
    for scene: Array in scenes:
        for turn: Dictionary in scene:
            verify("鼓" not in turn.zh and "drum" not in turn.en.to_lower(), "no drum references on repeat visits")
    for language: String in ["zh", "en"]:
        await visit(language)
    print("RAE_LOOKOUT checks=%d failures=%d" % [checks, errors.size()])
    if errors.is_empty():host._close_window_after_save()
    else:quit(1)

func visit(language: String) -> void:
    var journey = host.campaign.journey
    var slot := "user://qa/rae-lookout/" + language + "/journey.json"
    journey.path = slot
    host.preferences.values.language = language
    seed_until("rae")
    verify(not journey.finish_rae_memory(0), "no private recollection before delivery")
    seed_until("somewhere")
    var leave_photo:=language=="en"
    if not verify(journey.decide_last_photo("rae" if leave_photo else "keep") and journey.load_journey(), "save the photograph decision before revisiting"):return
    host.core.state.location = "lookout"
    host._world("lookout")
    await settle()
    var story_token: String = journey.token()
    for i in 4:
        verify(host._supplied_conversation("lookout",true), "Rae answers at the rail")
        await settle()
        if not verify(is_instance_valid(host.modal), "the conversation opens"): return
        if i == 0:
            await key(KEY_ESCAPE)
            verify(not journey.state.flags.has("rae_memories_heard"), "stepping away leaves the conversation available")
            host._supplied_conversation("lookout",true)
            await settle()
        var conversation: Control = host.modal
        await settle(.34)
        await shot("rae-"+language+"-"+str(i+1))
        if i == 1:
            var blocker := slot.get_base_dir() + "/not-a-directory"
            var file := FileAccess.open(blocker, FileAccess.WRITE)
            file.store_string("isolated fixture")
            file.close()
            journey.path = blocker + "/journey.json"
        for page in 30:
            if not is_instance_valid(host.modal) or host.modal != conversation or not journey.last_error.is_empty(): break
            await click("AdvanceDialogue")
        if i == 1:
            verify(host.modal == conversation and journey.state.flags.rae_memories_heard == 1, "save failure leaves the last page in place")
            journey.path = slot
            await click("AdvanceDialogue")
        verify(not is_instance_valid(host.modal), "finishing the part returns to the railing")
        verify(journey.token() == story_token and journey.state.flags.get("rae_memories_heard", 0) == i + 1, "only the heard memory advances")
        verify(journey.load_journey() and journey.state.flags.rae_memories_heard == i + 1, "reopening the save retains the next recollection")
    if leave_photo:
        verify(not journey.state.evidence.has("last_photo"), "talks never force acceptance of a deferred photograph")
        verify(host._supplied_conversation("lookout",true), "the print is still available after the conversations")
        await settle()
        if not verify(is_instance_valid(host.modal) and host.modal.name=="LastPhotoInvitation", "the deferred print can still be collected"):return
        await key(KEY_ESCAPE)
        await settle()
        verify(journey.decide_last_photo("keep"),"accept after talking")
    verify(host._supplied_conversation("lookout",true), "after the four memories Rae has her ordinary conversation")
    await settle()
    verify(is_instance_valid(host.modal), "Rae is still around")
    await key(KEY_ESCAPE)

