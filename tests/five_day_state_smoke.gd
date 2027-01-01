extends SceneTree
const State=preload("res://scripts/campaign/five_day_state.gd")
var checks:=0
var failures:Array[String]=[]
func _initialize()->void:run.call_deferred()
func check(value:bool,label:String)->void:
    checks+=1
    if not value:failures.append(label);push_error(label)

# Recreate the original v1 writer before Sharing Week, then start from its
# actual file. A new journey now has a manifest and a different public letter.
# Do not unlock, sign or deliver anything to bypass the new evening checks.
func load_classic_journey(game:State)->bool:
    if not game.path.begins_with("user://qa/five-day-state/"):return false
    game.state=game._first_morning()
    game.record_location({})
    if game.state.has("sharing_week") or not game.save():return false
    game.state={}
    if not game.load_journey() or game.recovered_backup:return false
    return (not game.state.has("sharing_week") and game.token()=="grandmother:2"
        and game.event("solmere").day==4 and game.event("solmere").after==["maya_private","visible"]
        and game.event("rae").after==["solmere"] and game.event("dog_gift").after.is_empty())

static func solve(step:Dictionary,variant:int=0)->Dictionary:
    # :1 writes the claim index and bag together. Legacy saves already on
    # :2 continue to solve the original shelf options below.
    match str(step.get("title_en","")):
        "Unclaimed mail index":return {"seen":[0],"ties":["c","a","b"],"claim_piece":"a"}
        "Parcel shelf index":return {"seen":[0],"ties":["eb17","wa17","wb17","ea17"],"claim_piece":"wb17"}
    if step.has("card_match"):return {"seen":range(step.pages.size()),"card_listened":true,"card_match":step.card_match}
    if step.get("desk_work","")=="inventory":return {"cards":["c4","","c6","c7","m4","m5","m6","m7"],"gap":1,"choice":"box"}
    if step.get("pull_sheet","")=="war_sheet":return {"seen":range(step.pages.size()),"extracted":true}
    match str(step.kind):
        "talk":return {"heard":true}
        "purchase":return {"quantity":2}
        "manuscript":return {"read_sheets":step.manuscripts.duplicate()}
        "read","inspect":return {"seen":range(step.pages.size())}
        "sort":return {"choice":step.correct}
        "choice":return {"choice":step.options[variant%step.options.size()].id}
        "sequence","order":
            var answer := {"actions":step.actions.duplicate()}
            if step.has("outbox_item"):answer.dispatched=true
            return answer
        "strike":return {"strikes":[0] if variant%2 or step.get("flag","")=="quarrel_strikes" else []}
        "write":return {"recipient":"Somewhere","text":"我还没想好，但想先写一封信。"}
        "sound":return {"found":true,"card_listened":true}
        "listen":return {"elapsed":step.seconds}
        "pack":
            var positions: Dictionary
            if step.items[0].id == "cv":
                positions = {"cv":[1,0,false], "portfolio":[3,0,false], "attachments":[2,3,true], "process_template":[4,3,false], "contact_slip":[0,0,false]}
            else:
                positions = {"bone":[0,3,false], "toy":[2,1,false], "frame":[4,0,true], "knot":[1,0,false], "treat":[3,3,false], "pad":[1,1,true]}
            return {"positions":positions}
    return {}
