extends Control
## A carried object, independent of the postal workbench and campaign checkpoints.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Seal = preload("res://scripts/campaign/first_letter_seal.gd")
const Sheet = preload("res://scripts/campaign/first_letter_sheet.gd")
const Mail = preload("res://scripts/campaign/authored_mail.gd")
enum Phase { SEALED, INSIDE, FOLDED, READING }
var host: Control
var phase := Phase.SEALED
var page := 0
var pages: Array = []
var letter_id := "grandmother"
var original: Dictionary
var area: Control
var stack: Control
const MANUSCRIPTS = preload("res://data/campaign/attic_manuscripts.json")
var manuscripts:Array=[]
var sheet_index:=0
var read_sheets:Array=[]
var on_finished:Callable
var english := false
var close_button: Button

static func show_grandma(game: Control, id := "grandmother") -> void:
    # Ownership is earned by reading this letter, not by selecting a future task.
    if id == "grandmother":
        if game.view!="postal_loft" or not game.campaign.journey.state.evidence.has("notebook"):return
    elif id == "last_letter":
        var location:String=game.campaign.journey.state.flags.get("last_letter_place","")
        if location!="bag" and (location!="attic" or game.view!="postal_loft"):return
    else:
        return
    var overlay: Control = game._overlay(true, .39)
    overlay.name = "KeptLetterViewer"
    game.sound.play_emotional(overlay)
    if game.view=="postal_loft":
        var desk_focus:=Vector2(1062,371) if id=="grandmother" else Vector2(974,367)
        var zoom:=2.65
        var room:=UI.texture(overlay,str(preload("res://scripts/campaign/campaign_art.gd").get_binding("loft_background")),Rect2(Vector2(800,452)-desk_focus*zoom,Vector2(1600,900)*zoom))
        room.name="AtticWritingDesk"
        room.mouse_filter=MOUSE_FILTER_IGNORE
    var viewer = (load("res://scripts/campaign/kept_letter_viewer.gd") as GDScript).new()
    viewer.name = "KeptLetterObject"
    UI.place(viewer, overlay, Rect2(0, 0, 1600, 900))
    viewer.configure(game,id)
    game.sound.play("paper", -6.0)

static func show_manuscript(game:Control,id:String,ids:Array,finished:Callable)->void:
    var overlay:Control=game._overlay(true,.44)
    overlay.name="AtticLetterViewer"
    game.sound.play_emotional(overlay)
    var viewer=(load("res://scripts/campaign/kept_letter_viewer.gd") as GDScript).new()
    viewer.name="AtticLetterObject"
    viewer.manuscripts=ids.duplicate()
    viewer.on_finished=finished
    UI.place(viewer,overlay,Rect2(0,0,1600,900))
    viewer.configure(game,id)
    game.sound.play("paper",-6.0)

func configure(game: Control, id: String) -> void:
    host = game
    english = host.preferences.values.language == "en"
    letter_id = id
    if manuscripts.is_empty():
        original = host.campaign.journey.event(id).steps[3 if id=="grandmother" else 1]
        pages = original.get("pages_en", original.pages) if english else original.pages
    mouse_filter = MOUSE_FILTER_IGNORE
    close_button=UI.paper_action(self,"×",Rect2(1200,42,54,50),request_close)
    close_button.name="KeptLetterClose"
    close_button.z_index=3
    _update_frame_text()
    area = Control.new()
    area.name = "KeptLetterContent"
    area.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(area, self, Rect2(344, 182, 1036, 685))
    area.scale = Vector2(.9, .9)
    _build()
    host.preferences.changed.connect(_preference_changed)

func _update_frame_text()->void:
    close_button.accessibility_name=host._tr("收好信件","Put the letter away")

func _preference_changed(key:String, value:Variant)->void:
    if key!="language" or not is_inside_tree():return
    english=str(value)=="en"
    if manuscripts.is_empty():pages=original.get("pages_en",original.pages) if english else original.pages
    page=clampi(page,0,pages.size()-1) if not pages.is_empty() else 0
    _update_frame_text()
    if phase==Phase.READING:
        var focus=get_viewport().gui_get_focus_owner()
        var focus_name:String=focus.name if is_instance_valid(focus) else ""
        _build()
        var previous_focus:=find_child(focus_name,true,false) as Control if not focus_name.is_empty() else null
        if previous_focus and previous_focus.focus_mode!=FOCUS_NONE:previous_focus.grab_focus()
        return
    var object:=area.get_child(0) as Control
    if object is Seal:object.accessibility_name=host._tr("解开信绳","Unwind the envelope cord")
    elif object is Sheet:
        object.accessibility_name=host._tr("抽出信纸","Draw out the letter") if phase==Phase.INSIDE else host._tr("展开信纸","Unfold the letter")
        if not pages.is_empty():object.write_page(str(pages[0]),english and manuscripts.is_empty(),letter_id)
    else:object.set_language(english)

