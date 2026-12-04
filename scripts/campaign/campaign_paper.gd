extends Control
## A paper/object surface. Nothing completes on dismissal; unfinished work persists.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Presentation=preload("res://scripts/ui/paper_presentation.gd")
const Art=preload("res://scripts/campaign/campaign_art.gd")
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
    "performance:1":Vector2(704,402),
    "somewhere:0":Vector2(1056,637),
    "somewhere:1":Vector2(848,490)
}
const MailDesk=preload("res://scripts/campaign/daily_mail_desk.gd")
var on_counter:=false
var kept_letter:=false
var at_letter_desk:=false
var controller:Node
var sound:Node
var step:Dictionary
var answer:Dictionary={}
var expected_token:String
var event_id:String
var surface:Control
var title_label:Label
var area:Control
var notice:Label
var finish_button:Button
var page:=0
var selected_item:=""
var drag_item:=""
var drag_origin:=Vector2.ZERO
var packing_drag_start := Vector2.ZERO
var moving_piece := false
var pieces:Dictionary={}
var grid_origin:=Vector2(380,95)
var cell_size:=70.0
var recording:Control
var draft_save:Timer
var editor:TextEdit
var recipient:OptionButton
var locked:=false
var unfolded_music_card := true
var facsimile_page := -1
var card_tune: Tween

func configure(owner_node:Node,data:Dictionary,kept:bool=false)->void:
    controller=owner_node;sound=controller.host.sound;step=data
    event_id=controller.journey.current_id();expected_token=controller.journey.token()
    answer=controller.journey.work(event_id).get("answer",{}).duplicate(true)
    kept_letter=kept
    if kept:
        expected_token="grandmother:3"
        event_id="grandmother"
        answer={"seen":[0,1],"page":0,"layout_version":2}
    for key:String in ["seen","strikes"]:
        if answer.has(key):answer[key]=answer[key].map(func(value:Variant):return int(value))
    name="CampaignPaper"
    controller.hide_journey_note_for_closeup()
    var compact_choice:bool = str(step.kind) in ["choice","sort"] and expected_token!="grandmother:2"
    var bounds := Rect2(230,90,1140,720)
    at_letter_desk=expected_token in ["grandmother:1","grandmother:2","grandmother:3"]
    if at_letter_desk:bounds=Rect2(58,26,1484,848)
    elif STORY_PAPER_SIZES.has(expected_token):
        var paper_size:Vector2=STORY_PAPER_SIZES[expected_token]
        bounds=Rect2((Vector2(1600,900)-paper_size)*.5,paper_size)
    elif compact_choice:
        var height:float = 224+step.options.size()*75
        bounds = Rect2(388,(900-height)*0.5,824,height)
    on_counter=at_letter_desk or str(step.kind) in ["inspect","read"]
    if on_counter:
        MailDesk.counter(self)
        surface=Control.new()
        UI.place(surface,self,bounds)
    else:
        var shade:=ColorRect.new()
        shade.color=Color(0.10,0.16,0.17,0.16)
        UI.place(shade,self,Rect2(0,0,1600,900))
        surface=UI.stationery(self,bounds)
    surface.name="CampaignStationery"
    title_label=UI.label(surface,_localized(step,"title"),Rect2(49,32,bounds.size.x-152,52),30,Color("435b57"))
    var close:=_action(surface,"×",Rect2(bounds.size.x-105,29,56,52),request_close)
    close.name="CampaignClose"
    if on_counter:close.position=Vector2(1460,745)-bounds.position
    area=Control.new()
    UI.place(area,surface,Rect2(52,106,bounds.size.x-104,minf(490.0,bounds.size.y-218)))
    notice=UI.label(surface,"",Rect2(52,bounds.size.y-106,bounds.size.x-104,46),20,Color("a34c48"))
    notice.name="CampaignNotice"
    var finish_label:=_localized(step,"finish",_tr("收好","Put away"))
    if expected_token=="somewhere:1":
        finish_label=controller.host._tr("放进发信格","Post the letter")
    finish_button=_action(surface,finish_label,Rect2(bounds.size.x-340,bounds.size.y-72,280,48),_submit,true)
    finish_button.name="CampaignFinish"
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
            finish_button.position=area.position+Vector2(805,440)
            finish_button.size=Vector2(220,48)
            finish_button.pivot_offset=finish_button.size*.5
            finish_button.alignment=HORIZONTAL_ALIGNMENT_LEFT
            close.position.y=finish_button.position.y
        if at_letter_desk:
            title_label.position=Vector2(307,10)
            title_label.visible=expected_token!="grandmother:3"
    _build()
    if not on_counter:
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

func _paper_insert(parent:Control,rect:Rect2,paint:Color)->Panel:
    var result:=UI.panel(parent,rect,paint)
    result.add_theme_stylebox_override("panel",UI.style(paint,Color("e1cfad"),12))
    return result
func _action(parent:Node,caption:String,box:Rect2,callback:Callable,primary:bool=false)->Button:
    if on_counter:return MailDesk.bare(UI.button(parent,caption,box,callback))
    return UI.paper_action(parent,caption,box,callback,primary)

func _tr(zh:String,en:String)->String:
    return controller.host._tr(zh,en)

func _labels(key:String)->Array:
    return step.get(key+"_en",step[key]) if controller.host.preferences.values.language=="en" else step[key]

