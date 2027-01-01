extends Control
## A carried object, independent of the postal workbench and campaign checkpoints.
const TownReply=preload("res://scripts/campaign/town_reply.gd")
const SharingReply=preload("res://scripts/sharing/reply.gd")
var enclosure_pocket:SharingReply
const UI = preload("res://scripts/ui/paper_ui.gd")
const Seal = preload("res://scripts/campaign/first_letter_seal.gd")
const Sheet = preload("res://scripts/campaign/first_letter_sheet.gd")
const READING_WELL := Rect2(486,44,628,812)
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
var paragraph_anchor:=0
var sheet_index:=0
var read_sheets:Array=[]
var on_finished:Callable
var english := false
var close_button: Button

# The host sends Escape and window-close checkpoints to the overlay itself.
# Only a manuscript still being read for its story step owns a bookmark.
class PendingManuscript extends Control:
    func checkpoint_for_quit()->bool:
        return $AtticLetterObject._put_bookmark()

    func request_close()->void:
        $AtticLetterObject.request_close()

static func show_grandma(game: Control, id := "grandmother", on_dismiss := Callable()) -> void:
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
    if on_dismiss.is_valid():overlay.set_meta("on_dismiss",on_dismiss)
    game.sound.play_emotional(overlay)
    if game.view=="postal_loft":
        var desk_focus:=Vector2(1062,371) if id=="grandmother" else Vector2(974,367)
        var loft:Control=game.stage.get_node_or_null("PostalSecondFloor")
        if loft and loft.has_method("focus_desk"):
            loft.focus_desk(overlay,desk_focus,2.65,452)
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
    if viewer._pending_read():
        overlay.set_script(PendingManuscript)
    game.sound.play("paper",-6.0)

func configure(game: Control, id: String) -> void:
    host = game
    english = host.preferences.values.language == "en"
    letter_id = id
    if not manuscripts.is_empty() and _pending_read():_restore_bookmark()
    if id=="solmere":
        var source:Dictionary=host.campaign.journey.event(id).steps[0]
        var saved:=SharingReply.bundle(host.campaign.journey.state)
        original={"pages":saved.get("zh",source.letter_pages),"pages_en":saved.get("en",source.letter_pages_en),"pull_sheet":source.pull_sheet}
        pages=original.pages_en if english else original.pages
        if get_parent().get_meta("reply_page",false):page=pages.size()-1
        phase=Phase.READING
    elif manuscripts.is_empty():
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
    close_button.accessibility_name=host._tr("放回原处","Put back") if letter_id=="solmere" else host._tr("收好信件","Put the letter away")

func _preference_changed(key:String, value:Variant)->void:
    if key!="language" or not is_inside_tree():return
    english=str(value)=="en"
    if manuscripts.is_empty():
        pages=original.get("pages_en",original.pages) if english else original.pages
        page=clampi(page,0,pages.size()-1)
    else:
        # Keep the original paragraph through repeated language changes.
        pages=[]
    _update_frame_text()
    if phase==Phase.READING:
        var focus=get_viewport().gui_get_focus_owner()
        var focus_name:String=focus.name if is_instance_valid(focus) else ""
        _build()
        var previous_focus:=find_child(focus_name,true,false) as Control if not focus_name.is_empty() else null
        if previous_focus and previous_focus.focus_mode!=FOCUS_NONE:previous_focus.grab_focus()
        return
    if letter_id=="future_self":_show_letters()
    var object:=area.get_child(0) as Control
    if object is Seal:
        object.accessibility_name=host._tr("解开信绳","Unwind the envelope cord")
    elif object is Sheet:
        object.accessibility_name=host._tr("抽出信纸","Draw out the letter") if phase==Phase.INSIDE else host._tr("展开信纸","Unfold the letter")
        _prepare_manuscript(READING_WELL)
        if not pages.is_empty():object.write_page(str(pages[page]),english,letter_id)
    else:object.set_language(english)

func _pending_read()->bool:
    return host.campaign.journey.token() in ["future_self:0","maya_truth:letter"] and host.campaign.journey.current_id()==letter_id

