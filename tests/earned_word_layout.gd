extends "res://tests/five_day_playthrough.gd"
const Words=preload("res://scripts/campaign/heirloom_words.gd")
func run():
    host=Host.new();host.allow_display_changes=false;root.add_child(host)
    host.core.save_path="user://qa/word-layout/player.json"
    host.campaign.journey.path="user://qa/word-layout/journey.json"
    host.campaign.journey.new_journey()
    host.campaign.journey.state.day=5
    host.campaign.journey.state.evidence.attic_key="key"
    Words.write(host.campaign.journey,{"collected":true,"words":Words.WORDS.duplicate(),"order":Words.WORDS.duplicate()})
    host._post_office_room(1)
    await settle(.5)
    host.campaign.open_attic()
    await wait_ready()
    root.content_scale_size=Vector2i(1600,900)
    await click("ToggleWords")
    for dimensions in [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]:
        root.size=dimensions
        await settle(.25)
        var ledger=node("EarnedWords")
        for i in Words.WORDS.size():
            var row=node("EarnedWord"+Words.WORDS[i])
            verify(row.size.y<=34 and row.get_theme_font("font").get_height(row.get_theme_font_size("font_size"))<=row.size.y+.5,"one readable line at %s: %s %s"%[dimensions,row.name,row.size])
            verify(row.position.y+row.size.y<=ledger.size.y,"word stays within list")
            if i>0:verify(node("EarnedWord"+Words.WORDS[i-1]).get_global_rect().end.y<=row.get_global_rect().position.y,"neighboring words do not overlap")
        verify(ledger.get_global_rect().end.y<700,"list stays clear of the bottom floor objects")
        await shot("words-"+str(dimensions.x))
    print("WORD_LAYOUT checks=",checks," failures=",errors.size()," ",errors)
    if errors.is_empty():host._close_window_after_save()
    else:quit(1)
