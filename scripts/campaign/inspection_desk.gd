extends Control
## The physical inspection page is shared by every five-day observation.
signal spread_examined(index: int)
signal reading_row(index: int)
var pickup_rows:Array=[]
signal pencil_mode_changed(enabled:bool)
signal pencil_changed
signal examined
signal search_stalled
signal tool_lifted
signal trace_prepared
signal handling_sound(kind: String)
const Trace = preload("res://scripts/campaign/envelope_trace.gd")
var trace: Trace
const Concert=preload("res://scripts/campaign/concert_impressions.gd")
var concert:Concert
var inspecting_evidence:=false

const MailDesk=preload("res://scripts/campaign/daily_mail_desk.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
const Loupe = preload("res://scripts/ui/inspection_loupe.gd")
const Art = preload("res://scripts/campaign/campaign_art.gd")
const Seal = preload("res://scripts/campaign/first_letter_seal.gd")
const Cast = preload("res://scripts/rebuild/supplied_character_art.gd")
const AuthoredMail = preload("res://scripts/campaign/authored_mail.gd")
const ENVELOPE = preload("res://assets/ui/inspection/envelope.png")
const EVIDENCE = {
    "paw_seal": [preload("res://assets/ui/inspection/paw_seal.png"), Rect2(290,113,145,125), Rect2(92,28,49,54)],
    "parcel_dent": [preload("res://assets/ui/inspection/parcel_dent.png"), Rect2(137,26,454,300), Rect2(43,213,94,76)],
    "bent_case": [preload("res://assets/ui/inspection/bent_case.png"), Rect2(246,18,240,327), Rect2(181,12,50,61)],
}
const OBJECT = Rect2(22, 15, 730, 365)
const LETTER_BOX:=Rect2(15,0,688,359)
const TRAY = Rect2(Vector2(800, 0), Loupe.DESK_SIZE)
const INSPECTION = Rect2(0, 0, 777, 395)
const INK = Color("453d37")

var inspect_rect:Rect2=INSPECTION
var tray_rect:Rect2=TRAY
var move_rect:=INSPECTION.merge(TRAY)
var key_rect:Rect2=OBJECT
var lens: Control
var dock: LoupeButton
var transcription:RichTextLabel
var tool_directions := ""
var loupe_hint:Tween
var lifted_once:=false
var lift_preview:=0.0:
    set(value):
        lift_preview=value
        if is_instance_valid(dock):
            dock.pivot_offset=dock.size*Vector2(.89,.89)
            dock.rotation=.025*value
        queue_redraw()
var mark := Rect2()
var raised_print := Rect2()
var round_impression := false
var finding := ""
var found := false
var carrying := false
var pointer_down := false
var grip_offset := Vector2.ZERO
var left_tray := false
var regripped := false
var press_point := Vector2.ZERO
var english := false
var spread: Array[Dictionary] = []
var other_rows: Array[Dictionary] = []
var reference: Array = []
var showing_reference := false
var reference_paper: Control
var comparison_tab:Button
var steady_origin := Vector2.ZERO
var waiting_for_aim := false
var first_miss := Vector2.INF
var search_prompted := false
const STEADY_TIME := .42
# A deliberate tap is a shortcut on actual readable ink. The wider hover
# affordance is only for picking up the lens, never for discovering a clue.
var tap_origin := Vector2.ZERO
var tap_detail := -1
var on_echo_leaf := false
var steady_target := -1
var steady_reported := false
var steady_seconds := 0.0
var last_comparison := ""
var reserve_docket:=false
var ledger_margin: Label
var ledger_hits:Array[Button]=[]
var crossed_rows:Array=[]
var pencil_tag:Button
var pencilling:=false
var search_regions:Array[Rect2]=[]
var read_spots:Array=[]
var tool_tag:Button
var pencil_marks:Control

func configure(record: Dictionary, observed: bool, en: bool) -> void:
    english = en
    found = observed
    finding = record.note[1 if en else 0]
    mouse_filter = MOUSE_FILTER_IGNORE
    reference = record.get("reference", [])
    reserve_docket=record.get("direct_lookup",false)
    crossed_rows=_row_indices(record.get("pencil_rows",[]),record.get("rows",[]).size())
    _paper(record)
    _add_tool()
    var card:=find_child("Authored_music_open",true,false) as Control
    if card!=null and not on_echo_leaf:lens.focus_on_print(card)
    inspecting_evidence=true
    if not reference.is_empty():
        reference_paper = UI.paper_leaf(self,Rect2(-252,47,254,348))
        reference_paper.name = "OpenReferenceSlip"
        var slip_title := UI.label(reference_paper, reference[int(en)], Rect2(21,19,213,46),20,INK)
        slip_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        var slip_ink := UI.body(reference_paper,reference[3 if en else 2],Rect2(18,65,218,269),22)
        slip_ink.name="ClaimText"
        slip_ink.add_theme_font_override("normal_font",Trace.HAND)
        reference_paper.hide()
        comparison_tab = UI.paper_action(self, reference[1 if en else 0], Rect2(),func():
            showing_reference = not showing_reference
            reference_paper.visible = showing_reference
            handling_sound.emit("flip"))
        UI.fit_action(comparison_tab,22)
        comparison_tab.name = "ComparisonSlip"
        comparison_tab.accessibility_name = "Compare with the register" if en else "与登记簿核对"
    read_spots=_row_indices(record.get("trace_marks",[]),spread.size())
    _mount_search()
    _refresh_note()

func _print_stock(page:Control,index:int)->void:
    var rect:=Rect2(Vector2.ZERO,page.size)
    page.draw_rect(Rect2(Vector2(4,5),rect.size),Color("44220f37"))
    page.draw_rect(rect,Color("fff3d5") if index==0 else Color("efdfbf"))
    preload("res://scripts/ui/paper_fibre.gd").rect(page,rect)
    page.draw_line(Vector2(27,44),Vector2(rect.end.x-27,44),Color("785a4769"),1.5)
    if index==0:
        page.draw_line(Vector2(22,8),Vector2(22,rect.end.y-9),Color("ab665d60"),1.5)
    else:
        page.draw_line(Vector2(27,40),Vector2(rect.end.x-27,40),Color("785a474d"),1.0)

func configure_comparison(texts: Array, records: Array, seen: Array, en: bool) -> void:
    english = en
    mouse_filter = MOUSE_FILTER_IGNORE
    var titles := ["Original draft","In print"] if en else ["未刊出的原稿","刊出的文字"]
    for i in 2:
        var paper:=Control.new()
        var extent:=Vector2(725,([236,202] if en else [186,165])[i])
        var top:=(-42 if en else 0) if i==0 else (211 if en else 206)
        UI.place(paper,self,Rect2(Vector2(16+18*i,top),extent))
        paper.mouse_filter=MOUSE_FILTER_IGNORE
        paper.draw.connect(_print_stock.bind(paper,i))
        var title := Label.new()
        title.name = "ComparisonHeading"
        title.text = titles[i]
        title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        title.mouse_filter = MOUSE_FILTER_IGNORE
        title.add_theme_font_size_override("font_size",22)
        title.add_theme_font_override("font",UI.ACTION_FONT)
        title.add_theme_color_override("font_color",INK)
        UI.place(title,paper,Rect2(33,6,638,39))
        var ink := UI.body(paper,str(texts[i]),Rect2(34,51,655,extent.y-58),22 if en else 25)
        ink.name = "ComparisonText"+str(i)
        ink.scroll_active = false
        ink.add_theme_constant_override("line_separation",2)
        # This is printed ink. Pass clicks through to the same lens pickup as
        # the rest of the sheet, including the first line on either side.
        ink.selection_enabled = false
        ink.mouse_filter = MOUSE_FILTER_IGNORE
        # Only actual lines of type are evidence, not the empty half of a page.
        var height:=ink.get_content_height()
        if height>0:ink.size.y=minf(ink.size.y,height)
        var region := Rect2(paper.position + ink.position, ink.size)
        inspect_rect=inspect_rect.merge(region)
        var quotes:Array=records[i].get("pencil_quotes",[])
        spread.append({"rect":region,"note":records[i].note[int(en)],"ink":ink,"quotes":quotes})
        if i in seen:_underline_passage(i)
    _add_tool()
    inspecting_evidence=true
    if not seen.is_empty():
        found = true
        finding = spread[clampi(int(seen.back()),0,1)].note
    read_spots=_row_indices(seen,spread.size())
    _mount_search()
    _refresh_note()

# Keep both original passages. Mark only the copy the player just read.
# Quotes come from the authorised text, without interpreting it as markup.
func _underline_passage(index:int)->void:
    var part:=spread[index]
    if not part.has("ink"):return
    var ink:RichTextLabel=part.ink
    var passage:=ink.get_parsed_text()
    var cursor:=0
    ink.clear()
    for pair:Array in part.quotes:
        var quote:=str(pair[int(english)])
        var at:=passage.find(quote,cursor)
        if at<0 or quote.is_empty():continue
        ink.add_text(passage.substr(cursor,at-cursor))
        ink.push_color(Color("28564c"))
        ink.push_underline()
        ink.add_text(quote)
        ink.pop()
        ink.pop()
        cursor=at+quote.length()
    ink.add_text(passage.substr(cursor))

func configure_reader(en:bool, paper_bounds:Rect2=INSPECTION, tool_bounds:Rect2=TRAY)->void:
    inspect_rect=paper_bounds
    tray_rect=tool_bounds
    if paper_bounds!=INSPECTION:
        key_rect=paper_bounds
        move_rect=paper_bounds.merge(tool_bounds)
    english = en
    mouse_filter = MOUSE_FILTER_IGNORE
    _add_tool()

func align_to_counter(counter:Control) -> void:
    var to_local_desk:=get_global_transform().affine_inverse()*counter.get_global_transform()
    tray_rect=to_local_desk*MailDesk.LOUPE_REST
    dock.position=tray_rect.position
    dock.size=tray_rect.size
    lens.size=tray_rect.size
    if is_instance_valid(tool_tag):_position_tool_tag()
    move_rect=inspect_rect.merge(tray_rect)
    queue_redraw()

class LoupeButton extends TextureButton:
    var outline:=Loupe.silhouette()
    func _has_point(point:Vector2)->bool:
        if size.x<=0 or size.y<=0:return false
        var uv:=point/size
        if Geometry2D.is_point_in_polygon(uv,outline):return true
        # Allow the thumb to sit just outside the narrow wooden grip. Keep
        # the clear corners of the frame free for the paper beneath it.
        return uv.distance_to(Geometry2D.get_closest_point_to_segment(uv,Vector2(.65,.67),Vector2(.92,.93)))<=.096

func _add_tool() -> void:
    dock = LoupeButton.new()
    dock.name = "LoupeDock"
    dock.texture_normal = Loupe.FRAME
    dock.ignore_texture_size = true
    dock.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    dock.texture_filter = TEXTURE_FILTER_LINEAR
    dock.focus_mode = FOCUS_ALL
    dock.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    dock.accessibility_name = "Magnifier" if english else "放大镜"
    dock.accessibility_description = "L to take or return the lens. Arrow keys to move, Enter to examine." if english else "按 L 拿起或放回放大镜。方向键移动，回车观察。"
    tool_directions=dock.accessibility_description
    UI.place(dock, self, tray_rect)
    dock.gui_input.connect(_dock_input)
    dock.mouse_entered.connect(_invite_loupe)
    dock.focus_entered.connect(_invite_loupe)
    # Readers can still pick up the glass. Only an unexamined sheet
    # calls attention to it on its own, once the sheet has settled.
    loupe_hint=create_tween()
    loupe_hint.tween_interval(2.4)
    loupe_hint.tween_callback(func():
        if inspecting_evidence and not found and read_spots.is_empty() and not pencilling:
            _invite_loupe())
    dock.focus_entered.connect(func():dock.self_modulate=Color(1.12,1.12,1.12))
    dock.focus_exited.connect(func():dock.self_modulate=Color.WHITE)
    lens = Loupe.new()
    lens.name = "InspectionLoupe"
    lens.visible = false
    UI.place(lens, self, Rect2(Vector2.ZERO, tray_rect.size))
    set_process_input(false)

# JSON numbers can reload as floats. Normalise saved row indices before toggling.
static func _row_indices(saved:Variant,count:int)->Array[int]:
    var indices:Array[int]=[]
    if saved is Array:
        for value:Variant in saved:
            if (value is int or value is float) and int(value)==value:
                var index:=int(value)
                if index>=0 and index<count and index not in indices:indices.append(index)
    return indices

func _mount_search()->void:
    if spread.is_empty():
        if mark.has_area():search_regions.append(mark)
        if raised_print.has_area():search_regions.append(raised_print)
    else:
        for part:Dictionary in spread:search_regions.append(part.rect)
    for row:Dictionary in other_rows:search_regions.append(row.rect)
    if not spread.is_empty() and not spread[0].has("ink"):
        pencil_marks=Control.new()
        pencil_marks.name="ReadPassages"
        pencil_marks.mouse_filter=MOUSE_FILTER_IGNORE
        add_child(pencil_marks)
        move_child(pencil_marks,lens.get_index())
        pencil_marks.draw.connect(func():
            for index:Variant in read_spots:
                if int(index)<0 or int(index)>=spread.size():continue
                var rect:Rect2=spread[int(index)].rect
                var end:=rect.end-Vector2(3,2)
                pencil_marks.draw_line(end-Vector2(22,0),end,Color("426756"),3,true))
    # Use the same ink rectangles for a mouse, a fingertip and the glass.
    # Place these below the real paper controls so a flap or register entry
    # still handles its own click.
    for region in search_regions:
        var area:=region.grow(12.0).intersection(inspect_rect)
        if not area.has_area():continue
        var touch:=Button.new()
        touch.name="InspectPrintedDetail"
        MailDesk.bare(touch)
        touch.focus_mode=FOCUS_NONE
        touch.mouse_default_cursor_shape=CURSOR_HELP
        touch.accessibility_name="Examine this print" if english else "细看这处笔迹"
        UI.place(touch,self,area)
        move_child(touch,0)
        touch.gui_input.connect(func(event:InputEvent):
            if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and not carrying and not pencilling:
                var local_point:Vector2=touch.position+event.position
                read_print_at(local_point)
                pointer_down=false
                if pickup_rows.is_empty() and ledger_hits.is_empty():
                    tap_origin=local_point
                    tap_detail=_readable_detail(local_point)
                touch.accept_event())
        var light:=func(active:bool):
            if is_instance_valid(dock) and not lens.visible:
                dock.self_modulate=Color(1.14,1.10,1.03) if active else Color.WHITE
        touch.mouse_entered.connect(light.bind(true))
        touch.mouse_exited.connect(light.bind(false))
    tool_tag=UI.paper_action(self,"",Rect2(),_toggle_tool)
    tool_tag.name="MagnifierRestTag"
    UI.fit_action(tool_tag,22)
    if not ledger_hits.is_empty():
        pencil_tag=UI.paper_action(self,"",Rect2(),_toggle_pencil)
        pencil_tag.name="LedgerPencil"
        UI.fit_action(pencil_tag,22)
        _pencil_state()
    _position_tool_tag()
    _update_tool_tag()
    tool_tag.accessibility_description="Tap a detail or hold the lens over it." if english else "点一下痕迹，或把放大镜停在上面。"
    dock.mouse_entered.connect(func():dock.self_modulate=Color(1.12,1.10,1.02))
    dock.mouse_exited.connect(func():dock.self_modulate=Color.WHITE)

func _position_tool_tag()->void:
    # The tab stays on the wood immediately under the resting tool.
    tool_tag.position=tray_rect.position+Vector2(0,tray_rect.size.y+3)
    # Leave the filing choices a full column beside the returned letter.
    # Reserve it before the last clue is found so no controls jump on reveal.
    if reserve_docket:tool_tag.position.x=1044
    tool_tag.size=Vector2(tray_rect.size.x,42)
    if is_instance_valid(pencil_tag):
        pencil_tag.size=tool_tag.size
        pencil_tag.position=tool_tag.position+Vector2(0,49)
    if is_instance_valid(comparison_tab):
        comparison_tab.size=tool_tag.size
        comparison_tab.position=tool_tag.position+Vector2(0,98 if is_instance_valid(pencil_tag) else 49)

func _update_tool_tag()->void:
    if not is_instance_valid(tool_tag):return
    if lens.visible:tool_tag.text="Put back  ·  L" if english else "放回放大镜  ·  L"
    else:tool_tag.text="Use lens  ·  L" if english else "拿起放大镜  ·  L"

func _toggle_pencil()->void:
    _return_lens()
    pencilling=not pencilling
    set_process_input(pencilling)
    _pencil_state()
    if pencilling:ledger_hits.front().grab_focus()
    else:pencil_tag.grab_focus()

func _pencil_state()->void:
    pencil_mode_changed.emit(pencilling)
    pencil_tag.text=("Put pencil back" if english else "放回铅笔") if pencilling else ("Mark a row" if english else "铅笔排除")
    pencil_tag.accessibility_description="Mark or unmark a possible match." if english else "点一行做排除记号，再点一次擦除。"
    for i in ledger_hits.size():
        var hit:=ledger_hits[i]
        hit.mouse_filter=MOUSE_FILTER_STOP if pencilling else MOUSE_FILTER_IGNORE
        hit.focus_mode=FOCUS_ALL if pencilling else FOCUS_NONE
        hit.queue_redraw()

func _toggle_tool()->void:
    if pencilling:
        pencilling=false
        _pencil_state()
    if lens.visible:_return_lens()
    else:
        dock.grab_focus()
        _carry(inspect_rect.get_center(),true)
    _update_tool_tag()

func _unhandled_key_input(event:InputEvent)->void:
    if not is_instance_valid(dock) or not is_visible_in_tree():return
    if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_L:
        _toggle_tool()
        get_viewport().set_input_as_handled()

func _nearby_ink(point:Vector2)->void:
    if concert!=null and not concert.prepared:return
    var closest:=Vector2.ZERO
    var reach:=minf(lens.size.x,lens.size.y)*.60
    var distance:=reach
    if inspect_rect.grow(10).has_point(point):
        for i in search_regions.size():
            if i<spread.size() and i in read_spots:continue
            if spread.is_empty() and found and (search_regions[i]==mark or search_regions[i]==raised_print):continue
            var region:=search_regions[i]
            var direction:=point.clamp(region.position,region.end)-point
            if round_impression and region==raised_print:
                var centre:=region.get_center()
                direction=centre+(point-centre).limit_length(region.size.x*.5)-point
            if direction.length()<distance:
                closest=direction
                distance=direction.length()
    lens.set_search_feedback(closest.normalized(),0.0 if closest.is_zero_approx() else 1.0-distance/reach)

func _paper(record: Dictionary) -> void:
    var sheet := Control.new()
    UI.place(sheet, self, OBJECT)
    sheet.mouse_filter = MOUSE_FILTER_IGNORE
    var kind: String = record.get("material", "slip")
    var authored: String = record.get("authored_mail", "")
    if record.get("concert",false):
        concert=Concert.new()
        UI.place(concert,sheet,Rect2(Vector2.ZERO,sheet.size))
        mark=concert.configure(record,english,found)
        mark.position+=OBJECT.position
        concert.moved.connect(func(cue:String):handling_sound.emit(cue))
        concert.joined.connect(func():
            dock.grab_focus()
            # The join exposes the whole imprint or the signed request.
            # The glass remains for a closer look, never a second gate.
            found=true
            _refresh_note()
            examined.emit())
        _detail_target()
        return
    if record.has("inside_sheet"):
        _opened_insert(sheet,record)
        return
    if not authored.is_empty():
        _authored_paper(sheet, record, authored)
    elif kind == "string":
        _image(sheet, Art.texture("grandmother_closed"), Rect2(0,0,730,365), Seal.CLOSED_IMAGE, true)
    elif kind == "kraft":
        _image(sheet, Art.texture("grandmother_opened"), Rect2(65,0,594,362), Rect2(235,320,1030,595))
    elif kind == "envelope":
        # Use the same painted stock as the other town letters.
        UI.paper_leaf(sheet, Rect2(0,0,730,365), Color("f5e9d5"))
        _image(sheet, ENVELOPE, Rect2(622,22,83,91), Rect2(1409,100,179,202))
    elif record.get("direct_lookup", false):
        var envelope := AuthoredMail.place(sheet, "cici_closed", Rect2(0,75,280,200))
        var marks := Trace.new()
        UI.place(marks, sheet, Rect2(55,105,185,105))
        marks.configure("returned", true, envelope, english)
        marks.name = "ReturnedEnvelopeInk"
        if record.get("has_forepaw",false):
            # Pull yesterday's actual signature back out with the book.
            var stub:=UI.paper_leaf(sheet,Rect2(32,265,216,82))
            stub.rotation=-.04
            var receipt:=UI.label(stub,"07",Rect2(35,16,59,46),31,INK)
            receipt.add_theme_font_override("font",Trace.HAND)
            var print_node:=preload("res://scripts/campaign/delivery_receipt.gd").paw_art(stub,Rect2(110,10,70,60))
            print_node.name="YesterdayForepaw"
        _image(sheet, UI.NOTEBOOK_PAPER, Rect2(274,13,454,337), UI.NOTEBOOK_GRAIN)
    elif kind != "object":
        UI.paper_leaf(sheet,Rect2(8,0,714,365),Color("f3deba") if kind=="programme" else UI.STOCK_TINT)
    var side := 66.0 if kind != "kraft" else 112.0
    if record.get("direct_lookup", false): side = 300.0
    if kind == "portrait":
        var pic := _image(sheet, Cast.chibi_texture("南星"), Rect2(25,15,290,331), Rect2(), true)
        pic.name = "MayorPhotograph"
        side = 330.0
    if not authored.is_empty():
        pass
    elif record.has("detail"):
        var specimen: Array = EVIDENCE[record.detail]
        var object_box: Rect2 = specimen[1]
        var detail_box: Rect2 = specimen[2]
        var object := _image(sheet, specimen[0], object_box)
        if record.detail=="bent_case":
            object.material=ShaderMaterial.new()
            object.material.shader=preload("res://scripts/campaign/crescent_case.gdshader")
        object.name = "EvidenceObject"
        object.accessibility_description = record.ink[1 if english else 0]
        mark = Rect2(OBJECT.position + object_box.position + detail_box.position, detail_box.size)
        if kind == "envelope":
            UI.label(sheet, record.header[1 if english else 0], Rect2(side,52,550,48),20,INK)
    elif kind == "string":
        # Button and string on the user's closed envelope; no new seal overlaid.
        mark = Rect2(OBJECT.position + Vector2(323,105), Vector2(136,104))
    elif kind == "paw_stub":
        var title := UI.label(sheet,record.header[int(english)],Rect2(59,39,620,54),27,Color("405c56"))
        UI.contain_caption(title)
        title.size=Vector2(620,54)
        title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        for y:float in [105.0,294.0]:
            var rule:=ColorRect.new()
            rule.color=Color("bba993")
            rule.mouse_filter=MOUSE_FILTER_IGNORE
            UI.place(rule,sheet,Rect2(59,y,603,2))
        var words:=UI.body(sheet,record.ink[int(english)],Rect2(59,146,380,125),26)
        words.name="DocumentInk"
        words.mouse_filter=MOUSE_FILTER_IGNORE
        words.scroll_active=false
        var print_box:=Rect2(482,134,141,120)
        var paw:=preload("res://scripts/campaign/delivery_receipt.gd").paw_art(sheet,print_box)
        paw.name="ForepawSignature"
        # The recipient's name and paw print both identify the same signer.
        var name_ink:String="Star South" if english else "南星"
        var prefix:String=words.text.get_slice("\n",0).get_slice(name_ink,0)
        var face:=words.get_theme_font("normal_font")
        var pixels:=words.get_theme_font_size("normal_font_size")
        var offset:=face.get_string_size(prefix,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
        var extent:=face.get_string_size(name_ink,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels)
        raised_print=Rect2(OBJECT.position+words.position+Vector2(offset,0),extent).grow(6)
        mark=Rect2(OBJECT.position+print_box.position-Vector2(11,16),print_box.size+Vector2(22,24))
    else:
        var heading := UI.label(sheet, record.header[1 if english else 0], Rect2(side,40 if kind=="programme" else 52,580,74 if kind=="programme" else 64), 24 if kind=="programme" else 20, Color("71675c"))
        heading.vertical_alignment = VERTICAL_ALIGNMENT_TOP
        # The bookshop copy already lies open. Carry the shop stamp across
        # to the later register without adding a search or a film here.
        if kind=="programme" and not record.get("transcript",false):
            _show_stamp(sheet,Vector2(585,78),43)
        if record.get("direct_lookup",false):
            heading.position.y=31
            heading.size=Vector2(407,39)
            heading.add_theme_color_override("font_color",INK)
        if record.get("at_shelf",false):
            heading.name="ClaimGoal"
            # Wrapping at the initial zero-width gives the label a column's
            # minimum height until layout settles. Keep this line independent.
            heading.autowrap_mode=TextServer.AUTOWRAP_OFF
            heading.add_theme_color_override("font_color",Color("325d55"))
            heading.add_theme_font_size_override("font_size",25 if english else 29)
            heading.position=Vector2(55,30)
            heading.size=Vector2(489,47)
        if record.has("rows"):
            _ledger(sheet, record)
        else:
            var width := 330.0 if kind == "portrait" else 550.0
            var ink: String = record.ink[1 if english else 0]
            var transcript:bool=record.get("transcript",false)
            var box := Rect2(side,149,width,178)
            if transcript:
                # The second sheet has only one heading line. Keep all of Maya's
                # words on the paper, including the reason cut from the article.
                heading.position=Vector2(52,29)
                heading.size.y=47
                box=Rect2(52,83,621,254)
            var lines := UI.body(sheet, ink, box, 24 if transcript and english else 26)
            if transcript:lines.add_theme_constant_override("line_separation",3)
            lines.name = "DocumentInk"
            lines.scroll_active = false
            lines.mouse_filter = MOUSE_FILTER_IGNORE
            lines.add_theme_color_override("default_color", INK)
            var measured := lines.get_theme_font("normal_font").get_multiline_string_size(ink,
                    HORIZONTAL_ALIGNMENT_LEFT, box.size.x, lines.get_theme_font_size("normal_font_size"))
            var footprint := Vector2(minf(box.size.x, measured.x + 14), minf(box.size.y, measured.y + 18))
            if transcript:footprint.y=minf(box.size.y,lines.get_content_height()+8)
            mark = Rect2(OBJECT.position + lines.position + Vector2(-5, -5), footprint)
    _detail_target()

func _detail_target()->void:
    var detail := Control.new()
    detail.name = "InspectMark"
    detail.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(detail, self, mark)

func _opened_insert(surface: Control, record: Dictionary) -> void:
    var english_index := int(english)
    var torn:bool=record.get("inside_writer","")=="food_application"
    var paper:=AuthoredMail.place_reading_sheet(surface,record.inside_sheet,Rect2(4,-82,714,469),
        record.get("inside_tint",Color.WHITE),true,torn)
    var marks:=paper
    if torn:
        # The separate enclosed manuscript stays intact. Both tracks on the
        # application survive to the left of the missing corner.
        marks.size.x*=.49
        var address:=Label.new()
        address.name="TornAddress"
        address.text="Deliver to" if english else "收件地址在"
        address.add_theme_font_size_override("font_size",30)
        address.add_theme_color_override("font_color",INK)
        address.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
        address.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        address.add_theme_font_override("font",preload("res://assets/fonts/Caveat.ttf") if english else preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf"))
        address.mouse_filter=MOUSE_FILTER_IGNORE
        UI.place(address,surface,Rect2(paper.position+paper.size*Vector2(.36,.79),paper.size*Vector2(.36,.12)))
        raised_print=Rect2(OBJECT.position+paper.position+paper.size*Vector2(.035,.81),paper.size*Vector2(.67,.14))
    preload("res://scripts/campaign/letter_ink.gd").margin_art(surface,marks,record.get("inside_writer",""),0)
    var heading_box:=Rect2(paper.position+Vector2(45,30),Vector2(paper.size.x-90,50))
    var title := UI.label(surface,record.header[english_index],heading_box,28,INK)
    title.name = "OpenedLetterHeading"
    var body_box:=paper.grow_individual(-45,-94,-45,-30)
    if torn:body_box.size.y=paper.size.y*.78-94
    var words := UI.body(surface,record.ink[english_index],body_box,26)
    words.name = "DocumentInk"
    words.add_theme_constant_override("line_separation",3)
    words.add_theme_font_override("normal_font",preload("res://assets/fonts/Caveat.ttf") if english else preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf"))
    words.add_theme_color_override("default_color",INK)
    words.scroll_active = false
    words.mouse_filter = MOUSE_FILTER_IGNORE
    if torn:
        words.selection_enabled=false
        words.focus_mode=FOCUS_NONE
        words.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
        words.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    # The same stock bounds drive the text, glass and keyboard reach.
    var printed:=Rect2(OBJECT.position+paper.position,paper.size)
    inspect_rect=inspect_rect.merge(printed)
    key_rect=key_rect.merge(printed)
    move_rect=move_rect.merge(printed)
    mark = Rect2(OBJECT.position+body_box.position,body_box.size)
    if torn:mark.size.y=paper.size.y*.70-94
    var target := Control.new()
    target.name = "InspectMark"
    target.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(target,self,mark)

func _draw_cancellation(stamp:Control)->void:
    var ink:=Color("482b24cd")
    var center:=Vector2(138,38)
    stamp.draw_arc(center,34,-.15,5.98,46,ink,2.4,true)
    stamp.draw_arc(center,29,.16,TAU,40,ink,1.5,true)
    for y:float in [24.0,51.0]:
        stamp.draw_line(Vector2(111,y),Vector2(164,y),ink,1.6,true)
    for y:float in [12.0,18.0]:
        stamp.draw_polyline(PackedVector2Array([Vector2(4,y),Vector2(27,y-4),Vector2(60,y+1),Vector2(84,y-3),Vector2(108,y)]),ink,2,true)

# The programme and index carry the same impression as the photo. Inspecting
# either the stamp or the wording records the same observation once.
func _show_stamp(stock:Control,at:Vector2,radius:float)->void:
    Concert.stamp(stock,at,Concert.EVENING,0,radius)
    var centre:=get_global_transform().affine_inverse()*(stock.get_global_transform()*at)
    var extent:=Vector2.ONE*(radius+2.0)
    raised_print=Rect2(centre-extent,extent*2.0)
    round_impression=true

func _on_print(point:Vector2)->bool:
    if mark.has_point(point):return true
    if round_impression:
        return point.distance_to(raised_print.get_center())<=raised_print.size.x*.5
    return raised_print.has_point(point)

# These are ruled entries. Establish their width before setting text so a
# first-frame autowrap at zero width cannot displace the lens target.
func _archive_ink(parent:Control,words:String,box:Rect2,px:int,tint:Color,handwritten:=false)->Label:
    var label:=UI.label(parent,"",box,px,tint)
    label.autowrap_mode=TextServer.AUTOWRAP_OFF
    if handwritten:label.add_theme_font_override("font",Trace.HAND)
    label.clip_text=true
    label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    label.text=words
    label.size=box.size
    return label

# The folded sheet is back in its envelope. Read the two actual
# witnesses on the counter, keeping the show title in sight on both sides.
func _listening_archive(sheet:Control,record:Dictionary,ink:String)->void:
    var lines:=ink.split("\n")
    var first:=UI.paper_leaf(sheet,Rect2(28,45,331,247),Color("fff4d8"))
    first.name="GrandmaNote"
    first.rotation=-.043
    _archive_ink(first,"Grandma’s notebook" if english else "外婆的手记",Rect2(30,32,284,40),21,Color("74402d"))
    var words:String=record.notebook_line
    _archive_ink(first,words.replace(", ",",\n"),Rect2(32,98,283,94),25 if english else 29,INK,true)
    var slip:=UI.paper_leaf(sheet,Rect2(378,58,341,233),Color("f4e2bd"))
    slip.name="RaeIndex"
    var title:String="Concert index" if english else "演出索引"
    _archive_ink(slip,title,Rect2(25,19,296,48),18 if english else 23,Color("72402e"),true)
    for y:float in [69.0,75.0,191.0]:
        var rule:=ColorRect.new()
        rule.color=Color("8d695580")
        rule.mouse_filter=MOUSE_FILTER_IGNORE
        UI.place(rule,slip,Rect2(26,y,288,1.6))
    var show:String=lines[1].split(" · ")[0].split("　")[0]
    var focus:=_archive_ink(slip,show.replace(" · ","\n"),Rect2(26,79,292,64),22 if english else 26,Color("254d47"),english)
    _show_stamp(slip,Vector2(274,156),26)
    focus.name="DocumentInk"
    var font:=focus.get_theme_font("font")
    var px:=focus.get_theme_font_size("font_size")
    var width:=font.get_string_size(focus.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
    mark=Rect2(OBJECT.position+slip.position+focus.position,Vector2(clampf(width+10,90,focus.size.x),focus.size.y))

func _authored_paper(sheet: Control, record: Dictionary, role: String) -> void:
    var kind: String = record.get("trace","")
    var ink:String=record.ink[1 if english else 0]
    if record.has("listening_log"):
        _listening_archive(sheet,record,ink)
        return
    if role in ["music_open","music_folded"]:
        var opened := role=="music_open"
        # Grow upwards, preserving the clearance above the hinge tab.
        var card := AuthoredMail.place_music_card(sheet,opened,Rect2(-15,-109,744,494))
        var origin:=OBJECT.position+card.position
        var unit:float=card.closed_bounds().size.x
        card.accessibility_description=record.header[int(english)]+" "+ink
        card.set_meta("observed_surface",true)
        if record.get("animate_hinge",false):
            card.opening=0.0 if opened else 1.0
            card.set_open(opened,true)
        # Examine the lifted figures or the painted cover with the same loupe.
        var centre:=origin+card.size*Vector2(.515,.524)
        var extent:=Vector2(.88,.58)*unit
        mark=Rect2(centre-extent*.5,extent)
        # The stage rises above the paper. Keep a narrow second target so
        # that bare wood on either side of the performers stays unmarked.
        if opened and not record.get("echo_pattern",false):
            raised_print=Rect2(origin+Vector2(card.size.x*.5-unit*.34,-unit*.076),Vector2(.55,.70)*unit)
            inspect_rect=inspect_rect.merge(raised_print)
            key_rect=key_rect.merge(raised_print)
            move_rect=move_rect.merge(raised_print)
        if opened and record.get("echo_pattern",false):
            on_echo_leaf=true
            # Keep the playable pads on top. Aim at the trace on this leaf,
            # rather than the pop-up monster we already examined on day one.
            var contour:=preload("res://scripts/campaign/card_echo.gd").print_bounds(card.size)
            mark=Rect2(OBJECT.position+card.position+contour.position,contour.size)
        return
    var with_transcription:=kind.is_empty() and not ink.is_empty() and role!="cloth_closed"
    var art_box:=Rect2(5,14,510,336) if with_transcription else LETTER_BOX
    var art:=AuthoredMail.place(sheet,role,art_box,role=="rae_closed",english)
    if kind=="civic":AuthoredMail.add_civic_address(art,english)
    var surface:=art.get_child(0)
    var image_bounds:=Rect2(Vector2.ZERO,art_box.size)
    if surface is TextureRect:
        var image_size:Vector2=surface.texture.get_size()
        var fit:=minf(art_box.size.x/image_size.x,art_box.size.y/image_size.y)
        image_bounds=Rect2((art_box.size-image_size*fit)*.5,image_size*fit)
    elif surface is Polygon2D:
        image_bounds=Rect2(surface.polygon[0],Vector2.ZERO)
        for vertex in surface.polygon:image_bounds=image_bounds.expand(vertex)
    # Coordinates are on the fitted original article, including its transparent padding.
    var clue:=Rect2(.40,.36,.23,.28)
    match role:
        "zhou_ad":
            clue=Rect2(.62,.44,.34,.32)
            # A matched tear is visible before going to the repair board.
            # Keep it on the same fitted print when returning to the loupe.
            var seam:=Node2D.new()
            seam.position=image_bounds.position
            seam.scale=image_bounds.size/Vector2(508,336)
            art.add_child(seam)
            var repaired:bool=record.get("repaired",false)
            seam.draw.connect(func():
                const Repair=preload("res://scripts/puzzles/repair.gd")
                Repair.draw_torn_lines(seam,repaired)
                if repaired:Repair.draw_tape(seam,1.0))
        "food_closed":clue=Rect2(.73,.79,.24,.19)
        "cloth_closed":clue=Rect2(.10,.22,.45,.20)
        "cici_open":clue=Rect2(.18,.42,.56,.23)
    mark=Rect2(OBJECT.position+art_box.position+image_bounds.position+image_bounds.size*clue.position,image_bounds.size*clue.size)
    if record.has("forwarding_mark"):
        # Both readings refer to the same worn address label, not the wax.
        var lower:=UI.paper_leaf(art,Rect2(image_bounds.position+image_bounds.size*Vector2(.075,.641),Vector2(180,76)),Color("e8d7b9"))
        lower.name="OldAddress"
        lower.rotation=-.049
        lower.mouse_filter=MOUSE_FILTER_IGNORE
        _archive_ink(lower,"cici",Rect2(20,21,116,49),35,Color("6c5345"),true).mouse_filter=MOUSE_FILTER_IGNORE
        var upper:=UI.paper_leaf(art,Rect2(lower.position+Vector2(12,-10),Vector2(173,46)))
        upper.name="ReturnLabel"
        upper.rotation=.035
        upper.mouse_filter=MOUSE_FILTER_IGNORE
        var caption:="Moved away" if english else "旧址迁出"
        _archive_ink(upper,caption,Rect2(16,3,144,38),21,Color("7d4436")).mouse_filter=MOUSE_FILTER_IGNORE
        mark=Rect2(OBJECT.position+art_box.position+lower.position-Vector2(0,12),Vector2(183,88))
    if record.get("historic_stamp",false):
        var stamp:=Control.new()
        stamp.name="HistoricPostmark"
        stamp.mouse_filter=MOUSE_FILTER_IGNORE
        UI.place(stamp,art,Rect2(image_bounds.position+image_bounds.size*Vector2(.085,.69),Vector2(174,76)))
        stamp.rotation=-.055
        stamp.draw.connect(_draw_cancellation.bind(stamp))
        _archive_ink(stamp,"N. → X.",Rect2(4,24,112,38),25,Color("382a23"),true)
        var office:=_archive_ink(stamp,"POST",Rect2(109,25,57,26),16,Color("493126"))
        office.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        office.mouse_filter=MOUSE_FILTER_IGNORE
        mark=Rect2(OBJECT.position+art_box.position+stamp.position,stamp.size)
    if not kind.is_empty():
        trace = Trace.new()
        UI.place(trace,sheet,Rect2(art_box.position+image_bounds.position,image_bounds.size))
        var already_tilted:bool=bool(record.get("prepared",false)) or (found and not record.has("trace_notes"))
        trace.configure(kind,already_tilted,art,english)
        trace.focus_material = ShaderMaterial.new()
        trace.focus_material.shader = preload("res://scripts/campaign/postal_ink_focus.gdshader")
        trace.focus_material.set_shader_parameter("marking",image_bounds.position+trace.centre)
        surface.material = trace.focus_material
        mark = Rect2(OBJECT.position+trace.position+trace.centre-Vector2(38,28),Vector2(76,56))
        trace.prepared.connect(func():
            handling_sound.emit("snap")
            trace_prepared.emit()
            _refresh_note())
        trace.paper_moved.connect(func():handling_sound.emit("paper"))
    surface.name="EvidenceObject"
    surface.set_meta("observed_surface",true)
    var language:=1 if english else 0
    art.accessibility_description=record.header[language]+" "+ink
    if not with_transcription: return
    if record.has("forwarding_mark"):
        var slip:=UI.paper_leaf(sheet,Rect2(524,98,210,154))
        slip.name="ForwardingStub"
        slip.visible=found or record.forwarding_mark!="CICI"
        slip.mouse_filter=MOUSE_FILTER_IGNORE
        var reading:=UI.label(slip,record.forwarding_mark,Rect2(15,12,180,44),28,Color("325d55"))
        reading.name="ForwardingMark"
        reading.mouse_filter=MOUSE_FILTER_IGNORE
        var rule:=ColorRect.new()
        rule.mouse_filter=MOUSE_FILTER_IGNORE
        rule.color=Color("b69e83")
        UI.place(rule,slip,Rect2(15,60,180,2))
        transcription=UI.body(slip,ink.replace("   /   ","\n"),Rect2(15,70,180,76),19)
        transcription.add_theme_color_override("default_color",INK)
        if not slip.visible:art.accessibility_description=record.header[language]
        else:art.accessibility_description=record.forwarding_mark+" "+art.accessibility_description
    else:
        var note:=UI.paper_leaf(sheet,Rect2(521,90,210,174))
        note.name="InscriptionSlip"
        note.rotation=.024
        transcription=UI.body(note,ink,Rect2(17,22,177,135),19)
        transcription.add_theme_color_override("default_color",INK)
        note.visible=found
    transcription.name="DocumentInk"
    transcription.mouse_filter=MOUSE_FILTER_IGNORE
    transcription.scroll_active=false
    transcription.visible=found

func _ledger(sheet: Control, record: Dictionary) -> void:
    # Keep the player's reading beside the register, below the last printed row.
    var lookup:bool=record.get("direct_lookup",false)
    var at_shelf:bool=record.get("at_shelf",false)
    var inset := 298 if lookup else 55
    ledger_margin = UI.label(sheet, "", Rect2(inset, 270 if lookup else 294, 713-inset, 68), 22, INK)
    ledger_margin.name = "LedgerMargin"
    ledger_margin.add_theme_font_override("font", Trace.HAND)
    ledger_margin.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    for index in record.rows.size():
        var row: Array = record.rows[index]
        var box := Rect2(55, 106 + index * 64, 620, 59)
        if lookup:
            box = Rect2(298,76 + index * 65,409,60)
        elif at_shelf:
            box.size.x=512
            if record.rows.size()==4:box=Rect2(55,91+index*50,512,47)
        # Set width and typeface before wrapping. Measuring at zero width
        # creates a column one character wide and an oversized click target.
        var line := UI.label(sheet, "", box, (19 if english else 22) if at_shelf else (22 if lookup else 25), INK)
        line.add_theme_font_override("font", Trace.HAND)
        if at_shelf:line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        line.text=row[int(english)]
        line.size=box.size
        line.name="LedgerInk%d"%index
        line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
        var hit := _printed_area(line)
        if record.get("direct_lookup", false):
            var entry := Button.new()
            entry.name = "RegisterEntry" + str(index)
            entry.flat = true
            entry.accessibility_name = line.text
            entry.mouse_default_cursor_shape = CURSOR_POINTING_HAND
            UI.place(entry, sheet, Rect2(hit.position - OBJECT.position, hit.size))
            entry.pressed.connect(_observe_at.bind(hit.get_center()))
        var pencil_hit:=Button.new()
        pencil_hit.name="PencilRow%d"%index
        pencil_hit.accessibility_name=line.text
        pencil_hit.mouse_default_cursor_shape=CURSOR_POINTING_HAND
        MailDesk.bare(pencil_hit)
        UI.place(pencil_hit,sheet,box)
        ledger_hits.append(pencil_hit)
        # Cross the ink on each wrapped line, leaving adjacent rows and
        # margins alone. The whole row remains one undoable action.
        pencil_hit.draw.connect(func():
            if index in crossed_rows:draw_row_strike(pencil_hit,line))
        pencil_hit.pressed.connect(func():
            if not pencilling:return
            if index in crossed_rows:crossed_rows.erase(index)
            else:crossed_rows.append(index)
            pencil_hit.queue_redraw()
            pencil_changed.emit())
        if at_shelf:
            pickup_rows.append({"rect":hit,"ink":row[int(english)]})
        if index == int(record.match):
            mark = hit
        else:
            other_rows.append({"rect":hit,"note":row[int(english)] if at_shelf else row[3 if english else 2]})

static func draw_row_strike(surface:Control,line:Label)->void:
    var ink:=Color("604534d9")
    if not line.visible:
        # The shelf substitutes a column layout for the flowing label.
        # Draw through the centre of its full register row instead.
        var y:=surface.size.y*.5
        var width:=surface.size.x
        surface.draw_polyline(PackedVector2Array([Vector2(1,y+1.4),Vector2(width*.36,y),Vector2(width*.73,y+.65),Vector2(width-2,y-1.25)]),ink,2.25,true)
        return
    var font:=line.get_theme_font("font")
    var points:=line.get_theme_font_size("font_size")
    var rows:=TextParagraph.new()
    rows.width=line.size.x
    rows.break_flags=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE if line.autowrap_mode==TextServer.AUTOWRAP_WORD_SMART else TextServer.BREAK_MANDATORY
    rows.add_string(line.text,font,points)
    var height:=float(font.get_height(points))
    var count:=rows.get_line_count()
    for i in count:
        var y:=height*(i+.53)+i*line.get_theme_constant("line_spacing")
        if y>=surface.size.y:break
        var width:=minf(surface.size.x,maxf(24.0,rows.get_line_size(i).x+6.0))
        surface.draw_polyline(PackedVector2Array([Vector2(-2,y+1.4),Vector2(width*.36,y),Vector2(width*.73,y+.65),Vector2(width,y-1.25)]),ink,2.25,true)

func _printed_area(line: Label) -> Rect2:
    var font := line.get_theme_font("font")
    var measured := font.get_multiline_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT,
            line.size.x, line.get_theme_font_size("font_size"))
    var footprint := (measured + Vector2(14, 18)).min(line.size)
    return Rect2(OBJECT.position + line.position - Vector2(5, 5), footprint)

func _image(parent: Control, texture: Texture2D, box: Rect2, region := Rect2(), fit := false) -> TextureRect:
    var image := TextureRect.new()
    if region.has_area():
        var crop := AtlasTexture.new()
        crop.atlas = texture
        crop.region = region
        crop.filter_clip = true
        image.texture = crop
    else:
        image.texture = texture
    image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    AuthoredMail.filter_paper(image)
    image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if fit else TextureRect.STRETCH_SCALE
    image.texture_filter = TEXTURE_FILTER_LINEAR
    image.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(image, parent, box)
    return image

func _refresh_note() -> void:
    if is_instance_valid(transcription):
        transcription.visible=found
        if transcription.get_parent().name=="InscriptionSlip":transcription.get_parent().visible=found
        elif found and transcription.get_parent().name=="ForwardingStub":transcription.get_parent().show()
    var observed:=last_comparison if not last_comparison.is_empty() else (finding if found else "")
    dock.accessibility_description=tool_directions if observed.is_empty() else tool_directions+" "+observed
    if is_instance_valid(ledger_margin):
        ledger_margin.text = observed

func _draw() -> void:
    if not is_instance_valid(dock) or not is_instance_valid(lens) or lens.visible:return
    var tex:Texture2D=Loupe.FRAME
    var frame:=tex.get_size()*minf(tray_rect.size.x/tex.get_width(),tray_rect.size.y/tex.get_height())
    draw_texture_rect(tex,Rect2(tray_rect.get_center()-frame*.5+Vector2(3,5+4*lift_preview),frame),false,Color(.12,.07,.03,.42))

func _invite_loupe()->void:
    # Give the handle a slight lift. Keep its drawn outline and hit area together.
    if lifted_once or not is_instance_valid(lens) or lens.visible:return
    if loupe_hint:loupe_hint.kill()
    loupe_hint=create_tween().set_trans(Tween.TRANS_SINE)
    loupe_hint.tween_property(self,"lift_preview",1.0,.32)
    loupe_hint.tween_interval(.65)
    loupe_hint.tween_property(self,"lift_preview",0.0,.28)

func _dock_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        var centre:=tray_rect.position+tray_rect.size*Loupe.CENTER
        _carry(centre)
        grip_offset=centre-dock.get_transform()*event.position
        pointer_down = true
        dock.accept_event()
    elif event.is_action_pressed("ui_accept"):
        var center := lens.position + lens.size * Loupe.CENTER if lens.visible else inspect_rect.get_center()
        _carry(center,true)
        dock.accept_event()

func read_print_at(point:Vector2)->void:
    dock.grab_focus()
    _carry(point)

func take_from_tray() -> void:
    _carry(tray_rect.position + tray_rect.size * Loupe.CENTER)

func _carry(point: Vector2, from_shortcut:=false) -> void:
    tap_detail=-1
    lifted_once=true
    if loupe_hint:loupe_hint.kill()
    lift_preview=0.0
    if pencilling:
        pencilling=false
        _pencil_state()
    grip_offset=Vector2.ZERO
    carrying = true
    left_tray=false
    regripped=false
    # The default keyboard position can coincide with real ink (the pop-up card).
    # Enter still examines it immediately, but merely taking the glass cannot.
    waiting_for_aim = from_shortcut
    steady_origin = point
    steady_seconds = 0.0
    steady_target = -1
    steady_reported = false
    lens.set_reading_progress(-1.0)
    lens.show()
    _update_tool_tag()
    dock.modulate.a = 0.0
    queue_redraw()
    _move_lens(point)
    set_process_input(true)
    set_process(inspecting_evidence)
    tool_lifted.emit()

# The sheet can move under the glass without recording a finding on the new sheet.
func rest_loupe(point:Vector2)->void:
    lifted_once=true
    if loupe_hint:loupe_hint.kill()
    lift_preview=0.0
    lens.show()
    _update_tool_tag()
    dock.modulate.a=0.0
    _move_lens(point.clamp(move_rect.position,move_rect.end))
    set_process_input(true)
    queue_redraw()

func _move_lens(point: Vector2) -> void:
    lens.position = point - lens.size * Loupe.CENTER
    if inspecting_evidence:_nearby_ink(point)
    if trace != null: trace.sight(mark.grow(14).has_point(point))
    if carrying and inspecting_evidence and steady_origin.distance_to(point)>7.0:
        waiting_for_aim = false
        steady_origin = point
        steady_seconds = 0.0
        steady_reported = false
        lens.set_reading_progress(-1.0)

func _readable_detail(point: Vector2) -> int:
    if concert!=null and not concert.prepared:return -1
    for i in spread.size():
        if spread[i].rect.has_point(point):
            return i if not spread[i].get("raking",false) or trace.ready_to_read else -1
    for i in other_rows.size():
        if other_rows[i].rect.has_point(point):return spread.size()+i
    if _on_print(point) and (trace==null or trace.ready_to_read):
        return spread.size()+other_rows.size()
    return -1

func _process(delta:float)->void:
    if not carrying or not inspecting_evidence:
        set_process(false)
        return
    var point := lens.position + lens.size * Loupe.CENTER
    if waiting_for_aim:return
    var detail := _readable_detail(point)
    if detail!=steady_target:
        steady_target=detail
        steady_origin=point
        steady_seconds=0.0
        steady_reported=false
        lens.set_reading_progress(-1.0)
    if detail<0 or steady_reported:return
    # Already read ink can be revisited on click, without running a
    # second progress arc or firing another checkpoint while passing by.
    if detail<spread.size() and detail in read_spots:return
    if spread.is_empty() and found and detail==other_rows.size() and pickup_rows.is_empty():return
    steady_seconds += delta
    if steady_seconds < STEADY_TIME:
        lens.set_reading_progress(steady_seconds/STEADY_TIME)
        return
    steady_reported=true
    lens.set_reading_progress(-1.0)
    _observe_at(point)

func _place_lens(point: Vector2) -> void:
    tap_detail=-1
    grip_offset=Vector2.ZERO
    _move_lens(point)
    lens.set_reading_progress(-1.0)
    carrying = false
    pointer_down = false
    if inspecting_evidence and not found and not search_prompted and inspect_rect.has_point(point) \
            and pickup_rows.is_empty() and ledger_hits.is_empty() and spread.is_empty() \
            and (trace==null or trace.ready_to_read) and _readable_detail(point)<0:
        if not first_miss.is_finite():
            first_miss=point
        elif point.distance_to(first_miss)>32.0:
            search_prompted=true
            search_stalled.emit()
    _observe_at(point)

func _observe_at(point: Vector2) -> void:
    if concert!=null and not concert.prepared:
        _return_lens()
        concert.feedback.emit(concert.prompt())
        return
    if not pickup_rows.is_empty():
        # The glass reads every line equally. Only the actual deposit tests
        # the player's inference, even when the glass rests on the right line.
        for index in pickup_rows.size():
            if pickup_rows[index].rect.has_point(point):
                last_comparison=pickup_rows[index].ink
                dock.accessibility_description=tool_directions+" "+last_comparison
                reading_row.emit(index)
                return
        return
    for index in spread.size():
        if spread[index].rect.has_point(point):
            if spread[index].get("raking",false) and not trace.ready_to_read:
                _return_lens()
                trace.handle.grab_focus()
                _refresh_note()
                return
            last_comparison = ""
            found = true
            finding = spread[index].note
            if index not in read_spots:
                read_spots.append(index)
                _underline_passage(index)
                if is_instance_valid(pencil_marks):pencil_marks.queue_redraw()
                lens.confirm_reading()
            _refresh_note()
            spread_examined.emit(index)
            return
    for row: Dictionary in other_rows:
        if row.rect.has_point(point):
            last_comparison = row.note
            _refresh_note()
            return
    if _on_print(point):
        if trace != null and not trace.ready_to_read:
            _return_lens()
            if is_instance_valid(trace.handle): trace.handle.grab_focus()
            _refresh_note()
            return
        last_comparison = ""
        if found:
            _refresh_note()
            return
        found = true
        lens.confirm_reading()
        _refresh_note()
        examined.emit()

func _return_lens(audible:=true) -> void:
    if audible and lens.visible:handling_sound.emit("loupe_rest")
    tap_detail=-1
    grip_offset=Vector2.ZERO
    carrying = false
    pointer_down = false
    lens.set_reading_progress(-1.0)
    lens.hide()
    lens.set_search_feedback(Vector2.ZERO,0.0)
    _update_tool_tag()
    if trace != null: trace.sight(false)
    dock.modulate.a = 1
    queue_redraw()
    set_process_input(false)

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_instance_valid(lens):
        if pencilling:
            pencilling=false
            _pencil_state()
        _return_lens(false)

func _over_note(point:Vector2)->bool:
    var echo:=find_child("CardEcho",true,false)
    if not is_instance_valid(echo) or not echo.is_visible_in_tree():return false
    var at:=get_global_transform()*point
    for control in echo.get_children():
        if control is Button and not control.disabled and control.get_global_rect().has_point(at):return true
    return false

func _input(event: InputEvent) -> void:
    if not is_visible_in_tree() or not is_instance_valid(lens):return
    if pencilling and event.is_action_pressed("ui_cancel",false):
        _toggle_pencil()
        get_viewport().set_input_as_handled()
        return
    if not lens.visible:return
    # The dock is visually empty while the glass is parked. Resume at the
    # optical centre before the counter can treat Enter as a mail pickup.
    if not carrying and dock.has_focus() and event is InputEventKey and event.is_action_pressed("ui_accept"):
        _carry(lens.position + lens.size * Loupe.CENTER,true)
        get_viewport().set_input_as_handled()
        return
    # Recording a finding can replace this desk during the input callback.
    var viewport := get_viewport()
    if event.is_action_pressed("ui_cancel",false):
        _return_lens()
        dock.grab_focus()
        viewport.set_input_as_handled()
        return
    var point := get_local_mouse_position()
    if event is InputEventMouse:
        point = get_global_transform_with_canvas().affine_inverse() * event.position
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.canceled:
        _return_lens()
        viewport.set_input_as_handled()
        return
    if tap_detail>=0:
        if event is InputEventMouseMotion and point.distance_to(tap_origin)>14.0:
            tap_detail=-1
        elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
            var target:=tap_detail
            tap_detail=-1
            if point.distance_to(tap_origin)<=14.0 and _readable_detail(point)==target:
                _place_lens(point)
            elif not inspect_rect.has_point(point):
                _return_lens()
            viewport.set_input_as_handled()
            return
    if is_instance_valid(tool_tag) and tool_tag.get_rect().has_point(point) and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:return
    var optical_point:=point+grip_offset
    if event is InputEventMouseMotion and carrying:
        if not tray_rect.has_point(point):left_tray=true
        if regripped and point.distance_to(press_point)>5:regripped=false
        _move_lens(optical_point.clamp(move_rect.position,move_rect.end))
    elif event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
            _return_lens()
        elif event.button_index != MOUSE_BUTTON_LEFT:
            return
        elif event.pressed and not carrying and on_echo_leaf and _over_note(point):
            _return_lens()
            return # The visible music key receives this same press.
        elif event.pressed and not carrying and dock._has_point(point - lens.position):
            # The handle can hang over the wood even while the glass rests on the paper.
            var center := lens.position + lens.size * Loupe.CENTER
            _carry(center)
            grip_offset = center - point
            press_point = point
            regripped = true
            pointer_down = true
        elif tray_rect.has_point(point):
            if event.pressed and not carrying:
                # The existing dock shortcut remains available between findings.
                _return_lens()
                return
            if event.pressed or left_tray:
                _return_lens()
            pointer_down = false
            grip_offset=Vector2.ZERO
        elif not inspect_rect.has_point(optical_point):
            _return_lens()
            return # Navigation, close, or finish still receives this same click.
        elif regripped and not event.pressed:
            regripped=false
            pointer_down=false
        elif carrying and (event.pressed or pointer_down):
            _place_lens(optical_point)
        else:
            return
        viewport.set_input_as_handled()
    elif event is InputEventKey and carrying and event.pressed:
        var direction := Vector2.ZERO
        match event.keycode:
            KEY_LEFT: direction = Vector2.LEFT
            KEY_RIGHT: direction = Vector2.RIGHT
            KEY_UP: direction = Vector2.UP
            KEY_DOWN: direction = Vector2.DOWN
            KEY_ENTER, KEY_SPACE: _place_lens(lens.position + lens.size * Loupe.CENTER)
            _: return
        if direction != Vector2.ZERO:
            _move_lens((lens.position + lens.size * Loupe.CENTER + direction * 18).clamp(key_rect.position,key_rect.end))
        viewport.set_input_as_handled()
