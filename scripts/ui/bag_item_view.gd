extends Control
## Inspect the selected carried object/record without advancing its story step.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Desk=preload("res://scripts/campaign/daily_mail_desk.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const StoryRecording=preload("res://scripts/campaign/story_recording.gd")
const PHOTO_PATHS={
	"xanni_photo":"res://assets/authoring/bag_keepsakes_20261206/xanni_photo.png",
	"theo_photo":"res://assets/authoring/bag_keepsakes_20261206/theo_photo.png",
	"rae_photo":"res://assets/authoring/bag_keepsakes_20261206/rae_photo.png"
}
var host:Control
var entry:Dictionary
var _closing:=false
var _folded:=true
var _card_area:Control
var _tune:Tween
var _music:AudioStreamPlayer
var _recording:Control

class LoftKey extends Control:
	func _init():mouse_filter=Control.MOUSE_FILTER_IGNORE
	func _draw():
		var ink:=Color("a27135");var gold:=Color("e5bb66")
		draw_arc(Vector2(90,75),37,0,TAU,48,ink,18,true)
		draw_arc(Vector2(90,72),34,0,TAU,48,gold,12,true)
		draw_line(Vector2(117,100),Vector2(226,196),ink,18,true)
		draw_line(Vector2(117,96),Vector2(226,192),gold,12,true)
		draw_line(Vector2(194,170),Vector2(179,187),gold,15,true)
		draw_line(Vector2(216,189),Vector2(200,207),gold,15,true)

static func photo(parent:Control,key:String,bounds:Rect2)->Control:
	var art:=UI.texture(parent,str(PHOTO_PATHS[key]),bounds)
	art.name="KeptPhoto_"+key
	return art

func configure(owner_node:Control,item:Dictionary):
	host=owner_node;entry=item.duplicate(true)
	name="BagItemInspection";set_meta("bag_entry_id",str(entry.id))
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var key:=str(entry.id).trim_prefix("campaign:")
	if key not in ["bone","mayor_identity","receipt","attic_key","music_card","performance","xanni_photo","theo_photo","rae_photo"]:
		name="BagEvidenceDetail"
		var sheet:=preload("res://scripts/ui/paper_sheet.gd").new();add_child(sheet)
		sheet.configure(str(entry.label),str(entry.get("description","")),[],request_close)
		return
	Desk.counter(self)
	UI.label(self,str(entry.label),Rect2(240,65,1040,50),30,Desk.INK).name="InspectedItemTitle"
	var close:=Desk.bare(UI.button(self,"×",Rect2(1400,205,58,58),request_close))
	close.name="CloseBagItem";close.accessibility_name=host._tr("收回物件","Put the item away")
	match key:
		"bone":
			preload("res://scripts/campaign/campaign_bone_trade.gd")._bone(self,Rect2(480,260,640,300)).name="InspectedBone"
			UI.label(self,"× %d"%host.campaign.journey.bone_count(),Rect2(1090,470,100,50),30,Desk.INK).name="BoneQuantity"
			var give:=UI.paper_action(self,host._tr("找南星","Find Nanxing"),Rect2(692,735,216,50),_visit_nanxing)
			give.name="FindNanxing"
		"attic_key":
			var key_art:=LoftKey.new();UI.place(key_art,self,Rect2(565,200,600,430));key_art.scale=Vector2.ONE*1.6
			key_art.name="InspectedLoftKey"
		"mayor_identity":preload("res://scripts/campaign/delivery_receipt.gd").paw_art(self,Rect2(580,220,440,380))
		"receipt":preload("res://scripts/campaign/delivery_receipt.gd").inventory_art(self,Rect2(500,175,600,450))
		"xanni_photo","theo_photo","rae_photo":photo(self,key,Rect2(350,180,900,480))
		"music_card":
			_card_area=Control.new();UI.place(_card_area,self,Rect2(380,165,840,485))
			_music=AudioStreamPlayer.new();_music.stream=host.campaign.music.stream;_music.bus=host.campaign.music.bus;_music.volume_db=-18;add_child(_music)
			_draw_card()
		"performance":
			host._bag_place_entry_art(self,entry,Rect2(580,200,440,320),false)
			_recording=StoryRecording.new();UI.place(_recording,self,Rect2(510,565,580,90))
			_recording.configure(host.sound,host.preferences.values.language)
	var note:=UI.body(self,str(entry.get("description","")),Rect2(320,655,960,65),23)
	note.add_theme_color_override("default_color",Desk.INK)
	note.name="InspectedItemRecord";note.selection_enabled=false
	close.grab_focus()

func _draw_card():
	for child:Node in _card_area.get_children():_card_area.remove_child(child);child.queue_free()
	var button:=Desk.bare(Button.new());button.name="KeptCardFold";button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	UI.place(button,_card_area,Rect2(Vector2.ZERO,_card_area.size))
	var role:="music_folded" if _folded else "music_open"
	Mail.place(button,role,Mail.music_card_box(Rect2(Vector2.ZERO,_card_area.size),role))
	button.accessibility_name=host._tr("展开贺卡","Unfold card") if _folded else host._tr("合上贺卡","Fold card")
	button.pressed.connect(func():
		_folded=not _folded;host.sound.play("letter_fold")
		if _tune!=null and _tune.is_valid():_tune.kill()
		_music.stop()
		if not _folded:
			_tune=create_tween().set_loops()
			for pitch:float in [1.0,1.25,1.5,1.125]:
				_tune.tween_callback(func():_music.pitch_scale=pitch;_music.play())
				_tune.tween_interval(1.15 if pitch==1.125 else .6)
		_draw_card();_card_area.get_node("KeptCardFold").grab_focus())

func _visit_nanxing():
	var step:Dictionary=host.campaign.journey.current_step()
	if host.campaign.at("community_center") and step.get("handoff_item","")=="bone":host.campaign.open_current()
	else:host._map()

func checkpoint_for_quit()->bool:return true
func request_close():
	if _closing:return
	_closing=true
	if is_instance_valid(_recording):await _recording.silence()
	if is_instance_valid(host) and host.modal==self:host._bag(str(entry.id),false,host.campaign.active())
func _exit_tree():
	if _tune!=null and _tune.is_valid():_tune.kill()
	if is_instance_valid(_music):_music.stop()
