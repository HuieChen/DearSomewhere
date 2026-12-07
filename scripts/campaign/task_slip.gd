extends RefCounted
const UI = preload("res://scripts/ui/paper_ui.gd")
const STOCK = "res://assets/authoring/task_slips_20261206/"
const REGIONS = {
    "plain": Rect2(704,284,511,513), "lemon": Rect2(705,283,511,513),
    "clipped": Rect2(688,181,558,636), "rows": Rect2(769,394,405,78)
}
const FRONT := Rect2(705,284,510,511)
const ROW_TOP := [397.0,523.0,653.0]
const TAIL_START := 563
const SEAM_BLEND := 10
const HUD_SCALE := .39
const HUD_INK := 16
static var stock:Dictionary={}

static func texture(kind:String)->Texture2D:
    if stock.has(kind):return stock[kind]
    var image:=Image.new()
    if image.load_png_from_buffer(FileAccess.get_file_as_bytes(STOCK+kind+".png"))!=OK:return null
    var cut:=image.get_region(Rect2i(REGIONS[kind]))
    var result:=ImageTexture.create_from_image(cut)
    stock[kind]=result
    return result

static func checklist_texture(row_count: int) -> Texture2D:
    if row_count >= ROW_TOP.size(): return texture("clipped")
    var key := "clipped_%d" % row_count
    if stock.has(key): return stock[key]
    var original := texture("clipped").get_image()
    var width := original.get_width()
    var seam := int(ROW_TOP[row_count-1] - REGIONS.clipped.position.y) + 98
    var tail_height := original.get_height() - TAIL_START
    var sheet := Image.create(width,seam+tail_height,false,original.get_format())
    sheet.blit_rect(original,Rect2i(0,0,width,seam),Vector2i.ZERO)
    sheet.blit_rect(original,Rect2i(0,TAIL_START,width,tail_height),Vector2i(0,seam))
    # Crossfade only the plain paper between the rows so the back sheet's edge
    # does not jump where the unused rows were folded out of the layout.
    for line: int in SEAM_BLEND:
        var weight := smoothstep(0.0,1.0,float(line+1)/SEAM_BLEND)
        for x: int in width:
            var from_top := original.get_pixel(x,seam-SEAM_BLEND+line)
            var from_tail := original.get_pixel(x,TAIL_START-SEAM_BLEND+line)
            sheet.set_pixel(x,seam-SEAM_BLEND+line,from_top.lerp(from_tail,weight))
    var result := ImageTexture.create_from_image(sheet)
    stock[key] = result
    return result

static func mount(bar:Control,campaign:Node)->void:
    var button:=TextureButton.new()
    button.name="OpenTasks"
    button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    var art:=texture("clipped")
    button.texture_normal=art
    button.ignore_texture_size=true
    button.stretch_mode=TextureButton.STRETCH_SCALE
    if art!=null:
        var mask:=BitMap.new()
        mask.create_from_image_alpha(art.get_image(),.45)
        button.texture_click_mask=mask
    UI.place(button,bar,Rect2(Vector2(36,124),REGIONS.clipped.size*HUD_SCALE))
    for i in ROW_TOP.size():
        var row:=Rect2((Vector2(786,ROW_TOP[i]+3)-REGIONS.clipped.position)*HUD_SCALE,Vector2(348,72)*HUD_SCALE)
        var caption:=UI.label(button,"",row,HUD_INK,Color("604838"))
        caption.name="TaskCaption" if i==0 else "TaskCaption"+str(i)
        caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        caption.autowrap_mode=TextServer.AUTOWRAP_OFF
        caption.clip_text=true
        caption.add_theme_font_override("font",UI.ACTION_FONT)
        caption.add_theme_constant_override("line_spacing",0)
    button.pressed.connect(campaign.host._quickbar_action.bind("tasks"))
    var shade := func():
        var active := button.has_focus() or button.is_hovered()
        button.modulate = Color(.83,.79,.70) if button.button_pressed else (Color(1.08,1.06,1) if active else Color.WHITE)
    for change: Signal in [button.mouse_entered,button.mouse_exited,button.focus_entered,button.focus_exited,button.button_down,button.button_up]:
        change.connect(shade)
    bar._link_focus()
    refresh(button,campaign)

