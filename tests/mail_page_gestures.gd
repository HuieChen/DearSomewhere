extends "res://tests/five_day_playthrough.gd"
## Pointer routes and printed text on real letter controls. Each day is staged.
const Paper = preload("res://scripts/campaign/campaign_paper.gd")
const CASES := {"grandmother":3,"cat_letter":3,"food_application":0,"war_letter":1,"visible":0,"last_letter":1}
const INSERTS := {"food_application":0,"war_letter":1,"old_quarrel":5,"visible":0,"solmere":0,"last_letter":1}
var english := false
var compare := false
var actions:Array[String]=[]
var observations:Dictionary={}

func mouse(point:Vector2,state:String) -> void:
    var pos:=root.get_final_transform()*point
    var event:InputEventMouse
    if state in ["down","up","cancel"]:
        var press:=InputEventMouseButton.new()
        press.button_index=MOUSE_BUTTON_LEFT
        press.pressed=state=="down"
        press.canceled=state=="cancel"
        event=press
    else:
        event=InputEventMouseMotion.new()
    event.position=pos
    event.global_position=pos
    if state in ["down","move"]:event.button_mask=MOUSE_BUTTON_MASK_LEFT
    Input.parse_input_event(event)
    await process_frame

func grab(point:Vector2)->void:
    await mouse(point,"hover")
    await mouse(point,"down")

func frame(tag:String)->void:
    await RenderingServer.frame_post_draw
    verify(root.get_texture().get_image().save_png(evidence+tag+".png")==OK,tag+" captured")

func saved_paper(id:String)->Dictionary:
    var journey=host.campaign.journey
    var saved:Variant=JSON.parse_string(FileAccess.get_file_as_string(journey.path))
    if not verify(saved is Dictionary and saved.get("events",{}).has(id),id+" readable journey on disk"):return {}
    var event:Dictionary=saved.events[id]
    var index:=int(journey.state.events[id].step)
    if not verify(int(event.step)==index,id+" reopening will resume the same step"):return {}
    var answer:Dictionary=event.work.get(str(index),{}).get("answer",{})
    verify(answer==JSON.parse_string(JSON.stringify(journey.work(id).get("answer",{}))),id+" disk and runtime bookmark agree")
    return answer

func stage_mail(id:String,open:bool,step_index:=-1)->Control:
    var j=host.campaign.journey
    var item:Dictionary=j.event(id)
    for prior in item.get("after",[]):
        j.state.events[prior].done=true
        j.state.events[prior].step=j.event(prior).steps.size()
    j.state.selected=id
    j.state.day=item.day
    j.state.get_or_add("briefings",{})[str(item.day)]=true
    var entry:Dictionary=j.state.events[id]
    entry.done=false
    entry.collected=true
    entry.step=CASES[id] if step_index<0 else step_index
    var step:Dictionary=item.steps[entry.step]
    if step.has("when"):
        entry.choices["2"]={"choice":step.when.value}
        j.state.flags[step.when.key]=step.when.value
    if id=="cat_letter":j.state.flags.cat_open="naonao"
    entry.work[str(entry.step)]={"answer":{"extracted":true}} if open and step.has("pull_sheet") else {}
    var paper:=Paper.new()
    host.modal=paper
    host.add_child(paper)
    paper.size=Vector2(1600,900)
    paper.configure(host.campaign,item.steps[entry.step])
    await settle(.41)
    return paper

