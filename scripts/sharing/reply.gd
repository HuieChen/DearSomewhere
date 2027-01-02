extends Control
## The envelope and the posted copy share a frozen set of bilingual leaves.
## Only the enclosure in hand changes here. Never write to a receipt or grant an item.

const Week = preload("res://scripts/sharing/week.gd")
const Text = preload("res://data/sharing/letters.json")
const Gifts = preload("res://data/sharing/gifts.json")
const UI = preload("res://scripts/ui/paper_ui.gd")
const Art = preload("res://scripts/sharing/art.gd")
const DRAWINGS := {
	"castle":["窗边的城堡","Castle by the window"],
	"ribbon":["长一点的彩带","A longer ribbon"],
	"outfit":["换了一双鞋","A different pair of shoes"],
	"gomoku_drawing":["再来一局","One more game"],
	"sky_drawing":["晴夜","A clear night"],
	"return_card":["回卡","A little card"]
}

# Cross-check the physical stamps as well as Week.credited. In particular, a
# returned item or a late partial delivery cannot be counted by its batch date.
static func _received(w:Dictionary, counts:Dictionary) -> Dictionary:
	var result:={}
	var seen:={}
	var ledger:Dictionary=w.get("ledger",{})
	for day in range(1,5):
		var batch:Dictionary=ledger.get(str(day),{})
		if batch.get("delivery_id")!="sharing/"+str(day) or batch.get("returned",false):continue
		var arrived:=int(batch.get("delivered_at",0))
		if int(batch.get("sent_at",0))!=day or arrived<day or arrived>4:continue
		var any_here:=false
		if counts.get("Anne",0)>0 and not str(batch.get("note","")).strip_edges().is_empty():
			result["Anne"]=1
			any_here=true
		for entry:Dictionary in batch.get("items",[]):
			var received:=int(entry.get("delivered_at",0))
			if received<day or received>4 or entry.get("returned",false):continue
			if entry.get("batch_id")!=str(day) or int(entry.get("sent_at",0))!=day:continue
			var group:=str(entry.get("group",""))
			var item:=str(entry.get("item_id",""))
			var source:Dictionary=Gifts.data.get(group,{})
			if source.is_empty() or source.donor!=entry.get("donor_id"):continue
			var number:=int(source.items.get(item,0))
			var identity:=str(entry.get("instance_id",""))
			if identity.is_empty() or seen.has(identity) or number<1:continue
			var personal:=group.begins_with("C")
			var key:=group if personal else group+"/"+item
			if not personal and Week.batch_day(group,item)!=day:continue
			if int(result.get(key,0))>=mini(number,int(counts.get(key,0))):continue
			seen[identity]=true
			result[key]=int(result.get(key,0))+1
			any_here=true
		if any_here and arrived==4:result["last"]=1
	return result

static func _join(words:Array[String],en:bool) -> String:
	if words.size()<=1:return "".join(words)
	return (", " if en else "、").join(words.slice(0,-1))+(" and " if en else "和")+words.back()

static func _supplies(g:Dictionary) -> Array:
	var towels:=g.has("G09/towel")
	var brushes:=g.has("G09/toothbrush")
	var pencils:=g.has("G09/pencil_case")
	var photo:=g.has("G09/portrait")
	var base:Array=Text.data.parts.R11
	if towels and brushes and pencils and photo:return base
	var zh:=""
	var en:=""
	if towels or brushes:
		var names:="毛巾和牙刷" if towels and brushes else ("毛巾" if towels else "牙刷")
		zh+=names+"已经放进柜子了。"
		en+=("The towels and toothbrushes" if towels and brushes else ("The towels" if towels else "The toothbrushes"))+" are in the supply cupboard."
	if pencils:
		zh+="铅笔放在活动桌旁边，谁需要就可以拿。"
		en+=" Pencils are beside the activity table for anyone who needs one."
	if photo:
		zh+="那张南星的照片贴在箱子旁，暂时没想好要不要给它留个正式位置。"
		en+=" Star South’s photo is by the box; we haven’t decided if it deserves a permanent spot yet."
	return [] if zh.is_empty() else [zh,en.strip_edges()]

