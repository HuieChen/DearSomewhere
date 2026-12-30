extends "res://tests/round_guidance_input.gd"
## Exercise the actual task paper at the counter with isolated campaign
## checkpoints. letter_round_wayfinding also earns referrals through play.

func checkpoint(token:String,heard:Array=[])->void:
    var id:=token.get_slice(":",0)
    var index:=token.get_slice(":",1)
    setup_step(id,int(index))
    var c=host.campaign
    var record:Dictionary=c.journey.state.events[id]
    var field:="heard_directions" if token in c.NEW_ANONYMOUS_WITNESSES else "heard_referrals"
    record.work[index]={field:heard}

func check_ink(label:String)->String:
    var c=host.campaign
    var slip=node("OpenTasks")
    c._refresh_task_caption()
    slip.stop_transition()
    slip._print(c.task_hud_text,false)
    var shown:PackedStringArray=[]
    for row:Label in slip.rows:
        if row.text.is_empty():continue
        shown.append(row.text)
        var width:=row.get_theme_font("font").get_string_size(row.text,HORIZONTAL_ALIGNMENT_LEFT,-1,row.get_theme_font_size("font_size")).x
        verify(width<=row.size.x,"ink inside "+label+" "+row.text)
    var text:="/".join(shown)
    print("INK ",label," ",text)
    verify(not text.is_empty() and "…" not in text,"complete note "+label)
    return text.replace("/"," ")

# A deliberately away-from-home rendering of each active step. This
# catches long names and the destination text used after leaving a scene.
func counter_sweep()->void:
    for event:Dictionary in host.campaign.journey.catalog.events:
        for index:int in event.steps.size():
            if event.steps[index].kind=="retired":continue
            var token:=str(event.id)+":"+str(index)
            checkpoint(token)
            check_ink(token+" counter")

func witness_cases()->void:
    var c=host.campaign
    var en:=int(host.preferences.values.language=="en")
    var days:Dictionary={}
    for token:String in c.LETTER_REFERRALS:
        checkpoint(token)
        verify(c.pencilled_stop()=="","an objective alone never offers a trip "+token)
        for person:String in c.LETTER_REFERRALS[token]:
            var tag:=token+" "+person
            checkpoint(token,[person])
            var before:Dictionary=c.journey.state.duplicate(true)
            var ink:=check_ink(tag)
            days[before.day]=true
            var quote:String=c.LETTER_REFERRALS[token][person][en]
            verify(quote in " ".join(c.map_letter_notes()),"keep original testimony "+tag)
            verify(quote not in ink,"no long speech on the folded slip "+tag)
            verify(c.route_suggestion().is_empty()==(person!=c.OPEN_LEADS.get(token,"")),"help only while direction unresolved "+tag)
            var partial:bool=person==c.OPEN_LEADS.get(token,"") and token!="food_application:1"
            var destination:String="" if partial else c.journey.current_step().place
            verify(c.pencilled_stop()==destination,"only the place heard in the conversation "+tag)
            verify(c.journey.state==before,"reading does not add evidence "+tag)
    verify(days.size()==5,"witnesses on all five days")
    for token:String in c.RETURN_VISITS:
        checkpoint(token)
        var brief:=check_ink(token)
        var name:String=preload("res://scripts/rebuild/final_paper_map.gd").DESTINATION_NAMES[c.journey.current_step().place][en]
        verify(name.replace(" ","") in brief.replace(" ",""),"known stop "+token)
        verify(c.RETURN_VISITS[token][en] in c._task_summary(),"unfinished action "+token)
    for token:String in ["returned_mayor:1","rae:1"]:
        checkpoint(token)
        var brief:=check_ink(token)
        if en:verify("’ s" not in brief,"keep possessives together "+token)

func offer_detour()->void:
    var c=host.campaign
    checkpoint("offer:1",["Maya"])
    var before:Dictionary=c.journey.state.duplicate(true)
    var ink:=check_ink("Maya first")
    verify(host._tr("鸭","duck") in ink and host._tr("海阶","Sea Steps") not in ink,"Maya knows the sketch, not the address")
    await settle(.55)
    await shot("ducklings")
    if await click("OpenTasks"):
        await settle(.4)
        await shot("optional")
        if await click("AskForDirection"):
            await settle(.36)
            verify(host.modal.get_meta("asked_route",false),"request a second opinion")
            await shot("ask")
        await key(KEY_ESCAPE)
        await settle(.26)
        verify(before==c.journey.state,"requesting a lead changes no work")
    for order in [["Maya","咸鱼"],["咸鱼","Maya"]]:
        checkpoint("offer:1",order)
        ink=check_ink(str(order))
        verify(host._tr("海阶","Sea Steps") in ink and host._tr("晓六","Saturday") not in ink,"remember an address without solving the delivery")
        verify(c.route_suggestion().is_empty() and c.map_letter_notes().size()==2,"both accounts survive, no circular hint")
    await settle(.36)
    await shot("address")