func pocket()->void:
    var paper:=await stage_mail("food_application",false)
    var pull=node("DrawOutLetter")
    if not verify(is_instance_valid(pull),"Day 2 authorised envelope on counter"):return
    var point:Vector2=pull.get_global_transform()*pull.grip()
    actions.clear()
    await grab(point)
    await mouse(point-Vector2(0,118),"move")
    await mouse(point,"move")
    await mouse(point,"up")
    await settle(.37)
    observations["returned_flap_opens"]=pull.opened
    if not compare:
        verify(not pull.opened and not paper.answer.get("flap_open",false),"return to sender position cancels")
        verify("letter_fold" not in actions and "paper" not in actions,"no false opening sound")
        await grab(point)
        await mouse(point-Vector2(0,28),"move")
        await mouse(point-Vector2(0,30),"hover")
        verify(not pull.dragging,"missing release lets go of the seal")
        await mouse(point-Vector2(0,70),"up")
        await settle(.36)
        if not verify(not pull.opened and not paper.answer.get("flap_open",false) and not actions.has("letter_fold"),
                "late button-up cannot break the seal"):return
    if not pull.opened:await click_at(point)
    await settle(.38)
    verify(pull.opened and pull.sheet.visible,"tap lifts seal")
    point=pull.get_global_transform()*pull.grip()
    actions.clear()
    await grab(point)
    await mouse(point-Vector2(0,110),"move")
    await mouse(point,"up")
    await settle(.45)
    observations["returned_paper_extracted"]=paper.answer.get("extracted",false)
    if compare:return
    if not verify(is_instance_valid(pull) and not paper.answer.get("extracted",false),"draw back cancels extraction"):return
    verify("paper" not in actions and "flip" not in actions,"no paper confirmation on cancellation")
    verify(actions.count("paper_touch")==1 and actions.count("paper_stop")==1,"partial pull has one touch and one landing")
    await grab(point)
    await mouse(point-Vector2(0,182),"move")
    await mouse(point-Vector2(0,112),"up")
    await settle(.36)
    if not verify(is_instance_valid(pull) and pull.opened and is_zero_approx(pull.progress)
            and not saved_paper("food_application").get("extracted",false),"the last movement on release can put an open insert back"):return
    verify(pull.bounds.size.y>=285 and pull.flap.uv==pull.inside_uv and pull.inside_uv!=pull.outside_uv,"the lifted flap shows the inside of the enlarged pocket")
    await frame("02-rest")
    var up:=point-Vector2(0,64)
    var contacts:Array[String]=[]
    pull.paper_contact.connect(func(cue:String):contacts.append(cue))
    await grab(point)
    await mouse(up,"move")
    await mouse(up,"up")
    await settle(.36)
    verify(contacts==["paper_touch","paper_stop"] and pull.opened and is_zero_approx(pull.progress),
        "a partial pull above flap height lands once in the open pocket")
    await grab(point)
    await mouse(point-Vector2(0,122),"move")
    pull.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    await mouse(point-Vector2(0,122),"up")
    await settle(.40)
    if not verify(is_instance_valid(pull) and not pull.dragging and pull.opened and is_zero_approx(pull.progress)
            and not paper.answer.get("extracted",false),"switching applications keeps only the saved open flap"):return
    await grab(point)
    var high:=point-Vector2(0,192)
    await mouse(high,"move")
    await mouse(high,"cancel")
    await mouse(point,"down")
    verify(pull.dragging and pull.grip_rise>6,"catch a moving insert without pulling on it")
    await mouse(point+Vector2(0,3),"up")
    await settle(.38)
    if not verify(is_instance_valid(pull) and pull.opened and is_zero_approx(pull.progress)
            and not saved_paper("food_application").get("extracted",false),"letting go of a caught insert is not a tap to open it"):return
    await grab(point)
    await mouse(high,"move")
    await mouse(high,"cancel")
    await mouse(point,"down")
    verify(pull.dragging and pull.grip_rise>104,"catch the returning paper above extraction height")
    await mouse(point+Vector2(0,12),"up")
    await settle(.4)
    if not verify(is_instance_valid(pull) and is_zero_approx(pull.progress) and not paper.answer.get("extracted",false)
            and not actions.has("paper"),"pushing a caught insert down cannot extract it"):return
    contacts.clear()
    await grab(point)
    await mouse(up,"move")
    await frame("02-insert")
    await mouse(up,"up")
    await mouse(point,"down")
    var y:float=pull.sheet.position.y
    await mouse(point-Vector2(0,8),"move")
    verify(pull.dragging and absf(pull.sheet.position.y-y+8.0)<1,"regrab follows the point on the returning sheet")
    await mouse(point-Vector2(0,130),"up")
    await settle(.52)
    verify(paper.answer.get("extracted",false) and node("DrawOutLetter")==null,"fast release extracts exactly once")
    verify(actions.count("paper")==1,"one rustle for successful extraction")
    verify(not contacts.has("paper_stop"),"catching the insert interrupts its landing sound")

