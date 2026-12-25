extends "res://tests/five_day_playthrough.gd"
## External graphical check. No game edits, OS pointer or original-save writes.
## --before records the old projection churn without requiring retained objects.
## --day=2 (or 3,4) --english --from-story=<completed QA campaign.json> --shots
const DeskBake = preload("res://scripts/campaign/daily_mail_desk.gd")
const PaperBake = preload("res://scripts/campaign/campaign_paper.gd")
const DayState = preload("res://scripts/campaign/five_day_state.gd")
var day_no:=2
var lang:="zh"
var first_id:=""
var picked_token:=""
var origin_save:=""
var before:=false
var snaps:=false
var records:Dictionary={}
var sample_on:=false
var last_post:=0
var process_at:=0
var draw_at:=0
var mark_at:=0
var paper_entered:=0
var marker_count:=0
var frames:Array=[]
var slots:Array=[]
var save_folder:=""

func run()->void:
    var args:=OS.get_cmdline_user_args()
    before="--before" in args
    snaps="--shots" in args
    lang="en" if "--english" in args else "zh"
    var width:=960 if "--small" in args else 1280
    save_folder="user://qa/desk-bake-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()]
    evidence=save_folder+"report/"
    for arg:String in args:
        if arg.begins_with("--day="):day_no=int(arg.trim_prefix("--day="))
        if arg.begins_with("--qa-draw-width="):width=int(arg.trim_prefix("--qa-draw-width="))
        if arg.begins_with("--from-story="):origin_save=arg.trim_prefix("--from-story=")
        if arg.begins_with("--qa-out="):evidence=arg.trim_prefix("--qa-out=").trim_suffix("/")+"/"
    var out_path:=ProjectSettings.globalize_path(evidence).replace("\\","/").simplify_path()
    var project:=ProjectSettings.globalize_path("res://").replace("\\","/").trim_suffix("/")
    if not out_path.is_absolute_path() or out_path.to_lower().begins_with(project.to_lower()+"/") or out_path.to_lower()==project.to_lower():
        push_error("Use a dedicated --qa-out outside the project")
        quit(2)
        return
    evidence=out_path.trim_suffix("/")+"/"
    if not day_no in [2,3,4] or not width in [960,1280,1600,1920] or DisplayServer.get_name()=="headless":
        push_error("Graphical day 2, 3 or 4 and a standard 16:9 size required")
        quit(2)
        return
    if DirAccess.make_dir_recursive_absolute(evidence)!=OK or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save_folder))!=OK:
        push_error("Cannot create isolated output")
        quit(2)
        return
    slots=DeskBake.BATCHES[day_no-1].duplicate()
    first_id=slots[0]
    picked_token=first_id+(":1" if day_no==3 else ":0")
    root.unfocusable=true
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(width,roundi(width*9.0/16.0))
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    records={"day":day_no,"language":lang,"before":before,"event":first_id,
        "source":origin_save if not origin_save.is_empty() else "synthetic",
        "save":ProjectSettings.globalize_path(save_folder),"width":width,"hover":[],"stages":{}}
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path=save_folder+"world.json"
    host.preferences.path=save_folder+"preferences.json"
    host.preferences.values.language=lang
    host.preferences.values.text_speed="normal" if normal_text else "instant"
    host.campaign.journey.path=save_folder+"story.json"
    host.core.new_game()
    if _make_morning():
        await _exercise()
    sample_on=false
    if process_frame.is_connected(_begin_frame):
        process_frame.disconnect(_begin_frame)
        RenderingServer.frame_pre_draw.disconnect(_predraw)
        RenderingServer.frame_post_draw.disconnect(_postdraw)
        host.child_entered_tree.disconnect(_child_entered)
        host.campaign.journey.task_marked.disconnect(_task_earned)
    records["checks"]=checks
    records["failures"]=errors
    records["frames"]=frames
    var file:=FileAccess.open(evidence+"receipt.json",FileAccess.WRITE)
    if file!=null:
        file.store_string(JSON.stringify(records,"  ",true,true))
        file.close()
    else:
        verify(false,"write external receipt")
    print("DESK_BAKE D",day_no," ",lang," before=",before," checks=",checks," failures=",errors.size(),
        " reuse=",records.get("reuse",{})," timing=",records.get("timing",{})," out=",evidence)
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)