# Exercise both orders from a new journey, including a handoff just before
# switching letters. No completion flags or permissions are injected here.
func alternate_round(state:State,variant:int)->void:
    var events:Dictionary=state.state.events
    match state.token():
        "war_letter:0":
            if not events.cici_forward.get("collected",false):
                check(state.collect_mail("cici_forward",["war_letter","cici_forward","blank"]),"take forwarding first")
            elif not events.war_letter.get("collected",false):
                check(state.collect_mail("war_letter",["war_letter","cici_forward","blank"]),"take Arthur's letter next")
        "cici_forward:2":
            if variant>=2 and not events.war_letter.get("collected",false):
                check(state.collect_mail("war_letter",["war_letter","cici_forward","blank"]),"switch letters after checking the exterior")
        "maya_truth:0":
            if variant<2 and not events.visible.get("collected",false):
                check(state.collect_mail("visible",["old_quarrel","visible","solmere"]),"take Visible before the bookshop")
        "maya_private:0":
            check(not events.maya_private.get("collected",false),"no private mail before accepting it from Maya")
        "maya_private:1":
            check(events.maya_private.get("collected",false),"carrying the sealed letter after Maya's request")
            if not events.visible.get("collected",false):
                check(state.collect_mail("visible",["old_quarrel","visible","solmere"]),"switch to Visible after accepting Maya's envelope")
                # Old versions only stored the completed conversation.
                events.maya_private.erase("collected")
                if variant==2:
                    check(state.save() and state.load_journey(),"load old handoff save")
                else:
                    check(state.select_chapter(1) and state.select_chapter(4),"restore old chapter slot with an entrusted letter")
                check(state.token()=="visible:0" and state.state.events.maya_private.get("collected",false),"old handoff restores only the missing envelope")
                check(not state.may_extract("maya_private:1"),"switching mail grants no reading permission")
    if int(state.state.day)==3:
        check(state.available("future_self")==bool(events.war_letter.done and events.cici_forward.done),"loft waits for both real deliveries")
    if int(state.state.day)==4:
        check(state.available("solmere")==bool(events.visible.done and events.maya_private.done),"circulation waits for both real deliveries")

func check_round_order(state:State,variant:int)->void:
    var ids:Array=[]
    for row:Dictionary in state.state.journal:ids.append(row.id)
    for id:String in ["cici_forward","war_letter","future_self","maya_truth","maya_private","visible","solmere"]:
        check(ids.count(id)==1,"one completed record for "+id)
    check((ids.find("cici_forward")<ids.find("war_letter"))==(variant<2),"third day visited in chosen order")
    check((ids.find("visible")<ids.find("maya_truth"))==(variant<2),"music application can go before the interview or after it")
    check(ids.find("visible")<ids.find("maya_private") and ids.find("maya_private")<ids.find("solmere"),"application, private letter, then public letter")
    print("POSTAL_ORDER ",variant," ",ids)

func check_suspended_mail(stamp:String)->void:
    var game:=State.new()
    game.path="user://qa/five-day-state/"+stamp+"-chapters.json"
    check(load_classic_journey(game),"create legacy chapter fixture")
    var kitchen:=game._snapshot()
    kitchen.day=2
    kitchen.selected="recipe"
    kitchen.events.theo.done=true
    kitchen.events.theo.step=game.event("theo").steps.size()
    kitchen.events.recipe.step=1
    kitchen.events.recipe.work["1"]={"answer":{"ingredients":["old"]}}
    kitchen.events.recipe.work["2"]={"answer":{"actions":[]}}
    kitchen.events.recipe.choices["1"]={"seen":[0]}
    kitchen.evidence.ingredients="old list"
    kitchen.conversation_stops={"exchange/trial":{"token":"2","page":1}}
    var street:=game._snapshot()
    street.day=3
    street.events.war_letter.step=2
    street.flags.war_sealed=true
    street.evidence.war_identity="obsolete"
    street.events.blank.work["1"]={"hypothesis":"food_truck"}
    game.state.chapter_saves={"2":kitchen,"3":street}
    check(game.save(),"store both chapters before the first photograph")
    game.state.closing_photos=["海风-1.png"]
    var photo_slot:=JSON.stringify(game.state,"",false).to_utf8_buffer()
    check(game.save() and FileAccess.get_file_as_bytes(game.path)==photo_slot,"preserve a photo added after archived days and retain key order")
    street.events.blank.work["1"].observations=["Pier"]
    var updated:=JSON.stringify(game.state,"",false).to_utf8_buffer()
    check(game.save() and FileAccess.get_file_as_bytes(game.path)==updated,"include nested changes to a past day")
    check(FileAccess.get_file_as_bytes(game.path+".bak")==photo_slot,"previous photo slot is recoverable")
    check(game.load_journey() and game.state.closing_photos==["海风-1.png"] and game.state.chapter_saves["3"].events.blank.work["1"].observations==["Pier"],"read both live and dormant data back")
    check(game.save() and game.load_journey(),"load the first day with suspended work")
    check(game.select_chapter(2) and game.token()=="recipe:3" and game.current_step().kind=="talk","old chapter returns to Xianyu’s photo conversation")
    var restored:Dictionary=game.state.events.recipe
    check(not restored.work.has("1") and not restored.work.has("2") and not restored.choices.has("1"),"retired drafts are gone")
    check(not game.state.evidence.has("ingredients") and not game.state.get("conversation_stops",{}).has("exchange/trial"),"no errand or pending tasting in the restored chapter")
    check(not game.state.evidence.has("food_truck_photo") and not game.available("tarot_damage"),"restoring the kitchen does not complete the visit")
    check(int(game.state.chapter_saves["3"].events.war_letter.step)==2,"leave a dormant slot alone")
    check(game.select_chapter(3) and game.token("war_letter")=="war_letter:1" and game.state.events.war_letter.collected,"unread old letter returns to its envelope")
    check(not game.state.flags.has("war_sealed") and not game.state.evidence.has("war_identity"),"an obsolete lookup cannot deliver Irene’s letter")
    check(not game.state.events.blank.work["1"].has("hypothesis"),"old truck hypothesis does not redirect the bus trip")
    check(game.select_chapter(1) and game.load_journey() and game.select_chapter(3) and game.token("war_letter")=="war_letter:1","the new step survives another chapter change")

