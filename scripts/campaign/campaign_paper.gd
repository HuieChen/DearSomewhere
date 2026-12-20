extends Control
## A paper/object surface. Nothing completes on dismissal; unfinished work persists.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Presentation=preload("res://scripts/ui/paper_presentation.gd")
const Art=preload("res://scripts/campaign/campaign_art.gd")
const KitchenPiece = preload("res://scripts/campaign/kitchen_piece.gd")
const BoneArt = preload("res://scripts/campaign/campaign_bone_trade.gd")
const Reconciliation = preload("res://scripts/campaign/postal_reconciliation.gd")
const LetterHandling = preload("res://scripts/campaign/letter_handling.gd")
const LetterInk=preload("res://scripts/campaign/letter_ink.gd")
const FirstSheet=preload("res://scripts/campaign/first_letter_sheet.gd")
const PostcardRack = preload("res://scripts/rebuild/postal_postcard_rack.gd")
const LETTER_CUTOUTS := {
    "leaf": ["postcard_10.png","蓝叶","Blue leaf"],
    "star": ["postcard_12.png","星星","Star"]
}
const StoryRecording=preload("res://scripts/campaign/story_recording.gd")
const State=preload("res://scripts/campaign/five_day_state.gd")
const AuthoredMail = preload("res://scripts/campaign/authored_mail.gd")
const Desk = preload("res://scripts/campaign/inspection_desk.gd")
const InspectionPages = preload("res://data/campaign/inspection_pages.json")
const STORY_PAPER_SIZES:={
    "performance:1":Vector2(704,312),
    "somewhere:0":Vector2(1056,637)
}
const MailDesk=preload("res://scripts/campaign/daily_mail_desk.gd")
const READING_WELL:=Rect2(-8,-78,780,610)
const CARD_RECORDING_ID := "monster_battle_sounds"
var on_counter:=false
var at_post_office_counter:=false
var kept_letter:=false
var at_letter_desk:=false
var controller:Node
const RepairDialogue=preload("res://scripts/rebuild/scene_dialogue.gd")
var repair_dialogue:RepairDialogue
var sound:Node
var step:Dictionary
var answer:Dictionary={}
var expected_token:String
var event_id:String
var waiting_mail:=false
var return_to_bag:=false
var surface:Control
var title_label:Label
var area:Control
var notice:Label
var finish_button:Button
var page:=0
var selected_item:=""
var drag_item:=""
var drag_origin:=Vector2.ZERO
var keyboard_cell := Vector2i.ZERO
var keyboard_packing := false
var trial_keys := false
var pointer_placement := false
var packing_drag_start := Vector2.ZERO
var moving_piece := false
var pieces:Dictionary={}
var packing_guide: PackingGuide
# A closed parcel keeps its saved contents, never a previous visit's undo stack.
var packing_history: Array[Dictionary] = []
var gift_trials:Dictionary={}
var grid_origin:=Vector2(380,95)
var cell_size:=70.0

class PackingGuide extends Control:
    var blocked: Array[Rect2] = []

    func _draw() -> void:
        var ink := Color("5c493b")
        var edge := Rect2(Vector2(2,2), size-Vector2(4,4))
        draw_rect(edge, Color("fff5d2", .18))
        for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
            var point: Vector2 = edge.position + edge.size * corner
            var inward: Vector2 = Vector2.ONE - 2.0 * corner
            var lines := PackedVector2Array([point + Vector2(13*inward.x,0), point, point + Vector2(0,13*inward.y)])
            draw_polyline(lines, Color("fff3d7"), 4.0, true)
            draw_polyline(lines, ink, 2.0, true)
        for cell in blocked:
            var center := cell.get_center()
            var radius := Vector2(6,6)
            for sign_x in [-1,1]:
                var span := radius * Vector2(sign_x,1)
                draw_line(center-span,center+span,Color("fff3d7"),4.0,true)
                draw_line(center-span,center+span,Color("834536"),2.0,true)
var recording:Control
var draft_save:Timer
var draft_fade:Tween
const DeskPhoto=preload("res://scripts/ui/letter_side_photo.gd")
var editor:TextEdit
var address:LineEdit
var stock_rect:Rect2
var addressee_buttons:Array[Button]=[]
var locked:=false
var table_saving:=false
var close_after_table:=false
var queued_card_face:=-1
var unfolded_music_card := true
var last_save_notice := ""
var manuscript_page := -1
var facsimile_page := -1
var card_player: AudioStreamPlayer
var animate_card_turn := false

func configure(owner_node:Node,data:Dictionary,kept:bool=false,waiting_id:String="")->void:
    controller=owner_node;sound=controller.host.sound;step=data
    waiting_mail=not waiting_id.is_empty()
    event_id=waiting_id if waiting_mail else controller.journey.current_id()
    expected_token=controller.journey.token(event_id)
    answer=controller.journey.work(event_id).get("answer",{}).duplicate(true)
    if step.has("card_cue_seconds") and answer.get("card_recording", "") != CARD_RECORDING_ID:
        answer.erase("card_listened")
        answer.erase("card_match")
    unfolded_music_card=bool(answer.get("unfolded",false))
    kept_letter=kept
    if kept:
        expected_token="grandmother:3"
        event_id="grandmother"
        answer={"seen":[0,1],"page":0,"layout_version":2}
    for key:String in ["seen","strikes"]:
        if answer.has(key):answer[key]=answer[key].map(func(value:Variant):return int(value))
    if step.has("desk_work"):
        answer = Reconciliation.Rules.initial(step.desk_work,answer,step)
    name="CampaignPaper"
    var with_star_south:=expected_token in ["returned_mayor:2","dog_gift:1"]
    var handled_envelope:=expected_token in ["cat_letter:2","old_quarrel:2"]
    var compact_choice:bool = str(step.kind) in ["choice","sort"] and expected_token!="grandmother:2" and not handled_envelope
    var roadside_card: bool = step.kind == "sound"
    var bounds := Rect2(230,90,1140,720)
    at_letter_desk=expected_token in ["grandmother:1","grandmother:2","grandmother:3"]
    if at_letter_desk:bounds=Rect2(58,26,1484,848)
    elif STORY_PAPER_SIZES.has(expected_token) and str(step.kind)!="sequence":
        var paper_size:Vector2=STORY_PAPER_SIZES[expected_token]
        bounds=Rect2((Vector2(1600,900)-paper_size)*.5,paper_size)
    elif expected_token in ["theo:2","radio:2"] or step.has("desk_work"):bounds=Rect2(230,90,1140,720)
    elif expected_token=="visible:1":bounds=Rect2(230,90,1140,720)
    elif with_star_south:
        # Keep the two sheets or prints just above the people outside.
        bounds=Rect2(100,14,1400,654)
    elif compact_choice:
        var height:float = 224+step.options.size()*75
        bounds = Rect2(388,(900-height)*0.5,824,height)
    on_counter=expected_token in ["visible:1","returned_mayor:2","dog_gift:1"] or handled_envelope or at_letter_desk or step.has("desk_work") or expected_token in ["theo:2","radio:2"] or str(step.kind) in ["inspect","read","sequence","pack","strike","cook","write","order"]
    at_post_office_counter=on_counter and str(step.place)=="post_office" and controller.host.view=="post_office_room"
    if on_counter:
        if at_post_office_counter and expected_token=="radio:2":
            var shelving := TextureRect.new()
            var crop := AtlasTexture.new()
            crop.atlas = preload("res://assets/authoring/post_office_20261120/post_office_base_no_clock.png")
            crop.region = Rect2(3136,0,1984,1116)
            crop.filter_clip = true
            shelving.texture = crop
            shelving.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            shelving.mouse_filter=MOUSE_FILTER_IGNORE
            # The close-up keeps the upright shelf's painted grain and proportions.
            UI.place(shelving,self,Rect2(0,0,1600,900))
        elif step.kind=="cook":
            _trial_tasting_surface()
        elif at_post_office_counter and expected_token=="returned_mayor:3":
            # Keep the approved reply and its paw print on the same walnut
            # surface as personal letters without touching the player's draft.
            const Office=preload("res://modules/letter_office/desk_view.gd")
            var table:=Control.new()
            table.name="LetterOfficeTable"
            table.mouse_filter=MOUSE_FILTER_IGNORE
            UI.place(table,self,Office.SURFACE)
            table.scale=Vector2(1600,900)/Office.SURFACE.size
            table.draw.connect(Office.draw_surface.bind(table))
        elif at_post_office_counter:
            MailDesk.counter(self)
        else:
            # Looking at an object in hand never moves the visit to a different room.
            var backdrop:=ColorRect.new()
            backdrop.name="FieldInspectionShade"
            backdrop.color=Color(.075,.10,.12,.54)
            backdrop.mouse_filter=MOUSE_FILTER_IGNORE
            UI.place(backdrop,self,Rect2(0,0,1600,900))
            # The taller pages fill Anne's field of view. Use the usual close-up
            # and let the host put the figures back on close, including Esc.
            if controller.host.view=="world" and not with_star_south:
                _look_at_held_page()
            _hide_street_target()
        surface=Control.new()
        UI.place(surface,self,bounds)
    else:
        var shade:=ColorRect.new()
        shade.color=Color(0.16,0.12,0.09,0.15) if roadside_card else Color(0.10,0.16,0.17,0.16)
        UI.place(shade,self,Rect2(0,0,1600,900))
        if roadside_card:
            surface=Control.new()
            UI.place(surface,self,bounds)
        else:
            surface=UI.stationery(self,bounds)
    surface.name="CampaignStationery"
    title_label=UI.paper_heading(surface,_localized(step,"title"),Rect2(49,32,bounds.size.x-152,52))
    title_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    title_label.max_lines_visible=2
    title_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    if expected_token=="blank:0":
        title_label.text=_tr("布面信封","Cloth envelope")
    var close:=_action(surface,"×",Rect2(bounds.size.x-105,29,56,52),request_close)
    close.name="CampaignClose"
    close.add_theme_font_size_override("font_size",30)
    close.accessibility_name=_tr("合上并放回","Put it back")
    close.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    if on_counter:close.position=Vector2(1460,745)-bounds.position
    area=Control.new()
    UI.place(area,surface,Rect2(52,106,bounds.size.x-104,minf(490.0,bounds.size.y-218)))
    notice=UI.label(surface,"",Rect2(52,bounds.size.y-106,bounds.size.x-104,46),24,Color("a34c48"))
    notice.name="CampaignNotice"
    notice.add_theme_font_override("font",UI.ACTION_FONT)
    notice.add_theme_font_size_override("font_size",21)
    notice.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    var finish_label:=_localized(step,"finish",_tr("收好","Put away"))
    if expected_token=="somewhere:1":
        finish_label=controller.host._tr("放进发信格","Post the letter")
    finish_button=_action(surface,finish_label,Rect2(bounds.size.x-340,bounds.size.y-72,280,48),_submit,true)
    finish_button.name="CampaignFinish"
    if str(step.kind) in ["inspect","read"]:
        UI.apply_button_style(finish_button,false,step.kind=="inspect")
    UI.fit_action(finish_button,23)
    if STORY_PAPER_SIZES.has(expected_token):_configure_story_paper()
    if at_letter_desk:
        title_label.text=controller.host._tr("外婆的信","Grandma’s letter")
        area.position=Vector2(124,134)
        area.size=Vector2(1360,685)
        if expected_token=="grandmother:1":
            area.position=Vector2(155,147)
            area.size=Vector2(1036,490)
            area.scale=Vector2(1.18,1.18)
        notice.position=Vector2(1092,555)
        notice.size=Vector2(320,74)
        finish_button.position=Vector2(1092,722)
    if on_counter:
        title_label.add_theme_color_override("font_color",MailDesk.INK)
        notice.add_theme_color_override("font_color",MailDesk.INK)
        if str(step.kind)=="inspect" and not at_letter_desk:
            var wide:=step.has("folio")
            finish_button.position=area.position+Vector2(760 if wide else 805,440)
            finish_button.size=Vector2(310 if wide else 220,58)
            finish_button.pivot_offset=finish_button.size*.5
            finish_button.alignment=HORIZONTAL_ALIGNMENT_CENTER
            close.position.y=finish_button.position.y
        if at_letter_desk:
            title_label.position=Vector2(307,10)
            title_label.visible=expected_token=="grandmother:1"
    if step.has("desk_work") or str(step.kind) in ["cook","write","order","pack","strike"]:
        close.position=Vector2(bounds.size.x-74,24)
        notice.position=Vector2(35,bounds.size.y-90)
        notice.size=Vector2(bounds.size.x-335,72)
        if str(step.kind) == "cook":
            area.position = Vector2(-125,125)
            area.size = Vector2(1390,565)
            title_label.hide()
            UI.apply_button_style(close)
            close.position = Vector2(1220,144)
            close.size = Vector2(68,64)
            close.pivot_offset = close.size*.5
            close.add_theme_font_size_override("font_size",38)
            notice.position = Vector2(266,718)
            notice.size = Vector2(608,60)
            notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            notice.add_theme_font_size_override("font_size",25)
            notice.add_theme_stylebox_override("normal",UI.label_stock(Color("f4e9d4"),Vector2(16,6)))
            notice.hide()
            notice.mouse_filter = MOUSE_FILTER_IGNORE
            notice.add_theme_color_override("font_color",KitchenPiece.COUNTER_INK)
    if step.has("desk_work"):
        surface.position = Vector2(155,52)
        area.position = Vector2(15,104)
        area.scale = Vector2(1.22,1.22)
        title_label.position = Vector2(18,15)
        finish_button.position = Vector2(965,716)
        notice.position = Vector2(22,706)
        notice.size = Vector2(900,73)
        # Keep the tab clear of the phone and above both registers.
        _desk_tab(close,Vector2(1338,56))
        if step.desk_work=="forward":
            UI.apply_button_style(finish_button,false,true)
            finish_button.size = Vector2(266,64)
            finish_button.position = Vector2(974,692)
            finish_button.pivot_offset = finish_button.size*.5
    if str(step.kind) == "sequence":
        title_label.hide()
        area.position += Vector2(-86,-38)
        area.scale = Vector2.ONE * 1.18
        _desk_tab(close,Vector2(1458,754))
        if expected_token=="returned_mayor:3":
            var other:=UI.paper_action(self,_tr("写别的信","Other letters"),Rect2(84,750,215,56),_other_letters)
            other.name="OtherLetters"
        notice.position = Vector2(92,531)
        notice.size = Vector2(900,65)
    if str(step.kind) == "pack":
        title_label.hide()
        area.position = Vector2(26,85)
        area.scale = Vector2.ONE * 1.18
        UI.apply_button_style(close)
        close.position = Vector2(1028,41)
        close.size = Vector2(60,54)
        close.pivot_offset = close.size*.5
        notice.position = area.position + Vector2(0,-30)*area.scale
        notice.size = Vector2(800,64)*area.scale
        notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        notice.add_theme_font_size_override("font_size",24)
        notice.add_theme_stylebox_override("normal",UI.label_stock(Color("f4e9d4"),Vector2(18,4)))
        UI.apply_button_style(finish_button,false,true)
        finish_button.position = area.position + Vector2(597,439)*area.scale
        finish_button.size = Vector2(203,54)*area.scale
        finish_button.pivot_offset = finish_button.size*.5
    if with_star_south or expected_token in ["cover_letter:1","cat_letter:4"]:
        UI.apply_button_style(close)
        close.size=Vector2(74,66)
        close.position=Vector2(1458,54)-surface.position
        close.pivot_offset=close.size*.5
        close.add_theme_font_size_override("font_size",38)
        if expected_token=="cover_letter:1":
            UI.apply_button_style(finish_button,false,true)
    if roadside_card:
        _layout_roadside_card(close)
    if has_meta("mounting_letter"):await get_tree().process_frame
    await _build()
    if not on_counter or with_star_south or expected_token in ["cover_letter:1","cat_letter:4"]:
        Presentation.enter(surface)

func _configure_story_paper()->void:
    var paper_size:Vector2=STORY_PAPER_SIZES[expected_token]
    title_label.position=Vector2(32,24)
    title_label.size=Vector2(paper_size.x-130,53)
    var close:=surface.get_node("CampaignClose") as Button
    close.position=Vector2(paper_size.x-74,23)
    close.size=Vector2(46,46)
    close.pivot_offset=close.size*.5
    var layout_height:=paper_size.y-171
    area.position=Vector2(32,90)
    area.size=Vector2(paper_size.x-64,paper_size.y-90 if expected_token=="somewhere:1" else layout_height)
    notice.position=Vector2(32,paper_size.y-68)
    notice.size=Vector2(paper_size.x-320,44)
    finish_button.position=Vector2(paper_size.x-282,paper_size.y-66)
    finish_button.size=Vector2(250,46)
    finish_button.pivot_offset=finish_button.size*.5
    _hide_street_target()

func _look_at_held_page() -> void:
    var host=controller.host
    host._hide_courier_for_closeup()
    # Some original figures (including NanxingWorld) are separate from the
    # actor layer. Restore only figures visible before this close-up.
    if not is_instance_valid(host._street_road):return
    for figure in host._street_road.ambient_figures:
        if is_instance_valid(figure) and figure.visible and figure.has_meta("campaign_resident"):
            host._closeup_hidden_residents.append(weakref(figure))
            figure.hide()

func _hide_street_target() -> void:
    if not is_instance_valid(controller.target):return
    var hotspot:Control=controller.target
    if is_instance_valid(hotspot) and hotspot.visible:
        controller.host._closeup_hidden_residents.append(weakref(hotspot))
        hotspot.hide()

func _caption(parent:Control,words:String,rect:Rect2,font_size:int,ink:Color,center:bool=false)->Label:
    var label:=Label.new()
    label.text=words
    label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
    label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    label.add_theme_color_override("font_color",ink)
    label.add_theme_font_size_override("font_size",font_size)
    UI.place(label,parent,rect)
    return label

func _desk_tab(tab:Button,corner:Vector2)->void:
    UI.apply_button_style(tab)
    tab.position=corner-surface.position
    tab.size=Vector2(86,74)
    tab.pivot_offset=tab.size*.5
    tab.add_theme_font_size_override("font_size",48)

func _action(parent:Node,caption:String,box:Rect2,callback:Callable,primary:bool=false)->Button:
    if on_counter:return MailDesk.bare(UI.button(parent,caption,box,callback))
    if caption=="×":return UI.paper_close(parent,box,callback)
    return UI.paper_action(parent,caption,box,callback,primary)

func _tr(zh:String,en:String)->String:
    return controller.host._tr(zh,en)

func _labels(key:String)->Array:
    var language:String=controller.host.preferences.values.language
    return step.get(key+"_"+language,step[key])

func _selected_labels(key:String,selected:Array)->String:
    var labels:=_labels(key)
    var shown:=PackedStringArray()
    for value:Variant in selected:
        var index:int=step[key].find(value)
        if index>=0:shown.append(str(labels[index]))
    return " → ".join(shown)

func refresh_language()->void:
    if is_instance_valid(case_page):
        case_page.localize()
        return
    if is_instance_valid(repair_dialogue):
        repair_dialogue.locale=controller.host.preferences.values.language
        repair_dialogue.refresh_language.call()
        return
    if locked:return
    _remember_writing_position()
    drag_item=""
    title_label.text=_localized(step,"title")
    if expected_token=="blank:0":
        title_label.text=_tr("布面信封","Cloth envelope")
    finish_button.text=_tr("放进发信格","Post the letter") if expected_token=="somewhere:1" else _localized(step,"finish",_tr("收好","Put away"))
    finish_button.visible=true
    notice.text=""
    _build()

func _localized(data:Dictionary,key:String,fallback:String="")->String:
    if controller.host.preferences.values.language=="en":
        return str(data.get(key+"_en",data.get(key,fallback)))
    return str(data.get(key,fallback))

const LooseSheets=preload("res://scripts/campaign/loose_letter_pages.gd")
var turn_scan:Callable
var original_scans:Array[ScrollContainer]=[]
var scan_detail:=false
var reading_stack:LooseSheets
var page_leaf: Control
var turning_page := false

func _clear_area()->void:
    trial_transfer_start = Vector2.INF
    trial_transfer_pending = false
    turning_page = false
    _remember_scan_positions()
    original_scans=[]
    turn_scan=Callable()
    reading_stack = null
    page_leaf = null
    for child in area.get_children():area.remove_child(child);child.queue_free()

const CaseLeaf=preload("res://scripts/puzzles/folio.gd")
var case_page:Control
var case_tab:Button

# Called once when a player takes out an object. Rebuilding a page (including
# putting its insert back) must never trap the player in the puzzle.
func open_pending_insert()->void:
    if is_instance_valid(case_tab) and not CaseLeaf.pending_title(expected_token,answer,controller.host.preferences.values.language=="en").is_empty():
        CaseLeaf.take_out(self)

func _build()->void:
    _clear_area()
    _build_contents()
    if is_instance_valid(case_tab):
        case_tab.get_parent().remove_child(case_tab)
        case_tab.queue_free()
    case_tab=CaseLeaf.attach(self)
    if finish_button.visible and not finish_button.text.is_empty():
        UI.fit_action(finish_button,26 if step.kind=="cook" else 23)
    # Only Anne's own correspondence shares the photograph. Never put a
    # private print among a customer's papers, or on an unopened envelope.
    if has_node("BesideLetter") and expected_token=="somewhere:0":
        $BesideLetter.editor=editor
    if not has_node("BesideLetter"):
        if expected_token=="somewhere:0":
            if has_meta("mounting_letter"):await get_tree().process_frame
            DeskPhoto.put_down(self,controller.host,editor)
            if has_meta("mounting_letter"):await get_tree().process_frame
        elif expected_token=="somewhere:1":
            DeskPhoto.put_down(self,controller.host,null,true)
        elif expected_token in ["grandmother:3","last_letter:1"] and is_instance_valid(reading_stack):
            DeskPhoto.put_down(self,controller.host)
    # Later paper and loupe controls occupy the whole desk, including its margins.
    var back:=surface.get_node_or_null("CampaignClose") as Button
    if is_instance_valid(back):
        surface.move_child(back,-1)
        if at_letter_desk or step.kind=="read":
            _desk_tab(back,Vector2(1458,754))
        elif step.kind=="inspect":
            _desk_tab(back,Vector2(1458,finish_button.position.y+surface.position.y-8))
    if area.has_node("SealedAddressWork") or area.has_node("ReturnRaeEnclosure") or is_instance_valid(repair_dialogue):return
    if step.get("desk_work","")=="forward":return
    if not at_post_office_counter or expected_token=="radio:2":return
    if expected_token=="somewhere:0":return
    # Anne uses the tool already lying on the counter, not a second glass.
    var hand:=area.get_node_or_null("LetterHandling") as LetterHandling
    if hand!=null and is_instance_valid(hand.receipt_lens):
        hand.use_counter_lens(get_global_transform()*MailDesk.LOUPE_REST)
        return
    # Keep the same tool beside the mail while opening, reading or filing it.
    # The shelf, street and residents' own tables have their own furnishings.
    for object:Node in area.get_children():
        if object is Desk:
            object.align_to_counter(self)
            return
    _letter_loupe(Rect2(Vector2.ZERO,area.size)).align_to_counter(self)