func _selected_labels(key:String,selected:Array)->String:
    var labels:=_labels(key)
    var shown:=PackedStringArray()
    for value:Variant in selected:
        var index:int=step[key].find(value)
        if index>=0:shown.append(str(labels[index]))
    return " → ".join(shown)

func refresh_language()->void:
    if locked:return
    drag_item=""
    title_label.text=_localized(step,"title")
    finish_button.text=_tr("放进发信格","Post the letter") if expected_token=="somewhere:1" else _localized(step,"finish",_tr("收好","Put away"))
    finish_button.visible=true
    notice.text=""
    _build()

func _localized(data:Dictionary,key:String,fallback:String="")->String:
    if controller.host.preferences.values.language=="en":
        return str(data.get(key+"_en",data.get(key,fallback)))
    return str(data.get(key,fallback))

func _clear_area()->void:
    for child in area.get_children():area.remove_child(child);child.queue_free()

func _build()->void:
    _clear_area()
    match str(step.kind):
        "read":_pages()
        "inspect":_inspection()
        "choice","sort":_choices()
        "pack":_packing()
        "sequence":_sequence()
        "order":_ordering()
        "cook":_cooking()
        "strike":_strikes()
        "write":_writing()
        "sound":
            _music_card()
        "listen":_listening()

func _pages()->void:
    var pages:Array=_labels("pages")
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
    if expected_token=="war_letter:1":
        _war_reader(pages,seen)
        return
    var body_rect := Rect2(36,22,724,360)
    if expected_token=="cat_letter:3":
        AuthoredMail.place(area, "thanks_sheet", Rect2(160, 5, 488, 390))
        body_rect = Rect2(297, 61, 213, 250)
    else:
        UI.stationery(area,Rect2(8,0,768,395)).mouse_filter=Control.MOUSE_FILTER_IGNORE
    var document:=UI.body(area,str(pages[page]),body_rect,21 if expected_token=="cat_letter:3" else 28)
    document.name="CampaignDocument"
    var lens := Desk.new()
    UI.place(lens, area, Rect2(Vector2.ZERO, area.size))
    lens.configure_reader(controller.host.preferences.values.language == "en")
    lens.tool_lifted.connect(func():sound.play("tool"))
    var nav_y:=411
    var prev:=_action(area,"←",Rect2(294,nav_y,100,50),func():_page(-1));prev.name="PagePrevious";prev.disabled=page==0
    var count := UI.label(area,"%d / %d"%[page+1,pages.size()],Rect2(455,nav_y-1,140,48),22)
    count.add_theme_color_override("font_color",MailDesk.INK)
    count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    var next:=_action(area,"→",Rect2(640,nav_y,100,50),func():_page(1));next.name="PageNext";next.disabled=page==pages.size()-1
    finish_button.disabled=seen.size()<pages.size()

func _letter_loupe(object_bounds:Rect2)->void:
    var lens:=Desk.new()
    UI.place(lens,area,Rect2(Vector2.ZERO,area.size))
    lens.configure_reader(controller.host.preferences.values.language=="en",object_bounds,Rect2(974,0,198,145))
    lens.tool_lifted.connect(func():sound.play("tool"))

func _read_first_letter(pages:Array,seen:Array)->void:
    var english:bool=controller.host.preferences.values.language=="en"
    var paper:=FirstSheet.new()
    UI.place(paper,area,Rect2(Vector2.ZERO,Vector2(1036,685)))
    paper.configure(FirstSheet.Phase.READING)
    var rect:=FirstSheet.OPEN.grow_individual(-38,-35,-38,-36)
    var document:=UI.body(area,str(pages[page]),rect,26 if english else 24)
    document.name="CampaignDocument"
    document.add_theme_font_override("normal_font",FirstSheet.EN_HAND if english else FirstSheet.ZH_HAND)
    document.add_theme_color_override("default_color",Color("423a34"))
    document.add_theme_constant_override("line_separation",2 if english else 3)
    document.scroll_active=false
    _letter_loupe(FirstSheet.OPEN)
    var corner:=Button.new()
    corner.name="LetterCorner"
    corner.flat=true
    MailDesk.bare(corner)
    corner.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    corner.accessibility_name=_tr("翻到背面","Turn the sheet over") if page==0 else _tr("把信收好","Put the letter away")
    UI.place(corner,area,Rect2(FirstSheet.OPEN.end-Vector2(118,108),Vector2(118,108)))
    corner.pressed.connect(func():
        if page+1<pages.size():_page(1)
        else:_submit())
    var footer:=Vector2(FirstSheet.OPEN.get_center().x,FirstSheet.OPEN.end.y-49)
    var prev:=_folio_arrow("‹",footer+Vector2(-92,0),-1)
    prev.name="PagePrevious";prev.disabled=page==0
    var next:=_folio_arrow("›",footer+Vector2(39,0),1)
    next.name="PageNext";next.disabled=page==pages.size()-1
    var count:=UI.label(area,"%d / %d"%[page+1,pages.size()],Rect2(footer-Vector2(40,0),Vector2(80,40)),23,Color("65523e"))
    count.add_theme_font_override("font",FirstSheet.EN_HAND)
    count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    finish_button.disabled=seen.size()<pages.size()