func _make_morning()->bool:
    var j=host.campaign.journey
    if not verify(j.new_journey(),"new isolated campaign"):return false
    if not origin_save.is_empty():
        # Import only earlier chapters from a finished journey. Never direct a writer there.
        var source:=JSON.new()
        if not verify(FileAccess.file_exists(origin_save) and source.parse(FileAccess.get_file_as_string(origin_save))==OK and source.data is Dictionary,"read completed QA story"):return false
        var chapters:Dictionary=source.data.get("chapter_saves",{})
        var last_night:=str(day_no-1)
        if not verify(chapters.has(last_night) and j._valid_save(chapters[last_night]),"valid previous night "+last_night):return false
        j.state=chapters[last_night].duplicate(true)
        var prior:Dictionary={}
        for k:int in range(1,day_no-1):
            if chapters.has(str(k)):prior[str(k)]=chapters[str(k)].duplicate(true)
        j.state.chapter_saves=prior
        if not verify(j.save() and j.load_journey() and not j.recovered_backup and j.can_sleep() and j.sleep(),"restore prior night in isolated slot and sleep"):return false
    else:
        j.state.intro_seen=true
        j.state.day=day_no
        j.state.minute=540
        j.state.briefings={}
        for earlier:int in range(1,day_no):
            j.state.briefings[str(earlier)]=true
            j.state.attic[str(earlier)]=[0,1]
        for item:Dictionary in j.catalog.events:
            if int(item.day)>=day_no or item.get("optional",false):continue
            var entry:Dictionary=j.state.events[item.id]
            entry.done=true
            entry.step=item.steps.size()
            if item.id in DeskBake.BATCHES[int(item.day)-1]:entry.collected=true
            for step:Dictionary in item.steps:j.state.evidence.merge(step.get("gives",{}),true)
        j.state.events.mayor.choices["4"]={"choice":"paw"}
    # Day 4's mail requires Maya's separate visit. This is a mail-only fixture.
    if day_no==4:
        j.state.events.maya_truth.step=j.event("maya_truth").steps.size()
        j.state.events.maya_truth.done=true
        j.state.flags.maya_letter_read=true
        j.state.flags.maya_letter_permission=true
    j.state.selected=first_id
    if not verify(j.save() and j.load_journey() and not j.recovered_backup,"prerequisites load from primary save"):return false
    host.core.state.minute=j.state.minute
    return verify(j.state.day==day_no and j.token()==first_id+":0" and not j.state.events[first_id].get("collected",false),"first envelope available and not collected")

