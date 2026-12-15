extends SceneTree
const Journey=preload("res://scripts/campaign/five_day_state.gd")
var failures:Array[String]=[]
var checks:=0

func _initialize()->void:
    test.call_deferred()

func expect(condition:bool,label:String)->void:
    checks+=1
    if not condition:
        failures.append(label)
        push_error(label)

func test()->void:
    var journey=Journey.new()
    var path:="user://qa/commit_%d/first.json"%Time.get_ticks_usec()
    journey.path=path
    expect(journey.new_journey(),"first morning")
    var marker:={"position":750.25}
    var snapshot:={"location":"post_office","room":0,"view":"post_office_room","exploration":{"minute":540,"location":"post_office"}}
    journey.state.street_checkpoint=marker
    journey.state.location="community_center"
    journey.state.view="world"
    journey.state.exploration={"location":"community_center","minute":532}
    expect(journey.save(),"seed pre-step location")
    var previous:Dictionary=journey.state.duplicate(true)
    var digest:=FileAccess.get_sha256(path)
    var backup_digest:=FileAccess.get_sha256(path+".bak")
    var token:=journey.token()
    expect(token=="grandmother:0","initial step")
    var reason:=journey.submit("grandmother:1",{},"post_office",snapshot.duplicate(true))
    expect(not reason.is_empty() and previous==journey.state and FileAccess.get_sha256(path)==digest,"stale input moves neither Anne nor the cursor")
    var temp:=path+".tmp"
    expect(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(temp))==OK,"inject unwritable temporary file")
    reason=journey.submit(token,{"heard":true},"post_office",snapshot.duplicate(true))
    expect(not reason.is_empty() and reason==journey.last_error,"write failure")
    expect(journey.state==previous and journey.token()==token,"full rollback")
    expect(FileAccess.get_sha256(path)==digest and FileAccess.get_sha256(path+".bak")==backup_digest,"old bytes unchanged")
    expect(DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))==OK,"remove private test fixture")
    reason=journey.submit(token,{"heard":true},"post_office",snapshot.duplicate(true))
    expect(reason.is_empty() and journey.token()=="grandmother:1","can retry")
    expect(FileAccess.get_sha256(path+".bak")==digest,"one transaction preserves the previous checkpoint")
    var readback=Journey.new()
    readback.path=path
    expect(readback.load_journey() and readback.token()=="grandmother:1","fresh reader sees progress")
    expect(readback.state.view=="post_office_room" and readback.state.location=="post_office" and not readback.state.has("street_checkpoint"),"clear old street")
    expect(readback.state.exploration.minute==readback.state.minute,"clock persisted together")
    var restore=Journey.new()
    restore.path=path+".bak"
    expect(restore.load_journey() and restore.token()==token,"backup opens prior to handoff")
    expect(restore.state.location=="community_center" and restore.state.street_checkpoint==marker,"old position intact")
    print("COMMIT ",checks," failures ",failures)
    quit(0 if failures.is_empty() else 1)
