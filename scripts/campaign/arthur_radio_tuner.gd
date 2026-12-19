extends Control

signal tuned
signal cue(kind: String)
signal redraw

const UI := preload("res://scripts/ui/paper_ui.gd")
const Reconciliation := preload("res://scripts/campaign/postal_reconciliation.gd")
const Props := preload("res://scripts/campaign/desk_props.gd")
# Local pixels of the radio cut. The glass, pointer, and hit areas
# share the same uniform transform as the painted cabinet.
const ORIGIN := Vector2(286,179)
const ZOOM := .6
const RADIO := Rect2(ORIGIN,Vector2(Props.RADIO_CUT.size)*ZOOM)
const SCALE := Rect2(ORIGIN+Vector2(129,247)*ZOOM,Vector2(906,74)*ZOOM)
const KNOB := ORIGIN+Vector2(919,540)*ZOOM
const KNOB_RADIUS := 147.0*ZOOM
# Same three local pitches, in different orders. The two halves matter.
const STATIONS := [.24,.48,.73,.355,.89]
const SONG := 2
const PHRASES := [[0,1,2,0,1,2],[0,1,2,2,1,0],[2,0,1,0,1,2]]
const BAR := 4.0
const STEP := .56
const SAMPLE_AT := 16.0
const SIGNALS := [
    "res://assets/audio/foley/wind_bed.ogg",
    "res://assets/audio/bell.wav",
    "res://assets/audio/afternoon.wav",
]
const AUDIO_LEVELS := [-25.0,-26.0,-17.0,-17.0,-17.0]
const WIDTH := .092
const HOLD_SECONDS := .26
const INK := Color("62422e")

var locale: bool
var _keyboard:=false
var frequency := .08
var _held := -1
var _last_angle := 0.0
var _settled := 0.0
var _station := -1
var _receiving := false
var _bell_wait := 0.0
var _idle_time := 0.0
var _reference_on := false
var _audio: Array[AudioStreamPlayer] = []
var _noise: AudioStreamPlayer
var _sample: AudioStreamPlayer
var _listen: Button
var _air: Control
var _last_signal := -1
var _visited: Dictionary = {}
var _status: Label
var _completed := false
var _dismiss: Callable

func text(zh: String, en: String) -> String:
    return en if locale else zh

