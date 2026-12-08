extends Control
## A temporary corner of Anne's task slip. It never takes pointer or keyboard focus.
const UI = preload("res://scripts/ui/paper_ui.gd")
const INK := Color("493e35")
const GREEN := Color("396557")
const RED := Color("954c3e")
const ORIGIN := Vector2(23, 120)
var campaign: Node
var pending: Array[Dictionary] = []
var current: Dictionary = {}
var paper: NinePatchRect
var stamp: Control
var heading: Label
var subject: Label
var next_line: Label
var elapsed := 0.0
var sounded := false

func configure(controller: Node) -> void:
    campaign = controller
    name = "TaskImpressions"
    mouse_filter = MOUSE_FILTER_IGNORE
    # Paper overlays are at 100. The receipt and transitions keep their own turn.
    z_index = 150
    # Use the binding holes, stock and lower edge of the actual task pad.
    var source := preload("res://scripts/campaign/task_slip.gd").texture("plain").get_image()
    var sheet := Image.create(source.get_width(),111,false,source.get_format())
    sheet.blit_rect(source,Rect2i(0,0,source.get_width(),91),Vector2i.ZERO)
    sheet.blit_rect(source,Rect2i(0,source.get_height()-20,source.get_width(),20),Vector2i(0,91))
    paper = NinePatchRect.new()
    paper.texture = ImageTexture.create_from_image(sheet)
    paper.patch_margin_left = 16
    paper.patch_margin_right = 16
    paper.patch_margin_top = 56
    paper.patch_margin_bottom = 16
    paper.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(paper,self,Rect2(0,0,430,176))
    paper.name = "TaskImpressionPaper"
    heading = UI.label(paper, "", Rect2(91, 52, 309, 29), 22, GREEN)
    subject = UI.label(paper, "", Rect2(91, 63, 309, 56), 25, INK)
    next_line = UI.label(paper, "", Rect2(31, 147, 368, 49), 20, INK)
    for label: Label in [heading, subject, next_line]:
        label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        UI.contain_caption(label,1 if label==heading else 3)
    stamp = Control.new()
    UI.place(stamp, paper, Rect2(24, 61, 55, 55))
    stamp.mouse_filter = MOUSE_FILTER_IGNORE
    stamp.pivot_offset = stamp.size * .5
    stamp.rotation = -.12
    stamp.draw.connect(_draw_stamp)
    hide()

func _draw_stamp() -> void:
    var impression := not str(current.get("key", "")).is_empty()
    var color := RED if current.get("finished", false) else GREEN
    var center := Vector2(27.5, 27.5)
    stamp.draw_arc(center, 24, 0, TAU, 48, color, 3.0, true)
    if impression:
        stamp.draw_arc(center, 19, .2, TAU - .55, 40, color, 1.4, true)
        stamp.draw_polyline(PackedVector2Array([Vector2(16,28), Vector2(24,35), Vector2(39,19)]), color, 4, true)
    else:
        stamp.draw_rect(Rect2(13,19,29,19), color, false, 2.2, true)
        stamp.draw_polyline(PackedVector2Array([Vector2(13,20),Vector2(27.5,30),Vector2(42,20)]),color,2,true)

func reset() -> void:
    pending.clear()
    current.clear()
    hide()

func arrival() -> void:
    reset()
    pending.append({"key":"", "token":campaign.journey.token()})

func credited(key: String) -> void:
    # Nanxing taking the bone is the feedback. Keep the postal stamp for the letter.
    if key == "bone":
        return
    var finished := false
    var bits := key.split(":")
    if key.begins_with("step:"):
        # The dedicated receipt already shows and sounds the saved delivery.
        if not campaign.journey.delivery_record(key.trim_prefix("step:")).is_empty():return
        finished = campaign.journey.state.events[bits[1]].done
    # Each earned mark stays on the task slip. Only the most recent one needs a popup.
    reset()
    var cue := "paper" if key=="step:mayor:5" else "stamp"
    pending.append({"key":key, "finished":finished, "token":campaign.journey.token(), "cue":cue})

