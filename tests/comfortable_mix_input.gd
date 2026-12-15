extends SceneTree
## Record the actual game buses before the isolated process's output fader.
const Sound = preload("res://scripts/ui/audio_feedback.gd")
const Tuner = preload("res://scripts/campaign/arthur_radio_tuner.gd")
var sound: AudioFeedback
var out := ""
var taps := {}
var levels := {}
var contacts := []
var failed: Array[String] = []
var checks := 0

func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
    if out.is_empty():quit(2);return
    run.call_deferred()

func check(ok:bool, reason:String) -> void:
    checks+=1
    if not ok:failed.append(reason)

func wait_s(seconds:float) -> void:
    await create_timer(seconds,true,false,true).timeout

func start() -> void:
    for tap:AudioEffectCapture in taps.values():tap.clear_buffer()

func finish_clip(label:String) -> void:
    var row:Dictionary={}
    for bus:String in taps:
        var tap:AudioEffectCapture=taps[bus]
        var frames:=tap.get_buffer(tap.get_frames_available())
        var energy:=0.0
        var peak:=0.0
        var pcm:=PackedByteArray()
        var saving:=bus=="Master"
        if saving:pcm.resize(frames.size()*4)
        for i in frames.size():
            var frame:Vector2=frames[i]
            energy+=frame.length_squared()
            peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
            if saving:
                pcm.encode_s16(i*4,clampi(roundi(frame.x*32767),-32768,32767))
                pcm.encode_s16(i*4+2,clampi(roundi(frame.y*32767),-32768,32767))
        var rms:=sqrt(energy/maxi(1,frames.size()*2))
        row[bus]={"frames":frames.size(),"peak":peak,"rms":rms}
        if saving:
            check(frames.size()>5000 and peak<.85,label+" output and headroom")
            var clip:=AudioStreamWAV.new()
            clip.format=AudioStreamWAV.FORMAT_16_BITS
            clip.mix_rate=int(AudioServer.get_mix_rate())
            clip.stereo=true
            clip.data=pcm
            check(clip.save_to_wav(out.path_join(label+".wav"))==OK,label+" file")
    levels[label]=row
    print("MIX ",label," ",row.Master.frames," frames, peak ",row.Master.peak)
    if label=="quiet":check(row.Master.peak<.00001,"muted output")
    else:check(row.Master.peak>.0001,label+" audible")

func run() -> void:
    check(AudioServer.get_driver_name()!="Dummy","actual sound driver")
    AudioServer.set_bus_volume_db(0,-80.0)
    var baseline := "--compare-original" in OS.get_cmdline_user_args()
    sound=Sound.new()
    sound.settings_path=out.path_join("isolated.cfg")
    root.add_child(sound)
    sound.set_volumes(.75,.85,.85)
    sound._rng.seed=804
    for bus:String in ["Master",Sound.MUSIC_BUS,Sound.AMBIENT_BUS]:
        var tap:=AudioEffectCapture.new()
        tap.buffer_length=12
        AudioServer.add_bus_effect(AudioServer.get_bus_index(bus),tap)
        taps[bus]=tap
    start()
    await wait_s(2.3)
    finish_clip("shore")
    check(not sound.music.playing,"no guitar on cover")
    sound.set_opening_active(true)
    sound.set_location("post_office",540,true)
    await wait_s(.35)
    check(not sound.music.playing,"no guitar under opening")
    sound.set_opening_active(false)
    await wait_s(.45)
    check(sound.music.playing,"guitar after handoff")
    var voice:=sound.music.get_stream_playback().get_instance_id()
    sound.set_volumes(0,.85,0)
    await wait_s(.22)
    start()
    for cue:String in ["paper","flip","snap","stamp","door","door_close","tarot_shuffle","tarot_deal","tarot_slide","tarot_place","tarot_settle"]:
        var onset:int=taps["Master"].get_frames_available()
        sound.play(cue)
        var shot:AudioStreamPlayer=sound._shots.back()
        contacts.append({"cue":cue,"at":onset,"gain_db":shot.volume_db})
        if not baseline and cue in ["door","tarot_slide","tarot_deal","tarot_place"]:
            check(shot.volume_db<=-12.0 and shot.volume_db>=-24.0,cue+" keeps a soft, audible contact")
        await wait_s(.57)
    finish_clip("contacts")
    await wait_s(.24)
    start()
    for k in 5:
        sound.play("paper")
        sound.play("letter_lift")
        sound.play("sheet_turn")
        await wait_s(.14)
    await wait_s(.85)
    finish_clip("quick")
    if not baseline:
        sound._spawn("paper","paper_1.wav",-15,Sound.SFX_BUS)
        check(is_equal_approx(sound._shots.back().volume_db,-15),"first touch has normal gain")
        sound._spawn("letter_lift","paper_1.wav",-15,Sound.SFX_BUS)
        check(sound._shots.back().volume_db<=-20.9,"identical attack softened")
        sound._spawn("letter_address","paper_2.wav",-15,Sound.SFX_BUS)
        check(sound._shots.back().volume_db>=-24.0,"dense group stays audible")
    sound.set_volumes(.75,.85,.85)
    sound.set_location("chess_stall",900,false)
    var radio:=Tuner.new()
    radio.name="ArthurRadioTuner"
    root.add_child(radio)
    radio.configure(.73,"--english" in OS.get_cmdline_user_args(),func():pass)
    sound.focus_surface(radio)
    await wait_s(.95)
    start()
    await wait_s(2.0)
    finish_clip("tune")
    check(radio._receiving and radio._station==2,"station holds")
    if not baseline:
        check(sound.music.volume_db<-36.0,"the second guitar stays behind the tune")
        check(levels.tune[Sound.AMBIENT_BUS].rms>levels.tune[Sound.MUSIC_BUS].rms*1.8,"audible clue is distinct from the score")
    start()
    for at:float in [.355,.89,.24,.48,.73]:
        radio._tune(at)
        await wait_s(.39)
    radio._hear_again()
    await wait_s(.87)
    radio._tune(.89)
    await wait_s(.57)
    finish_clip("dial")
    if not baseline:
        check(not radio._sample.playing and radio._station==4,"no reference voice left behind")
        radio._tune(.04)
        await wait_s(.32)
        var active_hiss:float=radio._noise.volume_db
        await wait_s(2.0)
        check(radio._noise.volume_db<active_hiss-9.0,"hiss recedes at rest")
    sound.set_volumes(.75,.85,0)
    await wait_s(.9)
    check(sound.music.volume_db>-22,"silent radio leaves music alone")
    sound.set_muted(true)
    await wait_s(.22)
    start()
    radio._hear_again()
    sound.play("stamp")
    await wait_s(.43)
    finish_clip("quiet")
    radio.queue_free()
    sound.set_muted(false)
    sound.set_volumes(.75,.85,.85)
    await wait_s(1.25)
    check(sound.music.get_stream_playback().get_instance_id()==voice and sound.music.volume_db>-15,"original continuous guitar restored")
    for bus:String in taps:
        var idx:=AudioServer.get_bus_index(bus)
        AudioServer.remove_bus_effect(idx,AudioServer.get_bus_effect_count(idx)-1)
    sound.shutdown()
    await wait_s(.38)
    FileAccess.open(out.path_join("mix.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failed,"driver":AudioServer.get_driver_name(),"levels":levels,"contacts":contacts},"  "))
    print("COMFORT_MIX ",checks," failures=",failed)
    quit(0 if failed.is_empty() else 1)
