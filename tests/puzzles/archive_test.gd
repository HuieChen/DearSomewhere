extends SceneTree
## Run via --headless --script res://tests/puzzles/archive_test.gd with isolated user data.
const Archive = preload("res://scripts/puzzles/archive.gd")
var checks := 0
var failures := 0
var persisted: Dictionary = {}
var writable := true

func check(ok:bool,label:String) -> void:
    checks+=1
    if not ok:
        push_error(label)
        failures+=1

func _store(snapshot:Dictionary,_done:bool) -> bool:
    if not writable:return false
    persisted=JSON.parse_string(JSON.stringify(snapshot))
    return true

func _mute(_cue:String) -> void:pass

func _page(english:bool) -> Archive:
    var page := Archive.new()
    root.add_child(page)
    page.setup(persisted,english,_store,_mute)
    return page

func _move(page:Archive,key:String,point:Vector2=Vector2.ZERO) -> void:
    page.run(page.act.bind(key,point,point!=Vector2.ZERO))

func _initialize() -> void:
    _verify.call_deferred()

func _verify() -> void:
    for a:int in range(0,81,5):
        var p := Vector2(426,350)
        var q := Vector2(799-2.85*a,87+.52*a)
        var joint := Archive.elbow(p,q)
        check(is_equal_approx(joint.distance_to(p),249.0) and is_equal_approx(joint.distance_to(q),249.0),"Both lamp rods are rigid at %d degrees"%a)
        check(joint.x>278 and joint.y>20,"No lamp joint enters navigation at %d degrees"%a)
    check(Archive.strength(0)==0 and Archive.strength(35)==1 and Archive.strength(65)==1 and Archive.strength(80)==0,"R1-T01: raking light gives a wide range")
    check(Archive.strength(10)<Archive.strength(20) and Archive.strength(20)<Archive.strength(30),"Shadow relief is continuous")
    for en:bool in [false,true]:
        persisted={}
        var page := _page(en)
        check(page._record().contains("Thursday, late show" if en else "周四晚场"),"Use Maya’s authored public programme")
        _move(page,"file")
        _move(page,"seal")
        check(page._result.is_empty() and not page.d.get("filed",false),"No filing an empty sleeve")
        _move(page,"shelf")
        for i:int in [0,2,3,4]:
            _move(page,"book"+str(i))
            check(page._book()==i and not page.d.get("peeled",false),"Wrong book %d is inspectable and reversible"%i)
            _move(page,"shelf_return")
        _move(page,"book1")
        check(not page.d.get("peeled",false),"Only the jacket is visible")
        _move(page,"peel")
        _move(page,"wrap")
        _move(page,"peel")
        _move(page,"open")
        _move(page,"left")
        _move(page,"voucher")
        _move(page,"counter")
        _move(page,"stub")
        _move(page,"bind")
        check(page.d.l and page.d.r and not page.d.get("read",false),"R1-T02: book before lamp is legal")
        _move(page,"l",Vector2(1050,419))
        check(page._back("l") and not page.d.get("set_l",false),"R1-T03: dropping a reversed piece never auto-flips it")
        _move(page,"l")
        _move(page,"l",Vector2(1220,420))
        check(not page._back("l") and not page.d.get("set_l",false),"R1-T03: wrong corner leaves a forward-facing stub loose")
        _move(page,"l",Vector2(1055,422))
        _move(page,"r")
        _move(page,"slot_r")
        check(page._joined(),"Mix drag and two-step placement")
        page.undo_one()
        check(not page._joined() and page.d.set_l,"Undo releases only the latest piece")
        _move(page,"slot_r")
        _move(page,"carry")
        _move(page,"unfold")
        _move(page,"unfold")
        _move(page,"late")
        _move(page,"file")
        _move(page,"seal")
        check(page._joined() and not page.d.get("filed",false) and page._result.is_empty(),"R1-T04: complete receipt and ticket still need ledger")
        page.grab=Vector2(799,87)
        page.preview("lamp",Vector2(655,99))
        page.preview("",Vector2.ZERO)
        check(not page.d.get("read",false),"A cancelled tilt must not save evidence")
        _move(page,"lamp",Vector2(655,99))
        check(page.d.read,"R1-T01: dragging by the shade reveals the number")
        _move(page,"early")
        _move(page,"file")
        check(not page.d.get("filed",false),"The first show conflicts with the programme")
        var previous:Dictionary=page.d.duplicate(true)
        page.free()
        page=_page(not en)
        check(page._joined() and page.d.peeled and absf(page.d.angle-previous.angle)<.01 and page.d.show=="early","Resume partially solved in opposite language")
        _move(page,"late")
        _move(page,"unfold",Vector2(1130,331))
        check(page.d.filed and page._result.is_empty(),"Filing requires one final stamp")
        writable=false
        _move(page,"seal")
        check(page._result.is_empty() and page.d.filed and not page.d.get("rehearsal_archive_found",false),"Simulated write failure doesn't award a ghost result")
        writable=true
        _move(page,"seal")
        check(page._result==page._record() and persisted.rehearsal_archive_found,"Retry awards exactly the public programme fact")
        page.free()
        persisted={}
        page=_page(en)
        for n:int in 30:
            check(page.hints().size()==3 and not page.prompt().is_empty(),"Assistance remains available at move %d"%n)
            page.run(page.assist)
            if not page._result.is_empty():break
        check(not page._result.is_empty(),"Assisted forward route reaches the same truthful record")
        page.free()
    print("ARCHIVE_R1 checks=%d failures=%d"%[checks,failures])
    quit(1 if failures else 0)