func confirmed_places()->void:
    var c=host.campaign
    checkpoint("xanni:0")
    var why:String=host._tr("外婆","Grandma")
    verify(why in c.map_letter_note() and why in check_ink("visit Xanni"),"remember why Anne is going to the record shop")
    checkpoint("radio:0")
    var radio:String=host._tr("收音机","radio")
    verify(radio not in c.map_letter_note() and radio not in check_ink("before the soup run"),"no unheard radio story")
    c.journey.state.heard_town_news={"mail/radio":true}
    verify(radio in c.map_letter_note() and radio in check_ink("after the soup run"),"recall the quiet chess table only after hearing Xianyu")
    await settle(.34)
    await shot("radio-story")
    checkpoint("cici_forward:2",["咸鱼"])
    verify(host._tr("社区中心","community centre") in c._task_summary() and c.route_suggestion().is_empty(),"the lunch run already places cici at the desk")
    checkpoint("cat_letter:1")
    var j=c.journey
    j.state.events.cat_letter.choices["0"]={"seen":[0]}
    j.state.evidence.attic_key="阁楼钥匙"
    var address:String=c._task_summary()
    var before:Dictionary=j.state.duplicate(true)
    check_ink("Doubao")
    if not await click("OpenTasks"):return
    await settle(.38)
    var copies:=0
    for line:Label in node("TaskSlip").find_children("*","Label",true,false):
        if line.text==address:copies+=1
    verify(copies==1 and address in c._observed_facts("cat_letter",host.preferences.values.language=="en"),"one address here, original evidence in the journal")
    verify(node("AskForDirection")!=null and node("AskForSuitcase")!=null and node("NextTaskPage")==null,"one page holds both optional hints")
    await shot("doubao")
    await key(KEY_ESCAPE)
    verify(before==j.state,"deduplication leaves the evidence unchanged")

func wednesday()->void:
    var c=host.campaign
    checkpoint("anonymous:3")
    var progress:Dictionary=c.journey.state.events.anonymous
    progress.choices["0"]={"first":1}
    verify(host._tr("夏透明","Xia Touming") not in c._task_summary(),"no unheard name")
    progress.choices["2"]={"heard":true}
    verify(host._tr("夏透明","Xia Touming") in check_ink("kitchen"),"heard at the truck")
    verify(not c.route_suggestion().is_empty(),"cooking story does not say where to go")
    progress.work["3"].read_shop_note=true
    progress.work["3"].hypothesis="market"
    verify(c.pencilled_stop()=="community_center","Wednesday note takes precedence over an earlier guess")
    verify(c.current_hunch()=="market","reading never rewrites a pencil mark")
    progress.work["3"].hypothesis="community_center"
    verify(host._tr("周三","Wed") in check_ink("Wednesday"),"read notice replaces older account")
    verify(c.route_suggestion().is_empty() and c.map_letter_notes().size()==2,"shop lead and food story both retained")
    await settle(.36)
    await shot("wednesday")

    # Leave the same unsigned letter in the bag until the owner is back.
    var j=c.journey
    j.state.day=5
    host.core.state.day=5
    j.state.briefings["5"]=true
    verify(j.token()=="anonymous:3" and j.step_place()=="tarot_shop","late visit follows the actual table")
    verify(c.current_hunch()=="community_center" and c.pencilled_stop()=="","keep my written guess without sending me to an expired stall")
    var hint:String=c.route_suggestion()
    verify(host._tr("塔罗店","tarot shop") in hint and host._tr("便条","note") not in hint,"old notice cannot hide the new stop")
    progress.work["3"].erase("read_shop_note")
    progress.work["3"].erase("hypothesis")
    verify(c.route_suggestion()==hint,"no phantom note even when Wednesday was skipped")
    progress.work["3"].heard_referrals=["cici"]
    verify(c.pencilled_stop()=="tarot_shop","cici knows where she is on other days")
    verify(host._tr("塔罗店","Tarot shop") in check_ink("other days") and c.route_suggestion().is_empty(),"use the other half of cici’s testimony")
    await settle(.36)
    await shot("later")

