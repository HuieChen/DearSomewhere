extends SceneTree
## Test the physical feedback and its actual effects-only mix. No music capture.
const Audio = preload("res://scripts/ui/audio_feedback.gd")
const Work = preload("res://scripts/campaign/sealed_address_work.gd")
const Sheet = preload("res://scripts/campaign/first_letter_sheet.gd")
var heard:Array[String]=[]
var files:Array[String]=[]
var errors:Array[String]=[]
var checks:=0
var out:=""
var sound:AudioFeedback

func _initialize()->void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
    run.call_deferred()

func check(condition:bool,label:String)->void:
    checks+=1
    if not condition:
        errors.append(label)
        push_error(label)

func wait(t:float)->void:
    await create_timer(t).timeout

func run()->void:
    if out.is_empty() or not OS.get_user_data_dir().contains("task-slip-qa"):quit(2);return
    root.unfocusable=true
    sound=Audio.new()
    root.add_child(sound)
    sound.set_volumes(0.0,1.0,0.0)
    sound.cue_played.connect(func(kind:String,file:String):
        heard.append(kind)
        files.append(file))
    var bus:=AudioServer.get_bus_index(Audio.SFX_BUS)
    var capture:=AudioEffectCapture.new()
    capture.buffer_length=2.0
    AudioServer.add_bus_effect(bus,capture)
    await wait(.22)
    for kind:String in ["task_arrive","task_check","paper_stop","paper_touch","brush_pass","note_write"]:
        for path:String in Audio.POOLS[kind]:
            var resource:=sound._stream(path)
            check(resource!=null and resource.get_length()>.08 and resource.get_length()<.6,"real short local contact: "+path)
    sound.control_feedback("paper")
    sound.dialogue_feedback("flip")
    await wait(.40)
    check(heard==["dialogue_turn"] and files[0].begins_with("stationery/touch_"),"a spoken line has one short contact")
    sound.control_feedback("paper")
    sound.play("map")
    await wait(.20)
    check(heard==["dialogue_turn","map"],"a map opening does not double the button sound")
    sound.control_feedback("paper")
    await wait(.22)
    check(heard.size()==3 and heard.back()=="paper","plain button retains a quiet response")
    await wait(1.45)
    heard.clear()
    files.clear()
    var pcm:=PackedByteArray()
    for kind:String in ["dialogue_turn","dialogue_turn","task_arrive","task_check","task_check","paper_touch","paper_stop","brush_pass","note_write"]:
        var n:=heard.size()
        capture.clear_buffer()
        for i in 8:sound.play(kind)
        await wait(.76)
        check(heard.size()==n+1 and heard.back()==kind,"one contact: "+kind)
        var frames:=capture.get_buffer(capture.get_frames_available())
        var peak:=0.0
        var start:=pcm.size()
        pcm.resize(start+frames.size()*2)
        for i in frames.size():
            var value:float=(frames[i].x+frames[i].y)*.5
            peak=maxf(peak,absf(value))
            pcm.encode_s16(start+i*2,roundi(clampf(value,-1,1)*32767))
        check(frames.size()>8000 and peak>.001 and peak<.98,"audible PCM without overload: "+kind)
        if kind=="dialogue_turn":
            check(sound._stream(files.back()).get_length()<.20 and peak<.04,"short and soft dialogue contact")
        if kind=="task_check":check(peak<.10,"pencil stays under the original sharp attack")
        print(kind," peak=",peak," frames=",frames.size())
    check(files.size()==9 and files[0]!=files[1] and files[3]!=files[4],"vary dialogue and pencil takes")
    var wav:=AudioStreamWAV.new()
    wav.mix_rate=int(AudioServer.get_mix_rate())
    wav.format=AudioStreamWAV.FORMAT_16_BITS
    wav.data=pcm
    check(wav.save_to_wav(out.path_join("stationery.wav"))==OK,"save isolated bus")
    heard.clear()
    sound.set_volumes(0,0,0)
    capture.clear_buffer()
    for kind:String in ["dialogue_turn","task_arrive","task_check","paper_stop","paper_touch","brush_pass","note_write"]:sound.play(kind)
    await wait(.38)
    check(heard.is_empty(),"effects volume zero creates no voices")
    var silence:=0.0
    for frame in capture.get_buffer(capture.get_frames_available()):silence=maxf(silence,frame.length())
    check(silence<.00001,"no stale tail")
    AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
    sound.set_volumes(0,1,0)
    var desk:=Control.new()
    root.add_child(desk)
    desk.size=Vector2(1100,700)
    var brush:=Work.new()
    desk.add_child(brush)
    brush.size=Vector2(960,420)
    brush.configure("mayor:0",{},false)
    brush.fragment_contact.connect(sound.play)
    brush.take(Vector2(2,3))
    check(heard==["paper_stop"] and not brush.grabbed and brush.progress.done.is_empty(),"a wrong grab only redirects")
    brush.take(brush.BRUSH_HOME)
    brush.move_to(brush.BRUSH_HOME+Vector2(0,25))
    check(heard==["paper_stop","paper_touch"],"grip responds, clean desk stays quiet")
    brush.move_to(brush.dust_at(0)-brush.BRISTLES)
    brush.move_to(brush.dust_at(0)-brush.BRISTLES+Vector2(35,0))
    check(heard.count("brush_pass")==1,"dust contact, no repeated sound within the stroke")
    await wait(.46)
    var before:=heard.size()
    for i in 12:brush.move_to(brush.pointer)
    check(heard.size()==before,"resting tool does not repeat")
    brush.queue_free()
    await process_frame
    var mask:=Work.new()
    desk.add_child(mask)
    mask.size=Vector2(960,420)
    mask.configure("cici_forward:0",{},false)
    mask.fragment_contact.connect(sound.play)
    heard.clear()
    mask.take(mask.home())
    mask.move_to(mask.ORIGIN+mask.PLATE*.5)
    for i in 5:mask.move_to(mask.pointer)
    check(heard==["letter_lift","paper_touch"] and not mask.finished,"register at the corner marks without completing too early")
    mask.cancel_mask()
    check(not mask.finished and mask.mask_at!=mask.ORIGIN,"alignment may be cancelled")
    mask.queue_free()
    await wait(.81)
    var sheet:=Sheet.new()
    desk.add_child(sheet)
    sheet.size=desk.size
    sheet.configure(Sheet.Phase.INSIDE)
    sheet.cue.connect(sound.play)
    heard.clear()
    var press:=InputEventMouseButton.new()
    press.position=sheet._visible_insert().get_center()
    press.pressed=true
    press.button_index=MOUSE_BUTTON_LEFT
    sheet._gui_input(press)
    for i in 12:sheet._track(press.position+Vector2(0,40+i))
    check(heard==["paper_touch","paper_stop"] and is_zero_approx(sheet.progress),"one soft stop on a downward tug")
    sheet._track(press.position+Vector2(0,-105))
    check(sheet.progress>.6 and not sheet.completing,"recover within the same gesture")
    desk.queue_free()
    sound.shutdown()
    await wait(.18)
    print("STATIONERY checks=",checks," failures=",errors)
    quit(0 if errors.is_empty() else 1)
