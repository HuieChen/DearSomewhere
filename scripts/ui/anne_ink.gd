extends Control
## The label supplies layout, wrapping and the accessible copy. Its outlines
## never replace the ink. A glyph is traced and then kept exactly as written.
const BRUSH = preload("res://scripts/ui/anne_ink.gdshader")
const PATH := "res://assets/fonts/anne_strokes/"
const AUDIO := "res://extensions/collage_letter/assets/open_pack/audio/"
const PENCILS := [
    preload(AUDIO+"pen_write_01.ogg"), preload(AUDIO+"pen_write_02.ogg"),
    preload(AUDIO+"pen_write_03.ogg"), preload(AUDIO+"pen_write_04.ogg"),
    preload(AUDIO+"pen_write_05.ogg"), preload(AUDIO+"pen_write_06.ogg")
]
# The six recordings have quite different energy. Keep the quiet upward
# flicks light, and avoid a loud accent every time the fifth take is used.
const TRIM := [-1.0, 1.5, 5.0, 1.2, -6.5, 6.0]
const TAKES := [0,3,1,4,2,0,1,5,3,4,1,2,3,0,4,5,1]
const BREAKS := "，。！？.,!?\n"
var atlas: ImageTexture
var durations := PackedFloat32Array()
var offsets := PackedInt32Array()
var brushes: Array[ShaderMaterial] = []
var players: Array[AudioStreamPlayer] = []
var contacts := 0
var cursor := 0.0
var active := 0
var _next_sound := 0.0
var _copy := ""
var _voice := 0
var _header: Dictionary
var _finish_time := 0.0

func prepare(greeting: bool) -> bool:
    mouse_filter = MOUSE_FILTER_IGNORE
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    var file := FileAccess.open(PATH+("greeting.bin" if greeting else "anne.bin"),FileAccess.READ)
    if not file:return false
    var meta = JSON.parse_string(file.get_line())
    if not meta is Dictionary:return false
    _header = meta
    var w := int(_header.w)
    var h := int(_header.h)
    if w < 1 or h < 1 or w > 3000 or h > 1800:return false
    var data := file.get_buffer(file.get_length()-file.get_position()).decompress(w*h*2,FileAccess.COMPRESSION_DEFLATE)
    if data.size()!=w*h*2:return false
    atlas = ImageTexture.create_from_image(Image.create_from_data(w,h,false,Image.FORMAT_RG8,data))
    for number in 2:
        var sound := AudioStreamPlayer.new()
        sound.name = "PaperContact"+str(number+1)
        sound.bus = &"SolmereFoley"
        add_child(sound)
        players.append(sound)
    return true

func _brush(node: Control, color: Color, first: int) -> void:
    var paint := ShaderMaterial.new()
    paint.shader = BRUSH
    paint.set_shader_parameter("ink",color)
    node.material = paint
    brushes.append(paint)
    offsets.append(first)

func _impression(layer: Control, dest: Array[Rect2], source: Array[Rect2], order: PackedColorArray) -> void:
    for i in dest.size():
        layer.draw_texture_rect_region(atlas,dest[i],source[i],order[i])

func layout(label: Label, boxes: Array[Rect2], english: bool) -> bool:
    _copy = label.text
    var pt := label.get_theme_font_size("font_size")
    var glyphs: String = _header.chars
    var cell := int(_header.cell)
    var cols := int(_header.columns)
    var top := 0
    while top<_copy.length():
        var end := mini(_copy.length(),top+40)
        if english:
            while end<_copy.length() and _copy[end] not in [" ","\n"]:end+=1
        var layer := Control.new()
        layer.name = "PenRun"+str(top)
        layer.mouse_filter = MOUSE_FILTER_IGNORE
        add_child(layer)
        layer.size = size
        _brush(layer,Color("4b3934"),top)
        var dest: Array[Rect2] = []
        var source: Array[Rect2] = []
        var order := PackedColorArray()
        for i in range(top,end):
            var letter := _copy[i]
            if letter in [" ","\n"]:
                durations.append(.075 if letter=="\n" else .022)
                continue
            var tile := glyphs.find(letter)
            var box := boxes[i]
            if tile<0 or not box.has_area():return false
            var latin := _copy.unicode_at(i)<128
            var cost := float(_header.cost[tile])
            var seconds := clampf(.041+cost*.000178,.061,.146)
            if latin:seconds = clampf(.018+cost*.000197,.026,.064)
            if letter in BREAKS:seconds = .075 if latin else .15
            # Leave more time for Anne's opening and the last line, less
            # for small familiar words in the middle of a sentence.
            var intimate := i<(35 if english else 14) or i>=_copy.length()-(44 if english else 11)
            if intimate:seconds *= 1.62
            # Keep intricate characters from flashing up in just four frames.
            # At 60 fps leave about two frames per stroke on the first and
            # last lines, one per stroke in the body, with longer flourishes.
            if not latin and letter not in BREAKS:
                seconds = maxf(seconds,float(_header.strokes[tile])*(.034 if intimate else .017))
            durations.append(seconds*(1.0+.046*sin(i*1.66)))
            var amplitude := .55 if english else 1.0
            var shift := Vector2(.37*sin(i*2.3),.93*sin(i*.68)+.42*sin(i*2.41))*amplitude
            var centre := box.get_center()+shift
            var side := float(pt)*(1.0+.018*sin(i*1.73))
            if latin:
                # Handlee's baseline is at 68/96 and the atlas puts the
                # start of the advance at 10/96. Allow space for ascenders.
                side = pt*96.0/73.0*(.89 if not english else 1.0)
                centre.x = box.position.x+38.0*side/96.0+shift.x
                centre.y += pt*(.03 if not english else .05)
            dest.append(Rect2(centre-Vector2.ONE*side*.5,Vector2.ONE*side))
            source.append(Rect2((tile%cols)*cell,floori(float(tile)/cols)*cell,cell,cell))
            order.append(Color(float(i-top)/255.0,1,1,.939+.044*sin(i*1.19)))
        layer.draw.connect(_impression.bind(layer,dest,source,order))
        top=end
    return true

