extends SceneTree
const Host=preload("res://scripts/rebuild/final_playable.gd")
const Paper=preload("res://scripts/campaign/campaign_paper.gd")
var checks:=0
var failures:Array[String]=[]
var out:=""
func _initialize()->void:
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
    if out.is_empty():quit(2);return
    run.call_deferred()
func check(ok:bool,label:String)->void:
    checks+=1
    if not ok:failures.append(label);printerr(label)
func run()->void:
    root.unfocusable=true;root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900)
    for locale:String in ["zh","en"]:
        var host:Control=Host.new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
        var base:=out.path_join("qa/"+locale)
        host.core.save_path=base+"/core.json";host.preferences.path=base+"/preferences.json";host.campaign.journey.path=base+"/campaign.json"
        host.core.new_game();check(host.campaign.journey.new_journey(),"isolated journey "+locale)
        host.preferences.values.language=locale;host._post_office_room(1)
        var journey=host.campaign.journey
        journey.state.day=4;journey.state.selected="maya_private";journey.state.events.maya_private.collected=true;journey.state.events.maya_private.step=1
        for dependency: String in journey.event("maya_private").get("after",[]):
            journey.state.events[dependency].done=true
        var page:Control=Paper.new();host.modal=page;host.add_child(page);page.size=Vector2(1600,900);page.configure(host.campaign,journey.current_step())
        var cues:Array[String]=[];host.sound.cue_played.connect(func(kind:String,_sample:String):cues.append(kind))
        await create_timer(.3).timeout
        var hand:Control=page.find_child("LetterHandling",true,false)
        check(hand!=null,"real campaign creates the physical sequence "+locale)
        if hand==null:host.queue_free();await process_frame;continue
        hand._pick();hand.from_piece.position+=Vector2(30,30);hand._return_piece();await create_timer(.25).timeout
        check(cues.count("letter_return")==1 and cues.count("letter_fold")==0,"cancel has a landing, no completion contact "+locale)
        check(page.answer.get("actions",[]).is_empty(),"cancel does not advance saved work "+locale)
        var writable:String=journey.path
        journey.path=base+"/blocked";DirAccess.make_dir_recursive_absolute(journey.path)
        cues.clear();hand._pick();hand._place();await create_timer(.55).timeout
        check(cues.count("letter_fold")==1,"failed save still has exactly the physical fold sound "+locale)
        check(not cues.has("stamp") and not cues.has("deliver"),"failed save never plays a delivery success "+locale)
        check(page.answer.get("actions",[]).is_empty() and not page.notice.text.is_empty(),"failed save restores original page and exposes retry "+locale)
        page.request_close();await process_frame
        check(host.modal==page and not page.locked,"failed-save Escape cannot discard the work "+locale)
        journey.path=writable
        hand=page.find_child("LetterHandling",true,false);hand._pick();hand._place();hand._place();await create_timer(.55).timeout
        check(page.answer.get("actions",[]).size()==1,"retry advances only once "+locale)
        check(cues.count("letter_fold")==2,"retry has one new contact and no duplicated save cue "+locale)
        page.request_close();await process_frame
        check(not is_instance_valid(host.modal),"successful retry permits normal close "+locale)
        check(cues.count("letter_fold")==2,"putting away does not replay the fold "+locale)
        host.sound.shutdown();host.queue_free();await process_frame;await process_frame
    var receipt:={"checks":checks,"failures":failures}
    FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify(receipt,"  "))
    print("POSTAL_CONTACT_RECOVERY "+JSON.stringify(receipt));quit(0 if failures.is_empty() else 1)
