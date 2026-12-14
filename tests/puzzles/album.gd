extends SceneTree
## Fast G1 regression. No disk saves and no native input claims.
const Rail := preload("res://scripts/puzzles/album_route.gd")
const Album := preload("res://scripts/puzzles/album.gd")
var checks:=0
var failures:=0
var block_write:=false
var saved:Dictionary={}

func _initialize()->void:
    _run.call_deferred()

func _check(ok:bool,label:String)->void:
    checks+=1
    if not ok:
        failures+=1
        push_error("G1 "+label)

func _save(next:Dictionary,solved:bool)->bool:
    if block_write:return false
    saved=JSON.parse_string(JSON.stringify(next))
    _check(not solved or (Rail.ready(saved) and saved.get("draft",false)),"completion requires print and manuscript")
    return true

func _new_leaf(english:bool)->Album:
    var a:=Album.new()
    root.add_child(a)
    a.size=Vector2(1400,610)
    a.setup(saved,english,_save,func(_cue:String):pass)
    return a

func _tap(a:Album,key:String)->void:
    a.run(a.act.bind(key,Vector2.ZERO,false))

func _drag(a:Album,key:String,from:Vector2,to:Vector2)->void:
    a.grab=from
    a.run(a.act.bind(key,to,true))

func _run()->void:
    for en in [false,true]:
        saved={"slide":1.34,"back":true,"filed":true}
        var a:=_new_leaf(en)
        await process_frame
        _check(not Rail.ready(a.d),"legacy marks cannot misfile a photograph")
        for i in 4:
            _tap(a,"sleeve"+str(i))
            _check(not Rail.ready(a.d),"read pencil note before filing")
        _tap(a,"photo")
        _check(a.d.reverse and not Rail.valid(a.d),"back faces up")
        _tap(a,"sleeve2")
        _check(not Rail.ready(a.d),"never file face down")
        a.free()
        a=_new_leaf(en)
        _check(a.d.reverse,"reload verso")
        _tap(a,"turn")
        for i in [0,1,3]:
            _drag(a,"photo",a.PRINT.get_center(),a._sleeve(i).get_center())
            _check(not Rail.ready(a.d) and a._result.is_empty(),"unrelated pocket")
        _drag(a,"photo",a.PRINT.get_center(),Vector2(1,1))
        _check(not Rail.ready(a.d),"miss resets")
        _drag(a,"photo",a.PRINT.get_center(),a._sleeve(2).get_center())
        _check(Rail.ready(a.d) and a._result.is_empty(),"find sleeve")
        a.undo_one()
        _check(not Rail.ready(a.d) and Rail.valid(a.d),"undo filing")
        _tap(a,"sleeve2")
        await process_frame
        await process_frame
        _check(a.target(a.FOLD.get_center())=="draft","the actual folded draft opens")
        for page:Dictionary in a.RECORDS.data["maya_truth:1"].pages:
            for phrase:Array in page.pencil_quotes:
                _check(phrase[int(en)] in page.ink[int(en)],"the excerpt is present on the original sheet")
        block_write=true
        _tap(a,"draft")
        _check(a._result.is_empty() and not a.d.has("draft"),"failed write retryable")
        block_write=false
        _drag(a,"draft",a.FOLD.get_center(),a.FOLD.get_center()+Vector2.UP*140)
        _check(a._result!="" and saved.draft,"read draft")
        a.free()
        saved.clear()
        a=_new_leaf(en)
        for key in ["photo","photo","sleeve2","draft"]:_tap(a,key)
        _check(a._result!="","tap-only")
        a.free()
        saved.clear()
        a=_new_leaf(en)
        for i in 4:a.run(a.assist)
        _check(a._result!="","guided")
        a.free()
    print("G1 album checks=",checks," failures=",failures)
    quit(1 if failures>0 else 0)
