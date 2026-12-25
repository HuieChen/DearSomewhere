extends SceneTree

const Journey=preload("res://scripts/campaign/five_day_state.gd")
const Grid=preload("res://tests/choice_grid.gd")
var failures:Array=[]
var checks:=0

func check(value:bool,message:String)->void:
    checks+=1
    if not value:failures.append(message)

func _initialize()->void:
    var game:=Journey.new()
    game.path="user://qa/ink/old.json"
    var original:=Grid.snapshot_at("old_quarrel:5",3)
    if original.is_empty():
        push_error("no edit branch")
        quit(1)
        return
    game.state=original.duplicate(true)
    game.state.events.old_quarrel.work["5"]={"answer":{"strikes":[0,2],"extracted":true,"flap_open":true}}
    check(game.save(),"seed old draft")
    var bytes:=FileAccess.get_file_as_bytes(game.path)
    check(game.load_journey() and game.token()=="old_quarrel:5","same manuscript")
    var old:=game.work("old_quarrel")
    check(old.answer.strikes.is_empty() and old.answer.extracted and old.answer.flap_open,"only ink cleared")
    check(old.get("previous_ink",[])==[0.0,2.0],"remember original marks separately")
    check(FileAccess.get_file_as_bytes(game.path)==bytes,"loading does not rewrite")
    check(not game.validate(game.current_step(),old.answer).is_empty(),"must choose again")
    check(game.save() and game.load_journey() and game.work("old_quarrel")==old,"repeatable")
    for step in [6,7,8]:
        game.state=original.duplicate(true)
        var letter:Dictionary=game.state.events.old_quarrel
        letter.step=step
        letter.done=step==8
        letter.choices["5"]={"strikes":[0,2]}
        letter.work["5"]={"answer":{"strikes":[0,2]}}
        game.state.flags.quarrel_strikes=[0,2]
        check(game.save() and game.load_journey(),"filed "+str(step))
        check(game.state.events.old_quarrel.choices["5"].strikes==[0.0,2.0] and game.state.flags.quarrel_strikes==[0.0,2.0] and game.state.events.old_quarrel.work["5"].answer.strikes==[0.0,2.0],"preserve decision "+str(step))
    for marks:Array in Grid.OPTIONS["old_quarrel:5"]:
        game.state=original.duplicate(true)
        var draft:={"strikes":marks,"ink_text":Journey.QUARREL_INK}
        check(game.remember("old_quarrel","answer",draft) and game.load_journey(),"new draft "+str(marks))
        var saved:Dictionary=game.work("old_quarrel").answer
        check(saved.strikes.map(func(v):return int(v))==marks,"same marks "+str(marks))
        check(game.submit(game.token(),saved,game.current_step().place).is_empty() and game.load_journey() and game.token()=="old_quarrel:6","reseal "+str(marks))
        check(game.state.flags.quarrel_strikes.map(func(v):return int(v))==marks,"filed marks "+str(marks))
    print("INK_MIGRATION ",checks," ",failures)
    quit(0 if failures.is_empty() else 1)
