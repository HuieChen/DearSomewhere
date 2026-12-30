extends Control

signal redraw

const UI := preload("res://scripts/ui/paper_ui.gd")
const Props := preload("res://scripts/campaign/desk_props.gd")
# Local pixels of the radio cut. The glass, pointer, and hit areas
# share the same uniform transform as the painted cabinet.
const ORIGIN := Vector2(451,201)
const ZOOM := .6
const RADIO := Rect2(ORIGIN,Vector2(Props.RADIO_CUT.size)*ZOOM)
const SCALE := Rect2(ORIGIN+Vector2(129,247)*ZOOM,Vector2(906,74)*ZOOM)
const KNOB := ORIGIN+Vector2(919,540)*ZOOM
const KNOB_RADIUS := 147.0*ZOOM
# No target or correct station. The set is an optional keepsake at the table.
const STATIONS := [.24,.48,.73]
const SONG := 2
const SIGNALS := [
    "res://assets/audio/foley/wind_bed.ogg",
    "res://assets/audio/bell.wav",
    "res://assets/audio/afternoon.wav",
]
const AUDIO_LEVELS := [-25.0,-26.0,-17.0]
const WIDTH := .117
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
var _audio: Array[AudioStreamPlayer] = []
var _noise: AudioStreamPlayer
var _dismiss: Callable
var _status:Label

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
        contact.draw_set_transform(Vector2(800,674),0,Vector2(1,.10))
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
    var scale_input := _input_surface("RadioScale",SCALE.grow(16),text("调收音机","Tune the radio"))
    scale_input.gui_input.connect(_radio_input.bind(0))
    var dial := _input_surface("TuneRadioDial",Rect2(KNOB-Vector2.ONE*KNOB_RADIUS,Vector2.ONE*KNOB_RADIUS*2.0),text("转动调谐旋钮","Turn the tuning knob"))
    dial.gui_input.connect(_radio_input.bind(1))
    _status=UI.label(self,"",Rect2(460,712,680,56),25,Color("ffefcd"))
    _status.name="RadioReception"
    _status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    _status.add_theme_color_override("font_outline_color",Color("482e22"))
    _status.add_theme_constant_override("outline_size",4)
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

func _draw_dial(face: Control) -> void:
    var line := SCALE.position+Vector2(0,25)
    face.draw_line(line,line+Vector2(SCALE.size.x,0),INK,2,true)
    for tick in 25:
        var x := SCALE.position.x + SCALE.size.x*tick/24.0
        face.draw_line(Vector2(x,line.y),Vector2(x,line.y-(15 if tick%4==0 else 7)),INK,2,true)
    for i in STATIONS.size():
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
    if _audio.is_empty():return
    _idle_time += delta
    var best := 0.0
    var station := -1
    for i in _audio.size():
        var strength := _strength(i)
        var station_db := lerpf(-66.0,AUDIO_LEVELS[i],strength*strength)
        _blend(_audio[i],station_db,delta)
        if strength>best:
            best = strength
            station = i
    # Leave a soft tuning texture on motion, then let the desk become quiet.
    var hiss := lerpf(-42.0,-72.0,best) - 11.0*smoothstep(.65,2.2,_idle_time)
    _blend(_noise,hiss,delta)
    _bell_wait-=delta
    _station=station
    if best>.83 and _held<0:
        _settled+=delta
    else:
        _settled=0.0
    var receiving := _settled>=HOLD_SECONDS
    # The chime is shorter than a dial sweep. Strike it once the
    # pointer settles, then leave the pauses between time signals.
    if station==1 and receiving and _bell_wait<=0.0:
        _audio[1].play()
        _bell_wait=7.5
    elif station!=1 and _bell_wait<6.8:
        _bell_wait=0.0
    if receiving!=_receiving:
        _receiving=receiving
        _describe_signal()
    redraw.emit()

func _describe_signal() -> void:
    if not is_instance_valid(_status):return
    _status.text=""
    if _receiving:
        _status.text=[text("风声","Wind"),text("报时钟","Time signal"),text("吉他声","Guitar")][_station]
    elif _held>=0:
        _status.text=text("沙沙声","Static")
    _status.accessibility_name=_status.text

func request_close() -> void:
    if _dismiss.is_valid():_dismiss.call()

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
    for step in SIGNALS.size()+9:
        if prepare_audio(bank):break
    for index in SIGNALS.size():
        var player:=_player(bank[index],AudioFeedback.AMBIENT_BUS)
        _audio.append(player)
        if index!=1 and player.stream!=null:player.play()
    _noise=_player(bank.noise,AudioFeedback.AMBIENT_BUS)
    _noise.play()

func _player(stream: AudioStream, bus: String) -> AudioStreamPlayer:
    var player := AudioStreamPlayer.new()
    player.bus=bus
    player.stream=stream
    player.volume_db=-64
    add_child(player)
    return player
