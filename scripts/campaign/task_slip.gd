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
const HUD_INK := 23
const HUD_MIN_INK := 20
const HUD_HEADING := 19
const HUD_X := 37.0
const HUD_Y := 102.0
const HUD_WIDTH := 147.0
const HUD_LINE := 34.0
const HUD_ACTION := Color("38271e")
const COMPLETION_INK := Color("21523e")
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


# A curl on the ruled part of the existing sheet. The clip, heading and
# actual button stay put. The right edge lifts just before the left edge.
class PaperCurl extends Control:
    var progress:=0.0

    func _draw()->void:
        var p:=progress
        if p<=0.0 or p>=1.0:return
        var width:=size.x
        var from_x:=width*(1.0-smoothstep(.0,.48,p))
        var left:=size.y*(1.0-smoothstep(.32,1.0,p))
        var right:=size.y*(1.0-smoothstep(.0,.91,p))
        var bend:=sin(PI*p)
        var rim:=PackedVector2Array()
        var back:=PackedVector2Array()
        for i in 17:
            var t:=i/16.0
            var x:=lerpf(from_x,width,t)
            var y:=lerpf(left,right,t)+4.0*bend*sin(t*PI)
            var depth:=minf(y,32.0*bend*(.72+.28*t)*(1.0-(1.0-t)*(1.0-smoothstep(.30,.61,p))))
            rim.append(Vector2(x,y))
            if depth>.001:back.append(Vector2(x,y-depth))
        # The soft shadow follows the free edge, not the entire button.
        draw_polyline(rim,Color(.38,.21,.09,.21*bend),5.0,true)
        back.reverse()
        var face:=rim+back
        var colors:=PackedColorArray()
        for i in face.size():colors.append(Color("e0ab67") if i<rim.size() else Color("fff5d7"))
        draw_polygon(face,colors)
        draw_polyline(back,Color(1.0,.98,.86,bend),1.6,true)


