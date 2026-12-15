extends Button
## Anne taps a short phrase for Theo. Only the three spaces between notes
## travel with the signed card. Rae keeps the phrasing and takes it slower.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Stories=preload("res://scripts/campaign/round_replies.gd")
const WOOD:=Color("78472c")
const SEA:=Color("316660")
const INK:=Color("5e4737")
var panel:Control
var sound:Node
var finger:AudioStreamPlayer
var answer:AudioStreamPlayer
var by_rae:=false
var phrase:Array[int]=[]
var draft:Array[int]=[]
var elapsed:=0.0
var lit:=-1
var flash:=0.0
var replying:=false
var answered:=false
var delay:=0.0
var index:=0
var in_focus:=true

func _instrument(cue:String,pitch:float)->AudioStreamPlayer:
    var voice:=AudioStreamPlayer.new()
    voice.name=cue
    voice.stream=sound._stream(sound.POOLS[cue][0])
    voice.pitch_scale=pitch
    voice.max_polyphony=2
    voice.bus=sound.SFX_BUS
    add_child(voice)
    return voice

func attach(dialogue:Control,game:Control,journey)->void:
    panel=dialogue
    sound=game.sound
    by_rae=journey.token()=="performance:0"
    if by_rae:
        var card:Dictionary=journey.state.events.theo.choices.get("3",{})
        if card.get("heard",false):phrase=Stories.read_phrase(card)
        var mark:Dictionary=journey.work("performance").get("bookmark",{})
        answered=not phrase.is_empty() and mark.get("token")=="performance:0" and mark.get("rae_played",false)==true
    else:
        var saved:Dictionary=journey.work("theo").get("bookmark",{})
        if saved.get("token")=="theo:3":phrase=Stories.read_phrase(saved)
    name="TableBeat"
    set_meta("owns_interaction_feedback",true)
    mouse_default_cursor_shape=CURSOR_POINTING_HAND
    focus_mode=FOCUS_ALL
    # The strip rests on the top edge of the same dialogue leaf, between the
    # two portraits. The question and ordinary advance arrow stay available.
    UI.place(self,dialogue,Rect2(582,588,436,64))
    for state:String in ["normal","hover","pressed","disabled"]:
        add_theme_stylebox_override(state,StyleBoxEmpty.new())
    add_theme_stylebox_override("focus",UI.ink_focus())
    var paper:=UI.paper_leaf(self,Rect2(0,0,436,64))
    paper.show_behind_parent=true
    paper.mouse_filter=MOUSE_FILTER_IGNORE
    # Use the same mixer and cached recordings as the map's landmark sounds.
    # Reserve the short tails for this instrument, even during a fast page turn.
    if not by_rae:finger=_instrument("wood",1.06)
    answer=_instrument("chess_stone",.88 if by_rae else 1.03)
    pressed.connect(_tap)
    mouse_entered.connect(queue_redraw)
    mouse_exited.connect(queue_redraw)
    offer(false)

func offer(on_page:bool)->void:
    visible=on_page and (not by_rae or not phrase.is_empty())
    set_process(visible)
    if not visible:_cancel()
    _caption()

func keep(record:Dictionary)->void:
    if not by_rae and not phrase.is_empty():record.knocks=phrase.duplicate()
    if by_rae and answered:record.rae_played=true

func _caption()->void:
    var en:bool=panel.locale=="en"
    var label:="Tap four beats" if en else "跟 Theo 敲四下"
    if by_rae:label="Grandma’s rhythm?" if en else "外婆怎么敲？"
    if replying:
        label=("Rae · a little slower" if en else "Rae 敲得慢些") if by_rae else ("Theo · a little faster" if en else "Theo 越敲越快")
    elif not draft.is_empty():label=("Your turn  %d / 4" if en else "轮到你了  %d / 4")%draft.size()
    elif answered:
        label=("Hear it again" if en else "再听 Rae 敲一遍") if by_rae else ("Tap a new rhythm" if en else "换个节奏再敲")
    accessibility_name=label
    queue_redraw()

func _cancel()->void:
    replying=false
    if is_instance_valid(finger):finger.stop()
    if is_instance_valid(answer):answer.stop()
    draft.clear()
    lit=-1
    flash=0.0
    _caption()

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        in_focus=false
        if is_instance_valid(panel):_cancel()
    elif what==NOTIFICATION_WM_WINDOW_FOCUS_IN:in_focus=true

func _knock(at:int,other:bool)->void:
    lit=at
    flash=1.0
    if not sound.muted and sound.get_volumes().effects>0:
        var voice:=answer if other else finger
        if voice.stream:
            voice.volume_db=-16.0 if at==0 else -19.0
            voice.play()
            if voice.playing:
                var cue:=String(voice.name)
                sound.cue_played.emit(cue,sound.POOLS[cue][0])
    queue_redraw()

func _tap()->void:
    if not is_visible_in_tree() or not in_focus or panel._closing or panel._entering or panel._locked or replying:return
    if by_rae:
        replying=true
        index=0
        delay=.08
    else:
        if not draft.is_empty() and elapsed<.13:return
        draft.append(clampi(roundi(elapsed*1000),185,950))
        elapsed=0.0
        _knock(draft.size()-1,false)
        if draft.size()==4:
            phrase.assign(draft.slice(1))
            draft.clear()
            replying=true
            index=0
            delay=.54
    _caption()

func _process(delta:float)->void:
    if panel._closing or not in_focus:return
    elapsed+=delta
    if flash>0:
        flash=maxf(0,flash-delta*4.6)
        queue_redraw()
    if not replying:return
    delay-=delta
    if delay>0:return
    if index==4:
        replying=false
        if has_focus():panel.get_node(panel.advance_name).grab_focus()
        _caption()
        return
    _knock(index,true)
    if index==3:answered=true
    delay=phrase[index]*.001*(1.22 if by_rae else .90-.05*index) if index<3 else .58
    index+=1

func _draw()->void:
    var font:=UI.ACTION_FONT
    var points:=24
    while points>19 and font.get_string_size(accessibility_name,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>248:points-=1
    var color:=SEA if replying or is_hovered() or has_focus() else INK
    var baseline:=32.0+(font.get_ascent(points)-font.get_descent(points))*.5
    draw_string(font,Vector2(12,baseline),accessibility_name,HORIZONTAL_ALIGNMENT_CENTER,248,points,color)
    # Ink fills in order. Relative spacing leaves a visible trace of the
    # player's pauses, including with sound turned off.
    var pattern:Array[int]=[]
    if draft.is_empty():pattern=phrase
    var span:=0
    for gap in pattern:span+=gap
    var x:=283.0
    for i in 4:
        var strength:=flash if i==lit else 0.0
        var pos:=Vector2(x,37.0-4.0*strength)
        var filled:=i<=lit or (answered and not replying and draft.is_empty())
        var ink:=SEA if replying else WOOD
        if strength>0:draw_arc(pos,12+6*(1.0-strength),0,TAU,32,Color(ink,strength),2.0,true)
        draw_set_transform(pos,-.32,Vector2(1.08,.84))
        draw_circle(Vector2.ZERO,7+strength*1.6,ink if filled else Color(INK,.74),filled,-1.0 if filled else 2.0,true)
        draw_set_transform(Vector2.ZERO)
        draw_line(pos+Vector2(6,-1),pos+Vector2(6,-18),ink,2,true)
        if i<3:x+=40.0 if span==0 else 25.0+45.0*pattern[i]/span