static func _clips(g:Dictionary) -> Array:
	var clips:=int(g.get("G18/clip",0))
	var hat:=g.has("G18/hat")
	var socks:=g.has("G18/socks")
	if clips==2 and hat and socks:return Text.data.parts.R19
	var zh:=""
	var en:=""
	if clips==2:
		zh+="猫发卡有一对被夹在同一个包上。"
		en+="A pair of cat clips ended up on the same bag."
	elif clips==1:
		zh+="猫发卡夹在包上了。"
		en+="The cat clip ended up on a bag."
	if hat or socks:
		zh+=("帽子和袜子" if hat and socks else ("帽子" if hat else "袜子"))+"已经放到可以自由领取的柜里。"
		en+=(" The hat and socks are" if hat and socks else (" The hat is" if hat else " The socks are"))+" in the cupboard where people can help themselves."
	return [] if zh.is_empty() else [zh,en.strip_edges()]

static func _cupboard(g:Dictionary) -> Array:
	var names:Array[String]=[]
	if g.has("G04/tampons"):names.append("棉条")
	if g.has("G05/cups"):names.append("杯子")
	if g.has("G19/pads"):names.append("卫生巾")
	if names.is_empty():return []
	if names.size()==3:return Text.data.parts.R20
	var original:Array=Text.data.parts.R20
	var line:=_join(names,false)+("各有自己的位置。" if names.size()>1 else "也有了自己的位置。")
	return [original[0].replace("棉条、杯子和卫生巾各有自己的位置。",line),original[1]]

static func _beach(g:Dictionary) -> Array:
	if g.has("C01") and g.has("C02") and not g.has("C03"):return Text.data.parts.R21
	var zh:Array[String]=[]
	var en:Array[String]=[]
	if g.has("C01"):
		zh.append("小贝壳")
		en.append("shell")
	if g.has("C02"):
		zh.append("石头")
		en.append("stone")
	if g.has("C03"):
		zh.append("彩色亚克力片")
		en.append("coloured acrylic piece")
	if zh.is_empty():return []
	if zh.size()==1:
		return ["你寄来的"+zh[0]+"被摆在手工桌旁，有人把它画进了自己的作品。",
			"The "+en[0]+" is by the craft table. Someone drew it in their picture."]
	return ["那些"+_join(zh,false)+"被摆在手工桌旁，有人挑了一件画进自己的作品。",
		"The "+_join(en,true)+" are by the craft table. Someone picked one to draw in their picture."]

static func _card(g:Dictionary) -> Array:
	# A handwritten note and spare paper are not postcards. Use only
	# stamped contributions, never the words or image on a personal gift.
	if g.has("C04") and g.has("C06") and g.has("C10"):return Text.data.parts.R22
	for key:String in ["C04","C10","C06","Anne","C05"]:
		if g.has(key):return Text.data.card_replies[key]
	if g.has("C07") or g.has("C15"):
		return ["我们把一张小回卡放进了这封信。","We’ve tucked a little card of our own into this letter."]
	return []

static func _add(rows:Array,part:String,words:Array=[],art:String="") -> void:
	if words.is_empty():return
	rows.append({"part":part,"text":words,"art":art})