func _period()->int:
    if letter_id=="future_self" and not manuscripts.is_empty():
        return maxi(0,["self_first","self_second","self_third"].find(manuscripts[sheet_index]))
    return sheet_index

func _prepare_manuscript(well:Rect2)->void:
    if manuscripts.is_empty() or not pages.is_empty():return
    var measure:=UI.body(area,"",well.grow_individual(-36,-40,-36,-83),26)
    preload("res://scripts/campaign/letter_ink.gd").set_writer(measure,letter_id,false)
    measure.add_theme_constant_override("line_separation",2)
    pages=_paginate(measure,MANUSCRIPTS.data[manuscripts[sheet_index]].zh)
    area.remove_child(measure)
    measure.free()

func _build() -> void:
    for child in area.get_children():
        area.remove_child(child)
        child.queue_free()
    area.scale=Vector2(.9,.9)
    area.position=Vector2(344,182)
    close_button.position=Vector2(1200,42)
    if phase == Phase.SEALED and not manuscripts.is_empty():
        var pocket:=preload("res://scripts/campaign/letter_pull.gd").new()
        UI.place(pocket,area,Rect2(78,0,860,520))
        pocket.configure("ordinary_closed","jo_sheet",english,false,Mail.letter_tint(letter_id,_period()))
        if letter_id=="future_self":pocket.show_period(_period())
        pocket.rustled.connect(host.sound.play.bind("paper"))
        pocket.unsealed.connect(host.sound.play.bind("letter_fold"))
        pocket.extracted.connect(_advance.bind(Phase.FOLDED))
        pocket.grab_focus()
    elif phase == Phase.SEALED and letter_id=="last_letter":
        var pocket:=preload("res://scripts/campaign/letter_pull.gd").new()
        UI.place(pocket,area,Rect2(88,0,860,520))
        pocket.configure(Mail.sealed_for(letter_id),original.pull_sheet,english,false,Mail.letter_tint(letter_id))
        pocket.rustled.connect(host.sound.play.bind("paper"))
        pocket.unsealed.connect(host.sound.play.bind("letter_fold"))
        pocket.extracted.connect(func():host.sound.play("flip");_advance(Phase.READING))
        pocket.grab_focus()
    elif phase == Phase.SEALED:
        var seal := Seal.new()
        seal.name = "FirstLetterSeal"
        UI.place(seal, area, Sheet.ENVELOPE)
        seal.focus_mode = FOCUS_ALL
        seal.accessibility_name = host._tr("解开信绳", "Unwind the envelope cord")
        seal.cue.connect(host.sound.play)
        seal.opened.connect(_advance.bind(Phase.INSIDE))
        seal.grab_focus()
    elif phase in [Phase.INSIDE, Phase.FOLDED]:
        _prepare_manuscript(Sheet.OPEN)
        var sheet := Sheet.new()
        sheet.name = "FirstLetterSheet"
        UI.place(sheet, area, Rect2(Vector2.ZERO, Vector2(1036, 685)))
        if not manuscripts.is_empty():sheet.modulate=Mail.letter_tint(letter_id,_period())
        sheet.configure(Sheet.Phase.INSIDE if phase == Phase.INSIDE else Sheet.Phase.FOLDED,pages.size())
        if not pages.is_empty():sheet.write_page(str(pages[0]),english and manuscripts.is_empty(),letter_id)
        if letter_id=="future_self":sheet.material=Mail.period_finish(_period())
        sheet.focus_mode = FOCUS_ALL
        sheet.accessibility_name = host._tr("抽出信纸", "Draw out the letter") if phase == Phase.INSIDE else host._tr("展开信纸", "Unfold the letter")
        sheet.cue.connect(host.sound.play)
        sheet.finished.connect(_advance.bind(Phase.FOLDED if phase == Phase.INSIDE else Phase.READING))
        sheet.grab_focus()
    else:
        area.scale=Vector2.ONE
        area.position=Vector2.ZERO
        var well:=Rect2(486,44,628,812)
        var role:String=original.get("pull_sheet","jo_sheet")
        _prepare_manuscript(well)
        stack=preload("res://scripts/campaign/loose_letter_pages.gd").new()
        stack.active_folio=&"KeptLetterPageCount"
        UI.place(stack,area,Rect2(0,0,1600,900))
        stack.configure(pages,letter_id,role,english and manuscripts.is_empty(),page,&"KeptLetterDocument",well,_period())
        var paper:Rect2=stack.resting
        close_button.position=Vector2(paper.end.x+43,paper.position.y+6)
        if not manuscripts.is_empty() and english:
            for leaf:Control in stack.leaves:
                UI.label(leaf,"Chinese original",Rect2(40,paper.size.y-50,160,30),16,UI.INK).mouse_filter=MOUSE_FILTER_IGNORE
        var footer:=Vector2(paper.get_center().x,paper.end.y-59)
        var previous:=UI.paper_action(area,"◀",Rect2(footer+Vector2(-110,0),Vector2(60,42)),_turn.bind(-1))
        previous.name="KeptLetterPrevious"
        previous.accessibility_name=host._tr("上一页","Previous page")
        var next:=UI.paper_action(area,"▶",Rect2(footer+Vector2(50,0),Vector2(60,42)),_turn.bind(1))
        next.name="KeptLetterNext"
        next.accessibility_name=host._tr("下一页","Next page")
        for arrow in [previous,next]:
            arrow.add_theme_font_override("font",Sheet.EN_HAND)
            arrow.add_theme_font_size_override("font_size",34)
            arrow.visible=pages.size()>1
        var finish:Button
        if not manuscripts.is_empty():
            var more:=sheet_index<manuscripts.size()-1
            var caption:String=host._tr("展开下一张","Unfold next sheet") if more else host._tr("收好信纸","Gather the pages")
            finish=UI.paper_action(area,caption,Rect2(footer+Vector2(112,0),Vector2(177,40)),_finish_sheet)
            finish.name="AtticFinishSheet"
        var refresh:=func(i:int):
            previous.disabled=i==0
            next.disabled=i==pages.size()-1
            if finish:finish.visible=next.disabled
        refresh.call(page)
        stack.changed.connect(func(i:int):
            page=i
            refresh.call(i)
            host.sound.play("sheet_turn",-3.0))