func _build_contents()->void:
    if step.has("pull_sheet"):
        if not controller.journey.may_extract(expected_token):
            finish_button.hide()
            return
        if expected_token=="war_letter:1" and controller.host.preferences.values.language=="en":
            _prepare_facsimiles()
        # Old saves with a read page or a revision already have the paper out.
        if not answer.get("extracted",false) and answer.get("seen",[]).is_empty() and answer.get("strikes",[]).is_empty():
            finish_button.hide()
            var pull:=preload("res://scripts/campaign/letter_pull.gd").new()
            UI.place(pull,area,Rect2(Vector2.ZERO,area.size))
            pull.configure(AuthoredMail.sealed_for(event_id),step.pull_sheet,controller.host.preferences.values.language=="en",
                answer.get("flap_open",false),AuthoredMail.letter_tint(event_id),
                Rect2((area.size.x-450)*.5,120,450,255) if expected_token=="war_letter:1" else pull.POCKET)
            pull.mark_sheet(event_id)
            if event_id in ["visible","last_letter"]:title_label.hide()
            if event_id=="visible":pull.mark_cover(["申请资料","Application papers"])
            elif event_id=="last_letter":pull.mark_cover(["Anne 亲启","For Anne"])
            elif expected_token=="war_letter:1":
                title_label.hide()
                var note:Dictionary=controller.journey.event(event_id).steps[0]
                pull.mark_cover([note.pages[0],note.pages_en[0]],"Mossner")
                # Keep the old number in ink on the pocket as the flap lifts.
                var number:=Label.new()
                number.name="OldStreetNumber"
                number.text="12 Station Rd" if pull.english else "车站路 12 号"
                number.mouse_filter=Control.MOUSE_FILTER_IGNORE
                number.add_theme_font_override("font",preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf"))
                number.add_theme_color_override("font_color",Color("473125"))
                number.add_theme_font_size_override("font_size",19)
                UI.place(number,pull,Rect2(pull.bounds.position+pull.bounds.size*Vector2(.064,.447),Vector2(140,28)))
                number.rotation=-.031
            pull.unsealed.connect(func():
                answer.flap_open=true
                if not _persist():
                    answer.erase("flap_open")
                    _build()
                    return
                sound.play("letter_fold"))
            pull.rustled.connect(func():sound.play("paper"))
            pull.extracted.connect(func():
                answer.extracted=true
                var opening:bool=not waiting_mail and not kept_letter and expected_token in ["war_letter:1","last_letter:1"]
                # The hand has finished pulling. Keep the sheet in this pose
                # until it is safe to replace the envelope with its pages.
                pull.finishing=true
                var saved:bool=(await _persist_table()) if opening else _persist()
                if not is_inside_tree():return
                if not saved:answer.erase("extracted")
                else:sound.play("flip")
                _build()
                if answer.get("extracted",false):_ease_in_leaf(Vector2(0,16),false))
            return
        finish_button.show()
    if step.has("letter_pages") and manuscript_page >= 0:
        _read_enclosure()
        return
    if step.has("desk_work"):
        _reconciliation()
        return
    match str(step.kind):
        "read":_pages()
        "inspect":_inspection()
        "choice","sort":_choices()
        "pack":_packing()
        "sequence":_sequence()
        "cook":_cooking()
        "strike":_strikes()
        "write":_writing()
        "sound":
            _music_card()
        "listen":_listening()
    if step.has("letter_pages"):
        var read_letter:=UI.paper_action(area,_tr("读信","Read letter"),Rect2(776,385,202,48),_enclosure_page.bind(0))
        UI.fit_action(read_letter,25,20)
        read_letter.name="ReadEnclosedLetter"
        if event_id=="old_quarrel":
            read_letter.position=Vector2(892,386)
            read_letter.size=Vector2(202,48)

func _enclosure_page(index:int)->void:
    manuscript_page=index
    notice.visible=index<0
    sound.play("flip")
    _build()
    var active:=area.get_node_or_null("EnclosureNext") as Button
    if active and not active.disabled:active.grab_focus()
    else:
        var back:=area.get_node_or_null("EnclosureBack") as Button
        if back:back.grab_focus()

func _read_enclosure()->void:
    const Stroke=preload("res://scripts/campaign/manuscript_stroke.gd")
    var pages:=_labels("letter_pages")
    if event_id=="old_quarrel":
        pages=Stroke.protected_pages(pages,_labels("sentences"),answer.get("strikes",[]))
    manuscript_page=clampi(manuscript_page,0,pages.size()-1)
    finish_button.hide()
    title_label.hide()
    notice.hide()
    _mount_pages(pages,step.pull_sheet,manuscript_page,Rect2(-8,-145,780,740),true)
    if event_id=="old_quarrel":
        Stroke.print_redactions(reading_stack.documents,_labels("sentences"))
    var back:=UI.paper_action(area,_tr("放回信纸","Put back"),Rect2(788,385,209,48),_enclosure_page.bind(-1))
    back.name="EnclosureBack"


func _restore_letter_layout(pages:Array)->void:
    if not step.has("prior_page_paragraphs") or answer.get("stationery_layout",false):return
    var language:String="en" if controller.host.preferences.values.language=="en" else "zh"
    var previous:Array=step.prior_page_paragraphs[language]
    var old_index:=clampi(int(answer.get("page",0)),0,previous.size()-1)
    var old_seen:Array=answer.get("seen",[])
    var covered:={}
    var anchor:=0
    var start:=0
    for i in previous.size():
        if i==old_index:anchor=start
        var end:=start+int(previous[i])
        if i in old_seen:
            for paragraph in range(start,end):covered[paragraph]=true
        start=end
    var seen:=[]
    start=0
    for i in pages.size():
        var end:=start+str(pages[i]).split("\n\n").size()
        if anchor>=start and anchor<end:answer.page=i
        var complete:=true
        for paragraph in range(start,end):
            if not covered.has(paragraph):
                complete=false
                break
        if complete:seen.append(i)
        start=end
    answer.seen=seen
    answer.stationery_layout=true

func _pages()->void:
    var pages:Array=_labels("pages")
    if expected_token=="war_letter:1" and not answer.get("seven_sheet_layout",false):
        answer.page=0
        answer.seen=[]
        answer.seven_sheet_layout=true
    if expected_token=="war_letter:1":answer.extracted=true
    _restore_letter_layout(pages)
    if expected_token=="grandmother:3" and int(answer.get("layout_version",0))<2:
        # Old saves recorded six short pages. Preserve the reader’s place by paragraph group.
        var previous:Array=answer.get("seen",[])
        var mapped:Array=[]
        for group in 2:
            var first:=group*3
            if first in previous and first+1 in previous and first+2 in previous:
                mapped.append(group)
        answer.seen=mapped
        answer.page=0 if int(answer.get("page",0))<3 else 1
        answer.layout_version=2
    page=clampi(int(answer.get("page",0)),0,pages.size()-1)
    var seen:Array=answer.get("seen",[])
    if page not in seen:seen.append(page)
    answer.seen=seen;answer.page=page
    if expected_token=="grandmother:3":
        _read_first_letter(pages,seen)
        return
    if on_counter:
        title_label.hide()
    if expected_token=="war_letter:1":
        _war_reader(pages,seen)
        return
    var role:String=step.get("pull_sheet",AuthoredMail.COMMON_SHEET)
    var well:=Rect2(-8,-145,780,740) if event_id in LetterInk.WRITERS else READING_WELL
    # Match the actual sheet in the bag and loft, including its top margin.
    if event_id=="last_letter":well=Rect2(-8,LooseSheets.REST.y-area.global_position.y,780,LooseSheets.PAGE.y)
    var paper:=_mount_pages(pages,role,page,well)
    var lens := Desk.new()
    UI.place(lens, area, Rect2(Vector2.ZERO, area.size))
    lens.configure_reader(controller.host.preferences.values.language == "en",paper)
    lens.tool_lifted.connect(func():sound.play("tool"))
    finish_button.disabled=seen.size()<pages.size()

func _mount_pages(pages:Array,role:String,index:int,well:Rect2,enclosure:=false,original_war:=false)->Rect2:
    var pile:=LooseSheets.new()
    reading_stack=pile
    pile.name="LetterSheetStack"
    pile.active_folio=&"LetterFolioCount"
    UI.place(pile,_new_page_leaf(),Rect2(Vector2.ZERO,area.size))
    pile.configure(pages,event_id,role,controller.host.preferences.values.language=="en",index,&"CampaignDocument",well)
    var paper:=pile.resting
    var footer:=Vector2(paper.get_center().x,paper.end.y-53)
    var prev:=_folio_arrow("◀",footer+Vector2(-94,0),-1,pile.turn.bind(-1))
    var next:=_folio_arrow("▶",footer+Vector2(41,0),1,pile.turn.bind(1))
    prev.name="EnclosurePrevious" if enclosure else "PagePrevious"
    next.name="EnclosureNext" if enclosure else "PageNext"
    prev.visible=pages.size()>1
    next.visible=pages.size()>1
    var corner:=MailDesk.bare(Button.new())
    corner.name="LetterCorner"
    pile.page_actions.assign([prev,next,corner])
    corner.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    UI.place(corner,area,Rect2(paper.end-Vector2(65,65),Vector2(65,65)))
    var first_letter:=expected_token=="grandmother:3"
    var sync:=func(i:int):
        prev.disabled=i==0
        next.disabled=i==pages.size()-1
        corner.visible=not enclosure and (i<pages.size()-1 or first_letter)
        corner.accessibility_name=_tr("把信收好","Put the letter away") if next.disabled else _tr("翻到下一页","Turn to the next page")
    sync.call(index)
    corner.pressed.connect(func():
        if pile.turn_motion and pile.turn_motion.is_running():return
        if first_letter and next.disabled:_submit()
        else:pile.turn(1))
    pile.changed.connect(func(i:int):
        if original_war:facsimile_page=i
        elif enclosure:manuscript_page=i
        else:
            var prior:=answer.duplicate(true)
            var seen:Array=answer.get("seen",[]).duplicate()
            if i not in seen:seen.append(i)
            answer.seen=seen
            answer.page=i
            if not kept_letter and not _persist():
                answer=prior
                _build()
                return
            page=i
            finish_button.disabled=seen.size()<pages.size()
        sync.call(i)
        sound.play("sheet_turn",-3.0))
    return paper

func pick_up_loupe()->void:
    for object:Node in area.get_children():
        if object is Desk:
            object.take_from_tray()
            return

func _letter_loupe(object_bounds:Rect2)->Desk:
    var lens:=Desk.new()
    UI.place(lens,area,Rect2(Vector2.ZERO,area.size))
    lens.configure_reader(controller.host.preferences.values.language=="en",object_bounds,Rect2(Vector2(974,0),Desk.TRAY.size))
    lens.tool_lifted.connect(func():sound.play("tool"))
    return lens

func _read_first_letter(pages:Array,seen:Array)->void:
    _mount_pages(pages,"jo_sheet",page,FirstSheet.OPEN)
    _letter_loupe(FirstSheet.OPEN)
    finish_button.disabled=seen.size()<pages.size()

func _folio_arrow(glyph:String,at:Vector2,direction:int,on_turn:=Callable())->Button:
    var turn:=on_turn if on_turn.is_valid() else _page.bind(direction)
    var arrow:=_action(area,glyph,Rect2(at,Vector2(53,40)),turn)
    arrow.accessibility_name=_tr("上一页","Previous page") if direction<0 else _tr("下一页","Next page")
    arrow.add_theme_font_override("font",FirstSheet.EN_HAND)
    arrow.add_theme_font_size_override("font_size",31)
    arrow.add_theme_constant_override("outline_size",0)
    for state in ["font_color","font_focus_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
        arrow.add_theme_color_override(state,Color("4e3c2c"))
    arrow.add_theme_color_override("font_disabled_color",Color("8e7c6366"))
    return arrow

# The seven original scans form one physical stack. Start reading them while
# the envelope is in hand, after permission and before the pull. They remain
# private to this reader and never change the persisted page or seen list.
var _pending_facsimiles:Dictionary={}

func _prepare_facsimiles()->void:
    for i in 7:
        var path:=AuthoredMail.ROOT+("war_facsimile_%d.png"%(i+1))
        if _pending_facsimiles.has(path) or ResourceLoader.has_cached(path):continue
        if ResourceLoader.load_threaded_request(path,"Texture2D")==OK:
            _pending_facsimiles[path]=true

func _facsimile(index:int)->Texture2D:
    var path:=AuthoredMail.ROOT+("war_facsimile_%d.png"%(index+1))
    if _pending_facsimiles.erase(path):
        var scan:=ResourceLoader.load_threaded_get(path) as Texture2D
        if scan!=null:return scan
    return load(path) as Texture2D

func _exit_tree()->void:
    # Closing the envelope before pulling it out still ends each request.
    for path:String in _pending_facsimiles:ResourceLoader.load_threaded_get(path)
    _pending_facsimiles.clear()

# Snapshot only at a rebuild or an existing save point, never on each drag frame.
func _remember_scan_positions()->void:
    if original_scans.is_empty() or not scan_detail:return
    var offsets:=[]
    for sheet in original_scans:
        if not is_instance_valid(sheet) or sheet.get_v_scroll_bar().max_value<=sheet.size.y:return
        offsets.append(sheet.scroll_vertical)
    answer.scan_offsets=offsets

func _war_reader(pages: Array, seen: Array) -> void:
    var object := READING_WELL
    var lens := Desk.new()
    var english: bool = controller.host.preferences.values.language == "en"
    facsimile_page=page
    if not english:
        object=_mount_pages(pages,"war_sheet",page,Rect2(-8,-168,780,804))
        turn_scan=reading_stack.turn
    else:
        var tray:=LooseSheets.new()
        tray.name="OriginalLetterScans"
        UI.place(tray,_new_page_leaf(),Rect2(Vector2.ZERO,area.size))
        # The desk is wider than the paper. Use its height for the whole original.
        # Reserve the lower edge for the tabs, never for another line of ink.
        var sheet_height:=768.0
        var fitted:=Vector2(roundf(sheet_height*831.0/1235.0),sheet_height)
        var origin:=Vector2(382,roundf(30-area.global_position.y))
        var whole:=Rect2(origin-Vector2(floorf(fitted.x*.5),0),fitted)
        var detail:=Rect2(origin-Vector2(361,0),Vector2(722,sheet_height))
        var large:=Vector2(698,1037)
        object=detail
        var scans:Array[ScrollContainer]=[]
        for i in 7:
            var scroll:=ScrollContainer.new()
            scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
            UI.place(scroll,tray,whole)
            var page_art:=TextureRect.new()
            var scan:=AtlasTexture.new()
            scan.atlas=_facsimile(i)
            scan.region=Rect2(31,14,831,1235)
            scan.filter_clip=true
            page_art.texture=scan
            AuthoredMail.filter_paper(page_art)
            page_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
            page_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
            page_art.custom_minimum_size=fitted
            page_art.mouse_filter=Control.MOUSE_FILTER_IGNORE
            scroll.add_child(page_art)
            scans.append(scroll)
        var nav_y:=whole.end.y+17.0
        var previous:=_action(area,"◀",Rect2(238,nav_y,100,50),func():turn_scan.call(-1))
        previous.name="PagePrevious"
        var next:=_action(area,"▶",Rect2(422,nav_y,100,50),func():turn_scan.call(1))
        next.name="PageNext"
        for tab:Button in [previous,next]:
            UI.apply_button_style(tab)
            tab.add_theme_font_override("font",FirstSheet.EN_HAND)
            tab.add_theme_font_size_override("font_size",31)
        var count:=_caption(area,"",Rect2(346,nav_y,68,50),21,UI.INK,true)
        count.name="WarSheetNumber"
        count.add_theme_font_override("font",UI.ACTION_FONT)
        count.add_theme_stylebox_override("normal",UI.label_stock(UI.STOCK_TINT,Vector2(1,2)))
        var zoom:=_action(area,"Enlarge",Rect2(550,nav_y,166,50),func():
            if tray.lifted or tray.held!=null:return
            _remember_scan_positions()
            scan_detail=not scan_detail
            tray.scan_layout.call(tray.current))
        zoom.name="ScanSize"
        UI.apply_button_style(zoom)
        var fit_print:=func():
            var box:=detail if scan_detail else whole
            for i in scans.size():
                var sheet:=scans[i]
                var art:=sheet.get_child(0) as TextureRect
                art.custom_minimum_size=large if scan_detail else fitted
                sheet.size=box.size
                if not scan_detail:sheet.scroll_vertical=0
                var offsets:Variant=answer.get("scan_offsets",[])
                if scan_detail and offsets is Array and i<offsets.size() and (offsets[i] is int or offsets[i] is float):
                    sheet.set_deferred("scroll_vertical",clampi(int(offsets[i]),0,int(large.y-detail.size.y)))
            zoom.text="Full sheet" if scan_detail else "Enlarge"
            zoom.accessibility_name=zoom.text
            UI.fit_action(zoom,23)
        var arrange:=func(index:int):
            var box:=detail if scan_detail else whole
            if scans[0].size!=box.size or zoom.accessibility_name.is_empty():fit_print.call()
            for i in 7:
                var sheet:=scans[i]
                var depth:=i-index
                sheet.position=box.position+(Vector2(depth*1.6,depth*.55) if depth>=0 else Vector2(-14+depth*1.1,2))
                if depth!=0:sheet.name="StoredScroll"+str(i)
                sheet.get_child(0).name="WarFacsimile" if depth==0 else "StoredScan"+str(i)
                sheet.modulate=Color.WHITE.darkened(minf(.14,absf(depth)*.035))
                sheet.mouse_filter=MOUSE_FILTER_STOP if depth==0 else MOUSE_FILTER_IGNORE
                sheet.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO if depth==0 and scan_detail else ScrollContainer.SCROLL_MODE_SHOW_NEVER
            scans[index].name="WarFacsimileScroll"
            for i in index:tray.move_child(scans[i],-1)
            for i in range(6,index-1,-1):tray.move_child(scans[i],-1)
            previous.disabled=index==0
            next.disabled=index==6
            count.text="%d / 7"%(index+1)
            if is_instance_valid(lens.lens):
                lens.lens.focus_on_print(scans[index].get_child(0),scans[index])
        tray.configure_scans(scans,facsimile_page,arrange)
        original_scans=scans
        turn_scan=tray.turn
        tray.changed.connect(func(next_index:int):
            var prior:=answer.duplicate(true)
            var read_pages:Array=answer.get("seen",[]).duplicate()
            if next_index not in read_pages:read_pages.append(next_index)
            answer.seen=read_pages
            answer.page=next_index
            if not kept_letter and not _persist():
                answer=prior
                _build()
                return
            page=next_index
            finish_button.disabled=read_pages.size()<pages.size()
            facsimile_page=next_index
            sound.play("sheet_turn",-3.0))
    UI.place(lens,area,Rect2(Vector2.ZERO,area.size))
    lens.configure_reader(english,object)
    if english:
        var active:=original_scans[facsimile_page]
        lens.lens.focus_on_print(active.get_child(0),active)
    lens.tool_lifted.connect(func():sound.play("tool"))
    finish_button.disabled=seen.size()<pages.size()

func _layout_roadside_card(close: Button) -> void:
    accessibility_name = title_label.text
    title_label.hide()
    _hide_street_target()
    area.position = Vector2(0, 61)
    area.size = Vector2(surface.size.x, 494)
    notice.position = Vector2(184, 574)
    notice.size = Vector2(772, 41)
    notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    notice.add_theme_color_override("font_color", MailDesk.INK)
    notice.add_theme_color_override("font_outline_color", Color("3c2020"))
    notice.add_theme_constant_override("outline_size", 5)
    MailDesk.bare(close)
    close.position=Vector2(846,63)
    close.accessibility_name = _tr("放下贺卡", "Set the card down")
    UI.apply_stationery_action(finish_button, true)
    finish_button.position = Vector2(430, 624)

func _music_card() -> void:
    var button := MailDesk.bare(Button.new())
    button.name = "MusicCardFold"
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    var art_box := Rect2(228,0,680,466)
    UI.place(button,area,Rect2(art_box.position,art_box.size))
    var card := AuthoredMail.place_music_card(button,unfolded_music_card,Rect2(Vector2.ZERO,art_box.size))
    if unfolded_music_card:
        card.opening=0.0
        card.set_open(true,true)
    var caption := _caption(area,"",Rect2(228,465,680,38),27,MailDesk.INK,true)
    caption.add_theme_font_override("font",UI.ACTION_FONT)
    caption.add_theme_color_override("font_outline_color",Color("302828"))
    caption.add_theme_constant_override("outline_size",4)
    var update_label := func():
        caption.text = _tr("合上贺卡","Fold the card") if unfolded_music_card else _tr("打开贺卡","Open the card")
        button.accessibility_name = caption.text
    update_label.call()
    button.pressed.connect(func():
        var was_open := unfolded_music_card
        answer.unfolded = not was_open
        if not _persist():
            answer.unfolded = was_open
            return
        unfolded_music_card = not was_open
        sound.play("letter_fold")
        card.set_open(unfolded_music_card,true)
        update_label.call()
        _update_card_tune()
        _refresh_card_evidence())
    _refresh_card_evidence()
    finish_button.text = controller.host._tr("收进邮袋","Put in mailbag")
    UI.fit_action(finish_button,23)
    if card_player == null:_update_card_tune()

func _update_card_tune() -> void:
    controller.music.stop()
    if card_player == null:
        card_player=AudioStreamPlayer.new()
        card_player.name="MusicCardRecording"
        card_player.stream=controller.MUSIC_CARD_TRACK
        card_player.bus="SolmereAmbience"
        card_player.volume_db=-13.0+controller.MUSIC_CARD_BOOST_DB
        add_child(card_player)
        if step.has("card_cue_seconds"):set_process(true)
    if step.kind=="sound" and area.has_node("MusicCardFold"):
        var leaf:=area.get_node("MusicCardFold").get_child(0) as CardEcho.PopUp
        if is_instance_valid(leaf) and not leaf.has_node("CardEcho"):
            var trace:=CardEcho.new()
            trace.mount(leaf,card_player,float(step.card_cue_seconds),
                controller.host.preferences.values.language=="en",true)
    if unfolded_music_card:
        if not card_player.playing:
            card_player.play()
            sound.focus_story_recording(card_player)
    else:
        card_player.stop()

func _process(_delta:float)->void:
    if locked or not step.has("card_cue_seconds") or answer.get("card_listened",false):return
    if not is_instance_valid(card_player) or not card_player.playing or not unfolded_music_card:return
    if card_player.get_playback_position()<float(step.card_cue_seconds):return
    if not last_save_notice.is_empty():return
    answer.card_listened=true
    answer.card_recording=CARD_RECORDING_ID
    if step.kind=="sound":answer.found=true
    if not _persist():
        answer.erase("card_listened")
        answer.erase("card_recording")
        if step.kind=="sound":answer.erase("found")
        return
    _refresh_card_evidence()

const CardEcho = preload("res://scripts/campaign/card_echo.gd")
var _card_echo: CardEcho

func _card_match_actions()->void:
    _card_echo = null
    if not unfolded_music_card:return
    var desk := area.get_node("EvidenceDesk") as Desk
    var leaf := desk.find_child("Authored_music_open",true,false) as CardEcho.PopUp
    _card_echo = CardEcho.new()
    _card_echo.mount(leaf,card_player,float(step.card_cue_seconds),
        controller.host.preferences.values.language=="en",false)
    _card_echo.touched.connect(func():sound.play("paper",-6.0))
    _card_echo.echoed.connect(_save_card_echo)
    _card_echo.replay.connect(_play_card_again)
    _card_echo.retry.connect(func(reason:String):
        _play_card_again()
        if not last_save_notice.is_empty():return
        if reason=="start":notice.text=_tr("第一孔没对上。听开头那一声。","The first hole was off. Listen for the first roar.")
        elif reason=="early":notice.text=_tr("第一声对了。再往右听听。","First note kept. Try farther right.")
        else:notice.text=_tr("第一声对了。再往左听听。","First note kept. Try farther left."))
    # The glass over the wave covers the next three notes. Put it back
    # after recording the clue, so the next press actually plays a note.
    desk.examined.connect(func():
        if 0 in answer.get("seen",[]) and is_instance_valid(desk) and desk.get_parent()==area:
            desk._return_lens()
            _refresh_card_evidence())

func _play_card_again()->void:
    if locked or not unfolded_music_card:return
    card_player.play(0.0)
    sound.focus_story_recording(card_player)
    _refresh_card_evidence()

func _save_card_echo()->void:
    if locked or not unfolded_music_card or not answer.get("card_listened",false):return
    var before:Variant=answer.get("card_match")
    answer.card_match=step.card_match
    if not _persist():
        if before==null:answer.erase("card_match")
        else:answer.card_match=before
        return
    # A single voice answers the second tap, using the original card recording.
    card_player.play(CardEcho.CALLS[1].x)
    sound.focus_story_recording(card_player)
    _refresh_card_evidence()

func _refresh_card_evidence()->void:
    var listened:bool=answer.get("card_listened",false)==true
    if step.kind=="sound":
        finish_button.disabled=not listened
        finish_button.visible=listened
        notice.text=""
    elif step.has("card_match"):
        var matched:bool=answer.get("card_match")==step.card_match
        if is_instance_valid(_card_echo):_card_echo.sync(listened,matched)
        var examined:bool=0 in answer.get("seen",[])
        finish_button.disabled=not (examined and listened and matched)
        notice.text=""
        if unfolded_music_card and listened:
            if not matched:
                notice.text=_tr("听两声吼叫，依次点它们起音的小孔。","Tap the holes where the two roars start, in order.")
            elif examined:
                notice.text=InspectionPages.data[expected_token].pages[0].note[int(controller.host.preferences.values.language=="en")]
            else:
                notice.text=_tr("用放大镜看孔边的两道声纹。","Look at the two traces above the holes with the lens.")
    if not last_save_notice.is_empty():notice.text=last_save_notice

func _inspection() -> void:
    var english: bool = controller.host.preferences.values.language == "en"
    var entry: Dictionary = InspectionPages.data[expected_token]
    var pages: Array = entry.pages
    page = clampi(int(answer.get("page", 0)), 0, pages.size() - 1)
    answer.page = page
    var seen: Array = answer.get("seen", [])
    answer.seen = seen
    accessibility_name = _localized(step,"title") if step.has("folio") else entry.title[1 if english else 0]
    title_label.hide()
    notice.text=""
    var exterior=preload("res://scripts/campaign/sealed_address_work.gd")
    if expected_token in exterior.KINDS and seen.is_empty() and not answer.get("exterior_restored",false):
        finish_button.hide()
        var work=exterior.new()
        UI.place(work,area,Rect2(Vector2.ZERO,area.size))
        work.configure(expected_token,answer.get("exterior",{}),english)
        work.checkpoint.connect(func(saved:Dictionary):
            answer.exterior=saved
            if work.mode=="pieces" and work.finished:answer.exterior_restored=true
            _persist())
        if work.mode=="flap":
            work.paper_moved.connect(func():sound.play("paper"))
        elif work.mode=="pieces":
            work.fragment_contact.connect(func(cue_name:String):sound.play(cue_name))
        work.restored.connect(func():
            if work.mode=="flap":answer.exterior=work.progress.duplicate(true)
            answer.exterior_restored=true
            if not _persist():answer.erase("exterior_restored")
            else:sound.play("paper")
            _build.call_deferred())
        return
    if step.has("repair_reaction") and answer.get("exterior_restored",false) and seen.is_empty() and not answer.get("signature_reflected",false):
        finish_button.hide()
        AuthoredMail.place(area,"rae_closed",AuthoredMail.RAE_ENVELOPE,true)
        AuthoredMail.place_rae_enclosure(area,AuthoredMail.RAE_ENCLOSURE)
        _show_repair_reaction()
        return
    if expected_token=="rae:0" and seen.is_empty() and not answer.get("enclosure_returned",false):
        finish_button.hide()
        var hand:=LetterHandling.new()
        hand.name="ReturnRaeEnclosure"
        UI.place(hand,area,Rect2(Vector2.ZERO,area.size))
        hand.configure("rae",0,_tr("把折好的信纸放回信封","Return the folded letter"),_tr,sound)
        hand.handled.connect(func():
            answer.enclosure_returned=true
            if not _persist():answer.erase("enclosure_returned")
            _build.call_deferred(),CONNECT_ONE_SHOT)
        hand.from_piece.grab_focus()
        return
    finish_button.show()
    var desk := Desk.new()
    UI.place(desk, area, Rect2(Vector2.ZERO, area.size))
    desk.name = "EvidenceDesk"
    var folio: String = step.get("folio","")
    var printed: Array = step.get("pages_en",step.pages) if english else step.pages
    if folio == "comparison":
        desk.configure_comparison(printed, pages, seen, english)
        desk.spread_examined.connect(func(index: int):
            if index not in seen:
                seen.append(index)
                if not _persist():
                    seen.erase(index)
                    _build()
                    return
                sound.play("paper")
            finish_button.disabled = seen.size() < pages.size())
    else:
        var record: Dictionary = pages[page].duplicate(true)
        var prepared_pages: Array = answer.get("prepared_pages", [])
        record.prepared = page in prepared_pages
        if expected_token=="rae:0":
            record.listening_log=page
            record.notebook_line=pages[0].ink[int(english)].get_slice("\n",0)
        elif expected_token=="old_quarrel:0":
            record.historic_stamp=true
        elif expected_token=="music_home:1":
            record.echo_pattern=true
        if expected_token=="cici_forward:0" and answer.get("exterior_restored",false):
            # Preserve just the reading on the paper the player actually aligned.
            record.forwarding_mark="PIER · %d"%preload("res://scripts/campaign/postal_reconciliation_rules.gd").FORWARDING_REFERENCE if answer.get("case_verified",false) else "CICI"
        if expected_token=="offer:0":
            record.repaired=answer.get("leaf",{}).get("fixed",false)
            if answer.get("case_verified",false):
                record.note=[preload("res://scripts/puzzles/folio.gd").finding(expected_token,answer,false),preload("res://scripts/puzzles/folio.gd").finding(expected_token,answer,true)]
        desk.trace_prepared.connect(func():
            if page not in prepared_pages:
                prepared_pages.append(page)
                answer.prepared_pages = prepared_pages
                if not _persist():
                    prepared_pages.erase(page)
                    _build())
        desk.handling_sound.connect(sound.play)
        if step.has("pull_sheet"):
            record.inside_sheet = step.pull_sheet
            record.inside_writer = event_id
            record.inside_tint = AuthoredMail.letter_tint(event_id,page)
        else:
            record.authored_mail = AuthoredMail.inspection(expected_token, page, record.material)
        if expected_token in ["music_found:1","music_home:1"]:
            var opened := page==0 if expected_token=="music_found:1" else unfolded_music_card
            record.authored_mail="music_open" if opened else "music_folded"
            record.animate_hinge=animate_card_turn
            if unfolded_music_card!=opened or card_player==null:
                unfolded_music_card=opened
                _update_card_tune()
        if record.has("trace_notes"):
            # Legacy observations of this page recorded both facts together.
            var marks:Array=answer.get("trace_marks",[0,1] if page in seen else [])
            record.trace_marks=marks
            record.prepared=record.prepared or 0 in marks
            desk.spread_examined.connect(func(index:int):
                if index in marks:return
                var first:=not seen.has(page)
                marks.append(index)
                answer.trace_marks=marks
                if first:seen.append(page)
                if not _persist():
                    marks.erase(index)
                    if first:seen.erase(page)
                    _build()
                    return
                sound.play("paper")
                finish_button.disabled=false)
        if folio == "programme":
            record.material = "programme"
            var sections:PackedStringArray = str(printed[page]).split("\n\n",true,1)
            if sections.size()==2:
                record.transcript=page==1
                record.header = [sections[0],sections[0]]
                record.ink = [sections[1],sections[1]]
            else:
                record.ink = [printed[page],printed[page]]
        if expected_token=="returned_mayor:0" and record.get("direct_lookup",false):
            record.has_forepaw=controller.journey.state.events.mayor.choices.get("4",{}).get("choice")=="paw"
        if expected_token in ["theo:1","radio:1"]:
            record.at_shelf=true
            record.rows=preload("res://scripts/campaign/claim_book.gd").LINES[event_id]
            record.header=preload("res://scripts/campaign/claim_book.gd").TITLE[event_id]
        if record.has("rows"):
            var saved_rows:Dictionary=answer.get("pencil_rows",{})
            record.pencil_rows=saved_rows.get(str(page),[])
            desk.pencil_changed.connect(func():
                var prior:Dictionary=answer.get("pencil_rows",{}).duplicate(true)
                var marked:Dictionary=prior.duplicate(true)
                if desk.crossed_rows.is_empty():marked.erase(str(page))
                else:marked[str(page)]=desk.crossed_rows.duplicate()
                answer.pencil_rows=marked
                if not _persist():
                    answer.pencil_rows=prior
                    desk.crossed_rows=Desk._row_indices(prior.get(str(page),[]),desk.ledger_hits.size())
                    desk._pencil_state()
                else:sound.play("paper",-6.0))
        desk.configure(record, page in seen, english)
        if record.get("at_shelf",false):
            desk.tool_lifted.connect(func():sound.play("tool"))
            desk.showing_reference=true
            desk.reference_paper.show()
            finish_button.hide()
            finish_button.disabled=true
            _parcel_shelf(desk)
            return
    desk.tool_lifted.connect(func(): sound.play("tool"))
    desk.examined.connect(func():
        if table_saving or page in seen:return
        if expected_token=="music_home:1" and not unfolded_music_card:
            notice.text=_tr("先把贺卡打开听一听。","Open the card and listen first.")
            return
        seen.append(page)
        var saved:bool=(await _persist_table()) if _table_inspection() else _persist()
        var requested_face:=queued_card_face
        queued_card_face=-1
        if not is_inside_tree():return
        if not saved:
            seen.erase(page)
            _build()
            return
        sound.play("paper")
        if requested_face>=0 and not locked and controller.host.modal==self and is_instance_valid(desk) and desk.get_parent()==area:
            _page(requested_face-page)
            return
        if page==0 and expected_token in ["tarot_damage:0","rae:0"]:
            preload("res://scripts/campaign/heirloom_words.gd").earn(controller,"Observe","tarot_carton" if expected_token=="tarot_damage:0" else "show_program")
        if step.has("card_match"):_refresh_card_evidence()
        elif expected_token=="returned_mayor:0":
            _return_work()
        else:finish_button.disabled = seen.size() < pages.size())
    var folding_card := expected_token=="music_found:1"
    if folding_card:
        var folded := page==1
        var action:=_action(area,_tr("打开贺卡","Open the card") if folded else _tr("合上贺卡","Fold the card"),
            Rect2(259,400,230,48),_page.bind(-1 if folded else 1))
        action.name="PagePrevious" if folded else "PageNext"
        UI.apply_button_style(action)
        UI.fit_action(action,23)
    elif expected_token=="music_home:1":
        var action:=_action(area,_tr("合上贺卡","Fold the card") if unfolded_music_card else _tr("打开贺卡","Open the card"),
            Rect2(259,400,230,48),_flip_returning_card)
        action.name="DayFiveMusicCardFold"
        UI.apply_button_style(action)
        UI.fit_action(action,23)
        if not unfolded_music_card:
            # This cover carries no evidence until the paper opens. Its
            # printed face should operate the same hinge as the small tab.
            var cover:=desk.find_child("Authored_music_folded",true,false) as CardEcho.PopUp
            if cover:
                var touch:=MailDesk.bare(Button.new())
                touch.name="OpenCardCover"
                touch.focus_mode=FOCUS_NONE
                touch.mouse_default_cursor_shape=CURSOR_POINTING_HAND
                touch.accessibility_name=action.text
                var to_desk:=desk.get_global_transform().affine_inverse()*cover.get_global_transform()
                UI.place(touch,desk,to_desk*cover.closed_bounds())
                desk.move_child(touch,desk.lens.get_index())
                touch.mouse_entered.connect(func():cover.modulate=Color(1.08,1.06,1.02))
                touch.mouse_exited.connect(func():cover.modulate=Color.WHITE)
                touch.pressed.connect(_flip_returning_card)
    elif pages.size() > 1 and folio != "comparison":
        var prev := _action(area, "◀", Rect2(180,411,100,50),func():_page(-1))
        prev.name = "PagePrevious"
        prev.disabled = page == 0
        prev.visible = not prev.disabled
        if page > 0:
            _label_source_tab(prev, pages[page-1], true, english)
        var pagination := UI.label(area, "%d / %d" % [page+1,pages.size()], Rect2(295,411,140,50),21)
        # Some sources open over a busy street or the bookshop, without the counter.
        pagination.name="SourcePage"
        pagination.add_theme_font_override("font",UI.ACTION_FONT)
        pagination.add_theme_font_size_override("font_size",21)
        pagination.add_theme_stylebox_override("normal",UI.label_stock(UI.STOCK_TINT,Vector2(6,2)))
        pagination.add_theme_color_override("font_color",UI.INK)
        pagination.autowrap_mode=TextServer.AUTOWRAP_OFF
        pagination.clip_text=true
        pagination.size=Vector2(140,50)
        pagination.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        pagination.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        var update_marks:=func():
            if is_instance_valid(pagination):
                pagination.text="%d / %d" % [page+1,pages.size()]
                if page in seen and seen.size()<pages.size():
                    pagination.text+="  "+_tr("已查","Seen")
        update_marks.call()
        desk.examined.connect(update_marks)
        var next := _action(area, "▶", Rect2(450,411,100,50),func():_page(1))
        next.name = "PageNext"
        next.disabled = page == pages.size()-1
        next.visible = not next.disabled
        if not next.disabled:
            _label_source_tab(next, pages[page+1], false, english)
    if folio!="comparison" and not folding_card and expected_token!="music_home:1":
        var edge:=Button.new()
        edge.name="ObjectEdge"
        edge.flat=true;MailDesk.bare(edge)
        edge.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
        edge.accessibility_name=_tr("翻看下一面","Turn over") if page+1<pages.size() else _tr("查看漏看的那面或收好","Check a missed side or put away")
        UI.place(edge,area,Rect2(Desk.OBJECT.end-Vector2(95,57),Vector2(95,57)))
        edge.pressed.connect(func():
            if page+1<pages.size():_page(1)
            elif not finish_button.disabled:_submit()
            elif page in seen:
                for earlier in page:
                    if earlier not in seen:
                        _page(earlier-page)
                        return
                if expected_token=="returned_mayor:0" and last_save_notice.is_empty():
                    _check_return_disposition()
            else:
                _invite_inspection(desk))
    finish_button.text = _localized(step,"finish","Put away" if english else "收好")
    finish_button.disabled = seen.size() < pages.size()
    notice.position=Vector2(306,745)-surface.position
    notice.size=Vector2(854,72)
    notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    notice.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    notice.add_theme_font_size_override("font_size",22)
    notice.add_theme_color_override("font_color",UI.INK)
    if not notice.has_node("FindingPaper"):
        var paper:=Panel.new()
        paper.name="FindingPaper"
        paper.mouse_filter=MOUSE_FILTER_IGNORE
        paper.show_behind_parent=true
        notice.add_child(paper)
        paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        paper.offset_left=-18
        paper.offset_right=18
        paper.add_theme_stylebox_override("panel",UI.label_stock(Color("eee0c7"),Vector2(12,5)))
        paper.hide()
        notice.draw.connect(func():paper.visible=not notice.text.strip_edges().is_empty())
    var read_detail:=func():
        if not is_instance_valid(desk) or desk.get_parent()!=area:return
        if not last_save_notice.is_empty():
            notice.text=last_save_notice
            return
        if expected_token=="music_home:1" and not unfolded_music_card and desk.found and page not in seen:
            notice.text=_tr("先把贺卡打开听一听。","Open the card and listen first.")
            return
        notice.text=""
        # The two marked-up passages already show the comparison on the sheets.
        if folio=="comparison" or expected_token=="old_quarrel:0":return
        if page in seen and not is_instance_valid(desk.ledger_margin):
            var fact:String=desk.finding
            if fact.is_empty():fact=pages[page].get("field_note",["",""])[int(english)]
            notice.text=fact
    # Let the player search first. Reuse the slip, never cover a finding or
    # a save warning, and never use the loop label itself as a question.
    desk.search_stalled.connect(func():
        if desk.get_parent()!=area or page in seen or not notice.text.is_empty() or not last_save_notice.is_empty():return
        notice.text=_search_question(entry,english))
    read_detail.call()
    desk.examined.connect(read_detail)
    desk.spread_examined.connect(func(_index:int):read_detail.call())
    if expected_token=="returned_mayor:0":
        _return_work()
    if step.has("card_match"):
        _card_match_actions()
        _refresh_card_evidence()
        if page in seen and answer.get("card_match","")!=step.card_match:read_detail.call()

func _search_question(entry:Dictionary,english:bool)->String:
    match expected_token:
        "music_found:1":
            return _tr("刚才的声音是从哪儿冒出来的？","Where did that sound come from?") if page==0 else _tr("封面上写了谁的名字吗？","Is there a name on the cover?")
        "grandmother:1":
            return entry.question[int(english)] if page==0 else _tr("外婆是怎么把信封扣上的？","How did Grandma fasten the envelope?")
        "war_letter:0":return _tr("信封上还贴了张便签。谁留的？","Who left the note on the envelope?")
        "blank:0":return _tr("布面上还能辨出字吗？","Can you make out any lettering on the fabric?")
    return entry.question[int(english)]

func _invite_inspection(desk:Desk)->void:
    if not last_save_notice.is_empty() or not is_instance_valid(desk):return
    if is_instance_valid(desk.trace) and not desk.trace.ready_to_read:
        if is_instance_valid(desk.trace.handle):desk.trace.handle.grab_focus()
        return
    # A player who reaches for the corner too soon can inspect without
    # travelling back to the tool tray. Never centre the lens on the answer.
    var hint:=_tr("把镜片移到纸上的痕迹。","Move the lens over a mark.")
    if not desk.carrying:desk.take_from_tray()
    notice.text=hint
    desk.lens.visibility_changed.connect(func():
        if is_instance_valid(desk) and desk.get_parent()==area and notice.text==hint:
            notice.text="",CONNECT_ONE_SHOT)

func _return_work() -> void:
    var comparison: Array = answer.get("seen",[])
    var choose := area.get_node_or_null("ReturnDocket")
    if is_instance_valid(choose):
        area.remove_child(choose)
        choose.queue_free()
    finish_button.disabled = not (0 in comparison and 1 in comparison) or not answer.has("return_disposition")
    if page != 1 or not (0 in comparison and 1 in comparison):return
    var docket := Reconciliation.new()
    docket.name = "ReturnDocket"
    docket.mouse_filter = Control.MOUSE_FILTER_IGNORE
    UI.place(docket,area,Rect2(773,236,250,193))
    docket.docket_return(answer,controller.host.preferences.values.language=="en")
    docket.revised.connect(func(changes:Dictionary,cue:String,node_name:String):
        var previous := answer.duplicate(true)
        var had_focus := get_viewport().gui_get_focus_owner()!=null
        answer.merge(changes,true)
        if _persist():
            notice.text=""
            sound.play(cue)
        else:
            answer = previous
        _return_work()
        var target := area.find_child(node_name,true,false) as Control
        if had_focus and target:target.grab_focus())

func _check_return_disposition() -> bool:
    var issue := Reconciliation.Rules.return_discrepancy(answer)
    match issue:
        "compare":notice.text=_tr("在昨日签收簿里对号。","Match the number in yesterday’s register.")
        "choose":notice.text=_tr("这封信怎么退回来的？挑张归档签。","Why did it come back? Pick a filing slip.")
        "unclaimed":notice.text=_tr("07 号有爪印，已经签收过。","No. 07 has a paw signature.")
        "mailroom":notice.text=_tr("代签的是 08 号。07 号留的是爪印。","The mailroom signed for No. 08. No. 07 has a paw print.")
    return issue.is_empty()

func _flip_returning_card()->void:
    var opened := not unfolded_music_card
    answer.unfolded=opened
    if not _persist():
        answer.unfolded=unfolded_music_card
        return
    unfolded_music_card=opened
    sound.play("letter_fold")
    _update_card_tune()
    animate_card_turn=true
    _build()
    animate_card_turn=false

func _label_source_tab(button:Button, record:Dictionary, previous:bool, english:bool)->void:
    var sides:Array = record.get("tab",record.get("header",["另一面","Other side"]))
    var caption:String = str(sides[int(english)]) if sides.size()>int(english) else ""
    if caption.strip_edges().is_empty():caption=_tr("另一面","Other side")
    button.position.x = 0 if previous else 450
    button.size.x = 280
    UI.apply_button_style(button)
    UI.NavigationMark.caption(button,"◀ "+caption if previous else caption+" ▶",22)
    UI.fit_action(button,23)
    button.accessibility_name = caption
    button.accessibility_description = _tr("在纸上滚动滚轮，或按上翻页键、下翻页键。","Scroll over the paper, or use Page Up / Page Down.")

func _new_page_leaf()->Control:
    page_leaf = Control.new()
    page_leaf.name = "ReadingLeaf"
    page_leaf.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(page_leaf,area,Rect2(Vector2.ZERO,area.size))
    return page_leaf

func _ease_in_leaf(offset:Vector2,turn:bool)->void:
    if not is_instance_valid(page_leaf):return
    var leaf := page_leaf
    turning_page = true
    leaf.position = offset
    leaf.pivot_offset = leaf.size*.5
    leaf.rotation = offset.x*.00075 if turn else 0.0
    leaf.modulate.a = .76
    var landing := leaf.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    landing.tween_property(leaf,"position",Vector2.ZERO,.22)
    landing.tween_property(leaf,"rotation",0.0,.22)
    landing.tween_property(leaf,"modulate:a",1.0,.15)
    landing.chain().tween_callback(func():turning_page=false)

func _table_inspection()->bool:
    return not waiting_mail and not kept_letter and expected_token in ["music_found:1","war_letter:0"]

func _page(direction:int,animate:=true)->void:
    if table_saving:
        # The player can fold the card as soon as the lens reveals a clue.
        # Keep one turn during that write. Never chain turns through a second face.
        if expected_token=="music_found:1" and not close_after_table and answer.get("page",-1)==page and page+direction in [0,1]:
            queued_card_face=page+direction
        return
    if turn_scan.is_valid():
        turn_scan.call(direction)
        return
    if reading_stack:
        reading_stack.turn(direction)
        return
    if turning_page:return
    var count := _labels("pages").size()
    var next := clampi(page+direction,0,maxi(0,count-1)) if count>0 else page+direction
    if next==page:return
    var previous_page := page
    var previous_seen:Array=answer.get("seen",[])
    if expected_token=="grandmother:3" and next not in previous_seen:
        answer.seen=previous_seen+[next]
    answer.page=next
    var folds_card := expected_token=="music_found:1"
    if folds_card and _table_inspection():
        # The old face can no longer accept a new observation while its
        # replacement is being saved. Rebuild either way to restore the lens.
        var desk:=area.get_node_or_null("EvidenceDesk")
        if desk!=null:desk.process_mode=Node.PROCESS_MODE_DISABLED
    var saved:bool=(await _persist_table()) if _table_inspection() else (kept_letter or _persist())
    if not is_inside_tree():return
    if not saved:
        answer.page=previous_page
        if expected_token=="grandmother:3":
            answer.seen=previous_seen
            _build()
        elif folds_card:
            _build()
        return
    sound.play("letter_fold" if folds_card else "flip")
    animate_card_turn=animate and folds_card
    _build()
    animate_card_turn=false
    if animate and not folds_card:_ease_in_leaf(Vector2(24.0*direction,3),true)

func _choices()->void:
    finish_button.visible=false
    if expected_token=="visible:1":
        title_label.hide()
        area.position=Vector2.ZERO
        area.size=surface.size
        notice.position=Vector2(576,532)
        notice.size=Vector2(469,76)
        notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        notice.add_theme_color_override("font_color",Color("913f30"))
        var letter:Dictionary=controller.journey.event(event_id).steps[0]
        var routing:=Reconciliation.new()
        UI.place(routing,area,Rect2(Vector2.ZERO,area.size))
        routing.exchange_application(letter,step,controller.host.preferences.values.language=="en",func(id:String):
            if locked:return
            if id=="turn":
                sound.play("paper")
                return
            if id!="music":
                sound.play("paper")
                notice.text=_tr("预约要写明哪一天来录。","A booking needs a recording date.") if id=="studio" else _tr("信里没附歌词。","There are no lyrics enclosed.")
                return
            answer.choice=id
            _submit())
        return
    if expected_token in ["theo:2","radio:2"]:
        _parcel_shelf()
        return
    if expected_token=="grandmother:2":
        _first_envelope()
        return
    if expected_token in ["returned_mayor:2","dog_gift:1"]:
        title_label.hide()
        area.position=Vector2.ZERO
        area.size=surface.size
        var replies:=preload("res://scripts/campaign/star_south_reply.gd").new()
        UI.place(replies,area,Rect2(Vector2.ZERO,area.size))
        replies.configure(self)
        return
    if expected_token=="mayor:4":
        _signature_choices()
        return
    if expected_token in ["cat_letter:2","old_quarrel:2"]:
        _handled_envelope_choice()
        return
    var with_envelope := expected_token in ["rae:1", "blank:1"]
    if with_envelope:
        var role := AuthoredMail.sealed_for(event_id)
        AuthoredMail.place(area,role,Rect2(475,2,222,area.size.y-12),event_id=="rae",controller.host.preferences.values.language=="en")
    var button_width := 443.0 if with_envelope else area.size.x
    for i:int in step.options.size():
        var option:Dictionary=step.options[i]
        var box:=Rect2(0,8+i*75,button_width,58)
        var button:=UI.ink_action(area,_localized(option,"label"),box,func():answer.choice=option.id;_submit())
        button.add_theme_font_size_override("font_size",22)
        button.alignment=HORIZONTAL_ALIGNMENT_LEFT
        button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        button.name="Choice_"+str(option.id)

func _handled_envelope_choice()->void:
    title_label.hide()
    var cat:=event_id=="cat_letter"
    # On the undecided private letter only a deliberate extraction commits
    # the route. A flap-only draft from an older version is still reversible.
    if not cat and not answer.get("extracted",false) and answer.has("flap_open"):
        answer.erase("flap_open")
        _persist()
    var sheet_index:=3 if cat else 5
    var next_step:Dictionary=controller.journey.event(event_id).steps[sheet_index]
    var pocket:=Rect2(190,130,620,320) if cat else Rect2(388,130,620,320)
    var pull:=preload("res://scripts/campaign/letter_pull.gd").new()
    UI.place(pull,area,Rect2(Vector2.ZERO,area.size))
    pull.configure(AuthoredMail.sealed_for(event_id),next_step.pull_sheet,
        controller.host.preferences.values.language=="en",answer.get("flap_open",false),
        AuthoredMail.letter_tint(event_id),pocket)
    pull.unsealed.connect(func():
        if not cat:
            sound.play("letter_fold")
            return
        answer.flap_open=true
        if _persist():sound.play("letter_fold")
        else:
            answer.erase("flap_open")
            _build())
    pull.rustled.connect(func():sound.play("paper"))
    pull.extracted.connect(func():
        answer.choice="open" if cat else "edit"
        answer.flap_open=true
        answer.extracted=true
        _submit()
        if not locked:
            answer.erase("choice")
            answer.erase("extracted")
            if not cat:answer.erase("flap_open")
            _build())
    if not cat:
        for i in 3:
            var option:Dictionary=step.options[i]
            var button:=_action(area,_localized(option,"label"),Rect2(18,108+i*82,337,63),func():
                answer.choice=option.id
                _submit())
            button.name="Choice_"+str(option.id)
    pull.grab_focus()

func _signature_choices()->void:
    title_label.text = _tr("投递回执","Delivery receipt")
    controller.place_carried_exterior(area,event_id,Rect2(8,5,245,135))
    _caption(area,_tr("谁来签收？","Who’ll sign?"),Rect2(281,-12,390,33),20,Color("705b50"))
    for i in step.options.size():
        var option:Dictionary = step.options[i]
        var caption := _tr("请 cici 代签","Ask cici to sign") if option.id=="cici" else _tr("让南星按爪印","Star South’s paw print")
        var button := preload("res://scripts/rebuild/scene_dialogue.gd").paper_button(area,caption,Rect2(278,24+68*i,391,53))
        button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        button.name = "Choice_"+str(option.id)
        button.accessibility_name = _localized(option,"label")
        button.pressed.connect(func():answer.choice=option.id;_submit())

func _parcel_shelf(register:Control=null) -> void:
    title_label.hide()
    var station:=preload("res://scripts/campaign/claim_pickup.gd").new()
    station.name="ClaimPickup"
    UI.place(station,area,Rect2(-area.global_position,Vector2(1600,900)))
    station.configure(self,register)
    if register!=null:
        notice.position=Vector2(74,746)
        notice.size=Vector2(832,50)
        return
    notice.position=Vector2(-126,530)
    notice.size=Vector2(720,84)
    surface.get_node("CampaignClose").position=Vector2(1250,-55)

func _first_envelope()->void:
    # The cord and folded sheet leave time to read the score off-thread.
    # Only the existing open-paper transition may start the music.
    preload("res://scripts/campaign/ending_reel.gd").warm_letter_score(controller.host.sound)
    title_label.position=Vector2(152,688)
    title_label.size=Vector2(940,64)
    title_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    title_label.add_theme_font_size_override("font_size",25)
    title_label.add_theme_color_override("font_color",Color("fff1cf"))
    title_label.text=controller._task_summary()
    title_label.show()
    var handling:String=answer.get("handling","sealed")
    if handling in ["inside","folded"]:
        _handle_first_sheet(handling)
        return
    title_label.hide()
    var seal:=preload("res://scripts/campaign/first_letter_seal.gd").new()
    seal.name="FirstLetterSeal"
    UI.place(seal,area,FirstSheet.ENVELOPE)
    seal.cue.connect(sound.play)
    var fine_print:Label=seal.add_address(seal,Rect2(Vector2.ZERO,seal.size),controller.host.preferences.values.language=="en")
    var loupe:=_letter_loupe(FirstSheet.ENVELOPE.grow(22))
    # The address is optional. Leave the glass available on hover, focus and L,
    # but give the one idle movement to the loose end while the seal is tied.
    loupe.loupe_hint.kill()
    seal.invite_grip(loupe)
    var read_ink:=Button.new()
    read_ink.name="ReadEnvelopeAddress"
    read_ink.accessibility_name=_tr("细看信封上的字","Look closer at the address")
    read_ink.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    MailDesk.bare(read_ink)
    var ink_bounds:Rect2=seal.get_node("OutsideAddress").get_global_rect().merge(fine_print.get_global_rect())
    UI.place(read_ink,area,area.get_global_transform().affine_inverse()*ink_bounds.grow(5))
    read_ink.pressed.connect(func():
        var point:=fine_print.get_global_rect().get_center()
        loupe.read_print_at(loupe.get_global_transform().affine_inverse()*point))
    area.move_child(read_ink,loupe.get_index())
    seal.opened.connect(_save_handling.bind("inside"))
    seal.focus_mode=Control.FOCUS_ALL
    seal.offer_untying(controller.host.preferences.values.language=="en")
    seal.grab_focus()
    var tip:=_tr("捏住绳头，沿两颗纸扣的外侧，朝同一个方向绕两圈。","Hold the loose end. Circle both buttons together twice in either direction.")
    seal.accessibility_name=tip+" "+_tr("用左方向键也能绕松这两圈。","You can also unwind both turns with the Left arrow.")

func _save_handling(next:String)->void:
    var previous:String=answer.get("handling","sealed")
    answer.handling=next
    if not _persist():
        answer.handling=previous
    else:
        notice.text=""
    _build()

func _handle_first_sheet(handling:String)->void:
    var sheet:=FirstSheet.new()
    sheet.name="FirstLetterSheet"
    UI.place(sheet,area,Rect2(Vector2.ZERO,Vector2(1036,685)))
    var inside:=handling=="inside"
    sheet.configure(FirstSheet.Phase.INSIDE if inside else FirstSheet.Phase.FOLDED,controller.journey.event("grandmother").steps[3].pages.size())
    var english:bool=controller.host.preferences.values.language=="en"
    var letter:Dictionary=controller.journey.event("grandmother").steps[3]
    var written:Array=letter.get("pages_en",letter.pages) if english else letter.pages
    sheet.write_page(str(written[0]),english)
    sheet.cue.connect(sound.play)
    if inside:
        sheet.finished.connect(_save_handling.bind("folded"))
    else:
        sheet.finished.connect(func():
            answer.choice="anne"
            _submit()
            if not locked:_build())
    var caption:String=controller.host._tr("抽出信纸","Draw out the letter") if inside else controller.host._tr("展开信纸","Unfold the letter")
    _letter_loupe(FirstSheet.ENVELOPE.grow(40) if inside else FirstSheet.FOLDED)
    sheet.focus_mode=Control.FOCUS_ALL
    sheet.accessibility_name=caption

# The slip and the paper both follow the last saved gesture. Reading the
# slip must not rewrite legacy answers or mark the item as dispatched.
static func sequence_actions(token:String, page:Dictionary, saved:Dictionary)->Array:
    var actions:Array=saved.get("actions",[])
    if token=="portfolio:2":
        # Older saves counted a redundant fold and insertion before sealing.
        return actions.filter(func(action:String): return action in page.actions)
    return actions

static func sequence_caption(token:String, page:Dictionary, count:int, english:bool)->String:
    if count < page.actions.size():
        var labels:Array=page.get("actions_en" if english else "actions_zh",page.actions)
        return str(labels[count])
    match str(page.get("outbox_item","")):
        "parcel","application_parcel":
            return "Use the Outgoing parcels tray" if english else "放进待运包裹区"
        "":
            if token=="somewhere:1":return "Post your letter" if english else "投进发信格"
            return "File the mail" if english else "收好邮件"
        _:
            return "Drop it in “Outgoing mail”" if english else "投进发信格"

func _other_letters()->void:
    if locked or controller.host.modal!=self:return
    var hand:=area.get_node_or_null("LetterHandling") as LetterHandling
    if hand!=null and (hand.tracking or hand.committing):return
    var game=controller.host
    request_close()
    if not is_instance_valid(game.modal):game._open_workshop("seated")

# Ink the chosen wording on the actual insert. Taking the paper early
# finishes the stroke immediately and never delays a drag or a key press.
func _write_reply(hand:LetterHandling)->void:
    const Tools=preload("res://modules/letter_office/desk_tools.gd")
    var ink:=hand.moving_art.find_child("PublicLetterSignoff",true,false) as Label
    if ink==null or ink.text.is_empty():return
    var feather:=Control.new()
    feather.name="ReplyQuill"
    feather.mouse_filter=MOUSE_FILTER_IGNORE
    feather.scale=Vector2.ONE*.65
    # The ink is clipped to its text column. The quill must cross the edge.
    ink.get_parent().add_child(feather)
    feather.draw.connect(Tools.pen.bind(feather,-Tools.NIB))
    ink.visible_characters_behavior=TextServer.VC_CHARS_AFTER_SHAPING
    ink.visible_characters=0
    var stroke:=ink.create_tween()
    stroke.tween_method(func(n:int):
        ink.visible_characters=n
        var glyph:=ink.get_character_bounds(n-1)
        if glyph.has_area():feather.position=ink.position+glyph.end-Vector2(2,4),
        1,ink.text.length(),clampf(ink.text.length()*.018,.6,1.2))
    var finish:=func():
        ink.visible_characters=-1
        feather.hide()
    stroke.tween_callback(finish)
    hand.from_piece.button_down.connect(func():
        if stroke.is_running():
            stroke.kill()
            finish.call(),CONNECT_ONE_SHOT)

func _sequence() -> void:
    # The usual counter ink is cream on wood. This notice has its own paper.
    notice.add_theme_stylebox_override("normal",UI.label_stock(Color("f4e9d4"),Vector2(16,5)))
    notice.add_theme_color_override("font_color",Color("843f39"))
    notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    notice.visible=not notice.text.is_empty()
    var actions:=sequence_actions(expected_token,step,answer)
    if expected_token=="portfolio:2":answer.actions=actions
    if event_id=="cover_letter" and preview_cover:
        _cover_draft(false)
        return
    var count := actions.size()
    var total: int = step.actions.size()
    var last_letter := event_id == "somewhere"
    var outbox_item: String = str(step.get("outbox_item",""))
    var outgoing := count == total and not outbox_item.is_empty()
    finish_button.hide()
    # Older saves may already have every operation recorded and be waiting for filing.
    if count >= total and not last_letter and not outgoing:
        finish_button.show()
        finish_button.text = _tr("收好邮件","File the mail")
        return
    var hand := LetterHandling.new()
    hand.name = "LetterHandling"
    UI.place(hand,area,Rect2(Vector2.ZERO,area.size))
    var caption:=sequence_caption(expected_token,step,count,controller.host.preferences.values.language=="en")
    if event_id=="solmere":
        var public_letter:Dictionary = controller.journey.event("solmere").steps[0]
        var leaves:Array = public_letter.letter_pages_en if controller.host.preferences.values.language=="en" else public_letter.letter_pages
        # The closing and signature identify the same public letter on the unfolded sheet.
        var paragraphs:PackedStringArray = str(leaves.back()).split("\n\n",false)
        hand.public_signoff = "\n\n".join(paragraphs.slice(maxi(0,paragraphs.size()-2)))
    if event_id=="returned_mayor":
        var reply_id:String=controller.journey.state.flags.get("mayor_reply","")
        for option:Dictionary in controller.journey.event(event_id).steps[2].options:
            if option.id==reply_id:hand.public_signoff=_localized(option,"label")
    if event_id in ["portfolio", "dog_gift"]:
        hand.packed_contents = _packed_carton
    hand.configure(event_id,count,caption,_tr,sound,outbox_item if outgoing else "")
    if event_id=="returned_mayor" and count==0 and not answer.has("actions"):
        _write_reply(hand)
    if event_id=="cover_letter" and count==0:
        var read_draft:=UI.paper_action(area,_tr("读定稿","Read final draft"),Rect2(78,362,288,46),_toggle_cover)
        read_draft.name="ReviewCoverLetter"
    if last_letter:
        var draft: Dictionary = controller.journey.state.events.somewhere.choices.get("0",{})
        if count < 3:
            var proof:=preload("res://scripts/campaign/letter_proof.gd").new()
            proof.name="OwnLetterProof"
            UI.place(proof,area,Rect2(Vector2.ZERO,area.size))
            proof.configure(self,hand,draft,count)
            notice.position.y=622
        elif count == 3 or count == total:
            var form: Dictionary = controller.journey.event("somewhere").steps[0]
            var i: int = form.recipients.find(str(draft.get("recipient","")))
            if i >= 0:
                if count == total:
                    _caption(hand.moving_art,_recipient_label(form,i),Rect2(56,108,200,32),18,Color("583b28"),true)
                else:
                    var ink := _caption(hand,_recipient_label(form,i),Rect2(hand.to_piece.position+Vector2(81,108),Vector2(200,32)),18,Color("583b28"),true)
                    ink.name="AddressInInk"
                    ink.visible_ratio=0
                    hand.writing_contact=ink
    hand.handled.connect(func():
        if count == total:
            if outgoing:answer.dispatched=true
            _submit()
            if not locked:
                if outgoing:answer.erase("dispatched")
                _build()
            return
        var updated := actions.duplicate()
        updated.append(step.actions[count])
        answer.actions = updated
        if hand.pin_paper.has_area():answer["pin_ratio"]=hand.pin_ratio
        if updated.size() == total and not last_letter and outbox_item.is_empty():
            _submit()
            if locked:return
            if hand.pin_paper.has_area():answer.erase("pin_ratio")
            answer.actions = actions
        elif not _persist():
            answer.actions = actions
        _build())
    if count > 0: hand.from_piece.grab_focus()

func revise_letter(hand:LetterHandling)->void:
    if locked or hand.committing or hand.tracking or controller.host.modal!=self:return
    if not controller.journey.revise_unsealed_letter():
        notice.text=controller.localized_error(controller.journey.last_error)
        notice.add_theme_color_override("font_color",Color("843f39"))
        notice.show()
        return
    locked=true
    sound.play("letter_return")
    controller._show_next_step(controller.journey.current_step())

func _reconciliation() -> void:
    var job: String = step.desk_work
    var board := Reconciliation.new()
    board.name = "Reconciliation"
    UI.place(board,area,Rect2(Vector2.ZERO,area.size))
    board.configure(job,answer,controller.host.preferences.values.language=="en")
    if job=="forward":
        title_label.hide()
        board.forwarding_docket(_localized(step,"title"))
        board.forwarding_label_applied.connect(_submit)
        notice.position = area.position + Vector2(45,440)*area.scale
        notice.size = Vector2(550,33)
        notice.add_theme_font_size_override("font_size",19)
        notice.add_theme_color_override("font_color",Reconciliation.PENCIL)
    board.revised.connect(func(changes: Dictionary, cue: String, focus_name: String):
        if locked:return
        # A lift alone is transient. Keep both hit regions alive for the next
        # tap. Exchanges and changed reports still use the saved draft below.
        if job=="inventory" and changes.size()==1 and changes.has("held") and int(answer.get("gap",-1))<0:
            var old_slot:=int(answer.get("held",-1))
            answer.held=changes.held
            board.show_selection(old_slot)
            sound.play(cue)
            return
        var previous := answer.duplicate(true)
        var had_focus := get_viewport().gui_get_focus_owner() != null
        answer.merge(changes,true)
        var confirmed:bool=(await _persist_table()) if job=="inventory" else _persist()
        if not is_inside_tree():return
        if confirmed:
            sound.play(cue)
            notice.text = ""
        else:answer = previous
        _build()
        var target := area.find_child(focus_name,true,false) as Control
        if had_focus and target:target.grab_focus())
    if job=="forward":
        finish_button.text = _tr("贴上转寄签","Stick on label")
        finish_button.disabled = not answer.get("stub_seen",false) or int(answer.get("entry",-1))<0 or int(answer.get("boundary",-1))<0 or int(answer.get("door",-1))<0
    else:
        title_label.hide()
        finish_button.disabled = int(answer.get("gap",-1))<0 or int(answer.get("held",-1))>=0
        finish_button.text=_tr("登记","Record")
        finish_button.accessibility_name=_tr("记下缺的牌","Note missing card")
        board.place_docket_controls(area,notice,finish_button)

func _check_work() -> bool:
    var job: String = step.desk_work
    var reason := Reconciliation.Rules.discrepancy(job,answer)
    match reason:
        "unread_stub":notice.text=_tr("退件签背面还没看。","Turn the return label over.")
        "parcel":notice.text=_tr("这条只转包裹。","That order is for parcels only.")
        "void":notice.text=_tr("这次申请已撤销。","That request was cancelled.")
        "other_route":notice.text=_tr("这两行的凭号不一样。","Those two reference numbers differ.")
        "date_pair":notice.text=_tr("再找找这个凭号下一次变更的日子。","Find the very next change for this number.")
        "stub":notice.text=_tr("凭号对不上，再看看退件签。","Check the number on the return label.")
        "early":notice.text=_tr("重投当天，这条还没生效。","They hadn’t moved here on the redelivery date.")
        "expired":notice.text=_tr("重投前，又改过一次地址。","They’d already moved by the redelivery date.")
        "door":notice.text=_tr("这扇门和登记簿上写的对不上。","That door doesn’t match the register.")
        "sort":
            notice.text=_tr("对照上方的点数。","Check the numbers above.")
            for index in answer.cards.size():
                var card:=str(answer.cards[index])
                if not card.is_empty() and card.begins_with("c") != (index<4):
                    notice.text=_tr("同一排里混了两种花色。","Two suits in one row.")
                    break
        "gap":notice.text=_tr("哪一格空着？再数一遍。","Count again. Which space is empty?")
    if not reason.is_empty():return false
    if job=="forward":answer.actions=step.actions.duplicate()
    else:answer.choice="box"
    return true

func _packed_carton(parent: Control) -> void:
    var index := 1 if event_id == "portfolio" else 2
    var layout: Dictionary = controller.journey.event(event_id).steps[index].duplicate()
    var saved: Dictionary = controller.journey.state.events[event_id].choices.get(str(index), {})
    var positions: Dictionary = saved.get("positions", {})
    # A posted three-piece gift is a historical snapshot. Keep its original
    # spacers and positions, without adding new objects to a sealed carton.
    if event_id=="dog_gift" and positions.has("frame") and not positions.has("knot") and not positions.has("treat"):
        layout.items=layout.items.filter(func(item):return item.id not in ["knot","treat"])
        layout.packing_inserts=[[0,0,4,1],[0,1,1,2],[4,3,2,1]]
    # Older completed cartons may have been packed before the inserts.
    if not controller.journey.validate(layout, saved).is_empty() and not positions.is_empty():
        layout.erase("packing_inserts")
        layout.columns = int(saved.get("packing_columns", layout.columns))
    var units := minf(parent.size.x / float(layout.columns), parent.size.y / float(layout.rows))
    var bounds := Vector2(layout.columns, layout.rows) * units
    var tray := Control.new()
    tray.name = "SealingCartonContents"
    tray.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(tray, parent, Rect2((parent.size - bounds) * .5, bounds))
    _draw_packing_box(tray, layout, units, false)
    for item: Dictionary in layout.items:
        var saved_position: Array = positions.get(item.id, [])
        if saved_position.size() != 3 or int(saved_position[0]) < 0:
            continue
        var cell := State.packing_rect(item, saved_position)
        var footprint := Vector2(cell.size) * cell_size - Vector2.ONE * 6.0
        var piece := Control.new()
        piece.name = "Packed_" + str(item.id)
        piece.mouse_filter = MOUSE_FILTER_IGNORE
        piece.z_index = 2
        UI.place(piece, tray, Rect2(Vector2(cell.position) * units, footprint))
        piece.scale = Vector2.ONE * units / cell_size
        _packing_piece_art(piece, item, footprint, bool(saved_position[2]))

func _draw_packing_box(tray: Control, layout: Dictionary, units: float, open_lid: bool) -> void:
    var art := preload("res://scripts/campaign/gift_parcel.gd")
    art.packing_tray(tray, open_lid)
    var lined:bool=event_id=="dog_gift" and layout.items.size()==5
    if lined:art.gift_lining(tray)
    for insert: Rect2i in State.packing_inserts(layout):
        var bounds:=Rect2(Vector2(insert.position) * units, Vector2(insert.size) * units)
        if lined:art.gift_spacer(tray,bounds)
        else:art.packing_insert(tray,bounds)
    art.packing_front(tray)

func _packing_piece_art(piece: Control, item: Dictionary, footprint: Vector2, rotated: bool) -> void:
    if event_id == "portfolio":
        _application_document(piece, item, footprint, rotated)
    else:
        var leaf := _packing_piece_leaf(piece, footprint, rotated)
        _piece_art(leaf, item.id, leaf.size)

func _packing_note() -> void:
    # The notice and the opening hint share one pale paper strip.
    notice.add_theme_color_override("font_color",Color("554132") if last_save_notice.is_empty() else Color("843f39"))
    notice.visible = not notice.text.is_empty()
    var hint := area.get_node_or_null("PackingHint") as Label
    if hint:hint.visible = not notice.visible

func _remember_packing(previous: Dictionary) -> void:
    packing_history.append(previous)
    if packing_history.size() > 24:packing_history.pop_front()

func _change_packing(undo: bool) -> void:
    if locked or not drag_item.is_empty():return
    if undo and packing_history.is_empty():return
    var previous: Dictionary = answer.positions
    answer.positions = packing_history.back().duplicate(true) if undo else {}
    notice.text = ""
    if not _persist():
        answer.positions = previous
        return
    if undo:packing_history.pop_back()
    else:_remember_packing(previous)
    selected_item = ""
    keyboard_packing = false
    pointer_placement = false
    _sync_packing()

func _packing()->void:
    pieces.clear()
    if event_id=="dog_gift":
        # The five loose silhouettes fit both orientations with equal scale
        # on the wood and in the box. Keep the first day's desk unchanged.
        cell_size=63.0
        grid_origin=Vector2(398,108)
    answer.positions = State.recover_packing(step, answer.get("positions", {}))
    var pack_hint:=UI.paper_heading(area,"",Rect2(0,-30,800,64),23)
    pack_hint.name="PackingHint"
    pack_hint.add_theme_stylebox_override("normal",UI.Fittings.stock("paper",Color("fff1d7"),Vector2(18,4)))
    pack_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

    var grid:=UI.panel(area,Rect2(grid_origin,Vector2(step.columns,step.rows)*cell_size),Color("d1b58a"));grid.name="PackingBox"
    grid.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
    _draw_packing_box(grid, step, cell_size, true)
    grid.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    grid.focus_mode=FOCUS_ALL
    grid.accessibility_name=_tr("盒底，用方向键移动，回车放下","Box floor. Use the arrows to move and Enter to place.")
    packing_guide = PackingGuide.new()
    packing_guide.name = "PackingFootprint"
    packing_guide.mouse_filter = MOUSE_FILTER_IGNORE
    packing_guide.z_index = 5
    grid.add_child(packing_guide)
    packing_guide.hide()
    grid.focus_entered.connect(func():
        if keyboard_packing:_preview_placement(keyboard_cell))
    grid.focus_exited.connect(packing_guide.hide)
    grid.mouse_exited.connect(func():
        if not keyboard_packing and not moving_piece:packing_guide.hide())
    if keyboard_packing:grid.grab_focus()
    grid.gui_input.connect(func(event: InputEvent):
        if event is InputEventKey and event.pressed and not selected_item.is_empty():
            var deltas := {KEY_LEFT:Vector2i.LEFT, KEY_RIGHT:Vector2i.RIGHT, KEY_UP:Vector2i.UP, KEY_DOWN:Vector2i.DOWN}
            if deltas.has(event.keycode):
                keyboard_cell=(keyboard_cell+Vector2i(deltas[event.keycode])).clamp(Vector2i.ZERO,Vector2i(step.columns-1,step.rows-1))
                keyboard_packing=true
                _preview_placement(keyboard_cell)
                grid.accept_event()
            elif event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
                grid.accept_event()
                keyboard_packing=true
                _place_piece(keyboard_cell)
        elif event is InputEventMouseMotion and not selected_item.is_empty():
            keyboard_packing=false
            if pointer_placement:_preview_placement(Vector2i((event.position/cell_size).floor()))
            else:packing_guide.hide()
        elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and pointer_placement and not selected_item.is_empty():
            keyboard_packing=false
            grid.accept_event()
            _place_piece(Vector2i((event.position / cell_size).floor()))
    )

    # Small notches in the lip reveal the packing pitch without ruling the box floor.
    for axis: int in 2:
        var limit: int = step.columns if axis == 0 else step.rows
        for slot: int in range(1,limit):
            var tick := Line2D.new()
            tick.width = 1.5
            tick.default_color = Color("796048", .62)
            var offset := slot * cell_size
            tick.points = PackedVector2Array([Vector2(offset,grid.size.y-7),Vector2(offset,grid.size.y-2)]) if axis==0 else PackedVector2Array([Vector2(2,offset),Vector2(7,offset)])
            grid.add_child(tick)
    for item:Dictionary in step.items:
        var dimensions:=Vector2(item.w,item.h)
        var footprint := dimensions * cell_size - Vector2.ONE * 6
        var piece:=_action(area,"",Rect2(Vector2.ZERO,footprint),func():
            _select_piece(item.id)
            if keyboard_packing:grid.grab_focus())
        piece.accessibility_name = _localized(item,"label")
        for state:String in ["normal","hover","pressed","hover_pressed","disabled"]:
            piece.add_theme_stylebox_override(state,StyleBoxEmpty.new())
        _packing_piece_art(piece, item, footprint, false)
        piece.name="Pack_"+str(item.id);piece.z_index=2
        piece.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
        piece.add_theme_font_size_override("font_size", 18 if dimensions.x < 2 else 21)
        pieces[item.id]=piece
        piece.gui_input.connect(func(input:InputEvent):_piece_input(input,item.id))
    var undo:=UI.button(area,_tr("撤回一步","Undo"),Rect2(73,439,146,54),_change_packing.bind(true))
    undo.name="PackUndo"
    var rotate:=UI.button(area,_tr("旋转 ↻","Rotate ↻"),Rect2(237,439,152,54),_rotate)
    rotate.name="PackRotate"
    var reset:=UI.button(area,_tr("全部取出","Unpack"),Rect2(409,439,170,54),_change_packing.bind(false))
    reset.name="PackReset"
    finish_button.text=_tr("装好了","Done packing")
    UI.Fittings.packing_strip(area,[undo,rotate,reset])
    _sync_packing()

# Keep the same paper, photo and controls under the pointer across placements.
# Only the pose changes. The contents are already drawn at their natural size.
func _sync_packing() -> void:
    # Each centre has room for both orientations. A gift has the same scale
    # on the counter, under the pointer and against the carton walls.
    const CENTRES := {
        "cv":Vector2(45,163), "portfolio":Vector2(263,163), "attachments":Vector2(24,350),
        "process_template":Vector2(179,350), "contact_slip":Vector2(309,350),
        "bone":Vector2(37,145), "toy":Vector2(207,345), "frame":Vector2(258,145),
        "knot":Vector2(35,338), "treat":Vector2(324,345)
    }
    var pack_hint:=area.get_node("PackingHint") as Label
    pack_hint.set_meta("rejected_piece","")
    pack_hint.set_meta("packed",false)
    pack_hint.text=_application_hint()
    packing_guide.hide()
    for item:Dictionary in step.items:
        var pos:Array=answer.positions.get(item.id,[-1,-1,false])
        var dimensions:=Vector2(item.h,item.w) if bool(pos[2]) else Vector2(item.w,item.h)
        var footprint := dimensions * cell_size - Vector2.ONE * 6
        var at:Vector2=grid_origin+Vector2(pos[0],pos[1])*cell_size if int(pos[0])>=0 else CENTRES[item.id]-footprint*.5
        var piece:Button=pieces[item.id]
        var leaf:Control=piece.get_meta("packing_leaf")
        if piece.has_meta("packing_motion"):
            var motion:Tween=piece.get_meta("packing_motion")
            if motion and motion.is_running():motion.kill()
            piece.remove_meta("packing_motion")
        piece.rotation=0.0
        piece.position=at
        piece.size=footprint
        piece.pivot_offset=footprint*.5
        leaf.position=Vector2(footprint.x,0) if bool(pos[2]) else Vector2.ZERO
        leaf.rotation=PI*.5 if bool(pos[2]) else 0.0
        piece.modulate = Color("ffe5b6") if selected_item==item.id else Color.WHITE
        piece.set_meta("resting_position",at)
        piece.set_meta("footprint", footprint)
        piece.set_meta("feedback_light",Rect2(footprint*.08,footprint*.84))
    area.get_node("PackUndo").visible=not packing_history.is_empty()
    area.get_node("PackRotate").visible=not selected_item.is_empty()
    var reset:=area.get_node("PackReset") as Button
    if keyboard_packing and not selected_item.is_empty():
        packing_guide.get_parent().grab_focus()
        _preview_placement(keyboard_cell)
    var packed:=0
    for item:Dictionary in step.items:
        if int(answer.positions.get(item.id,[-1])[0])>=0:packed+=1
    reset.visible=packed>0
    finish_button.disabled=packed<step.items.size()
    finish_button.visible=not finish_button.disabled
    _packing_note()
    if expected_token=="dog_gift:2":
        var frame_in:=int(answer.positions.get("frame",[-1])[0])>=0
        finish_button.visible=frame_in
        finish_button.disabled=not frame_in
        finish_button.text=_tr("试晃一下","Test the packing")
        pack_hint.text=_tr("装好礼物，别让相框磕着。","Pack the gifts. Keep the glass safe.")
        if frame_in:
            pack_hint.text=_tr("相框稳了吗？","Is the frame secure?") if packed==step.items.size() else _tr("先晃晃看，哪里没垫稳？","Give it a shake. What’s loose?")
        pack_hint.add_theme_font_size_override("font_size",20 if controller.host.preferences.values.language=="en" else 23)
    elif not finish_button.disabled:_packed_mark(pack_hint)
    if finish_button.visible:UI.fit_action(finish_button,23)

func _application_hint()->String:
    if not selected_item.is_empty():
        if keyboard_packing:return _tr("方向键移动，回车放下。","Move with the arrow keys. Press Enter to place.")
        if pointer_placement:return _tr("点盒内空位放下。放不下可以旋转。","Click an empty spot in the box. Rotate to fit.")
    return _tr("选一份材料，再点盒内空位。","Pick a document, then click an empty spot in the box.")

func _packed_mark(pack_hint:Label)->void:
    pack_hint.set_meta("packed",true)
    pack_hint.text=_tr("装箱完成","Packed")
    if pack_hint.has_meta("has_tick"):return
    pack_hint.set_meta("has_tick",true)
    # Keep the tick on this slip. The signed delivery is a later event.
    pack_hint.draw.connect(func():
        if not pack_hint.get_meta("packed",false):return
        var font:=pack_hint.get_theme_font("font")
        var width:=font.get_string_size(pack_hint.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pack_hint.get_theme_font_size("font_size")).x
        var at:=Vector2((pack_hint.size.x+width)*.5+14,pack_hint.size.y*.5)
        pack_hint.draw_polyline(PackedVector2Array([at,at+Vector2(6,6),at+Vector2(18,-8)]),Color("386955"),3.5,true))

# Only move the loose piece, up to the first wall, lining or adjacent gift.
# Work from resting positions so a quick second shake never drifts.
func _gift_travel(id:String) -> Vector2:
    var piece:Control=pieces[id]
    var box:=Rect2(grid_origin,Vector2(step.columns,step.rows)*cell_size)
    var rest:=Rect2(piece.get_meta("resting_position"),piece.size)
    var free:=Vector2.ZERO
    var stops:Array[Rect2]=[]
    for insert:Rect2i in State.packing_inserts(step):
        stops.append(Rect2(grid_origin+Vector2(insert.position)*cell_size,Vector2(insert.size)*cell_size))
    for other:String in pieces:
        if other==id or int(answer.positions.get(other,[-1])[0])<0:continue
        stops.append(Rect2(pieces[other].get_meta("resting_position"),pieces[other].size))
    for direction:Vector2 in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
        for travel in range(24,0,-2):
            if travel<=free.length():break
            var candidate:=Rect2(rest.position+direction*travel,rest.size)
            if box.encloses(candidate) and not stops.any(func(r:Rect2):return r.intersects(candidate)):
                free=direction*travel
                break
    return free

func _shake_gift_box() -> bool:
    if not drag_item.is_empty():return false
    var issue := State.gift_support(step,answer.positions)
    if issue.is_empty():
        if State.gift_test(step,answer.positions).is_empty():return true
        notice.text=_tr("相框稳了。把剩下的也装上吧。","Frame’s snug. Pack the rest.")
        _packing_note()
        sound.play("snap",-5.0)
        return false
    gift_trials[issue]=gift_trials.get(issue,0)+1
    match issue:
        "scrape":
            notice.text=_tr("骨头碰到玻璃了。","The bone touches the glass.")
        "slide":
            notice.text=_tr("相框在滑。","The frame slides.") if gift_trials[issue]==1 else _tr("相框在滑，用球抵住。","The frame slides. Brace it with the ball.")
        "roll":
            notice.text=_tr("球会滚。","The ball rolls.") if gift_trials[issue]==1 else _tr("球会滚，用绳结挡住。","The ball rolls. Wedge it with the rope.")
        "pivot":
            notice.text=_tr("相框还在转，贴紧箱壁。","The frame turns. Rest it against the box.")
        _:
            return false
    _packing_note()
    var piece:Button=pieces["toy" if issue=="roll" else "frame"]
    if piece.has_meta("packing_motion"):
        var previous:Tween = piece.get_meta("packing_motion")
        if previous.is_running():previous.kill()
    var home:Vector2=piece.get_meta("resting_position")
    var motion := piece.create_tween().set_trans(Tween.TRANS_SINE)
    piece.set_meta("packing_motion",motion)
    piece.position = home
    piece.rotation = 0.0
    piece.pivot_offset = piece.size * .5
    if issue=="pivot":
        motion.tween_property(piece, "rotation", .027, .10)
        motion.tween_property(piece, "rotation", -.013, .10)
        motion.tween_property(piece, "rotation", 0.0, .14)
    else:
        var drift:=_gift_travel("toy" if issue=="roll" else "frame")
        if issue=="scrape":
            var bone:=Rect2(pieces.bone.get_meta("resting_position"),pieces.bone.size)
            var frame:=Rect2(home,piece.size)
            # Close the actual six-pixel gap on the shared edge only.
            if frame.end.x<=bone.position.x:drift=Vector2.RIGHT*6
            elif bone.end.x<=frame.position.x:drift=Vector2.LEFT*6
            elif frame.end.y<=bone.position.y:drift=Vector2.DOWN*6
            else:drift=Vector2.UP*6
        motion.tween_property(piece,"position",home+drift,.14)
        var angle:=drift.length()/(piece.size.x*.5)*signf(drift.x+drift.y)
        if issue=="roll":motion.parallel().tween_property(piece,"rotation",angle,.14)
        motion.tween_property(piece,"position",home,.21)
        if issue=="roll":motion.parallel().tween_property(piece,"rotation",0.0,.21)
    sound.play("letter_wood" if issue == "scrape" else "paper")
    return false

func _steady_gift_box() -> void:
    notice.text=""
    _packing_note()
    _packed_mark(area.get_node("PackingHint") as Label)
    var box := area.get_node("PackingBox") as Control
    var objects: Array[Control] = [box]
    for piece: Control in pieces.values():
        var movement:Tween=piece.get_meta("packing_motion") if piece.has_meta("packing_motion") else null
        if movement and movement.is_running():movement.kill()
        piece.position=piece.get_meta("resting_position")
        piece.rotation=0.0
        objects.append(piece)
    var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
    for object: Control in objects:
        var home := object.position
        tween.tween_property(object, "position", home + Vector2(5.0, -1.0), .075)
    tween.chain()
    for object: Control in objects:
        var home := object.position
        tween.tween_property(object, "position", home + Vector2(-3.0, 1.0), .08)
    tween.chain()
    for object: Control in objects:
        tween.tween_property(object, "position", object.position, .095)
    sound.play("letter_wood", -2.0)
    await tween.finished

# A bone and a rope can trade places in a full carton. Only exchange
# equal footprints already in the box, never a partial overlap or a turn.
func _swap_partner(item:Dictionary,pos:Array) -> String:
    if event_id!="dog_gift" or not (moving_piece or keyboard_packing):return ""
    var old:Array=answer.positions.get(item.id,[-1,-1,false])
    if int(old[0])<0 or old[2]!=pos[2]:return ""
    var destination:=State.packing_rect(item,pos)
    for other:Dictionary in step.items:
        if other.id==item.id:continue
        var placed:Array=answer.positions.get(other.id,[-1,-1,false])
        if int(placed[0])>=0 and destination==State.packing_rect(other,placed):return other.id
    return ""

func _preview_placement(cell: Vector2i) -> void:
    if selected_item.is_empty():return
    var board := Rect2i(0,0,step.columns,step.rows)
    var selected:Dictionary = {}
    var occupied := State.packing_inserts(step)
    for item:Dictionary in step.items:
        if item.id == selected_item:
            selected = item
        else:
            var placed:Array = answer.positions.get(item.id,[])
            if placed.size()==3 and int(placed[0])>=0:
                occupied.append(State.packing_rect(item,placed))
    if selected.is_empty():return
    var previous:Array = answer.positions.get(selected_item,[-1,-1,false])
    var attempt := [cell.x,cell.y,previous[2]]
    var footprint := State.packing_rect(selected,attempt)
    var partner:=_swap_partner(selected,attempt)
    if not partner.is_empty():occupied.erase(footprint)
    # Mark the lip that catches the piece. The guide stays inside the box,
    # even when most of the piece is outside it over the tools or buttons.
    var inside := board.intersection(footprint)
    packing_guide.visible = inside.has_area()
    packing_guide.position = Vector2(inside.position)*cell_size
    packing_guide.size = Vector2(inside.size)*cell_size
    packing_guide.blocked.clear()
    for y in inside.size.y:
        for x in inside.size.x:
            var tile := inside.position + Vector2i(x,y)
            var over_x := (x==0 and cell.x<0) or (x==inside.size.x-1 and footprint.end.x>board.end.x)
            var over_y := (y==0 and cell.y<0) or (y==inside.size.y-1 and footprint.end.y>board.end.y)
            if over_x or over_y or occupied.any(func(rect:Rect2i):return rect.has_point(tile)):
                packing_guide.blocked.append(Rect2(Vector2(x,y)*cell_size,Vector2.ONE*cell_size))
    var error := State.packing_error(step,selected,attempt,answer.positions)
    var result:String=_tr("放得下","Fits here") if error.is_empty() else controller.localized_error(error)
    if not partner.is_empty():result=_tr("交换位置","Swap places")
    packing_guide.get_parent().accessibility_description = _localized(selected,"label") + " · " + result
    packing_guide.queue_redraw()

func _piece_art(piece: Control, id: String, dimensions: Vector2) -> void:
    var art: Control
    var box := Rect2(Vector2.ZERO,dimensions)
    if id=="bone":
        art = BoneArt._bone(piece,box)
    elif id=="toy":
        var ball:=UI.texture(piece,"",box.grow(-3))
        ball.texture=preload("res://modules/restaurant/assets/truck_art.gd").texture("tennis_ball")
        art=ball
    elif id=="knot":
        var knot:=UI.texture(piece,"",box.grow(-2))
        knot.name="KnottedRope"
        knot.texture=preload("res://scripts/campaign/desk_props.gd").knot()
        knot.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        art=knot
    elif id=="treat":
        art=preload("res://scripts/campaign/gift_parcel.gd").dog_treat(piece,box,controller.host.preferences.values.language=="en")
    elif id=="frame":
        art=Control.new()
        art.name="GlazedPhotograph"
        UI.place(art,piece,box)
        var garden:bool=controller.journey.state.flags.get("dog_photo","garden")=="garden"
        art.draw.connect(_draw_gift_print.bind(art,garden))
    art.mouse_filter=MOUSE_FILTER_IGNORE

func _draw_gift_print(frame:Control,garden:bool,loose:=false,empty:=false)->void:
    var box:=Rect2(Vector2.ZERO,frame.size)
    var w:=box.size.y*.073
    if not loose:
        frame.draw_rect(box,Color("77513b"))
        frame.draw_rect(box.grow(-1.7),Color("b77846"))
        frame.draw_rect(box.grow(-3.0),Color("d49861"),false,2.3)
        box=box.grow(-w)
    frame.draw_rect(box,Color("ffefce"))
    var inner:=box.grow(-.52*w)
    if empty:
        frame.draw_rect(inner,Color("d6b288"))
        frame.draw_rect(inner,Color("765539"),false,1.8)
        return
    preload("res://scripts/campaign/gift_photo.gd").draw_pair(frame,inner,garden)
    frame.draw_rect(inner,Color("63462c88"),false,1.4)
    if loose:return
    var h:=inner.size.y
    # Two faint window reflections on the glass, inside the wooden rebate.
    for portion in [.76,.83]:
        var from:=inner.position+Vector2(inner.size.x*portion,1)
        var to:=from+Vector2(-h*.59,h-2)
        frame.draw_line(from,to,Color("fefff931"),h*(.07 if portion<.8 else .022),true)
    frame.draw_line(inner.position,inner.position+Vector2(inner.size.x,0),Color("ffffffbb"),1.5)

func _packing_piece_leaf(piece: Control, footprint: Vector2, rotated: bool) -> Control:
    var extent := Vector2(footprint.y, footprint.x) if rotated else footprint
    var leaf := Control.new()
    leaf.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(leaf, piece, Rect2(Vector2(footprint.x, 0) if rotated else Vector2.ZERO, extent))
    if piece is Button:piece.set_meta("packing_leaf",leaf)
    leaf.rotation = PI * .5 if rotated else 0.0
    return leaf

func _packing_ink(parent: Control, text: String, rect: Rect2, max_size: int, ink := Color("574432")) -> Label:
    var label := UI.label(parent, "", rect, max_size, ink)
    var font := label.get_theme_font("font")
    var lines := text.split("\n")
    var font_size := max_size
    while font_size > 1:
        var line_width := 0.0
        for line: String in lines:
            line_width = maxf(line_width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
        if line_width <= rect.size.x - 2.0 and font.get_height(font_size) * lines.size() <= rect.size.y - 2.0:
            break
        font_size -= 1
    label.autowrap_mode = TextServer.AUTOWRAP_OFF
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.clip_text = true
    label.clip_contents = true
    label.add_theme_constant_override("line_spacing", 0)
    label.add_theme_font_size_override("font_size", font_size)
    label.text = text
    label.size = rect.size
    return label

func _application_document(piece:Control,item:Dictionary,footprint:Vector2,rotated:bool) -> void:
    var leaf := _packing_piece_leaf(piece, footprint, rotated)
    leaf.name = "ApplicationDocument"
    var extent := leaf.size
    match str(item.id):
        "cv":
            UI.paper_leaf(leaf,Rect2(2,3,extent.x-2,extent.y-3),Color("d2b897"))
            UI.paper_leaf(leaf,Rect2(Vector2.ZERO,extent-Vector2(2,3)),Color("f5ebd9"))
            _packing_ink(leaf, _tr("周晓六","Saturday"), Rect2(9, 57, extent.x - 18, 38), 22, Color("624c37"))
            for row in 5:
                var rule:=ColorRect.new()
                rule.color=Color("ad9473")
                rule.mouse_filter=MOUSE_FILTER_IGNORE
                UI.place(rule,leaf,Rect2(18,102+row*11.0,(extent.x-42)*(1.0-row*.11),1.5))
        "portfolio":
            UI.paper_leaf(leaf,Rect2(Vector2(0,9),extent-Vector2(0,9)),Color("d4aa73"))
            UI.paper_leaf(leaf,Rect2(12,0,extent.x*.39,24),Color("d4aa73"))
            # Morisot, Hanging the Laundry out to Dry (NGA 1985.64.28).
            # The print and its mat rotate with the folder, including under the lid.
            var mat:=Rect2(23,56,158,131)
            UI.paper_leaf(leaf,Rect2(mat.position+Vector2(-3,4),mat.size),Color("b98b60"))
            UI.paper_leaf(leaf,mat,Color("fbefd9"))
            var sample:=UI.texture(leaf,"res://assets/authoring/portfolio/morisot_1875.jpg",mat.grow(-7))
            sample.name="PortfolioPrint"
            sample.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
        "attachments":
            UI.paper_leaf(leaf,Rect2(Vector2(4,5),extent-Vector2(4,5)),Color("d4c9b7"))
            UI.paper_leaf(leaf,Rect2(Vector2.ZERO,extent-Vector2(5,7)),Color("f4eddb"))
        "process_template":
            var art:=Control.new()
            art.mouse_filter=MOUSE_FILTER_IGNORE
            UI.place(art,leaf,Rect2(Vector2.ZERO,extent))
            var carton:=preload("res://scripts/campaign/gift_parcel.gd")
            var w:=extent.x
            var h:=extent.y
            var outline:=PackedVector2Array([Vector2(4,h*.32),Vector2(w*.27,h*.32),Vector2(w*.27,5),Vector2(w*.70,5),Vector2(w*.70,h*.24),Vector2(w-5,h*.24),Vector2(w-5,h*.78),Vector2(w*.66,h*.78),Vector2(w*.66,h-4),Vector2(w*.23,h-4),Vector2(w*.23,h*.77),Vector2(4,h*.77)])
            var texture_points:=PackedVector2Array()
            for point:Vector2 in outline:
                var top:Vector2=carton.TOP[0].lerp(carton.TOP[1],point.x/w)
                var bottom:Vector2=carton.TOP[3].lerp(carton.TOP[2],point.x/w)
                texture_points.append(top.lerp(bottom,point.y/h))
            carton.painted_face(art,outline,texture_points)
            for x:float in [.27,.68]:
                var fold_line:=Line2D.new()
                fold_line.points=PackedVector2Array([Vector2(w*x,h*.31),Vector2(w*x,h*.79)])
                fold_line.width=1.0
                fold_line.default_color=Color("8f6e49")
                art.add_child(fold_line)
            _packing_ink(leaf, _tr("纸样", "Paper\npattern"), Rect2(w * .28, 8, w * .39, h - 16), 20)
            return
        "contact_slip":
            UI.paper_leaf(leaf,Rect2(4,3,extent.x-8,extent.y-7),Color("e4cfa9"))
            _packing_ink(leaf, _tr("联系卡", "Contact"), Rect2(6, 8, extent.x - 12, 24), 19)
            _packing_ink(leaf, _tr("晓六", "Saturday"), Rect2(6, 31, extent.x - 12, 24), 19, Color("624c37"))
            return
    var slim := str(item.id) == "attachments"
    var ink_bounds := Rect2((extent.x - 30) * .5, extent.y - 9, extent.y - 18, 30) if slim else Rect2(12, 18, extent.x - 24, 36)
    var heading := _packing_ink(leaf, _localized(item, "label"), ink_bounds, 22 if slim else 23)
    if slim:
        heading.rotation = -PI * .5

func _select_piece(id: String) -> void:
    if locked or not drag_item.is_empty():return
    selected_item = id
    pointer_placement = not keyboard_packing
    if event_id=="portfolio" and finish_button.disabled:
        var hint:=area.get_node_or_null("PackingHint") as Label
        # Catching the same sheet on the rebound must not erase why it bounced.
        if hint and hint.get_meta("rejected_piece","")!=id:
            hint.set_meta("rejected_piece","")
            hint.text=_application_hint()
    var rotate:=area.get_node_or_null("PackRotate") as Button
    if rotate:rotate.show()
    for key: String in pieces:
        pieces[key].modulate=Color("ffe5b6") if key==id else Color.WHITE

func _piece_input(input: InputEvent, id: String) -> void:
    if locked:return
    if input is InputEventKey and input.pressed and input.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
        keyboard_packing = true
        var slot:Array=answer.positions.get(id,[-1,-1,false])
        keyboard_cell=Vector2i(slot[0],slot[1]) if int(slot[0])>=0 else Vector2i.ZERO
    if input is InputEventMouseButton and input.button_index == MOUSE_BUTTON_LEFT and input.pressed:
        keyboard_packing = false
        _select_piece(id)
        drag_item = id
        drag_origin = input.position
        var held: Control = pieces[id]
        packing_drag_start = held.get_global_transform_with_canvas() * input.position
        # A quick re-grab must win over the last settling or test shake.
        var motion: Tween = held.get_meta("packing_motion") if held.has_meta("packing_motion") else null
        if motion and motion.is_running():motion.kill()
        held.rotation = 0.0
        moving_piece = false
        pieces[id].z_index = 4
        packing_guide.hide()
        pieces[id].accept_event()

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        trial_transfer_start = Vector2.INF
        trial_transfer_pending = false
        _cancel_packing_drag()

func _cancel_packing_drag() -> void:
    if drag_item.is_empty():
        return
    var piece: Control = pieces.get(drag_item)
    drag_item = ""
    moving_piece = false
    pointer_placement = false
    if not is_instance_valid(piece):return
    piece.position = piece.get_meta("resting_position")
    piece.rotation = 0.0
    piece.z_index = 2
    packing_guide.hide()
    selected_item=""
    piece.modulate=Color.WHITE
    area.get_node("PackRotate").hide()
    var hint:=area.get_node("PackingHint") as Label
    if event_id=="portfolio" and finish_button.disabled and hint.get_meta("rejected_piece","")=="":
        hint.text=_application_hint()

func _input(input: InputEvent) -> void:
    if is_instance_valid(case_page):return
    if is_instance_valid(repair_dialogue):return
    if step.get("kind")=="cook":
        if input is InputEventMouse:trial_keys=false
        elif input is InputEventKey or input is InputEventJoypadButton:trial_keys=true
        _trial_transfer_release(input)
    # Enlarged facsimiles can scroll within a page. Only loose,
    # fully visible sheets use the wheel to turn the physical page.
    if is_instance_valid(reading_stack) and reading_stack.is_visible_in_tree():
        var step_dir:=UI.paper_step(input,reading_stack.leaves[reading_stack.current])
        if step_dir!=0:
            get_viewport().set_input_as_handled()
            for tool in area.get_children():
                if tool is Desk and tool.pointer_down:return
            reading_stack.turn(step_dir)
            return
    if turn_scan.is_valid():
        var turn := 0
        if input.is_action_pressed("ui_left"):
            turn = -1
        elif input.is_action_pressed("ui_right"):
            turn = 1
        elif input is InputEventKey and input.pressed and not input.echo:
            if input.keycode == KEY_PAGEUP:turn = -1
            elif input.keycode == KEY_PAGEDOWN:turn = 1
        if turn != 0:
            turn_scan.call(turn)
            get_viewport().set_input_as_handled()
            return
        # Page keys change sheets. Read within a long original without changing its page.
        if not original_scans.is_empty():
            if not scan_detail and input is InputEventMouseButton and input.pressed and input.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
                var active:=original_scans[facsimile_page]
                if active.get_global_rect().has_point(input.position) and not active.get_parent().lifted:
                    turn_scan.call(1 if input.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
                    get_viewport().set_input_as_handled()
                return
            if input is InputEventMouseButton and input.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
                return
            if input is InputEventKey and input.pressed and input.get_modifiers_mask()==0:
                var sheet:=original_scans[facsimile_page]
                match input.keycode:
                    KEY_UP:sheet.scroll_vertical-=48
                    KEY_DOWN:sheet.scroll_vertical+=48
                    KEY_HOME:sheet.scroll_vertical=0
                    KEY_END:sheet.scroll_vertical=roundi(sheet.get_v_scroll_bar().max_value)
                    _:return
                get_viewport().set_input_as_handled()
                return
    if is_instance_valid(reading_stack) and (input.is_action_pressed("ui_left") or input.is_action_pressed("ui_right")):
        reading_stack.turn(-1 if input.is_action_pressed("ui_left") else 1)
        get_viewport().set_input_as_handled()
        return
    if is_instance_valid(area) and area.has_node("EvidenceDesk") and area.has_node("PagePrevious") and area.has_node("PageNext"):
        var direction := 0
        var desk := area.get_node("EvidenceDesk") as Desk
        if input is InputEventMouseButton and input.pressed and Desk.OBJECT.has_point(desk.get_global_transform_with_canvas().affine_inverse()*input.position):
            if input.button_index==MOUSE_BUTTON_WHEEL_DOWN:direction=1
            elif input.button_index==MOUSE_BUTTON_WHEEL_UP:direction=-1
        elif input is InputEventKey and input.pressed and not input.echo:
            if input.keycode==KEY_PAGEDOWN:direction=1
            elif input.keycode==KEY_PAGEUP:direction=-1
        if direction != 0 and not desk.pointer_down:
            get_viewport().set_input_as_handled()
            var last_page := page
            var on_paper := desk.lens.visible
            var center:Vector2 = desk.lens.position + desk.lens.size*desk.Loupe.CENTER
            _page(direction)
            if on_paper and page != last_page:
                (area.get_node("EvidenceDesk") as Desk).rest_loupe(center)
            return
    if step.get("kind")=="pack" and not locked:
        var cancel_drag:bool=input.is_action_pressed("ui_cancel") or (input is InputEventMouseButton and input.pressed and input.button_index==MOUSE_BUTTON_RIGHT)
        if cancel_drag and not drag_item.is_empty():
            _cancel_packing_drag()
            get_viewport().set_input_as_handled()
            return
        if input is InputEventKey and input.pressed and not input.echo and drag_item.is_empty():
            if input.is_command_or_control_pressed() and input.keycode==KEY_Z:
                _change_packing(true)
                get_viewport().set_input_as_handled()
                return
    if drag_item.is_empty():return
    var piece: Control = pieces[drag_item]
    if input is InputEventMouseMotion:
        moving_piece = moving_piece or input.position.distance_to(packing_drag_start) > 5.0
        if moving_piece:
            piece.scale = Vector2.ONE
            piece.position = area.get_global_transform_with_canvas().affine_inverse() * input.position - drag_origin
            _preview_placement(Vector2i(((piece.position-grid_origin)/cell_size).round()))
        get_viewport().set_input_as_handled()
    elif input is InputEventMouseButton and input.button_index == MOUSE_BUTTON_LEFT and not input.pressed:
        if input.canceled:
            _cancel_packing_drag()
            get_viewport().set_input_as_handled()
            return
        drag_item = ""
        piece.z_index = 2
        if moving_piece or input.position.distance_to(packing_drag_start)>5.0:
            moving_piece=true
            var local: Vector2 = area.get_global_transform_with_canvas().affine_inverse() * input.position
            piece.position=local-drag_origin
            if Rect2(-68, 53, 438, 378).has_point(local):
                var previous: Array = answer.positions.get(selected_item, [-1, -1, false])
                _set_piece([-1, -1, previous[2]], true)
            else:
                _place_piece(Vector2i(((local - drag_origin - grid_origin) / cell_size).round()))
            get_viewport().set_input_as_handled()
        else:
            # Let the GUI release mouse capture after a click. Otherwise the
            # next hover is sent to the selected paper instead of the box.
            piece.position = piece.get_meta("resting_position")

func _place_piece(cell: Vector2i) -> void:
    var previous: Array = answer.positions.get(selected_item, [-1, -1, false])
    _set_piece([cell.x, cell.y, previous[2]])

func _set_piece(pos: Array, on_tray := false) -> void:
    if locked:return
    for item: Dictionary in step.items:
        if item.id != selected_item:continue
        var partner:="" if on_tray else _swap_partner(item,pos)
        var error := State.packing_error(step, item, pos, answer.positions)
        if on_tray or not partner.is_empty():
            error = ""
        var carried := moving_piece
        var released_at: Vector2 = pieces[selected_item].position
        moving_piece = false
        if error.is_empty():
            var old:Array = answer.positions.get(selected_item,[-1,-1,false])
            var changed:=int(old[0])!=int(pos[0]) or int(old[1])!=int(pos[1]) or bool(old[2])!=bool(pos[2])
            var previous: Dictionary = answer.positions.duplicate(true) if changed else answer.positions
            if not partner.is_empty():
                var old_slot:Array=previous[selected_item]
                answer.positions[partner]=[old_slot[0],old_slot[1],previous[partner][2]]
            if changed:answer.positions[selected_item] = pos
            notice.text = ""
            if (not changed and last_save_notice.is_empty()) or _persist():
                if not on_tray:pointer_placement=false
                if changed:
                    _remember_packing(previous)
                    sound.play("letter_wood" if selected_item=="frame" else "snap")
            else:
                answer.positions = previous
                partner=""
        else:
            var piece:Control=pieces[selected_item]
            var attempted:Vector2=piece.position if not piece.position.is_equal_approx(piece.get_meta("resting_position")) else grid_origin+Vector2(pos[0],pos[1])*cell_size
            # A sheet that catches the lip settles back at its last valid place.
            if last_save_notice.is_empty():notice.text=""
            _sync_packing()
            var hint:=area.get_node_or_null("PackingHint") as Label
            if hint!=null:
                hint.set_meta("rejected_piece",selected_item)
                hint.text=controller.localized_error(error)
            if carried:sound.play("paper",-6.0)
            var returned:Control=pieces[selected_item]
            var rest:=returned.position
            returned.position=rest+rest.direction_to(attempted)*minf(24.0,rest.distance_to(attempted))
            var return_motion := returned.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
            returned.set_meta("packing_motion",return_motion)
            return_motion.tween_property(returned,"position",rest,.16)
            return
        _sync_packing()
        if not partner.is_empty():
            var other:Control=pieces[partner]
            var rest:Vector2=other.position
            var returning:=other.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
            other.set_meta("packing_motion",returning)
            other.position+=(grid_origin+Vector2(pos[0],pos[1])*cell_size-rest).limit_length(16)
            returning.tween_property(other,"position",rest,.15)
        if carried and pieces.has(selected_item):
            var seated: Control = pieces[selected_item]
            var destination := seated.position
            seated.position += (released_at - destination).limit_length(cell_size * .6)
            var seating_motion := seated.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
            seated.set_meta("packing_motion",seating_motion)
            seating_motion.tween_property(seated, "position", destination, .14)
        return

func _rotate() -> void:
    if not drag_item.is_empty() or selected_item.is_empty():return
    var pos: Array = answer.positions.get(selected_item, [-1, -1, false])
    _set_piece([pos[0], pos[1], not bool(pos[2])], int(pos[0]) < 0)

func _kitchen_art(parent: Control, role: String, rect: Rect2) -> KitchenPiece:
    var art := KitchenPiece.new()
    art.role = role
    art.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(art,parent,rect)
    return art

func _kitchen_tool(label_text: String, rect: Rect2, callback: Callable) -> Button:
    var tool := Button.new()
    MailDesk.bare(tool)
    tool.accessibility_name = label_text
    tool.set_meta("owns_interaction_feedback",true)
    tool.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    UI.place(tool,area,rect)
    if callback.is_valid():tool.pressed.connect(callback)
    return tool

const CUT_FOOD_DRAG := &"trial_cut_food"
const COOKED_FOOD_DRAG := &"trial_cooked_food"

class TrialStroke extends Control:
    var utensil: KitchenPiece
    var pan: KitchenPiece
    var pan_mouth: Rect2
    var cut_targets: Array[Rect2]
    var cut_ingredients: Array[String]
    var cut_distance := PackedFloat32Array()
    var finish_stroke: Callable
    var finish_cuts: Callable
    var keyboard_focus := false
    var held := false
    var moved := false
    var start := Vector2.ZERO
    var contact_offset := Vector2.ZERO
    var distance := 0.0

    func _ready() -> void:
        get_parent().focus_entered.connect(queue_redraw)
        get_parent().focus_exited.connect(queue_redraw)

    func _draw() -> void:
        if keyboard_focus and not held and get_parent().has_focus():
            draw_rect(Rect2(Vector2.ZERO,size).grow(-2.0),Color("7555379c"),false,2.0,true)

    func _gui_input(event: InputEvent) -> void:
        if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                held = true
                moved = false
                distance = 0.0
                cut_distance.resize(cut_targets.size())
                cut_distance.fill(0.0)
                start = event.position
                contact_offset = utensil.spoon_bowl() if pan else utensil.knife_tip()
                utensil.resting = false
                utensil.queue_redraw()
                get_parent().release_focus()
                accept_event()
            elif held:
                _follow(event.position)
                var stirred := pan != null and moved and distance >= 54.0
                if stirred:stirred = KitchenPiece.touches_round_surface(pan_mouth,contact_offset+utensil.position)
                var cuts: Array[String] = []
                for index in cut_ingredients.size():
                    if cut_distance[index]>=24.0:cuts.append(cut_ingredients[index])
                var clicked := not moved and Rect2(Vector2.ZERO, size).has_point(event.position)
                _put_back()
                accept_event()
                if stirred or clicked:finish_stroke.call()
                elif not cuts.is_empty():finish_cuts.call(cuts)
        elif held and event is InputEventMouseMotion:
            _follow(event.position)
            accept_event()

    func _input(event: InputEvent) -> void:
        var using_keyboard := keyboard_focus
        if event is InputEventMouse:using_keyboard = false
        elif event is InputEventKey or event is InputEventJoypadButton:using_keyboard = true
        if using_keyboard != keyboard_focus:
            keyboard_focus = using_keyboard
            queue_redraw()
        if not held:return
        var put_back: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed
        if put_back or event.is_action_pressed("ui_cancel"):
            _put_back()
            get_viewport().set_input_as_handled()

    func _notification(what: int) -> void:
        if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and held: _put_back()

    func _follow(point: Vector2) -> void:
        moved = moved or start.distance_squared_to(point) > 64.0
        if not moved:return
        var shift := (point - start).limit_length(155.0 if pan else 620.0)
        var from := contact_offset+utensil.position
        var to := contact_offset+shift
        if from.is_equal_approx(to):return
        if pan:
            var pan_origin: Vector2 = pan.position-get_parent().position
            distance += pan.push_portions(from-pan_origin,to-pan_origin)
        else:
            for index in cut_targets.size():
                cut_distance[index] += KitchenPiece.elliptic_contact(cut_targets[index],from,to)
        utensil.position = shift

    func _put_back() -> void:
        held = false
        utensil.position = Vector2.ZERO
        if pan:pan.settle_portions()
        else:
            utensil.resting = true
            utensil.queue_redraw()

var trial_transfer_start := Vector2.INF
var trial_transfer_pending := false
var trial_transfer_step := -1

func _trial_transfer_release(input: InputEvent) -> void:
    if input.is_action_pressed("ui_cancel") or (input is InputEventMouseButton and input.button_index==MOUSE_BUTTON_RIGHT):
        trial_transfer_start = Vector2.INF
        trial_transfer_pending = false
        return
    var stage: int = answer.get("actions",[]).size()
    if locked or stage not in [1,3]:return
    if not input is InputEventMouseButton or input.button_index!=MOUSE_BUTTON_LEFT:return
    if input.pressed:
        trial_transfer_start = Vector2.INF
        for child in area.get_children():
            var carrying_source: bool = (stage==1 and child is Button and str(child.name).begins_with("Ingredient_")) or (stage==3 and child.name=="CookLadle")
            if carrying_source and Rect2(Vector2.ZERO,child.size).has_point(child.get_global_transform_with_canvas().affine_inverse()*input.position):
                trial_transfer_start = input.position
                break
        return
    var origin := trial_transfer_start
    trial_transfer_start = Vector2.INF
    if input.canceled or is_inf(origin.x) or origin.distance_to(input.position)<8.0:return
    var target := area.get_node_or_null("TrialSkillet" if stage==1 else "TrialPlate") as KitchenPiece
    if target == null:return
    var footprint := target.pan_opening() if stage==1 else target.plate_surface()
    if not KitchenPiece.touches_round_surface(footprint,target.get_global_transform_with_canvas().affine_inverse()*input.position):return
    # Windows may coalesce the whole fast gesture into press/release. Honour
    # its actual endpoint after the normal GUI drop has had its opportunity;
    # a successful ordinary drop must never advance a second time.
    trial_transfer_pending = true
    trial_transfer_step = stage
    _finish_trial_transfer.call_deferred()

func _finish_trial_transfer() -> void:
    var pending := trial_transfer_pending
    trial_transfer_pending = false
    var stage := trial_transfer_step
    trial_transfer_step = -1
    if pending and is_inside_tree() and not locked and answer.get("actions",[]).size()==stage:
        _advance_cooking(stage)

const TRIAL_BOARD := Rect2(56,192,656,162)
const TRIAL_KNIFE := Rect2(474,266,228,144)
const TRIAL_PANS := [Rect2(726,48,600,300),Rect2(343,56,700,350),Rect2(115,74,660,330)]
const TRIAL_SERVING_PLATE := Rect2(812,158,414,276)
const TRIAL_TASTING_PLATE := Rect2(214,-157,962,640)
const TRIAL_ACTION_Y := 500.0

func _trial_tasting_surface() -> void:
    # From the first cut through tasting, keep one close view of the wood.
    # There is no older serving-window scene underneath to uncover on reset.
    var focus:=TextureRect.new()
    focus.name="TrialTastingSurface"
    focus.texture=KitchenPiece.TruckArt.texture("worktop")
    focus.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    focus.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
    focus.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(focus,self,Rect2(0,0,1600,900))

func _cooking() -> void:
    # Xianyu has already prepared the board. No guessing or shopping round.
    var selected: Array = step.ingredients
    answer.ingredients = selected.duplicate()
    var count: int = answer.get("actions",[]).size()
    var served: bool = count == step.actions.size()
    notice.visible = not notice.text.is_empty()

    var cut_targets: Dictionary = {}
    if count < 2:
        var board := _kitchen_art(area,"board",TRIAL_BOARD)
        board.name = "TrialBoard"
        board.resting = true
        cut_targets = _trial_stock(selected,count)

    var portions: Array[String] = []
    for ingredient in selected:
        var index: int = step.ingredients.find(ingredient)
        if index >= 0:portions.append(KitchenPiece.STOCK[index])
    var pan: KitchenPiece
    var opening := Rect2()
    if count in [1,2,3]:
        pan = _trial_pan(TRIAL_PANS[count-1],portions,count)
        opening = pan.pan_opening()
        opening.position += pan.position
    var bowl: KitchenPiece
    if count >= 3:
        bowl = _kitchen_art(area,"bowl",TRIAL_TASTING_PLATE if served else TRIAL_SERVING_PLATE)
        bowl.name = "TrialPlate"
        bowl.resting = true
        bowl.filled = served
        bowl.stirred = served
        bowl.dish_ingredients = portions

    if not served:
        var bounds: Rect2 = TRIAL_KNIFE
        if count == 1:
            bounds = Rect2(opening.position+opening.size*.15,opening.size*.70)
        elif count == 2: bounds = _trial_spoon_rest(opening)
        elif count == 3:
            var rim := bowl.plate_surface()
            bounds = Rect2(bowl.position+rim.position+rim.size*.15,rim.size*.70)
        var tool := _kitchen_tool(str(_labels("actions")[count]),bounds,_advance_cooking.bind(count))
        tool.name = "CookAction"
        tool.disabled = selected.is_empty()
        if tool.disabled and count == 0:
            var knife := _kitchen_art(tool,"knife",Rect2(Vector2.ZERO,tool.size))
            knife.resting = true
        if not tool.disabled:
            match count:
                0:
                    var chop := _trial_stroke(tool,"knife",count)
                    chop.name = "TrialKnife"
                    for ingredient: String in cut_targets:
                        var target: Rect2 = cut_targets[ingredient]
                        chop.cut_ingredients.append(ingredient)
                        chop.cut_targets.append(Rect2(target.position-tool.position,target.size))
                    chop.finish_cuts = _mark_trial_cuts
                1: _trial_cooking_target(tool,CUT_FOOD_DRAG,count)
                2:
                    var stir := _trial_stroke(tool,"spoon",count)
                    stir.name = "StirSpoon"
                    stir.pan = pan
                    stir.pan_mouth = Rect2(opening.position-tool.position,opening.size)
                3:
                    _trial_ladle(pan,opening)
                    _trial_cooking_target(tool,COOKED_FOOD_DRAG,count)
            var tag_x := tool.get_rect().get_center().x-128.0
            var tag := UI.paper_action(area,tool.accessibility_name,Rect2(tag_x,TRIAL_ACTION_Y,256,60),
                _advance_cooking.bind(count),true)
            tag.name = "CookActionTag"
            UI.apply_button_style(tag)
            tag.focus_mode = FOCUS_NONE
            UI.fit_action(tag,26)

    if count > 0:
        var reset := UI.paper_action(area,_tr("重新备菜","Prep again"),Rect2(64,TRIAL_ACTION_Y,218,60),func():
            if locked:return
            var previous := answer.duplicate(true)
            answer.actions=[]
            answer.erase("trial_cuts")
            var saved:=await _persist_table()
            if not is_inside_tree():return
            if saved:notice.text=""
            else:answer=previous
            _build())
        reset.name="CookReset"
        UI.fit_action(reset,25)

    finish_button.visible = served
    if served:
        finish_button.text = _tr("尝一口","Taste it")
        finish_button.position = area.position+Vector2(bowl.get_rect().get_center().x-128,TRIAL_ACTION_Y)
        finish_button.size = Vector2(256,60)
        finish_button.pivot_offset = finish_button.size*.5
        UI.apply_button_style(finish_button)
        var footprint := bowl.plate_surface()
        footprint.position += bowl.position
        var taste := _kitchen_tool(finish_button.text,footprint,_submit)
        taste.name = "TasteBowl"
        taste.focus_mode = FOCUS_NONE
        taste.add_theme_stylebox_override("hover",StyleBoxEmpty.new())

func _trial_stroke(tool: Button, role: String, count: int) -> TrialStroke:
    # Keep the focusable target separate from the original utensil drawing.
    tool.self_modulate.a = 0.0
    var stroke := TrialStroke.new()
    stroke.utensil = _kitchen_art(stroke,role,Rect2(Vector2.ZERO,tool.size))
    stroke.utensil.resting = role == "knife"
    stroke.finish_stroke = _advance_cooking.bind(count)
    stroke.keyboard_focus = trial_keys
    stroke.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    UI.place(stroke,tool,Rect2(Vector2.ZERO,tool.size))
    return stroke

func _trial_stock(selected: Array, count: int) -> Dictionary:
    var cut_targets := {}
    var prepared: Array = answer.get("trial_cuts",[])
    var stock_size := [1.30,.76,1.27,.96,.94]
    for i: int in step.ingredients.size():
        var ingredient: String = step.ingredients[i]
        var label_text: String = _labels("ingredients")[i]
        var x := 88+i*113
        var rect := Rect2(x,213,106,91) if count == 1 else Rect2(x,176,136,116)
        var item := _kitchen_tool(label_text,rect,Callable())
        item.focus_mode = FOCUS_NONE
        if count == 0:
            item.mouse_filter = MOUSE_FILTER_IGNORE
            item.mouse_default_cursor_shape = CURSOR_ARROW
        item.name = "Ingredient_"+str(i)
        var food_size: Vector2 = rect.size if count == 1 else rect.size*stock_size[i]
        var rest := Vector2((rect.size.x-food_size.x)*.5,rect.size.y-food_size.y)
        var icon := _kitchen_art(item,KitchenPiece.STOCK[i],Rect2(rest,food_size))
        icon.resting = true
        icon.chopped = count == 1 or ingredient in prepared
        if count == 0 and not icon.chopped:
            var footprint := icon.food_surface()
            footprint.position += item.position+icon.position
            cut_targets[ingredient] = footprint
        if count == 1:
            item.set_drag_forwarding(func(at: Vector2):return _lift_trial_ingredients(item,at), Callable(), Callable())
    return cut_targets

func _mark_trial_cuts(cuts: Array[String]) -> void:
    if locked:return
    var prepared: Array = answer.get("trial_cuts",[]).duplicate()
    var selected: Array = answer.get("ingredients",[])
    for ingredient in cuts:
        if ingredient in selected and ingredient not in prepared:prepared.append(ingredient)
    if prepared.size()==selected.size():
        _advance_cooking(0)
        return
    var previous := answer.duplicate(true)
    answer.trial_cuts = prepared
    var confirmed:=await _persist_table()
    if not is_inside_tree():return
    if confirmed:KitchenPiece.play_action(self,0)
    else:answer = previous
    _build()

func _trial_pan(bounds: Rect2, portions: Array[String], count: int) -> KitchenPiece:
    var ring := bounds.position + bounds.size*Vector2(.365,.745)
    var burner_width := bounds.size.x*.57
    var burner_height := burner_width*273.0/470.0
    var burner := _kitchen_art(area,"burner",Rect2(ring-Vector2(burner_width*.5,burner_height*.39),Vector2(burner_width,burner_height)))
    burner.name = "TrialBurner"
    burner.filled = true
    burner.resting = true
    var pan := _kitchen_art(area,"pan",bounds)
    pan.name = "TrialSkillet"
    pan.filled = count >= 2
    pan.stirred = count == 3
    pan.dish_ingredients = portions
    return pan

func _trial_spoon_rest(opening: Rect2) -> Rect2:
    return Rect2(opening.get_center()-Vector2(46,49),Vector2(228,98))

func _advance_cooking(count: int) -> void:
    var actions: Array = answer.get("actions",[])
    var selected: Array = answer.get("ingredients",[])
    if locked or selected.is_empty() or count != actions.size() or count >= step.actions.size():return
    var previous := answer.duplicate(true)
    var updated := actions.duplicate()
    updated.append(step.actions[count])
    answer.actions = updated
    if count==0:answer.erase("trial_cuts")
    var confirmed:=await _persist_table()
    if not is_inside_tree():return
    if not confirmed:
        answer = previous
        _build()
        return
    notice.text = ""
    _build()
    KitchenPiece.play_action(self,count)

func _trial_cooking_target(tool: Button, payload: StringName, count: int) -> void:
    tool.set_drag_forwarding(Callable(),func(_at: Vector2, item: Variant):return item == payload,
        func(_at: Vector2, _item: Variant):_advance_cooking(count))

func _lift_trial_ingredients(source: Control, at: Vector2) -> StringName:
    var carried := Control.new()
    var origin := source.position + at
    var pieces: Array[KitchenPiece] = []
    for index in step.ingredients.size():
        var button := area.get_node_or_null("Ingredient_"+str(index))
        if not button:continue
        var food := button.get_child(0) as KitchenPiece
        if food.chopped:pieces.append(food)
    for piece in pieces:
        var ghost := _kitchen_art(carried,piece.role,Rect2(piece.get_parent().position-origin,piece.size)) as KitchenPiece
        ghost.chopped = true
        piece.hide()
    carried.tree_exiting.connect(func():
        for piece in pieces:
            if is_instance_valid(piece) and piece.is_inside_tree():piece.show())
    source.set_drag_preview(carried)
    return CUT_FOOD_DRAG

func _trial_ladle(pan: KitchenPiece, opening: Rect2) -> void:
    var grip := Control.new()
    grip.name = "CookLadle"
    grip.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    UI.place(grip,area,_trial_spoon_rest(opening))
    var spoon := _kitchen_art(grip,"spoon",Rect2(Vector2.ZERO,grip.size))
    grip.set_drag_forwarding(func(at: Vector2):
        var carried := Control.new()
        _kitchen_art(carried,"spoon",Rect2(-at,grip.size))
        var scoop := spoon.spoon_bowl()-at
        for index in pan.dish_ingredients.size():
            var portion := _kitchen_art(carried,pan.dish_ingredients[index],
                Rect2(scoop+Vector2((index-1)*11-12,-10),Vector2(26,22)))
            portion.chopped = true
            portion.stirred = true
        spoon.hide()
        pan.filled = false
        pan.queue_redraw()
        carried.tree_exiting.connect(func():
            if is_instance_valid(pan) and pan.is_inside_tree():
                spoon.show()
                pan.filled = true
                pan.queue_redraw())
        grip.set_drag_preview(carried)
        return COOKED_FOOD_DRAG, Callable(), Callable())


var preview_cover:=false

func _toggle_cover()->void:
    preview_cover=not preview_cover
    sound.play("sheet_turn",-3)
    _build()

func _cover_strikes(saved:Dictionary)->Array:
    var marks:Array=saved.get("strikes",[])
    if saved.get("authored_cover",false):return marks.duplicate()
    var migrated:Array=[]
    if 0 in marks:migrated.append(0)
    if 3 in marks:migrated.append(1)
    return migrated

func _cover_draft(editing:bool)->void:
    var form:Dictionary=controller.journey.event("cover_letter").steps[1]
    var en:bool=controller.host.preferences.values.language=="en"
    var body:Array=form.draft_en if en else form.draft
    var clauses:Array=form.sentences_en if en else form.sentences
    var saved:Dictionary=answer if editing else controller.journey.state.events.cover_letter.choices.get("1",{})
    var marks:=_cover_strikes(saved)
    if editing:
        answer.strikes=marks
        answer.authored_cover=true
    title_label.hide()
    var paper:=AuthoredMail.place_reading_sheet(area,"zhou_sheet",Rect2(-32,-141,940,731))
    var scroll:=ScrollContainer.new()
    scroll.name="DraftReadingArea"
    scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    UI.place(scroll,area,paper.grow_individual(-33,-35,-34,-52))
    var column:=VBoxContainer.new()
    column.add_theme_constant_override("separation",12)
    column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    scroll.add_child(column)
    for index in body.size():
        if index!=2:
            _cover_paragraph(column,body[index],en)
        elif editing:
            for j in clauses.size():
                var stroke:=preload("res://scripts/campaign/manuscript_stroke.gd").new()
                MailDesk.bare(stroke)
                stroke.name="Sentence_"+str(j)
                column.add_child(stroke)
                stroke.marked=j in marks
                stroke.accessibility_name=clauses[j]
                stroke.accessibility_description=_tr("向右划去，向左恢复","Stroke right to cross out, left to restore")
                var phrase:=str(clauses[j])
                if j==0:phrase=phrase.trim_suffix("." if en else "。")+("," if en else "，")
                elif en:phrase=phrase.substr(0,1).to_lower()+phrase.substr(1)
                stroke.set_wrapped_ink(phrase,en,scroll.size.x-18)
                stroke.revised.connect(func(mark:bool):
                    var updated:Array=answer.strikes.duplicate()
                    if mark and j not in updated:updated.append(j)
                    if not mark:updated.erase(j)
                    var previous:Array=answer.strikes
                    answer.strikes=updated
                    if _persist():
                        stroke.marked=mark
                        stroke.refresh_ink()
                        sound.play("paper")
                    else:answer.strikes=previous)
        else:
            if marks.is_empty():_cover_paragraph(column,body[index],en)
            elif marks.size()==1:
                var kept:String=clauses[1] if 0 in marks else clauses[0]
                if 0 in marks:kept=kept.trim_prefix("But ") if en else kept.trim_prefix("但")
                _cover_paragraph(column,kept,en)
    if editing:
        finish_button.text=_tr("就用这一稿","Keep this draft")
    else:
        finish_button.hide()
        UI.paper_action(area,_tr("放回桌上","Back to the desk"),Rect2(805,315,211,48),_toggle_cover)

func _cover_paragraph(column:VBoxContainer,words:String,en:bool)->void:
    var ink:=UI.body(column,words,Rect2(),24)
    LetterInk.set_writer(ink,"cover_letter",en)
    ink.fit_content=true
    ink.scroll_active=false
    ink.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _strikes()->void:
    if event_id=="cover_letter":
        _cover_draft(true)
        return
    const Stroke=preload("res://scripts/campaign/manuscript_stroke.gd")
    var strikes:Array=answer.get("strikes",[])
    var english:bool=controller.host.preferences.values.language=="en"
    var pen
    if event_id=="old_quarrel":
        pen=Stroke.InkPen.new()
        pen.lay_on_desk(area,english)
        finish_button.disabled=strikes.is_empty()
    var role:String=step.get("pull_sheet",AuthoredMail.COMMON_SHEET)
    var paper:=AuthoredMail.place_reading_sheet(area,role,Rect2(10,-17,960,445),
        AuthoredMail.letter_tint(event_id),true)
    area.get_node("Authored_"+role).name="Manuscript"
    var line_spacing:=minf(101.0,(paper.size.y-80)/float(step.sentences.size()))
    title_label.hide()
    var sentences:=_labels("sentences")
    LetterInk.margin_art(area,paper,event_id,0)
    var writer:String=LetterInk.AUTHORS[event_id]
    var font:Font=LetterInk.Hand.font_for(writer,controller.host.preferences.values.language=="en")
    var longest:=1.0
    for sentence:String in sentences:
        longest=maxf(longest,font.get_string_size(sentence,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x)
    var print_size:=mini(23,floori(23.0*(paper.size.x-72.0)/longest))
    for i:int in step.sentences.size():
        var row:=Rect2(paper.position+Vector2(28,45+i*line_spacing),Vector2(paper.size.x-56,line_spacing-14))
        var button:=preload("res://scripts/campaign/manuscript_stroke.gd").new()
        MailDesk.bare(button)
        button.text=str(sentences[i])
        button.marked=i in strikes
        button.name="Sentence_"+str(i)
        button.accessibility_name=button.text
        button.accessibility_description=_tr("向左划可以撤回这一笔","Stroke left to restore this line") if button.marked else _tr("沿文字向右划去这一句","Stroke right across the words to cross them out")
        button.mouse_default_cursor_shape=Control.CURSOR_IBEAM
        for style:String in ["font_color","font_focus_color","font_pressed_color","font_hover_color"]:
            button.add_theme_color_override(style,Color(str(LetterInk.Hand.profile(writer)[2])))
        button.add_theme_font_override("font",font)
        button.add_theme_font_size_override("font_size",print_size)
        button.add_theme_constant_override("outline_size",0)
        UI.place(button,area,row)
        if pen:button.use_pen(pen,english)
        button.revised.connect(func(mark:bool):
            var previous:Array=answer.get("strikes",[]).duplicate()
            var changed:=previous.duplicate()
            if mark and i not in changed:changed.append(i)
            if not mark:changed.erase(i)
            answer.strikes=changed
            if _persist():
                button.marked=mark
                if pen:
                    button.refresh_ink()
                    finish_button.disabled=changed.is_empty()
                else:
                    button.accessibility_description=_tr("向左划可以撤回这一笔","Stroke left to restore this line") if mark else _tr("沿文字向右划去这一句","Stroke right across the words to cross them out")
                sound.play("paper")
            else:answer.strikes=previous
            button.queue_redraw())

    finish_button.text=_tr("就用这一稿","Keep this draft")

func _recipient_label(data:Dictionary,index:int)->String:
    var names:Array=data.get("recipients_en",data.recipients) if controller.host.preferences.values.language=="en" else data.recipients
    return str(names[index])

static func prepare_last_sheet(tree:SceneTree,state:Dictionary)->Array[Texture2D]:
    const Photos=preload("res://scripts/campaign/grandma_photos.gd")
    var held:Array[Texture2D]=[]
    var prints:=Photos.owned(state)
    var selection:=prints.find(Photos.beside_letter(state))
    var files:Array[String]=[]
    if selection>=0:
        for i in mini(2,prints.size()):
            var path:=str(Photos.info(prints[(selection+i)%prints.size()]).get("path",""))
            if not path.is_empty() and ResourceLoader.load_threaded_request(path,"Texture2D")==OK:
                files.append(path)
    var samples:Array[String]=[]
    for item:Array in LETTER_CUTOUTS.values():
        var path:String="res://assets/authoring/post_office_20261116/postcards/"+item[0]
        if not PostcardRack._textures.has(path):samples.append(path)
    var pixels:Array[Image]=[]
    if not samples.is_empty():
        var decode:=func():
            for path:String in samples:
                var item:=preload("res://scripts/rebuild/raw_art.gd").read(path)
                if item:item.generate_mipmaps()
                pixels.append(item)
        var job:=WorkerThreadPool.add_task(decode,false,"Letter decorations")
        while not WorkerThreadPool.is_task_completed(job):await tree.process_frame
        WorkerThreadPool.wait_for_task_completion(job)
        for i in samples.size():
            if pixels[i] and not PostcardRack._textures.has(samples[i]):
                PostcardRack._textures[samples[i]]=ImageTexture.create_from_image(pixels[i])
            await tree.process_frame
    for file in files:
        while ResourceLoader.load_threaded_get_status(file)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
            await tree.process_frame
        if ResourceLoader.load_threaded_get_status(file)!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
            var photo:=ResourceLoader.load_threaded_get(file) as Texture2D
            if photo:held.append(photo)
    return held

func _cutout_texture(id: String) -> Texture2D:
    var filename: String = LETTER_CUTOUTS[id][0]
    return PostcardRack.texture("res://assets/authoring/post_office_20261116/postcards/" + filename)

func _draw_cutout(parent: Control, rect: Rect2, id: String) -> TextureRect:
    var image := TextureRect.new()
    image.name = "LetterCutout"
    image.texture = _cutout_texture(id)
    image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    image.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(image,parent,rect)
    # Pale paper against pale stock. Use the actual cut edge for the small
    # contact shadow, including the holes, without changing the supplied print.
    var shadow:=TextureRect.new()
    shadow.texture=image.texture
    shadow.expand_mode=image.expand_mode
    shadow.stretch_mode=image.stretch_mode
    shadow.show_behind_parent=true
    shadow.self_modulate=Color("58351285")
    shadow.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(shadow,image,Rect2(Vector2(2,3),rect.size))
    return image

func _change_cutout(sidebar:Control,id:String)->void:
    if locked:return
    answer.cutout="" if id==str(answer.get("cutout","")) else id
    _refresh_cutout(sidebar)
    # A cutout is part of the same draft as the text and caret. Start the
    # usual background checkpoint now, without waiting on disk to turn the leaf.
    draft_save.stop()
    _refresh_draft_controls(false)
    sound.play("flip")
    _save_draft()

func _letter_cutouts(sidebar:Control,width:float,top:float)->void:
    var heading:=UI.paper_heading(sidebar,_tr("贴张剪纸","Add a cutout"),Rect2(28,top,width-56,36),23)
    heading.name="CutoutHeading"
    var x:=(width-202.0)*.5
    for id:String in LETTER_CUTOUTS:
        var name_pair:Array=LETTER_CUTOUTS[id]
        var button:=_action(sidebar,"",Rect2(x,top+40,96,84),_change_cutout.bind(sidebar,id))
        button.name="Cutout_"+id
        UI.apply_button_style(button,true)
        button.gui_input.connect(func(event:InputEvent):
            if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
                editor.grab_focus.call_deferred())
        button.accessibility_name=_tr(name_pair[1],name_pair[2])
        _draw_cutout(button,Rect2(7,6,82,72),id).name="CutoutSample"
        x+=106.0
    # Use the actual writable rect. The address can occupy its own line
    # above it. A scrolled TextEdit may draw through its stylebox margins.
    var paper:=editor.get_theme_stylebox("normal")
    draft_bounds=editor.get_rect().grow_individual(0,-maxf(12.0,paper.content_margin_top),0,0)
    paper.content_margin_top=0
    paper.content_margin_bottom=0
    editor.position=draft_bounds.position
    _refresh_cutout(sidebar)

var draft_bounds:Rect2

func _refresh_cutout(sidebar: Control) -> void:
    var chosen := str(answer.get("cutout", ""))
    var previous := area.get_node_or_null("LetterCutout")
    if previous:
        area.remove_child(previous)
        previous.queue_free()
    for id: String in LETTER_CUTOUTS:
        var control := sidebar.get_node("Cutout_" + id) as Button
        control.get_node("CutoutSample").self_modulate.a = .80 if id==chosen else 1.0
        control.accessibility_description = _tr("揭下","Lift off") if id == chosen else ""
    var attached := LETTER_CUTOUTS.has(chosen)
    var available:=draft_bounds.size.y-(102.0 if attached else 22.0)
    var line_height:=maxi(1,editor.get_line_height())
    editor.size.y=floorf(available/line_height)*line_height
    editor.adjust_viewport_to_caret()
    if attached:
        var corner:=draft_bounds.end-Vector2(114,86)
        var piece:=_draw_cutout(area,Rect2(corner,Vector2(82,72)),chosen)
        var lift:=_action(piece,"",Rect2(Vector2.ZERO,piece.size),func():
            _change_cutout(sidebar,chosen)
            editor.grab_focus.call_deferred())
        lift.name="LiftCutout"
        lift.accessibility_name=_tr("揭下剪纸","Lift off the cutout")
        lift.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
        # Raise the print without moving the pointer target out from under the mouse.
        lift.mouse_entered.connect(func():
            piece.position.y=corner.y-4
            lift.position.y=4)
        lift.mouse_exited.connect(func():
            piece.position.y=corner.y
            lift.position.y=0)

func _anne_hand()->Font:
    return LetterInk.Hand.LATIN if controller.host.preferences.values.language=="en" else LetterInk.Hand.MARKER

func _writing()->void:
    var prior:=surface.get_node_or_null("UsePrivateSheet")
    if prior!=null:
        surface.remove_child(prior)
        prior.queue_free()
    if not has_node("ReadyToFold"):
        var reel:=preload("res://scripts/campaign/ending_reel.gd").new()
        reel.name="ReadyToFold"
        add_child(reel)
        reel.prepare_at_desk(controller.journey.state,controller.host.sound)
    if is_instance_valid(draft_save):
        draft_save.stop()
        draft_save.queue_free()
    title_label.text=_tr("今天，你想给谁写一封信？","Who would you like to write to today?")
    title_label.show()
    title_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    title_label.add_theme_font_size_override("font_size",28)
    title_label.autowrap_mode=TextServer.AUTOWRAP_OFF
    title_label.max_lines_visible=1
    title_label.add_theme_stylebox_override("normal",UI.Fittings.stock("paper",UI.STOCK_TINT,Vector2(14,4)))
    var ink_width:=title_label.get_theme_font("font").get_string_size(title_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x
    var tag_width:=minf(area.size.x-284,ceilf(ink_width)+68.0)
    title_label.size=Vector2(tag_width,56)
    title_label.position=Vector2(area.position.x+roundf((area.size.x-284-tag_width)*.5),28)
    title_label.add_theme_color_override("font_color",Color("534739"))
    title_label.add_theme_constant_override("outline_size",0)
    title_label.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
    var main_width:=area.size.x-284
    var sidebar_x:=main_width+22.0
    var sidebar_width:=area.size.x-sidebar_x
    var sidebar:=Control.new()
    UI.place(sidebar,area,Rect2(sidebar_x,4,sidebar_width,area.size.y-8))
    sidebar.name="WritingTools"
    UI.Fittings.address_card(sidebar,sidebar_width-24)
    addressee_buttons.clear()
    var old:=str(answer.get("recipient",""))
    if not answer.has("address"):
        var legacy_index:int=step.recipients.find(old)
        answer.address=_recipient_label(step,legacy_index) if legacy_index>=0 else old
        answer.self_addressed=false
    for i in 2:
        var button:=UI.paper_action(sidebar,_tr("写给自己","Myself") if i==0 else _tr("写给其他人","Somewhere"),Rect2(12,6+75*i,sidebar_width-24,60),_choose_address.bind(i==0))
        button.name="ForMyself" if i==0 else "ForSomeone"
        UI.Fittings.choice(button)
        UI.fit_action(button,23)
        addressee_buttons.append(button)

    editor=TextEdit.new()
    editor.name="LetterText"
    editor.accessibility_name=title_label.text
    editor.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
    var face:=FontVariation.new()
    face.base_font=_anne_hand()
    face.fallbacks=[LetterInk.Hand.PEN,LetterInk.Hand.FALLBACK]
    editor.add_theme_font_override("font",face)
    editor.caret_blink=true
    editor.scroll_fit_content_height=false
    editor.context_menu_enabled=true
    # Anne's Latin face has a lower x-height than the Chinese marker.
    var pen_size:=31 if controller.host.preferences.values.language=="en" else 27
    editor.add_theme_font_size_override("font_size",pen_size)
    editor.add_theme_color_override("font_color",Color("534739"))
    editor.add_theme_color_override("font_placeholder_color",Color("887863"))
    var letter_bounds:=Rect2(0,4,main_width,area.size.y-8)
    var stock:=Control.new()
    stock.name="DraftWritingPaper"
    stock.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(stock,area,letter_bounds)
    letter_bounds=AuthoredMail.place_reading_sheet(stock,AuthoredMail.COMMON_SHEET,Rect2(Vector2.ZERO,letter_bounds.size),Color("fbf3e6"),true)
    letter_bounds.position+=stock.position
    var stationery:=StyleBoxEmpty.new()
    stationery.content_margin_left=41
    stationery.content_margin_right=41
    stationery.content_margin_top=5
    stationery.content_margin_bottom=24
    editor.add_theme_stylebox_override("normal",stationery)
    editor.add_theme_stylebox_override("focus",stationery)
    stock_rect=letter_bounds
    const Fold=preload("res://scripts/campaign/ending_flight.gd")
    Fold.on_table(stock,Rect2(letter_bounds.position-stock.position,letter_bounds.size))
    address=LineEdit.new()
    address.name="LetterAddressee"
    address.accessibility_name=_tr("称呼","Addressee")
    address.placeholder_text=_tr("写给……","To…")
    address.text=str(answer.address)
    for state_name:String in ["normal","focus","read_only"]:
        address.add_theme_stylebox_override(state_name,StyleBoxEmpty.new())
    address.add_theme_font_override("font",face)
    address.add_theme_font_size_override("font_size",pen_size)
    address.add_theme_color_override("font_color",Color("534739"))
    address.add_theme_color_override("font_placeholder_color",Color("887863"))
    address.add_theme_color_override("font_uneditable_color",Color("534739"))
    address.add_theme_color_override("caret_color",Color("534739"))
    editor.add_theme_color_override("caret_color",Color("534739"))
    UI.place(address,area,Rect2(letter_bounds.position+Vector2(41,16),Vector2(letter_bounds.size.x-82,48)))
    address.text_changed.connect(func(value:String):
        answer.address=value
        _draft_changed())
    address.text_submitted.connect(func(_value:String):editor.grab_focus())
    letter_bounds.position.y+=66
    letter_bounds.size.y-=66
    editor.placeholder_text=""
    editor.text=str(answer.get("text",""))
    UI.place(editor,area,letter_bounds)
    draft_save=Timer.new()
    draft_save.wait_time=.8
    draft_save.one_shot=true
    draft_save.timeout.connect(_save_draft)
    add_child(draft_save)
    editor.text_changed.connect(func():
        answer.text=editor.text
        _draft_changed())
    _address_state()
    # Keep the lower edge of the sheet clear of the fixed photograph and the tools.
    var edge:=area.position+letter_bounds.position+Vector2(0,letter_bounds.size.y+16)
    finish_button.text=_tr("写好了","Finish writing")
    finish_button.position=edge+Vector2(letter_bounds.size.x-220,0)
    finish_button.size=Vector2(220,54)
    finish_button.pivot_offset=finish_button.size*.5
    UI.apply_button_style(finish_button,false,true)
    UI.fit_action(finish_button,23)
    notice.position=edge
    notice.size=Vector2(letter_bounds.size.x-231,62)
    notice.add_theme_stylebox_override("normal",UI.label_stock(Color("f6ead4"),Vector2(14,4)))
    notice.add_theme_font_size_override("font_size",20)
    notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    var close:=surface.get_node("CampaignClose") as Button
    UI.apply_button_style(close)
    close.size=Vector2(54,52)
    close.position=area.position+Vector2(sidebar_x+sidebar_width-67,-64)
    close.pivot_offset=close.size*.5
    close.add_theme_font_size_override("font_size",30)
    var private_words:String=controller.journey.state.get("private_sheet","")
    if not private_words.strip_edges().is_empty() and private_words.length()<=2000:
        var insert:=UI.paper_action(surface,_tr("带入阁楼草稿","Use loft draft"),Rect2(edge,Vector2(227,54)),func():
            if locked or editor.has_ime_text() or not editor.text.is_empty():return
            editor.insert_text_at_caret(private_words)
            editor.grab_focus())
        insert.name="UsePrivateSheet"
        UI.fit_action(insert,23)
        # The two buttons leave less than one line between them. While both
        # are shown, put the status below. Reclaim the full left side on edit.
        var arrange_footer:=func():
            insert.visible=editor.text.is_empty()
            notice.position=edge+Vector2(0,65 if insert.visible else 0)
        arrange_footer.call()
        editor.text_changed.connect(arrange_footer)
    _refresh_draft_controls(false)
    if not has_meta("mounting_letter"):editor.grab_focus()
    var line:=clampi(int(answer.get("caret_line",editor.get_line_count()-1)),0,editor.get_line_count()-1)
    editor.set_caret_line(line)
    editor.set_caret_column(clampi(int(answer.get("caret_column",editor.get_line(line).length())),0,editor.get_line(line).length()))
    var has_recording:bool=controller.journey.state.evidence.has("performance")
    var cutout_top:=302.0 if has_recording else 184.0
    var keepsakes:=Control.new()
    keepsakes.name="LetterKeepsakes"
    keepsakes.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(keepsakes,sidebar,Rect2(12,166,sidebar_width-24,cutout_top-166+148))
    var pad:=Rect2(Vector2.ZERO,keepsakes.size)
    Fold.on_table(keepsakes,pad)
    keepsakes.draw.connect(func():
        keepsakes.draw_texture_rect_region(Fold.BACK,pad,Rect2(248,128,564,676),Color("ead7ba")))
    if has_recording:
        UI.paper_heading(sidebar,_tr("Rae 的录音","Rae’s recording"),Rect2(28,184,sidebar_width-56,36),23).name="RecordingHeading"
        _add_recording(Rect2(sidebar_x+26,sidebar.position.y+226,sidebar_width-52,48))
        recording.button.add_theme_font_size_override("font_size",20)
        var rule:=ColorRect.new()
        rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
        rule.color=Color("92674150")
        UI.place(rule,sidebar,Rect2(28,289,sidebar_width-56,2))
    _letter_cutouts(sidebar,sidebar_width,cutout_top)

func _address_state()->void:
    var myself:bool=answer.get("self_addressed",false)
    address.editable=not myself
    address.text=_tr("自己","Myself") if myself else str(answer.get("address",""))
    for i in 2:
        addressee_buttons[i].set_meta("chosen",(i==0)==myself and answer.get("picked",false))
        addressee_buttons[i].queue_redraw()

func _choose_address(myself:bool)->void:
    if locked:return
    answer.self_addressed=myself
    answer.picked=true
    _address_state()
    if myself:editor.grab_focus()
    else:address.grab_focus()
    sound.play("paper",-7.0)
    _draft_changed()

func _draft_changed()->void:
    if locked:return
    _refresh_draft_controls(false)
    draft_save.start()

func _refresh_draft_controls(saved:bool)->void:
    var too_long := editor.text.length()>2000
    var long_address:=address.text.length()>80
    finish_button.disabled=too_long or long_address
    finish_button.show()
    if too_long or long_address:
        _stop_draft_fade()
        notice.text=_tr("正文最多 2000 字。","Up to 2,000 characters.") if too_long else _tr("称呼最多 80 字。","Name up to 80 characters.")
        notice.add_theme_color_override("font_color",Color("a34c48"))
    else:
        _show_draft_status(saved)

func _save_draft()->void:
    if locked:return
    if expected_token!="somewhere:0":
        if _persist():_refresh_draft_controls(true)
        return
    _remember_writing_position()
    var draft:=answer.duplicate(true)
    var saved:bool=await controller.journey.write_last_letter(get_tree(),"draft",draft)
    if not is_inside_tree() or locked or answer!=draft or not draft_save.is_stopped():return
    last_save_notice="" if saved else controller.localized_error(controller.journey.last_error)
    _refresh_draft_controls(saved)

func _stop_draft_fade()->void:
    if draft_fade: draft_fade.kill()
    notice.show()
    notice.modulate.a=1.0

func _show_draft_status(saved:bool)->void:
    _stop_draft_fade()
    if not last_save_notice.is_empty():
        notice.text=last_save_notice
        notice.add_theme_color_override("font_color",Color("a34c48"))
        return
    notice.text=controller.host._tr("草稿已保存","Draft saved") if saved else ""
    notice.visible=saved
    notice.add_theme_color_override("font_color",Color("416155"))
    if saved:
        draft_fade=create_tween()
        draft_fade.tween_interval(1.1)
        draft_fade.tween_property(notice,"modulate:a",0.0,.45)

func _add_recording(rect:Rect2)->void:
    recording=StoryRecording.new()
    recording.name="StoryRecording"
    UI.place(recording,area,rect)
    recording.configure(sound,controller.host.preferences.values.language)

func _listening()->void:
    # Leave the people at the rail visible below the recording sleeve.
    surface.position.y=112
    var width:=minf(600.0,area.size.x-38)
    recording=StoryRecording.new()
    recording.name="StoryRecording"
    UI.place(recording,area,Rect2((area.size.x-width)*.5,7,width,158))
    recording.configure_copy(sound,controller.host.preferences.values.language,
        _tr("Rae 留给 Anne 的一份","A copy for Anne, from Rae"),_tr("吉他演奏","Guitar recording"))
    var art:=recording.get_node("RecordingArtwork") as TextureRect
    var touch:=Button.new()
    UI.place(touch,recording,art.get_rect())
    touch.pressed.connect(func():recording.button.pressed.emit())
    touch.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    touch.name="TouchRecording"
    MailDesk.bare(touch)
    touch.mouse_entered.connect(func():art.position.y=touch.position.y-3)
    touch.mouse_exited.connect(func():art.position.y=touch.position.y)
    touch.focus_mode=Control.FOCUS_NONE
    touch.disabled=recording.button.disabled
    touch.accessibility_name=_tr("播放或暂停录音","Play or pause the recording")
    answer.kept=true
    finish_button.text=controller.host._tr("收进本子","Keep the recording")

func _show_repair_reaction()->void:
    var dialogue:=RepairDialogue.new()
    repair_dialogue=dialogue
    dialogue.name="RaeRepairDialogue"
    dialogue.authored_text_enabled=true
    dialogue.locale=controller.host.preferences.values.language
    var lines:Array=step.repair_reaction
    var index:={"page":0}
    UI.place(dialogue,self,Rect2(0,0,1600,900))
    dialogue.configure("Anne",lines[0][dialogue.locale],[],"courier_source.jpg")
    dialogue.set_text_rate(controller.host.preferences.text_rate())
    dialogue.cue.connect(sound.play)
    dialogue.refresh_language=func():dialogue.set_line_immediately("Anne",lines[index.page][dialogue.locale])
    dialogue.advanced.connect(func():
        if index.page+1==lines.size():
            dialogue.finish()
        else:
            index.page+=1
            dialogue.set_line("Anne",lines[index.page][dialogue.locale]))
    dialogue.closed.connect(func():
        answer.signature_reflected=true
        if not _persist():answer.erase("signature_reflected")
        repair_dialogue=null
        dialogue.queue_free()
        _build.call_deferred())

func _remember_writing_position()->void:
    if expected_token=="somewhere:0" and is_instance_valid(editor):
        if address.editable:answer.address=address.text
        answer.recipient="Myself" if answer.get("self_addressed",false) else answer.get("address","")
        answer.text=editor.text
        answer.caret_line=editor.get_caret_line()
        answer.caret_column=editor.get_caret_column()

func _persist()->bool:
    _remember_writing_position()
    _remember_scan_positions()
    var success:bool=controller.journey.remember_exterior(event_id,expected_token,answer) if waiting_mail else controller.journey.remember(event_id,"answer",answer)
    return _show_draft_result(success)

# Only the active board changes. Keep the old display until the write is
# confirmed so a failed transfer cannot play a success cue or lose a portion.
func _persist_table()->bool:
    locked=true
    table_saving=true
    var success:bool=await controller.journey.remember_table(get_tree(),event_id,expected_token,answer)
    table_saving=false
    locked=false
    if not is_inside_tree():return false
    if close_after_table:
        close_after_table=false
        if success:
            # The close arrived during this exact write. A second synchronous
            # checkpoint here would block the very frame that releases input.
            locked=true
            _close_recorded.call_deferred()
    return _show_draft_result(success)

func _show_draft_result(success:bool)->bool:
    if not success:
        if expected_token=="somewhere:0":_stop_draft_fade()
        last_save_notice=controller.localized_error(controller.journey.last_error)
        notice.text=last_save_notice
        if expected_token in ["war_letter:1","last_letter:1"] and area.has_node("DrawOutLetter"):
            # Dark red ink disappears on bare wood. Keep the retry slip under
            # the pocket and clear of the close tab, only while a save failed.
            notice.position=Vector2(394,694)-surface.position
            notice.size=Vector2(812,60)
            notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
            notice.add_theme_font_size_override("font_size",25)
            notice.add_theme_stylebox_override("normal",UI.label_stock(Color("f4e9d4"),Vector2(16,6)))
            notice.show()
        if step.kind in ["cook","sequence"]:notice.show()
        notice.add_theme_color_override("font_color",Color("843f39") if step.kind=="sequence" else Color("a34c48"))
    elif not last_save_notice.is_empty():
        if notice.text==last_save_notice:notice.text=""
        if expected_token in ["war_letter:1","last_letter:1"]:
            notice.remove_theme_stylebox_override("normal")
        last_save_notice=""
    if step.kind=="pack":_packing_note()
    if success and step.kind=="sequence" and not kept_letter:
        notice.text=""
        notice.hide()
        controller._refresh_task_caption()
    return success

func checkpoint_for_quit()->bool:
    if kept_letter:return true
    var work:=find_child("SealedAddressWork",true,false)
    if is_instance_valid(work):
        if work.mode=="dust" or work.finished:answer.exterior=work.progress.duplicate(true)
        # The player may put the letter away during the brief reveal.
        if work.finished:answer.exterior_restored=true
    return _persist()
func request_close()->void:
    if table_saving:
        close_after_table=true
        return
    if is_instance_valid(case_page):
        case_page.put_back()
        return
    if locked:return
    if not checkpoint_for_quit():return
    _close_recorded()

func _close_recorded()->void:
    if not is_inside_tree():return
    locked=true
    if is_instance_valid(recording):await recording.silence()
    if controller.host.modal==self:
        controller.host._close(true)
        # Reading can change the next action (sealed, flap lifted, pages out)
        # without advancing the event. Refresh only after saving and closing.
        if not kept_letter and step.kind in ["inspect","sort","read"]:
            controller._refresh_task_caption()
        if waiting_mail and return_to_bag:controller.host._bag(event_id,false,true)

func _submit()->void:
    if locked:return
    if kept_letter or waiting_mail:request_close();return
    if step.has("desk_work") and not _check_work():return
    if expected_token=="returned_mayor:0" and not _check_return_disposition():return
    if expected_token=="dog_gift:2" and not _shake_gift_box():return
    _cancel_packing_drag()
    locked=true
    if expected_token=="dog_gift:2":
        await _steady_gift_box()
    if expected_token=="somewhere:0":
        # Never discard an in-progress IME composition by closing the editor.
        if editor.has_ime_text() or address.has_ime_text():
            locked=false
            return
    if is_instance_valid(draft_save):draft_save.stop()
    if is_instance_valid(recording):await recording.silence()
    _remember_writing_position()
    var submitted:=answer
    if expected_token=="somewhere:0":
        submitted=answer.duplicate(true)
        submitted.paper_flight=true
        if submitted.get("self_addressed",false):submitted.address=""
    var error:String
    if expected_token=="somewhere:0":
        error=await controller.complete_last_letter(self,submitted,str(step.place))
    else:
        error=controller.complete(expected_token,submitted,str(step.place))
    if not error.is_empty():
        if expected_token=="somewhere:0":_stop_draft_fade()
        if step.kind in ["cook","sequence"]:notice.show()
        if State.DELIVERY_MILESTONES.has(expected_token) and error==controller.journey.last_error:
            notice.text=controller.host._tr("回执没存好，再试一次。","Couldn’t save the receipt. Try again.")
        else:
            notice.text = _localized(step,"retry",controller.localized_error(error)) if error==step.get("retry","") else controller.localized_error(error)
        if step.kind=="pack":_packing_note()
        locked = false
