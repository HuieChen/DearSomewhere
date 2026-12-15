extends Node
## One plucked tine for each paper fold. Each day's little phrase can be
## played in either direction. The last begins with the clock tower phrase.
static var _tine: AudioStreamWAV
var sound
var _last := -100
var _voices: Array[AudioStreamPlayer] = []

static func tine() -> AudioStreamWAV:
    if _tine: return _tine
    const RATE := 22050
    const LENGTH := 17640
    var pcm := PackedByteArray()
    pcm.resize(LENGTH * 2)
    for i in LENGTH:
        var t := float(i) / RATE
        var phase := TAU * 523.251 * t
        var sample := (sin(phase) + .24*sin(phase*2.005)*exp(-9*t) + .13*sin(phase*4.2)*exp(-43*t))
        sample *= smoothstep(0, .003, t) * exp(-6.4*t) * smoothstep(0, .14, .8-t)
        pcm.encode_s16(i*2, roundi(20000 * sample))
    _tine = AudioStreamWAV.new()
    _tine.format = AudioStreamWAV.FORMAT_16_BITS
    _tine.mix_rate = RATE
    _tine.data = pcm
    return _tine

func pluck(semitones: int) -> void:
    if not is_instance_valid(sound) or sound.muted or sound.get_volumes().effects <= 0: return
    var now := Time.get_ticks_msec()
    if now - _last < 42: return
    _last = now
    var voice: AudioStreamPlayer
    for v in _voices:
        if not v.playing:
            voice = v
            break
    if not voice:
        if _voices.size() >= 5: return
        voice = AudioStreamPlayer.new()
        voice.bus = sound.SFX_BUS
        add_child(voice)
        _voices.append(voice)
        voice.stream = tine()
    voice.volume_db = -14.0
    voice.pitch_scale = pow(2.0, semitones / 12.0)
    voice.play()
    sound.cue_played.emit("foldout", str(semitones))
