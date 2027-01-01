extends Control
signal closed
const UI=preload("res://scripts/ui/paper_ui.gd")
const Art=preload("res://scripts/town_sound/record_shop/PackagingArtwork.gd")
const Album=preload("res://scripts/town_sound/record_shop/AlbumCover.gd")
const Deck=preload("res://scripts/town_sound/record_shop/ShopDeck.gd")
const IndexCards=preload("res://scripts/town_sound/record_shop/SleeveIndex.gd")
const Keys=preload("res://scripts/town_sound/record_shop/PlayerKeys.gd")
const ROOT:="res://assets/record_library/"
# Victor 35195 is a full tilted platter on white stock. Frame its printed
# centre around the spindle hole in the supplied 1129 × 1073 scan.
const VICTOR_35195_SCAN:="571caf6b7bf125d3e6c0bc33b2a9df5c6768efe9ebcdf86a85c175069d16606d"
const GENRES:={
	"jazz":["爵士","Jazz","cc7671"],"blues":["蓝调","Blues","65889b"],
	"rag":["拉格泰姆","Ragtime","b88454"],"dance":["圆舞曲","Waltzes","9882a6"],
	"folk":["民谣","Folk","789482"],"classical":["古典","Classical","a2696f"],
	"opera":["歌剧","Opera","925570"],"sonic":["声音实验","Sound lab","578e8d"],
	"accordion":["手风琴","Accordion","8b7557"],"winds":["木管乐","Woodwinds","617b56"],
	"quartet":["四重唱／奏","Quartets","ac6950"],"strings":["弦乐","Strings","a78692"],
	"brass":["管乐队","Bands","b08248"],"duet":["二重唱／奏","Duets","786799"],
	"stage":["音乐剧","Musicals","9a4962"],"popular":["流行歌曲","Popular","668987"]}
const JACKET:=Rect2(924,230,528,528)
const PAGE_SIZE:=10
var locale:="zh"
var sound:Node
var session:Dictionary={}
var player:=AudioStreamPlayer.new()
var counter:=TextureRect.new()
var _room:Control
var _latency:=0.0
var deck:=Deck.new()
var light:=deck.light
var table:=Control.new()
var rack:=Control.new()
var tabs:Array[Button]=[]
var jackets:Dictionary={}
var catalogue:Array=[]
var group:Array[int]=[]
var selected:=0
var page:=0
var genre:="jazz"
var cover:=Album.new()
var guide:Label
var clock_label:Label
var time_scale:Control
var _scale_mark:=-1
var count:Label
var switch:Button
var dropping:=false
var paused:=false
var cue_time:=0.0
var _dragging:=false
var _grip:=Vector2.ZERO

func t(zh:String,en:String)->String:
	return en if locale=="en" else zh