func show_ink(at: float) -> void:
    cursor = clampf(at,0.0,_copy.length())
    while active+1<brushes.size() and cursor>=offsets[active+1]:
        brushes[active].set_shader_parameter("written",float(offsets[active+1]-offsets[active]))
        active+=1
    brushes[active].set_shader_parameter("written",cursor-offsets[active])

func advance(dt: float, speed: float, travel: float) -> void:
    var next := minf(_copy.length(),cursor+travel)
    var time := dt*speed
    while next<_copy.length() and time>0:
        var i := int(next)
        var span := durations[i]
        var left := (i+1-next)*span
        if time>=left:
            next = i+1.0
            time-=left
        else:
            next+=time/span
            break
    show_ink(next)
    if cursor>=_copy.length():rest();return
    var at := int(cursor)
    var ch := _copy[at]
    var fraction := cursor-at
    if ch=="\n" or (ch in BREAKS and fraction>.22):
        rest()
        return
    if ch==" " or cursor<_next_sound:return
    var accent := ch in BREAKS
    _contact(.94+.094*sin(at*1.304)+minf(.15,(speed-1)*.12),-2.2 if accent else -.3)
    var stop := minf(_copy.length(),cursor+1)
    if not accent:
        var until := .135+.027*sin(at*1.6)
        stop = cursor
        while stop<_copy.length() and until>0.0:
            var k := int(stop)
            if _copy[k] in BREAKS or _copy[k]==" ":break
            var rate := speed/durations[k]
            var portion := (k+1.0-stop)/rate
            if portion>until+.055:
                # A long character may contain several touches. Keep the
                # next sound close to the moving stroke, even on Slow.
                stop+=until*rate
                break
            until -= portion
            stop = k+1.0
    _next_sound = stop

func _contact(pitch: float, level: float) -> void:
    var slot: int = TAKES[contacts%TAKES.size()]
    var player := players[_voice]
    if player.playing:player.stop()
    player.stream = PENCILS[slot]
    player.pitch_scale = pitch
    player.volume_db = TRIM[slot]+level
    player.play()
    _voice = 1-_voice
    contacts+=1

func rest() -> void:
    for player in players:
        if player.playing:player.stop()
    _next_sound = cursor

func signature() -> void:
    _brush(self,Color("543b32"),0)
    draw.connect(_draw_greeting)

func _draw_greeting() -> void:
    draw_texture_rect(atlas,Rect2(Vector2.ZERO,size),false,Color(0,1,1))

func write_name(t: float) -> void:
    # The two words share the original shot. Pause between words,
    # lift at the end of the final e, then make the small comma separately.
    var now := float(clampf(inverse_lerp(1.03,1.64,t),0,1)*74.0)
    now += clampf(inverse_lerp(1.735,2.84,t),0,1)*156.0
    now += clampf(inverse_lerp(2.925,3.045,t),0,1)*25.0
    if t<=1.03 or t==_finish_time or cursor==1.0:return
    _finish_time=t
    cursor=now/255.0
    brushes[0].set_shader_parameter("written",cursor)
    if t>=3.045 or (t>=1.64 and t<1.735) or (t>=2.84 and t<2.96):
        rest()
    elif cursor>=_next_sound:
        _contact(.90+.085*sin(now*.12),-2.5 if now>=230 else .5)
        _next_sound=cursor+.079

func _exit_tree() -> void:
    rest()
    for player in players:player.stream=null
