extends SceneTree
## Run with isolated user data and a real-time audio mixer. A second play
## on the same tick must not double the cue. Ambient birds run on a separate
## schedule, so keep their clock idle while counting these nine actions.
const Feedback=preload("res://scripts/ui/audio_feedback.gd")
var names:Array=[]
var failed:=0
func _initialize()->void:
    check.call_deferred()
func check()->void:
    var audio:=Feedback.new()
    audio.settings_path="user://qa/foley26.cfg"
    root.add_child(audio)
    audio.set_process(false)
    audio.cue_played.connect(func(k:String,s:String):names.append([k,s]))
    var ix:=AudioServer.get_bus_index("SolmereFoley")
    if ix<0:
        push_error("SolmereFoley is missing")
        quit(1)
        return
    var monitor:=AudioEffectCapture.new()
    monitor.buffer_length=1.5
    AudioServer.add_bus_effect(ix,monitor)
    await create_timer(.45).timeout
    for kind:String in ["paper_touch","paper_stop","letter_fold","letter_slide","tool","loupe_rest","sheet_turn","letter_postage","letter_slot"]:
        names.clear()
        monitor.clear_buffer()
        audio.play(kind)
        audio.play(kind)
        await create_timer(.68).timeout
        var frames:=monitor.get_buffer(monitor.get_frames_available())
        var peak:=0.0
        for frame in frames:
            peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
        if names.size()!=1 or names[0][0]!=kind or peak<0.0001 or peak>=1.0:
            failed+=1
        print("AUDIBLE ",kind," ",names," ",frames.size()," ",peak)
    AudioServer.remove_bus_effect(ix, AudioServer.get_bus_effect_count(ix)-1)
    audio.shutdown()
    await create_timer(.3).timeout
    audio.queue_free()
    await process_frame
    print("AUDIO_26 errors=",failed)
    quit(int(failed>0))
