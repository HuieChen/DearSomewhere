extends SceneTree
## Staged GUI recovery/layout check; real OS observation starts only at native-ready.txt.
const Words=preload("res://scripts/campaign/heirloom_words.gd")
var host:Control
var output:=""
var english:=false
var checks:=0
var paper_cues:=0
var failures:Array[String]=[]
var native_monitor:Node
var photo_receivers:Array=[]
class NativeMonitor extends Node:
    var host:Control
    var entries:Array=[]
    func _input(event:InputEvent)->void:
        if event is InputEventKey and not event.echo:
            entries.append({"kind":"key","ticks_us":Time.get_ticks_usec(),"key":OS.get_keycode_string(event.keycode),"physical":OS.get_keycode_string(event.physical_keycode),"down":event.pressed,"foot":str(host.walker.foot)})
        elif event is InputEventMouseButton:
            entries.append({"kind":"pointer","ticks_us":Time.get_ticks_usec(),"at":str(event.position),"down":event.pressed,"foot":str(host.walker.foot)})
func _initialize()->void:
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):output=arg.trim_prefix("--qa-out=")
        if arg=="--english":english=true
    run.call_deferred()
func check(ok:bool,label:String)->bool:
    checks+=1
    if not ok:failures.append(label);push_error(label)
    return ok
func node(id:String)->Control:return root.find_child(id,true,false) as Control
func settle(seconds:=.2)->void:await create_timer(seconds).timeout
func click_at(point:Vector2)->void:
    point=root.get_final_transform()*point
    var move:=InputEventMouseMotion.new();move.position=point;move.global_position=point
    Input.parse_input_event(move);await process_frame
    for down:bool in [true,false]:
        var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT
        event.position=point;event.global_position=point;event.pressed=down
        event.set_meta("qa_synthetic",true);Input.parse_input_event(event);await process_frame
    await settle()
func click(id:String)->void:
    var target:=node(id)
    if not check(is_instance_valid(target) and target.is_visible_in_tree(),"visible "+id):return
    await click_at(target.get_global_rect().get_center())
func key(code:Key)->void:
    for down:bool in [true,false]:
        var event:=InputEventKey.new();event.keycode=code;event.physical_keycode=code;event.pressed=down
        event.set_meta("qa_synthetic",true);Input.parse_input_event(event);await process_frame
    await settle()
func scene_ready()->void:
    var ceiling:=Time.get_ticks_msec()+15000
    while host.busy and Time.get_ticks_msec()<ceiling:await process_frame
    check(not host.busy,"staged scene becomes ready")
func check_loft_targets_clear(label:String)->void:
    var loft:=node("PostalSecondFloor")
    var surfaces:Array[Control]=[node("ToggleWords")]
    if node("WordRows").is_visible_in_tree():surfaces.append(node("WordRows"));surfaces.append(node("CloseWords"))
    var targets:Array=loft.find_children("*","BaseButton",true,false)
    targets.append_array(node("AuthoredQuickbar").buttons.values())
    targets.append(node("OpenTasks"))
    for target in targets:
        if not target.is_visible_in_tree() or target.disabled:continue
        for surface in surfaces:
            check(not surface.get_global_rect().grow(4).intersects(target.get_global_rect()),label+" leaves "+str(target.name)+" visible and clickable")