func push_back(paper:Control,leaf:Control,side:int,id:String)->bool:
    var home:=leaf.position
    var center:=leaf.get_global_rect().get_center()
    var page:int=paper.page
    var seen:Array=paper.answer.seen.duplicate()
    var turns:=actions.count("sheet_turn")
    var out:=Vector2(side,0)
    await grab(center)
    await mouse(center+out*224,"move")
    await mouse(center+out*224,"cancel")
    await mouse(center+out*80,"down")
    verify((leaf.position.x-home.x)*side>100 and leaf.get_parent().held==leaf,id+" caught while returning")
    await mouse(center+out*62,"move")
    await mouse(center+out*62,"up")
    await settle(.36)
    return verify(paper.page==page and leaf.position.is_equal_approx(home) and paper.answer.seen==seen
            and actions.count("sheet_turn")==turns,id+" pushing back cannot turn or mark a sheet read")

func sheets(id:String)->void:
    var paper:=await stage_mail(id,true)
    var scan:=id=="war_letter" and english
    if id=="cat_letter":
        verify(node("DrawOutLetter")==null and host.campaign.journey.state.flags.cat_open=="naonao","read the sheets already opened by Naonao")
    var first:Control=node("WarFacsimileScroll" if scan else "Leaf_0")
    if not verify(first!=null,id+" mounted"):return
    var home:=first.position
    var center:=first.get_global_rect().get_center()
    var page_step:=Vector2(166,5)
    var scroll_y:=0
    if not compare and not scan:
        for document:RichTextLabel in paper.reading_stack.documents:
            var source:=document.get_parsed_text()
            verify(not source.is_empty() and document.get_content_height()<=document.size.y,id+" all lines fit on the sheet")
            var split_words:Array[String]=[]
            for item:RegExMatch in RegEx.create_from_string("[A-Za-z]{2,}").search_all(source):
                var line:=document.get_character_line(item.get_start())
                if line<0 or line!=document.get_character_line(item.get_end()-1):split_words.append(item.get_string())
                if not english and line>=0 and id=="grandmother" and item.get_string()=="Solmere":
                    var span:=document.get_line_range(line)
                    verify(source.substr(span.x,span.y-span.x).strip_edges()!="Solmere","the town name stays with its sentence")
            verify(split_words.is_empty(),id+" whole words and names "+str(split_words))
    if not compare:
        # Try this before any navigation. A false turn would permanently
        # record page two even if the next gesture returned to page one.
        if not await push_back(paper,first,-1,id):return
    if not compare and not scan and paper.reading_stack.leaves.size()>1:
        await roll_paper(center,1)
        await settle(.4)
        verify(paper.page==1,id+" wheel turns one loose page")
        await key(KEY_PAGEUP)
        await settle(.4)
        verify(paper.page==0,id+" page up retraces the same stack")
        await key(KEY_PAGEDOWN)
        await settle(.4)
        verify(paper.page==1,id+" page down advances")
        await roll_paper(center,-1)
        await settle(.4)
        verify(paper.page==0,id+" reverse wheel returns to page one")
    if scan:
        await click_at(node("ScanSize").get_global_rect().get_center())
        await settle(.26)
        center=first.get_global_rect().get_center()
        home=first.position
        await roll_paper(center,1)
        await settle(.25)
        verify(paper.page==0 and first.scroll_vertical>0,"wheel scrolls the original within page one")
        first.scroll_vertical=120
        await process_frame
        scroll_y=first.scroll_vertical
        verify(scroll_y>0,"a section of the scan has been read")
    actions.clear()
    await grab(center)
    await mouse(center+page_step,"move")
    await process_frame
    observations[id+"_end_travel"]=absf(first.position.x-home.x)
    if not compare:verify(absf(first.position.x-home.x)<21,id+" first page resists wrong direction")
    await mouse(center+page_step,"up")
    await settle(.25)
    verify(first.position.is_equal_approx(home) and paper.page==0,id+" first edge stays put")
    await grab(center)
    await mouse(center+Vector2(-95,166),"move")
    await mouse(center+Vector2(-95,166),"up")
    await settle(.37)
    observations[id+"_vertical"]=paper.page
    if not compare:verify(paper.page==0,id+" vertical gesture cannot mark a sheet read")
    if scan and not compare:
        verify(first.scroll_vertical==0,"pulling the print down reaches its top edge")
        await grab(center)
        await mouse(center+Vector2(0,95),"move")
        await mouse(center+Vector2(0,73),"move")
        verify(first.scroll_vertical==22,"reversing at the top edge moves the print immediately")
        await mouse(center,"cancel")
        await grab(center)
        await mouse(center-Vector2(0,18),"move")
        var wheel:=InputEventMouseButton.new()
        wheel.position=root.get_final_transform()*center
        wheel.global_position=wheel.position
        wheel.button_mask=MOUSE_BUTTON_MASK_LEFT
        wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
        wheel.pressed=true
        Input.parse_input_event(wheel)
        await process_frame
        wheel=wheel.duplicate()
        wheel.pressed=false
        Input.parse_input_event(wheel)
        await process_frame
        var after_wheel:int=first.scroll_vertical
        await mouse(center-Vector2(0,28),"move")
        verify(after_wheel>18 and first.scroll_vertical==after_wheel+10,"a held drag continues from the wheel's new line")
        await mouse(center,"cancel")
        await grab(center)
        await mouse(center+Vector2(-3,-48),"move")
        verify(absi(first.scroll_vertical-48)<=1,"the print follows the pointer while held")
        await mouse(center+Vector2(-155,-70),"move")
        await mouse(center+Vector2(-155,-70),"up")
        verify(paper.page==0 and absi(first.scroll_vertical-70)<=1 and not actions.has("sheet_turn"),
            "drifting sideways while scrolling does not turn the sheet")
        await grab(center)
        await mouse(center+Vector2(0,-80),"move")
        await mouse(center+Vector2(0,-80),"cancel")
        verify(absi(first.scroll_vertical-70)<=1 and paper.page==0,"cancel returns to the previous line")
        await grab(center)
        await mouse(center+Vector2(2,70-scroll_y),"up")
        verify(first.scroll_vertical==scroll_y,"a quick vertical pull works between frames")
        await grab(center)
        await mouse(center-Vector2(44,0),"move")
        await mouse(center-Vector2(44,0),"up")
        await grab(center)
        await mouse(center+Vector2(1,-52),"move")
        verify(first.scroll_vertical==scroll_y+52,"catching a returning sheet allows a fresh vertical pull")
        await mouse(center,"up")
        await settle(.22)
        verify(first.position.is_equal_approx(home) and first.scroll_vertical==scroll_y and paper.page==0,
            "reversing the pull brings the line back without a page turn")
    if paper.page!=0:
        await key(KEY_LEFT)
        await settle(.32)
    actions.clear()
    if not compare:
        await grab(center)
        await mouse(center-page_step,"move")
        await mouse(center-page_step,"hover")
        await settle(.2)
        var stack:Control=first.get_parent()
        verify(stack.held==null and not stack.lifted and first.position.is_equal_approx(home),id+" lost mouse-up restores the paper and its buttons")
        await mouse(center-page_step,"up")
        await settle(.35)
        verify(paper.page==0 and not actions.has("sheet_turn"),id+" late release cannot turn a recovered page")
    await grab(center)
    await mouse(center-page_step,"move")
    await mouse(center-page_step,"cancel")
    if id=="grandmother" and not compare:
        await mouse(center,"down")
        await mouse(center,"up")
    await settle(.28)
    verify(paper.page==0 and first.position.is_equal_approx(home) and not actions.has("sheet_turn"),id+" cancelled drag")
    await grab(center)
    await mouse(center-page_step,"move")
    if not compare:verify(absf(first.position.x-home.x+page_step.x)<2.0 and first.scale==Vector2.ONE,id+" paper follows hand")
    await mouse(center-page_step,"up")
    await settle(.36)
    if compare and paper.page!=1:
        observations[id+"_forward"]=paper.page
        return
    if not verify(paper.page==1 and actions.count("sheet_turn")==1,id+" turns once"):return
    var second:Control=node("WarFacsimileScroll" if scan else "Leaf_1")
    if not verify(is_instance_valid(second) and second!=first,id+" second sheet is separate"):return
    if not compare and not await push_back(paper,second,1,id):return
    center=second.get_global_rect().get_center()
    await grab(center)
    await mouse(center+page_step,"move")
    if not compare:
        verify(paper.finish_button.modulate.a==0 and paper.finish_button.mouse_filter==Control.MOUSE_FILTER_IGNORE,id+" no finish label or hit over moving ink")
        await frame(id+"-return")
    await mouse(center+page_step,"up")
    await settle(.35)
    observations[id+"_reverse"]=paper.page
    if compare:return
    verify(paper.page==0 and actions.count("sheet_turn")==2,id+" same page can be dragged right")
    verify(paper.finish_button.modulate.a==1 and paper.finish_button.mouse_filter==Control.MOUSE_FILTER_STOP,id+" finish action restored on landing")
    verify(first.position.is_equal_approx(home) and first.scale==Vector2.ONE,id+" returns to same registration")
    verify(0 in paper.answer.seen and 1 in paper.answer.seen,id+" reading progress retained")
    var tab:=node("CampaignClose") as Button
    verify(tab.visible and tab.get_global_rect().size.x>=80 and not tab.get_theme_stylebox("normal") is StyleBoxEmpty,id+" same paper return tab as the first letter")
    verify(not tab.get_global_rect().intersects(paper.finish_button.get_global_rect()),id+" filing and closing stay distinct")
    await frame(id+"-rest")
    if scan:verify(first.scroll_vertical==scroll_y,"returns to the same handwriting")
    await grab(center)
    await mouse(center-page_step,"up")
    await settle(.38)
    verify(paper.page==1 and actions.count("sheet_turn")==3,id+" down/up without intermediate motion")
    await key(KEY_LEFT)
    await settle(.16)
    verify(paper.page==0 and actions.count("sheet_turn")==4,id+" arrow after swipe")
    if id=="grandmother":
        await grab(center)
        await mouse(center-Vector2(56,0),"move")
        await mouse(center-Vector2(56,0),"up")
        await mouse(center,"down")
        var x:=first.position.x
        await mouse(center-Vector2(10,0),"move")
        verify(absf(first.position.x-x+10)<2,"the same point stays held on regrab")
        await mouse(center-page_step,"move")
        paper.reading_stack.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
        await mouse(center-page_step,"up")
        await settle(.3)
        verify(paper.page==0 and first.position.is_equal_approx(home) and not paper.reading_stack.lifted,"focus loss restores paper and controls")
        verify(node("PageNext").modulate.a==1 and actions.count("sheet_turn")==4,"no stray turn on release")
    if id=="last_letter":
        await slide_on_desk(center,center-page_step)
        await settle(.20)
        await slide_on_desk(center,center-page_step)
        await settle(.20)
        verify(paper.page==2 and actions.count("sheet_turn")==6,"day five third page reached once")
        await slide_on_desk(center,center+page_step)
        await settle(.20)
        verify(paper.page==1 and actions.count("sheet_turn")==7,"day five returns to the middle sheet")
        await frame("05-middle")
        actions.clear()
        await key(KEY_L)
        await settle(.30)
        await key(KEY_L)
        await settle(.35)
        verify(actions.count("tool")==1 and actions.count("loupe_rest")==1,"lift and return give distinct feedback once")

