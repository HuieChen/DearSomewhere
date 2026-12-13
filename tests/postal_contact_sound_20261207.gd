extends SceneTree
const Hand=preload("res://scripts/campaign/letter_handling.gd")
const Sound=preload("res://scripts/ui/audio_feedback.gd")
const Host=preload("res://scripts/rebuild/final_playable.gd")
var checks:=0
var failures:Array[String]=[]
var evidence:=""
var observations:Array[Dictionary]=[]
class ContactSpy extends Node:
    var hand:Control
    var events:Array[Dictionary]=[]
    func play(kind:String,_offset:float=0.0)->void:
        var record:={"kind":kind,"time":Time.get_ticks_usec()}
        if is_instance_valid(hand):
            record["position"]=hand.from_piece.position
            record["home"]=hand.base_position
            record["target"]=hand.to_piece.position+(hand.to_piece.size-hand.from_piece.size)*.5
            record["hinge"]=hand.hinge_amount
            if is_instance_valid(hand.moving_art):record["scale"]=hand.moving_art.scale
        events.append(record)
func _initialize()->void:
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):evidence=arg.trim_prefix("--qa-out=")
    if evidence.is_empty():quit(2);return
    run.call_deferred()
func check(ok:bool,label:String)->void:
    checks+=1
    if not ok:failures.append(label);printerr(label)
func wait(seconds:float)->void:await create_timer(seconds).timeout
func make_hand(id:String,index:int,outbox:="")->Control:
    var hand:Control=Hand.new();root.add_child(hand);hand.size=Vector2(1000,420)
    var spy:=ContactSpy.new();root.add_child(spy);spy.hand=hand
    hand.packed_contents=func(carton:Control):Hand.GiftCarton.packing_tray(carton,false)
    hand.configure(id,index,"Place the item",func(zh:String,_en:String):return zh,spy,outbox)
    return hand
