extends "res://tests/round_guidance_input.gd"

func run()->void:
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
    j.path="user://qa/wayfinding.json"
    j.new_journey()
    j.state.intro_seen=true
    fresh=j.state.duplicate(true)
    var c=host.campaign
    var en:bool=host.preferences.values.language=="en"
    setup_step("offer",1)
    host._post_office_room(0)
    await wait_ready()
    await check_flyer()
    for kind:String in ["lens","repair"]:
        setup_step("offer",1)
        j.state.events.offer.choices["0"]={"seen":[0]} if kind=="lens" else {"case_verified":true}
        host._post_office_room(0)
        await wait_ready()
        var steps:String=host._tr("海阶","Sea Steps")
        var facts:Array=c._observed_facts("offer",en)
        verify(facts.size()==1 and steps in facts[0],"a single usable finding via "+kind)
        verify(steps in c.map_letter_note() and steps in c._short_task(c._task_summary()),"the pencil connects to the steps via "+kind+" "+c._short_task(c._task_summary()))
        verify(steps in c.route_suggestion() and c._heard_referrals("offer:1",j.work("offer")).is_empty(),"no invented witness or errand via "+kind)
        if kind=="lens":
            await shot("pencil")
            if await click("OpenTasks"):
                await settle(.42)
                await shot("pencil-open")
                await key(KEY_ESCAPE)
                await settle(.28)
    host.core.state.location="residential"
    host._world("residential")
    await wait_ready()
    var before:Dictionary=j.state.duplicate(true)
    await key(KEY_E)
    await settle(.4)
    verify(node("PresentEnvelope")!=null and j.token()=="offer:1","only a possible handoff on arrival")
    await shot("not-yet-handed")
    await key(KEY_ESCAPE)
    await settle(.35)
    verify(host.modal==null and j.state==before and j.delivery_record("offer:1").is_empty(),"withdraw without signing")
    setup_step("food_application",1)
    j.state.events.food_application.choices["0"]={"seen":[0]}
    verify(host._tr("集市","market") in str(c._observed_facts("food_application",en)) and host._tr("集市","market") in c._referral_words("food_application:1","咸鱼")[int(en)],"the menu and the cook both connect to the market")
    for collected:bool in [true,false]:
        setup_step("music_home",0,collected)
        j.state.events.dog_gift.choices["4"]={"heard":true,"lead":"music_home:0"}
        verify(c._short_task(c._task_summary())==c.PASSING_WORDS["dog_gift:4"].note[int(en)],"lookout caller matters with or without the card")
    setup_step("offer",1)
    verify(not c._saw_flyer_pencil(),"unmarked older route gains no observation")
    setup_step("offer",1)
    host.core.state.location="community_center"
    host._world("community_center")
    await wait_ready()
    verify(host._tr("餐车","food truck") not in c.route_suggestion(),"cici is already nearby")
    verify(not j.state.events.offer.done and j.delivery_record("offer:1").is_empty(),"visiting does not deliver")
    var split:={"heard_directions":["咸鱼"],"heard_referrals":["咸鱼","cici","Maya"]}
    j.state.events.offer.work["1"]=split
    verify(c._heard_referrals("offer:1",split)==["咸鱼","cici","Maya"],"early clue retained alongside later leads")
    var notes:Array=c.map_letter_notes()
    verify(notes.size()==3 and host._tr("海阶","Sea Steps") in notes[0],"keep a full address above a partial sighting")
    verify(split.heard_referrals==["咸鱼","cici","Maya"] and split.heard_directions==["咸鱼"],"notes leave the save alone")
    verify(c.route_suggestion().is_empty(),"no second trip for a known address")
    await shot("known-address")
    var targets:Array=[]
    for source:String in c.PASSING_WORDS:
        var line:Dictionary=c.PASSING_WORDS[source]
        var target:String=line.next
        verify(target not in targets,"unique note "+target)
        targets.append(target)
        var spoken:Array=[]
        if line.has("recall"):
            var source_event:Dictionary=j.state.events[source.get_slice(":",0)]
            var source_step:String=source.get_slice(":",1)
            source_event.choices[source_step]={"heard":true,"lead":target}
            verify(c._add_round_line(spoken,source)=="" and spoken.is_empty() and c._heard_round_line(target).is_empty(),"an older marker cannot invent a conversation at the truck")
            source_event.choices.erase(source_step)
            j.state.heard_town_news={"mail/"+line.recall:true}
            verify(c._add_round_line(spoken,source)==target and spoken.is_empty(),"let Rae finish without Anne changing the subject")
            verify(c._heard_round_line(target).is_empty(),"no next errand while still with Rae")
            source_event.choices[source_step]={"heard":true,"lead":target}
            verify(c._heard_round_line(target)==line,"bring the earlier account back to mind")
            var food_note:String=j.mail_details[line.recall].turn.field_note[int(en)]
            verify(c._letter_history(en).count(food_note)==1,"one copy of the cook's observation")
            continue
        var lead:String=c._add_round_line(spoken,source)
        verify(spoken.size()==1 and lead==target and spoken[0].zh==line.zh and spoken[0].en==line.en,"shared bilingual wording "+source)
        verify(c._heard_round_line(target).is_empty(),"unspoken clue stays absent "+target)
        if source.begins_with("morning:"):
            var day:=int(source.get_slice(":",1))
            j.state.briefings[str(day)]=true
            verify(c._morning_words(day).back().zh!=line.zh,"older morning replay "+source)
            j.state.flags[source]=true
            verify(c._morning_words(day).back().en==line.en,"spoken morning replay "+source)
        else:
            var id:=source.get_slice(":",0)
            var index:=source.get_slice(":",1)
            verify(j.event(id).steps[int(index)].kind=="talk","real conversation "+source)
            j.state.events[id].choices[index]={"heard":true}
            verify(c._heard_round_line(target).is_empty(),"pre-update route "+target)
            verify(line["en" if en else "zh"] not in c._letter_history(en),"do not invent a line in an older journal "+target)
            j.state.events[id].choices[index]["lead"]=target
            verify(line["en" if en else "zh"] in c._letter_history(en),"the line is available between errands "+target)
        verify(c._heard_round_line(target)==line,"next scene remembers the actual line "+source)
    if "--qa-folded-leads" in OS.get_cmdline_user_args():await _folded_leads(en)
    if errors.is_empty():await _pause_xanni(en)
    if errors.is_empty():await _saturday_visit(en)
    print("CLUE_MEMORY ",en," ",checks," / ",errors.size()," ",errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

# Use the in-game slip at street scale, including replay after forgetting a lead.
func _folded_leads(en:bool)->void:
    var c=host.campaign
    var j=c.journey
    for source:String in ["portfolio:0","theo:5","morning:3","morning:4","rae:2","morning:5","dog_gift:4"]:
        var line:Dictionary=c.PASSING_WORDS[source]
        var target:String=line.next
        setup_step(target.get_slice(":",0),int(target.get_slice(":",1)))
        if line.has("recall"):j.state.heard_town_news={"mail/"+line.recall:true}
        if source.begins_with("morning:"):j.state.flags[source]=true
        else:j.state.events[source.get_slice(":",0)].choices[source.get_slice(":",1)]={"heard":true,"lead":target}
        host.core.state.location="residential"
        j.state.location="residential"
        host._world("residential")
        await wait_ready()
        await settle(1.1)
        var slip:=node("OpenTasks")
        if not verify(slip!=null and slip.is_visible_in_tree(),"visible slip "+target):continue
        var ink:=""
        for row:Label in slip.rows:ink+=row.text
        print("POCKET ",target," folded ",ink," | full ",c._task_summary())
        verify(ink.replace(" ","")==str(line.note[int(en)]).replace("\n","").replace(" ",""),"clue fits "+target)
        verify(line["en" if en else "zh"] in c.map_letter_note(),"map preserves the full exchange "+target)
        var title:="day-%d-"%int(j.state.day)+target.get_slice(":",0)
        await shot(title)
        var before:Dictionary=j.state.duplicate(true)
        if not await click("OpenTasks"):return
        await settle(.6)
        var full:=node("CurrentTask") as Label
        if verify(full!=null,"one continuous quotation "+target):
            if line.has("recall"):
                verify(node("PendingTask1")==null,"the radio story only appears once on the slip")
            verify(full.text==c.map_letter_note() and full.get_line_count()==full.get_visible_line_count(),"entire clue fits together "+target)
            verify(node("NextTaskPage")==null and node("FollowTask")!=null and node("FollowTask").get_rect().encloses(full.get_rect()),"one continuous link "+target)
        await shot(title+"-open")
        if source=="portfolio:0" and node("FollowTask")!=null:
            if not await click("FollowTask"):return
            await settle(.6)
            await shot(title+"-map")
            verify(host.modal!=null and host.modal.name=="MapInspection","recall opens the map")
            await key(KEY_ESCAPE)
            await settle(.45)
        await key(KEY_ESCAPE)
        await settle(.4)
        verify(j.state==before and host.modal==null,"no task progress on reading "+source)

# Exercise the real dialogue and close handler, including a v1 reply bookmark.
func _pause_xanni(en:bool)->void:
    var c=host.campaign
    var j=c.journey
    setup_step("xanni",0)
    # An on-disk save rejects a finished event whose cursor is still at zero.
    for id:String in ["grandmother","mayor","offer","portfolio"]:
        j.state.events[id].step=j.event(id).steps.size()
        j.state.events[id].done=true
    j.state.minute=925
    host.core.state.minute=925
    j.state.location="record_store"
    verify(j._valid_save(j.state),"valid day-one rehearsal before the conversation")
    host.core.state.location="record_store"
    if not await travel("record_store") or not await enter_story_shop("record_store"):return
    if not verify(j.token()=="xanni:0","Xanni is waiting at the shop"):return
    if not await click("ShopConversation"):return
    await settle(.6)
    if not verify(node("AdvanceDialogue")!=null,"conversation at the counter"):return
    await key(KEY_ESCAPE)
    await settle(.42)
    verify(j.load_journey() and j.token()=="xanni:0" and c._heard_round_line("music_found:0").is_empty(),"closing early reveals nothing")
    if not await click("ShopConversation"):return
    await settle(.5)
    for i in 40:
        if node("AskResident")!=null and node("AskResident").visible:break
        if not await click("AdvanceDialogue"):return
        await settle(.22)
    if not verify(node("AskResident")!=null and node("AskResident").visible,"optional question follows the main line"):return
    await shot("heard-before-question")
    if not await click("AskResident"):return
    await settle(.5)
    await key(KEY_ESCAPE)
    await settle(.48)
    if not verify(j.load_journey() and j.work("xanni").get("bookmark",{}).get("lead","")=="music_found:0","new reply bookmark remembers the preceding line"):return
    var saved:Dictionary=j.state.duplicate(true)
    for previous:bool in [true,false]:
        j.state=saved.duplicate(true)
        if previous:j.state.events.xanni.work["0"].bookmark.erase("lead")
        host.preferences.values.language="zh" if en else "en"
        c._refresh_task_caption()
        await settle(.32)
        if not await click("ShopConversation"):return
        await settle(.55)
        for i in 18:
            if j.token()!="xanni:0":break
            if not await click("AdvanceDialogue"):return
            await settle(.25)
        await wait_ready()
        verify(j.token()=="xanni:1" and c._heard_round_line("music_found:0").is_empty()==previous,"resume translated reply with correct history")
        host.preferences.values.language="en" if en else "zh"
        if is_instance_valid(host.modal):
            await key(KEY_ESCAPE)
            await settle(.4)

# Start with a v1 save with no recorded remark. Then hear Siri, meet
# Saturday, step away mid-conversation and return to the same page.
func _saturday_visit(en:bool)->void:
    var c=host.campaign
    var j=c.journey
    setup_step("radio",0)
    j.state.events.rae.choices["2"]={"heard":true,"lead":"radio:0"}
    var radio:String=host._tr("收音机","radio")
    verify(radio not in c.map_letter_note() and radio not in c._short_task(c._task_summary()),"a stale route marker cannot supply yesterday's missing story")
    setup_step("cover_letter",0)
    for entry:Dictionary in j.catalog.events:
        if entry.id=="cover_letter":break
        j.state.events[entry.id].step=entry.steps.size()
        j.state.events[entry.id].done=true
    j.state.minute=780
    host.core.state.minute=780
    j.state.events.music_home.choices["2"]={"heard":true}
    host.core.state.location="chess_stall"
    j.state.location="chess_stall"
    host._world("chess_stall")
    await wait_ready()
    var line:Dictionary=c.PASSING_WORDS["music_home:2"]
    var quote:String=line["en" if en else "zh"]
    var find:String=host._tr("去海阶楼下找晓六。","Find Saturday at Sea Steps.")
    verify(j._valid_save(j.state) and c.at("chess_stall"),"day five starts at the chess table")
    verify(c.map_letter_notes()==[find] and c._task_summary()==find and c.walking_invitation().is_empty(),"no invented application or shortcut in a pre-lead save")
    j.state.events.music_home.choices["2"].lead="cover_letter:0"
    verify(quote in c.map_letter_note() and c._short_task(c._task_summary())==line.note[int(en)] and not c.walking_invitation().is_empty(),"a heard remark still leads from the chess table to Sea Steps")
    if not await travel("residential"):return
    var hello:String=host._tr("跟晓六打个招呼。","Say hi to Saturday.")
    var resume:String=host._tr("和晓六接着聊。","Keep talking to Saturday.")
    var slip:=node("OpenTasks")
    if not verify(slip!=null and slip.get_meta("current_task","")==hello and c.map_letter_notes()==[hello],"let Saturday explain why she is writing"):return
    j.state.events.cover_letter.work["0"]={"bookmark":{"token":"offer:1"}}
    verify(c._task_summary()==hello,"the first-day flyer is not this conversation")
    j.state.events.cover_letter.work.erase("0")
    await shot("saturday-before")
    await key(KEY_E)
    await settle(.45)
    if not await click("AdvanceDialogue"):return
    await settle(.3)
    if not verify(node("CampaignConversation")!=null,"Saturday is still speaking"):return
    var page:int=int(host.modal.get_meta("campaign_page",-1))
    await key(KEY_ESCAPE)
    await settle(.5)
    if not verify(page>0 and host.modal==null and j.load_journey() and j.token()=="cover_letter:0" and c._visit_paused("cover_letter"),"leaving mid-sentence saves the page without starting the edit"):return
    verify(is_instance_valid(slip) and slip.get_meta("current_task","")==resume and c.map_letter_notes()==[resume],"street slip and map reflect the saved conversation immediately")
    await shot("saturday-paused")
    if not await travel("chess_stall"):return
    verify(quote not in c.map_letter_note() and host._tr("接着聊","finish talking") in c.map_letter_note() and c._short_task(c._task_summary())!=line.note[int(en)],"after meeting Saturday her conversation supersedes the old lead")
    if not await travel("residential"):return
    await key(KEY_E)
    await settle(.45)
    if not verify(node("AdvanceDialogue")!=null and int(host.modal.get_meta("campaign_page",-1))==page,"one press returns to the saved page"):return
    await key(KEY_ESCAPE)
    await settle(.42)