func _ready()->void:
	name="ShopListeningDesk"
	var data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"records.json"))
	if data is Array:catalogue=data
	var top:=counter
	top.texture=Art.Bitmap.texture(Art.COUNTER)
	top.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	top.mouse_filter=MOUSE_FILTER_IGNORE
	UI.place(top,self,Rect2(0,0,1600,900))
	var room_light:=Control.new()
	room_light.mouse_filter=MOUSE_FILTER_IGNORE
	UI.place(room_light,self,Rect2(0,0,1600,900))
	room_light.draw.connect(light.on_wood.bind(room_light))
	_room=room_light
	UI.tool_close(self,Vector2(1491,40),request_close).name="CloseListening"
	player.bus="SolmereMusic"
	player.set_meta("solo_record",true)
	if catalogue.is_empty():
		UI.paper_action(self,t("唱片目录缺失，返回店里","Catalogue unavailable · Back to shop"),Rect2(490,450,620,60),request_close)
		set_process(false)
		set_process_input(false)
		return
	player.volume_db=-4
	add_child(player)
	player.finished.connect(_finished)
	sound.focus_story_recording(player)
	IndexCards.rail(self)
	for key:String in GENRES:
		var item:Array=GENRES[key]
		tabs.append(IndexCards.card(self,tabs.size(),key,item[int(locale=="en")],Color(item[2]),_section.bind(key)))
	UI.place(table,self,Rect2(0,0,1600,900))
	table.mouse_filter=MOUSE_FILTER_IGNORE
	table.draw.connect(func():
		Deck.Light.pool(table,Vector2(759,482),Vector2(988,555),Color("ffbc68",.34-.28*light.level))
		Deck.Light.pool(table,Vector2(482,830),Vector2(780,234),Color("ffe2b9",.70-.15*light.level))
		Art.shadow(table,JACKET,10)
		# The cabinet label and the inventory number sit on the counter.
		table.draw_texture_rect_region(UI.NOTEBOOK_PAPER,Rect2(128,771,701,41),Rect2(680,454,1032,61),Color(1,1,1,.70))
		for x in [142,815]:
			table.draw_circle(Vector2(x,792),3.1,Color("926958"),true,-1,true)
		table.draw_line(Vector2(1118,813),Vector2(1258,813),Color("725267a0"),1.5)
		table.draw_line(Vector2(1118,854),Vector2(1258,854),Color("725267a0"),1.5))
	UI.place(deck,table,Rect2(102,223,752,540))
	deck.name="Turntable"
	deck.toggle_requested.connect(_toggle)
	deck.cue_requested.connect(_cue)
	deck.needle_lifted.connect(_lift_for_seek)
	UI.place(cover,table,Rect2(JACKET.position,Vector2(512,512)))
	cover.name="Jacket"
	cover.scale=Vector2.ONE*JACKET.size.x/512
	cover.mouse_default_cursor_shape=CURSOR_DRAG
	cover.gui_input.connect(_cover_input)
	get_window().focus_exited.connect(_put_back)
	guide=UI.label(table,"",Rect2(105,772,750,43),22,Album.BLUE)
	guide.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	guide.add_theme_color_override("font_color",Color("36283e"))
	guide.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	switch=UI.paper_action(table,"",Rect2(104,822,196,54),_toggle,true)
	switch.name="Needle"
	clock_label=UI.label(table,"",Rect2(320,819,250,35),23,Album.BLUE)
	clock_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	UI.paper_action(table,t("翻唱片架","Browse sleeves"),Rect2(590,822,260,54),_browse).name="Browse"
	UI.paper_action(table,t("上一张","Previous"),Rect2(924,807,165,56),_step.bind(-1)).name="Previous"
	count=UI.label(table,"",Rect2(1098,808,178,50),24,Album.BLUE)
	count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	UI.paper_action(table,t("下一张","Next"),Rect2(1287,807,165,56),_step.bind(1)).name="Next"
	UI.place(rack,self,Rect2(0,203,1600,697))
	rack.draw.connect(Keys.shelves.bind(rack))
	rack.hide()
	time_scale=Keys.install(self)
	_restore_pressing()

func _restore_pressing()->void:
	# A shop visit remembers the physical side, never a player or an audio buffer.
	if not session.has("record_id"):
		_section(genre)
		return
	var id:=int(session.record_id)
	for i in catalogue.size():
		var row:Dictionary=catalogue[i]
		if int(row.id)!=id:continue
		_section(row.genre,i)
		var position_seconds:=float(session.get("seconds",0.0))
		# Catalogue lengths are rounded. Use them for the dial only.
		if position_seconds>0.0:
			cue_time=position_seconds
			paused=true
			deck.fraction=minf(cue_time/float(row.seconds),1.0)
			_status()
		return
	_section(genre)

func _cover_input(event:InputEvent)->void:
	if not event is InputEventMouse:return
	var at:Vector2=cover.get_transform()*event.position
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging=true
			_grip=at-cover.position
		elif _dragging:
			var tap:=at.distance_to(JACKET.position+_grip)<9
			_put_back()
			if tap:_browse()
			elif deck.get_rect().has_point(at):_play_from_needle()
	elif event is InputEventMouseMotion and _dragging:
		cover.position=at-_grip

func _put_back()->void:
	_dragging=false
	cover.position=JACKET.position

func _section(key:String,pressing:int=-1)->void:
	if key==genre and not group.is_empty():return
	_put_back()
	genre=key
	group.clear()
	for i in catalogue.size():
		if catalogue[i].genre==key:group.append(i)
	for i in tabs.size():
		IndexCards.choose(tabs[i],i,GENRES.keys()[i]==key,locale=="en")
	if rack.visible:
		page=0
		_fill_rack()
	else:
		_select(maxi(group.find(pressing),0))