func check_paw_receipt(stamp:String)->void:
    var game:=State.new()
    game.path="user://qa/five-day-state/paw-"+stamp+".json"
    check(load_classic_journey(game),"fresh receipt test")
    for i in 15:
        if game.token()=="mayor:4":break
        var step:=game.current_step()
        check(game.submit(game.token(),solve(step),step.place).is_empty(),"reach signature")
    check(game.give_bone("mayor:4","community_center"),"give the bone only once")
    var unsigned:=game.state.duplicate(true)
    check(not game.submit("mayor:4",{"choice":"cici"},"community_center").is_empty() and game.state==unsigned,"no filing for an invalid signer")
    check(game.submit("mayor:4",{"choice":"paw"},"community_center").is_empty(),"paw signature commits")
    var signed:=game.state.duplicate(true)
    # Saves decode JSON numbers as floats. Compare both journals after
    # the same round-trip, including every entry, note, day and order.
    var saved_journal:Array=JSON.parse_string(JSON.stringify(signed.journal))
    check(game.token()=="offer:0" and signed.events.mayor.done and signed.evidence.has("receipt"),"one save completes the delivery")
    check(not game.submit("mayor:5",{},"post_office").is_empty() and game.state==signed,"a stale filing click cannot advance the new letter")
    game.state=unsigned.duplicate(true)
    game.state.events.mayor.step=5
    game.state.events.mayor.choices["4"]={"choice":"cici"}
    check(game.save() and game.load_journey() and game.token()=="mayor:4" and not game.state.evidence.has("receipt"),"a missing paw signature cannot be filed by loading")
    for count in 3:
        var pending:=unsigned.duplicate(true)
        pending.events.mayor.step=5
        pending.events.mayor.choices["4"]={"choice":"paw"}
        pending.events.mayor.work["5"]={"answer":{"actions":["unfold","inspect"].slice(0,count)}}
        pending.selected="mayor"
        pending.location="post_office" if count else "community_center"
        pending.events.offer.collected=count==2
        game.state=pending.duplicate(true)
        check(game.save() and game.load_journey() and not game.recovered_backup,"resume v1 filing stage "+str(count))
        check(game.token()=="offer:0" and game.state.location==pending.location and game.state.events.offer.collected==pending.events.offer.collected,"preserve location and other mail")
        check(game.state.events.mayor.done and not game.state.events.mayor.work.has("5") and game.state.evidence.receipt==signed.evidence.receipt,"restore the original proof once")
        check(JSON.parse_string(JSON.stringify(game.state.journal))==saved_journal and game.bone_count()==1,"one journal entry with no extra expense")
        check(game.save() and game.load_journey() and JSON.parse_string(JSON.stringify(game.state.journal))==saved_journal,"reload is idempotent")
        if count==1:
            var old:=signed.duplicate(true)
            old.day=2
            old.events.mayor.step=6
            old.events.mayor.choices["5"]={"actions":["unfold","inspect","file"]}
            old.task_marks["1"].append("step:mayor:5")
            old.chapter_saves={"1":pending}
            game.state=old
            check(game.save() and game.load_journey() and not game.recovered_backup and game.state.day==2,"completed old day remains readable")
            check(JSON.parse_string(JSON.stringify(game.state.journal))==saved_journal and game.state.events.mayor.step==5 and "step:mayor:5" not in game.state.task_marks["1"],"no invalid historic task index")
            check(game.select_chapter(1) and game.token()=="offer:0" and JSON.parse_string(JSON.stringify(game.state.journal))==saved_journal,"rejoin from a suspended chapter")
            check(game.select_chapter(2) and game.token()=="returned_mayor:0" and game.state.evidence.has("receipt"),"day two still has the signed return")
        if count==2:
            game.state=pending
            check(game.save() and game.save(),"stage a v1 backup")
            var broken:=FileAccess.open(game.path,FileAccess.WRITE)
            broken.store_string("{broken")
            broken.close()
            check(game.load_journey() and game.recovered_backup and game.token()=="offer:0" and JSON.parse_string(JSON.stringify(game.state.journal))==saved_journal,"restore pending signature from backup")

