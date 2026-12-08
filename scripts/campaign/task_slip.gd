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
const TAIL_START := 563
const SEAM_BLEND := 10
const HUD_SCALE := .39
const HUD_INK := 16
const CHECKLIST_INK := 22
const ROW_LABEL_WIDTH := 335.0
const ROW_TEXT_HEIGHT := 58.0
static var stock:Dictionary={}

static func texture(kind:String)->Texture2D:
    if stock.has(kind):return stock[kind]
    var image:=Image.new()
    if image.load_png_from_buffer(FileAccess.get_file_as_bytes(STOCK+kind+".png"))!=OK:return null
    var cut:=image.get_region(Rect2i(REGIONS[kind]))
    var result:=ImageTexture.create_from_image(cut)
    stock[kind]=result
    return result

static func checklist_texture(row_count: int, padding: PackedInt32Array = []) -> Texture2D:
    if row_count >= ROW_TOP.size() and padding.is_empty(): return texture("clipped")
    var key := "clipped_%d_%s" % [row_count,str(padding)]
    if stock.has(key): return stock[key]
    var original := texture("clipped").get_image()
    var width := original.get_width()
    var shortened:=row_count<ROW_TOP.size()
    var seam := int(ROW_TOP[row_count-1] - REGIONS.clipped.position.y) + 98 if shortened else original.get_height()
    var tail_height := original.get_height() - TAIL_START if shortened else 0
    var sheet := Image.create(width,seam+tail_height,false,original.get_format())
    sheet.blit_rect(original,Rect2i(0,0,width,seam),Vector2i.ZERO)
    # Crossfade only the plain paper between the rows so the back sheet's edge
    # does not jump where the unused rows were folded out of the layout.
    if shortened:
        sheet.blit_rect(original,Rect2i(0,TAIL_START,width,tail_height),Vector2i(0,seam))
        for line: int in SEAM_BLEND:
            var weight := smoothstep(0.0,1.0,float(line+1)/SEAM_BLEND)
            for x: int in width:
                var from_top := original.get_pixel(x,seam-SEAM_BLEND+line)
                var from_tail := original.get_pixel(x,TAIL_START-SEAM_BLEND+line)
                sheet.set_pixel(x,seam-SEAM_BLEND+line,from_top.lerp(from_tail,weight))
    # Work upwards so the original row positions remain valid.
    for row in range(padding.size()-1,-1,-1):
        var extra:=padding[row]
        if extra==0:continue
        # Lengthen the uniform middle of the printed row. Keep the clip, edges and foot at the original scale.
        var splice:=int(ROW_TOP[row]-REGIONS.clipped.position.y)+10
        var enlarged:=Image.create(width,sheet.get_height()+extra,false,sheet.get_format())
        enlarged.blit_rect(sheet,Rect2i(0,0,width,splice),Vector2i.ZERO)
        var strip:=sheet.get_region(Rect2i(0,splice,width,1))
        strip.resize(width,extra,Image.INTERPOLATE_NEAREST)
        enlarged.blit_rect(strip,Rect2i(0,0,width,extra),Vector2i(0,splice))
        enlarged.blit_rect(sheet,Rect2i(0,splice,width,sheet.get_height()-splice),Vector2i(0,splice+extra))
        sheet=enlarged
    var result := ImageTexture.create_from_image(sheet)
    stock[key] = result
    return result

static func mount(bar:Control,campaign:Node)->void:
    var button:=TextureButton.new()
    button.name="OpenTasks"
    button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    var art:=checklist_texture(1)
    button.texture_normal=art
    button.ignore_texture_size=true
    button.stretch_mode=TextureButton.STRETCH_SCALE
    if art!=null:
        var mask:=BitMap.new()
        mask.create_from_image_alpha(art.get_image(),.45)
        button.texture_click_mask=mask
    UI.place(button,bar,Rect2(Vector2(36,124),art.get_size()*HUD_SCALE))
    var row:=Rect2((Vector2(792,ROW_TOP[0]+9)-REGIONS.clipped.position)*HUD_SCALE,Vector2(334,58)*HUD_SCALE)
    var caption:=UI.label(button,"",row,HUD_INK,Color("604838"))
    caption.name="TaskCaption"
    UI.contain_caption(caption)
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    caption.add_theme_font_override("font",UI.ACTION_FONT)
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
    button.accessibility_name=title+" · T"
    button.tooltip_text=title+" (T)"
    (button.get_node("TaskCaption") as Label).text=title