# Keep each memory whole and the same paragraphs on both sides of a language
# switch. A stamp in this function always describes the ORIGINAL contribution.
static func _rows(g:Dictionary) -> Array:
	var lines:Dictionary=Text.data.parts
	var rows:=[]
	# Reading corner and the window.
	if g.has("G02/reading_book"):
		var books:Array=lines.R02
		if not g.has("G02/bookmark"):
			books=["书已经放到阅读角了。第一本被借走得最快。","The books are in the reading corner. The first one went out almost immediately."]
		if g["G02/reading_book"]==1:
			books=["书刚放到阅读角就被借走了。","The book went out almost as soon as we put it in the reading corner."]
		_add(rows,"R02",books)
	if g.has("G13/fables"):_add(rows,"R14",lines.R14)
	if g.has("G17/puzzle") and g.has("G17/novel"):_add(rows,"R18",lines.R18)
	elif g.has("G17/puzzle"):_add(rows,"R18",["小玩具放在活动桌上了。","The little toy is on the activity table."])
	elif g.has("G17/novel"):_add(rows,"R18",["书进了借阅架。","The book’s on the borrowing shelf."])
	if g.has("G01/sword") and g.has("G01/sword_base") and g.has("G01/sheath"):
		_add(rows,"R01",lines.R01,"castle")
	if g.has("G14/folded_chart"):_add(rows,"R15",lines.R15,"sky_drawing")
	# Games, music and drawings.
	var board:=g.has("G08/board_game")
	if g.has("G05/gomoku"):_add(rows,"R06",lines.R06,"gomoku_drawing")
	if board:_add(rows,"R10",lines.R10)
	var discs:=0
	for title:String in Gifts.data.G06.items:
		if g.has("G06/"+title):discs+=1
	if discs>0:
		var record:Array=lines.R08
		if discs==1:record=[record[0],record[1].replace("your records","your record")]
		_add(rows,"R08",record)
	var pink:=g.has("G04/rosette_rae")
	var badges:=int(pink)+int(g.has("G04/badge2"))
	# The child put Nao's purple star beside Rae's ribbon in this sketch.
	# If only Rae's arrived the two badges can be mentioned without that drawing.
	if badges==2 and g.has("G05/purple_star"):_add(rows,"R04",lines.R04,"ribbon")
	elif badges==2:
		_add(rows,"R04",["有两枚徽章今天已经不在盒里了，一个挂在书包上，另一个夹在外套上。",
			"Two of the badges have already left their box—one on a school bag, one on a jacket."])
	elif badges==1:_add(rows,"R04",["有一枚徽章已经挂在书包上了。","One badge is already on a school bag."])
	if g.has("G04/fashion"):_add(rows,"R05",lines.R05,"outfit")
	if g.has("G05/purple_star"):_add(rows,"R07",lines.R07)
	# Craft table.
	if g.has("G12/sketchbook") and g.has("G12/stickers"):_add(rows,"R13",lines.R13)
	if g.has("G15/pencils") and g.has("G15/sketchbook"):_add(rows,"R16",lines.R16)
	if g.has("G16/planner") and g.has("G16/tape"):_add(rows,"R17",lines.R17)
	# Pantry and shared cupboard.
	if g.has("G03/corn") and (g.has("G03/beans") or g.has("G03/tomatoes")):_add(rows,"R03",lines.R03)
	if g.has("G07/food"):_add(rows,"R09",lines.R09)
	if g.has("G10/fries") and g.has("G11/bread"):_add(rows,"R12",lines.R12)
	_add(rows,"R11",_supplies(g))
	_add(rows,"R19",_clips(g))
	_add(rows,"R20",_cupboard(g))
	# Personal extras. Never echo arbitrary free text or inspect a signed image.
	_add(rows,"R21",_beach(g))
	_add(rows,"R22",_card(g),"return_card")
	var added:=0
	for key:String in ["C07","C15","C08","C09","C11","C12","C13","C14"]:
		if g.has(key):
			_add(rows,key,Text.data.extras[key])
			added+=1
			if added==3:break
	return rows

static func _page_cost(pair:Array) -> int:
	# The smaller inspection sheet and the posted copy use the same hand.
	# Reserve space for blank lines between paragraphs and the printed folio.
	var high:=0
	for lang in 2:
		var lines:=0
		for phrase:String in pair[lang].split("\n"):
			lines+=maxi(1,ceili(phrase.length()/(38.0 if lang else 21.0)))
		high=maxi(high,lines)
	return high