func fast_insert(id:String)->void:
    var paper:=await stage_mail(id,false,INSERTS[id])
    var pull=node("DrawOutLetter")
    if not verify(is_instance_valid(pull) and not pull.opened,id+" starts with the correct unopened mail"):return
    var grip:Vector2=pull.grip()
    var transform:Transform2D=pull.get_global_transform()
    var top:=transform*grip
    var events:Array[String]=[]
    pull.unsealed.connect(func():events.append("flap"))
    pull.extracted.connect(func():events.append("extract"))
    var before:=FileAccess.get_file_as_bytes(host.campaign.journey.path)
    var edge:Vector2=Vector2(pull.bounds.get_center().x,pull.bounds.position.y-22)
    verify(not pull._has_point(edge),id+" a sealed envelope has no invisible grip above it")
    await grab(top)
    await mouse(transform*(grip-Vector2(0,182)),"move")
    var high:float=pull.sheet.position.y
    verify(pull._has_point(edge),id+" the revealed edge is reachable above the pocket")
    await mouse(transform*(grip-Vector2(0,112)),"move")
    verify(absf(pull.sheet.position.y-high-70.0)<1.5,id+" the insert follows the hand back before release")
    await mouse(transform*(grip-Vector2(0,112)),"up")
    if pull.sheet.visible:
        var landing:Tween=pull.motion
        pull._preview_edge(false)
        verify(pull.motion==landing,id+" leaving the shrinking hit area does not interrupt the return")
    await settle(.4)
    if not verify(is_instance_valid(pull) and not pull.opened and events.is_empty()
            and FileAccess.get_file_as_bytes(host.campaign.journey.path)==before,id+" a partial reversal leaves the seal and save untouched"):return
    verify(not pull._has_point(edge),id+" the edge stops accepting touches once hidden")
    await grab(top)
    await mouse(transform*(grip-Vector2(0,83)),"move")
    if not verify(pull.dragging and pull.sheet.visible,id+" the paper comes into view after the flap lifts"):return
    var raised:float=pull.sheet.position.y
    await mouse(transform*(grip-Vector2(0,123)),"move")
    var travel:float=raised-pull.sheet.position.y
    observations[id+"_paper_travel"]=travel
    verify(absf(travel-40)<1.5 and pull.sheet.scale==Vector2.ONE,id+" forty pixels of travel move the insert forty pixels")
    await mouse(transform*(grip-Vector2(0,83)),"move")
    verify(absf(pull.sheet.position.y-raised)<1.5,id+" the return retraces the same point")
    await mouse(top,"up")
    await settle(.36)
    if not verify(is_instance_valid(pull) and not pull.opened and events.is_empty() and not paper.answer.get("flap_open",false),
            id+" returning to the start leaves the mail sealed"):return
    # The whole pull fits between two frames on a quick release.
    await grab(top)
    await mouse(transform*(grip-Vector2(0,128)),"up")
    var until:=Time.get_ticks_msec()+3500
    while (is_instance_valid(pull) or paper.table_saving) and Time.get_ticks_msec()<until:await process_frame
    verify(events==["flap","extract"] and node("DrawOutLetter")==null,id+" quick pull opens and extracts exactly once")
    var stored:=saved_paper(id)
    verify(stored.get("extracted",false),id+" the saved insert agrees with the visible page")
    if id in ["solmere","food_application"]:
        var read:=node("ReadEnclosedLetter")
        if not verify(is_instance_valid(read) and read.is_visible_in_tree(),id+" original enclosure is reachable"):return
        await click_at(read.get_global_rect().get_center())
        if not verify(is_instance_valid(paper.reading_stack),id+" opens the letter inside"):return
        await read_both_ways(id,paper,paper.reading_stack,true)
        var put_back:=node("EnclosureBack")
        if not verify(is_instance_valid(put_back),id+" return tab mounted"):return
        await click_at(put_back.get_global_rect().get_center())
        verify(node("EnclosureBack")==null and node("ReadEnclosedLetter")!=null and node("DrawOutLetter")==null,
            id+" returns to the open envelope without extracting twice")