static func refresh(button:TextureButton,campaign:Node)->void:
    var summary:String=campaign._task_summary()
    var hint:String=campaign.host._tr("任务单","Task slip")+" · T\n"+summary
    if button.accessibility_name==hint:return
    button.accessibility_name=hint
    var lines:=_hud_lines(summary,348*HUD_SCALE)
    for i in ROW_TOP.size():
        var label:=button.get_node("TaskCaption" if i==0 else "TaskCaption"+str(i)) as Label
        label.text=lines[i] if i<lines.size() else ""

static func _hud_lines(summary:String,width:float)->PackedStringArray:
    var lines:=PackedStringArray()
    var rest:=summary.strip_edges()
    while not rest.is_empty() and lines.size()<ROW_TOP.size():
        var end:=1
        while end<rest.length() and UI.ACTION_FONT.get_string_size(rest.left(end+1),HORIZONTAL_ALIGNMENT_LEFT,-1,HUD_INK).x<=width:
            end+=1
        var row:=rest.left(end)
        if end<rest.length() and rest[end]!=" ":
            var boundary:=row.rfind(" ")
            if boundary>6:end=boundary
        row=rest.left(end).strip_edges()
        rest=rest.substr(end).strip_edges()
        if lines.size()==ROW_TOP.size()-1 and not rest.is_empty():
            while UI.ACTION_FONT.get_string_size(row+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,HUD_INK).x>width:
                row=row.left(-1)
            row+="…"
        lines.append(row)
    return lines

static func open(campaign:Node)->void:
    var host:Control=campaign.host
    var journey=campaign.journey
    var root:Control=host._overlay(false,.20,true)
    root.name="CampaignTasks"
    var region:Rect2=REGIONS.clipped
    var rows:Array[String]=[campaign._task_summary()]
    for item:Dictionary in journey.catalog.events:
        var progress:Dictionary=journey.state.events[item.id]
        if rows.size()==ROW_TOP.size():break
        if item.id!=journey.current_id() and progress.get("collected",false) and not progress.done:
            rows.append(host._bag_mail_label(str(item.id),item))
    var paper:=TextureRect.new()
    paper.name="TaskSlip"
    paper.texture=checklist_texture(rows.size())
    paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var height_removed := region.size.y - paper.texture.get_height()
    var offset := Vector2(800,456)-FRONT.get_center()+Vector2(0,height_removed*.5)
    UI.place(paper,root,Rect2(region.position+offset,paper.texture.get_size()))
    var title:=UI.label(paper,"",Rect2(Vector2(808,344)-region.position,Vector2(293,43)),28)
    title.name="TaskSlipHeading"
    title.autowrap_mode=TextServer.AUTOWRAP_OFF
    title.text=host._tr("第 %d 天 · 任务","Day %d · Tasks")%int(journey.state.day)
    title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    for i in rows.size():
        var caption:=UI.label(paper,"",Rect2(Vector2(792,ROW_TOP[i]+5)-region.position,Vector2(339,64)),23)
        caption.name="CurrentTask" if i==0 else "PendingTask%d"%i
        caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        caption.max_lines_visible=2
        caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
        caption.clip_text=true
        caption.text=rows[i]
        caption.tooltip_text=rows[i]
    var close:=UI.ink_action(paper,"×",Rect2(Vector2(1151,342)-region.position,Vector2(44,45)),host._dismiss_modal.bind(true))
    close.name="CloseTaskSlip"
    close.accessibility_name=host._tr("合上任务单","Put the task slip away")
    close.add_theme_font_size_override("font_size", 26)
    var footer:=Vector2(0,height_removed)
    var bag:=UI.paper_action(paper,host._tr("邮袋","Mailbag"),Rect2(Vector2(884,735)-region.position-footer,Vector2(152,42)),campaign.satchel)
    bag.name="TasksToBag"
    corner(paper,Rect2(Vector2(1130,732)-region.position-footer,Vector2(73,54)),host._tr("翻看手记","Turn over for field notes"),campaign.show_mail_records).name="OpenMailRecords"
    preload("res://scripts/ui/paper_presentation.gd").enter(paper)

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
