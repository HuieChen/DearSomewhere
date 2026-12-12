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
    _check(not solved or (Rail.ready(saved) and saved.get("stamped",false)),"completion requires physical return and stamp")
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
    var p:=Rail.tile({"seated":true},0)
    var w:=Rail.tile({"seated":true},1)
    var wide:=Rail.aperture(w)
    var detail:=Rail.aperture(w,1.0)
    _check(wide.is_equal_approx(w.position+w.size*Vector2(398.5/1120.0,0.41)),"wide crop")
    _check(detail.is_equal_approx(w.position+w.size*Vector2(.72,.57)),"detail crop")
    _check(Rail.connected(p,w,true) and not Rail.connected(p,w,false),"G1-T02 wide mismatch")
    _check(not Rail.connected(w,p,true),"left neighbour rejected")
    _check(not Rail.connected(p,Rect2(w.position+Vector2(0,11),w.size),true),"rail height tolerance")
    _check(not Rail.connected(p,Rect2(w.position+Vector2(20,0),w.size),true),"card gap tolerance")
    _check(Rail.connected(p,Rect2(w.position+Vector2(17,9),w.size),true),"small gaps allowed")
    var side:=Vector2.ONE*Rail.LENS
    var aligned:=Rect2(wide-side/2,side)
    _check(Rail.align(aligned,w),"both edges fit")
    _check(not Rail.align(Rect2(aligned.position,side+Vector2(21,0)),w),"single edge insufficient")
    _check(not Rail.align(Rect2(aligned.position+Vector2.DOWN*20,side),w),"rail also required")
    for en in [false,true]:
        saved.clear()
        var a:=_new_leaf(en)
        _tap(a,"slot")
        _tap(a,"stamp")
        _check(not a.d.get("detail",false) and not a.d.get("stamped",false),"G1-T01 cannot bypass covered slip or skip the letter")
        _tap(a,"photo")
        _check(not Rail.at_slot(a.d) and a.d.get("photo",false),"photograph is independent")
        _tap(a,"photo")
        _drag(a,"mail",Vector2(139,173),Vector2(1190,173))
        _check(is_equal_approx(a._progress(),Rail.EDGE),"unjoined rail bumps")
        _drag(a,"frame",Vector2(516,441),Vector2(955,177))
        _check(not a.d.get("detail",false),"G1-T01 misaligned frame")
        _drag(a,"frame",a._frame_home(),Vector2(955,129))
        _check(a.d.get("detail",false) and not Rail.can_cross(a.d),"G1-T02 focus is not delivery")
        _drag(a,"tile1",Vector2(1300,45),Vector2(1300,356))
        _check(not Rail.can_cross(a.d) and int(a.d.slots[1])==3,"swap down")
        _drag(a,"tile1",Vector2(1300,356),Vector2(1300,45))
        _drag(a,"tile1",Vector2(1300,45),Vector2(1232,45))
        _check(Rail.can_cross(a.d) and not Rail.at_slot(a.d),"G1-T03 continuous seam, letter still at edge")
        _drag(a,"mail",Vector2(667,173),Vector2(736,179))
        _check(Rail.carrier(a._progress())==1 and not Rail.at_slot(a.d),"G1-T03 crossed partway")
        var distance:=a._progress()
        a.free()
        a=_new_leaf(en)
        _check(is_equal_approx(distance,a._progress()) and Rail.can_cross(a.d),"G1-T04 JSON checkpoint across seam")
        _drag(a,"mail",Vector2(736,173),Vector2(1146,173))
        _check(Rail.at_slot(a.d),"G1-T03 slot engaged")
        _drag(a,"tag",Vector2(1014,181),Vector2(906,470))
        _check(not Rail.ready(a.d),"front cannot be filed")
        _tap(a,"tag")
        _drag(a,"tag",Vector2(1014,181),Vector2(906,470))
        _check(Rail.ready(a.d) and a._result.is_empty(),"filing alone not completion")
        a.undo_one()
        _check(not Rail.ready(a.d) and Rail.can_file(a.d),"undo restores card")
        _tap(a,"pouch")
        block_write=true
        _tap(a,"stamp")
        _check(Rail.ready(a.d) and a._result.is_empty() and not a.d.has("stamped"),"failed stamp write retryable")
        block_write=false
        _tap(a,"stamp")
        _check(not a._result.is_empty() and saved.get("stamped",false),"complete after retry")
        a.free()
        saved.clear()
        a=_new_leaf(en)
        for key in ["frame","slot","tile1","tile0","mail","mail","tag","pouch","stamp"]:
            _tap(a,key)
        _check(not a._result.is_empty(),"tap-only route")
        a.free()
        saved.clear()
        a=_new_leaf(en)
        for n in 10:
            if a._result.is_empty():a.run(a.assist)
        _check(not a._result.is_empty(),"assistance leaves the same evidence")
        a.free()
    print("G1 album checks=",checks," failures=",failures)
    quit(1 if failures>0 else 0)