func configure(initial: float, in_english: bool, dismiss: Callable, prepared:Dictionary={}) -> void:
    locale = in_english
    _dismiss = dismiss
    frequency = clampf(initial,0,1)
    # Approach the chess table before tuning. Crop the centre of the painted
    # table to the camera field so the street never cuts across the dial.
    var desk:=TextureRect.new()
    desk.name="ChessTableCloseup"
    var top:=AtlasTexture.new()
    top.atlas=Props.table()
    top.region=Rect2(top.atlas.get_size()*Vector2(.14,.27),top.atlas.get_size()*Vector2(.72,.47))
    desk.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    desk.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
    desk.texture=top
    desk.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(desk,self,Rect2(0,0,1600,900))
    modulate.a=0.0
    create_tween().set_trans(Tween.TRANS_SINE).tween_property(self,"modulate:a",1.0,.27)
    var contact := Control.new()
    contact.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(contact,self,Rect2(0,0,1600,900))
    contact.draw.connect(func():
        contact.draw_set_transform(Vector2(635,652),0,Vector2(1,.10))
        contact.draw_circle(Vector2.ZERO,314,Color(.17,.095,.057,.20),true,-1,true))
    var cabinet := TextureRect.new()
    cabinet.name="RadioCabinet"
    cabinet.texture=Props.radio()
    cabinet.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    cabinet.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    cabinet.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(cabinet,self,RADIO)
    var print := Control.new()
    print.mouse_filter = Control.MOUSE_FILTER_IGNORE
    UI.place(print,self,Rect2(0,0,1600,900))
    print.draw.connect(_draw_dial.bind(print))
    redraw.connect(print.queue_redraw)
    var scale_input := _input_surface("RadioScale",SCALE.grow(16),text("沿刻度找台","Search the tuning scale"))
    scale_input.gui_input.connect(_radio_input.bind(0))
    var dial := _input_surface("TuneRadioDial",Rect2(KNOB-Vector2.ONE*KNOB_RADIUS,Vector2.ONE*KNOB_RADIUS*2.0),text("转动调谐旋钮","Turn the tuning knob"))
    dial.gui_input.connect(_radio_input.bind(1))
    var note := UI.paper_leaf(self,Rect2(1036,286,378,360),Color("f5ebd6"))
    note.pivot_offset=note.size*.5
    note.rotation=-.035
    Reconciliation.ink(note,text("棋摊   ·   Arthur","Chess table  ·  Arthur"),Rect2(24,12,330,39),25)
    var directions:=Reconciliation.ink(note,text("转动旋钮，找这段曲子。","Tune in to this melody."),Rect2(24,54,330,38),21,INK)
    directions.name="RadioDirections"
    _listen=UI.ink_action(note,"",Rect2(19,101,340,76),_hear_again)
    _listen.name="ReplayArthurTune"
    _listen.accessibility_name=text("试听曲子。低中高，低中高。","Play tune. Low, middle, high. Low, middle, high.")
    _listen.draw.connect(_draw_phrase.bind(_listen,true))
    redraw.connect(_listen.queue_redraw)
    Reconciliation.ink(note,text("收音机","On air"),Rect2(24,181,330,34),19,INK)
    _air=Control.new()
    _air.name="BroadcastNotes"
    _air.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(_air,note,Rect2(19,213,340,76))
    _air.draw.connect(_draw_phrase.bind(_air,false))
    redraw.connect(_air.queue_redraw)
    _status=Reconciliation.ink(note,"",Rect2(24,226,330,46),20,INK)
    _status.name="RadioReception"
    var confirm := UI.ink_action(note,text("记下频率","Save frequency"),Rect2(22,294,334,53),_keep_station)
    confirm.name="ConfirmRadioStation"
    var close := UI.paper_action(self,"×",Rect2(1420,110,75,66),request_close)
    close.name="CloseRadioTuner"
    close.accessibility_name=text("放下收音机","Put the radio down")
    _install_audio(prepared)
    _describe_signal()
    dial.grab_focus()

func _input_surface(id: String, rect: Rect2, caption: String) -> Control:
    var control := Control.new()
    control.name = id
    control.focus_mode = Control.FOCUS_ALL
    control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    control.accessibility_name = caption
    control.accessibility_description = text("拖动或用左右方向键调谐。","Drag or use the left and right arrows to tune.")
    UI.place(control,self,rect)
    return control

func _hear_again() -> void:
    if _completed or not _sample.stream:return
    _reference_on = not _reference_on
    if _reference_on:
        _sample.volume_db = -48.0
        _sample.play()
    else:
        _last_signal = -1
    _describe_signal()

func _draw_phrase(paper: Control, example: bool) -> void:
    if not is_instance_valid(_sample):return
    var ink := INK if example else Color("3f5a50")
    var playing := _reference_on
    if example:
        var button_ink := Color("9b4332") if _listen.is_hovered() or playing else ink
        if playing:
            for x in [20,30]:
                paper.draw_line(Vector2(x,27),Vector2(x,49),button_ink,5,true)
        else:
            paper.draw_colored_polygon(PackedVector2Array([Vector2(17,25),Vector2(37,38),Vector2(17,51)]),button_ink)
    elif not _receiving or _station<SONG or not _status.text.is_empty():
        return
    var order:Array=PHRASES[0 if example else _station-SONG]
    var source:AudioStreamPlayer=_sample if example else _audio[_station]
    var t:=fposmod(source.get_playback_position(),BAR)
    var beat:=int(t/STEP) if source.playing and example==playing else -1
    for i in 3:
        var y:=55.0-16*i
        paper.draw_line(Vector2(54,y),Vector2(322,y),Color(ink,.29),1.6,true)
    for i in 6:
        var at:=Vector2(78+i*42+(12 if i>=3 else 0),55-int(order[i])*16)
        var current:bool=beat==i
        var pen:=Color("9b4332") if current else ink
        paper.draw_line(at+Vector2(6,0),at+Vector2(6,-17),pen,2.4,true)
        paper.draw_set_transform(at,-.24,Vector2(1.2,.88))
        paper.draw_circle(Vector2.ZERO,7.6 if current else 6,pen,true,-1,true)
        paper.draw_set_transform(Vector2.ZERO)
        if current:paper.draw_line(Vector2(at.x-8,67),Vector2(at.x+8,67),pen,3,true)