func _paragraph()->int:
    var offset:=0
    for prior:String in pages.slice(0,page):
        offset+=prior.split("\n\n").size()
    return offset

func _put_bookmark()->bool:
    if not _pending_read() or phase not in [Phase.FOLDED,Phase.READING]:return true
    var j=host.campaign.journey
    var marker:={"sheet":manuscripts[sheet_index],"paragraph":paragraph_anchor,"gathered":read_sheets.duplicate()}
    if j.work(letter_id).get("reading_place")==marker:return true
    return j.remember(letter_id,"reading_place",marker)

func _restore_bookmark()->void:
    var marker:Variant=host.campaign.journey.work(letter_id).get("reading_place")
    if not marker is Dictionary:return
    var idx:=manuscripts.find(marker.get("sheet"))
    if idx<0:return
    # A failed final submission in an older build could include the sheet
    # still in hand. Restore its place without awarding completion.
    var retry_last:bool=idx==manuscripts.size()-1 and marker.get("gathered")==manuscripts
    if not retry_last and marker.get("gathered")!=manuscripts.slice(0,idx):return
    var offset:Variant=marker.get("paragraph")
    if typeof(offset) not in [TYPE_INT,TYPE_FLOAT] or offset<0 or offset!=int(offset):return
    if offset>=MANUSCRIPTS.data[manuscripts[idx]]["en" if english else "zh"].size():return
    sheet_index=idx
    read_sheets=manuscripts.slice(0,idx)
    paragraph_anchor=int(offset)
    # Leave the paper folded on pickup. Only the player reveals the ink.
    phase=Phase.FOLDED

func _period()->int:
    if letter_id=="future_self" and not manuscripts.is_empty():
        return maxi(0,["self_first","self_second","self_third"].find(manuscripts[sheet_index]))
    return sheet_index

func _prepare_manuscript(well:Rect2)->void:
    if manuscripts.is_empty() or not pages.is_empty():return
    var role:String=original.get("pull_sheet","jo_sheet")
    var source:Dictionary=MANUSCRIPTS.data[manuscripts[sheet_index]]
    pages=preload("res://scripts/campaign/loose_letter_pages.gd").paginate_stock(area,source["en" if english else "zh"],letter_id,role,well,english)
    page=0
    var offset:=paragraph_anchor
    while page+1<pages.size() and offset>=str(pages[page]).split("\n\n").size():
        offset-=str(pages[page]).split("\n\n").size()
        page+=1

# Reserve one blank fold while the envelope is still on the desk.
# No ink is rendered until the player draws out the actual page.
var _fold_target:SubViewport

func _reserve_fold()->void:
    for i in 4:
        await get_tree().process_frame
        if not is_inside_tree() or phase!=Phase.SEALED:return
    if not is_instance_valid(_fold_target):
        _fold_target=Sheet.new_ink_surface()
        add_child(_fold_target)