func check_naonao(stamp:String)->void:
    var game=State.new()
    game.path="user://qa/five-day-state/"+stamp+"-naonao.json"
    for old_step in [2,3,4,5]:
        check(load_classic_journey(game),"prepare a v1 delivery")
        game.state.day=2
        game.state.selected="cat_letter"
        var old:Dictionary=game.state.events.cat_letter
        old.step=old_step
        old.work["2"]={"answer":{"flap_open":true}}
        if old_step in [3,4]:
            game.state.flags.cat_open="open"
            old.choices["2"]={"choice":"open"}
            old.work["3"]={"answer":{"page":1,"seen":[0,1],"extracted":true}}
        check(game.save() and game.load_journey() and not game.recovered_backup,"load old checkpoint "+str(old_step))
        var restored:Dictionary=game.state.events.cat_letter
        var target:int={2:1,3:3,4:5,5:1}[old_step]
        check(restored.step==target and not restored.work.has("2") and not restored.choices.has("2"),"resume without old seal operation")
        if old_step==3:check(restored.work["3"].answer.page==1 and not restored.work["3"].answer.has("extracted"),"same open page")
        check(game.save() and game.load_journey() and game.state.events.cat_letter.step==target,"stable on a second load")

func run()->void:
    var alternate_post:bool="--qa-alternate-post" in OS.get_cmdline_user_args()
    var stamp:=str(Time.get_ticks_usec())
    var new_game:=State.new()
    new_game.path="user://qa/five-day-state/"+stamp+"-sharing.json"
    check(new_game.new_journey() and new_game.load_journey() and not new_game.recovered_backup
        and new_game.state.has("sharing_week") and new_game.event("solmere").day==5
        and new_game.event("dog_gift").after==["solmere"],"new games start Sharing Week")
    check_paw_receipt(stamp)
    check_naonao(stamp)
    check_suspended_mail(stamp)
    for variant in 4:
        var state=State.new();state.path="user://qa/five-day-state/"+stamp+"-"+str(variant)+".json"
        check(load_classic_journey(state),"create isolated journey")
        check(not state.sleep(),"cannot sleep before finishing work")
        var loops:=0
        while not state.state.finished and loops<160:
            loops+=1
            if state.day_complete():
                check(int(state.state.minute)==1200,"completed rounds leave town in the night phase")
                for i in state.catalog.nights[int(state.state.day)-1].objects.size():check(state.inspect_attic(i),"record attic object")
                check(state.sleep(),"advance only from bed")
                check(int(state.state.minute)==540,"the next morning resets the narrative clock")
                continue
            if alternate_post:alternate_round(state,variant)
            if state.token()=="war_letter:0":
                check(state.collect_mail("war_letter",["war_letter","cici_forward","blank"]),"collect Irene's letter")
            var current:Dictionary=state.current_step()
            check(not current.is_empty(),"reachable next step")
            if current.is_empty():break
            var expected:String=state.token()
            var answer:=solve(current,variant)
            if expected=="returned_mayor:0":answer.return_disposition="signed_return"
            var before:Dictionary=state.state.duplicate(true)
            if expected.begins_with("cat_letter:"):
                check(expected not in ["cat_letter:2","cat_letter:4"] and not state.may_extract(expected),"only the owner opens the complaint")
            if expected=="old_quarrel:2" and answer.get("choice")=="edit":
                answer["extracted"]=true
            if expected.begins_with("rae:") or expected.begins_with("maya_private:"):
                check(not state.may_extract(expected),"private correspondence grants no extraction")
            check(not state.submit(expected,answer,"wrong-place").is_empty(),"wrong place blocked")
            check(state.state==before,"wrong place retains progress")
            if current.kind=="pack":
                check(not state.validate(current,{"positions":{}}).is_empty(),"empty box rejected")
                var overlap:Dictionary={}
                for item:Dictionary in current.items:overlap[item.id]=[0,0,false]
                check(not state.validate(current,{"positions":overlap}).is_empty(),"overlapping contents rejected")
                if expected=="portfolio:1":
                    var legacy := {"packing_columns":5, "positions":{"cv":[0,0,false], "portfolio":[2,0,false], "attachments":[0,3,true]}}
                    check(state.remember("portfolio","answer",legacy),"load an application from the old box")
                    var current_box: Dictionary = state.current_step()
                    var recovered := State.recover_packing(current_box, legacy.positions)
                    check(current_box.columns==6 and recovered.portfolio==[2,0,false],"preserve a legal placement from the old box")
                    check(recovered.cv==[-1,-1,false] and recovered.attachments==[-1,-1,true],"recover pieces blocked by the lining with their orientation")
                    var alternate: Dictionary = answer.positions.duplicate(true)
                    alternate.attachments = [4,3,true]
                    alternate.process_template = [2,3,false]
                    check(state.validate(current_box,{"positions":alternate}).is_empty(),"either small strip can be placed first")
                elif expected=="dog_gift:2":
                    var previous := {"bone":[0,3,false], "toy":[2,1,false], "frame":[4,0,true]}
                    check(State.recover_packing(current,previous)==previous,"preserve all moves in a legacy partial gift")
                    check(State.gift_test(current,previous)=="unpacked","the new objects remain on the counter")
                    var corner_ball:={"bone":[1,1,true], "toy":[2,2,false], "frame":[4,0,true]}
                    check(State.recover_packing(current,corner_ball)==corner_ball,"legacy bottom ball stays where the player left it")
                    corner_ball.bone=[0,3,false]
                    corner_ball.pad=[1,1,true]
                    corner_ball.toy=[2,1,false]
                    corner_ball.knot=[1,0,false]
                    corner_ball.treat=[3,3,false]
                    check(state.validate(current,{"positions":corner_ball}).is_empty() and State.gift_test(current,corner_ball).is_empty(),"repack a legacy gift with the pad")
                    var lined := {"bone":[0,3,false], "toy":[1,0,false], "frame":[3,0,false], "knot":[3,2,false], "treat":[3,3,false], "pad":[1,2,false]}
                    check(state.validate(current,{"positions":lined}).is_empty() and State.gift_test(current,lined).is_empty(),"a continuous soft row can brace both gifts")
                    var short_row:=lined.duplicate(true)
                    short_row.erase("pad")
                    check(State.gift_support(current,short_row)=="roll" and State.gift_test(current,short_row)=="unpacked","a corner alone leaves the ball loose")
                    var rolling := {"frame":[1,0,true], "toy":[3,1,false], "pad":[3,0,false], "bone":[5,0,true], "knot":[0,3,false], "treat":[3,3,false]}
                    check(state.validate(current,{"positions":rolling}).is_empty() and State.gift_test(current,rolling)=="roll","a diagonal knot outside a complete lining cannot stop a ball")
                    var loose := {"bone":[0,3,false], "toy":[1,1,false], "frame":[3,1,false], "knot":[1,0,false], "treat":[3,3,false], "pad":[4,0,false]}
                    check(state.validate(current,{"positions":loose}).is_empty(),"a loose frame can still fit")
                    check(State.gift_test(current,loose)=="pivot","a ball without a crosswise wall leaves the frame free to turn")
                    check(not state.submit(expected,{"positions":loose},current.place).is_empty(),"submitting directly cannot bypass the shake test")
                    var alternate := {"bone":[1,3,false], "toy":[2,0,false], "frame":[4,0,true], "knot":[1,0,true], "treat":[0,3,false], "pad":[2,2,false]}
                    check(state.validate(current,{"positions":alternate}).is_empty() and State.gift_test(current,alternate).is_empty(),"a different box orientation also protects the gift")
            if current.kind=="sort":
                for option:Dictionary in current.options:
                    if option.id!=current.correct:check(not state.validate(current,{"choice":option.id}).is_empty(),"wrong inference recoverable")
            if expected=="old_quarrel:5":answer.ink_text=State.QUARREL_INK
            check(state.remember(state.current_id(),"answer",answer),"partial work saved")
            var resumed=State.new();resumed.path=state.path
            check(resumed.load_journey(),"reload every step")
            check(resumed.token()==expected,"resume same step")
            # JSON restores number arrays as floats; validate resumed strike/pack data.
            answer=resumed.work(resumed.current_id()).answer
            if expected=="portfolio:1":
                check(resumed.current_step().columns==6,"the lined box dimensions survive loading")
            if current.get("handoff_item","")=="bone":
                check(not resumed.submit(expected,answer,current.place).is_empty(),"paw print requires the handoff")
                check(resumed.bone_count()==2,"purchased quantity survives reload")
                check(not resumed.give_bone(expected,"food_truck"),"handoff rejects wrong location")
                check(resumed.give_bone(expected,current.place),"give one bone")
                check(not resumed.give_bone(expected,current.place) and resumed.bone_count()==1,"double handoff does not consume a second bone")
            if alternate_post and expected=="maya_private:0":
                var real_path:String=resumed.path
                resumed.path=real_path.path_join("not-a-directory/handoff.json")
                check(not resumed.submit(expected,answer,current.place).is_empty(),"failed handoff write is rejected")
                check(resumed.token()==expected and not resumed.state.events.maya_private.get("collected",false),"failed write leaves the envelope with Maya")
                resumed.path=real_path
            if expected=="food_application:2":
                check(not resumed.submit(expected,answer,current.place).is_empty(),"the bag must be found before speaking with Arthur")
                check(resumed.remember("food_application","stash_recovered",true),"remember the recovered bag")
            if expected in ["theo:1","radio:1"]:
                var forged:=answer.duplicate(true)
                forged.ties.reverse()
                var saved:=FileAccess.get_file_as_bytes(resumed.path)
                check(not resumed.submit(expected,forged,current.place).is_empty(),"mixed up claim slips do not advance")
                check(saved==FileAccess.get_file_as_bytes(resumed.path) and resumed.token()==expected,"a rejected claim leaves the bag and the register untouched")
            if expected in State.DELIVERY_MILESTONES:
                check(resumed.delivery_record(expected).is_empty(),"no delivery before recipient acknowledgement "+expected)
            var result:String
            if expected=="somewhere:0":
                var case_data:=State.Keepsakes.read(resumed)
                check(case_data.words.size()==9 and case_data.origins.size()==9 and not State.Keepsakes.collected(resumed),"nine real origins without touching the case")
                check(resumed.needs_case() and not resumed.submit(expected,answer,current.place).is_empty(),"cannot send through a closed lock")
                case_data.collected=true
                case_data.order=["Sign","Observe","Make","Eat","Wander","Hear","Exchange","Rest","Exhale"]
                check(State.Keepsakes.write(resumed,case_data) and State.Keepsakes.unlock(resumed),"open the full case")
                check(resumed.needs_last_page() and not resumed.submit(expected,answer,current.place).is_empty(),"cannot send before the last page")
                resumed.state.flags.farewell_page=true
            if variant<2 and expected in ["maya_private:1","solmere:6","last_letter:1"]:
                var good_path:String=resumed.path
                var content_before:=FileAccess.get_sha256(good_path)
                var state_before:Dictionary=resumed.state.duplicate(true)
                resumed.path=good_path.path_join("not-a-directory/filing.json")
                var rejected:String=await resumed.file_step(self,expected,answer,{},current.place)
                check(not rejected.is_empty() and resumed.state==state_before,"failed filing retains the editable step "+expected)
                check(content_before==FileAccess.get_sha256(good_path),"failed filing leaves the previous slot intact "+expected)
                resumed.path=good_path
                result=await resumed.file_step(self,expected,answer,{},current.place)
                var check_slot=State.new()
                check_slot.path=good_path
                check(check_slot.load_journey() and check_slot.token()==resumed.token() and check_slot.token()!=expected,"retry advances once on disk "+expected)
                var replay:String=await resumed.file_step(self,expected,answer,{},current.place)
                check(not replay.is_empty() and resumed.token()==check_slot.token(),"reject a repeated filing "+expected)
            else:result=resumed.submit(expected,answer,current.place)
            check(result.is_empty(),"complete "+expected+": "+result)
            if not result.is_empty():break
            check(int(resumed.state.minute)>=int(before.minute),"the sky advances with story progress "+expected)
            if expected=="cici_forward:0":
                check(resumed.token()=="cici_forward:2" and resumed.current_step().place=="community_center","inspection leads straight to cici")
                check(not resumed.state.events.cici_forward.choices.has("1") and not resumed.state.events.cici_forward.done,"no invented label or early delivery")
                var legacy=State.new()
                legacy.state=resumed.state.duplicate(true)
                legacy.path=resumed.path+".register"
                legacy.state.events.cici_forward.step=1
                legacy.state.events.cici_forward.work["1"]={"answer":{"entry":2,"boundary":3,"door":-1}}
                check(legacy.save() and legacy.load_journey() and legacy.token()=="cici_forward:2","resume an old unfinished register at delivery")
                check(legacy.state.events.cici_forward.collected and not legacy.state.events.cici_forward.work.has("1") and not legacy.state.events.cici_forward.done,"keep the envelope, discard only the obsolete draft")
                check(legacy.save() and legacy.load_journey() and legacy.token()=="cici_forward:2","second reload keeps the same recipient")
            if expected=="recipe:0":
                check(resumed.token()=="recipe:3" and resumed.current_step().kind=="talk","one conversation leads straight to the photograph")
                check(not resumed.state.evidence.has("food_truck_photo") and not resumed.available("tarot_damage"),"wait for Xianyu to hand over the print")
            if expected=="recipe:3":
                check(resumed.state.events.recipe.done and resumed.state.evidence.has("food_truck_photo"),"finish the photo handoff")
                check(resumed.available("tarot_damage") and not resumed.state.evidence.has("ingredients"),"Xia’s parcel follows the photo")
            if expected=="war_letter:1":
                check(resumed.state.flags.get("war_opened",false),"Irene’s letter has been read before the visit")
            elif answer.get("extracted",false):
                check(resumed.work(resumed.current_id()).get("answer",{}).get("extracted",false),"physical extraction remains exposed at the next step")
            if expected in State.DELIVERY_MILESTONES:
                check(not resumed.delivery_record(expected).is_empty(),"committed recipient acknowledgement records delivery "+expected)
            var ledger:=State.Keepsakes.read(resumed)
            if int(resumed.state.day)<5:
                check("Exhale" not in ledger.words and not ledger.open,"no early suitcase "+expected)
            if expected in ["music_found:2","tarot_damage:2","future_self:1","performance:0"]:
                var minimum:int={"music_found:2":3,"tarot_damage:2":6,"future_self:1":7,"performance:0":9}[expected]
                check(ledger.words.size()>=minimum,"required route, no outings "+expected)
            check(not resumed.submit(expected,answer,current.place).is_empty(),"double completion blocked")
            state=resumed
        check(state.state.finished and int(state.state.day)==5,"all five days reach ending")
        check(not state.state.has("sharing_week") and state.state.events.solmere.choices.size()==7,"classic save retains the five original referrals")
        for day in range(1,5):
            check(not state.state.chapter_saves[str(day)].has("sharing_week"),"no new manifest inserted in classic chapter "+str(day))
        var complete:=State.Keepsakes.read(state)
        check(complete.words.size()==9 and complete.order.size()==9 and complete.open,"nine before the flight, latch solved")
        check(State.Keepsakes.collected(state) and complete.origins.size()==9,"case discovered before sending")
        var migrated=State.new()
        migrated.state=state.state.duplicate(true)
        migrated.path=state.path+".loststrips"
        migrated.state.heirloom={"words":["Hear","Sign"],"order":["Sign","Hear"],"origins":{"Hear":{"source":"old_disc","day":2}}}
        check(migrated.save() and migrated.load_journey(),"open a legacy completed journey")
        var repaired:=State.Keepsakes.read(migrated)
        check(repaired.words.size()==9 and repaired.order.slice(0,2)==["Sign","Hear"] and repaired.origins.Hear.source=="old_disc","migrate in place without moving personal order")
        check(migrated.save() and migrated.load_journey() and State.Keepsakes.read(migrated).order==repaired.order,"second load is quiet")
        check(migrated.select_chapter(2) and "Exhale" not in State.Keepsakes.read(migrated).words,"chapter replay does not borrow day five")
        check(migrated.select_chapter(5) and State.Keepsakes.read(migrated).order==repaired.order,"return to completed ledger")
        check(state.state.events.maya_private.done and state.state.events.rae.done,"private letters stay completable")
        if alternate_post:check_round_order(state,variant)
        check(not state.sleep(),"ending does not create sixth day")
        check(state.select("anonymous"),"optional delivery remains available after ending")
        for i in 4:
            var current:Dictionary=state.current_step()
            check(state.submit(state.token(),solve(current),current.place).is_empty(),"optional chain completes")
        check(state.state.events.anonymous.done,"optional chain complete")
        var good:String=FileAccess.get_file_as_string(state.path+".bak")
        var broken:=FileAccess.open(state.path,FileAccess.WRITE);broken.store_string("{broken");broken.close()
        var recovered=State.new();recovered.path=state.path
        check(recovered.load_journey(),"recover from interrupted/corrupt primary")
        check(recovered.save(),"recovered journey can save")
        check(FileAccess.get_file_as_string(state.path+".bak")==good,"recovery preserves last good backup")
        var previous:Dictionary=recovered.state.duplicate(true)
        recovered.path=state.path.path_join("not-a-directory/save.json")
        check(not recovered.remember("anonymous","probe",1),"save below an existing file is rejected")
        check(recovered.state==previous,"failed write/mutation preserves memory")
    print("FIVE_DAY_STATE checks=%d failures=%d"%[checks,failures.size()])
    quit(0 if failures.is_empty() else 1)