class TaskPreview extends TextureButton:
    var home_route := false
    # Hand-set the narrow Chinese slip at phrase boundaries. These are only
    # soft breaks for the preview, never part of an objective or a save key.
    static var zh_folds:Dictionary[String,String]=_zh_folds()

    static func _zh_folds()->Dictionary[String,String]:
        var result:Dictionary[String,String]={}
        for line:String in [
            "回左边的\n分信柜台",
            "去左边柜台\n找 Mossner",
            "回左边柜台\n看艾琳的信",
            "在窗口\n买根骨头。",
            "带骨头回\n社区中心",
            "回邮局，\n把晓六的\n求职材料装好。",
            "在柜台\n装求职材料",
            "今天的走访\n还剩唱片店。",
            "把生日卡\n交给 Theo",
            "问 Maya\n 借听单的事",
            "把原稿\n交给 Maya",
            "问 cici\n 南星怎么样了",
            "谁认得\n戳旁的缩写？",
            "地上的\n红色薯条盒",
            "展开纸角，\n抚平折痕",
            "谁陪南星\n按过爪印？",
            "拆开\n书桌右侧的信",
            "读书桌上\n Jo 的信。",
            "用放大镜\n对照两份访谈",
            "注明可核实\n内容的申请",
            "去哪儿报\n音乐交流？",
            "全镇的信\n先交给谁？",
            "谁听过\n周四那场演出？",
            "帮南星\n装好礼盒。",
            "Siri\n 跑哪儿去了？",
        ]:
            result[line.replace("\n","")]=line
        return result

    var campaign:Node
    var rows:Array[Label]=[]
    var tick:Control
    var transition:Tween
    var day:=0
    var condensed:FontVariation

    var sheet:Texture2D
    var mask:BitMap
    var line_count:=1
    var arriving:=false
    var checked:=false
    var shown_task:=""
    var cue_key:=""
    const TURN_DURATION:=1.30
    var curl:PaperCurl
    var old_height:=0.0
    var turn_seconds:=0.0
    var home_text:=""

    # One objective gets one band, even when it wraps. Retain the supplied
    # clip and bottom edge, and leave the street below the paper clickable.
    func _draw()->void:
        if sheet==null:return
        var height:=size.y-135.0
        var w:=size.x
        draw_texture_rect_region(sheet,Rect2(0,0,w,76),Rect2(0,0,558,181))
        draw_texture_rect_region(sheet,Rect2(0,76,w,22),Rect2(0,181,558,29))
        draw_texture_rect_region(sheet,Rect2(0,98,w,height),Rect2(0,210,558,82))
        # Continue the tint across the printed circle. Only a successful
        # save writes a check. The idle arrow opens details, never completes.
        draw_texture_rect_region(sheet,Rect2(451*HUD_SCALE,98,29*HUD_SCALE,height),Rect2(402,210,29,82))
        draw_texture_rect_region(sheet,Rect2(0,98+height,w,37),Rect2(0,548,558,88))
        if not checked and (home_route or not campaign.task_hud_mark.is_empty()):
            var at:=tick.get_rect().get_center()
            var active:=is_hovered() or has_focus(true)
            var ink:=Color("854128") if active else Color("74492e")
            ink.a=rows[0].modulate.a
            at.x+=2.0 if active else 0.0
            draw_polyline(PackedVector2Array([at+Vector2(-3,-5),at+Vector2(2,0),at+Vector2(-3,5)]),ink,2.5,true)

    func _has_point(point:Vector2)->bool:
        if not Rect2(Vector2.ZERO,size).has_point(point):return false
        var pixel:=point/HUD_SCALE
        if point.y>=size.y-37.0:
            pixel.y=548.0+(point.y-size.y+37.0)*88.0/37.0
        elif point.y>=76.0:
            pixel.y=190.0 if point.y<98.0 else 249.0
        return mask.get_bitv(Vector2i(pixel).clamp(Vector2i.ZERO,mask.get_size()-Vector2i.ONE))

    func stop_transition()->void:
        if transition:transition.kill()
        _clear_turn()
        transition=null
        arriving=false
        set_process(false)
        _ink_opacity(1.0)

    func show_current(current_day:int)->void:
        if day!=current_day or campaign.task_hud_checks.size()>1 or (arriving and not campaign.task_hud_checks.is_empty()):
            stop_transition()
            day=current_day
            if campaign.task_hud_checks.size()>1:
                var latest:String=campaign.task_hud_checks.back()
                campaign.task_hud_checks.clear()
                campaign.task_hud_checks.append(latest)
        if transition:return
        if campaign.task_hud_checks.is_empty():
            _present()
            return
        _print(campaign.task_hud_checks.front(),true)
        _trace(0.0)
        var last:=_last_dispatch()
        transition=create_tween()
        # Returning a photo or declining a shop invitation already rustles
        # the paper. Let that sound settle before starting the pencil.
        if not last.is_empty() and campaign.journey.delivery_record(last).is_empty():
            transition.tween_interval(.36)
        transition.tween_callback(_pencil)
        transition.tween_method(_trace,0.0,1.0,.29).set_trans(Tween.TRANS_SINE)
        if not last.is_empty():
            home_text=accessibility_description
            old_height=size.y
            transition.tween_method(_turn_sheet,0.0,TURN_DURATION,TURN_DURATION)
            transition.parallel().tween_callback(func():campaign.host.sound.play("task_arrive",-2.0)).set_delay(.25)
        else:
            transition.tween_interval(.40)
            transition.tween_method(_ink_opacity,1.0,0.0,.15)
        transition.tween_callback(_finish_check)
        _watch()

    func _last_dispatch()->String:
        # Only a newly committed, required step can send Anne home. Never
        # replay on load, optional errands, opening a receipt or changing rooms.
        if not home_route or not campaign.task_pencil_pending:return ""
        var marks:Array=campaign.journey.state.get("task_marks",{}).get(str(day),[])
        if marks.is_empty() or not str(marks.back()).begins_with("step:"):return ""
        var token:=str(marks.back()).trim_prefix("step:")
        return "" if campaign.journey.event(token.get_slice(":",0)).get("optional",false) else token

    func _turn_sheet(t:float)->void:
        turn_seconds=t
        if t>=.38 and checked:
            _print(campaign.task_hud_text,false)
        var grow:=smoothstep(.38,.80,t)
        size.y=lerpf(old_height,143.0+line_count*HUD_LINE,grow)
        var ink:=1.0-smoothstep(.15,.38,t) if checked else smoothstep(.47,.79,t)
        _ink_opacity(ink)
        for i in rows.size():
            var y:=HUD_Y+i*HUD_LINE
            if checked:
                rows[i].position.y=y-6.0*(1.0-ink)
                continue
            # Let the second line follow the lower edge as the row grows.
            # Keep its baseline inside the ruling even on a slow frame.
            var appear:=smoothstep(.47+.16*i,.79+.115*i,t)
            rows[i].position.y=minf(y+4.0*(1.0-appear),size.y-37.0-HUD_LINE)
            rows[i].modulate.a=appear
        var p:=smoothstep(.06,.77,t)
        if p>.02 and p<.98:
            if curl==null:
                curl=PaperCurl.new()
                curl.name="TaskPaperCurl"
                curl.mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_DISABLED
                add_child(curl)
                curl.position=Vector2(34,99)
            curl.size=Vector2(170,size.y-137)
            curl.progress=p
            curl.queue_redraw()
        elif curl!=null:
            _remove_curl()

    func _remove_curl()->void:
        if curl==null:return
        curl.hide()
        curl.queue_free()
        curl=null

    func _clear_turn()->void:
        if home_text.is_empty():return
        _remove_curl()
        home_text=""
        turn_seconds=0.0
        size.y=143.0+line_count*HUD_LINE
        for i in rows.size():rows[i].position.y=HUD_Y+i*HUD_LINE
        _ink_opacity(1.0)

    func receipt_kept()->void:
        # Own the release frame so the generic button rustle gives way to
        # the pencil. The next tween callback will see it has already played.
        if not home_text.is_empty() and not is_instance_valid(campaign.host.modal):_pencil()

    func _pencil()->void:
        if campaign.task_pencil_pending:
            campaign.task_pencil_pending=false
            campaign.host.sound.play("task_check")

    func _finish_check()->void:
        campaign.task_hud_checks.pop_front()
        transition=null
        set_process(false)
        # A turned sheet has already revealed the new ink. Starting the
        # usual arrival fade here would make it blink off for a second time.
        var turned:=not home_text.is_empty()
        _clear_turn()
        _present(not turned)

    func _present(after_check:=false)->void:
        var current:String=campaign.task_hud_text
        if checked or current!=shown_task:_print(current,false)
        var key:String=campaign.task_hud_mark
        # A reworded direction at the door, a remounted bar or a translation
        # of the same step is not another new assignment.
        var fresh:bool=not key.is_empty() and not campaign.task_announced.has(key)
        if not after_check and not fresh:return
        arriving=true
        cue_key=key
        _ink_opacity(.0)
        transition=create_tween()
        if fresh:transition.tween_callback(_rustle)
        transition.tween_method(_ink_opacity,0.0,1.0,.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
        transition.finished.connect(func():
            arriving=false
            transition=null
            set_process(false)
            show_current(day))
        _watch()

    func _rustle()->void:
        if cue_key!=campaign.task_hud_mark or campaign.task_announced.has(cue_key):return
        campaign.task_announced[cue_key]=true
        campaign.host.sound.play("task_arrive")

    func _watch()->void:
        set_process(true)
        _process(0.0)

    func _process(_delta:float)->void:
        if not transition:return
        # A close-up can cover the slip immediately after the save.
        var can_see_slip:bool=is_visible_in_tree() and not is_instance_valid(campaign.host.modal) and not campaign.host.busy
        # Acting on the route settles the page without replaying the turn.
        if not home_text.is_empty():
            var modal:Control=campaign.host.modal
            var already_read:=is_instance_valid(modal) and modal.name in [&"CampaignTasks",&"MapInspection"]
            if already_read or home_text!=accessibility_description or (not can_see_slip and not campaign.task_pencil_pending):
                transition.kill()
                campaign.task_pencil_pending=false
                _finish_check()
                return
        if can_see_slip and not transition.is_running():
            transition.play()
        elif not can_see_slip and transition.is_running():
            transition.pause()

    func _trace(amount:float)->void:
        tick.set_meta("ink_fraction",amount)
        tick.queue_redraw()

    func _ink_opacity(opacity:float)->void:
        for label:Label in rows:
            label.modulate.a=opacity
            label.position.x=HUD_X-(1.0-opacity)*(4.0 if arriving else 0.0)
        queue_redraw()
        tick.modulate.a=opacity

    func _print(task:String,checked:bool)->void:
        shown_task=task
        self.checked=checked
        tick.visible=checked
        _ink_opacity(1.0)
        var sample:=rows[0]
        var points:=HUD_INK
        var face:Font=UI.ACTION_FONT
        var locale:String=campaign.host.preferences.values.language
        var layout:=TextParagraph.new()
        layout.width=sample.size.x-2.0
        if locale=="zh":
            task=zh_folds.get(task,task)
            # Once the destination and action need separate rows the
            # break itself serves as the separator.
            if " · " in task and face.get_string_size(task,HORIZONTAL_ALIGNMENT_LEFT,-1,HUD_MIN_INK).x>layout.width:
                var action:=task.get_slice(" · ",1)
                if face.get_string_size(action,HORIZONTAL_ALIGNMENT_LEFT,-1,HUD_MIN_INK).x<=layout.width:
                    task=task.replace(" · ","\n")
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
        # Balance an unbroken instruction without shrinking its type or
        # changing an authored line break. A short tail is not a new task.
        var balance:=locale=="en" and goal==1
        if locale=="zh" and fewest>goal:
            var last:=layout.get_line_range(fewest-1)
            var tail:=task.substr(last.x,last.y-last.x).strip_edges().rstrip("。？！…")
            balance=tail.length()<=1
        if balance and fewest>1 and fewest<=rows.size():
            var available:=layout.width
            # Do not balance "Thursday’s concert" by splitting off the
            # final s. Preserve the space needed for each English word.
            var minimum:=0.0
            if locale=="en":
                for word:String in task.split(" ",false):
                    minimum=maxf(minimum,face.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x+1.0)
            for ratio in [.66,.75,.84,.92,1.0]:
                layout.width=minf(available,maxf(minimum,available*ratio))
                if layout.get_line_count()==fewest:break
        line_count=clampi(layout.get_line_count(),1,rows.size())
        size.y=143.0+line_count*HUD_LINE
        tick.position=Vector2(196,HUD_Y+line_count*HUD_LINE*.5)-tick.size*.5
        queue_redraw()
        var capacity:=rows.size()
        for i in rows.size():
            var label:=rows[i]
            label.add_theme_font_override("font",face)
            label.add_theme_font_size_override("font_size",points)
            label.add_theme_color_override("font_color",COMPLETION_INK if checked else HUD_ACTION)
            if i>=layout.get_line_count():
                label.text=""
                continue
            var span:=layout.get_line_range(i)
            var line:=task.substr(span.x,span.y-span.x).strip_edges()
            if i==capacity-1 and layout.get_line_count()>capacity:
                while not line.is_empty() and face.get_string_size(line+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>layout.width:
                    line=line.left(line.length()-1).strip_edges()
                line+="…"
            label.text=line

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

# The map keeps the full address. On the slip, keep the time and the
# identifying detail together on one link even at the smallest window.
const UNSIGNED_INK := [
    ["01　傍晚，栏杆旁。\n收件人带着望远镜。","01   Evening, by the rail.\nLook for binoculars."],
    ["02　收摊前到取餐口。\n柜台下层有预留餐。","02   Pickup by closing.\nMeal under the counter."],
    ["03　周三下午不在店。\n摊子上铺着蓝布。","03   Out Wed afternoon.\nStall with a blue cloth."]
]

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
    button.sheet=art
    button.mask=clipped_mask
    button.ignore_texture_size=true
    button.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    button.focus_mode=Control.FOCUS_ALL
    # Both counter rooms share this bar. Leave the centre of the street
    # door (250, 377.5) and the route back to the counter clear.
    var left:=10 if campaign.host.view=="post_office_room" else 33
    UI.place(button,bar,Rect2(Vector2(left,132),art.get_size()*HUD_SCALE))
    var row:=Rect2(HUD_X,65,168,32)
    var caption:=UI.paper_heading(button,"",row,HUD_HEADING)
    caption.name="TaskCaption"
    UI.contain_caption(caption)
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.add_theme_color_override("font_color",Color("754327"))
    for i in ROW_CHECK_Y.size():
        var box:=Rect2(HUD_X,HUD_Y+i*HUD_LINE,HUD_WIDTH,HUD_LINE)
        var line:=UI.label(button,"",box,HUD_INK,HUD_ACTION)
        line.name="TaskPreview%d"%i
        line.mouse_filter=Control.MOUSE_FILTER_IGNORE
        line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        line.autowrap_mode=TextServer.AUTOWRAP_OFF
        line.add_theme_font_override("font",UI.ACTION_FONT)
        line.add_theme_constant_override("line_spacing",0)
        line.clip_text=true
        line.add_theme_constant_override("outline_size",0)
        button.rows.append(line)
    var tick:=Control.new()
    tick.name="TaskHudCompletionTick"
    tick.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(tick,button,Rect2(0,0,16,16))
    tick.draw.connect(func():UI.draw_check(tick,tick.size*.5,1.0,float(tick.get_meta("ink_fraction",1.0))))
    button.tick=tick
    button.tick.hide()
    button.size.y=143.0+HUD_LINE
    button.pressed.connect(campaign.host._quickbar_action.bind("tasks"))
    var shade := func():
        button.queue_redraw()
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
        button.stop_transition()
        button.shown_task=""
        campaign.task_pencil_pending=false
    campaign.set_meta("task_preview_language",locale)
    var title:String=campaign.host._tr("备忘","Notes")
    var task:String=campaign._task_summary() if campaign.active() else ""
    button.accessibility_name=title+" · T"
    if not task.is_empty():button.accessibility_name+=" · "+task
    button.tooltip_text=""
    button.accessibility_description=task
    button.set_meta("current_task",task)
    var heading:=button.get_node("TaskCaption") as Label
    var day:=int(campaign.journey.state.get("day",0))
    heading.text=campaign.host._tr("第 %d 天 · 备忘","Day %d · Notes")%day if campaign.active() else title
    # Keep the day above the entire action, including descenders.
    var title_height:=maxf(heading.size.y,heading.get_combined_minimum_size().y)
    heading.position.y=82.0-title_height*.5
    if campaign.task_hud_day!=day:
        campaign.task_hud_checks.clear()
        campaign.task_hud_day=day
        campaign.task_pencil_pending=false
        campaign.task_announced.clear()
    campaign.task_hud_text=campaign._short_task(task) if campaign.active() else ""
    campaign.task_hud_mark=campaign._task_hud_expected_mark() if campaign.active() else ""
    # The route is still clickable once there is no delivery left to mark.
    button.home_route=campaign.active() and day<5 and campaign.host.view!="postal_loft" and campaign.journey.current_id().is_empty() and campaign.journey.day_complete()
    button.show_current(day)

class MailLine extends Button:
    # An arrow has a destination. Checks are reserved for saved actions.
    var circle:Vector2
    var folding:=false
    var backwards:=false

    func _draw()->void:
        if disabled:return
        var active:=is_hovered() or has_focus(true)
        var ink:=Color("21523e") if active else Color("74492e")
        var direction:float=-1.0 if backwards else 1.0
        if backwards:draw_circle(circle,12,Color("fff2cc"))
        var tip:=circle+Vector2(2*direction if get_draw_mode()==DRAW_PRESSED else 0,0)
        if folding:
            draw_polyline(PackedVector2Array([tip+Vector2(-6,3),tip+Vector2(0,-3),tip+Vector2(6,3)]),ink,2.6,true)
            return
        if active:draw_line(tip+Vector2(-7*direction,0),tip+Vector2(6*direction,0),ink,2.6,true)
        draw_polyline(PackedVector2Array([tip+Vector2(0,-6),tip+Vector2(6*direction,0),tip+Vector2(0,6)]),ink,2.6,true)

class TaskSheet extends TextureRect:
    var quote_rows:=0
    var used_rows:=0
    var links:Array[int]=[]
    var revealed_rows:Array[int]=[]
    var stock_sheet:Texture2D
    var fold:=0
    var footer_gap:=0

    # The three strips in clipped.png have slightly irregular spacing.
    static func ruling(i:int)->Rect2:
        var origin:=Vector2(770 if i==0 else 769,[395,520,651][i])
        return Rect2(origin-REGIONS.clipped.position,Vector2(404,76))

    func quote_area()->Rect2:
        return ruling(0).merge(ruling(quote_rows-1))

    func fit_sheet(original:Texture2D,slots:int)->void:
        stock_sheet=original
        # Fold only wholly unused rulings. All pages of a longer list
        # keep the same footprint, navigation and reading position.
        fold=224 if slots==1 else 96 if slots==2 else 0
        # The third ruling ended just two pixels above the buttons. Extend
        # the unprinted area, never the writing or the painted circles.
        footer_gap=18 if slots>=3 else 0
        expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        stretch_mode=TextureRect.STRETCH_KEEP
        if fold:
            var top:=AtlasTexture.new()
            top.atlas=original
            top.region=Rect2(0,0,558,548-fold)
            texture=top
        else:texture=original
        size=original.get_size()-Vector2(0,fold-footer_gap)
        position=REGIONS.clipped.position+Vector2(800,456+(fold-footer_gap)*.5)-FRONT.get_center()

    func _draw()->void:
        # Empty circles look like work the player must check manually.
        # Continue the supplied paper or ruling behind non-interactive rows.
        if footer_gap:
            draw_texture_rect_region(stock_sheet,Rect2(0,548,558,footer_gap),Rect2(0,548,558,10))
        if fold or footer_gap:
            draw_texture_rect_region(stock_sheet,Rect2(0,548-fold+footer_gap,558,88),Rect2(0,548,558,88))
        if quote_rows>1:
            # One resident's sentence is one note. Extend the original paper
            # between the rulings, keeping the clip and navigation untouched.
            var area:=quote_area()
            draw_texture_rect_region(stock_sheet,area.grow(4),Rect2(74,303,420,21))
            var tint:=UI.ink_focus(Color("d8aa543b"))
            tint.set_corner_radius_all(12)
            draw_style_box(tint,area)
            if 0 in links:draw_circle(Vector2(ROW_CHECK_X-REGIONS.clipped.position.x,area.get_center().y),12,Color("fff2cc"))
            return
        for i in (used_rows if fold else ROW_CHECK_Y.size()):
            if i in links:continue
            var y:float=ROW_CHECK_Y[i]-REGIONS.clipped.position.y
            if i>=used_rows:
                draw_texture_rect_region(stock_sheet,Rect2(74,y-46,420,92),Rect2(74,303,420,21))
            else:
                draw_texture_rect_region(stock_sheet,Rect2(451,y-16,29,32),Rect2(411,y-16,29,32))
        # Tint the original paper all the way to its painted edges.
        if not revealed_rows.is_empty():
            var wash:=UI.ink_focus(Color("42735d2e"))
            wash.set_corner_radius_all(11)
            for i in revealed_rows:
                draw_style_box(wash,ruling(i))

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
    var street_link:=host.stage.get_node_or_null("AlongTheWay") as Button
    if street_link and street_link.visible:
        street_link.hide()
        root.tree_exiting.connect(func():
            if is_instance_valid(street_link) and street_link.is_inside_tree():street_link.show(),CONNECT_ONE_SHOT)
    root.set_meta("paper_overlay",false) # Close the flat sheet in place.
    # Keep only the detour in memory. A fresh opening or a different job
    # starts on the front, with both optional questions folded again.
    var page:=0
    if not bookmark.is_empty() and bookmark.token==campaign.journey.token() and bookmark.day==campaign.journey.state.day:
        page=bookmark.page
        if bookmark.get("clue_level",0)>0:root.set_meta("clue_level",bookmark.clue_level)
        for key:String in ["asked_route","asked_suitcase"]:
            if bookmark[key]:root.set_meta(key,true)
    _show_page(campaign,root,page)

# A direction that ends on a real object should put the player back
# at that object. Use the room's own button (and its permission checks).
# Never include the bed, a choice, or a delivery confirmation here.
static func _nearby(campaign:Node)->BaseButton:
    var host:Control=campaign.host
    var j=campaign.journey
    var target:BaseButton
    if host.view in host.SHOP_INTERIORS:
        # Follow the existing object only in the room where it is offered.
        # Keep conversations, choices and delivery confirmations separate.
        var step:Dictionary=j.current_step()
        if step.get("place")!=host.view or step.get("kind") not in ["inspect","sort"]:return null
        if not campaign.has_current_bag_item():return null
        target=host.stage.get_node_or_null("CampaignInteract") as BaseButton
    elif host.view=="postal_loft":
        var room:=host.stage.get_node_or_null("PostalSecondFloor") as Control
        if room==null:return null
        if j.needs_case():
            target=room.get_node_or_null("LoftKeepsakeCase") as BaseButton
        elif j.token() in ["future_self:0","future_self:1"]:
            target=room.get_node_or_null("AtticSelfLetters") as BaseButton
        elif int(j.state.day)<5 and j.current_id().is_empty() and j.day_complete():
            var index:int=j.next_evening_object()
            if index>=0:target=room.evening_items.get(index)
    elif host.view=="post_office_room":
        var interior:=host.stage.get_node_or_null("PostOfficeInterior") as Control
        if interior==null or interior.transitioning:return null
        if campaign.sharing_due():
            target=host.stage.get_node_or_null("SharingTray") as BaseButton
        elif host.post_office_room_index==1:
            if j.token()=="maya_truth:letter":target=host.stage.get_node_or_null("DeskMayaLetter") as BaseButton
            elif j.token()=="somewhere:0" and (not j.needs_case() or campaign.JourneyWords.collected(j)):
                target=host.stage.get_node_or_null("OpenPostalDesk") as BaseButton
        elif campaign.counter_conversation_pending():
            # The conversation bubble is temporarily hidden by this sheet.
            # Its own callback rechecks the visible speaker after dismissal.
            target=host.stage.find_child("TheoCounterBubble" if host.campaign.theo_at_counter() else "OpeningMossnerBubble",true,false) as BaseButton
            if target and not target.disabled and target.get_meta("pending",false):return target
    if not is_instance_valid(target) or target.disabled or not target.is_visible_in_tree():return null
    return target

static func _follow_nearby(campaign:Node,root:Control,target:BaseButton)->void:
    var host:Control=campaign.host
    if host.busy or host.modal!=root or not is_instance_valid(target) or target!=_nearby(campaign):return
    host._close()
    target.pressed.emit()

# Name the destination before Anne decides, even if she only reads the
# bottom of the page. The street has room for the neighbour’s full offer.
static func _walk_caption(host:Control,token:String,place:String,invitation:String)->String:
    if token=="food_application:2":return invitation
    match place:
        "food_truck":return host._tr("去餐车","Food truck")
        "community_center":return host._tr("去找 cici","Find cici") if token=="dog_gift:4" else host._tr("回南星那儿","Star South")
        "record_store":return host._tr("去唱片店","Record shop")
        "bookstore":return host._tr("去书店","Bookshop")
        "chess_stall":return host._tr("去棋摊","Chess table")
        "residential":return host._tr("去海阶","Sea Steps")
        "post_office":return host._tr("回邮局","Post office")
    return invitation

const Reasoning=preload("res://scripts/campaign/letter_clues.gd")

static func _next_detail(campaign:Node,root:Control,page:int,expected:String,level:int,back:=false)->void:
    if campaign.host.busy or campaign.host.modal!=root or campaign.journey.token()!=expected:return
    if int(root.get_meta("clue_level",0))!=level:return
    # The last clue is a deliberate reveal. Stepping back never enters it.
    var next:int=[0,0,1,2,5,3][level] if back else [1,2,3,5,0,4][level]
    root.set_meta("clue_level",next)
    campaign.host.sound.play("paper_touch")
    _show_page(campaign,root,page,true,"clue_level")

static func _turn_clue(campaign:Node,root:Control,page:int,route:bool)->void:
    if campaign.host.busy or campaign.host.modal!=root:return
    var flag:="asked_route" if route else "asked_suitcase"
    if root.get_meta(flag,false):root.remove_meta(flag)
    else:root.set_meta(flag,true)
    # A fingertip on one line, not a new assignment or a whole page turn.
    campaign.host.sound.play("paper_touch")
    _show_page(campaign,root,page,true,flag)

static func _show_page(campaign:Node,root:Control,page_index:int,forward:bool=true,changed_hint:String="")->void:
    var host:Control=campaign.host
    var journey=campaign.journey
    var region:Rect2=REGIONS.clipped
    var rows:Array[String]=[campaign._task_summary()]
    var active_id:String = journey.current_id()
    var counter_label:String=campaign.counter_work_label()
    var door:String=campaign.task_door()
    var walk:String=campaign.walking_invitation()
    var in_hand:bool=campaign.field_mail()
    var action_row:Button
    var nearby:=_nearby(campaign)
    var current_slot:=-1
    var mail_ids:Array[String]=[active_id if active_id not in campaign.State.PERSONAL_LETTERS and campaign.has_current_bag_item() else ""]
    var suggestion:String=campaign.route_suggestion()
    var stop:String=campaign.pencilled_stop() if walk.is_empty() and door.is_empty() else ""
    var stop_row:=-1
    if not stop.is_empty():
        var names:Array=preload("res://scripts/rebuild/final_paper_map.gd").DESTINATION_NAMES[stop]
        var guessed:bool=active_id=="anonymous" and stop==campaign.current_hunch()
        var travel:String=host._tr("去%s碰碰运气","Try %s") if guessed else host._tr("去%s看看","Visit %s")
        stop_row=rows.size()
        rows.append(travel%host._tr(names[0],names[1]))
        mail_ids.append("")
    var ask_row:=-1
    var revealed:Dictionary={}
    # A written guess can be wrong, so keep the option to ask for directions.
    # Do not repeat a known landmark as both a hint and an invitation.
    if not suggestion.is_empty() and (stop.is_empty() or stop==campaign.current_hunch()):
        if root.get_meta("asked_route",false):
            revealed[rows.size()]="asked_route"
            rows.append(suggestion)
        else:
            ask_row=rows.size()
            rows.append(host._tr("去哪儿问问？","Where could I ask?"))
        mail_ids.append("")
    # A player may want a nudge about the object without learning the address.
    var extra_row:=-1
    var leaf:=Reasoning.page(campaign)
    var level:=clampi(int(root.get_meta("clue_level",0)),0,5)
    if not leaf.is_empty():
        extra_row=rows.size()
        rows.append(Reasoning.line(leaf,level,host.preferences.values.language=="en"))
        mail_ids.append("")
    var investigation:Dictionary=preload("res://data/campaign/inspection_pages.json").data.get(journey.token(),{})
    if journey.token()=="solmere:0":
        investigation=preload("res://scripts/sharing/reply.gd").inspection(journey.state,investigation)
    # Don't describe a hidden page or ask an already settled question.
    # Irene's envelope must stay closed during the address check.
    var step:Dictionary=journey.current_step()
    # Reading belongs to the paper on the counter. The bag stays a
    # separate action, including for Anne's private mail.
    var counter_letter:bool=host.view=="post_office_room" and host.post_office_room_index==0 \
        and campaign.reads_at_counter() \
        and campaign._morning_seen() and not campaign._awaiting_pickup() \
        and (not step.has("pull_sheet") or journey.may_extract(journey.token()))
    var here:bool=campaign.can_inspect_here() or (host.view in host.SHOP_INTERIORS and host.view==step.get("place",""))
    if here and not investigation.is_empty() and not campaign._awaiting_pickup() and journey.token()!="war_letter:0":
        var inspection_work:Dictionary=journey.work(active_id).get("answer",{})
        var seen:Array=inspection_work.get("seen",[])
        var question:String=campaign.Paper.source_question(journey.token(),investigation,inspection_work,host.preferences.values.language=="en")
        if not question.is_empty() and (seen.is_empty() or seen.size()<step.get("pages",[]).size()) and question not in rows:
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
        # Some addresses are already the task itself. Keep the full record
        # in the journal without printing the same line twice here.
        var folded_into_question:bool=journey.token()=="offer:1" and campaign._saw_flyer_pencil() and campaign._heard_referrals("offer:1",journey.work("offer")).is_empty()
        # When Anne recalls a resident's story, this row already carries
        # the observation. Keep the dated field note in the journal.
        if not facts.is_empty() and journey.mail_details.has(active_id):
            var recall:Dictionary=campaign._heard_round_line(journey.token())
            if recall.get("recall","")==active_id and rows[0]==host._tr(recall.zh,recall.en):
                facts.erase(journey.mail_details[active_id].turn.field_note[int(host.preferences.values.language=="en")])
        if not folded_into_question and not facts.is_empty() and rows[0]!=str(facts.back()) and not rows[0].begins_with(str(facts.back())+" · "):
            rows.append(str(facts.back()))
            mail_ids.append("")
    # The strips are earned on the route. A hint can point the opposite
    # way to today's delivery. Only unfold that clue on this open sheet.
    var box_row:=-1
    var words:=preload("res://scripts/campaign/heirloom_words.gd")
    var box_clue:String=words.trail(journey,host.preferences.values.language=="en")
    if not box_clue.is_empty():
        if host.view=="postal_loft" and not words.collected(journey):
            box_clue=host._tr("外婆的手提箱在书桌右边。","Grandma’s suitcase is to the right of the desk.")
        if root.get_meta("asked_suitcase",false):
            revealed[rows.size()]="asked_suitcase"
            rows.append(box_clue)
        else:
            box_row=rows.size()
            if not words.collected(journey):
                rows.append(host._tr("外婆的手提箱在哪儿？","Where’s Grandma’s suitcase?"))
            elif words.read(journey).words.size()==words.WORDS.size():
                rows.append(host._tr("九张齐了，怎么排？","All nine. In what order?"))
            else:
                rows.append(host._tr("下一张磁条呢？","Where’s the next strip?"))
        mail_ids.append("")
    var marks: Array = journey.state.get("task_marks",{}).get(str(int(journey.state.day)),[])
    # Saved work belongs to the daily tally, never the pending queue.
    var slots:Array[Dictionary]=[]
    for entry in rows.size():
        var text:=rows[entry]
        if entry==0 and active_id=="anonymous":
            var locale:=int(host.preferences.values.language=="en")
            for n in UNSIGNED_INK.size():
                if text==campaign.SORTING_NOTES[n][locale]:
                    text=UNSIGNED_INK[n][locale]
                    break
        var pieces:=_row_text(text,str(host.preferences.values.language))
        for part in pieces.size():
            slots.append({"entry":entry,"text":pieces[part],"first":part==0})
    # A lone recalled line can use the full height of the paper instead of
    # breaking one quotation into tasks across pages. Keep pagination for lists.
    var quote_rows:=0
    if rows.size()==1 and not journey.current_id().is_empty():
        var spoken:Dictionary=campaign._heard_round_line(journey.token())
        var remembered:bool=not spoken.is_empty() and rows[0]==campaign._map_quote(spoken.speaker,host._tr(spoken.zh,spoken.en))
        if remembered:mail_ids[0]=""
        # Keep a neighbour’s entire invitation on one tappable strip. The
        # original bag target is still available for physical mail.
        if remembered or not walk.is_empty() or journey.current_id()=="solmere":
            var text:=TextParagraph.new()
            text.width=ROW_LABEL_WIDTH-3
            text.break_flags=TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
            text.add_string(rows[0],UI.ACTION_FONT,CHECKLIST_INK,str(host.preferences.values.language))
            var extent:=text.get_size().y+3*text.get_line_count()
            if slots.size()>1 and extent<=314:
                quote_rows=2 if extent<=185 else 3
                slots=[{"entry":0,"text":rows[0],"first":true}]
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
    paper.quote_rows=quote_rows
    paper.used_rows=visible_rows
    paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
    root.add_child(paper)
    paper.fit_sheet(texture("clipped"),maxi(slots.size(),quote_rows))
    UI.reading_scale(paper,1.22)
    var captions:Array[Label]=[]
    var changed_label:Label
    var line_targets:Dictionary={}
    for i in visible_rows:
        var slot:=slots[first+i]
        var entry:int=slot.entry
        var center_y:float=ROW_CHECK_Y[i]-region.position.y
        var caption:=UI.label(paper,"",Rect2(794-region.position.x,center_y-ROW_TEXT_HEIGHT*.5,ROW_LABEL_WIDTH,ROW_TEXT_HEIGHT),CHECKLIST_INK)
        caption.add_theme_color_override("font_color",HUD_ACTION)
        caption.name="CurrentTask" if entry==0 else "PendingTask%d"%entry
        if not slot.first:caption.name="TaskContinuation%d"%(first+i)
        caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        caption.add_theme_font_override("font",UI.ACTION_FONT)
        caption.add_theme_constant_override("line_spacing",3)
        if quote_rows>1:
            caption.size.y=paper.quote_area().size.y-8
            caption.position.y=paper.quote_area().position.y+4
        caption.clip_text=true
        caption.text=slot.text
        # A last page may consist entirely of one hint. It still needs ink.
        captions.append(caption)
        # Wrapped ink belongs to the same action, including its last line.
        if not slot.first and line_targets.has(entry):
            var link:Button=line_targets[entry]
            link.size.y=TaskSheet.ruling(i).end.y-link.position.y
        if entry==stop_row:
            caption.add_theme_color_override("font_color",UI.ACTION_INK)
            if slot.first or i==0:
                var follow:=_link_row(paper,i,"FollowPencil",rows[entry])
                line_targets[entry]=follow
                follow.accessibility_name=rows[entry]
                follow.pressed.connect(campaign.follow_pencil.bind(root,journey.token(),stop))
            continue
        if entry==extra_row:
            if slot.first:caption.name="EvidenceHint"
            caption.add_theme_color_override("font_color",COMPLETION_INK if level in [1,2,3,4] else UI.ACTION_INK)
            if slot.first or i==0:
                var more:=_link_row(paper,i,"NextEvidence",rows[entry])
                line_targets[entry]=more
                more.accessibility_name=host._tr("收起依据","Hide explanation") if level==4 else rows[entry]
                more.folding=level==4
                if level>0:
                    # Keep the back arrow outside the text and its large tap area.
                    var undo:=MailLine.new()
                    preload("res://scripts/campaign/daily_mail_desk.gd").bare(undo)
                    undo.name="PreviousEvidence"
                    undo.backwards=true
                    undo.circle=Vector2(24,28)
                    UI.place(undo,paper,Rect2(31,center_y-28,48,56))
                    undo.pressed.connect(_next_detail.bind(campaign,root,page_index,journey.token(),level,true))
                    undo.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
                    undo.accessibility_name=host._tr("上一条提示","Previous hint") if level>1 else host._tr("收起提示","Hide hint")
                    undo.tooltip_text=undo.accessibility_name
                    _page_shortcut(undo,KEY_BACKSPACE)
                more.tooltip_text=host._tr("收起","Fold away") if level==4 else (host._tr("显示依据和做法","Reveal the explanation") if level==5 else host._tr("下一条提示","Next hint"))
                more.pressed.connect(_next_detail.bind(campaign,root,page_index,journey.token(),level))
                if changed_hint=="clue_level":
                    changed_label=caption
                    more.grab_focus()
            continue
        if entry==ask_row or entry==box_row or entry in revealed:
            var opened:bool=entry in revealed
            var is_route:bool=entry==ask_row or revealed.get(entry,"")=="asked_route"
            var flag:="asked_route" if is_route else "asked_suitcase"
            var button_name:="AskForDirection" if is_route else "AskForSuitcase"
            if opened:
                paper.revealed_rows.append(i)
                button_name="FoldDirection" if is_route else "FoldSuitcase"
            caption.add_theme_color_override("font_color",COMPLETION_INK if opened else UI.ACTION_INK)
            # A clue can wrap across rulings. One target per sheet is enough.
            if slot.first or i==0:
                var ask:=_link_row(paper,i,button_name,rows[entry])
                line_targets[entry]=ask
                ask.folding=opened
                ask.accessibility_name=host._tr("收起提示","Hide hint") if opened else slot.text
                ask.pressed.connect(_turn_clue.bind(campaign,root,page_index,is_route))
                if changed_hint==flag:
                    changed_label=caption
                    ask.grab_focus()
            continue
        # Balance two lines using the actual face and wrapping rules. Keep
        # all characters intact, including player names and authored breaks.
        if caption.get_line_count()==2 and not caption.text.contains("\n"):
            for ratio in [.72,.84,.93,1.0]:
                caption.size.x=roundf(ROW_LABEL_WIDTH*ratio)
                if caption.get_line_count()==2:break
        if slot.first and entry==0:current_slot=i
        if slot.first and entry<mail_ids.size() and not mail_ids[entry].is_empty():
            var label_text:String = host._bag_mail_label(mail_ids[entry],journey.event(mail_ids[entry]))
            var pick:=_link_row(paper,i,"FindMail_"+mail_ids[entry],rows[entry])
            pick.accessibility_name = host._tr("在背包里看%s","Find %s in the bag") % label_text
            if entry==0:
                action_row=pick
            else:
                pick.pressed.connect(host._bag.bind(mail_ids[entry],true,true))
    # Keep the printed title, navigation and close tab in separate columns.
    var title_box:=Rect2(760,342,206,44) if page_count>1 else Rect2(808,342,293,44)
    title_box.position-=region.position
    var title:=UI.paper_heading(paper,"",title_box,26 if page_count>1 else 28)
    title.name="TaskSlipHeading"
    UI.contain_caption(title)
    title.text=host._tr("第 %d 天 · 备忘","Day %d · Notes")%int(journey.state.day)
    if not marks.is_empty():
        var tally_pos:=Vector2(728,738-paper.fold+paper.footer_gap)
        var tally:=UI.label(paper,"",Rect2(tally_pos-region.position,Vector2(137,36)),20,Color("396557"))
        tally.name="DailyTaskMarks"
        tally.accessibility_description=Marks.describe(campaign,str(marks.back()))
        tally.add_theme_font_override("font",UI.ACTION_FONT)
        tally.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        UI.contain_caption(tally)
        tally.text=host._tr("已办 %d 件","%d done")%marks.size()
    title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    var close:=UI.tool_close(paper,Vector2(1136,320)-region.position,host._dismiss_modal.bind(true))
    close.name="CloseTaskSlip"
    close.accessibility_name=host._tr("合上备忘","Close notes")
    var current:Dictionary=journey.current_step()
    # Until Mossner hands over the mail, the upcoming delivery (which
    # sometimes starts outside) isn't a reason to leave the counter.
    var morning_here:bool=host.view=="post_office_room" and not campaign._morning_seen()
    var away:bool=not morning_here and not current.is_empty() and not campaign.at(str(current.place))
    # At shift end there is no current delivery. The way back to the
    # post office still matters, including after a detour without the mail.
    var shift_over:bool=active_id.is_empty() and int(journey.state.day)<5 and journey.day_complete()
    if host.view not in ["post_office_room","postal_loft"] and (shift_over or campaign._awaiting_pickup()):
        away=true
    var bookmark:={"token":journey.token(),"day":journey.state.day,"page":page_index,"clue_level":level,
        "asked_route":root.get_meta("asked_route",false),"asked_suitcase":root.get_meta("asked_suitcase",false)}
    root.set_meta("task_bookmark",bookmark)
    var resume:=open.bind(campaign,bookmark)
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
        next_action=campaign.go_to_task_room
        action_name="TasksToRoom"
    elif host.view=="post_office_room" and host.post_office_room_index==0 and campaign.writing_reply():
        var started:bool=not journey.work("returned_mayor").get("answer",{}).get("actions",[]).is_empty()
        caption_text=host._tr("继续寄信","Continue") if started else host._tr("装回信","Envelope")
        next_action=campaign.open_current
        action_name="TasksToSeat"
    elif not stairs.is_empty():
        caption_text=host._tr("上楼","Upstairs") if stairs=="up" else host._tr("下楼","Downstairs")
        next_action=campaign.follow_task_stairs.bind(stairs)
        action_name="TasksUpstairs" if stairs=="up" else "TasksDownstairs"
    elif in_hand:
        action_name="TasksToInspect"
        caption_text=host._tr("看看旧信","Old letter") if journey.token()=="old_quarrel:2" else host._tr("取出来看","Take a look")
        next_action=campaign.open_current
    elif not door.is_empty():
        action_name="TasksEnterOffice" if door=="post_office" else "TasksEnterShop"
        caption_text=host._tr("进邮局","Enter") if door=="post_office" else host._tr("进店","Go in")
        next_action=campaign.enter_task_door.bind(door,root)
    elif not walk.is_empty():
        action_name="TasksWalkTogether"
        caption_text=_walk_caption(host,journey.token(),journey.step_place(),walk)
        next_action=campaign.follow_invitation.bind(journey.token(),root)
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
        caption_text=host._tr("查看信件","Inspect mail") if campaign.carried_inspection() else host._tr("到柜台查看","Inspect mail")
        next_action=campaign.open_current
    var bag:=UI.tool_action(paper,caption_text,Rect2(Vector2(874,729-paper.fold+paper.footer_gap)-region.position,Vector2(159,52)),next_action)
    UI.fit_action(bag,24)
    if action_name=="TasksWalkTogether":bag.accessibility_name=walk
    if resume_reading:
        bag.accessibility_name=host._tr("继续读艾琳的信","Resume reading Irene’s letter")
    bag.name=action_name
    # Let a click on the direction do what its footer already offers.
    # At the counter, resume the actual paper without adding private mail
    # to bag listings, and keep the separate bag shortcut available.
    if current_slot>=0 and mail_ids[0].is_empty():
        var at_counter:bool=host.view=="post_office_room" and host.post_office_room_index==0
        var pickup:bool=at_counter and campaign._morning_seen() and campaign._awaiting_pickup()
        if action_name!="TasksToBag" or pickup or counter_letter or nearby!=null:
            action_row=_link_row(paper,current_slot,"FollowTask",rows[0])
    # Decide only after the footer has resolved the actual action. A
    # specific action (including the reply) belongs to both targets.
    # When the footer is just a map or a bag, a named envelope still
    # selects that envelope, without choosing an address for the player.
    if action_row!=null and not mail_ids[0].is_empty() and action_name in ["TasksToMap","TasksToBag"] and not counter_letter and nearby==null:
        action_row.pressed.connect(host._bag.bind(mail_ids[0],true,true))
        action_row=null
    if action_row!=null:
        if action_name=="TasksToBag":
            next_action=campaign.open_current
            caption_text=rows[0]
        if nearby!=null:
            next_action=_follow_nearby.bind(campaign,root,nearby)
            caption_text=host._tr("看看托盘","Check tray") if nearby.name==&"SharingTray" else rows[0]
        action_row.accessibility_name=caption_text
        action_row.pressed.connect(next_action)
        # The optional suitcase hint can be constructed before the link.
        # Enter should follow the visible errand when the slip first opens.
        if previous==null:action_row.grab_focus()
    var notes:=UI.tool_action(paper,host._tr("随信手记","Journal"),Rect2(Vector2(1046,729-paper.fold+paper.footer_gap)-region.position,Vector2(160,52)),campaign.show_mail_records.bind(0.0,false,0.0,resume))
    notes.name="OpenMailRecords"
    notes.accessibility_name=notes.text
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
        if previous and changed_hint.is_empty():
            (prev if next.disabled or (not forward and not prev.disabled) else next).grab_focus()
    if previous==null:
        preload("res://scripts/ui/paper_presentation.gd").fade_in(paper)
    elif not changed_hint.is_empty():
        if changed_label:
            changed_label.modulate.a=.55
            changed_label.create_tween().tween_property(changed_label,"modulate:a",1.0,.13)
    else:
        # Keep the clip, footer and hit targets fixed during fast paging.
        var ink:=paper.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        for caption:Label in captions:
            caption.modulate.a=.60
            ink.tween_property(caption,"modulate:a",1.0,.13)

static func _link_row(paper:TaskSheet,i:int,id:String,description:String)->MailLine:
    var pick:=MailLine.new()
    preload("res://scripts/campaign/daily_mail_desk.gd").bare(pick)
    pick.name=id
    pick.accessibility_description=description
    pick.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    var region:Rect2=REGIONS.clipped
    var target:=TaskSheet.ruling(i)
    if paper.quote_rows>1:target=paper.quote_area()
    UI.place(pick,paper,target)
    paper.links.append(i)
    pick.circle=Vector2(ROW_CHECK_X,ROW_CHECK_Y[i])-region.position-pick.position
    if paper.quote_rows>1:pick.circle.y=target.size.y*.5
    pick.add_theme_stylebox_override("pressed",UI.ink_focus(Color("42675434")))
    pick.add_theme_stylebox_override("focus",UI.ink_focus(Color("8d68412b")))
    pick.add_theme_stylebox_override("hover",UI.ink_focus(Color("8d684119")))
    return pick

static func _page_shortcut(button:Button,key:Key)->void:
    var press:=InputEventKey.new()
    press.keycode=key
    button.shortcut=Shortcut.new()
    button.shortcut.events=[press]
