extends "res://tests/five_day_playthrough.gd"
# Real process-frame interval, including engine load on transitions. No PNG/GPU readbacks.
var stamp_usec:=0
var slice:=""
var timings:=PackedInt64Array()
var previous:=""
var log_stream:FileAccess
var hitches:FileAccess

func run()->void:
    if not Array(OS.get_cmdline_user_args()).any(func(arg:String):return arg.begins_with("--qa-out=")):
        evidence="user://qa/pacing_%d/"%Time.get_ticks_usec()
    DirAccess.make_dir_recursive_absolute(evidence)
    log_stream=FileAccess.open(evidence+"frames.csv",FileAccess.WRITE)
    log_stream.store_line("visit,frames,median_us,p95_us,p99_us,max_us,over33ms,over50ms,over100ms")
    hitches=FileAccess.open(evidence+"long.csv",FileAccess.WRITE)
    hitches.store_line("visit,frame,from,to,interval_us")
    process_frame.connect(sample)
    slice="opening"
    await super.run()

func sample()->void:
    var now:=Time.get_ticks_usec()
    var dt:=now-stamp_usec
    var state:="loading"
    if is_instance_valid(host):
        state=str(host.view)
        if is_instance_valid(host.modal):state+="/"+str(host.modal.name)
        if host.busy:state+="*"
    if stamp_usec>0:
        timings.append(dt)
        if dt>50000:hitches.store_csv_line(PackedStringArray([slice,str(Engine.get_process_frames()),previous,state,str(dt)]))
    previous=state
    stamp_usec=now

func flush_slice()->void:
    if timings.is_empty():return
    var slow:=0
    var bad:=0
    var severe:=0
    for dt in timings:
        if dt>33333:slow+=1
        if dt>50000:bad+=1
        if dt>100000:severe+=1
    timings.sort()
    var n:=timings.size()
    log_stream.store_line("%s,%d,%d,%d,%d,%d,%d,%d,%d"%[slice,n,timings[floori(n*.5)],timings[floori(n*.95)],timings[floori(n*.99)],timings[n-1],slow,bad,severe])
    log_stream.flush()
    hitches.flush()
    timings.clear()

func play_one_visit(language:String,quarrel_choice:String,check_map:bool,toured:Array[int])->bool:
    flush_slice()
    slice="D%d-"%int(host.campaign.journey.state.day)+host.campaign.journey.token()
    return await super.play_one_visit(language,quarrel_choice,check_map,toured)

func shot(label:String)->void:
    if label.begins_with("failure_"):flush_slice()
    await process_frame

func check_inserts()->void:
    flush_slice()
    slice="after"


func finish_unsigned_round()->void:
    await super.finish_unsigned_round()
    flush_slice()
    log_stream.close()
    hitches.close()
    process_frame.disconnect(sample)