static func compose(w:Dictionary, counts:Dictionary) -> Dictionary:
	var g:=_received(w,counts)
	var zh:Array[String]=[]
	var en:Array[String]=[]
	var parts:Array[String]=[]
	var attachments:Array[String]=[]
	var snapshot:={"zh":zh,"en":en,"parts":parts,"attachments":attachments}
	if g.is_empty():
		zh.append(Text.data.waiting[0])
		en.append(Text.data.waiting[1])
		return snapshot
	var opening:Array=Text.data.opening.duplicate()
	if not g.has("last"):
		opening[0]=opening[0].replace("昨天我们才把最后一箱收进活动室，",Text.data.early[0])
		opening[1]=opening[1].replace("We brought the last one into the activity room yesterday.",Text.data.early[1])
	var rows:=_rows(g)
	var leaves:Array=[opening]
	for row:Dictionary in rows:
		parts.append(row.part)
		leaves.append(row.text)
		if not row.art.is_empty():attachments.append(row.art)
	if attachments.size()<=1:
		opening[0]=opening[0].replace("下面这几张纸是他们自己留下来的，我就一块儿寄给你们了。","")
		opening[1]=opening[1].replace(" A few of the children left these notes and drawings, so I’m sending them along.","")
		if attachments.size()==1 and attachments[0]!="return_card":
			opening[0]+="有个孩子留下一幅画，我就一块儿寄给你们了。"
			opening[1]+=" One of the children left this drawing, so I’m sending it along."
	leaves.append(Text.data.closing)
	var used:=0
	for pair:Array in leaves:
		var cost:=_page_cost(pair)
		if used==0 or used+1+cost>21:
			zh.append(pair[0])
			en.append(pair[1])
			used=cost
		else:
			zh[-1]+="\n\n"+pair[0]
			en[-1]+="\n\n"+pair[1]
			used+=1+cost
	return snapshot

# Lift the offcuts separately from the loose stack. This is a pocket inside
# the current modal, not a new host overlay (which would dismiss the letter).
var _game:Control
var _owner:Control
var _pile:Control
var _drawings:Array[String]=[]
var _index:=0
var _open:Button
var _large:Control
var _image:TextureRect
var _legend:Label
var _back:Button
var _left:Button
var _right:Button
var _motion:Tween

static func bundle(state:Dictionary) -> Dictionary:
	if state.get("town_visit",false):return {}
	var week:Dictionary=state.get("sharing_week",{})
	if int(week.get("version",0))!=1:return {}
	return week.get("reply",{})

# The reader, task slip and remembered finding all refer to the same ink.
# Until there is a receipt, there is no outside mark to give away in a hint.
static func inspection(state:Dictionary, entry:Dictionary) -> Dictionary:
	if state.get("town_visit",false) or int(state.get("sharing_week",{}).get("version",0))!=1:
		return entry
	var saved:=bundle(state)
	var outside:=entry.duplicate(true)
	outside.title=["来自邻镇的回信","A reply from the next town"]
	outside.question=["这封信能贴在公开栏上吗？","May I put this up on the noticeboard?"] if not saved.is_empty() else ["",""]
	if outside.get("pages",[]).is_empty():return outside
	var writing:Dictionary=outside.pages[0]
	writing.ink=["请把这封信和附页贴在一起，让大家都能看见。\n邻镇阅读室和活动室",
		"Please pin the letter and enclosures together where everyone can see them.\nThe neighbouring reading room and activity room"]
	if saved.get("attachments",[]).is_empty():
		writing.ink=["请把这封信贴在大家都能看见的地方。\n邻镇阅读室和活动室",
			"Please pin the letter where everyone can see it.\nThe neighbouring reading room and activity room"]
	writing.note=["收信人是全镇。信可以贴在邮局公开栏。","It’s for the whole town. I can put it on the post office noticeboard."]
	return outside