func remembered_card()->void:
    checkpoint("music_home:2")
    var c=host.campaign
    verify(not c.route_suggestion().is_empty() and host._tr("棋摊","chess") not in c._task_summary(),"no invented plan for an old save")
    c.journey.state.events.music_home.choices["0"]={"heard":true}
    var ink:=check_ink("lookout plan")
    verify(host._tr("贺卡","card") in ink and host._tr("棋摊","chess") in ink.to_lower(),"keep Anne’s plan after listening")
    verify(c.route_suggestion().is_empty(),"no second hint for a known stop")
    await settle(.36)
    await shot("plan")

func open_from_row(token:String,row_name:String)->void:
    checkpoint(token)
    var j=host.campaign.journey
    check_ink(token+" closed")
    if not await click("OpenTasks"):return
    await settle(.32)
    verify(node("TasksToBag")!=null,"the separate bag shortcut stays available "+token)
    if not await click(row_name):return
    await settle(.55)
    var envelope=node("DrawOutLetter")
    if verify(envelope!=null and not envelope.opened,"the row finds the sealed envelope "+token):
        verify(not j.work(j.current_id()).get("answer",{}).get("extracted",false),"no automatic extraction "+token)
        await shot("counter-"+j.current_id())
        await click_at(envelope.get_global_transform()*envelope.grip())
        await settle(.35)
    await key(KEY_ESCAPE)
    await wait_ready()
    verify(j.token()==token,"putting down a letter never delivers it "+token)
    verify(host._tr("抽","Pull") in host.campaign._task_summary(),"the flap position is remembered "+token)

func return_to_mail()->void:
    var c=host.campaign
    await switch_room(true)
    for token:String in ["war_letter:1","visible:0","last_letter:1"]:
        checkpoint(token)
        var ink:=check_ink(token+" right")
        verify(host._tr("左","left") in ink and c.task_room()==0,"return to the physical counter "+token)
    await settle(.36)
    await shot("mail-on-left")
    var before:Dictionary=c.journey.state.duplicate(true)
    if await click("OpenTasks"):
        await settle(.3)
        if await click("TasksToRoom"):
            await settle(1.0)
            verify(host.post_office_room_index==0 and c.journey.state==before,"return to counter without opening Anne’s mail")
    await open_from_row("visible:0","FindMail_visible")
    await open_from_row("last_letter:1","FollowTask")
    for token:String in ["visible:0","last_letter:1"]:
        checkpoint(token)
        var work:Dictionary=c.journey.state.events[token.get_slice(":",0)].work[token.get_slice(":",1)]
        verify(host._tr("拆","Open") in check_ink(token),"start sealed "+token)
        work.answer={"flap_open":true}
        verify(host._tr("抽","Pull") in check_ink(token),"return with open flap "+token)
        work.answer.extracted=true
        verify(host._tr("读","Read") in check_ink(token),"return to pulled sheet "+token)
        work.answer={"seen":[0]}
        verify(host._tr("接着读","Continue") in check_ink(token),"resume legacy read page "+token)
    await settle(.36)
    await shot("reading")

func run()->void:
    root.mode=Window.MODE_WINDOWED
    root.unfocusable=true
    root.size=Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.preferences.values.text_speed="instant"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/round-notes.json"
    j.new_journey()
    j.state.intro_seen=true
    fresh=j.state.duplicate(true)
    setup_step("offer",1)
    host._post_office_room(0)
    await wait_ready()
    counter_sweep()
    witness_cases()
    await offer_detour()
    await confirmed_places()
    await wednesday()
    await remembered_card()
    checkpoint("xanni:1")
    check_ink("back to the counter")
    await settle(.36)
    await shot("photo")
    await return_to_mail()
    # Both parts of the private letter now precede the film. Even a
    # legacy save marked "right room" resumes at the letter, not the desk.
    for index in [2,3]:
        host._close()
        setup_step("grandmother",index)
        j.state.view="post_office_room"
        j.state.post_office_room_index=1
        if not verify(j.save() and host.campaign.resume(),"resume private letter "+str(index)):break
        await settle(1.18)
        verify(host.view=="private_letter" and node("LetterBackground")!=null and node("OpenTasks")==null and host.campaign.task_room()==-1,"private letter before any directions "+str(index))
        await shot("private-"+str(index))
    print("ROUND NOTES ",checks," errors ",errors)
    if errors.is_empty():
        # As in letter_round_wayfinding, let the game retire its own room
        # loads and save worker instead of freeing the host mid-callback.
        var deadline:=Time.get_ticks_msec()+5000
        root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
        while Time.get_ticks_msec()<deadline:await process_frame
        push_error("Closing the task paper did not finish")
    quit(1)
