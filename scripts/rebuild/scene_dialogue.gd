extends Control
## The live scene stays behind one notebook leaf and the actual conversational cast.
signal advanced
signal chosen(id: String)
signal closed
signal cue(kind: String)
const UI = preload("res://scripts/ui/paper_ui.gd")
const Art = preload("res://scripts/rebuild/physical_art.gd")
const Authored = preload("res://scripts/rebuild/authored_dialogue_art.gd")
const ManagedSession=preload("res://scripts/rebuild/authored_dialogue_session.gd")
const Cast=preload("res://scripts/rebuild/authored_cast.gd")
const Handwriting=preload("res://scripts/rebuild/character_handwriting.gd")
const SuppliedCast=preload("res://scripts/rebuild/supplied_character_art.gd")
const WORDS := Color("493c30")
const ACCENT := Color("9a4d24")
const CHOICES_PER_PAGE := 4
const CHOICE_GAP := 3.0
const CHOICE_INSET := 12.0
const CHOICE_SIZE := 23
const PAPER_SOURCE_SIZE:=Vector2(Authored.DIALOGUE_PAPER_AREA.size)
const PAPER_HEIGHT:=1030.0*PAPER_SOURCE_SIZE.y/PAPER_SOURCE_SIZE.x
const PAPER_RECT:=Rect2(290,900-PAPER_HEIGHT,1030,PAPER_HEIGHT)
const SPEAKER_CENTER:=Vector2(437,93.5)
const CONTINUE_CENTER:=Vector2(1301,595)
const CLOSE_CENTER:=Vector2(2440,170)
const ANNE_PORTRAIT:=Rect2(60,278,420,1040)
const RESIDENT_PORTRAIT:=Rect2(1005,270,560,1040)
var _speaker := ""
var _ink_left:=0.0
var _ink_width:=0.0
const SPOKEN_TEXT := "……"
var authored_text_enabled := false
var _authored_text := ""
var _choices: Array = []
var _showing_choices := false
var _locked := false
# Input stays locked through both halves of a page turn. Once the new
# paper is in place, let the first letters appear with it.
var _ink_fading_in := false
var spoken_stop:Button
var _choice_page := 0
var _visible_choices := Vector2i.ZERO
var choice_navigation_words := false
var _left_art := ""
var _right_art := ""
var locale := "zh"
var refresh_language:Callable
var save_passage:Callable
var speaker_portraits:Dictionary={}
# Keep the actor's voice, portrait and handwriting when the name is still unknown.
var speaker_captions:Dictionary={}
var siri_holder:CanvasItem
var siri_leaves:=false
var _siri_exit:Tween
var _holder_hidden:=false

var advance_name := "AdvanceDialogue"
var _leaf: TextureRect
var _speaker_label: Label
var _spoken: RichTextLabel
var _close_button: Button
var _text_rate:=0.0
var _reveal:=0.0
var _reveal_at := PackedFloat32Array()
var _transition:Tween
var _line_transition:Tween
var _entering:=false
var _closing:=false
var _presented:=false
var _managed_session:RefCounted
var _managed_serial:=0
var _left_portrait:TextureRect
var _right_portrait:TextureRect
var _scene_actors: Array[CanvasItem] = []
var _scene_opacity := PackedFloat32Array()
# Same world light as the small actors; paper remains readable UI.
var light_source:CanvasItem
var ambient_light:=Color.WHITE
func _sync_siri_holder(closeup:bool)->void:
	if not is_instance_valid(siri_holder):return
	if closeup and siri_holder.visible:
		siri_holder.hide()
		_holder_hidden=true
	elif not closeup and _holder_hidden:
		siri_holder.show()
		_holder_hidden=false

func _speaker_caption()->String:
	if speaker_captions.has(_speaker):return speaker_captions[_speaker]
	if _speaker=="小浣熊" and speaker_portraits.get(_speaker)=="team_siri":return _speaker
	return "Siri" if _speaker in ["小浣熊","Raccoon"] else _speaker

func _sync_scene_light()->void:
	var light:Color=light_source.modulate if is_instance_valid(light_source) else ambient_light
	light.a=1.0
	for portrait in [_left_portrait,_right_portrait]:
		if is_instance_valid(portrait):portrait.modulate=light
func _ready()->void:
	get_viewport().size_changed.connect(_resize_ink)

func _resize_ink()->void:
	if not is_instance_valid(_spoken) or _showing_choices:return
	var bar:=_spoken.get_v_scroll_bar()
	var progress:=bar.value/maxf(1.0,bar.max_value-bar.page) if _spoken.scroll_active else 0.0
	_fit_counter_ink()
	_sync_spoken_input.call_deferred(_spoken,progress)