func _build() -> void:
    enclosure_pocket=null
    for child in area.get_children():
        if child is Sheet and not manuscripts.is_empty() and is_instance_valid(child.ink_view):
            _fold_target=child.ink_view
            _fold_target.render_target_update_mode=SubViewport.UPDATE_DISABLED
            for layer in _fold_target.get_children():
                _fold_target.remove_child(layer)
                layer.queue_free()
            _fold_target.reparent(self,false)
            child.ink_view=null
        area.remove_child(child)
        child.queue_free()
    area.scale=Vector2(.9,.9)
    area.position=Vector2(344,182)
    if letter_id=="future_self":_show_letters()
    # The last unfolded frame and the first readable sheet occupy the same desk space.
    if letter_id=="grandmother" or phase==Phase.FOLDED:
        area.scale=Vector2.ONE
        area.position=READING_WELL.position-Sheet.OPEN.position
    if has_node("BesideLetter"):
        $BesideLetter.visible=phase==Phase.READING
    close_button.position=Vector2(1200,42)
    if phase == Phase.SEALED and not manuscripts.is_empty():
        var pocket:=preload("res://scripts/campaign/letter_pull.gd").new()
        UI.place(pocket,area,Rect2(78,0,860,520))
        pocket.configure("ordinary_closed","jo_sheet",english,false,Mail.letter_tint(letter_id,_period()))
        if letter_id=="future_self":pocket.show_period(_period())
        pocket.paper_contact.connect(host.sound.play)
        pocket.rustled.connect(host.sound.play.bind("paper"))
        pocket.unsealed.connect(host.sound.play.bind("letter_fold"))
        # Measure the first manuscript as the flap lifts. The pull still
        # creates the folded paper and renders its ink only after extraction.
        _reserve_fold()
        pocket.unsealed.connect(_prepare_manuscript.bind(READING_WELL))
        pocket.extracted.connect(_advance.bind(Phase.FOLDED))
        pocket.grab_focus()
    elif phase == Phase.SEALED and letter_id=="last_letter":
        var pocket:=preload("res://scripts/campaign/letter_pull.gd").new()
        UI.place(pocket,area,Rect2(88,0,860,520))
        pocket.configure(Mail.sealed_for(letter_id),original.pull_sheet,english,false,Mail.letter_tint(letter_id))
        pocket.paper_contact.connect(host.sound.play)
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
        seal.invite_grip()
        seal.grab_focus()
    elif phase in [Phase.INSIDE, Phase.FOLDED]:
        _prepare_manuscript(READING_WELL)
        var sheet := Sheet.new()
        sheet.name = "FirstLetterSheet"
        UI.place(sheet, area, Rect2(Vector2.ZERO, Vector2(1036, 685)))
        if not manuscripts.is_empty():sheet.modulate=Mail.letter_tint(letter_id,_period())
        sheet.configure(Sheet.Phase.INSIDE if phase == Phase.INSIDE else Sheet.Phase.FOLDED,pages.size())
        if is_instance_valid(_fold_target):
            _fold_target.reparent(sheet,false)
            sheet.ink_view=_fold_target
            _fold_target=null
        if not pages.is_empty():sheet.write_page(str(pages[page]),english,letter_id)
        if letter_id=="future_self":sheet.material=Mail.period_finish(_period())
        sheet.focus_mode = FOCUS_ALL
        sheet.accessibility_name = host._tr("抽出信纸", "Draw out the letter") if phase == Phase.INSIDE else host._tr("展开信纸", "Unfold the letter")
        sheet.cue.connect(host.sound.play)
        sheet.finished.connect(_advance.bind(Phase.FOLDED if phase == Phase.INSIDE else Phase.READING))
        sheet.grab_focus()
    else:
        area.scale=Vector2.ONE
        area.position=Vector2.ZERO
        # The print stays on the desk when the pages are reflowed for another language.
        if letter_id in ["grandmother","last_letter","future_self"] and not has_node("BesideLetter"):
            preload("res://scripts/ui/letter_side_photo.gd").put_down(self,host)
        var well:=READING_WELL
        var role:String=original.get("pull_sheet","jo_sheet")
        _prepare_manuscript(well)
        stack=preload("res://scripts/campaign/loose_letter_pages.gd").new()
        stack.active_folio=&"KeptLetterPageCount"
        UI.place(stack,area,Rect2(0,0,1600,900))
        stack.configure(pages,letter_id,role,english,page,&"KeptLetterDocument",well,_period())
        var paper:Rect2=stack.resting
        close_button.position=Vector2(paper.end.x+43,paper.position.y+6)
        var footer:=Vector2(paper.get_center().x,paper.end.y-59)
        var previous:=UI.paper_action(area,"◀",Rect2(footer+Vector2(-110,0),Vector2(60,42)),_turn.bind(-1))
        previous.name="KeptLetterPrevious"
        previous.accessibility_name=host._tr("上一页","Previous page")
        var next:=UI.paper_action(area,"▶",Rect2(footer+Vector2(50,0),Vector2(60,42)),_turn.bind(1))
        next.name="KeptLetterNext"
        stack.paper_contact.connect(host.sound.play)
        stack.page_actions.assign([previous,next])
        next.accessibility_name=host._tr("下一页","Next page")
        for arrow in [previous,next]:
            arrow.add_theme_font_override("font",Sheet.EN_HAND)
            arrow.add_theme_font_size_override("font_size",34)
            arrow.visible=pages.size()>1
        var finish:Button
        if not manuscripts.is_empty():
            var more:=sheet_index<manuscripts.size()-1
            var caption:String=host._tr("拆下一封","Next letter") if more else host._tr("收好信纸","Put away")
            finish=UI.paper_action(area,caption,Rect2(footer+Vector2(112,0),Vector2(177,40)),_finish_sheet)
            finish.name="AtticFinishSheet"
            UI.fit_action(finish,23)
            finish.accessibility_name=host._tr("拆下一封","Open next letter") if more else host._tr("收好信纸","Gather the pages")
            stack.page_actions.append(finish)
        var reply:Control
        if letter_id=="solmere":
            var saved:=SharingReply.bundle(host.campaign.journey.state)
            if not saved.get("attachments",[]).is_empty():
                enclosure_pocket=SharingReply.new()
                UI.place(enclosure_pocket,area,Rect2(150,287,226,263))
                enclosure_pocket.configure(host,self,stack,saved)
            reply=TownReply.new()
            UI.place(reply,area,Rect2(1184,178,350,544))
            reply.configure(host,stack.leaves.back())
        var refresh:=func(i:int):
            if reply:reply.reveal(i==pages.size()-1)
            previous.disabled=i==0
            next.disabled=i==pages.size()-1
            if finish:finish.visible=next.disabled
        refresh.call(page)
        var posted_reply:=letter_id=="solmere" and not SharingReply.bundle(host.campaign.journey.state).is_empty()
        if posted_reply:
            # A page can still spring back after a drag. Don't offer to pin
            # a photograph, or switch the language anchor, at lift-off.
            stack.lift_changed.connect(_land_posted.bind(stack,reply,refresh))
        elif not manuscripts.is_empty():
            stack.lift_changed.connect(_land_manuscript.bind(stack,refresh))
        stack.changed.connect(func(i:int):
            if manuscripts.is_empty() and not posted_reply:
                page=i
                refresh.call(i)
            host.sound.play("sheet_turn",-3.0))