# An untrimmed label or an individually credited painting.
# Keep two browsed spreads and a few recent selections.
func _picture(index:int)->Texture2D:
	if jackets.has(index):return jackets[index]
	var row:Dictionary=catalogue[index]
	var info:Dictionary=row.get("scan",row.get("painting",{}))
	if info.is_empty():return null
	var bank:=FileAccess.open(ROOT+"labels.bank",FileAccess.READ)
	if not bank:return null
	bank.seek(int(info.offset))
	var data:=bank.get_buffer(int(info.length))
	var image:=Image.new()
	var code:=image.load_webp_from_buffer(data) if info.get("format","jpg")=="webp" else image.load_jpg_from_buffer(data)
	if code!=OK:return null
	image.generate_mipmaps()
	if jackets.size()>=24:jackets.erase(jackets.keys()[0])
	jackets[index]=ImageTexture.create_from_image(image)
	return jackets[index]

func _caption(row:Dictionary)->String:
	var caption:String=row.title+"\n"+row.artist+" · "+row.label
	if row.has("painting"):
		caption+="\n"+t("配画 · ","Cover · ")+row.painting.artist+" — "+row.painting.title
	return caption

func _print(jacket:Control,index:int)->void:
	var row:Dictionary=catalogue[index]
	jacket.picture=_picture(index)
	jacket.crop=Rect2()
	if row.get("scan",{}).get("sha256","")==VICTOR_35195_SCAN:
		jacket.crop=Rect2(203,274,562,562)
	jacket.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	jacket.stock=[Album.PAPER,Color("e9e5ef"),Color("e3ece5"),Color("f6e1d7")][index%4]
	jacket.album_title=row.title
	jacket.artist=row.artist
	jacket.imprint="%s   /   %03d"%[str(row.date).left(4),index+1]
	jacket.queue_redraw()

func _select(index:int)->void:
	_put_back()
	rack.hide()
	table.show()
	player.stop()
	player.stream=null
	player.stream_paused=false
	paused=false
	dropping=false
	cue_time=0
	selected=wrapi(index,0,group.size())
	var number:=group[selected]
	var row:Dictionary=catalogue[number]
	_print(cover,number)
	deck.spinning=false
	deck.serial=number+1
	light.select(number,row)
	deck.mount_label(cover.picture if row.has("scan") else null,cover.crop)
	deck.tint=Color(GENRES[genre][2])
	deck.fraction=0
	time_scale.queue_redraw()
	deck.rotation_phase=0
	deck._release()
	deck.motor=0
	deck.lamp=0
	deck.angle=deck.REST
	deck.lift=1
	deck.queue_redraw()
	count.text="%02d  /  %02d"%[selected+1,group.size()]
	cover.tooltip_text=_caption(row)+"\n"+t("点击翻唱片架，拖到转盘播放","Click to browse or drag to play")
	_status()
	switch.grab_focus()

func _step(amount:int)->void:
	_select(selected+amount)

func _browse()->void:
	_put_back()
	table.hide()
	rack.show()
	page=selected/PAGE_SIZE
	_fill_rack()

func _from_shelf(index:int)->void:
	# The current sleeve is empty, its record is still on the platter.
	# Looking it up again should not put the needle back at the start.
	if group[index]==deck.serial-1:
		_return_to_deck()
	else:
		_select(index)

func _draw_shelf_tab(tag:Control)->void:
	# The short end stays inside the sleeve. Keep the entire mark clear
	# of the label scan, the title below it and the adjacent sleeve.
	var edge:=PackedVector2Array([Vector2(0,0),Vector2(42,0),Vector2(48,6),Vector2(48,52),Vector2(42,58),Vector2(0,58)])
	tag.draw_set_transform(Vector2(2,4))
	tag.draw_colored_polygon(edge,Color("4b2d375c"))
	tag.draw_set_transform(Vector2.ZERO)
	tag.draw_colored_polygon(edge,Color("974231"))
	tag.draw_rect(Rect2(11,0,5,58),Color("713633"))
	tag.draw_line(Vector2(43,6),Vector2(43,52),Color("e09c67"),1.5,true)
	var ivory:=Color("ffefc7")
	if paused:
		for x in [23,32]:tag.draw_rect(Rect2(x,20,5,19),ivory)
	else:
		tag.draw_set_transform(Vector2(25,37),-.3,Vector2(1,.75))
		tag.draw_circle(Vector2.ZERO,6,ivory,true,-1,true)
		tag.draw_set_transform(Vector2.ZERO)
		tag.draw_line(Vector2(29,36),Vector2(29,17),ivory,3,true)
		tag.draw_polyline(PackedVector2Array([Vector2(29,17),Vector2(35,20),Vector2(37,25)]),ivory,3,true)

