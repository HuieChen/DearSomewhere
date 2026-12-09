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
const HUD_SCALE := .31
const HUD_INK := 15
const CHECKLIST_INK := 22
const ROW_LABEL_WIDTH := 335.0
const ROW_TEXT_HEIGHT := 72.0
const LINES_PER_ROW := 2
static var stock:Dictionary={}
static var clipped_mask:BitMap

static func texture(kind:String)->Texture2D:
    if stock.has(kind):return stock[kind]
    var image:=Image.new()
    if image.load_png_from_buffer(FileAccess.get_file_as_bytes(STOCK+kind+".png"))!=OK:return null
    var cut:=image.get_region(Rect2i(REGIONS[kind]))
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
    for line in range(0,layout.get_line_count(),LINES_PER_ROW):
        var start:=layout.get_line_range(line).x
        var next:=line+LINES_PER_ROW
        var end:=layout.get_line_range(next).x if next<layout.get_line_count() else text.length()
        pieces.append(text.substr(start,end-start).strip_edges())
    if pieces.is_empty():pieces.append(text)
    return pieces

static func mount(bar:Control,campaign:Node)->void:
    var button:=TextureButton.new()
    button.name="OpenTasks"
    button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    var art:=texture("clipped")
    button.texture_normal=art
    preload("res://scripts/ui/paper_fibre.gd").on_stock(button)
    button.ignore_texture_size=true
    button.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    button.texture_click_mask=clipped_mask
    UI.place(button,bar,Rect2(Vector2(36,124),art.get_size()*HUD_SCALE))
    var row:=Rect2((Vector2(759,321)-REGIONS.clipped.position)*HUD_SCALE,Vector2(372,70)*HUD_SCALE)
    var caption:=UI.label(button,"",row,HUD_INK,Color("604838"))
    caption.name="TaskCaption"
    UI.contain_caption(caption)
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    caption.add_theme_font_override("font",UI.ACTION_FONT)
    for i in ROW_CHECK_Y.size():
        var box:=Rect2(795,ROW_CHECK_Y[i]-54,330,108)
        var line:=UI.label(button,"",Rect2((box.position-REGIONS.clipped.position)*HUD_SCALE,box.size*HUD_SCALE),16,Color("604838"))
        line.name="TaskPreview%d"%i
        line.mouse_filter=Control.MOUSE_FILTER_IGNORE
        line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        line.autowrap_mode=TextServer.AUTOWRAP_OFF
        line.add_theme_font_override("font",UI.ACTION_FONT)
        line.add_theme_constant_override("line_spacing",0)
        line.clip_text=true
    button.pressed.connect(campaign.host._quickbar_action.bind("tasks"))
    var shade := func():
        var active := button.has_focus() or button.is_hovered()
        button.modulate = Color(.83,.79,.70) if button.button_pressed else (Color(1.08,1.06,1) if active else Color.WHITE)
    for change: Signal in [button.mouse_entered,button.mouse_exited,button.focus_entered,button.focus_exited,button.button_down,button.button_up]:
        change.connect(shade)
    bar._link_focus()
    refresh(button,campaign)

static func refresh(button:TextureButton,campaign:Node)->void:
    var title:String=campaign.host._tr("任务单","Task slip")
    var task:String=campaign._task_summary() if campaign.active() else ""
    button.accessibility_name=title+" · T"
    if not task.is_empty():button.accessibility_name+=" · "+task
    button.tooltip_text=title+" (T)" if task.is_empty() else title+" (T)\n"+task
    button.accessibility_description=task
    button.set_meta("current_task",task)
    var heading:=button.get_node("TaskCaption") as Label
    heading.text=campaign.host._tr("第 %d 天 · 任务","Day %d · Tasks")%int(campaign.journey.state.day) if campaign.active() else title
    var layout:=TextParagraph.new()
    layout.width=330*HUD_SCALE-2
    layout.break_flags=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
    var points:=15
    var language:String=campaign.host.preferences.values.language
    var sample:=button.get_node("TaskPreview0") as Label
    while true:
        sample.add_theme_font_size_override("font_size",points)
        layout.clear()
        layout.add_string(task,UI.ACTION_FONT,points,language)
        if (layout.get_line_count()<=6 and sample.get_line_height()*2<=sample.size.y) or points==12:break
        points-=1
    for i in ROW_CHECK_Y.size():
        var label:=button.get_node("TaskPreview%d"%i) as Label
        label.add_theme_font_size_override("font_size",points)
        var lines:=PackedStringArray()
        for index in range(i*2,mini(i*2+2,layout.get_line_count())):
            var span:=layout.get_line_range(index)
            var line:=task.substr(span.x,span.y-span.x).strip_edges()
            if index==5 and layout.get_line_count()>6:line=line.left(maxi(1,line.length()-2))+"…"
            lines.append(line)
        label.text="\n".join(lines)