func _exercise()->void:
    await host._post_office_room(0,true)
    await settle(.4)
    var j=host.campaign.journey
    if not host.campaign._morning_seen():
        if not await click("OpeningMossnerBubble"):return
        for turn in 24:
            if node("CampaignConversation")==null:break
            await key(KEY_SPACE)
        if not await _wait_modal("DailyMailDesk"):return
        await key(KEY_ESCAPE)
    if not await _wait_modal(""):return
    await settle(.3)
    if not verify(host.campaign._morning_seen() and host.campaign._awaiting_pickup(),"briefing complete, unclaimed batch"):return
    var old_bytes:=FileAccess.get_file_as_bytes(j.path)
    records["start_bytes"]=old_bytes.size()
    if not _snapshot_bake("room",false):return
    if snaps:await shot("01-room")
    var small:Button=_item("DeskLetter_"+first_id)
    var point:=small.get_global_transform()*(small.size*.5)
    await _hover(point)
    if not verify(root.gui_get_hovered_control()==small,"actual first room-envelope hit"):return
    await click_at(point)
    if not await _wait_modal("DailyMailDesk"):return
    await settle(.35)
    if not verify(FileAccess.get_file_as_bytes(j.path)==old_bytes and not j.state.events[first_id].get("collected",false),"approach does not commit a pickup"):return
    var large:=host.modal.get_node_or_null("DeskLetter_"+first_id) as Button
    if not verify(is_instance_valid(large) and large.is_visible_in_tree(),"first envelope on large desk"):return
    var centre:=large.get_global_transform()*(large.size*.5)
    await _hover(centre)
    if not verify(root.gui_get_hovered_control()==large,"actual large-envelope hit"):return
    records["large"]={"name":str(large.name),"position":str(large.position),"size":str(large.size),"text":large.accessibility_name}
    if snaps:await shot("02-desk")
    process_frame.connect(_begin_frame)
    RenderingServer.frame_pre_draw.connect(_predraw)
    RenderingServer.frame_post_draw.connect(_postdraw)
    host.child_entered_tree.connect(_child_entered)
    j.task_marked.connect(_task_earned)
    for warm in 3:await RenderingServer.frame_post_draw
    sample_on=true
    var tap:=Time.get_ticks_usec()
    await click_at(centre)
    var opened:bool=await _wait_modal("CampaignPaper")
    for extra in 3:await RenderingServer.frame_post_draw
    sample_on=false
    _summarize(tap)
    if not opened:return
    if not _check_open("opened"):return
    if snaps:await shot("03-open")
    await key(KEY_ESCAPE)
    if not await _wait_modal(""):return
    await settle(.3)
    if not _snapshot_bake("closed",true):return
    if not await _check_hover():return
    var work:=_item("CounterWork_"+first_id)
    if not verify(is_instance_valid(work),"current room paper after closing"):return
    await click_at(work.get_global_transform()*(work.size*.5))
    if not await _wait_modal("CampaignPaper"):return
    if not _check_open("reopened"):return
    verify(records.stages.opened.paper_id!=records.stages.reopened.paper_id,"a new paper really opened")
    if snaps:await shot("04-reopen")
    await key(KEY_ESCAPE)
    if not await _wait_modal(""):return
    if not _snapshot_bake("end",true):return
    verify(marker_count==1,"exactly one pickup signal across reopening")
    var readback:=DayState.new()
    readback.path=j.path
    if not verify(readback.load_journey() and not readback.recovered_backup,"read back primary save"):return
    _verify_state(readback,"disk")
    if day_no==2:
        await click_at(work.get_global_transform()*(work.size*.5))
        if not await _wait_modal("CampaignPaper"):return
        await operate(j,j.current_step(),j.token(),lang,"")
        if not await _wait_modal(""):return
        verify(j.token()=="returned_mayor:1" and j._letter_write==null,"docket filed before changing tasks")
        if not verify(readback.load_journey() and not readback.recovered_backup and readback.token()==j.token(),"docket filed in primary save"):return
        verify(readback.state.get("task_marks",{}).get("2",[]).count("step:returned_mayor:0")==1,"single disposition mark")
        verify(_item("CounterWork_"+first_id)==null,"completed envelope put away")
        var lens:=_item("CounterMagnifier")
        var wood:=_item("ApproachSortingTable")
        verify(is_instance_valid(lens) and lens.counter==wood,"wood points back at lens")
        for other:String in slots:
            if other==first_id:continue
            var kept:=_item("DeskLetter_"+other)
            if not verify(is_instance_valid(kept),"untouched envelope "+other):continue
            if not before:verify(str(kept.get_instance_id())==records.stages.room.items[other].button,"untouched print retained "+other)
        if snaps:await shot("05-filed")

func _wait_modal(target:String)->bool:
    var limit:=Time.get_ticks_msec()+8000
    while Time.get_ticks_msec()<limit:
        if _surface_name()==target and not host.busy and host.campaign.journey._letter_write==null and host._modal_dismissing_id==0:
            await settle(.22)
            if _surface_name()==target and not host.busy:return true
        await process_frame
    return verify(false,"expected %s; saw %s"%[target,_surface_name()])

func _surface_name()->String:
    return str(host.modal.name) if is_instance_valid(host.modal) else ""

func _item(key:String)->Button:
    return host.stage.get_node_or_null("CounterMailPile/"+key) as Button

