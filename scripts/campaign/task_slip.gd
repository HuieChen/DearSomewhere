extends RefCounted
const UI = preload("res://scripts/ui/paper_ui.gd")
const STOCK = "res://assets/authoring/task_slips_20261206/"
const REGIONS = {
    "plain": Rect2(704,284,511,513), "lemon": Rect2(705,283,511,513),
    "clipped": Rect2(688,181,558,636), "rows": Rect2(769,394,405,78)
}
static var stock:Dictionary={}

static func texture(kind:String)->Texture2D:
    if stock.has(kind):return stock[kind]
    var image:=Image.new()
    if image.load_png_from_buffer(FileAccess.get_file_as_bytes(STOCK+kind+".png"))!=OK:return null
    var cut:=image.get_region(Rect2i(REGIONS[kind]))
    var result:=ImageTexture.create_from_image(cut)
    stock[kind]=result
    return result

static func mount(bar:Control,campaign:Node)->void:
    var button:=TextureButton.new()
    button.name="OpenTasks"
    button.texture_normal=texture("rows")
    button.ignore_texture_size=true
    button.stretch_mode=TextureButton.STRETCH_SCALE
    UI.place(button,bar,Rect2(1120,38,344,67))
    var text:=UI.label(button,"",Rect2(13,4,299,59),20)
    text.name="TaskCaption"
    text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    text.mouse_filter=Control.MOUSE_FILTER_IGNORE
    text.max_lines_visible=2
    text.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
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
    button.get_node("TaskCaption").text=summary
    button.accessibility_name=campaign.host._tr("便条","Task slip")+" · T\n"+summary

static func open(campaign:Node)->void:
    var host:Control=campaign.host
    var journey=campaign.journey
    var root:Control=host._overlay()
    root.name="CampaignTasks"
    var kind:="lemon" if journey.current_id().is_empty() else ("clipped" if campaign._morning_seen() else "plain")
    var region:Rect2=REGIONS[kind]
    # Every stock sheet was painted on the same 1920x1080 canvas.
    # Align that original canvas to keep the writing inside the printed rows.
    var offset:=Vector2(-160,-100)
    var paper:=TextureRect.new()
    paper.name="TaskSlip"
    paper.texture=texture(kind)
    paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(paper,root,Rect2(region.position+offset,region.size))
    var title:=UI.label(root,host._tr("第 %d 天 · 任务","Day %d · Tasks")%int(journey.state.day),Rect2(Vector2(800,337)+offset,Vector2(337,52)),28)
    title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    var rows:Array[String]=[campaign._task_summary()]
    for item:Dictionary in journey.catalog.events:
        var progress:Dictionary=journey.state.events[item.id]
        if rows.size()==3:break
        if item.id!=journey.current_id() and progress.get("collected",false) and not progress.done:
            rows.append(host._bag_mail_label(str(item.id),item))
    for i in rows.size():
        var caption:=UI.label(root,"",Rect2(Vector2(780,396+i*127)+offset,Vector2(365,75)),23)
        caption.name="CurrentTask" if i==0 else "PendingTask%d"%i
        caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        caption.max_lines_visible=2
        caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
        caption.clip_text=true
        caption.text=rows[i]
        caption.tooltip_text=rows[i]
    UI.paper_close(root,Rect2(982,229,58,52),host._dismiss_modal.bind(true))
    corner(root,Rect2(region.end+offset-Vector2(97,85),Vector2(76,58)),host._tr("翻看手记","Turn over for field notes"),campaign.show_mail_records).name="OpenMailRecords"
    UI.paper_action(root,host._tr("邮袋","Mailbag"),Rect2(689,725,225,57),campaign.satchel).name="TasksToBag"

static func corner(parent:Control,bounds:Rect2,description:String,action:Callable)->Button:
    var edge:=Button.new()
    preload("res://scripts/campaign/daily_mail_desk.gd").bare(edge)
    edge.accessibility_name=description
    edge.tooltip_text=description
    edge.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    UI.place(edge,parent,bounds)
    edge.draw.connect(func():
        var fold:=PackedVector2Array([Vector2(bounds.size.x-42,bounds.size.y-7),bounds.size-Vector2(6,7),bounds.size-Vector2(6,40)])
        edge.draw_colored_polygon(fold,Color("ded0ad"))
        edge.draw_line(fold[0],fold[2],Color("897657"),2,true))
    edge.pressed.connect(action)
    return edge