func _draw_dial(face: Control) -> void:
    var line := SCALE.position+Vector2(0,25)
    face.draw_line(line,line+Vector2(SCALE.size.x,0),INK,2,true)
    for tick in 25:
        var x := SCALE.position.x + SCALE.size.x*tick/24.0
        face.draw_line(Vector2(x,line.y),Vector2(x,line.y-(15 if tick%4==0 else 7)),INK,2,true)
    # Faint pencil dots mark stations already heard, never the solution.
    for i:int in _visited:
        face.draw_circle(Vector2(SCALE.position.x+SCALE.size.x*STATIONS[i],line.y+10),2.6,INK,true,-1,true)
    var at := SCALE.position.x+SCALE.size.x*frequency
    face.draw_line(Vector2(at,SCALE.position.y-13),Vector2(at,SCALE.end.y+2),Color("9b3b31"),3.6,true)
    var angle := lerpf(-.78,.78,frequency)*PI
    var marker := KNOB+Vector2.UP.rotated(angle)*(KNOB_RADIUS*.68)
    face.draw_circle(marker,5.0,INK,true,-1,true)
    var strength := _strength(_station)
    var gauge := SCALE.position+Vector2(0,44)
    for tick in 5:
        if strength<.10+tick*.17:break
        var origin := gauge+Vector2(tick*12,0)
        face.draw_line(origin,origin+Vector2(0,5),INK,3,true)
    var focus := get_viewport().gui_get_focus_owner()
    if _keyboard and focus==get_node_or_null("TuneRadioDial"):
        face.draw_arc(KNOB,KNOB_RADIUS+6,0,TAU,48,Color("e9c496"),2,true)
    elif _keyboard and focus==get_node_or_null("RadioScale"):
        face.draw_rect(SCALE.grow(19),Color("e9c496"),false,2,true)

func _radio_input(event: InputEvent, widget: int) -> void:
    if _completed:return
    if event is InputEventKey:
        _keyboard=true
    if event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_RIGHT]:
        _tune(frequency+(.018 if event.keycode==KEY_RIGHT else -.018))
        accept_event()
        return
    var source:=get_node("RadioScale" if widget==0 else "TuneRadioDial") as Control
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        _keyboard=false
        var point:Vector2 = source.get_transform()*event.position
        if event.pressed:
            source.grab_focus()
            _held = widget
            _last_angle = (point-KNOB).angle() if point.distance_squared_to(KNOB)>81 else INF
            if widget==0:_sweep(point,widget)
        elif _held==widget:
            if not event.canceled:_sweep(point,widget)
            _held=-1
        accept_event()
    elif event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT and _held==widget:
        _sweep(source.get_transform()*event.position,widget)
        accept_event()

func _notification(what: int) -> void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:_held=-1

func _sweep(point:Vector2,widget:int) -> void:
    if widget==0:
        _tune(inverse_lerp(SCALE.position.x,SCALE.end.x,point.x))
        return
    var r:=point-KNOB
    if r.length_squared()<=81:
        _last_angle=INF
        return
    var angle:=r.angle()
    if is_finite(_last_angle):
        _tune(frequency+wrapf(angle-_last_angle,-PI,PI)/(PI*1.56))
    _last_angle=angle

func _tune(value: float) -> void:
    var next := clampf(value,0,1)
    if is_equal_approx(next,frequency):return
    _reference_on = false
    _idle_time = 0.0
    frequency = next
    _settled = 0.0
    _station = -1
    _receiving = false
    _describe_signal()
    redraw.emit()