func _verify_state(j,stage_name:String)->void:
    verify(j.token()==picked_token and j.state.events[first_id].get("collected",false) and not j.state.events[first_id].done,stage_name+" holds correct letter without finishing")
    verify(j.state.get("task_marks",{}).get(str(day_no),[]).count("pickup:"+first_id)==1,stage_name+" single pickup mark")
    for id:String in slots:
        if id!=first_id:verify(not j.state.events[id].get("collected",false),stage_name+" neighbouring mail still on desk "+id)

func _check_open(stage_name:String)->bool:
    if not verify(host.modal is PaperBake and host.modal.expected_token==picked_token and not host.modal.waiting_mail,stage_name+" direct current paper "+picked_token):return false
    var witness:String={2:"CreasedReturn",3:"OldStreetNumber",4:"EvidenceDesk"}[day_no]
    var ink:=host.modal.find_child(witness,true,false) as CanvasItem
    if not verify(ink!=null and ink.is_visible_in_tree(),stage_name+" rendered "+witness):return false
    if not _snapshot_bake(stage_name,true):return false
    records.stages[stage_name]["paper_id"]=str(host.modal.get_instance_id())
    records.stages[stage_name]["paper_title"]=host.modal.accessibility_name
    records.stages[stage_name]["surface"]=witness
    return true

func _snapshot_bake(stage_name:String,working:bool)->bool:
    var j=host.campaign.journey
    var pile:=host.stage.get_node_or_null("CounterMailPile") as Control
    var lamp:=_item("CounterMagnifier")
    if not verify(is_instance_valid(pile) and is_instance_valid(lamp),stage_name+" visible mail and lens exist"):return false
    var summary:Dictionary={"pile":str(pile.get_instance_id()),"tool":str(lamp.get_instance_id()),
        "tool_text":lamp.accessibility_name,"token":j.token(),"picked":j.state.events[first_id].get("collected",false),
        "working":str(pile._working_token),"caption":host.campaign.task_hud_text,"task":host.campaign._task_summary(),
        "marks":j.state.get("task_marks",{}).get(str(day_no),[]).duplicate(),"items":{}}
    records.stages[stage_name]=summary
    if working:
        _verify_state(j,stage_name)
        verify(summary.working==picked_token and _item("DeskLetter_"+first_id)==null,stage_name+" working label replaces collectible target")
    else:
        verify(summary.working.is_empty() and _item("CounterWork_"+first_id)==null,stage_name+" pending batch")
    var reused:Dictionary={}
    for id:String in slots:
        var key:=("CounterWork_" if working and id==first_id else "DeskLetter_")+id
        var b:=_item(key)
        if not verify(is_instance_valid(b) and not b.is_queued_for_deletion() and b.is_inside_tree(),stage_name+" "+key):return false
        var views:=b.find_children("*","SubViewport",true,false)
        if not verify(views.size()==1,stage_name+" one live print target "+id):return false
        var vp:=views[0] as SubViewport
        var mesh:=b.get_node("LetterFace").get_child(0) as MeshInstance2D
        if not verify(is_instance_valid(vp) and vp.is_inside_tree() and not vp.is_queued_for_deletion() and is_instance_valid(mesh) and mesh.texture!=null and mesh.texture.get_rid()==vp.get_texture().get_rid(),stage_name+" live projected texture on "+id):return false
        var row:Dictionary={"button":str(b.get_instance_id()),"viewport":str(vp.get_instance_id()),
            "texture":str(mesh.texture.get_rid().get_id()),"size":str(vp.size),"name":key,"text":b.accessibility_name,
            "position":str(b.position),"bounds":str(b.size),"footprint":str(b.footprint)}
        summary.items[id]=row
        if not working:continue
        var old:Dictionary=records.stages.room.items[id]
        var same:bool=row.viewport==old.viewport and row.texture==old.texture
        reused[id]=same
        if not before:verify(same and old.button==row.button,stage_name+" retained instance and projection "+id)
        for prop:String in ["text","position","bounds","footprint","size"]:
            verify(old[prop]==row[prop],stage_name+" stable "+prop+" "+id)
    if working:
        if stage_name=="opened":records["reuse"]=reused
        summary["reuse"]=reused
        if not before:verify(summary.pile==records.stages.room.pile and summary.tool==records.stages.room.tool,stage_name+" pile and tool retained")
    return true

