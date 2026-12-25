extends "res://tests/five_day_playthrough.gd"

const Strips=preload("res://scripts/campaign/heirloom_words.gd")

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var en:bool="--english" in OS.get_cmdline_user_args()
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if en else "zh"
    var j=host.campaign.journey
    j.path="user://qa/keepsake/recovery.json"
    host.core.save_path="user://qa/keepsake/legacy.json"
    host.preferences.path="user://qa/keepsake/preferences.json"
    verify(j.new_journey(),"isolated new game")
    j.state.day=5
    j.state.heirloom={"words":["Wander","Observe"],"order":["Observe","Wander"],"tag_read":true,"collected":true,"origins":{"Observe":{"day":2,"source":"case_mark"}}}
    j.state.attic["4"]=[0,1]
    j.state.chapter_saves={"4":{"day":4}}
    j.state.evidence.last_photo="外婆。"
    var events:Dictionary=j.state.events
    events.music_found.step=1
    events.music_found.choices["0"]={"card_listened":true}
    events.returned_mayor.step=4
    events.returned_mayor.done=true
    events.returned_mayor.choices["3"]={"dispatched":true,"actions":["将回函装入","封口","贴邮票"]}
    events.maya_private.step=2
    events.maya_private.done=true
    events.maya_private.choices["1"]={"dispatched":true,"actions":["沿原折痕折好","装入信封","封口","贴邮票"]}
    verify(j.save() and j.load_journey(),"recover from the existing progress markers")
    var words:=Strips.read(j)
    verify(words.order==["Observe","Wander","Hear","Exchange","Make","Rest"],"append only verified discoveries, preserve manual order")
    verify(not words.open and words.origins.Observe.source=="case_mark","do not solve the lock or replace the first attribution")
    verify(j.save() and j.load_journey() and Strips.read(j).words.size()==6,"save and reopen without duplication")
    host._post_office_room(1)
    await settle(.55)
    await click("OpenHeirloom")
    await click("LookAtKeepsakeLock")
    await settle(.4)
    verify(node("LetterWheel6")!=null,"recovered word wheels render")
    await shot("case-recovered")
    await click("KeepsakeLatch")
    await settle(.35)
    var box=host.modal.get_child(-1)
    verify("3" in box.message.text and ("shore" if en else "浅滩") in box.message.text,"one useful next clue on request, no solution")
    verify(box.message.get_line_count()*box.message.get_line_height()<=box.message.size.y,"all lines fit")
    await shot("case-clue")
    await key(KEY_ESCAPE)
    await key(KEY_ESCAPE)
    await settle(.5)
    var view=preload("res://scripts/ui/kept_photo_view.gd").show_photo(host,"last_photo")
    await settle(.4)
    await click("PhotoTurn")
    await settle(.55)
    var note:=view.find_child("PhotoProvenance",true,false) as RichTextLabel
    verify(note!=null and "Rae" in note.get_parsed_text() and "Rae" in j.state.evidence.last_photo,"provenance on the print and in the satchel")
    await shot("at-lookout")
    await key(KEY_ESCAPE)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    print("RECOVERED ",checks," ",errors)
    quit(0 if errors.is_empty() else 1)
