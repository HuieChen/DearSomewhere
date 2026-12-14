extends Control

signal tuned
signal cue(kind: String)
signal redraw

const UI := preload("res://scripts/ui/paper_ui.gd")
const Reconciliation := preload("res://scripts/campaign/postal_reconciliation.gd")
const Bitmap := preload("res://scripts/rebuild/authored_bitmap.gd")
const Props := preload("res://scripts/campaign/desk_props.gd")
# Local pixels of the blue radio cut. The glass, pointer, and hit areas
# share the same uniform transform as the painted cabinet.
const ORIGIN := Vector2(286,179)
const ZOOM := .6
const RADIO := Rect2(ORIGIN,Vector2(Props.RADIO_CUT.size)*ZOOM)
const SCALE := Rect2(ORIGIN+Vector2(129,247)*ZOOM,Vector2(906,74)*ZOOM)
const KNOB := ORIGIN+Vector2(919,540)*ZOOM
const KNOB_RADIUS := 147.0*ZOOM
const STATIONS := [.24,.48,.73]
const SIGNALS := [
    "res://assets/audio/foley/wind_bed.ogg",
    "res://assets/audio/bell.wav",
    "res://assets/audio/afternoon.wav",
]
const AUDIO_LEVELS := [-27.0,-30.0,-23.0]
const WIDTH := .10
const HOLD_SECONDS := .62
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
var _audio: Array[AudioStreamPlayer] = []
var _noise: AudioStreamPlayer
var _status: Label
var _completed := false
var _dismiss: Callable

func text(zh: String, en: String) -> String:
    return en if locale else zh

func configure(initial: float, in_english: bool, dismiss: Callable) -> void:
    locale = in_english
    _dismiss = dismiss
    frequency = clampf(initial,0,1)
    # Approach the chess table before tuning. Crop the centre of the painted
    # table to the camera field so the street never cuts across the dial.
    var desk:=TextureRect.new()
    desk.name="ChessTableCloseup"
    var top:=AtlasTexture.new()
    top.atlas=Bitmap.texture("res://assets/authoring/arthur_radio_20261211/tabletop.png")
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
    var note := UI.paper_leaf(self,Rect2(1050,373,347,232),Color("f5ebd6"))
    note.pivot_offset=note.size*.5
    note.rotation=-.035
    Reconciliation.ink(note,text("棋摊   ·   Arthur","Chess table  ·  Arthur"),Rect2(22,12,303,39),25)
    var directions:=Reconciliation.ink(note,text("转动右边的旋钮，\n找回他常听的那首曲子。","Turn the dial on the right.\nFind Arthur’s favourite tune."),Rect2(22,51,303,68),20,INK)
    directions.name="RadioDirections"
    _status=Reconciliation.ink(note,"",Rect2(22,121,303,41),20,INK)
    var confirm := UI.ink_action(note,text("记下频率","Save frequency"),Rect2(22,166,303,50),_keep_station)
    confirm.name="ConfirmRadioStation"
    var close := UI.paper_action(self,"×",Rect2(1420,110,75,66),request_close)
    close.name="CloseRadioTuner"
    close.accessibility_name=text("放下收音机","Put the radio down")
    _install_audio()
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
            _last_angle = (point-KNOB).angle()
            if widget==0:_tune(inverse_lerp(SCALE.position.x,SCALE.end.x,point.x))
        elif _held==widget:
            _held=-1
        accept_event()
    elif event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT and _held==widget:
        var point:Vector2 = source.get_transform()*event.position
        if widget==0:
            _tune(inverse_lerp(SCALE.position.x,SCALE.end.x,point.x))
        else:
            var r:=point-KNOB
            if r.length_squared()>81:
                var angle := r.angle()
                _tune(frequency+wrapf(angle-_last_angle,-PI,PI)/(PI*1.56))
                _last_angle=angle
        accept_event()

func _tune(value: float) -> void:
    var next := clampf(value,0,1)
    if is_equal_approx(next,frequency):return
    frequency = next
    _settled = 0.0
    _station = -1
    _receiving = false
    _describe_signal()
    redraw.emit()

func _strength(index: int) -> float:
    if index < 0:return 0.0
    return 1.0-smoothstep(.011,WIDTH,absf(STATIONS[index]-frequency))

func _process(delta: float) -> void:
    if _audio.is_empty() or _completed:return
    var best := 0.0
    var station := -1
    for i in _audio.size():
        var strength := _strength(i)
        _audio[i].volume_db = lerpf(-58.0,AUDIO_LEVELS[i],strength*strength)
        if strength>best:
            best = strength
            station = i
    _noise.volume_db = lerpf(-39.0,-67.0,best)
    _bell_wait-=delta
    if station==1 and best>.38 and _bell_wait<=0.0:
        _audio[1].play()
        _bell_wait=2.15
    _station=station
    if best>.83 and _held<0:
        _settled+=delta
    else:
        _settled=0.0
    var receiving := _settled>=HOLD_SECONDS
    if receiving!=_receiving:
        _receiving=receiving
        _describe_signal()
    redraw.emit()

func _describe_signal() -> void:
    if not is_instance_valid(_status):return
    if not _receiving:
        _status.text=text("杂音","Static")
        return
    var heard := [
        text("风声","Wind"),
        text("报时钟","Time bell"),
        text("吉他","Guitar")
    ]
    _status.text=heard[_station]

func _keep_station() -> void:
    if _completed:return
    if not _receiving:
        _status.text=text("还没听清。","Not clear yet.")
    elif _station!=2:
        _status.text=text("这台没有曲子。","No tune on this station.")
    else:
        tuned.emit()

func request_close() -> void:
    if _dismiss.is_valid():_dismiss.call()

func recover_save() -> void:
    _status.text=text("频率没记上，再试一次。","Not saved. Try again.")

func finish() -> void:
    _completed=true
    cue.emit("paper")

func _install_audio() -> void:
    for index in SIGNALS.size():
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
        var player := _player(stream,AudioFeedback.AMBIENT_BUS)
        _audio.append(player)
        if index!=1 and stream!=null:player.play()
    var stream := AudioStreamWAV.new()
    stream.mix_rate=12000
    stream.format=AudioStreamWAV.FORMAT_16_BITS
    stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
    stream.loop_end=24000
    var data:=PackedByteArray()
    data.resize(stream.loop_end*2)
    var rng:=RandomNumberGenerator.new()
    rng.seed=321
    var average:=0.0
    for sample in stream.loop_end:
        average=lerpf(average,rng.randf_range(-1.0,1.0),.21)
        data.encode_s16(sample*2,roundi(average*15000))
    stream.data=data
    _noise=_player(stream,AudioFeedback.AMBIENT_BUS)
    _noise.play()

func _player(stream: AudioStream, bus: String) -> AudioStreamPlayer:
    var player := AudioStreamPlayer.new()
    player.bus=bus
    player.stream=stream
    player.volume_db=-64
    add_child(player)
    return player