func _fill_rack()->void:
	for node in rack.get_children():
		rack.remove_child(node)
		node.queue_free()
	var pages:=ceili(float(group.size())/PAGE_SIZE)
	page=wrapi(page,0,pages)
	for i in mini(PAGE_SIZE,group.size()-page*PAGE_SIZE):
		var n:=page*PAGE_SIZE+i
		var jacket:=Album.new()
		jacket.name="ShelfJacket"
		jacket.on_shelf=true
		jacket.mouse_filter=MOUSE_FILTER_IGNORE
		_print(jacket,group[n])
		var marked:=group[n]==deck.serial-1 and (deck.spinning or paused)
		var tile:=UI.ink_action(rack,"",Rect2(83+i%5*292,10+i/5*289,286 if marked else 265,273),_from_shelf.bind(n))
		tile.name="Sleeve%d"%n
		tile.tooltip_text=_caption(catalogue[group[n]])
		if marked:
			var tag:=Control.new()
			tag.name="ListeningTab"
			tag.mouse_filter=MOUSE_FILTER_IGNORE
			UI.place(tag,tile,Rect2(236,32,48,58))
			tag.draw.connect(_draw_shelf_tab.bind(tag))
			tile.tooltip_text=(t("已暂停","Paused") if paused else t("正在播放","Now playing"))+" · "+tile.tooltip_text
		tile.accessibility_name=tile.tooltip_text
		UI.place(jacket,tile,Rect2(14,1,512,512))
		jacket.scale=Vector2.ONE*236/512
		var title:=UI.label(tile,Art.fitted(self,jacket.album_title,21,252),Rect2(2,238,261,35),21,Album.BLUE)
		title.add_theme_font_size_override("font_size",21)
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		title.mouse_filter=MOUSE_FILTER_IGNORE
		# Ink stays legible in the cool light of a quiet passage.
		title.add_theme_color_override("font_color",Color("382639"))
		tile.draw.connect(Keys.shelf_label.bind(tile))
		tile.mouse_entered.connect(func():jacket.position.y=-6)
		tile.mouse_exited.connect(func():jacket.position.y=1)
		if i==0 or marked:tile.grab_focus()
	if pages>1:
		Keys.key(UI.paper_action(rack,t("上一页","Back"),Rect2(230,598,180,58),_turn.bind(-1)),"left")
		Keys.key(UI.paper_action(rack,t("下一页","More"),Rect2(1190,598,180,58),_turn.bind(1)),"right")
	Keys.key(UI.paper_action(rack,t("回到唱片机","Back to player")+"   ·   %d / %d"%[page+1,pages],Rect2(617,598,366,58),_return_to_deck),"deck")

func _turn(direction:int)->void:
	page+=direction
	_fill_rack()

func _return_to_deck()->void:
	var current_genre:String=catalogue[deck.serial-1].genre
	if genre!=current_genre:_section(current_genre)
	rack.hide()
	table.show()
	switch.grab_focus()

func _load_track()->bool:
	var row:Dictionary=catalogue[deck.serial-1]
	var bank:=FileAccess.open(ROOT+row.genre+".bank",FileAccess.READ)
	if bank==null:return false
	bank.seek(int(row.offset))
	var bytes:=bank.get_buffer(int(row.length))
	if bytes.size()!=int(row.length):return false
	player.stream=AudioStreamOggVorbis.load_from_buffer(bytes)
	return player.stream!=null

func _lift_for_seek()->void:
	if dropping or paused or not player.playing:return
	# Hold the old groove until the player actually lets go. Releasing
	# outside the platter or losing focus lands back at the old position.
	cue_time=player.get_playback_position()
	player.stop()
	dropping=true
	sound.play("needle_lift")

func _cue(fraction:float,resume:bool=false)->void:
	if player.stream==null and not _load_track():
		guide.text=t("这张唱片读不出来，请换一张。","This record won’t play. Try another sleeve.")
		return
	player.stop()
	player.stream_paused=false
	var duration:=player.stream.get_length()
	# Leave a short audible tail for a manual seek to the centre only.
	# A lifted needle already has an exact position in seconds.
	if not resume:
		cue_time=minf(fraction*duration,duration-.5)
	deck.fraction=cue_time/duration
	deck.spinning=true
	dropping=true
	paused=false
	_status()