func _land_posted(raised:bool,pile:Control,reply:Control,refresh:Callable)->void:
    if pile!=stack or phase!=Phase.READING or host._modal_dismissing_id!=0:return
    if raised:
        if reply.visible:reply.reveal(false)
        return
    page=pile.current
    refresh.call(page)

# The stack selects a destination at lift-off. Keep the last readable paragraph
# until landing, including when a quick reversal returns to the original page.
func _land_manuscript(raised:bool,pile:Control,refresh:Callable)->void:
    if raised or pile!=stack or phase!=Phase.READING or host._modal_dismissing_id!=0:return
    if page==pile.current:return
    page=pile.current
    paragraph_anchor=_paragraph()
    refresh.call(page)

# These are three letters in one pocket. Page arrows only turn pages of the
# open letter. The next folded letter is handled separately at the end.
func _show_letters()->void:
    if has_node("LettersByAge"):
        var old:Node=$LettersByAge
        remove_child(old)
        old.queue_free()
    if phase==Phase.SEALED:return
    var bundle:=Control.new()
    bundle.name="LettersByAge"
    bundle.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(bundle,self,Rect2(1190,196,322,554))
    for n in manuscripts.size():
        var active:=n==sheet_index
        var stock:=Control.new()
        stock.mouse_filter=MOUSE_FILTER_IGNORE
        UI.place(stock,bundle,Rect2(-34 if active else 0,175*n,274,143))
        stock.rotation_degrees=[-3.0,2.0,-1.5][n]
        var rect:=Rect2(0,0,274,143)
        UI.paper_leaf(stock,rect,Mail.letter_tint(letter_id,n))
        var words:=Mail.period_name(n,english)
        var caption:=UI.label(stock,words,Rect2(6,45,262,48),26,Color("4b3426"))
        caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        caption.add_theme_font_override("font",UI.ACTION_FONT)
        caption.mouse_filter=MOUSE_FILTER_IGNORE
        stock.draw.connect(func():
            stock.draw_rect(Rect2(4,5,274,143),Color("38271655")))
        if active:
            var label:=UI.label(stock,host._tr("第 %d 封","Letter %d")%(n+1),Rect2(6,87,262,32),19,Color("74452d"))
            label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
            label.mouse_filter=MOUSE_FILTER_IGNORE
        else:stock.self_modulate=Color(.9,.9,.9)