func _hover(point:Vector2)->void:
    var move:=InputEventMouseMotion.new()
    move.position=root.get_final_transform()*point
    move.global_position=move.position
    Input.parse_input_event(move)
    await process_frame
    await settle(.23)

func _check_hover()->bool:
    var work:=_item("CounterWork_"+first_id)
    var glass:=_item("CounterMagnifier")
    var table:=_item("ApproachSortingTable")
    if not verify(work!=null and glass!=null and table!=null,"room targets present after closing"):return false
    # Compare the painted layers as well as the hit recipient. A stale connection
    # can lift both props on the wood even when GUI picking is otherwise correct.
    for item:Button in [table,glass,work]:
        var pt:=Vector2(1178,791) if item==table else item.get_global_transform()*(item.size*.5)
        await _hover(pt)
        var target:=root.gui_get_hovered_control()
        var wy:float=work.get_node("LetterFace").position.y
        var gy:float=glass.get_node("LetterFace").position.y
        records.hover.append({"expected":str(item.name),"actual":str(target.name) if target else "-",
            "point":str(pt),"work_y":wy,"glass_y":gy})
        verify(target==item,"pointer reaches "+str(item.name))
        if item==glass:
            verify(gy<-.5 and absf(wy)<.1,"only the lens lifts on the lens")
        else:
            verify(wy<-.5 and absf(gy)<.1,"only current letter lifts on "+str(item.name))
        if snaps:await shot("hover-"+str(item.name))
    return true

# Same draw boundaries as tests/five_day_draw_intervals.gd. Do not log, read
# textures, inspect the node tree or write reports during the measured interval.
func _begin_frame()->void:
    process_at=Time.get_ticks_usec()

func _predraw()->void:
    draw_at=Time.get_ticks_usec()

func _task_earned(key_name:String)->void:
    if key_name=="pickup:"+first_id:
        marker_count+=1
        if sample_on:mark_at=Time.get_ticks_usec()

func _child_entered(child:Node)->void:
    if sample_on and child is PaperBake and paper_entered==0:
        paper_entered=Time.get_ticks_usec()

func _postdraw()->void:
    var now:=Time.get_ticks_usec()
    if sample_on and last_post>0 and last_post<=process_at and process_at<=draw_at:
        var job=host.campaign.journey._letter_write
        frames.append({"index":frames.size(),"start_us":last_post,"process_us":process_at,"predraw_us":draw_at,
            "end_us":now,"pre_ms":(process_at-last_post)/1000.0,"process_ms":(draw_at-process_at)/1000.0,
            "draw_ms":(now-draw_at)/1000.0,"total_ms":(now-last_post)/1000.0,"screen":_surface_name(),
            "writer":str(job.operation) if job!=null else ""})
    last_post=now

func _summarize(tap:int)->void:
    var peak:=0.0
    var commit:Dictionary={}
    var pending_frames:=0
    for frame:Dictionary in frames:
        peak=maxf(peak,frame.total_ms)
        if frame.writer=="pickup":pending_frames+=1
        if frame.screen=="CampaignPaper" and commit.is_empty():commit=frame
    records["timing"]={"tap_us":tap,"mark_us":mark_at,"paper_entered_us":paper_entered,
        "peak_ms":peak,"pending_frames":pending_frames,"first_paper":commit}
    if not verify(not commit.is_empty() and mark_at>=tap and paper_entered>=mark_at,"captured pickup, mark and first painted paper"):return
    records.timing["tap_to_paper_ms"]=(int(commit.end_us)-tap)/1000.0
    records.timing["mark_to_enter_ms"]=(paper_entered-mark_at)/1000.0
    records.timing["enter_to_predraw_ms"]=(int(commit.predraw_us)-paper_entered)/1000.0