func _process(delta: float) -> void:
    if current.is_empty() and pending.is_empty():return
    var host: Control = campaign.host
    if host.view in ["title", "failure"]:
        reset()
        return
    # Once an object, a conversation or a map is open, let it own the view.
    if is_instance_valid(host.modal) and host.modal.name != &"DailyMailDesk":
        reset()
        return
    var latest: Dictionary = pending.back() if current.is_empty() else current
    if latest.token != campaign.journey.token():
        reset()
        return
    if host.busy:
        hide()
        return
    if current.is_empty():
        current = pending.pop_front()
        _prepare()
    show()
    elapsed += delta
    var arrived := clampf(elapsed/.23, 0, 1)
    var origin := Vector2(23,14) if is_instance_valid(host.modal) else ORIGIN
    position = origin - Vector2(30 * pow(1-arrived, 3), 0)
    var arrival_only := str(current.key).is_empty()
    var impact := clampf((elapsed - .18)/.15, 0, 1)
    stamp.modulate.a = 1 if arrival_only else impact
    stamp.scale = Vector2.ONE * (1 + (1-impact)*.28) if not arrival_only else Vector2.ONE
    if not sounded and elapsed >= (.05 if arrival_only else .18):
        sounded = true
        host.sound.play("flip" if arrival_only else str(current.get("cue","stamp")), -7.0 if arrival_only else -4.0)
    next_line.modulate.a = clampf((elapsed-.40)/.25, 0, 1)
    var hold := 4.6 if not str(current.next).is_empty() else 3.0
    if not pending.is_empty():hold = 2.2
    modulate.a = minf(arrived, clampf((hold+.25-elapsed)/.25, 0, 1))
    if elapsed >= hold+.25:
        current = {}
        hide()

func _prepare() -> void:
    elapsed = 0
    sounded = false
    var host: Control = campaign.host
    var key := str(current.key)
    var next := "" if campaign.journey.state.get("finished",false) else str(campaign._task_summary())
    current.next = next
    heading.text = host._tr("新任务", "New task") if key.is_empty() else (host._tr("委托办妥", "Request complete") if current.finished else host._tr("办好了一项", "One task done"))
    heading.add_theme_color_override("font_color", RED if current.get("finished",false) else GREEN)
    subject.text = next if key.is_empty() else describe(key)
    next_line.text = "" if key.is_empty() or next.is_empty() else host._tr("接下来 · ", "Next · ") + next
    if key.is_empty():
        paper.size.y = 179
        subject.position = Vector2(91,84)
        subject.size = Vector2(308,75)
    else:
        paper.size.y = 216 if not next.is_empty() else 162
        subject.position = Vector2(91,84)
        subject.size = Vector2(308,57)
    _fit(subject,25)
    _fit(next_line,20)
    accessibility_name = heading.text + " · " + subject.text + " " + next_line.text
    stamp.queue_redraw()

func _fit(label: Label, ideal: int) -> void:
    for font_size: int in range(ideal, 14, -1):
        label.add_theme_font_size_override("font_size",font_size)
        if label.get_line_count()*label.get_line_height() <= label.size.y-5.0:break

func describe(key: String) -> String:
    var host: Control = campaign.host
    var journey = campaign.journey
    var bits := key.split(":")
    var entry: Dictionary = {}
    match bits[0]:
        "pickup":
            return host._tr("已收进邮袋 · ", "In the mailbag · ") + host._bag_mail_label(bits[1], journey.event(bits[1]))
        "attic":
            entry = journey.catalog.nights[int(bits[1])-1].objects[int(bits[2])]
        "briefing":
            return host._tr("和 Mossner 交接了今天的邮件", "Checked in with Mossner")
        "bone":
            return host._tr("南星收下了骨头", "Nanxing took the bone")
        "memory":
            return host._tr("听完了 Rae 的一段回忆", "Heard one of Rae’s memories")
        "step":
            var id := bits[1]
            var index := bits[2]
            if id=="grandmother" and index=="0":return host._tr("和 Mossner 交接了今天的邮件", "Checked in with Mossner")
            if id=="grandmother" and index=="1":return host._tr("收好了写给 Anne 的信", "Collected Anne’s envelope")
            if index=="permission":return host._tr("Maya 同意让 Anne 看信", "Maya gave Anne permission")
            if index=="letter":return host._tr("读完了 Jo 的信", "Read Jo’s letter")
            var event: Dictionary = journey.event(id)
            var record: Dictionary = journey.delivery_record(id+":"+index)
            if not record.is_empty():
                return host._tr(str(record.recipient)+" 已收下", "Received by "+str(record.recipient_en))
            entry = event.steps[int(index)]
            if int(index)==event.steps.size()-1:entry=event
    return host._tr(str(entry.get("title","")),str(entry.get("title_en","")))