func snapshot(label:String)->void:
    await RenderingServer.frame_post_draw
    var pixels:=root.get_texture().get_image()
    pixels.convert(Image.FORMAT_RGBA8)
    var path:=output+"/"+label+".png"
    check(pixels.save_png(path)==OK,"actual frame saved: "+label)
    var reread:=Image.new()
    var read_ok:=reread.load(path)==OK
    if read_ok:reread.convert(Image.FORMAT_RGBA8)
    check(read_ok and reread.get_size()==pixels.get_size() and reread.get_data()==pixels.get_data(),"frame pixels survive disk read-back: "+label)
    var geometry:Array=[]
    for child in node("WordRows").get_children():
        if child is Label:geometry.append({"name":child.name,"rect":str(child.get_rect()),"minimum":str(child.get_combined_minimum_size()),"font_height":child.get_theme_font("font").get_height(child.get_theme_font_size("font_size")),"line_spacing":child.get_theme_constant("line_spacing")})
    FileAccess.open(output+"/"+label+"-proof.json",FileAccess.WRITE).store_string(JSON.stringify({"day":host.campaign.journey.state.day,"view":host.view,"captured_image_size":str(pixels.get_size()),"texture_reported_size":str(root.get_texture().get_size()),"window_size":str(root.size),"words":Words.read(host.campaign.journey).words,"expanded":node("WordRows").is_visible_in_tree(),"ledger_rect":str(node("EarnedWords").get_global_rect()),"close_rect":str(node("CloseWords").get_rect()),"geometry":geometry,"ticks_us":Time.get_ticks_usec()}))
