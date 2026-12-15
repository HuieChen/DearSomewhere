extends "res://tests/puzzles/folio_route.gd"
## Observe ordinary fresh games without granting items, changing input,
## solving prompts through code or modifying the campaign clock.
func play_one_visit(language:String,quarrel_choice:String,check_map:bool,toured:Array[int])->bool:
    trace_direction("start")
    return await super.play_one_visit(language,quarrel_choice,check_map,toured)

func open_current()->bool:
    var outcome:bool=await super.open_current()
    trace_direction("arrived")
    return outcome

func trace_direction(phase:String)->void:
    var c=host.campaign
    var slip=node("OpenTasks")
    if not is_instance_valid(slip):return
    var ink:Array[String]=[]
    for line:Label in slip.rows:
        if not line.text.is_empty():ink.append(line.text)
    var full:String=c._task_summary()
    var step:Dictionary=c.journey.current_step()
    print("SLIP ",JSON.stringify({"phase":phase,"ms":Time.get_ticks_msec(),"day":c.journey.state.day,
        "step":c.journey.token(),"place":host.view,"room":host.post_office_room_index,
        "goal":step.get("place",""),"expected":full,"hud":slip.get_meta("current_task",""),
        "folded":c._short_task(full),"ink":ink,"covered":is_instance_valid(host.modal),
        "pending":c.task_hud_checks.size(),"transition":slip.transition!=null,"shown":slip.is_visible_in_tree()}))