func configure(game:Control,modal:Control,pile:Control,snapshot:Dictionary) -> void:
	_game=game
	_owner=modal
	_pile=pile
	name="SharingPocket"
	mouse_filter=MOUSE_FILTER_IGNORE
	for key:String in snapshot.get("attachments",[]):
		if key in DRAWINGS and key in Art.ATLAS.data and key not in _drawings:_drawings.append(key)
	if _drawings.is_empty():
		hide()
		return
	# A card sent back to Anne sits on top. Do not touch the signed bundle
	# or mark a drawing as seen just because its corner is visible.
	if _drawings.has("return_card"):
		_drawings.erase("return_card")
		_drawings.push_front("return_card")
	var caption:String=_game._tr("翻看附页","Enclosures")
	if _drawings[0]=="return_card":caption=_game._tr("翻看回卡","Open the card")
	_open=UI.paper_action(self,caption,Rect2(0,211,size.x,50),_show_art)
	_open.name="SharingEnclosures"
	UI.fit_action(_open,24,18)
	_open.accessibility_name=caption+" ("+str(_drawings.size())+")"
	var pile_button:=Button.new()
	pile_button.name="DrawingsInEnvelope"
	pile_button.focus_mode=FOCUS_NONE
	pile_button.flat=true
	pile_button.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	pile_button.accessibility_name=_open.accessibility_name
	for style:String in ["normal","hover","pressed","disabled","hover_pressed"]:
		pile_button.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	UI.place(pile_button,self,Rect2(0,0,size.x,209))
	pile_button.pressed.connect(_show_art)
	for n in range(mini(3,_drawings.size())-1,-1,-1):
		var extent:=Vector2(size.x-64,144)
		var pos:=Vector2(23+10*n,42-9*n)
		var slip:=UI.paper_leaf(pile_button,Rect2(pos,extent))
		slip.pivot_offset=extent*.5
		slip.rotation_degrees=[-6.0,3.0,12.0][n]
		var print_art:=_picture(slip,Rect2(Vector2.ZERO,extent).grow(-6))
		print_art.texture=Art.texture(_drawings[n])

func _picture(holder:Control,rect:Rect2) -> TextureRect:
	var art:=TextureRect.new()
	art.mouse_filter=MOUSE_FILTER_IGNORE
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	UI.place(art,holder,rect)
	return art

func _show_art() -> void:
	if expanded() or not is_inside_tree() or _drawings.is_empty():return
	if is_instance_valid(_pile) and (_pile.lifted or _pile.held!=null):return
	if _game.busy or _game._modal_dismissing_id!=0:return
	_large=Control.new()
	_large.name="SharingGallery"
	_large.z_index=40
	_large.mouse_filter=MOUSE_FILTER_STOP
	UI.place(_large,_owner,Rect2(0,0,1600,900))
	var shade:=ColorRect.new()
	shade.color=Color(.13,.085,.045,.52)
	shade.mouse_filter=MOUSE_FILTER_IGNORE
	UI.place(shade,_large,Rect2(0,0,1600,900))
	var table:=UI.paper_leaf(_large,Rect2(370,52,860,795))
	_image=_picture(table,Rect2(47,32,766,633))
	_image.name="SharingDrawing"
	_legend=UI.label(table,"",Rect2(124,670,612,52),25,UI.INK)
	_legend.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_legend.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	_legend.mouse_filter=MOUSE_FILTER_IGNORE
	_left=UI.paper_action(table,"◀",Rect2(46,665,70,58),_turn.bind(-1))
	_left.name="SharingEnclosurePrevious"
	_left.accessibility_name=_game._tr("上一张附件","Previous enclosure")
	_right=UI.paper_action(table,"▶",Rect2(744,665,70,58),_turn.bind(1))
	_right.name="SharingEnclosureNext"
	_right.accessibility_name=_game._tr("下一张附件","Next enclosure")
	_left.visible=_drawings.size()>1
	_right.visible=_left.visible
	_back=UI.paper_action(table,_game._tr("放回信封","Back to the letter"),Rect2(291,721,278,53),put_back)
	_back.name="SharingEnclosureBack"
	UI.fit_action(_back,24,18)
	_game.sound.play("paper")
	_update_image(0)
	_back.grab_focus()