func run()->void:
    if output.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
    root.mode=Window.MODE_WINDOWED;root.unfocusable=true;root.always_on_top=false
    root.position=Vector2i(-12000,-12000);root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=load("res://scripts/rebuild/final_playable.gd").new()
    host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900);current_scene=host
    host.sound.cue_played.connect(func(kind:String,_sample:String):
        if kind=="paper":paper_cues+=1)
    host.core.new_game();host.campaign.journey.new_journey()
    var journey=host.campaign.journey
    journey.state.day=5;journey.state.intro_seen=true;journey.state.briefings={"5":true}
    journey.state.evidence.attic_key="key"
    journey.state.evidence.notebook="UI-only setup: received Grandma's notebook"
    host.preferences.values.language="en" if english else "zh"
    check(Words.write(journey,{"collected":true,"words":Words.WORDS.duplicate(),"order":Words.WORDS.duplicate()}),"staged word save succeeds")
    host._world("post_office")
    var deadline:=Time.get_ticks_msec()+15000
    while (host.busy or node("ToggleWords")==null) and Time.get_ticks_msec()<deadline:await process_frame
    await settle(.4)
    FileAccess.open(output+"/ready.txt",FileAccess.WRITE).store_string("Automatic GUI checks running; no OS acceptance implied")
    if not check(node("ToggleWords")!=null,"word count has a real hit target"):finish();return
    var before:Dictionary=journey.state.heirloom.duplicate(true)
    for dimensions:Vector2i in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
        root.size=dimensions;await settle(.15)
        var ledger:=node("EarnedWords")
        check(ledger.is_visible_in_tree() and ledger.size.y==52,"resting count remains compact")
        check(not node("WordRows").is_visible_in_tree(),"nine strips do not occupy the resting world")
        await snapshot("compact-"+str(dimensions.x))
        var before_cues:=paper_cues
        await click("ToggleWords")
        check(paper_cues-before_cues==1,"opening the paper emits one paper cue")
        check(node("WordRows").is_visible_in_tree() and node("CloseWords").is_visible_in_tree(),"opening exposes the slips and visible close")
        check(node("CloseWords").get_global_rect().position.x>=node("WordRows").get_global_rect().end.x,"close tab clears the unfolded paper")
        check(node("ToggleWords").get_meta("navigation_mark")=="▲","opened count uses the shared triangle")
        check(ledger.get_global_rect().position.y>=node("OpenTasks").get_global_rect().end.y,"slips sit below the task paper")
        check(ledger.get_global_rect().end.y<700,"nine lines leave the floor objects clear")
        for word:String in Words.WORDS:
            var row:=node("EarnedWord"+word) as Label
            check(row!=null and row.is_visible_in_tree() and row.text==word,"original puzzle word stays intact: "+word)
            if row==null:continue
            var face:=row.get_theme_font("font")
            var point_size:=row.get_theme_font_size("font_size")
            var ink:=face.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,point_size)
            check(ink.x<=row.size.x and face.get_height(point_size)<=row.size.y+.5,"the actual word ink fits: "+word)
            check(node("WordRows").get_global_rect().encloses(row.get_global_rect()),"word stays on the opened paper: "+word)
            var index:int=Words.WORDS.find(word)
            if index>0:check(node("EarnedWord"+Words.WORDS[index-1]).get_global_rect().end.y<=row.get_global_rect().position.y,"neighboring ink lines remain separate")
            if not english:check(node("WordMeaning"+word)!=null,"Chinese explanation accompanies "+word)
        await snapshot("expanded-"+str(dimensions.x))
        await key(KEY_ESCAPE)
        check(not node("WordRows").is_visible_in_tree() and not is_instance_valid(host.modal),"Escape closes only the slips")
    await click("ToggleWords");await click("CloseWords")
    check(not node("WordRows").is_visible_in_tree(),"visible cross folds the slips")
    await click("ToggleWords")
    await click_at(Vector2(1050,840))
    check(not node("WordRows").is_visible_in_tree(),"a new world click folds the paper")
    check(journey.state.heirloom==before,"reading and closing never reorder the puzzle or rewrite its save")
    check(Words.write(journey,{"collected":true,"words":["Wander"],"order":["Wander"]}),"prepare one existing strip")
    await settle(.2)
    check(Words.earn(host.campaign,"Observe","case_mark"),"new observation can be earned normally")
    await settle(.45)
    check(node("EarnedWordObserve").is_visible_in_tree(),"new strip is actually seen on arrival")
    await snapshot("new-word")
    await settle(3.0)
    check(not node("WordRows").is_visible_in_tree(),"arrival feedback returns to the compact count")
    await click("ToggleWords");await settle(3.0)
    check(node("WordRows").is_visible_in_tree(),"a player-opened list does not close on a timer")
    await click("CloseWords")
    check(Words.write(journey,{"collected":true,"words":Words.WORDS.duplicate(),"order":Words.WORDS.duplicate()}),"restore nine original strips")
    await settle(.2)
    for day in range(1,6):
        journey.state.day=day;journey.state.briefings={str(day):true}
        # UI staging must include tonight's actual affordances; an incomplete
        # day only spawns earlier keepsakes and hid the original photo blocker.
        for event:Dictionary in journey.catalog.events:
            if int(event.day)==day and not event.get("optional",false):journey.state.events[event.id].done=true
        var count:=mini(9,day*2)
        var gathered:Array=Words.WORDS.slice(0,count)
        if day==4:gathered.erase("Rest");count=gathered.size()
        if day==5:journey.state.flags.last_letter_place="attic"
        check(Words.write(journey,{"collected":true,"words":gathered,"order":gathered.duplicate()}),"staged day keeps the original word IDs")
        host._world("post_office");await scene_ready();await settle(.2)
        check(node("ToggleWords").text.ends_with("%d/9"%count),"day %d count follows the saved words"%day)
        check(not node("WordRows").is_visible_in_tree(),"day %d street remains compact"%day)
        await click("ToggleWords");await snapshot("day-%d-street"%day);await key(KEY_ESCAPE)
        host._post_office_room(1);await scene_ready();host.campaign.open_attic();await scene_ready();await settle(.2)
        check(node("ToggleWords").text.ends_with("%d/9"%count),"day %d loft shows the same saved count"%day)
        check_loft_targets_clear("day %d collapsed count"%day)
        await click("ToggleWords");check_loft_targets_clear("day %d opened paper"%day)
        await snapshot("day-%d-loft"%day);await click("CloseWords")
        check(not node("WordRows").is_visible_in_tree(),"day %d loft closes normally"%day)
        if day==2:
            var photo_id:=""
            for index in journey.catalog.nights[1].objects.size():
                if journey.catalog.nights[1].objects[index].get("photo","")=="departure_photo":photo_id="AtticObject_"+str(index)
            check(not photo_id.is_empty(),"departure photograph has its real nightly target")
            var received:={"photo":0,"word_count":0}
            node(photo_id).pressed.connect(func():received.photo+=1)
            node("ToggleWords").pressed.connect(func():received.word_count+=1)
            for opened:bool in [false,true]:
                if opened:await click("ToggleWords")
                var before_photo:int=received.photo
                var before_words:int=received.word_count
                await click(photo_id);await settle(.5)
                photo_receivers.append({"expanded_before":opened,"photo_received":received.photo-before_photo,"word_count_received":received.word_count-before_words,"view":host.view,"modal":str(host.modal.name) if is_instance_valid(host.modal) else "none"})
                FileAccess.open(output+"/photo-input.json",FileAccess.WRITE).store_string(JSON.stringify(photo_receivers,"  "))
                check(received.photo==before_photo+1 and received.word_count==before_words,"D2 click is actually received by the photograph, not the word count")
                if not check(node("PhotoTurn")!=null,"D2 actual photo click opens the photograph with count "+("expanded" if opened else "collapsed")):
                    await snapshot("blocked-departure");finish();return
                await click("PhotoTurn");await settle(.3)
                check(node("KeepBesideLetter")!=null,"the photograph really turned to its back")
                if journey.state.flags.get("writing_photo","")!="departure_photo":await click("KeepBesideLetter")
                await snapshot("departure-reachable-"+str(opened))
                await click("SheetAction_0");await settle(.3)
                check(node("PostalSecondFloor")!=null and not is_instance_valid(host.modal),"putting the photograph back returns to the same loft")
                check(journey.state.flags.get("writing_photo","")=="departure_photo","the photo stays saved beside the letter after either HUD state")
        if day==4:
            await click("ToggleWords")
            await click("PillowSlip");await settle(.3)
            check("Rest" in Words.read(journey).words and node("PillowSlip")==null,"D4 original pillow slip can be taken with the word paper open")
            check_loft_targets_clear("D4 after collecting the real slip")
            await snapshot("pillow-reachable")
            if node("WordRows").is_visible_in_tree():await click("CloseWords")
    if not failures.is_empty():finish();return
    if "--qa-ui-only" in OS.get_cmdline_user_args():finish();return
    host._world("post_office");await scene_ready();await settle(.2)
    native_monitor=NativeMonitor.new();native_monitor.host=host;root.add_child(native_monitor)
    root.size=Vector2i(1120,630);root.position=Vector2i(30,40);root.unfocusable=false
    root.title="Dear Somewhere - Word slips check"
    FileAccess.open(output+"/native-ready.txt",FileAccess.WRITE).store_string("Automatic checks complete; waiting for actual OS observation")
    var native_deadline:=Time.get_ticks_msec()+180000
    while not FileAccess.file_exists(output+"/stop.txt") and Time.get_ticks_msec()<native_deadline:
        FileAccess.open(output+"/live-state.json",FileAccess.WRITE).store_string(JSON.stringify({"expanded":node("WordRows").is_visible_in_tree(),"focus":root.has_focus(),"foot":str(host.walker.foot),"language":"en" if english else "zh","checks":checks,"failures":failures}))
        if FileAccess.file_exists(output+"/capture.txt"):
            var label:=FileAccess.get_file_as_string(output+"/capture.txt").strip_edges().validate_filename().left(64)
            await snapshot(label);DirAccess.remove_absolute(output+"/capture.txt")
        await settle(.1)
    check(FileAccess.file_exists(output+"/stop.txt"),"native observation ended explicitly")
    finish()
func finish()->void:
    if is_instance_valid(native_monitor):FileAccess.open(output+"/native-input.json",FileAccess.WRITE).store_string(JSON.stringify({"events":native_monitor.entries,"foot_after":str(host.walker.foot),"expanded_after":node("WordRows").is_visible_in_tree(),"recorded_not_inferred":true},"  "))
    FileAccess.open(output+"/receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures,"method":"Staged GPU GUI checks plus separately observed native session; no native PASS inferred from this receipt","language":"en" if english else "zh","render_size":str(root.get_texture().get_size()),"audio_driver":AudioServer.get_driver_name()},"  "))
    host.sound.shutdown();print("WORD_LEDGER ",checks," failures=",failures)
    var retired:=Time.get_ticks_msec()+1500
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<retired:await process_frame
    if is_instance_valid(native_monitor):native_monitor.queue_free()
    host.queue_free();await process_frame
    quit(0 if failures.is_empty() else 1)