func _fit_counter_ink()->void:
	if not is_instance_valid(_spoken) or not _spoken.is_inside_tree():return
	var fit:=get_viewport().get_final_transform().get_scale().abs().x
	var points:=Handwriting.dialogue_points(_speaker,fit)
	_spoken.add_theme_font_size_override("normal_font_size",points)
	_wrap_spoken_line()

const SPEECH_STOPS:="。？！；，、：.!?,;:…"
const LEAD_WORDS:=["a","an","the","to","as","at","of","for","in","my","your","our","their","and","but","if"]

func _wrap_spoken_line()->void:
	# Measure the final glyphs, including the resident's own spacing. Never
	# change source text, page boundaries, authored breaks or reveal indices.
	_spoken.position.x=_ink_left
	_spoken.size.x=_ink_width
	var text:=_spoken.get_parsed_text()
	if text.contains("\n") or _spoken.get_line_count()!=2:return
	var above:=_spoken.get_line_width(0)
	var below:=_spoken.get_line_width(1)
	if above<=0 or below<=0:return
	var columns:=float(above+below)
	var width:=_ink_width
	var latin:=Handwriting.is_latin_line(text)
	var old_cut:=_spoken.get_line_range(0).y
	var old_line:=text.left(old_cut).strip_edges()
	var stranded:=below<above*.48
	if not stranded and old_line.right(1) in SPEECH_STOPS:return
	var needs_word:=latin and old_line.get_slice(" ",old_line.get_slice_count(" ")-1).to_lower() in LEAD_WORDS
	var best:=INF if stranded else (.12 if needs_word else 0.0)
	var widths:Array[float]=[]
	# For a complete line, move the break only for a phrase or a hanging article.
	var font:=_spoken.get_theme_font("normal_font")
	var points:=_spoken.get_theme_font_size("normal_font_size")
	for i in range(text.length()/3,old_cut):
		# If the pause would require a third line, a modifier ending with 的
		# can still move the noun intact to the next line.
		if text[i] not in SPEECH_STOPS and text[i]!="的":continue
		var stop:=font.get_string_size(text.left(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
		if stop>=columns*.45 and stop<width:widths.append(ceilf(stop)+2.0)
	if stranded or needs_word:
		for fraction:float in [.58,.54,.62,.51,.66]:
			widths.append(ceilf(columns*fraction))
	if widths.is_empty():return
	# Shape the whole sentence in the resident's actual font. Measuring isolated
	# words misses kerning, fallback glyphs and the spacing at a soft wrap.
	for trial in widths:
		if trial>=_ink_width:continue
		_spoken.size.x=trial
		if _spoken.get_line_count()!=2 or _spoken.get_content_height()>_spoken.size.y:continue
		var first:=_spoken.get_line_width(0)
		var last:=_spoken.get_line_width(1)
		if last<first*.43 or last>first*1.17:continue
		var cut:=_spoken.get_line_range(0).y
		var line:=text.left(cut).strip_edges()
		var next:=text.substr(cut).strip_edges()
		if line.is_empty() or next.is_empty():continue
		if line.right(1) in "「『（“‘《【(" or next[0] in "。！？；，、：.?!,;:」』）”’》】)":continue
		var score:=absf(float(first)/columns-.56)
		if line.right(1) in SPEECH_STOPS:score-=.13
		elif line.ends_with("的"):score-=.07
		if latin and line.get_slice(" ",line.get_slice_count(" ")-1).to_lower() in LEAD_WORDS:
			score+=.13
		if score<best:
			best=score
			width=trial
	_spoken.size.x=width
	_spoken.position.x+=minf(48.0,(_ink_width-width)*.25)

func _replace_ink(speaker:String, line:String, instant:bool)->void:
	_speaker=Cast.speaker_name(speaker,locale)
	_speaker_label.text=_speaker_caption()
	_authored_text=line
	_sync_supplied_portrait()
	_apply_expression()
	Handwriting.apply(_spoken,_speaker_label,_speaker,line if authored_text_enabled else SPOKEN_TEXT,locale)
	_fit_counter_ink()
	_begin_reveal(instant)
	_sync_spoken_input.call_deferred(_spoken)
	_speaker_emphasis()

func set_line(speaker:String,line:String)->void:
	if _closing:return
	_locked=true
	_ink_fading_in=false
	if is_instance_valid(_line_transition):_line_transition.kill()
	_line_transition=create_tween()
	_line_transition.tween_property(_spoken,"modulate:a",0.0,0.06)
	_line_transition.tween_callback(func():
		_replace_ink(speaker,line,false)
		_ink_fading_in=true)
	_line_transition.tween_property(_spoken,"modulate:a",1.0,0.10)
	_line_transition.tween_callback(func():
		_ink_fading_in=false
		_locked=false)

func set_line_immediately(speaker:String,line:String)->void:
	if _closing or not is_instance_valid(_spoken):return
	if is_instance_valid(_line_transition):_line_transition.kill()
	_spoken.modulate.a=1.0
	_ink_fading_in=false
	_replace_ink(speaker,line,true)
	_locked=false

func configure_managed_chef(index:int=0)->void:
	# Only the opened food-truck encounter uses this graph. The renderer keeps
	# its intentionally masked copy; no hidden narrative is unlocked here.
	_managed_serial+=1
	var serial:=_managed_serial
	_managed_session=ManagedSession.new()
	var line:Dictionary=await _managed_session.open(locale,index)
	if _closing or serial!=_managed_serial or not is_inside_tree():return
	if line.is_empty():finish();return
	set_meta("chef_page",int(line.index))
	set_meta("dialogue_backend","DialogueManager 4.2.0")
	if not _presented:configure(str(line.speaker),str(line.text),[],"courier_source.jpg","chef_source.jpg")
	else:set_line_immediately(str(line.speaker),str(line.text))
func _advance_managed()->void:
	_locked=true
	var serial:=_managed_serial
	var line:Dictionary=await _managed_session.advance()
	if _closing or serial!=_managed_serial or not is_inside_tree():return
	if line.is_empty():finish();return
	set_meta("chef_page",int(line.index))
	set_line(str(line.speaker),str(line.text))
var _reaction:AudioStreamPlayer
var _last_reaction:=-3000
var _pending_sound:=""
var _reaction_bus:Node
var _heard_lines:Dictionary={}
var _emphasis:Tween

const Expressions=preload("res://scripts/rebuild/dialogue_expression.gd")
var _acting_speaker:=""
var _acting_mood:=""

func _apply_expression()->void:
	if _acting_speaker!=_speaker:return
	if _speaker==Cast.PLAYER_NAME:
		Expressions.play(_left_portrait,_left_art,_acting_mood)
	elif _speaker not in ["海鸥","Gull","闹闹","Naonao","小孩","Child","邻居","Neighbor"]:
		Expressions.play(_right_portrait,_right_art,_acting_mood)

func direct_page(page:Dictionary,sound:Node,replay:=false)->void:
	_pending_sound=""
	if is_instance_valid(_reaction):_reaction.stop()
	var beat:Array=page.get("beat",["neutral",""])
	var mood:String=beat[0]
	var changed:bool=get_meta("emotion","")!=mood
	set_meta("emotion",mood)
	_acting_speaker=Cast.speaker_name(str(page.get("speaker",_speaker)),locale)
	_acting_mood=Expressions.ACTING.get(page.get("line_id",""),mood)
	if _acting_speaker=="BEETMAN" and _acting_mood=="neutral":_acting_mood="warm"
	_apply_expression()
	var id:String=page.get("line_id","")
	if replay or not changed or beat[1]=="" or page.get("part",0)!=0 or _heard_lines.has(id):return
	_heard_lines[id]=true
	# Let the question finish before the dog answers. Jumping ahead drops the cue.
	if sound.muted or sound.get_volumes().effects<=0:return
	_pending_sound=beat[1]
	_reaction_bus=sound

func _play_reaction()->void:
	var file:=_pending_sound
	_pending_sound=""
	var sound:=_reaction_bus
	if not is_instance_valid(sound) or _closing or not is_visible_in_tree():return
	var skim:=get_node_or_null("DialogueSkim")
	if skim and skim.is_processing():return
	if Time.get_ticks_msec()-_last_reaction<1800 or sound.muted or sound.get_volumes().effects<=0:return
	if not is_instance_valid(_reaction):
		_reaction=AudioStreamPlayer.new()
		_reaction.bus=sound.SFX_BUS
		add_child(_reaction)
	_reaction.stream=sound._stream(file)
	if not _reaction.stream:return
	_reaction.volume_db=-21
	_reaction.play()
	_last_reaction=Time.get_ticks_msec()

func _speaker_emphasis()->void:
	var player_speaks:=_speaker in ["你","You","主角",Cast.PLAYER_NAME]
	if not is_instance_valid(_left_portrait) and not is_instance_valid(_right_portrait):return
	if is_instance_valid(_emphasis):_emphasis.kill()
	_emphasis=create_tween().set_parallel(true)
	var t:=_emphasis
	if is_instance_valid(_left_portrait):t.tween_property(_left_portrait,"self_modulate",Color.WHITE if player_speaks else Color(0.94,0.94,0.93),0.16)
	if is_instance_valid(_right_portrait):t.tween_property(_right_portrait,"self_modulate",Color(0.94,0.94,0.93) if player_speaks else Color.WHITE,0.16)
func _enter_dialogue()->void:
	if not is_inside_tree():return
	var tree:=get_tree()
	await tree.process_frame
	await tree.process_frame
	if not is_inside_tree():return
	if _closing:return
	_transition=create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_transition.tween_property(self,"modulate:a",1.0,0.24)
	for item in [_left_portrait,_right_portrait]:
		if not is_instance_valid(item):continue
		var target:Vector2=item.position
		item.position.x+=-18.0 if item==_left_portrait else 18.0
		_transition.tween_property(item,"position",target,0.28)
	_transition.chain().tween_callback(func():_entering=false;_speaker_emphasis())
func finish()->void:
	if _closing:return
	_closing=true;_locked=true;_entering=false
	if is_instance_valid(_reaction):_reaction.stop()
	_managed_serial+=1
	if is_instance_valid(_transition):_transition.kill()
	if is_instance_valid(_line_transition):_line_transition.kill()
	_transition=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_transition.tween_property(self,"modulate:a",0.0,0.18)
	_transition.tween_callback(func():closed.emit())
func configure(speaker: String, _line: String, choices: Array = [], left_art: String = "", right_art: String = "") -> void:
	speaker=Cast.speaker_name(speaker,locale)
	_speaker=speaker;_authored_text=_line;_choices=choices.duplicate(true)
	_left_art=left_art;_right_art=right_art
	var supplied_key:=_portrait_for(speaker)
	if not supplied_key.is_empty():_right_art=supplied_key
	# Keep the player on the left regardless of the current speaker.
	if _right_art in ["courier_source.jpg", "CHAR_courier"]:
		_left_art=right_art;_right_art=left_art
	_showing_choices=false;_locked=false;_choice_page=0
	_render()
	if not _presented:
		_presented=true;_entering=true;modulate.a=0.0
		_enter_dialogue.call_deferred()
func _portrait_for(speaker:String)->String:
	return str(speaker_portraits.get(speaker,SuppliedCast.portrait_key(speaker)))

func _sync_supplied_portrait()->void:
	var key:=_portrait_for(_speaker)
	if siri_leaves and _right_art=="chess_raccoon" and is_instance_valid(_right_portrait):
		# Only the market visit sends Siri off. Page Back restores the same
		# portrait without bringing a second raccoon into the street.
		if _speaker==Cast.PLAYER_NAME:
			if not is_instance_valid(_siri_exit):
				_siri_exit=_right_portrait.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				_siri_exit.tween_property(_right_portrait,"position:x",size.x+20.0,.34)
				_siri_exit.tween_callback(_right_portrait.hide)
			return
		if _siri_exit:
			_siri_exit.kill()
			_siri_exit=null
			_right_portrait.position=resident_bounds(_right_art).position
			_right_portrait.show()
	if _right_art=="chess_raccoon" and _speaker in ["海鸥","Gull"]:
		# An off-screen call shouldn't inherit Siri's speaking portrait.
		if is_instance_valid(_right_portrait):_right_portrait.hide()
		_sync_siri_holder(false)
		return
	if not key.is_empty() and key==_right_art and key=="chess_raccoon":
		_sync_siri_holder(true)
		_right_portrait.show()
	if key.is_empty() or key==_right_art:return
	_sync_siri_holder(key=="chess_raccoon")
	_right_art=key
	var bounds:=resident_bounds(key)
	var index:=1
	if is_instance_valid(_right_portrait):
		index=_right_portrait.get_index()
		remove_child(_right_portrait)
		_right_portrait.queue_free()
	_right_portrait=_image(key,bounds,true)
	move_child(_right_portrait,index)
	if key=="chess_raccoon":
		var nod:=_right_portrait.create_tween().set_trans(Tween.TRANS_SINE)
		nod.tween_property(_right_portrait,"position:y",bounds.position.y+10.0,.12)
		nod.tween_property(_right_portrait,"position:y",bounds.position.y,.16)
	_sync_scene_light()

static func resident_bounds(key:String)->Rect2:
	if key=="team_gull":return Rect2(982,177,657,755)
	if key=="team_siri":return Rect2(1061,225,492,730)
	if key=="chess_raccoon":return Rect2(1100,276,366,295)
	if key.begins_with("supplied/nanxing"):
		return Rect2(1110,160,450,720)
	if "community" in key:
		return Rect2(1061,270,448,832)
	return RESIDENT_PORTRAIT if Authored.is_character(key) else Rect2(1160,180,420,720)

func _image(key:String,rect:Rect2,keep:bool=false) -> TextureRect:
	if key in ["team_gull","team_siri"]:
		var animal:=Cast.scene_figure("Siri") if key=="team_siri" else TextureRect.new()
		if key=="team_gull":animal.texture=preload("res://assets/authoring/town_paper_1229/yolk.png")
		preload("res://scripts/ui/town_stationery.gd").clean_edge(animal)
		animal.name=key
		animal.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		animal.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		animal.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		animal.mouse_filter=Control.MOUSE_FILTER_IGNORE
		UI.place(animal,self,rect)
		return animal
	if key.begins_with("figure/"):
		var figure:=Cast.scene_figure(key.trim_prefix("figure/"))
		UI.place(figure,self,rect)
		return figure
	if Authored.is_character(key):
		var portrait:=Authored.portrait(key)
		portrait.material=null
		portrait.name=key
		UI.place(portrait,self,rect)
		return portrait
	var image:=TextureRect.new()
	image.name=key
	image.texture=preload("res://scripts/campaign/music_card_ink.gd").raccoon() if key=="chess_raccoon" else Art.texture(key)
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED if keep else TextureRect.STRETCH_SCALE
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(image,self,rect)
	return image
func _render() -> void:
	z_index=100 # Entire dialogue must remain in front of the world actor layer.
	for child in get_children():remove_child(child);child.queue_free()
	mouse_filter=Control.MOUSE_FILTER_STOP
	var shade:=ColorRect.new();shade.name="ConversationShade";shade.color=Color(0.12,0.17,0.19,0.18)
	shade.material=preload("res://scripts/ui/paper_presentation.gd").shade_material()
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(shade,self,Rect2(0,0,1600,900))
	_left_portrait=null
	_right_portrait=null
	if not _left_art.is_empty():
		var bounds := ANNE_PORTRAIT if Authored.is_character(_left_art) else Rect2(35,180,450,720)
		_left_portrait=_image(_left_art,bounds,true)
	if not _right_art.is_empty():
		_right_portrait=_image(_right_art,resident_bounds(_right_art),true)
	_sync_siri_holder(_right_art=="chess_raccoon")
	_sync_scene_light()
	_leaf=paper_art(self);_leaf.name="DialogueLeaf"
	_close_button=_text_button("×",Rect2(1243,704,68,62))
	_close_button.name="CloseDialogue"
	_close_button.action_mode=BaseButton.ACTION_MODE_BUTTON_PRESS
	_close_button.add_theme_font_size_override("font_size",42)
	_close_button.pressed.connect(request_close)
	_speaker_label=UI.label(self,_speaker_caption(),Rect2(375,675,155,38),22,WORDS)
	_speaker_label.name="Speaker"
	UI.contain_caption(_speaker_label)
	_speaker_label.size=Vector2(142,34)
	_speaker_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_speaker_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var reading_area:=_text_button("",Rect2())
	reading_area.name="ReadDialogue"
	reading_area.focus_mode=Control.FOCUS_NONE
	reading_area.hide()
	reading_area.pressed.connect(_advance)
	_spoken=RichTextLabel.new();_spoken.name="SpokenLine";_spoken.text=_authored_text if authored_text_enabled else SPOKEN_TEXT;_spoken.scroll_active=true
	_spoken.add_theme_color_override("default_color",WORDS)
	_spoken.add_theme_font_size_override("normal_font_size",26)
	_spoken.add_theme_constant_override("line_separation",6)
	_spoken.clip_contents=true
	_spoken.visible_characters_behavior=TextServer.VC_CHARS_AFTER_SHAPING
	var ink_rect:=Rect2(_paper_point(Vector2(250,225)),Vector2(2070,345)/PAPER_SOURCE_SIZE*PAPER_RECT.size)
	_ink_left=ink_rect.position.x
	_ink_width=ink_rect.size.x
	UI.place(_spoken,self,ink_rect)
	Handwriting.apply(_spoken,_speaker_label,_speaker,_authored_text if authored_text_enabled else SPOKEN_TEXT,locale)
	_fit_counter_ink()
	# The supplied paper already contains its drawn down arrow.
	var next:=_text_button("",Rect2(744,835,112,42));next.name=advance_name
	next.add_theme_font_size_override("font_size",20);next.pressed.connect(_advance)
	_sync_spoken_input.call_deferred(_spoken)
	_begin_reveal(false)
	_align_paper_controls()
	_focus_paper()

func _render_choice_page() -> void:
	for control in get_children():
		if control == _spoken or control.name in [&"ReadDialogue", advance_name, &"ChoicePagePrevious", &"ChoicePageNext"] or str(control.name).begins_with("Choice_"):
			remove_child(control)
			control.queue_free()
	_spoken = null
	if not has_node("ChoiceArrowCover"):
		_cover_advance_arrow()


	var font:=Handwriting.dialogue_font_for("Anne",locale=="en")
	var ink_start := _paper_point(Vector2(317, 220))
	var ink_end := _paper_point(Vector2(2307, 600))
	var ink := Rect2(ink_start, ink_end - ink_start)
	var heights:=PackedFloat32Array()
	var pages:Array[Vector2i]=[]
	var start:=0
	var used:=0.0
	for index:int in _choices.size():
		var line:String=str(_choices[index].get("text",""))
		var measured:=font.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_CENTER,ink.size.x-CHOICE_INSET*2-4,CHOICE_SIZE)
		var height:=clampf(ceilf(measured.y)+9.0,34.0,ink.size.y)
		if index>start and (index-start==CHOICES_PER_PAGE or used+height>ink.size.y):
			pages.append(Vector2i(start,index))
			start=index
			used=0.0
		heights.append(height)
		used+=height+CHOICE_GAP
	pages.append(Vector2i(start,_choices.size()))
	_visible_choices=pages[_choice_page]
	var page_height := CHOICE_GAP * (_visible_choices.y - _visible_choices.x - 1)
	for index in range(_visible_choices.x, _visible_choices.y):
		page_height += heights[index]
	var y := ink.position.y + (ink.size.y - page_height) * .5
	for index in range(_visible_choices.x,_visible_choices.y):
		var choice:Dictionary=_choices[index]
		var button:=_text_button(str(choice.get("text","")),Rect2(ink.position.x,y,ink.size.x,heights[index]))
		button.name="Choice_"+str(choice.get("id",index))
		button.alignment=HORIZONTAL_ALIGNMENT_CENTER
		button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_size_override("font_size",CHOICE_SIZE)
		button.add_theme_font_override("font",font)
		var inset:=StyleBoxEmpty.new()
		inset.content_margin_left=CHOICE_INSET
		inset.content_margin_right=CHOICE_INSET
		for state:String in ["normal","hover","pressed","hover_pressed"]:
			button.add_theme_stylebox_override(state,inset)
		button.pressed.connect(_choose.bind(str(choice.get("id",index))))
		y+=heights[index]+CHOICE_GAP
	if _choice_page>0:
		_choice_nav(-1,"ChoicePagePrevious",("◀ Previous" if locale == "en" else "◀ 上一页") if choice_navigation_words else "◀",392)
	if _choice_page+1<pages.size():
		_choice_nav(1,"ChoicePageNext",("Next ▶" if locale == "en" else "下一页 ▶") if choice_navigation_words else "▶",1084)
	_focus_paper()

func _choice_nav(direction:int,node_name:String,label:String,x:float)->void:
	var button:=_text_button(label,Rect2(x,848,136,34))
	button.name=node_name
	button.add_theme_font_size_override("font_size",20)
	button.pressed.connect(_turn_choice_page.bind(direction))

func _cover_advance_arrow() -> void:
	# The supplied arrow advances spoken text. A page of replies uses its own controls.
	var paper := _leaf.texture as AtlasTexture
	if paper == null: return
	var region := Rect2(CONTINUE_CENTER - Vector2(43, 40), Vector2(86, 80))
	var grain := AtlasTexture.new()
	grain.atlas = paper.atlas
	grain.region = Rect2(paper.region.position + region.position - Vector2(104, 0), region.size)
	var cover := TextureRect.new()
	cover.name = "ChoiceArrowCover"
	cover.texture = grain
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(cover, self, Rect2(_paper_point(region.position), region.size / PAPER_SOURCE_SIZE * _leaf.size))

func _turn_choice_page(direction: int) -> void:
	if _locked or _closing:
		return
	_choice_page += direction
	cue.emit("flip")
	_render_choice_page()

func _paper_point(source_point:Vector2)->Vector2:
	return paper_point(_leaf.get_rect(),source_point)

static func paper_point(paper:Rect2,source_point:Vector2)->Vector2:
	return paper.position+source_point/PAPER_SOURCE_SIZE*paper.size

static func paper_art(parent:Control)->TextureRect:
	var paper:=UI.texture(parent,"",PAPER_RECT)
	paper.texture=Authored.texture("paper_dialogue.png",false)
	paper.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return paper

func _align_paper_controls()->void:
	# Coordinates are registered to the supplied image after its transparent crop.
	_speaker_label.position=_paper_point(SPEAKER_CENTER)-_speaker_label.size*.5
	_close_button.position=_paper_point(CLOSE_CENTER)-_close_button.size*.5
	var next:=get_node_or_null(advance_name) as Button
	if next!=null:next.position=_paper_point(CONTINUE_CENTER)-next.size*.5

func _focus_paper(keep_selection:=false) -> void:
	var items:Array=[]
	for child in get_children():
		if child is Button and child.visible and not child.disabled and child.focus_mode!=Control.FOCUS_NONE:
			items.append(child)
	for i:int in items.size():
		items[i].focus_next=items[i].get_path_to(items[(i+1)%items.size()])
		items[i].focus_previous=items[i].get_path_to(items[(i-1+items.size())%items.size()])
	if keep_selection and get_viewport().gui_get_focus_owner() in items:return
	if _showing_choices and items.size()>1:items[1].grab_focus()
	elif has_node(advance_name):get_node(advance_name).grab_focus()

func set_text_rate(rate:float) -> void:
	_text_rate = maxf(rate, 0.0)
	if is_instance_valid(_spoken):
		_begin_reveal(false)

func _begin_reveal(instant: bool) -> void:
	_reveal = 0.0
	_reveal_at.clear()
	if instant or _text_rate <= 0.0:
		_spoken.visible_characters = -1
		return
	var text := _spoken.get_parsed_text()
	var elapsed := 0.0
	for i in text.length():
		var glyph := text[i]
		var weight := 1.0
		if glyph == " ":
			weight = 0.45
		elif text.unicode_at(i) >= 0x3400 and text.unicode_at(i) <= 0x9fff:
			weight = 1.5
		elapsed += weight
		_reveal_at.append(elapsed)
		# Put the pause after the mark is visible. Periods inside words stay together.
		if glyph in ["。", "！", "？", "!", "?", "…", "."]:
			var following := text.substr(i + 1, 1)
			if glyph != "." or following in [" ", "\n", "”", "’"]:
				if following != glyph:
					elapsed += 3.5
		elif glyph in ["，", ",", "；", ";", "：", ":"]:
			elapsed += 1.8
	_spoken.visible_characters = 0

func track_scene_actors(courier: CanvasItem, resident: CanvasItem) -> void:
	_scene_actors.assign([courier, resident])
	_scene_opacity.clear()
	for actor in _scene_actors:
		_scene_opacity.append(actor.self_modulate.a if is_instance_valid(actor) else 1.0)

func _blend_scene_actors() -> void:
	var closeups := [_left_portrait, _right_portrait]
	for i in _scene_actors.size():
		var actor := _scene_actors[i]
		if not is_instance_valid(actor): continue
		var portrait: TextureRect = closeups[i]
		var fully_drawn := is_instance_valid(portrait) and portrait.texture != null
		var opacity := _scene_opacity[i] * (1.0 - modulate.a if fully_drawn else 1.0)
		if not is_equal_approx(actor.self_modulate.a, opacity):
			actor.self_modulate.a = opacity

func _exit_tree() -> void:
	_sync_siri_holder(false)
	for i in _scene_actors.size():
		if is_instance_valid(_scene_actors[i]):
			_scene_actors[i].self_modulate.a = _scene_opacity[i]

func _process(delta:float) -> void:
	_sync_scene_light()
	_blend_scene_actors()
	if is_instance_valid(spoken_stop):_sync_spoken_stop()
	if not _pending_sound.is_empty() and not _locked and not _entering and is_instance_valid(_spoken) and _spoken.visible_characters<0:
		_play_reaction()
	if _entering or _closing or _showing_choices or (_locked and not _ink_fading_in) or not is_instance_valid(_spoken) or _spoken.visible_characters<0:return
	_reveal+=delta*_text_rate
	var visible_count := _spoken.visible_characters
	while visible_count < _reveal_at.size() and _reveal_at[visible_count] <= _reveal:
		visible_count += 1
	_spoken.visible_characters = -1 if visible_count == _reveal_at.size() else visible_count

# A street name may be the last words on a long page. Never print the
# destination in the margin before that part of the line is visible.
func _sync_spoken_stop()->void:
	var available:=not (_closing or _entering or _locked or _showing_choices) and _spoken.visible_characters<0
	if available and _spoken.scroll_active:
		var bar:=_spoken.get_v_scroll_bar()
		available=bar.value+bar.page>=bar.max_value-1.0
	available=available and spoken_stop.get_meta("last_page",false)
	if spoken_stop.visible==available:return
	spoken_stop.visible=available
	_focus_paper(true)

func _sync_spoken_input(spoken:RichTextLabel,progress:=0.0) -> void:
	if not is_inside_tree():return
	var tree:=get_tree()
	await tree.process_frame
	if not is_instance_valid(spoken) or spoken!=_spoken or _showing_choices:return
	spoken.scroll_active=float(spoken.get_content_height())>spoken.size.y
	var bar:=spoken.get_v_scroll_bar()
	bar.value=maxf(0.0,bar.max_value-bar.page)*progress if spoken.scroll_active else 0.0
	# Short passages turn like a paper page. Longer passages keep native scrolling.
	var reading_area:=get_node("ReadDialogue") as Button
	reading_area.position=Vector2(_ink_left,spoken.position.y)
	reading_area.size=Vector2(_ink_width,spoken.size.y)
	reading_area.visible=not spoken.scroll_active
	spoken.mouse_filter=Control.MOUSE_FILTER_STOP if spoken.scroll_active else Control.MOUSE_FILTER_IGNORE
func _text_button(text:String,rect:Rect2) -> Button:
	var action:=paper_button(self,text,rect)
	if name=="TarotInvitation" or get_meta("occasion","") in ["cards","cards_return","answer_book"]:
		preload("res://scripts/tarot/shop_ink.gd").letter(action)
	return action

static func paper_button(parent:Control,text:String,rect:Rect2) -> Button:
	var button:=Button.new();button.text=text;button.flat=true
	button.clip_text=true
	button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size",25)
	button.add_theme_color_override("font_color",WORDS)
	button.add_theme_color_override("font_hover_color",ACCENT)
	button.add_theme_color_override("font_focus_color",ACCENT)
	button.add_theme_color_override("font_pressed_color",ACCENT)
	button.add_theme_color_override("font_hover_pressed_color",ACCENT)
	for state in ["normal","hover","pressed","focus"]:button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	# The authored advance arrow has no text, so font color cannot show focus.
	var focused:=StyleBoxFlat.new()
	focused.bg_color=Color(0.40,0.32,0.19,0.12)
	focused.set_corner_radius_all(9)
	button.add_theme_stylebox_override("focus",focused)
	UI.place(button,parent,rect)
	UI.NavigationMark.caption(button,text)
	return button
func scroll_passage(direction:int)->bool:
	if not is_instance_valid(_spoken) or not _spoken.scroll_active:return false
	var scroll:=_spoken.get_v_scroll_bar()
	var bottom:=maxf(0.0,scroll.max_value-scroll.page)
	if direction>0 and scroll.value>=bottom-1 or direction<0 and scroll.value<=1:return false
	# Keep one line in common in both directions.
	var overlap:=_spoken.get_theme_font_size("normal_font_size")+_spoken.get_theme_constant("line_separation")
	scroll.value=clampf(scroll.value+direction*maxf(scroll.page-overlap,scroll.page*.5),0.0,bottom)
	return true

func can_leave_passage() -> bool:
	# The question and the arrow must both finish the current line first.
	if _closing or _showing_choices or _locked:return false
	if is_instance_valid(_spoken) and _spoken.visible_characters>=0:
		_spoken.visible_characters=-1
		return false
	return not _entering and not scroll_passage(1)

func _advance() -> void:
	if _closing or _showing_choices:return
	get_viewport().set_input_as_handled()
	if not can_leave_passage():return
	cue.emit("flip")
	if _managed_session!=null:_advance_managed()
	elif _choices.is_empty():_locked=true;advanced.emit()
	else:
		_showing_choices = true
		_render_choice_page()
func _choose(id:String) -> void:
	if _locked:return
	_locked=true;get_viewport().set_input_as_handled();cue.emit("commit" if id=="leave" else "paper");chosen.emit(id)
# A window close does not wait for the paper's fade and closed signal.
# A turn already accepted before that fade must stay finished.
func checkpoint_for_quit()->bool:
	if not save_passage.is_valid():return true
	return save_passage.call(not _closing or get_meta("interrupted",false))

func request_close() -> void:
	if _closing:return
	set_meta("interrupted",true)
	get_viewport().set_input_as_handled();cue.emit("commit");finish()
func _input(event:InputEvent) -> void:
	if not is_visible_in_tree() or _closing:return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.alt_pressed or event.ctrl_pressed or event.meta_pressed:return
		if event.keycode==KEY_ESCAPE:request_close()
		elif not _showing_choices and event.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			# Keyboard activation belongs to the focused control. In particular,
			# Enter on the close button must close instead of advancing dialogue.
			var focused:=get_viewport().gui_get_focus_owner()
			if focused is BaseButton and is_ancestor_of(focused) and focused.name!=advance_name:return
			_advance()
		elif _showing_choices and event.keycode>=KEY_1 and event.keycode<=KEY_9:
			var index:int=_visible_choices.x+int(event.keycode)-KEY_1
			if index<_visible_choices.y:_choose(str(_choices[index].get("id",index)))
