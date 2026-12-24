extends RefCounted
const UI = preload("res://scripts/ui/paper_ui.gd")
const Marks = preload("res://scripts/campaign/task_impressions.gd")
const STOCK = "res://assets/authoring/task_slips_20261206/"
const REGIONS = {
    "plain": Rect2(704,284,511,513), "lemon": Rect2(705,283,511,513),
    "clipped": Rect2(688,181,558,636), "rows": Rect2(769,394,405,78)
}
const FRONT := Rect2(705,284,510,511)
# Circle centres measured on the supplied clipped task sheet.
const ROW_CHECK_Y := [431.0,559.0,685.0]
const ROW_CHECK_X := 1153.5
const ROW_TOP := [397.0,523.0,653.0]
const HUD_SCALE := .420
const HUD_INK := 21
const HUD_MIN_INK := 19
const HUD_HEADING := 21
# A 21-point line needs 32 logical pixels. Centre it inside the
# original 78-pixel ruling, including the rows that hold a check.
const HUD_ROW_HEIGHT := 77.0
const HUD_ROW_CENTERS := [433.0,557.0,689.0]
# Insets in the supplied 1920px art. Keep a clear channel between ink and tick.
const HUD_TEXT_LEFT := 783.0
const HUD_TEXT_RIGHT := 1130.0
const COMPLETION_INK := Color("396557")
const CHECKLIST_INK := 22
const ROW_LABEL_WIDTH := 335.0
const ROW_TEXT_HEIGHT := 72.0
const LINES_PER_ROW := 2
static var stock:Dictionary={}
static var clipped_mask:BitMap
const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")

static func prepare_clipped()->void:
    if not stock.has("clipped"):
        Bitmap.prepare_image(STOCK+"clipped.png",false,Rect2i(REGIONS.clipped))