func _toggle()->void:
	if dropping or (player.playing and not paused):
		if not dropping:
			cue_time=player.get_playback_position()
			player.stream_paused=true
			sound.play("needle_lift")
		paused=true
		dropping=false
		deck.spinning=false
		_status()
	else:
		_play_from_needle()

func _play_from_needle()->void:
	# Reopening leaves the motor off. Load the audio only on an explicit landing.
	_cue(0.0,paused)

func _finished()->void:
	paused=false
	deck.spinning=false
	deck.fraction=0
	time_scale.queue_redraw()
	cue_time=0
	_status()
	guide.text=t("这一面听完了。再听一遍，或换一张。","End of this side. Play again or pick another record.")
	if rack.visible:
		var slot:=group.find(deck.serial-1)
		var tile:=rack.get_node_or_null("Sleeve%d"%slot) as Button
		if tile and tile.has_node("ListeningTab"):
			tile.get_node("ListeningTab").hide()
			tile.size.x=265
			tile.tooltip_text=_caption(catalogue[deck.serial-1])
			tile.accessibility_name=tile.tooltip_text

func _status()->void:
	switch.text=t("抬针暂停","Lift needle") if deck.spinning else (t("继续播放","Resume") if paused else t("落针播放","Lower needle"))
	deck.accessibility_name=switch.text
	guide.text=t("点转盘听完整录音，也可以把封套拖到转盘上。","Tap the platter or drag a sleeve onto it to listen.")
	if deck.spinning:guide.text=t("拖动唱针选段，越靠近圆心越接近结尾。","Drag the needle to seek. The centre is the end.")
	elif paused:guide.text=t("唱针已抬起。再落针，从刚才的地方接着听。","Lower the needle to continue where you left off.")

func _time(seconds:float)->String:
	return "%d:%02d"%[int(seconds)/60,int(seconds)%60]

func _process(delta:float)->void:
	# Leave the sleeve, track time, genre tabs and controls under the reading
	# lamp. Only the actual wood and back shelves recede as the needle lands.
	# Opening the rack hides the controls, not the sound in the room.
	var listening:=player.playing and not paused and not dropping
	if listening or light.presence>0.0:
		var heard:=player.get_playback_position() if listening else cue_time
		if listening:
			heard+=AudioServer.get_time_since_last_mix()-_latency
		var level_before:=light.level
		light.follow(maxf(heard,0.0),listening,delta)
		if light.refresh_window(delta):
			counter.self_modulate=light.shade
			_room.queue_redraw()
		if light.level!=level_before:
			table.queue_redraw()
			deck.queue_redraw()
	if dropping and not deck.arm_held and deck.lift<=.05 and is_equal_approx(deck.angle,deck.groove(deck.fraction)):
		dropping=false
		sound.play("needle_land")
		_latency=AudioServer.get_output_latency()
		player.play(cue_time)
	var total:float=catalogue[deck.serial-1].seconds
	var now:=player.get_playback_position() if player.playing and not paused else cue_time
	if not dropping:deck.fraction=clampf(now/total,0,1)
	var mark:=roundi(440*deck.fraction)
	if table.visible and mark!=_scale_mark:
		_scale_mark=mark
		time_scale.queue_redraw()
	clock_label.text=_time(now)+"   /   "+_time(total)

func _input(event:InputEvent)->void:
	if not event is InputEventKey or not event.pressed or event.echo:return
	if _dragging:_put_back()
	match event.keycode:
		KEY_LEFT,KEY_RIGHT:
			var delta:=1 if event.keycode==KEY_RIGHT else -1
			if rack.visible:_turn(delta)
			else:_step(delta)
		KEY_SPACE:
			if rack.visible:return
			_toggle()
		KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			request_close()
			return
		_:return
	get_viewport().set_input_as_handled()

func request_close()->void:
	if rack.is_inside_tree() and rack.visible:_return_to_deck()
	else:
		if player.is_inside_tree():
			session.record_id=int(catalogue[deck.serial-1].id)
			session.seconds=player.get_playback_position() if player.playing and not paused else cue_time
			if player.stream!=null and session.seconds>=player.stream.get_length():
				session.seconds=0.0
			player.stop()
		closed.emit()