# Check each landing, including a second attempt at both ends. Returning an
# enclosure is separate from recording observations on the envelope itself.
func read_both_ways(id:String,paper:Control,pile:Control,enclosure:bool)->void:
    var last:int=pile.leaves.size()-1
    var visits:Array[int]=[]
    var original:Dictionary=paper.answer.duplicate(true)
    for side:int in [1,-1]:
        for n in last+1:
            var target:=clampi(n+1 if side==1 else last-n-1,0,last)
            var current:Control=pile.leaves[pile.current]
            var center:=current.get_global_rect().get_center()
            await grab(center)
            await mouse(center-Vector2(side*101,3),"move")
            await mouse(center-Vector2(side*147,6),"up")
            await settle(.32)
            if paper.table_saving:await paper.wait_for_pending_save()
            var number:int=paper.manuscript_page if enclosure else paper.page
            if not verify(number==target and pile.current==target and pile.held==null and not pile.lifted
                    and pile.get_child(-1)==pile.leaves[target],id+" lands on the visible sheet "+str(target+1)):return
            visits.append(number)
            if enclosure:
                verify(paper.answer==original,id+" reading a sheet adds no external clue")
            else:
                var saved:=saved_paper(id)
                verify(saved.get("page",-1)==target and float(target) in saved.get("seen",[]),id+" saves the sheet in view")
            if n==last-1 and side==1:await frame(id+"-last")
    observations[id+"_round_trip"]=visits