class TaskPreview extends TextureButton:
    var campaign:Node
    var rows:Array[Label]=[]
    var tick:Control
    var transition:Tween
    var day:=0
    var condensed:FontVariation

    func show_current(current_day:int)->void:
        # Several actions can save behind the same dialogue or receipt.
        # Check the latest one once. All marks remain in the day's history.
        if day!=current_day or campaign.task_hud_checks.size()>1:
            if transition:transition.kill()
            transition=null
            set_process(false)
            day=current_day
            if campaign.task_hud_checks.size()>1:
                var latest:String=campaign.task_hud_checks.back()
                campaign.task_hud_checks.clear()
                campaign.task_hud_checks.append(latest)
        if transition:return
        if campaign.task_hud_checks.is_empty():
            _print(campaign.task_hud_text,false)
            return
        _print(campaign.task_hud_checks.front(),true)
        transition=create_tween()
        # Write the two strokes on the printed circle only after a saved action.
        _trace(.0)
        transition.tween_method(_trace,0.0,1.0,.23).set_trans(Tween.TRANS_SINE)
        transition.tween_interval(.49)
        transition.tween_method(_ink_opacity,1.0,0.0,.16)
        transition.tween_callback(func():
            campaign.task_hud_checks.pop_front()
            _print(campaign.task_hud_text,false)
            _ink_opacity(0.0))
        transition.tween_method(_ink_opacity,0.0,1.0,.20)
        transition.finished.connect(func():
            transition=null
            set_process(false)
            show_current(day))
        set_process(true)
        _process(0.0)

    func _process(_delta:float)->void:
        if not transition:return
        # A close-up can cover the slip immediately after the save.
        var can_see_slip:=is_visible_in_tree() and not is_instance_valid(campaign.host.modal)
        if can_see_slip and not transition.is_running():
            transition.play()
        elif not can_see_slip and transition.is_running():
            transition.pause()

    func _trace(amount:float)->void:
        tick.set_meta("ink_fraction",amount)
        tick.queue_redraw()

    func _ink_opacity(opacity:float)->void:
        for label:Label in rows:label.modulate.a=opacity
        tick.modulate.a=opacity

    func _print(task:String,checked:bool)->void:
        tick.visible=checked
        _ink_opacity(1.0)
        var sample:=rows[0]
        var points:=HUD_INK
        var face:Font=UI.ACTION_FONT
        var locale:String=campaign.host.preferences.values.language
        var layout:=TextParagraph.new()
        layout.width=sample.size.x-2.0
        layout.break_flags=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
        # DynaPuff has a drawn width axis. Use it only when it saves a row.
        # A deliberate break (place / action) is never collapsed.
        var goal:=task.count("\n")+1
        var fewest:=task.length()+2
        var faces:Array[Font]=[UI.ACTION_FONT]
        if locale=="en":
            if condensed==null:
                condensed=UI.ACTION_FONT.duplicate() as FontVariation
                var axes:=condensed.variation_opentype.duplicate()
                axes[0x77647468]=82.0 # OpenType wdth
                condensed.variation_opentype=axes
            faces.append(condensed)
        for candidate in range(HUD_INK,HUD_MIN_INK-1,-1):
            for font:Font in faces:
                _shape(layout,task,candidate,font,locale)
                if layout.get_line_count()<fewest:
                    points=candidate
                    face=font
                    fewest=layout.get_line_count()
                if fewest<=goal:break
            if fewest<=goal:break
        _shape(layout,task,points,face,locale)
        sample.add_theme_font_override("font",face)
        sample.add_theme_font_size_override("font_size",points)
        var lines_per_row:=2 if 2.0*sample.get_line_height()<=sample.size.y else 1
        var capacity:=rows.size()*lines_per_row
        for i in rows.size():
            var label:=rows[i]
            label.add_theme_font_override("font",face)
            label.add_theme_font_size_override("font_size",points)
            label.add_theme_color_override("font_color",COMPLETION_INK if checked else Color("604838"))
            var lines:=PackedStringArray()
            for index in range(i*lines_per_row,mini((i+1)*lines_per_row,layout.get_line_count())):
                var span:=layout.get_line_range(index)
                var line:=task.substr(span.x,span.y-span.x).strip_edges()
                if index==capacity-1 and layout.get_line_count()>capacity:
                    while not line.is_empty() and face.get_string_size(line+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>layout.width:
                        line=line.left(line.length()-1).strip_edges()
                    line+="…"
                lines.append(line)
            label.text="\n".join(lines)

    func _shape(layout:TextParagraph,task:String,points:int,face:Font,locale:String)->void:
        layout.clear()
        layout.add_string(task,face,points,locale)

static func texture(kind:String)->Texture2D:
    if stock.has(kind):return stock[kind]
    var cut:Image
    if kind=="clipped":
        cut=Bitmap.take_image(STOCK+"clipped.png",false,Rect2i(REGIONS.clipped))
        if cut==null or cut.is_empty():return null
    else:
        var image:=Image.new()
        if image.load_png_from_buffer(FileAccess.get_file_as_bytes(STOCK+kind+".png"))!=OK:return null
        cut=image.get_region(Rect2i(REGIONS[kind]))
    if kind=="clipped":
        clipped_mask=BitMap.new()
        clipped_mask.create_from_image_alpha(cut,.45)
    var result:=ImageTexture.create_from_image(cut)
    stock[kind]=result
    return result

# Use the font’s shaped line boundaries, including CJK and wrapped long words.
static func _row_text(text:String,language:String)->Array[String]:
    var layout:=TextParagraph.new()
    layout.width=ROW_LABEL_WIDTH-3
    layout.break_flags=TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
    layout.add_string(text,UI.ACTION_FONT,CHECKLIST_INK,language)
    var pieces:Array[String]=[]
    var line:=0
    while line<layout.get_line_count():
        var start:=layout.get_line_range(line).x
        var next:=line+LINES_PER_ROW
        # A short final line belongs with the line before it, never in a
        # separate checklist row of its own. Keep the shaped word boundaries.
        if layout.get_line_count()==next+1 and layout.get_line_width(next)<ROW_LABEL_WIDTH*.44:
            next-=1
        var end:=layout.get_line_range(next).x if next<layout.get_line_count() else text.length()
        pieces.append(text.substr(start,end-start).strip_edges())
        line=next
    if pieces.is_empty():pieces.append(text)
    return pieces

static func mount(bar:Control,campaign:Node)->void:
    var button:=TaskPreview.new()
    button.name="OpenTasks"
    button.campaign=campaign
    button.set_process(false)
    button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    var art:=texture("clipped")
    button.texture_normal=art
    button.ignore_texture_size=true
    button.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    button.texture_click_mask=clipped_mask
    # Both counter rooms share this bar. Leave the centre of the street
    # door (250, 377.5) and the route back to the counter clear.
    var left:=10 if campaign.host.view=="post_office_room" else 33
    UI.place(button,bar,Rect2(Vector2(left,132),art.get_size()*HUD_SCALE))
    var row:=Rect2((Vector2(808,322)-REGIONS.clipped.position)*HUD_SCALE,Vector2(353,54)*HUD_SCALE)
    var caption:=UI.paper_heading(button,"",row,HUD_HEADING)
    caption.name="TaskCaption"
    UI.contain_caption(caption)
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    for i in ROW_CHECK_Y.size():
        var box:=Rect2(HUD_TEXT_LEFT,HUD_ROW_CENTERS[i]-HUD_ROW_HEIGHT*.5,HUD_TEXT_RIGHT-HUD_TEXT_LEFT,HUD_ROW_HEIGHT)
        var line:=UI.label(button,"",Rect2((box.position-REGIONS.clipped.position)*HUD_SCALE,box.size*HUD_SCALE),HUD_INK,Color("604838"))
        line.name="TaskPreview%d"%i
        line.mouse_filter=Control.MOUSE_FILTER_IGNORE
        line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        line.autowrap_mode=TextServer.AUTOWRAP_OFF
        line.add_theme_font_override("font",UI.ACTION_FONT)
        line.add_theme_constant_override("line_spacing",0)
        line.clip_text=true
        button.rows.append(line)
    button.tick=_check_mark(button,0,HUD_SCALE,"TaskHudCompletionTick")
    button.tick.hide()
    button.pressed.connect(campaign.host._quickbar_action.bind("tasks"))
    var shade := func():
        var active := button.has_focus() or button.is_hovered()
        button.modulate = Color(.83,.79,.70) if button.button_pressed else (Color(1.08,1.06,1) if active else Color.WHITE)
    for change: Signal in [button.mouse_entered,button.mouse_exited,button.focus_entered,button.focus_exited,button.button_down,button.button_up]:
        change.connect(shade)
    bar._link_focus()
    refresh(button,campaign)

static func refresh(button:TaskPreview,campaign:Node)->void:
    var locale:String=campaign.host.preferences.values.language
    if campaign.get_meta("task_preview_language",locale)!=locale:
        campaign.task_hud_checks.clear()
        if button.transition:button.transition.kill()
        button.transition=null
        button.set_process(false)
    campaign.set_meta("task_preview_language",locale)
    var title:String=campaign.host._tr("任务单","Task slip")
    var task:String=campaign._task_summary() if campaign.active() else ""
    button.accessibility_name=title+" · T"
    if not task.is_empty():button.accessibility_name+=" · "+task
    button.tooltip_text=""
    button.accessibility_description=task
    button.set_meta("current_task",task)
    var heading:=button.get_node("TaskCaption") as Label
    var day:=int(campaign.journey.state.get("day",0))
    heading.text=campaign.host._tr("第 %d 天 · 任务","Day %d · Tasks")%day if campaign.active() else title
    # Reserve the entire first shaded row, including the font's descenders.
    var title_height:=maxf(heading.size.y,heading.get_combined_minimum_size().y)
    heading.position.y=button.rows[0].position.y-title_height-2.0
    if campaign.task_hud_day!=day:
        campaign.task_hud_checks.clear()
        campaign.task_hud_day=day
    campaign.task_hud_text=campaign._short_task(task) if campaign.active() else ""
    campaign.task_hud_mark=campaign._task_hud_expected_mark() if campaign.active() else ""
    button.show_current(day)

static func _check_mark(parent:Control,row:int,scale:float,mark_name:String)->Control:
    var tick:=Control.new()
    tick.name=mark_name
    tick.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var center:=(Vector2(ROW_CHECK_X,ROW_CHECK_Y[row])-REGIONS.clipped.position)*scale
    var extent:=Vector2(26,26)*scale
    UI.place(tick,parent,Rect2(center-extent*.5,extent))
    if mark_name=="TaskHudCompletionTick":
        tick.draw.connect(func():UI.draw_check(tick,tick.size*.5,scale*1.65,float(tick.get_meta("ink_fraction",1.0))))
    else:
        tick.draw.connect(func():UI.draw_check(tick,tick.size*.5,scale))
    return tick

class MailLine extends Button:
    # Follow the original right-hand circle. Keep it empty for a pending task
    # until the player points to the row, so a link never reads as a check.
    var circle:Vector2

    func _draw()->void:
        if disabled or not (is_hovered() or has_focus(true)):return
        var ink:=Color("385f54")
        var tip:=circle+Vector2(2 if get_draw_mode()==DRAW_PRESSED else 0,0)
        draw_line(tip+Vector2(-7,0),tip+Vector2(6,0),ink,2.6,true)
        draw_polyline(PackedVector2Array([tip+Vector2(0,-6),tip+Vector2(6,0),tip+Vector2(0,6)]),ink,2.6,true)

class TaskSheet extends TextureRect:
    func _input(event:InputEvent)->void:
        if not event is InputEventMouseButton:return
        var direction:=UI.paper_step(event,self)
        if not direction:return
        var arrow:=get_node_or_null("NextTaskPage" if direction>0 else "PreviousTaskPage") as Button
        if arrow==null:return
        get_viewport().set_input_as_handled()
        if not arrow.disabled:arrow.pressed.emit()

static func open(campaign:Node,bookmark:Dictionary={})->void:
    var host:Control=campaign.host
    var root:Control=host._overlay(false,.20,true)
    root.name="CampaignTasks"
    root.set_meta("paper_overlay",false) # Close the flat sheet in place.
    # Keep only the detour in memory. A fresh opening or a different job
    # starts on the front, with both optional questions folded again.
    var page:=0
    if not bookmark.is_empty() and bookmark.token==campaign.journey.token() and bookmark.day==campaign.journey.state.day:
        page=bookmark.page
        for key:String in ["asked_route","asked_suitcase"]:
            if bookmark[key]:root.set_meta(key,true)
    _show_page(campaign,root,page)

static func _show_page(campaign:Node,root:Control,page_index:int,forward:bool=true)->void:
    var host:Control=campaign.host
    var journey=campaign.journey
    var region:Rect2=REGIONS.clipped
    var rows:Array[String]=[campaign._task_summary()]
    var active_id:String = journey.current_id()
    var counter_label:String=campaign.counter_work_label()
    var action_row:Button
    var mail_ids:Array[String]=[active_id if active_id not in campaign.State.PERSONAL_LETTERS and campaign.has_current_bag_item() else ""]
    var suggestion:String=campaign.route_suggestion()
    var ask_row:=-1
    if not suggestion.is_empty():
        if root.get_meta("asked_route",false):
            rows.append(suggestion)
        else:
            ask_row=rows.size()
            rows.append(host._tr("去哪儿问问？","Where could I ask?"))
        mail_ids.append("")
    var investigation:Dictionary=preload("res://data/campaign/inspection_pages.json").data.get(journey.token(),{})
    # Don't describe a hidden page or ask an already settled question.
    # Irene's envelope must stay closed during the address check.
    var step:Dictionary=journey.current_step()
    var here:bool=campaign.can_inspect_here() or (host.view in host.SHOP_INTERIORS and host.view==step.get("place",""))
    if here and not investigation.is_empty() and not campaign._awaiting_pickup() and journey.token()!="war_letter:0":
        var seen:Array=journey.work(active_id).get("answer",{}).get("seen",[])
        var question:String=investigation.question[int(host.preferences.values.language=="en")]
        if (seen.is_empty() or seen.size()<step.get("pages",[]).size()) and question not in rows:
            rows.append(question)
            mail_ids.append("")
    for item:Dictionary in journey.catalog.events:
        var progress:Dictionary=journey.state.events[item.id]
        if item.id in campaign.State.PERSONAL_LETTERS:continue
        if item.id!=journey.current_id() and progress.get("collected",false) and not progress.done:
            rows.append(host._bag_mail_label(str(item.id),item))
            mail_ids.append(str(item.id))
    if not active_id.is_empty() and active_id not in campaign.State.PERSONAL_LETTERS:
        var facts:Array=campaign._observed_facts(active_id,host.preferences.values.language=="en")
        if not facts.is_empty():
            rows.append(str(facts.back()))
            mail_ids.append("")
    # The suitcase is optional. A direction for it can point the opposite
    # way to today's delivery. Only unfold that clue on this open sheet.
    var box_row:=-1
    var words:=preload("res://scripts/campaign/heirloom_words.gd")
    var box_clue:String=words.trail(journey,host.preferences.values.language=="en")
    if not box_clue.is_empty():
        if not root.get_meta("asked_suitcase",false):
            box_row=rows.size()
            rows.append(host._tr("遗物箱线索","Suitcase hint"))
        elif host.view=="postal_loft" and not words.collected(journey):
            rows.append(host._tr("外婆的手提箱在书桌右边。","Grandma’s suitcase is to the right of the desk."))
        else:
            rows.append(box_clue)
        mail_ids.append("")
    var marks: Array = journey.state.get("task_marks",{}).get(str(int(journey.state.day)),[])
    var last_mark_row := -1
    if not marks.is_empty():
        last_mark_row=rows.size()
        rows.append(Marks.describe(campaign,str(marks.back())))
    var slots:Array[Dictionary]=[]
    for entry in rows.size():
        var text:=rows[entry]
        var pieces:=_row_text(text,str(host.preferences.values.language))
        for part in pieces.size():
            slots.append({"entry":entry,"text":pieces[part],"first":part==0})
    var page_size:=ROW_TOP.size()
    var page_count:=ceili(float(slots.size())/page_size)
    page_index=clampi(page_index,0,page_count-1)
    var first:=page_index*page_size
    var previous:=root.get_node_or_null("TaskSlip")
    if previous:
        root.remove_child(previous)
        previous.queue_free()
    var visible_rows:=mini(page_size, slots.size()-first)
    var paper:=TaskSheet.new()
    paper.name="TaskSlip"
    paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
    root.add_child(paper)
    paper.texture=texture("clipped")
    paper.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    paper.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    paper.position=region.position+Vector2(800,456)-FRONT.get_center()
    paper.size=region.size
    UI.reading_scale(paper,1.22)
    var captions:Array[Label]=[]
    for i in visible_rows:
        var slot:=slots[first+i]
        var entry:int=slot.entry
        var center_y:float=ROW_CHECK_Y[i]-region.position.y
        var caption:=UI.label(paper,"",Rect2(794-region.position.x,center_y-ROW_TEXT_HEIGHT*.5,ROW_LABEL_WIDTH,ROW_TEXT_HEIGHT),CHECKLIST_INK)
        caption.name="CurrentTask" if entry==0 else "PendingTask%d"%entry
        if not slot.first:caption.name="TaskContinuation%d"%(first+i)
        caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        caption.add_theme_font_override("font",UI.ACTION_FONT)
        caption.add_theme_constant_override("line_spacing",3)
        caption.clip_text=true
        caption.text=slot.text
        if entry==ask_row or entry==box_row:
            caption.hide()
            var is_route:=entry==ask_row
            var ask:=UI.tool_action(paper,slot.text,Rect2(caption.position+Vector2(0,5),Vector2(ROW_LABEL_WIDTH,ROW_TEXT_HEIGHT-10)),func():
                root.set_meta("asked_route" if is_route else "asked_suitcase",true)
                _show_page(campaign,root,page_index))
            ask.name="AskForDirection" if is_route else "AskForSuitcase"
            continue
        # Balance two lines using the actual face and wrapping rules. Keep
        # all characters intact, including player names and authored breaks.
        if caption.get_line_count()==2 and not caption.text.contains("\n"):
            for ratio in [.72,.84,.93,1.0]:
                caption.size.x=roundf(ROW_LABEL_WIDTH*ratio)
                if caption.get_line_count()==2:break
        captions.append(caption)
        if entry==last_mark_row:
            caption.add_theme_color_override("font_color",Color("396557"))
        if entry==last_mark_row and slot.first:
            caption.name="LastTaskMark"
            _check_mark(paper,i,1.0,"TaskCompletionTick")
        if slot.first and entry<mail_ids.size() and not mail_ids[entry].is_empty():
            var label_text:String = host._bag_mail_label(mail_ids[entry],journey.event(mail_ids[entry]))
            var pick := MailLine.new()
            preload("res://scripts/campaign/daily_mail_desk.gd").bare(pick)
            pick.name = "FindMail_" + mail_ids[entry]
            pick.accessibility_name = host._tr("在背包里看%s","Find %s in the bag") % label_text
            pick.accessibility_description=rows[entry]
            pick.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
            # Follow the painted row, leaving equal paper insets at either
            # end. The first character stays clear of the hover tint's edge.
            var target:=Rect2(Vector2(775,ROW_TOP[i])-region.position,Vector2(393,72))
            UI.place(pick,paper,target)
            pick.circle=Vector2(ROW_CHECK_X-region.position.x,center_y)-pick.position
            pick.add_theme_stylebox_override("pressed",UI.ink_focus(Color("42675434")))
            pick.add_theme_stylebox_override("focus",UI.ink_focus(Color("8d68412b")))
            pick.add_theme_stylebox_override("hover",UI.ink_focus(Color("8d684119")))
            if entry==0 and (not counter_label.is_empty() or journey.token()=="music_found:0"):
                # Before finding the card there is nothing to find in the bag.
                action_row=pick
            else:
                pick.pressed.connect(host._bag.bind(mail_ids[entry],true,true))
    # Keep the printed title, navigation and close tab in separate columns.
    var title_box:=Rect2(760,342,206,44) if page_count>1 else Rect2(808,342,293,44)
    title_box.position-=region.position
    var title:=UI.paper_heading(paper,"",title_box,26 if page_count>1 else 28)
    title.name="TaskSlipHeading"
    UI.contain_caption(title)
    title.text=host._tr("第 %d 天 · 任务","Day %d · Tasks")%int(journey.state.day)
    if not marks.is_empty():
        var tally_pos:=Vector2(728,738)
        var tally:=UI.label(paper,"",Rect2(tally_pos-region.position,Vector2(137,36)),20,Color("396557"))
        tally.name="DailyTaskMarks"
        tally.add_theme_font_override("font",UI.ACTION_FONT)
        tally.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        UI.contain_caption(tally)
        tally.text=host._tr("已办 %d 件","%d done")%marks.size()
    title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    var close:=UI.tool_close(paper,Vector2(1136,320)-region.position,host._dismiss_modal.bind(true))
    close.name="CloseTaskSlip"
    close.accessibility_name=host._tr("合上任务单","Put the task slip away")
    var current:Dictionary=journey.current_step()
    var away:bool=not current.is_empty() and not campaign.at(str(current.place))
    var resume:=open.bind(campaign,{"token":journey.token(),"day":journey.state.day,"page":page_index,
        "asked_route":root.get_meta("asked_route",false),"asked_suitcase":root.get_meta("asked_suitcase",false)})
    var next_action:Callable=campaign.satchel
    var caption_text:String=host._tr("背包","Bag")
    var room:int=campaign.task_room()
    var stairs:String=campaign.task_stairs()
    var action_name:="TasksToBag"
    # Reopen the same physical envelope at its saved state, without
    # extracting the pages or performing the optional address comparison.
    var irene:bool=host.view=="post_office_room" and room<0 and journey.token()=="war_letter:1"
    var resume_reading:=false
    if room>=0:
        caption_text=host._tr("去柜台","Counter") if room==0 else host._tr("去工作间","Workroom")
        if room==1 and campaign.writing_reply():caption_text=host._tr("书信事务所","Letter Office")
        next_action=campaign.go_to_task_room
        action_name="TasksToRoom"
    elif host.view=="post_office_room" and host.post_office_room_index==1 and campaign.writing_reply():
        caption_text=host._tr("坐到桌前","Take a seat")
        next_action=campaign.open_current
        action_name="TasksToSeat"
    elif not stairs.is_empty():
        caption_text=host._tr("上楼","Upstairs") if stairs=="up" else host._tr("下楼","Downstairs")
        next_action=campaign.follow_task_stairs.bind(stairs)
        action_name="TasksUpstairs" if stairs=="up" else "TasksDownstairs"
    elif away and host.view!="postal_loft":
        action_name="TasksToMap"
        caption_text=host._tr("地图","Map")
        next_action=host._map.bind(resume,false)
    elif not counter_label.is_empty():
        action_name="TasksToInspect"
        caption_text=counter_label
        next_action=campaign.open_current
    elif journey.token()=="music_found:0" and campaign.at("chess_stall"):
        action_name="TasksToInspect"
        caption_text=host._tr("走近贺卡","Approach")
        next_action=campaign.open_current
    elif irene:
        action_name="TasksToInspect"
        var reading:Dictionary=journey.work("war_letter").get("answer",{})
        resume_reading=reading.get("extracted",false)
        caption_text=host._tr("继续读信","Resume") if resume_reading else host._tr("查看信封","Envelope")
        next_action=campaign.open_current
    elif campaign.can_inspect_here():
        action_name="TasksToInspect"
        caption_text=host._tr("到柜台查看","Inspect mail")
        next_action=campaign.open_current
    var bag:=UI.tool_action(paper,caption_text,Rect2(Vector2(874,729)-region.position,Vector2(159,52)),next_action)
    UI.fit_action(bag,24)
    if resume_reading:
        bag.accessibility_name=host._tr("继续读艾琳的信","Resume reading Irene’s letter")
    bag.name=action_name
    if action_row!=null:
        action_row.accessibility_name=caption_text
        action_row.pressed.connect(next_action)
    root.set_meta("resume_task_sheet",resume)
    var notes:=UI.tool_action(paper,host._tr("随信手记","Notes"),Rect2(Vector2(1046,729)-region.position,Vector2(160,52)),campaign.show_mail_records.bind(0.0,false,0.0,resume))
    notes.name="OpenMailRecords"
    notes.accessibility_name=host._tr("随信手记","Field notes")
    if page_count>1:
        var nav:=Vector2(974,340)-region.position
        var prev:=UI.ink_action(paper,"◀",Rect2(nav,Vector2(45,46)),_show_page.bind(campaign,root,page_index-1,false))
        prev.name="PreviousTaskPage"
        prev.accessibility_name=host._tr("上一页","Previous page")
        prev.disabled=page_index==0
        _page_shortcut(prev,KEY_PAGEUP)
        var count:=UI.label(paper,"",Rect2(nav+Vector2(49,0),Vector2(54,46)),18)
        count.add_theme_font_override("font",UI.ACTION_FONT)
        UI.contain_caption(count)
        count.text="%d / %d"%[page_index+1,page_count]
        count.name="TaskPageNumber"
        count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        var next:=UI.ink_action(paper,"▶",Rect2(nav+Vector2(107,0),Vector2(45,46)),_show_page.bind(campaign,root,page_index+1))
        next.name="NextTaskPage"
        next.accessibility_name=host._tr("下一页","Next page")
        next.disabled=page_index+1==page_count
        _page_shortcut(next,KEY_PAGEDOWN)
        if previous:
            (prev if next.disabled or (not forward and not prev.disabled) else next).grab_focus()
    if previous==null:
        preload("res://scripts/ui/paper_presentation.gd").fade_in(paper)
    else:
        # Keep the clip, footer and hit targets fixed during fast paging.
        var ink:=paper.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        for caption:Label in captions:
            caption.modulate.a=.60
            ink.tween_property(caption,"modulate:a",1.0,.13)

static func _page_shortcut(button:Button,key:Key)->void:
    var press:=InputEventKey.new()
    press.keycode=key
    button.shortcut=Shortcut.new()
    button.shortcut.events=[press]