# Measure on the very same RichTextLabel that draws the ink. Paragraphs are
# indivisible here; even the longest supplied paragraph fits on a fresh leaf.
func _paginate(document:RichTextLabel,paragraphs:Array)->Array:
    var groups:Array[String]=[]
    for item:String in paragraphs:
        if item=="Jo" and not groups.is_empty():groups[-1]+="\n\n"+item
        else:groups.append(item)
    # Select complete paragraphs using this manuscript's actual font and paper.
    var count:=groups.size()
    var costs:=PackedFloat64Array()
    costs.resize(count+1)
    costs.fill(INF)
    costs[count]=0
    var ends:=PackedInt32Array()
    ends.resize(count)
    for start in range(count-1,-1,-1):
        var words:=""
        for end in range(start+1,count+1):
            words+=("" if end==start+1 else "\n\n")+groups[end-1]
            document.text=words
            var height:=document.get_content_height()
            if height>document.size.y-5 and end>start+1:break
            var cost:=pow(height/document.size.y-.84,2)+costs[end]
            if cost<costs[start]:
                costs[start]=cost
                ends[start]=end
    var result:Array=[]
    var start:=0
    while start<count:
        var end:=ends[start]
        result.append("\n\n".join(groups.slice(start,end)))
        start=end
    return result

func _finish_sheet()->void:
    if phase!=Phase.READING or page!=pages.size()-1:return
    if manuscripts[sheet_index] not in read_sheets:read_sheets.append(manuscripts[sheet_index])
    host.sound.play("letter_fold")
    if sheet_index+1<manuscripts.size():
        sheet_index+=1
        page=0
        pages=[]
        _advance(Phase.FOLDED)
    else:on_finished.call(read_sheets)

func _advance(next_phase: Phase) -> void:
    phase = next_phase
    _build()

func _turn(direction: int) -> void:
    if is_instance_valid(stack):stack.turn(direction)

func _input(event: InputEvent) -> void:
    if phase != Phase.READING or not is_instance_valid(host.modal) or get_parent()!=host.modal:return
    if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
        var direction:=-1 if event.is_action_pressed("ui_left") else 1
        if manuscripts.is_empty():stack.turn(direction)
        else:_turn(direction)
        get_viewport().set_input_as_handled()

func request_close() -> void:
    host._dismiss_modal(true)