func _folio_arrow(glyph:String,at:Vector2,direction:int)->Button:
    var arrow:=_action(area,glyph,Rect2(at,Vector2(53,40)),_page.bind(direction))
    arrow.accessibility_name=_tr("上一页","Previous page") if direction<0 else _tr("下一页","Next page")
    arrow.add_theme_font_override("font",FirstSheet.EN_HAND)
    arrow.add_theme_font_size_override("font_size",31)
    arrow.add_theme_constant_override("outline_size",0)
    for state in ["font_color","font_focus_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
        arrow.add_theme_color_override(state,Color("4e3c2c"))
    arrow.add_theme_color_override("font_disabled_color",Color("8e7c6366"))
    return arrow

func _war_reader(pages: Array, seen: Array) -> void:
    var object := Rect2(30, 3, 720, 397)
    var english: bool = controller.host.preferences.values.language == "en"
    if facsimile_page >= 0:
        var scroll := ScrollContainer.new()
        scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
        scroll.name = "WarFacsimileScroll"
        UI.place(scroll,area,Rect2(30,3,720,397))
        var page_art := TextureRect.new()
        page_art.name = "WarFacsimile"
        var scan := AtlasTexture.new()
        scan.atlas = load(AuthoredMail.ROOT + ("war_facsimile_%d.png" % (facsimile_page + 1)))
        scan.region = Rect2(31, 14, 831, 1235)
        scan.filter_clip = true
        page_art.texture = scan
        page_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        page_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        page_art.custom_minimum_size = Vector2(698,1037)
        page_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        scroll.add_child(page_art)
        var back := _action(area,"←",Rect2(294,411,100,50),_show_facsimile.bind(facsimile_page-1))
        back.name = "FacsimilePrevious"
        back.disabled = facsimile_page == 0
        var next := _action(area,"→",Rect2(640,411,100,50),_show_facsimile.bind(facsimile_page+1))
        next.name = "FacsimileNext"
        next.disabled = facsimile_page == 6
        _caption(area,"%d / 7" % (facsimile_page+1),Rect2(455,411,140,50),21,Color("463d37"),true)
    else:
        AuthoredMail.place(area,"war_sheet",object)
        var document := UI.body(area,str(pages[page]),Rect2(275,41,230,326),24 if english else 23)
        document.name = "CampaignDocument"
        document.add_theme_color_override("default_color",Color("342820"))
        document.add_theme_font_override("normal_font",FirstSheet.EN_HAND if english else FirstSheet.ZH_HAND)
        var prev := _action(area,"←",Rect2(294,411,100,50),_page.bind(-1))
        prev.name = "PagePrevious"
        prev.disabled = page == 0
        var next := _action(area,"→",Rect2(640,411,100,50),_page.bind(1))
        next.name = "PageNext"
        next.disabled = page == pages.size()-1
        _caption(area,"%d / %d" % [page+1,pages.size()],Rect2(455,411,140,50),21,Color("463d37"),true)
    var lens := Desk.new()
    UI.place(lens,area,Rect2(Vector2.ZERO,area.size))
    lens.configure_reader(english,object,Rect2(802,4,192,139))
    lens.tool_lifted.connect(func():sound.play("tool"))
    var label: String = controller.host._tr("看手写原件","Read the original") if facsimile_page < 0 else controller.host._tr("回到摘录","Back to excerpt")
    var toggle := _action(area,label,Rect2(792,201,216,52),_show_facsimile.bind(0 if facsimile_page<0 else -1))
    toggle.name="WarOriginalToggle"
    finish_button.disabled=seen.size()<pages.size()

func _show_facsimile(index: int) -> void:
    facsimile_page = index
    sound.play("flip")
    _build()

func _music_card() -> void:
    var role := "music_open" if unfolded_music_card else "music_folded"
    AuthoredMail.place(area,role,Rect2(74,0,465,450))
    var message: String=controller.host._tr("贺卡上没有署名，可以先带回邮局。","There’s no name on the card. I’ll take it back to the post office.")
    UI.body(area,message,Rect2(564,113,398,112),24)
    var label: String = controller.host._tr("合上贺卡","Fold the card") if unfolded_music_card else controller.host._tr("打开贺卡","Open the card")
    var button := UI.paper_action(area,label,Rect2(564,242,265,53),func():
        unfolded_music_card = not unfolded_music_card
        sound.play("flip")
        _update_card_tune()
        _build())
    button.name = "MusicCardFold"
    answer.found = true
    finish_button.text = controller.host._tr("拿起贺卡","Pick up the card")
    if card_tune == null:_update_card_tune()

func _update_card_tune() -> void:
    if card_tune != null:card_tune.kill()
    controller.music.stop()
    if not unfolded_music_card:return
    card_tune = create_tween().set_loops()
    for pitch: float in [1.0,1.25,1.5,1.125]:
        card_tune.tween_callback(func():
            controller.music.pitch_scale=pitch
            controller.music.volume_db=-18.0
            controller.music.play())
        card_tune.tween_interval(1.15 if pitch == 1.125 else 0.6)

func _exit_tree() -> void:
    if card_tune != null and is_instance_valid(controller) and is_instance_valid(controller.music):
        controller.music.stop()

func _inspection() -> void:
    var english: bool = controller.host.preferences.values.language == "en"
    var entry: Dictionary = InspectionPages.data[expected_token]
    var pages: Array = entry.pages
    page = clampi(int(answer.get("page", 0)), 0, pages.size() - 1)
    answer.page = page
    var seen: Array = answer.get("seen", [])
    answer.seen = seen
    title_label.text = _localized(step,"title") if step.has("folio") else entry.title[1 if english else 0]
    var desk := Desk.new()
    UI.place(desk, area, Rect2(Vector2.ZERO, area.size))
    var folio: String = step.get("folio","")
    var printed: Array = step.get("pages_en",step.pages) if english else step.pages
    if folio == "comparison":
        desk.configure_comparison(printed, pages, seen, english)
        desk.spread_examined.connect(func(index: int):
            if index not in seen:
                seen.append(index)
                sound.play("paper")
                _persist()
            finish_button.disabled = seen.size() < pages.size())
    else:
        var record: Dictionary = pages[page].duplicate(true)
        var prepared_pages: Array = answer.get("prepared_pages", [])
        record.prepared = page in prepared_pages
        desk.trace_prepared.connect(func():
            if page not in prepared_pages:
                prepared_pages.append(page)
                answer.prepared_pages = prepared_pages
                _persist())
        desk.handling_sound.connect(sound.play)
        record.authored_mail = AuthoredMail.inspection(expected_token, page, record.material)
        if folio == "programme":
            record.material = "programme"
            var sections:PackedStringArray = str(printed[page]).split("\n\n",true,1)
            if page==0 and sections.size()==2:
                record.header = [sections[0],sections[0]]
                record.ink = [sections[1],sections[1]]
            else:
                record.ink = [printed[page],printed[page]]
        desk.configure(record, page in seen, english)
    desk.tool_lifted.connect(func(): sound.play("tool"))
    desk.examined.connect(func():
        if page not in seen:
            seen.append(page)
        sound.play("paper")
        if expected_token == "music_home:1" and card_tune == null:
            _update_card_tune()
        _persist()
        finish_button.disabled = seen.size() < pages.size())
    if pages.size() > 1 and folio != "comparison":
        var prev := _action(area, "←", Rect2(180,411,100,50),func():_page(-1))
        prev.name = "PagePrevious"
        prev.disabled = page == 0
        var pagination := UI.label(area, "%d / %d" % [page+1,pages.size()], Rect2(295,411,140,50),21)
        pagination.add_theme_color_override("font_color",MailDesk.INK)
        pagination.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        var next := _action(area, "→", Rect2(450,411,100,50),func():_page(1))
        next.name = "PageNext"
        next.disabled = page == pages.size()-1
    if folio!="comparison":
        var edge:=Button.new()
        edge.name="ObjectEdge"
        edge.flat=true;MailDesk.bare(edge)
        edge.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
        edge.accessibility_name=_tr("翻看下一面","Turn over") if page+1<pages.size() else _tr("收起物件","Put away")
        UI.place(edge,area,Rect2(Desk.OBJECT.end-Vector2(95,57),Vector2(95,57)))
        edge.pressed.connect(func():
            if page+1<pages.size():_page(1)
            elif not finish_button.disabled:_submit())
    finish_button.text = _localized(step,"finish","Put away" if english else "收好")
    finish_button.disabled = seen.size() < pages.size()

func _page(direction:int)->void:
    answer.page=page+direction;sound.play("flip");_build()

func _choices()->void:
    finish_button.visible=false
    if expected_token=="grandmother:2":
        _first_envelope()
        return
    var with_envelope := expected_token in ["rae:1", "blank:1", "mayor:4"]
    if with_envelope:
        var role := AuthoredMail.sealed_for(event_id)
        AuthoredMail.place(area,role,Rect2(475,2,222,area.size.y-12))
    var button_width := 443.0 if with_envelope else area.size.x
    for i:int in step.options.size():
        var option:Dictionary=step.options[i]
        var button:=_action(area,_localized(option,"label"),Rect2(0,8+i*75,button_width,58),func():answer.choice=option.id;_submit())
        button.name="Choice_"+str(option.id)

func _first_envelope()->void:
    var handling:String=answer.get("handling","sealed")
    if handling in ["inside","folded"]:
        _handle_first_sheet(handling)
        return
    var seal:=preload("res://scripts/campaign/first_letter_seal.gd").new()
    seal.name="FirstLetterSeal"
    UI.place(seal,area,FirstSheet.ENVELOPE)
    seal.cue.connect(sound.play)
    _letter_loupe(FirstSheet.ENVELOPE.grow(22))
    seal.opened.connect(_save_handling.bind("inside"))
    seal.focus_mode=Control.FOCUS_ALL
    seal.accessibility_name=_tr("解开绳扣","Unwind the cord")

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
    sheet.configure(FirstSheet.Phase.INSIDE if inside else FirstSheet.Phase.FOLDED)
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

func _sequence()->void:
    if expected_token=="somewhere:1":
        _own_envelope()
        return
    var actions:Array=answer.get("actions",[])
    var role := "ordinary_closed"
    match expected_token:
        "cat_letter:4": role = "cat_closed"
        "portfolio:2", "cover_letter:3": role = "zhou_open"
    AuthoredMail.place(area,role,Rect2(200,0,630,276))
    if expected_token in ["portfolio:2","cover_letter:3"]:
        AuthoredMail.place(area,"zhou_address",Rect2(720,100,215,140))
    var labels:Array=_labels("actions")
    var description:String="" if actions.is_empty() else str(labels[actions.size()-1])+controller.host._tr(" · 已完成"," · Done")
    UI.label(area,description,Rect2(260,284,700,45),23,Color("52766b"))
    if actions.size()<step.actions.size():
        # Only the currently possible physical operation is offered.
        var next:String=str(step.actions[actions.size()])
        var button:=_action(area,str(labels[actions.size()]),Rect2(270,336,496,58),func():
            actions.append(next);answer.actions=actions;sound.play("stamp" if next.contains("邮票") or next.contains("签") else "flip");_persist();_build())
        button.name="SequenceAction"
    else:UI.label(area,controller.host._tr("已整理好","Ready to file"),Rect2(380,336,300,60),28,Color("52766b"))
    finish_button.disabled=actions.size()!=step.actions.size()

func _own_envelope()->void:
    var actions:Array=answer.get("actions",[])
    var draft:Dictionary=controller.journey.state.events.somewhere.choices.get("0",{})
    var recipients:Dictionary=controller.journey.event("somewhere").steps[0]
    var index:int=recipients.recipients.find(str(draft.get("recipient","")))
    var to:String=_recipient_label(recipients,index) if index>=0 else str(draft.get("recipient","Somewhere"))
    var center:=area.size.x*.5
    var count:=actions.size()

    if count<3:
        var note_height:float=[230.0,138.0,149.0][count]
        var note_y:float=[20.0,69.0,28.0][count]
        var note := Control.new()
        UI.place(note,area,Rect2(center-182,note_y,364,note_height))
        var paper_role := "collage_sheet" if count==0 else "collage_insert"
        AuthoredMail.place(note,paper_role,Rect2(Vector2.ZERO,note.size))
        note.name="PreparedLetter"
        if count==0:
            var excerpt:=UI.body(note,str(draft.get("text","")),Rect2(125,21,114,184),17)
            excerpt.mouse_filter=Control.MOUSE_FILTER_IGNORE
            excerpt.scroll_active=false
            var cutout := str(draft.get("cutout", ""))
            if LETTER_CUTOUTS.has(cutout):
                excerpt.size.y -= 40
                _draw_cutout(note,Rect2(203,164,42,40),cutout)
        if count==1:
            AuthoredMail.place(area,"collage_empty",Rect2(center+7,53,253,203))
        if count==2:
            var pocket := AuthoredMail.place(area,"collage_open",Rect2(center-220,42,440,246))
            pocket.name="EnvelopePocket"
            note.hide()
        var motion:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        note.position.y+=14 if count==1 else -10
        note.modulate.a=.82
        motion.tween_property(note,"position:y",note_y,.22)
        motion.parallel().tween_property(note,"modulate:a",1.0,.22)
    else:
        var envelope := AuthoredMail.place(area,"collage_closed",Rect2(center-245,4,490,253))
        envelope.name="PreparedEnvelope"
        if count==4:
            var tag:=_paper_insert(area,Rect2(center-104,257,208,52),Color("fff2d8"))
            var address:=_caption(tag,controller.host._tr("寄给 ","To ")+to,Rect2(10,0,188,52),19,Color("614d3c"),true)
            address.name="EnvelopeAddress"
            tag.modulate.a=0.0
            create_tween().tween_property(tag,"modulate:a",1.0,.22)

    finish_button.visible=count==step.actions.size()
    if count>=step.actions.size():
        finish_button.grab_focus.call_deferred()
        return
    var labels:Array=step.actions_en if controller.host.preferences.values.language=="en" else step.actions
    var caption:String=controller.host._tr("写上收件人","Write the address") if count==3 else str(labels[count])
    var button:=UI.paper_action(area,caption,Rect2(finish_button.position-area.position,finish_button.size),func():
        actions.append(step.actions[count])
        answer.actions=actions
        if not _persist():actions.pop_back();return
        sound.play("stamp" if count==2 else "flip")
        _build(),true)
    button.name="SequenceAction"
    button.grab_focus.call_deferred()

func _ordering()->void:
    var chosen:Array=answer.get("actions",[])
    var ordering:Array=[2,0,3,1]
    var labels := _labels("actions")
    for slot: int in ordering.size():
        var index: int = ordering[slot]
        var action: String = step.actions[index]
        var button := UI.paper_action(area, str(labels[index]), Rect2(16+slot*252,25,242,105), func():
            chosen.append(action)
            answer.actions = chosen
            notice.text = ""
            _persist()
            _build())
        button.name = "Order_" + str(index)
        button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        button.size = Vector2(242,105)
        button.disabled = action in chosen
    UI.label(area, _tr("点一下贴好的标签，可以把它揭下来。", "Click an attached label to lift it off."), Rect2(20,164,990,52), 21)
    for slot: int in chosen.size():
        var action: String = chosen[slot]
        var index: int = step.actions.find(action)
        if index < 0:continue
        var attached := UI.paper_action(area, str(labels[index]), Rect2(16+slot*252,226,242,100), func():
            chosen.erase(action)
            answer.actions = chosen
            notice.text = ""
            _persist()
            _build(), true)
        attached.name = "Attached_" + str(index)
        attached.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        attached.size = Vector2(242,100)
    var reset := UI.paper_action(area,_tr("重新排列","Start over"),Rect2(360,365,290,60),func():answer.actions=[];notice.text="";_persist();_build())
    reset.name = "OrderReset"
    reset.disabled = chosen.is_empty()
    finish_button.text=_tr("按这个顺序贴好","Attach in this order");finish_button.disabled=chosen.size()!=step.actions.size()

func _packing()->void:
    pieces.clear()
    if not answer.has("positions"):answer.positions={}
    UI.label(area,controller.host._tr("点选物件，再点要放的格子。也可以拖动。","Pick a piece, then click a square to place it. You can also drag."),Rect2(0,0,1000,42),21)
    var grid:=UI.panel(area,Rect2(grid_origin,Vector2(step.columns,step.rows)*cell_size),Color("dfd7bd"));grid.name="PackingBox"
    grid.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    grid.gui_input.connect(func(event: InputEvent):
        if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not selected_item.is_empty():
            grid.accept_event()
            _place_piece(Vector2i((event.position / cell_size).floor()))
    )
    if expected_token == "portfolio:1":
        AuthoredMail.place(area,"zhou_open",Rect2(815,72,200,185))
        AuthoredMail.place(area,"zhou_note",Rect2(939,177,76,98))
    for y:int in step.rows:
        for x:int in step.columns:
            var tile:=UI.panel(grid,Rect2(Vector2(x,y)*cell_size,Vector2.ONE*cell_size),Color("efe5cb"));tile.mouse_filter=MOUSE_FILTER_IGNORE
    for i:int in step.items.size():
        var item:Dictionary=step.items[i]
        var pos:Array=answer.positions.get(item.id,[-1,-1,false])
        var dimensions:=Vector2(item.h,item.w) if bool(pos[2]) else Vector2(item.w,item.h)
        var tray := [Vector2(0,65), Vector2(185,65), Vector2(0,260)]
        var at:Vector2=grid_origin+Vector2(pos[0],pos[1])*cell_size if int(pos[0])>=0 else tray[i]
        var footprint := dimensions * cell_size - Vector2.ONE * 6
        var shown_size := footprint * 0.83 if int(pos[0]) < 0 else footprint
        var piece:=UI.paper_action(area,_localized(item,"label"),Rect2(at,shown_size),func():_select_piece(item.id),selected_item==item.id)
        piece.name="Pack_"+str(item.id);piece.z_index=2
        piece.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
        piece.add_theme_font_size_override("font_size", 18 if dimensions.x < 2 else 21)
        piece.size = shown_size
        piece.set_meta("footprint", footprint)
        pieces[item.id]=piece
        piece.gui_input.connect(func(input:InputEvent):_piece_input(input,item.id))
    var rotate:=UI.paper_action(area,_tr("旋转 ↻","Rotate ↻"),Rect2(380,412,180,54),_rotate);rotate.name="PackRotate"
    var reset:=UI.paper_action(area,_tr("取出重放","Unpack"),Rect2(620,412,210,54),func():answer.positions={};notice.text="";_persist();_build());reset.name="PackReset"
    finish_button.text=_tr("装好了","Done packing")

func _select_piece(id: String) -> void:
    selected_item = id
    for key: String in pieces:
        UI.apply_stationery_action(pieces[key], key == id)

func _piece_input(input: InputEvent, id: String) -> void:
    if input is InputEventMouseButton and input.button_index == MOUSE_BUTTON_LEFT and input.pressed:
        _select_piece(id)
        drag_item = id
        drag_origin = input.position
        packing_drag_start = get_viewport().get_mouse_position()
        moving_piece = false
        pieces[id].z_index = 4
        pieces[id].accept_event()

func _input(input: InputEvent) -> void:
    if drag_item.is_empty():return
    var piece: Control = pieces[drag_item]
    if input is InputEventMouseMotion:
        moving_piece = moving_piece or input.position.distance_to(packing_drag_start) > 5.0
        if moving_piece:
            piece.size = piece.get_meta("footprint")
            piece.position = area.get_global_transform_with_canvas().affine_inverse() * input.position - drag_origin
        get_viewport().set_input_as_handled()
    elif input is InputEventMouseButton and input.button_index == MOUSE_BUTTON_LEFT and not input.pressed:
        drag_item = ""
        piece.z_index = 2
        if moving_piece:
            var local: Vector2 = area.get_global_transform_with_canvas().affine_inverse() * input.position
            if Rect2(0, 48, 370, 400).has_point(local):
                var previous: Array = answer.positions.get(selected_item, [-1, -1, false])
                _set_piece([-1, -1, previous[2]], true)
            else:
                _place_piece(Vector2i(((local - drag_origin - grid_origin) / cell_size).round()))
        get_viewport().set_input_as_handled()

func _place_piece(cell: Vector2i) -> void:
    var previous: Array = answer.positions.get(selected_item, [-1, -1, false])
    _set_piece([cell.x, cell.y, previous[2]])

func _set_piece(pos: Array, on_tray := false) -> void:
    for item: Dictionary in step.items:
        if item.id != selected_item:continue
        var error := State.packing_error(step, item, pos, answer.positions)
        if on_tray:
            error = ""
        moving_piece = false
        if error.is_empty():
            answer.positions[selected_item] = pos
            notice.text = ""
            if _persist():sound.play("snap")
        else:
            notice.text = controller.localized_error(error)
        _build()
        return

func _rotate() -> void:
    if selected_item.is_empty():
        notice.text = _tr("先挑一样东西，再转个方向。","Pick a piece to turn first.")
        return
    var pos: Array = answer.positions.get(selected_item, [-1, -1, false])
    _set_piece([pos[0], pos[1], not bool(pos[2])], int(pos[0]) < 0)

func _cooking()->void:
    var selected:Array=answer.get("ingredients",[])
    for i:int in step.ingredients.size():
        var ingredient:String=step.ingredients[i]
        var button:=UI.paper_action(area,("✓ " if ingredient in selected else "")+str(_labels("ingredients")[i]),Rect2(20+i*202,20,184,65),func():
            if ingredient in selected:selected.erase(ingredient)
            else:selected.append(ingredient)
            answer.ingredients=selected
            var was_cooking: bool = not answer.get("actions", []).is_empty()
            answer.actions=[]
            notice.text = _tr("食材换好了，重新切菜吧。", "Ingredients changed. Start chopping again.") if was_cooking else ""
            _persist();_build())
        button.name="Ingredient_"+str(i)
    var actions:Array=answer.get("actions",[])
    UI.label(area,_selected_labels("actions",actions),Rect2(80,140,920,70),27)
    if actions.size()<step.actions.size():
        var action:String=step.actions[actions.size()]
        var button:=UI.paper_action(area,str(_labels("actions")[actions.size()]),Rect2(300,270,420,74),func():notice.text="";actions.append(action);answer.actions=actions;sound.play("tool");_persist();_build())
        button.name="CookAction"
    UI.paper_action(area,_tr("重新试做","Start over"),Rect2(380,400,260,54),func():notice.text="";answer.actions=[];_persist();_build()).name="CookReset"
    finish_button.text=_tr("尝一口","Taste it");finish_button.disabled=actions.size()!=step.actions.size()

func _strikes()->void:
    var strikes:Array=answer.get("strikes",[])
    for i:int in step.sentences.size():
        var button:=UI.paper_action(area,str(_labels("sentences")[i]),Rect2(20,15+i*100,990,78),func():
            if i in strikes:strikes.erase(i)
            else:strikes.append(i)
            answer.strikes=strikes;_persist();_build())
        button.name="Sentence_"+str(i)
        if i in strikes:
            var line:=ColorRect.new();line.color=Color("685e57");line.mouse_filter=MOUSE_FILTER_IGNORE
            var font := button.get_theme_font("font")
            var width := minf(button.size.x - 32, font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x + 12)
            UI.place(line,button,Rect2((button.size.x-width)*0.5,38,width,2))
    finish_button.text=_tr("保留现在的文字","Keep this draft")

func _recipient_label(data:Dictionary,index:int)->String:
    var names:Array=data.get("recipients_en",data.recipients) if controller.host.preferences.values.language=="en" else data.recipients
    return str(names[index])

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
    return image

func _letter_cutouts(sidebar: Control, width: float) -> void:
    _caption(sidebar,_tr("贴一张剪纸","Add a paper cutout"),Rect2(18,300,width-36,36),20,Color("634f3a"))
    var chosen := str(answer.get("cutout", ""))
    var x := 18
    for id: String in LETTER_CUTOUTS:
        var name_pair: Array = LETTER_CUTOUTS[id]
        var button := UI.paper_action(sidebar, "", Rect2(x,343,82,67),func():
            answer.cutout = "" if id == str(answer.get("cutout", "")) else id
            _refresh_cutout(sidebar)
            if _persist():
                _show_draft_status(true)
                sound.play("flip"),chosen == id)
        button.name = "Cutout_" + id
        button.accessibility_name = _tr(name_pair[1],name_pair[2])
        button.tooltip_text = _tr("揭下","Lift off") if chosen == id else button.accessibility_name
        _draw_cutout(button,Rect2(8,4,66,58),id).name = "CutoutSample"
        x += 92
    _refresh_cutout(sidebar)

func _refresh_cutout(sidebar: Control) -> void:
    var chosen := str(answer.get("cutout", ""))
    var previous := area.get_node_or_null("LetterCutout")
    if previous:
        area.remove_child(previous)
        previous.queue_free()
    for id: String in LETTER_CUTOUTS:
        var control := sidebar.get_node("Cutout_" + id) as Button
        UI.apply_stationery_action(control, id == chosen)
        control.tooltip_text = _tr("揭下","Lift off") if id == chosen else control.accessibility_name
    var attached := LETTER_CUTOUTS.has(chosen)
    var paper := editor.get_theme_stylebox("normal") as StyleBoxFlat
    paper.content_margin_bottom = 92 if attached else 24
    if attached:
        _draw_cutout(area,Rect2(editor.size.x-104,editor.position.y+editor.size.y-86,82,72),chosen)

func _writing()->void:
    if is_instance_valid(draft_save):
        draft_save.stop()
        draft_save.queue_free()
    var main_width:=area.size.x-284
    var sidebar_x:=main_width+22.0
    var sidebar_width:=area.size.x-sidebar_x
    var sidebar:=_paper_insert(area,Rect2(sidebar_x,4,sidebar_width,area.size.y-8),Color("f1e3ca"))
    _caption(sidebar,controller.host._tr("收件人","To"),Rect2(18,23,sidebar_width-36,36),22,Color("634f3a")).name="RecipientCaption"
    recipient=OptionButton.new()
    recipient.name="LetterRecipient"
    UI.place(recipient,sidebar,Rect2(16,65,sidebar_width-32,50))
    UI.apply_button_style(recipient)
    UI.apply_stationery_action(recipient,false)
    var popup:=recipient.get_popup()
    popup.add_theme_stylebox_override("panel",UI.style(Color("fff5e3"),Color("d6c3a0"),10))
    popup.add_theme_font_override("font",UI.ACTION_FONT)
    popup.add_theme_color_override("font_color",UI.ACTION_INK)
    popup.add_theme_constant_override("v_separation",9)
    for i:int in step.recipients.size():
        recipient.add_item(_recipient_label(step,i))
    var previous:String=str(answer.get("recipient",step.recipients[0]))
    recipient.select(maxi(0,step.recipients.find(previous)))
    answer.recipient=step.recipients[recipient.selected]
    recipient.item_selected.connect(func(index:int):
        answer.recipient=step.recipients[index]
        sound.play("paper")
        _draft_changed())

    editor=TextEdit.new()
    editor.name="LetterText"
    editor.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
    editor.add_theme_font_override("font",UI.ACTION_FONT)
    editor.add_theme_font_size_override("font_size",26)
    editor.add_theme_color_override("font_color",Color("534739"))
    editor.add_theme_color_override("font_placeholder_color",Color("887863"))
    var stationery:=UI.style(Color("fff9eb"),Color("d9c7a7"),8)
    stationery.content_margin_left=28
    stationery.content_margin_right=28
    stationery.content_margin_top=24
    stationery.content_margin_bottom=24
    editor.add_theme_stylebox_override("normal",stationery)
    var outline:=UI.style(Color.TRANSPARENT,Color("af9e7e"),8)
    outline.draw_center=false
    editor.add_theme_stylebox_override("focus",outline)
    editor.placeholder_text=controller.host._tr("写一句也好。","A line or two will do.")
    editor.text=str(answer.get("text",""))
    UI.place(editor,area,Rect2(0,4,main_width,area.size.y-8))
    draft_save=Timer.new()
    draft_save.wait_time=.8
    draft_save.one_shot=true
    draft_save.timeout.connect(_save_draft)
    add_child(draft_save)
    editor.text_changed.connect(func():
        answer.text=editor.text
        _draft_changed())
    finish_button.disabled=editor.text.strip_edges().is_empty() or editor.text.length()>2000
    editor.grab_focus.call_deferred()
    if not editor.text.is_empty() and editor.text.length()<=2000:_show_draft_status(true)
    if controller.journey.state.evidence.has("performance"):
        _caption(sidebar,controller.host._tr("Rae 的录音","Rae’s recording"),Rect2(18,161,sidebar_width-36,40),22,Color("634f3a"))
        _add_recording(Rect2(sidebar_x+16,211,sidebar_width-32,72))
    _letter_cutouts(sidebar,sidebar_width)

func _draft_changed()->void:
    finish_button.disabled=editor.text.strip_edges().is_empty() or editor.text.length()>2000
    if editor.text.length()>2000:
        notice.text=controller.host._tr("这张信纸最多能写两千字。","This page can hold up to 2,000 characters.")
        notice.add_theme_color_override("font_color",Color("a34c48"))
    else:
        _show_draft_status(false)
    draft_save.start()

func _save_draft()->void:
    if _persist() and editor.text.length()<=2000:
        _show_draft_status(true)

func _show_draft_status(saved:bool)->void:
    notice.text=controller.host._tr("草稿已保存","Draft saved") if saved else ""
    notice.add_theme_color_override("font_color",Color("65725b"))

func _add_recording(rect:Rect2)->void:
    recording=StoryRecording.new()
    recording.name="StoryRecording"
    UI.place(recording,area,rect)
    recording.configure(sound,controller.host.preferences.values.language)

func _listening()->void:
    var inset:=_paper_insert(area,Rect2(0,10,area.size.x,area.size.y-22),Color("f0e1c6"))
    var player_art:=UI.texture(inset,"res://assets/authoring/quickbar_20261106/recorder.png",Rect2(24,22,144,124))
    player_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    UI.label(inset,controller.host._tr("Rae 留给 Anne 的一份","A copy for Anne, from Rae"),Rect2(184,27,inset.size.x-205,40),24,Color("634f3a"))
    UI.label(inset,controller.host._tr("吉他演奏","Guitar recording"),Rect2(184,77,inset.size.x-205,33),20,Color("74634d"))
    _add_recording(Rect2(184,131,inset.size.x-206,72))
    answer.kept=true
    finish_button.text=controller.host._tr("收进本子","Keep the recording")

func _persist()->bool:
    var success:bool=controller.journey.remember(event_id,"answer",answer)
    if not success:
        notice.text=controller.localized_error(controller.journey.last_error)
        notice.add_theme_color_override("font_color",Color("a34c48"))
    return success

func checkpoint_for_quit()->bool:return kept_letter or _persist()
func request_close()->void:
    if locked:return
    if not checkpoint_for_quit():return
    locked=true
    if is_instance_valid(recording):await recording.silence()
    if controller.host.modal==self:controller.host._close(true)

func _submit()->void:
    if locked:return
    if kept_letter:request_close();return
    locked=true
    if is_instance_valid(recording):await recording.silence()
    if is_instance_valid(draft_save):draft_save.stop()
    var error:String=controller.complete(expected_token,answer,str(step.place))
    if not error.is_empty():
        if State.DELIVERY_MILESTONES.has(expected_token) and error==controller.journey.last_error:
            notice.text=controller.host._tr("签收还没有保存，请再试一次。","The acknowledgement wasn't saved. Please try again.")
        else:
            notice.text = _localized(step,"retry",controller.localized_error(error)) if error==step.get("retry","") else controller.localized_error(error)
        locked = false