func _update_image(direction:int) -> void:
	var art_id:=_drawings[_index]
	_image.texture=Art.texture(art_id)
	var pair:Array=DRAWINGS[art_id]
	_legend.text=_game._tr(pair[0],pair[1])+"   %d / %d"%[_index+1,_drawings.size()]
	_image.accessibility_name=_legend.text
	_left.disabled=_index==0
	_right.disabled=_index+1==_drawings.size()
	if _motion and _motion.is_valid():_motion.kill()
	_image.position=Vector2(47+direction*31,56 if direction==0 else 32)
	_image.modulate.a=.7
	_motion=_image.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_motion.tween_property(_image,"position",Vector2(47,32),.16)
	_motion.tween_property(_image,"modulate:a",1.0,.13)
	if art_id=="ribbon":_motion.chain().tween_callback(_remember_ribbon)

func _remember_ribbon() -> void:
	# Seeing a thumbnail or flicking straight past is not the lookout scene.
	if not expanded() or _drawings[_index]!="ribbon" or not _image.is_visible_in_tree():return
	var journey=_game.campaign.journey
	if not journey.state.has("sharing_week") or journey.state.sharing_week.seen.has("ribbon"):return
	if "ribbon" not in bundle(journey.state).get("attachments",[]):return
	var draft:Dictionary=journey.state.sharing_week.duplicate(true)
	draft.seen.ribbon=true
	if not journey.commit_sharing(draft):
		_game._show_save_problem(_game.campaign.localized_error(journey.last_error))

func _turn(direction:int) -> void:
	if not expanded() or _index+direction<0 or _index+direction>=_drawings.size():return
	_index+=direction
	_game.sound.play("sheet_turn",-3.0)
	_update_image(direction)
	if (_right.disabled and _right.has_focus()) or (_left.disabled and _left.has_focus()):_back.grab_focus()

func expanded() -> bool:
	return is_instance_valid(_large) and _large.is_inside_tree()

func put_back() -> void:
	if not expanded():return
	_game.sound.play("letter_fold")
	_large.hide()
	_large.queue_free()
	_large=null
	if is_instance_valid(_open):_open.grab_focus()

func _exit_tree() -> void:
	# Language changes rebuild the owning stack while a print can be out.
	if is_instance_valid(_large) and not _large.is_queued_for_deletion():
		_large.hide()
		_large.queue_free()
	_large=null

func _input(event:InputEvent) -> void:
	if not expanded():return
	var key:=event as InputEventKey
	var mouse:=event as InputEventMouseButton
	if event.is_action_pressed("ui_cancel") or (mouse and mouse.pressed and mouse.button_index==MOUSE_BUTTON_RIGHT):
		put_back()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_page_up") or (mouse and mouse.pressed and mouse.button_index==MOUSE_BUTTON_WHEEL_UP):
		_turn(-1)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_page_down") or (mouse and mouse.pressed and mouse.button_index==MOUSE_BUTTON_WHEEL_DOWN):
		_turn(1)
	elif key and key.pressed and key.keycode==KEY_TAB:
		var tabs:Array[Button]=[_back]
		if not _left.disabled:tabs.append(_left)
		if not _right.disabled:tabs.append(_right)
		var here:=tabs.find(get_viewport().gui_get_focus_owner())
		tabs[posmod(here+(-1 if key.shift_pressed else 1),tabs.size())].grab_focus()
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		_back.grab_focus()
	else:return
	get_viewport().set_input_as_handled()
