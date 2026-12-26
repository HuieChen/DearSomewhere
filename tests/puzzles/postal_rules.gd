extends SceneTree
const Repair=preload("res://scripts/puzzles/repair.gd")
const Register=preload("res://scripts/puzzles/register.gd")
const Folio=preload("res://scripts/puzzles/folio.gd")
const State=preload("res://scripts/campaign/five_day_state.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
class PostalState extends State:
    var block:bool=false
    func save()->bool:
        if block:
            last_error="simulated write failure"
            return false
        return super.save()

var checks:=0
var errors:=0
var saved:Dictionary
var fail:=false
var receipt:=false

func _initialize()->void:
    _test.call_deferred()

func check(ok:bool,label:String)->void:
    checks+=1
    if not ok:
        errors+=1
        push_error(label)

func _save(data:Dictionary,complete:bool)->bool:
    if fail:return false
    receipt=complete
    saved=JSON.parse_string(JSON.stringify(data))
    return true

func _new(scene:Script,lang:bool):
    var p=scene.new()
    root.add_child(p)
    p.size=Vector2(1400,610)
    p.setup(saved,lang,_save,func(_s:String):pass)
    return p

func _tap(p,keys:Array)->void:
    for key:String in keys:p.run(p.act.bind(key,Vector2.ZERO,false))

func _test()->void:
    var model:=PostalState.new()
    var count:=[0,0,0,0,0]
    var identity:={}
    for item:Dictionary in model.catalog.events:
        count[int(item.day)-1]+=1
        var role:=Mail.sealed_for(item.id)
        if role=="ordinary_closed":continue
        if identity.has(role):
            check([identity[role],item.id] in [["mayor","returned_mayor"],["music_found","music_home"]],"unique identity "+role)
        identity[role]=item.id
    check(count==[6,6,6,7,6],"31 current events")
    check(Mail.sealed_for("cici_forward")=="ordinary_closed","Cici uses plain kraft")
    check(Mail.sealed_for("mayor")=="cici_closed" and Mail.sealed_for("returned_mayor")=="cici_closed","one civic letter")
    for token:String in Folio.CASES:
        var step:Dictionary=model.event(token.get_slice(":",0)).steps[int(token.get_slice(":",1))]
        check(step.kind=="inspect","all cases are inspection materials")
        check(Folio.finding(token,{},true)=="","no premature evidence")
    check(not Folio.CASES.has("war_letter:0") and not Folio.CASES.has("war_letter:1"),"no private reading gate")
    # Continuous positions: any valid reading must be within 11 of its first
    # letter, so all other centres lie within 22 of the same translated key.
    var possibilities:=[]
    for a:Vector2 in Register.MARKS:
        for b:Vector2 in Register.MARKS:
            if a!=b:check(a.distance_to(b)>Register.RADIUS*2,"two centres cannot share a window")
        for turn in [false,true]:
            var origin:=a-Register.aperture(0,turn)
            var full:=true
            for i in range(1,4):
                var close:=false
                for b:Vector2 in Register.MARKS:
                    if (origin+Register.aperture(i,turn)).distance_to(b)<=Register.TOLERANCE*2:close=true
                if not close:full=false
            if full:possibilities.append(Register.sample(origin,turn))
    check(possibilities==["PIER"],"only one complete four-letter reading for either turn at any offset")
    check(Register.sample(Vector2(170,212))=="PIER","ink at actual holes")
    for lang in [false,true]:
        saved={}
        var r:Repair=_new(Repair,lang)
        _tap(r,["proof1","tape","gap"])
        check(not receipt and not r.d.get("fixed",false),"no premature tape")
        _tap(r,["blot","corner","turn","tongs","scrap","corner","gap"])
        check(r.d.dry and r.d.clean and not r.d.get("joined",false),"blot first and recover wrong orientation")
        _tap(r,["turn","corner","gap","tape","gap","proof1"])
        check(not receipt and r._mask()==1 and not r.d.get("fixed",false),"one fragment is not the whole repair")
        _tap(r,["peak","peak_gap"])
        check(r._mask()==1 and r._turned(1),"the inverted print needs one turn")
        _tap(r,["turn"])
        check(not r._turned(1),"the turn straightens the letters")
        r.undo_one()
        check(r._turned(1) and r._mask()==1,"undo restores the tilt without losing the other piece")
        _tap(r,["turn"])
        _tap(r,["peak","peak_gap","margin","margin_gap","tape","gap","proof0"])
        check(not receipt and r.d.fixed,"a false identification keeps the repair")
        r.free()
        r=_new(Repair,not lang)
        fail=true
        _tap(r,["proof1"])
        check(not receipt and r._result.is_empty() and not r.d.has("repair_done"),"failed confirmation is retriable")
        fail=false
        _tap(r,["proof1"])
        check(receipt and saved.repair_done,"A2 public observation")
        r.free()
        saved={}
        receipt=false
        var area:=0.0
        var base:=Repair._backing()
        var total:=0.0
        check(not Geometry2D.triangulate_polygon(base).is_empty(),"the left side can be drawn")
        for k in base.size():total+=base[k-1].cross(base[k])
        var parts:=[base]
        for i in 3:
            var face:=Repair._fragment(i)
            check(not Geometry2D.triangulate_polygon(face).is_empty(),"fragment can be drawn")
            var piece:=0.0
            for k in face.size():piece+=face[k-1].cross(face[k])
            for other in parts:
                check(Geometry2D.intersect_polygons(face,other).is_empty(),"no double-printed paper")
            parts.append(face)
            check(absf(piece)*.5>=508*336*.15,"each piece carries a substantial part of the print")
            area+=piece
        check(is_equal_approx((absf(area)+absf(total))*.5,508.0*336.0),"four surfaces reconstruct the entire ad")
        check(absf(area) > absf(total),"more than half of the print comes loose")
        check(Repair.TEAR.front().y==0 and Repair.TEAR.back().y==336,"tear reaches both edges")
        for mask in 8:
            saved={"clean":true,"dry":true}
            for i in 3:saved[Repair.TURNS[i]]=bool(mask & (1<<i))
            r=_new(Repair,lang)
            for i in 3:
                var bounds:=r._bounds(i,false)
                check(Rect2(696,58,400,544).encloses(bounds),"piece stays clear of tools and turn tab")
                check(r.target(bounds.get_center())==Repair.PIECES[i],"tap reaches the paper")
                check(r.target(r._bounds(i,true).get_center())==Repair.GAPS[i],"tap reaches the matching space")
                for j in i:check(not bounds.intersects(r._bounds(j,false)),"loose pieces do not obscure one another")
            check(r._touches_ink(r._stain_at()) and r._touches_ink(r._bounds(0,false).get_center()),"blotting works on either turn")
            r.free()
        for mask in range(1,7):
            saved={"clean":true,"dry":true,"fitted":mask}
            r=_new(Repair,not lang)
            check(r._mask()==mask,"saved partial fits retain their positions")
            for i in 3:
                if not r._placed(i):_tap(r,[Repair.PIECES[i],Repair.GAPS[i]])
            check(r._mask()==7,"a partial save can be completed")
            r.free()
        for order in [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]:
            saved={"clean":true}
            r=_new(Repair,lang)
            for i:int in order:
                if i==0:_tap(r,["blot","corner"])
                _tap(r,[Repair.PIECES[i],Repair.GAPS[i]])
            check(r.d.get("joined",false) and r._mask()==7,"all orders, including dry pieces before blotting "+str(order))
            r.free()
        saved={"clean":true,"dry":true,"joined":true}
        r=_new(Repair,lang)
        _tap(r,["tape","gap","proof1"])
        check(receipt and saved.repair_done,"old glued-corner progress goes straight to tape")
        r.free()
        receipt=false
        saved={"clean":true,"dry":true,"tool":"corner","turned":true}
        r=_new(Repair,lang)
        var old_face:=r.d.duplicate(true)
        r.reset_leaf()
        check(r.d.is_empty() and r._turned(1),"a fresh reset lays the print upside down")
        r.undo_one()
        check(r.d==old_face and not r._turned(1),"undo reset returns the exact upright legacy cut")
        _tap(r,["turn","gap"])
        check(r._mask()==1,"a rotated unjoined legacy corner keeps its tool")
        fail=true
        _tap(r,["peak","peak_gap"])
        check(r._mask()==1 and not receipt,"failed save restores the partial repair")
        fail=false
        r.free()
        saved={}
        var h:Register=_new(Register,lang)
        _tap(h,["card","mark4","copy","row1","mail","tray1"])
        check(not receipt and not h.d.has("word"),"guessing 47 on a wrong overlay does not work")
        _tap(h,["card","mark0","turn","copy","row1","tray1"])
        check(not receipt,"wrong face")
        _tap(h,["turn"])
        check(h._aligned() and not h.d.has("word") and ("index" if lang else "索引") in h.message(),"aligned paper leads to the index")
        h.help_next()
        check(not h.d.has("word") and ("holes" if lang else "孔") in h.message(),"first clue never moves the paper")
        _tap(h,["row0","mail","tray0"])
        check(not receipt and h.d.word=="PIER" and ("differs" if lang else "不同") in h.message(),"wrong route keeps the visible evidence")
        _tap(h,["row1","mail"])
        if not h.d.get("mail",false):_tap(h,["mail"])
        _tap(h,["tray0"])
        check(not receipt and h.d.word=="PIER","H1-T03 wrong pocket")
        h.free()
        h=_new(Register,not lang)
        check(h._aligned() and h.d.word=="PIER","H1-T04 disk format position and copied letters")
        fail=true
        _tap(h,["tray1"])
        check(h._result.is_empty() and not receipt and not h.d.has("mail_route_verified"),"H1 retriable")
        fail=false
        _tap(h,["tray1"])
        check(receipt and saved.mail_route_verified,"H1 finds record without delivery")
        h.free()
        for scene in [Repair,Register]:
            saved={}
            receipt=false
            var obj=_new(scene,lang)
            for i in 3:obj.help_next()
            check(obj.d.is_empty(),"three hints leave the choice to the player")
            for i in 32:
                if not obj._result.is_empty():break
                obj.help_next()
            check(receipt,"help route can reach the normal result")
            obj.free()
            receipt=false
    var proof:Dictionary={"case_verified":true,"leaf":{"number":true,"title":true,"match":"old"}}
    model.path="user://qa/sealed-"+str(Time.get_ticks_usec())+"/journey.json"
    model.new_journey()
    model.state.day=3
    model.state.selected="war_letter"
    model.block=true
    check(not model.collect_mail("war_letter",["war_letter"]) and model.token()=="war_letter:0","failed pickup leaves the envelope untouched")
    model.block=false
    check(model.collect_mail("war_letter",["war_letter"]) and model.token()=="war_letter:1","go straight to the flap")
    check(model.submit("war_letter:1",proof,"post_office")!="","a sealed answer cannot replace reading")
    check(model.remember("war_letter","answer",proof) and model.load_journey(),"old desk save loads")
    check(not model.work("war_letter").get("answer",{}).has("leaf"),"old puzzle is gone")
    var full:Dictionary={"seen":range(7),"extracted":true}
    check(model.submit("war_letter:1",{"seen":range(7)},"post_office")!="","pull out the pages first")
    check(model.submit("war_letter:1",{"seen":range(6),"extracted":true},"post_office")!="","read the last sheet too")
    model.block=true
    check(model.submit("war_letter:1",full,"post_office")!="" and model.token()=="war_letter:1" and not model.state.evidence.has("war_identity"),"failed save grants no evidence")
    model.block=false
    check(model.submit("war_letter:1",full,"post_office")=="" and model.load_journey(),"retry stores the seven sheets")
    check(model.token()=="war_letter:2" and model.state.flags.get("war_opened",false) and "Arthur" in model.state.evidence.war_identity,"recipient after reading")
    check("拆开" in JSON.stringify(model.current_step().turns),"authored handoff stays intact")
    check(model.submit("war_letter:2",{"heard":true},"chess_stall")=="" and model.state.events.war_letter.done,"recipient confirmed")
    model.state.flags.erase("war_opened")
    model.state.flags.war_sealed=true
    model.state.evidence.war_identity=model.PublicRoute.NOTE[0]
    check(model.save() and model.load_journey() and model.state.events.war_letter.done and model.state.flags.get("war_sealed",false),"a signed delivery from an old save is never reopened")
    print("POSTAL_RULES checks=",checks," failures=",errors)
    quit(1 if errors else 0)