func _finish_sheet()->void:
    if phase!=Phase.READING or page!=pages.size()-1:return
    if host.busy or host._modal_dismissing_id!=0 or stack.lifted or stack.held!=null:return
    host.sound.play("letter_fold")
    if sheet_index+1<manuscripts.size():
        read_sheets.append(manuscripts[sheet_index])
        sheet_index+=1
        paragraph_anchor=0
        page=0
        pages=[]
        _advance(Phase.FOLDED)
    else:on_finished.call(read_sheets+[manuscripts[sheet_index]])

func _advance(next_phase: Phase) -> void:
    phase = next_phase
    _build()

func _turn(direction: int) -> void:
    if is_instance_valid(stack):stack.turn(direction)

func _input(event: InputEvent) -> void:
    if is_instance_valid(enclosure_pocket) and enclosure_pocket.expanded():return
    if phase != Phase.READING or not is_instance_valid(host.modal) or get_parent()!=host.modal:return
    if host._modal_dismissing_id!=0:return
    if not is_instance_valid(stack) or not stack.is_visible_in_tree():return
    var step:=UI.paper_step(event,stack.leaves[stack.current])
    if step!=0:
        get_viewport().set_input_as_handled()
        _turn(step)
        return
    if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
        var direction:=-1 if event.is_action_pressed("ui_left") else 1
        var focus:=get_viewport().gui_get_focus_owner()
        var reply:=area.get_node_or_null("TownReply")
        if reply and reply.visible and focus and reply.is_ancestor_of(focus) and reply.choices.size()>1:
            reply._browse(direction)
        elif manuscripts.is_empty():stack.turn(direction)
        else:_turn(direction)
        get_viewport().set_input_as_handled()

func request_close() -> void:
    if is_instance_valid(enclosure_pocket) and enclosure_pocket.expanded():
        enclosure_pocket.put_back()
        return
    if get_parent() is PendingManuscript:
        if not _put_bookmark():
            host._show_save_problem(host.campaign.localized_error(host.campaign.journey.last_error))
            return
        host._clear_save_problem()
    host._dismiss_modal(true)

