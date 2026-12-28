extends "res://tests/choice_branches.gd"
## Direct play for reviewers. Each launch starts a fresh checkpoint in a private profile.
const Cards=preload("res://scripts/chess_corner/square_table.gd")

func run()->void:
    var args:=OS.get_cmdline_user_args()
    var check:="--check-preview" in args
    if not FileAccess.file_exists(OS.get_environment("APPDATA").path_join("cip-preview.flag")) and not (check and OS.get_user_data_dir().replace("\\","/").contains("/isolated/APPDATA/")):
        push_error("Use the isolated scene launcher.")
        quit(2)
        return
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.unfocusable=check
    english="--english" in args
    en_locale="en" if english else "zh"
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://preview-world.json"
    host.preferences.path="user://preview-prefs.json"
    host.preferences.values.language=en_locale
    journey=host.campaign.journey
    journey.path="user://preview.json"
    for mode in ["team","ink","cards","wood","photo"]:
        if not check and not args.has("--"+mode):continue
        match mode:
            "team":
                await start_route("food_application",2,2)
                journey.state.events.food_application.step=journey.event("food_application").steps.size()
                journey.state.events.food_application.done=true
                journey.state.selected="theo"
                journey.save()
                host._post_office_room(1)
                await settle(.65)
                await click("TeamVisit")
                verify(node("TeamAccept")!=null,"invitation")
            "ink":
                await start_route("old_quarrel",2,4)
                await decide("edit","quarrel_route")
                await approach_step()
                await settle(.5)
                verify(node("Sentence_0")!=null,"quarrel")
            "cards":
                await start_route("radio",3,4)
                journey.state.events.radio.done=true
                journey.state.events.radio.step=journey.event("radio").steps.size()
                journey.save()
                Cards.open(host)
                await settle(.4)
                verify(node("Hand0")!=null,"cards")
            "wood","photo":
                var photo:bool=mode=="photo"
                await start_route("dog_gift" if photo else "solmere",0 if photo else 2,5 if photo else 4)
                host._post_office_room(1)
                await settle(.6)
                await click("ParcelJob")
                verify(node("PackingPuzzle")!=null,mode)
        if not check:return
        await key(KEY_ESCAPE)
        await settle(.35)
    print("PREVIEWS ",checks," ",errors)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(int(not errors.is_empty()))