static func open(campaign:Node)->void:
    var host:Control=campaign.host
    var root:Control=host._overlay(false,.20,true)
    root.name="CampaignTasks"
    root.set_meta("paper_overlay",false) # Close the flat sheet in place.
    _show_page(campaign,root,0)

static func _show_page(campaign:Node,root:Control,page_index:int,forward:bool=true)->void:
    var host:Control=campaign.host
    var journey=campaign.journey
    var region:Rect2=REGIONS.clipped
    var rows:Array[String]=[campaign._task_summary()]
    var active_id:String = journey.current_id()
    var mail_ids:Array[String]=[active_id if active_id not in campaign.State.PERSONAL_LETTERS and campaign.has_current_bag_item() else ""]
    var investigation:Dictionary=preload("res://data/campaign/inspection_pages.json").data.get(journey.token(),{})
    if not investigation.is_empty() and not campaign._awaiting_pickup():
        rows.append(investigation.question[int(host.preferences.values.language=="en")])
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
            rows.append(host._tr("我看见的：","I noticed: ")+str(facts.back()))
            mail_ids.append("")
    var box_clue:String=preload("res://scripts/campaign/heirloom_words.gd").trail(journey,host.preferences.values.language=="en")
    if not box_clue.is_empty():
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
        if entry==last_mark_row:text=host._tr("办妥 · ", "Done · ")+text
        var pieces:=_row_text(text,str(host.preferences.values.language))
        for part in pieces.size():
            slots.append({"entry":entry,"text":pieces[part],"first":part==0})
    var page_size:=ROW_TOP.size()
    var page_count:=ceili(float(slots.size())/page_size)
    var first:=page_index*page_size
    if first < 0 or first >= slots.size():return
    var previous:=root.get_node_or_null("TaskSlip")
    if previous:
        root.remove_child(previous)
        previous.queue_free()
    var visible_rows:=mini(page_size, slots.size()-first)
    var paper:=TextureRect.new()
    paper.name="TaskSlip"
    paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
    root.add_child(paper)
    paper.texture=texture("clipped")
    preload("res://scripts/ui/paper_fibre.gd").on_stock(paper)
    paper.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    paper.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    paper.position=region.position+Vector2(800,456)-FRONT.get_center()
    paper.size=region.size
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
        if entry==last_mark_row:
            caption.add_theme_color_override("font_color",Color("396557"))
        if entry==last_mark_row and slot.first:
            caption.name="LastTaskMark"
            var tick:=Control.new()
            tick.name="TaskCompletionTick"
            var tick_size:=Vector2(26,26)
            var center:=Vector2(ROW_CHECK_X,ROW_CHECK_Y[i])-region.position
            UI.place(tick,paper,Rect2(center-tick_size*.5,tick_size))
            tick.mouse_filter=Control.MOUSE_FILTER_IGNORE
            tick.draw.connect(func():
                var ink:=Color("396557")
                var stroke:=PackedVector2Array([Vector2(6.5,13),Vector2(11,17.5),Vector2(19.5,8.5)])
                tick.draw_polyline(stroke,ink,2.7,true)
                for point:Vector2 in stroke:
                    tick.draw_circle(point,1.35,ink,true,-1,true))
        if slot.first and entry<mail_ids.size() and not mail_ids[entry].is_empty():
            var label_text:String = host._bag_mail_label(mail_ids[entry],journey.event(mail_ids[entry]))
            var pick := Button.new()
            preload("res://scripts/campaign/daily_mail_desk.gd").bare(pick)
            pick.name = "FindMail_" + mail_ids[entry]
            pick.accessibility_name = host._tr("在邮袋里看%s","Find %s in the mailbag") % label_text
            pick.tooltip_text = rows[entry] + "\n" + pick.accessibility_name
            pick.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
            UI.place(pick,paper,caption.get_rect())
            pick.add_theme_stylebox_override("focus",UI.ink_focus(Color("8d68412b")))
            pick.add_theme_stylebox_override("hover",UI.ink_focus(Color("8d684119")))
            pick.pressed.connect(host._bag.bind(mail_ids[entry],true,true))
    var title:=UI.label(paper,"",Rect2(Vector2(777 if page_count>1 else 808,344)-region.position,Vector2(222 if page_count>1 else 293,43)),28)
    title.name="TaskSlipHeading"
    UI.contain_caption(title)
    title.text=host._tr("第 %d 天 · 任务","Day %d · Tasks")%int(journey.state.day)
    if not marks.is_empty():
        var tally_pos:=Vector2(739,741)
        var tally:=UI.label(paper,"",Rect2(tally_pos-region.position,Vector2(143,34)),17,Color("396557"))
        tally.name="DailyTaskMarks"
        tally.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        UI.contain_caption(tally)
        tally.text=host._tr("今日办妥 %d 项","%d done today")%marks.size()
    title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    var close:=UI.ink_action(paper,"×",Rect2(Vector2(1151,342)-region.position,Vector2(44,45)),host._dismiss_modal.bind(true))
    close.name="CloseTaskSlip"
    close.accessibility_name=host._tr("合上任务单","Put the task slip away")
    close.add_theme_font_size_override("font_size", 26)
    var current:Dictionary=journey.current_step()
    var away:bool=not current.is_empty() and not campaign.at(str(current.place))
    var next_action:Callable=campaign.satchel
    var caption_text:String=host._tr("邮袋","Mailbag")
    if away and host.view!="postal_loft":
        caption_text=host._tr("摊开地图","Open map")
        next_action=host._map.bind(campaign.show_tasks,false)
    var bag:=UI.paper_action(paper,caption_text,Rect2(Vector2(884,735)-region.position,Vector2(152,42)),next_action)
    bag.name="TasksToMap" if away and host.view!="postal_loft" else "TasksToBag"
    var notes:=UI.paper_action(paper,host._tr("手记","Field notes"),Rect2(Vector2(1055,735)-region.position,Vector2(145,42)),campaign.show_mail_records)
    notes.name="OpenMailRecords"
    notes.add_theme_font_size_override("font_size",20)
    if page_count>1:
        var nav:=Vector2(997,344)-region.position
        var prev:=UI.ink_action(paper,"◀",Rect2(nav,Vector2(45,42)),_show_page.bind(campaign,root,page_index-1,false))
        prev.name="PreviousTaskPage"
        prev.accessibility_name=host._tr("上一页","Previous page")
        prev.disabled=page_index==0
        _page_shortcut(prev,KEY_PAGEUP)
        var count:=UI.label(paper,"",Rect2(nav+Vector2(42,0),Vector2(58,42)),18)
        UI.contain_caption(count)
        count.text="%d / %d"%[page_index+1,page_count]
        count.name="TaskPageNumber"
        count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        var next:=UI.ink_action(paper,"▶",Rect2(nav+Vector2(100,0),Vector2(45,42)),_show_page.bind(campaign,root,page_index+1))
        next.name="NextTaskPage"
        next.accessibility_name=host._tr("下一页","Next page")
        next.disabled=page_index+1==page_count
        _page_shortcut(next,KEY_PAGEDOWN)
        if previous:
            (prev if next.disabled or (not forward and not prev.disabled) else next).grab_focus()
    if previous==null:
        preload("res://scripts/ui/paper_presentation.gd").fade_in(paper)

static func _page_shortcut(button:Button,key:Key)->void:
    var press:=InputEventKey.new()
    press.keycode=key
    button.shortcut=Shortcut.new()
    button.shortcut.events=[press]