func fast_stack(id:String)->void:
    var paper:=await stage_mail(id,true)
    var leaf:Control=node("WarFacsimileScroll" if id=="war_letter" and english else "Leaf_0")
    if not verify(is_instance_valid(leaf),id+" first sheet for rapid turns"):return
    var pile:Control=leaf.get_parent()
    var turns:Array[int]=[]
    var moving:Array[Control]=[]
    pile.changed.connect(func(i:int):
        turns.append(i)
        moving.append(pile.get_child(-1)))
    var center:=leaf.get_global_rect().get_center()
    var next:=center-Vector2(142,0)
    var back:=center+Vector2(142,0)
    var end:int=2 if pile.leaves.size()>2 else 0
    var before:=FileAccess.get_file_as_bytes(host.campaign.journey.path)
    var seen:Array=paper.answer.seen.duplicate()
    await grab(center)
    await mouse(center-Vector2(186,0),"move")
    await mouse(center-Vector2(104,0),"up")
    await settle(.36)
    if not verify(turns.is_empty() and pile.current==0 and paper.answer.seen==seen and not pile.lifted
            and FileAccess.get_file_as_bytes(host.campaign.journey.path)==before,id+" reversing above threshold does not read a new page"):return
    await grab(center)
    await mouse(next,"up")
    await mouse(center,"down")
    verify(pile.turn_motion!=null and pile.held==pile.leaves[1],id+" new grip reaches the incoming page")
    await mouse(next if end==2 else back,"up")
    await settle(.54)
    if paper.table_saving:await paper.wait_for_pending_save()
    var stored:=saved_paper(id)
    observations[id+"_swipes"]=turns.duplicate()
    if not verify(turns==[1,end] and paper.page==end and pile.current==end and not pile.lifted
            and stored.get("page",-1)==end and 1.0 in stored.get("seen",[]),id+" two separate swipes land and save in order"):return
    verify(moving==[pile.leaves[0],pile.leaves[1]],id+" each swipe moves the actual sheet in hand")
    verify(pile.get_child(-1)==pile.leaves[end] and pile.leaves[end].scale==Vector2.ONE,id+" the current sheet is topmost at full size")
    turns.clear()
    await grab(center)
    await mouse(back if end==2 else next,"up")
    await mouse(center,"down")
    await mouse(back,"move")
    await settle(.24)
    verify(pile.held==pile.leaves[1] and absf(pile.held.position.x-pile.at_rest.x-142)<2.0,
        id+" a held second drag stays under the pointer after landing")
    await mouse(center+Vector2(103,0),"move")
    await mouse(center+Vector2(103,0),"up")
    await settle(.36)
    verify(turns==[1] and paper.page==1 and not pile.lifted and pile.held==null and saved_paper(id).get("page",-1)==1,
        id+" pushing back the second swipe keeps the first turn only")
    turns.clear()
    await grab(center)
    await mouse(back,"up")
    await mouse(center,"down")
    await mouse(next,"move")
    pile.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    await mouse(next,"up")
    await settle(.42)
    verify(turns==[0] and paper.page==0 and not pile.lifted and pile.held==null,id+" focus loss drops the pending swipe only")
    if pile.leaves.size()>2:
        turns.clear()
        await roll_paper(center,1)
        await roll_paper(center,1)
        await settle(.32)
        verify(turns==[1] and paper.page==1,id+" repeated wheel ticks cannot skip an unread page")
        await roll_paper(center,-1)
        await settle(.32)
    if paper.table_saving:await paper.wait_for_pending_save()
    if verify(paper.page==0,id+" back on the first page"):await read_both_ways(id,paper,pile,false)
    if id=="war_letter" and paper.page==0:
        # No motion callbacks between button edges. All six turns begin
        # before the usual quarter-second animation could have finished.
        turns.clear()
        await mouse(center,"hover")
        for i in 6:
            await mouse(center,"down")
            await mouse(next,"up")
        await settle(.68)
        if paper.table_saving:await paper.wait_for_pending_save()
        observations[id+"_quick_run"]=turns.duplicate()
        stored=saved_paper(id)
        verify(turns==[1,2,3,4,5,6] and paper.page==6 and stored.get("page",-1)==6 and not pile.lifted
                and pile.get_child(-1)==pile.leaves[6],id+" six quick swipes reach every original in sequence")

