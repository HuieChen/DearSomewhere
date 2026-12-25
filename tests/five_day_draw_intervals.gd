extends "res://tests/full_flow_responsiveness.gd"
## Invoke on a graphical build with an isolated --qa-out= folder and
## --qa-buffer-trace --qa-no-captures --qa-window-size --qa-user-speed.
## Add --qa-normal-text to explicitly wait through each Normal line.
## Keep every completed draw. No screenshots or file writes during sampling.
## frames.bin contains little-endian int64 microseconds. sections.json maps
## zero-based sample offsets to the live view at the END of the interval.
# Wall-clock markers on both sides of scene processing and drawing. These
# include OS scheduling and do not purport to measure GPU execution time.
var process_marks:=PackedInt64Array()
var predraw_marks:=PackedInt64Array()
# A job can begin on input and finish on the very next process_frame.
# Record it before the acknowledgement coroutine runs, as well as at draw.
# Keep these in RAM so the trace cannot compete with the save under test.
var observe_jobs:=false
var last_task:=-1
func note_process()->void:
    var now:=Time.get_ticks_usec()
    process_marks.append(now)
    if observe_jobs:note_job(now)
func note_job(now:int)->void:
    if not is_instance_valid(host) or not is_instance_valid(host.campaign):return
    if not is_instance_valid(host.campaign.journey):return
    var job=host.campaign.journey._letter_write
    if job==null or job.task==last_task:return
    last_task=job.task
    var key:String=job.step_key
    if job.operation=="stash":
        var board=node("StashBoard")
        if board!=null:key="exit" if board.finished else str(board.history.size())
    elif job.operation=="table":key=job.event_id+":"+key
    elif job.operation=="arrival":key=host.view
    actions.append([now,segment,"checkpoint",job.operation,key,samples.size()])
func note_draw()->void:
    predraw_marks.append(Time.get_ticks_usec())

var marks:Array=[]
var last_label:=""
var samples:=PackedInt64Array()
var segment:=""
var seen_reel:Node
var started_us:int
var actions:Array=[]
var speed:=""
var current_job:=""
var previous_size:=Vector2i.ZERO
func _flush_route_log()->void:
    if RenderingServer.frame_post_draw.is_connected(sample):flush_trace()
    super._flush_route_log()
func click(id:String)->bool:
    actions.append([Time.get_ticks_usec(),segment,"click",id])
    return await super.click(id)
func travel(place:String)->bool:
    var start:=Time.get_ticks_usec()
    actions.append([start,segment,"travel",place])
    var ok:=await super.travel(place)
    actions.append([Time.get_ticks_usec(),segment,"arrived",place])
    return ok
func run()->void:
    var width:=0
    var destination:=""
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-draw-width="):width=int(arg.trim_prefix("--qa-draw-width="))
        if arg.begins_with("--qa-out="):destination=arg.trim_prefix("--qa-out=")
    if destination.is_empty() or not _buffer_trace or DisplayServer.get_name()=="headless":
        push_error("Draw sampling requires a graphical window, --qa-out and --qa-buffer-trace")
        quit(2)
        return
    if width in [960,1280,1600,1920]:
        root.unfocusable=true
        root.mode=Window.MODE_WINDOWED
        root.size=Vector2i(width,width*9/16)
    observe_jobs="--qa-checkpoints" in OS.get_cmdline_user_args()
    started_us=Time.get_ticks_usec()
    process_frame.connect(note_process)
    RenderingServer.frame_pre_draw.connect(note_draw)
    RenderingServer.frame_post_draw.connect(sample)
    await super.run()
func play_one_visit(language:String,choice:String,check_map:bool,toured:Array[int])->bool:
    var j=host.campaign.journey
    segment=str(j.state.day)+" "+j.token()
    return await super.play_one_visit(language,choice,check_map,toured)
func sample()->void:
    var now:=Time.get_ticks_usec()
    if observe_jobs:note_job(now)
    if root.size!=previous_size:
        previous_size=root.size
        actions.append([now,segment,"window",str(previous_size)])
    var name_:=segment
    if is_instance_valid(host):
        if speed.is_empty() and is_instance_valid(host.preferences):
            speed=str(host.preferences.values.language," ",host.preferences.values.text_speed," ",Engine.time_scale," ",root.size," ",DisplayServer.get_name()," ",RenderingServer.get_video_adapter_name())
        var job:=""
        if is_instance_valid(host.campaign) and is_instance_valid(host.campaign.journey) and host.campaign.journey._letter_write!=null:
            job=host.campaign.journey._letter_write.operation
        if job!=current_job:
            actions.append([now,segment,"writer",job])
            current_job=job
        name_+=" "+str(host.view)
        if is_instance_valid(host.modal):name_+=" "+str(host.modal.name)
        if host.view=="ending_still":
            if not is_instance_valid(seen_reel):seen_reel=node("EndingReel")
            if is_instance_valid(seen_reel):
                name_+=" "+str(seen_reel.phase)
                if seen_reel.phase=="lift":name_+=(" fold" if seen_reel.clock<4.02 else " flight")
                if seen_reel.phase=="memories":name_+=" "+str(seen_reel.index)
        if host.busy:name_+=" busy"
    if name_!=last_label:
        marks.append([samples.size(),name_])
        last_label=name_
    samples.append(now)
func flush_trace()->void:
    RenderingServer.frame_post_draw.disconnect(sample)
    process_frame.disconnect(note_process)
    RenderingServer.frame_pre_draw.disconnect(note_draw)
    var file:=FileAccess.open(evidence+"frames.bin",FileAccess.WRITE)
    if file==null:
        push_error("Cannot write draw intervals in the isolated folder")
        return
    file.store_buffer(samples.to_byte_array())
    file.close()
    file=FileAccess.open(evidence+"process.bin",FileAccess.WRITE)
    file.store_buffer(process_marks.to_byte_array())
    file.close()
    file=FileAccess.open(evidence+"predraw.bin",FileAccess.WRITE)
    file.store_buffer(predraw_marks.to_byte_array())
    file.close()
    file=FileAccess.open(evidence+"sections.json",FileAccess.WRITE)
    file.store_string(JSON.stringify(marks))
    file.close()
    file=FileAccess.open(evidence+"actions.json",FileAccess.WRITE)
    file.store_string(JSON.stringify(actions))
    file.close()
    print("ORIGINAL_SPEED ",speed)
    print("TIMING ",samples.size()," ",Time.get_ticks_usec()-started_us)