func _strength(index: int) -> float:
    if index < 0:return 0.0
    return 1.0-smoothstep(.011,WIDTH,absf(STATIONS[index]-frequency))

# Ease amplitude, not decibels. Distant stations fall silent even while their
# playback cursor advances. Never cut a pluck at full level when moving the dial.
func _blend(player:AudioStreamPlayer, target_db:float, delta:float) -> void:
    var level := db_to_linear(player.volume_db)
    var target := db_to_linear(target_db)
    var speed := 62.0 if target<level else 33.0
    player.volume_db = linear_to_db(lerpf(level,target,1.0-exp(-speed*delta)))

func _process(delta: float) -> void:
    if _audio.is_empty() or _completed:return
    _idle_time += delta
    if _sample.playing:
        _blend(_sample,AUDIO_LEVELS[SONG] if _reference_on else -80.0,delta)
        if not _reference_on and _sample.volume_db < -65.0:_sample.stop()
    var best := 0.0
    var station := -1
    for i in _audio.size():
        var strength := _strength(i)
        var station_db := lerpf(-66.0,AUDIO_LEVELS[i],strength*strength)
        _blend(_audio[i],-80.0 if _reference_on else station_db,delta)
        if strength>best:
            best = strength
            station = i
    # Leave a soft tuning texture on motion, then let the desk become quiet.
    var hiss := lerpf(-42.0,-72.0,best) - 11.0*smoothstep(.65,2.2,_idle_time)
    _blend(_noise,-80.0 if _reference_on else hiss,delta)
    if not _reference_on and best>.38 and station!=_last_signal:
        _last_signal=station
        if station>=SONG and _audio[station].stream:
            _audio[station].play(SAMPLE_AT if station==SONG else 0.0)
    elif best<.05:_last_signal=-1
    _bell_wait-=delta
    if not _reference_on and station==1 and best>.38 and _bell_wait<=0.0:
        _audio[1].play()
        _bell_wait=7.5
    _station=station
    if best>.83 and _held<0:
        _settled+=delta
    else:
        _settled=0.0
    var receiving := _settled>=HOLD_SECONDS
    if receiving!=_receiving:
        _receiving=receiving
        if receiving:_visited[station]=true
        _describe_signal()
    redraw.emit()

func _describe_signal() -> void:
    if not is_instance_valid(_status):return
    _status.accessibility_name=""
    if not _receiving:
        _status.text=text("沙沙声","Static")
    elif _station<SONG:
        _status.text=text("风声","Wind") if _station==0 else text("报时钟","Time bell")
    else:
        _status.text=""
        var pitches:PackedStringArray=[]
        for n:int in PHRASES[_station-SONG]:
            pitches.append(text(["低","中","高"][n],["low","middle","high"][n]))
        _status.accessibility_name=", ".join(pitches)

func _keep_station() -> void:
    if _completed:return
    if not _receiving:
        _status.text=text("还没听清。","Not clear yet.")
    elif _station<SONG:
        _status.text=text("这台没有曲子。","No tune on this station.")
    elif _station!=SONG:
        _status.text=text("后半段不一样。","The ending is different.") if _station==3 else text("开头不一样。","The opening is different.")
    else:
        tuned.emit()

func request_close() -> void:
    if _dismiss.is_valid():_dismiss.call()

func recover_save() -> void:
    _status.text=text("频率没记上，再试一次。","Not saved. Try again.")

func finish() -> void:
    _completed=true
    cue.emit("paper")