func run()->void:
    root.unfocusable=true;root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900)
    for task:Array in [["somewhere",0,"letter_fold"],["somewhere",2,"letter_seal"],
        ["portfolio",0,"letter_wood"],["portfolio",1,"letter_postage"],["somewhere",4,"letter_slot"],
        ["portfolio",2,"letter_wood","application_parcel"],["maya_private",4,"letter_slot","thanks_closed"]]:
        var hand:=make_hand(task[0],task[1],task[3] if task.size()>3 else "");var spy:ContactSpy=hand.host_sound
        var completion:={"count":0,"at":0}
        hand.handled.connect(func():completion.count+=1;completion.at=Time.get_ticks_usec())
        hand.from_piece.pressed.emit();hand.from_piece.pressed.emit()
        check(spy.events.filter(func(e:Dictionary):return e.kind=="letter_lift").size()==1,"one lift despite repeated pickup "+task[2])
        hand.to_piece.pressed.emit();hand.to_piece.pressed.emit()
        check(spy.events.filter(func(e:Dictionary):return e.kind==task[2]).is_empty(),"contact never plays before movement "+task[2])
        await wait(.55)
        var contacts:Array=spy.events.filter(func(e:Dictionary):return e.kind==task[2])
        check(contacts.size()==1,"one material sound owned by physical contact "+task[2])
        check(completion.count==1,"one completion despite repeated placement "+task[2])
        if not contacts.is_empty():
            var contact:Dictionary=contacts[0]
            check(int(contact.time)<=int(completion.at),"contact is audible before transaction callback "+task[2])
            if hand.crease:check(float(contact.hinge)>.99,"paper sound meets the closed crease "+task[2])
            else:check((contact.position as Vector2).distance_to(contact.target)<.5,"placement sound meets the target "+task[2])
            if task[2]=="letter_postage":
                check((contact.scale as Vector2).is_equal_approx(Vector2.ONE),"the printed stamp keeps its size at contact")
                check(int(completion.at)-int(contact.time)>40000,"postage release does not delay contact sound")
        observations.append({"task":task,"events":spy.events,"completion":completion})
        hand.queue_free();spy.queue_free();await process_frame
    var hand:=make_hand("returned_mayor",0);var spy:ContactSpy=hand.host_sound
    hand.from_piece.pressed.emit();hand.from_piece.position+=Vector2(100,65);hand._return_piece()
    check(spy.events.filter(func(e:Dictionary):return e.kind=="letter_return").is_empty(),"return sound waits for the paper to land")
    await wait(.22)
    var returns:Array=spy.events.filter(func(e:Dictionary):return e.kind=="letter_return")
    check(returns.size()==1,"cancelled placement has one landing sound")
    if not returns.is_empty():check((returns[0].position as Vector2).distance_to(returns[0].home)<.5,"cancel sound matches the original position")
    spy.events.clear();hand._pick();hand.from_piece.position+=Vector2(100,65);hand._return_piece();await wait(.035);hand._pick();await wait(.2)
    check(spy.events.filter(func(e:Dictionary):return e.kind=="letter_return").is_empty(),"regrabbing cancels the obsolete landing sound")
    spy.events.clear();hand._return_piece(false);await wait(.2)
    check(spy.events.is_empty(),"focus recovery stays silent")
    hand.queue_free();spy.queue_free();await process_frame
    hand=make_hand("portfolio",1);spy=hand.host_sound
    hand._pick();hand._place();await wait(.025);hand.queue_free();await process_frame;await wait(.4)
    check(spy.events.filter(func(e:Dictionary):return e.kind=="letter_postage").is_empty(),"closing mid-flight leaves no ghost contact")
    spy.queue_free();await process_frame
    var sound:AudioFeedback=Sound.new();sound.settings_path=evidence.path_join("qa/audio.cfg");root.add_child(sound)
    sound.set_location("post_office",720,true);sound.set_process(false)
    var cues:Array[String]=[];sound.cue_played.connect(func(kind:String,_sample:String):cues.append(kind))
    for index:int in 10:sound._spawn("step","wood_piece.wav",-55,Sound.SFX_BUS)
    check(sound._shots.size()==10,"voice budget is deliberately full")
    sound._spawn("stamp","stamp_1.wav",-18,Sound.SFX_BUS)
    check(cues.count("stamp")==1,"signature stamp remains audible with ten occupied voices")
    check(sound._shots.size()<=10,"active voice budget remains bounded")
    await wait(.07)
    for shot:AudioStreamPlayer in sound._shots:
        if is_instance_valid(shot):shot.stop();shot.queue_free()
    await process_frame;sound._clean_shots();cues.clear()
    for index:int in 10:sound._spawn("camera","camera_shutter_soft.wav",-55,Sound.SFX_BUS)
    sound._spawn("bird_ambient","birds.wav",-35,Sound.AMBIENT_BUS)
    check(not cues.has("bird_ambient"),"a decorative bird cannot evict a full set of player actions")
    sound._spawn("letter_postage","stamp_2.wav",-20,Sound.SFX_BUS)
    check(cues.count("letter_postage")==1,"a fresh material contact is not silently discarded")
    for index:int in 20:sound._spawn("letter_seal","paper_2.wav",-55,Sound.SFX_BUS)
    var playing:int=0
    for child:Node in sound.get_children():
        if child is AudioStreamPlayer and child.playing and not child.is_queued_for_deletion() and child.bus==Sound.SFX_BUS:playing+=1
    check(playing<=12,"short retirement fades remain bounded under a burst")
    sound.shutdown();sound.queue_free();await process_frame;await process_frame
    var report:={"checks":checks,"failures":failures,"observations":observations,"method":"engine timing and source-budget test; not subjective listening"}
    FileAccess.open(evidence.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("POSTAL_CONTACT "+JSON.stringify({"checks":checks,"failures":failures}));quit(0 if failures.is_empty() else 1)