static func open(campaign:Node)->void:
    var host:Control=campaign.host
    var root:Control=host._overlay(false,.20,true)
    root.name="CampaignTasks"
    _show_page(campaign,root,0)

static func _show_page(campaign:Node,root:Control,page_index:int,forward:bool=true)->void:
    var host:Control=campaign.host
    var journey=campaign.journey
    var region:Rect2=REGIONS.clipped
    var rows:Array[String]=[campaign._task_summary()]
    var active_id:String = journey.current_id()
    var mail_ids:Array[String]=[active_id if active_id not in campaign.State.PERSONAL_LETTERS and campaign.has_current_bag_item() else ""]
    for item:Dictionary in journey.catalog.events:
        var progress:Dictionary=journey.state.events[item.id]
        if item.id in campaign.State.PERSONAL_LETTERS:continue
        if item.id!=journey.current_id() and progress.get("collected",false) and not progress.done:
            rows.append(host._bag_mail_label(str(item.id),item))
            mail_ids.append(str(item.id))
    var marks: Array = journey.state.get("task_marks",{}).get(str(int(journey.state.day)),[])
    var last_mark_row := -1
    if not marks.is_empty():
        last_mark_row=rows.size()
        rows.append(Marks.describe(campaign,str(marks.back())))
    var page_size:=ROW_TOP.size()
    var page_count:=ceili(float(rows.size())/page_size)
    var first:=page_index*page_size
    if first < 0 or first >= rows.size():return
    var previous:=root.get_node_or_null("TaskSlip")
    if previous:
        root.remove_child(previous)
        previous.queue_free()
    var visible_rows:=mini(page_size, rows.size()-first)
    var paper:=TextureRect.new()
    paper.name="TaskSlip"
    paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
    root.add_child(paper)
    var extra:=0
    var padding:=PackedInt32Array()
    for i in visible_rows:
        var entry:=first+i
        var row_top:float=ROW_TOP[i]+8.0+extra
        var caption:=UI.label(paper,"",Rect2(Vector2(794,row_top)-region.position,Vector2(ROW_LABEL_WIDTH,ROW_TEXT_HEIGHT)),CHECKLIST_INK)
        caption.name="CurrentTask" if entry==0 else "PendingTask%d"%entry
        caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        caption.add_theme_font_override("font",UI.ACTION_FONT)
        caption.add_theme_constant_override("line_spacing",3)
        caption.clip_text=true
        caption.text=rows[entry]
        if entry==last_mark_row:
            caption.name="LastTaskMark"
            caption.add_theme_color_override("font_color",Color("396557"))
            caption.text=host._tr("办妥 · ", "Done · ")+caption.text
        var lines:=caption.get_line_count()
        var required:=3*maxi(0,lines-1)+5
        for line in lines:
            required+=caption.get_line_height(line)
        var growth:=maxi(0,ceili((required-ROW_TEXT_HEIGHT)/8.0)*8)
        padding.append(growth)
        extra+=growth
        caption.size.y=ROW_TEXT_HEIGHT+growth
        if entry==last_mark_row:
            var tick:=Control.new()
            tick.name="TaskCompletionTick"
            var tick_size:=Vector2(26,26)
            var center:=Vector2(ROW_CHECK_X,ROW_CHECK_Y[i]+extra)-region.position
            UI.place(tick,paper,Rect2(center-tick_size*.5,tick_size))
            tick.mouse_filter=Control.MOUSE_FILTER_IGNORE
            tick.draw.connect(func():
                var ink:=Color("396557")
                var stroke:=PackedVector2Array([Vector2(6.5,13),Vector2(11,17.5),Vector2(19.5,8.5)])
                tick.draw_polyline(stroke,ink,2.7,true)
                for point:Vector2 in stroke:
                    tick.draw_circle(point,1.35,ink,true,-1,true))
        if entry<mail_ids.size() and not mail_ids[entry].is_empty():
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
    paper.texture=checklist_texture(page_size if page_count>1 else visible_rows,padding if extra else PackedInt32Array())
    var height_removed := region.size.y - paper.texture.get_height()
    var offset := Vector2(800,456)-FRONT.get_center()+Vector2(0,height_removed*.5)
    paper.position=region.position+offset
    paper.size=paper.texture.get_size()
    var title:=UI.label(paper,"",Rect2(Vector2(777 if page_count>1 else 808,344)-region.position,Vector2(222 if page_count>1 else 293,43)),28)
    title.name="TaskSlipHeading"
    UI.contain_caption(title)
    title.text=host._tr("第 %d 天 · 任务","Day %d · Tasks")%int(journey.state.day)
    if not marks.is_empty():
        var tally_pos:=Vector2(739,741-height_removed)
        var tally:=UI.label(paper,host._tr("今日办妥 %d 项","%d done today")%marks.size(),Rect2(tally_pos-region.position,Vector2(143,34)),17,Color("396557"))
        tally.name="DailyTaskMarks"
        tally.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        UI.contain_caption(tally)
    title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    var close:=UI.ink_action(paper,"×",Rect2(Vector2(1151,342)-region.position,Vector2(44,45)),host._dismiss_modal.bind(true))
    close.name="CloseTaskSlip"
    close.accessibility_name=host._tr("合上任务单","Put the task slip away")
    close.add_theme_font_size_override("font_size", 26)
    var footer:=Vector2(0,height_removed)
    var bag:=UI.paper_action(paper,host._tr("邮袋","Mailbag"),Rect2(Vector2(884,735)-region.position-footer,Vector2(152,42)),campaign.satchel)
    bag.name="TasksToBag"
    corner(paper,Rect2(Vector2(1130,732)-region.position-footer,Vector2(73,54)),host._tr("翻看手记","Turn over for field notes"),campaign.show_mail_records).name="OpenMailRecords"
    if page_count>1:
        var nav:=Vector2(997,344)-region.position
        var prev:=UI.ink_action(paper,"‹",Rect2(nav,Vector2(45,42)),_show_page.bind(campaign,root,page_index-1,false))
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
        var next:=UI.ink_action(paper,"›",Rect2(nav+Vector2(100,0),Vector2(45,42)),_show_page.bind(campaign,root,page_index+1))
        next.name="NextTaskPage"
        next.accessibility_name=host._tr("下一页","Next page")
        next.disabled=page_index+1==page_count
        _page_shortcut(next,KEY_PAGEDOWN)
        if previous:
            (prev if next.disabled or (not forward and not prev.disabled) else next).grab_focus()
    if previous==null:
        preload("res://scripts/ui/paper_presentation.gd").enter(paper)