# The narrow wall between the window and the postcard carousel belongs to the left room.
# Use the rack's visibility so no paper floats over the adjoining workshop.
static func post_town_letter(game:Control,room:Control)->void:
    var rack:Control=room.postcard_rack
    if rack.has_node("TownLetter"):return
    var pin:=Button.new()
    pin.name="TownLetter"
    pin.flat=true
    pin.mouse_default_cursor_shape=CURSOR_POINTING_HAND
    var receipt:=SharingReply.bundle(game.campaign.journey.state)
    pin.accessibility_name=game._tr("重读《致 Solmere》","Read the letter to Solmere again") if receipt.is_empty() else game._tr("重读来自邻镇的回信","Reread the reply from the next town")
    for state:String in ["normal","hover","pressed","disabled","hover_pressed"]:
        pin.add_theme_stylebox_override(state,StyleBoxEmpty.new())
    pin.add_theme_stylebox_override("focus",UI.ink_focus(Color("fff0d72c")))
    UI.place(pin,rack,Rect2(1371,288,118,167))
    pin.scale=Vector2(.72,.72)
    var backing:=UI.panel(pin,Rect2(1,0,116,166),Color("99613f"))
    backing.mouse_filter=MOUSE_FILTER_IGNORE
    backing.add_theme_stylebox_override("panel",UI.style(Color("ba8658"),Color("89583b"),4))
    var leaf:=Control.new()
    leaf.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(leaf,pin,Rect2(9,15,100,139))
    var decision:Dictionary=game.campaign.journey.state.events.solmere.choices.get("6",{})
    var anchor:=clampf(float(decision.get("pin_ratio",.5)),.17,.83)
    var pivot:=Vector2(100.0*anchor,6)
    var rest_angle:=lerpf(4.0,-4.0,anchor) if decision.has("pin_ratio") else -2.0
    leaf.name="PostedSheet"
    leaf.pivot_offset=pivot
    leaf.rotation_degrees=rest_angle
    var shadow:=Mail.place(leaf,"thanks_sheet",Rect2(3,4,100,139))
    shadow.modulate=Color("4b291d60")
    Mail.place(leaf,"thanks_sheet",Rect2(0,0,100,139))
    var ink:=Label.new()
    ink.mouse_filter=MOUSE_FILTER_IGNORE
    ink.add_theme_font_override("font",Sheet.EN_HAND)
    ink.add_theme_font_size_override("font_size",18)
    ink.add_theme_color_override("font_color",Color("663e31"))
    ink.text="Solmere"
    UI.place(ink,leaf,Rect2(13,12,76,24))
    ink.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    var writing:=Control.new()
    writing.mouse_filter=MOUSE_FILTER_IGNORE
    UI.place(writing,leaf,Rect2(0,0,100,139))
    writing.draw.connect(func():
        var lengths:=[66,59,69,38,65,68,56,29]
        for j in lengths.size():
            var y:=43.0+8*j+(5 if j>3 else 0)
            writing.draw_line(Vector2(16,y),Vector2(16+lengths[j],y-.7),Color("805844ac"),2.0,true)
        writing.draw_line(Vector2(53,117),Vector2(81,116),Color("805844"),2.5,true)
        writing.draw_circle(pivot+Vector2(1,1),7,Color("64383188"))
        writing.draw_circle(pivot-Vector2(0,1),6,Color("9d5448"))
        writing.draw_circle(pivot-Vector2(2,3),2,Color("e89e79")))
    if receipt.is_empty() or "R16" in receipt.parts:
        preload("res://scripts/campaign/letter_ink.gd").impression(writing,"pencils",Vector2(29,115),34,-5,.96)
    if not receipt.get("attachments",[]).is_empty():
        var key:=str(receipt.attachments[0])
        if key in SharingReply.DRAWINGS and key in SharingReply.Art.ATLAS.data:
            var print_art:=TextureRect.new()
            print_art.name="PostedEnclosure"
            print_art.texture=SharingReply.Art.texture(key)
            print_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
            print_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
            print_art.mouse_filter=Control.MOUSE_FILTER_IGNORE
            UI.place(print_art,leaf,Rect2(53,82,54,54))
            print_art.rotation_degrees=-7.0
    TownReply.update_wall(game,pin)
    var lean:=func(active:bool):
        var prior:Tween=leaf.get_meta("sway") if leaf.has_meta("sway") else null
        if prior and prior.is_valid():prior.kill()
        var motion:=leaf.create_tween().set_trans(Tween.TRANS_SINE)
        leaf.set_meta("sway",motion)
        motion.tween_property(leaf,"rotation_degrees",rest_angle+3.5 if active else rest_angle,.16)
    pin.mouse_entered.connect(lean.bind(true))
    pin.mouse_exited.connect(lean.bind(false))
    pin.pressed.connect(func():
        if room.transitioning or room.room_index!=0 or game.busy or is_instance_valid(game.modal):return
        var overlay:Control=game._overlay(true,.42)
        overlay.name="PostedTownLetter"
        if pin.has_meta("reply_page"):
            overlay.set_meta("new_print",pin.get_meta("reply_page"))
            pin.remove_meta("reply_page")
            overlay.set_meta("reply_page",true)
        var viewer=(load("res://scripts/campaign/kept_letter_viewer.gd") as GDScript).new()
        UI.place(viewer,overlay,Rect2(0,0,1600,900))
        viewer.configure(game,"solmere")
        game.sound.play("paper",-6.0))