# Only cache source audio, never players or their playback state. The fourth
# morning prepares one recording or a small slice of static per idle frame.
static func prepare_audio(bank:Dictionary)->bool:
    if bank.has("noise"):return true
    var index:=bank.size()
    if index<SIGNALS.size():
        var path: String = SIGNALS[index]
        var stream: AudioStream
        if path.ends_with(".ogg"):
            var wind := AudioStreamOggVorbis.load_from_file(path)
            if wind != null:wind.loop=true
            stream=wind
        else:
            var wav := AudioStreamWAV.load_from_file(path)
            if wav != null and index != 1:
                wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
                wav.loop_end=roundi(wav.get_length()*wav.mix_rate)
            stream=wav
        bank[index]=stream
        return false
    if index<SIGNALS.size()+PHRASES.size():
        bank[index]=_phrase_stream(bank[SONG],index-SIGNALS.size())
        return false
    if not bank.has("generator"):
        var generator:=RandomNumberGenerator.new()
        generator.seed=321
        bank.generator=generator
        bank.average=0.0
        bank.pcm=PackedByteArray()
    var data:PackedByteArray=bank.pcm
    var start:=data.size()
    data.resize(start+6000)
    var rng:RandomNumberGenerator=bank.generator
    var average:float=bank.average
    for offset in range(start,data.size(),2):
        average=lerpf(average,rng.randf_range(-1.0,1.0),.21)
        data.encode_s16(offset,roundi(average*15000))
    bank.pcm=data
    bank.average=average
    if data.size()<48000:return false
    var static_sound := AudioStreamWAV.new()
    static_sound.mix_rate=12000
    static_sound.format=AudioStreamWAV.FORMAT_16_BITS
    static_sound.loop_mode=AudioStreamWAV.LOOP_FORWARD
    static_sound.loop_end=24000
    static_sound.data=data
    bank.noise=static_sound
    bank.erase("generator")
    bank.erase("average")
    bank.erase("pcm")
    return true

func _install_audio(bank:Dictionary) -> void:
    # A chapter resume may open the dial before the morning queue has run.
    for step in SIGNALS.size()+PHRASES.size()+8:
        if prepare_audio(bank):break
    for index in SIGNALS.size():
        var player:=_player(bank[index],AudioFeedback.AMBIENT_BUS)
        _audio.append(player)
        if index!=1 and player.stream!=null:player.play()
    _sample=_player(bank[SIGNALS.size()],AudioFeedback.AMBIENT_BUS)
    _sample.finished.connect(func():
        _reference_on=false
        _last_signal=-1)
    for index in range(1,PHRASES.size()):
        _audio.append(_player(bank[SIGNALS.size()+index],AudioFeedback.AMBIENT_BUS))
    _noise=_player(bank.noise,AudioFeedback.AMBIENT_BUS)
    _noise.play()

# In afternoon.wav each four-second bar has two ascending arpeggios.
# Keep the original recording on Arthur's station. Replay a clean bar and
# rearrange only its six plucks for the two neighbouring guitar broadcasts.
static func _phrase_stream(guitar: AudioStreamWAV,index:int) -> AudioStreamWAV:
    if guitar==null or guitar.stereo or guitar.format!=AudioStreamWAV.FORMAT_16_BITS:return null
    var rate:=guitar.mix_rate
    var data:=guitar.data
    var start:=roundi(SAMPLE_AT*rate)
    var length:=roundi(BAR*rate)
    if data.size()<(start+length)*2:return null
    var result:=AudioStreamWAV.new()
    result.mix_rate=rate
    result.format=AudioStreamWAV.FORMAT_16_BITS
    var pcm:=PackedByteArray()
    if index==0:
        pcm=data.slice(start*2,(start+length)*2)
    else:
        var frames:=roundi(STEP*rate)
        var fade:=roundi(.008*rate)
        for n:int in PHRASES[index]:
            var offset:=start+n*frames
            var note:=data.slice(offset*2,(offset+frames)*2)
            for sample in fade:
                var gain:=float(sample)/fade
                for at:int in [sample*2,(frames-1-sample)*2]:
                    note.encode_s16(at,roundi(note.decode_s16(at)*gain))
            pcm.append_array(note)
        pcm.resize(length*2)
        result.loop_mode=AudioStreamWAV.LOOP_FORWARD
        result.loop_end=length
    result.data=pcm
    return result

func _player(stream: AudioStream, bus: String) -> AudioStreamPlayer:
    var player := AudioStreamPlayer.new()
    player.bus=bus
    player.stream=stream
    player.volume_db=-64
    add_child(player)
    return player