static func _page_shortcut(button:Button,key:Key)->void:
    var press:=InputEventKey.new()
    press.keycode=key
    button.shortcut=Shortcut.new()
    button.shortcut.events=[press]

static func corner(parent:Control,bounds:Rect2,description:String,action:Callable)->Button:
    var edge:=Button.new()
    preload("res://scripts/campaign/daily_mail_desk.gd").bare(edge)
    edge.set_meta("owns_interaction_feedback",true)
    edge.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    edge.accessibility_name=description
    edge.tooltip_text=description
    edge.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    UI.place(edge,parent,bounds)
    edge.mouse_entered.connect(edge.queue_redraw)
    edge.mouse_exited.connect(edge.queue_redraw)
    edge.focus_entered.connect(edge.queue_redraw)
    edge.focus_exited.connect(edge.queue_redraw)
    edge.draw.connect(func():
        var fold:=PackedVector2Array([Vector2(bounds.size.x-42,bounds.size.y-7),bounds.size-Vector2(6,7),bounds.size-Vector2(6,40)])
        edge.draw_colored_polygon(fold,Color("fff5dc") if edge.is_hovered() or edge.has_focus() else Color("e4d2aa"))
        edge.draw_line(fold[0],fold[2],Color("9d8462"),1.5,true))
    edge.pressed.connect(action)
    return edge