func run()->void:
    var args:=OS.get_cmdline_user_args()
    if not str(args).contains("--final-save=user://qa/") or not str(args).contains("--qa-out="):
        quit(2)
        return
    english="--english" in args
    compare="--compare-original" in args
    root.unfocusable=true
    root.size=Vector2i(960,540) if english else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.path="user://qa/hand/options.json"
    host.core.save_path="user://qa/hand/exploration.json"
    host.preferences.values.language="en" if english else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var journey=host.campaign.journey
    journey.path="user://qa/hand/journey.json"
    verify(journey.new_journey(),"isolated save")
    journey.state.intro_seen=true
    host._post_office_room(0)
    await settle(.4)
    host.sound.cue_played.connect(func(kind:String,_sample:String):actions.append(kind))
    var rapid:="--rapid" in args
    for id:String in CASES:
        print("HAND ",id)
        if rapid:
            if id!="food_application":await fast_stack(id)
        elif id=="food_application":await pocket()
        else:await sheets(id)
        if is_instance_valid(host.modal):host._close()
        await settle(.18)
    if rapid:
        for id:String in INSERTS:
            print("PULL ",id)
            await fast_insert(id)
            host._close()
            await settle(.18)
    host.sound.shutdown()
    var deadline:=Time.get_ticks_msec()+1500
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:
        await process_frame
    verify(not host.sound.has_pending_playbacks(),"native paper and ambient voices retired before exit")
    FileAccess.open(evidence+"hand.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":errors,"observations":observations},"  "))
    print("MAIL_HAND ",host.preferences.values.language," ",checks," failures=",errors)
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)
