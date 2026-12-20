extends "res://tests/dialogue_return_detours.gd"
## Switch languages while a line is open and again between visits.
const SuppliedLines=preload("res://scripts/rebuild/supplied_dialogue.gd")

func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if english else Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/voices/world.json"
    host.preferences.path="user://qa/voices/preferences.json"
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path="user://qa/voices/journey.json"
    for actor:String in host.campaign.ACTORS:
        await repeat_greeting(actor)
    await swap_unsigned_letters()
    if english:
        for visit_number:int in [-1,2,3]:
            await first_close_after_translation(visit_number)
    print("REPEAT_GREETINGS ",checks," checks / ",errors.size()," failures")
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

func repeat_greeting(actor:String)->void:
    var home:="en" if english else "zh"
    var other:="zh" if english else "en"
    host.preferences.set_value("language",home)
    var day:=4 if actor=="lookout" else (1 if actor in ["bookseller","resident"] else 2)
    # The clock is reconstructed from committed work on reload. Choose a
    # real point in the route instead of overriding the visitor's hours.
    var at_step:String=["","grandmother","cat_letter","","solmere"][day]
    if actor in ["FoodTruckGuest","TarotGuest"]:at_step="theo"
    await start_route(at_step,0,day)
    for item:Dictionary in journey.catalog.events:
        if item.id==at_step:break
        if int(item.day)==day and not item.get("optional",false):
            journey.state.events[item.id].step=item.steps.size()
            journey.state.events[item.id].done=true
    var minute:int=journey.progress_minute()
    journey.state.minute=minute
    host.campaign.sync_time()
    if not verify(host.campaign.resident_present(actor) and journey.save(),actor+" available at visit"):return
    var where:String=journey.token()
    var originals:Array=SuppliedLines.ambient_lines(actor,home)
    var line:=""
    var speaker:=""
    var opposite:=""
    var opposite_who:=""
    var idx:=0
    for pass_no:int in 3:
        var locale:=other if pass_no==1 else home
        verify(journey.state.minute==minute and host.campaign.resident_present(actor),actor+" has not left on reload")
        host.preferences.set_value("language",locale)
        if not verify(host._supplied_conversation(actor,true),actor+" greeting opens"):return
        await settle(.48)
        if not verify(node("SpokenLine")!=null,actor+" dialogue is present"):return
        if pass_no==0:
            if not originals.is_empty():
                if not verify(host.modal.get_meta("supplied_actor","")==actor,actor+" uses its ordinary script"):return
                # Choose the last fragment of a long turn, right before Anne replies.
                var which:=2 if actor=="FoodTruckGuest" else 1
                for i:int in originals.size():
                    if originals[i].source_turn==which:idx=i
                for i:int in idx:
                    if not await click(host.modal.advance_name):return
                    await settle(.22)
                verify(node("SpokenLine").get_parsed_text()==originals[idx].text,actor+" reaches the long line")
                var localized:=SuppliedLines.ambient_lines(actor,other)
                var part:=0
                for i:int in idx:
                    if originals[i].source_turn==which:part+=1
                for fragment:Dictionary in localized:
                    if fragment.source_turn!=which:continue
                    opposite=fragment.text
                    opposite_who=fragment.speaker
                    if part==0:break
                    part-=1
            line=node("SpokenLine").get_parsed_text()
            speaker=node("Speaker").text
            host.preferences.set_value("language",other)
            await process_frame
            if opposite.is_empty():
                opposite=node("SpokenLine").get_parsed_text()
                opposite_who=node("Speaker").text
            verify(node("SpokenLine").get_parsed_text()==opposite and node("Speaker").text==opposite_who and not opposite.is_empty() and opposite!=line,actor+" translated fragment")
            host.preferences.set_value("language",home)
            await process_frame
        verify(node("SpokenLine").get_parsed_text()==(opposite if pass_no==1 else line) and node("Speaker").text==(opposite_who if pass_no==1 else speaker),actor+" exact text and speaker "+str(pass_no))
        if not originals.is_empty():
            await shot(actor+"-"+str(pass_no))
            if pass_no==2:
                # The arrow scrolls the rest of a long line before turning.
                # Require real scrolling on the same page, never retry a missed click.
                var spoken:RichTextLabel=node("SpokenLine")
                var bar:=spoken.get_v_scroll_bar()
                while spoken.scroll_active and bar.value<bar.max_value-bar.page-1:
                    var top:=bar.value
                    if not await click(host.modal.advance_name):return
                    if not verify(bar.value>top and host.modal.get_meta("supplied_page")==idx,actor+" finishes reading before advancing"):return
                    print("PAGE_SCROLL ",actor," ",top," -> ",bar.value)
                if not await click(host.modal.advance_name):return
                await settle(.38)
                verify(node("SpokenLine").get_parsed_text()==originals[idx+1].text,actor+" advancing abandons the old fragment")
        if pass_no==1:await click("CloseDialogue")
        else:await key(KEY_ESCAPE)
        await settle(.36)
        if not verify(not is_instance_valid(host.modal) and journey.load_journey() and journey.token()==where,actor+" pause and reload "+str(pass_no)):return
    if not originals.is_empty():
        host._supplied_conversation(actor,true)
        await settle(.45)
        verify(node("SpokenLine")!=null and node("SpokenLine").get_parsed_text()==originals[idx+1].text,actor+" new page survives re-entry")
        if await finish_speech():
            verify(host.campaign.paused_exchange("ambient/"+actor).is_empty(),actor+" finished greeting clears stop")
    print("GREETED ",actor," ",idx)

# Three conversations sharing one task must retain independent positions.
func swap_unsigned_letters()->void:
    var home:="en" if english else "zh"
    var other:="zh" if english else "en"
    await start_route("anonymous",0,5)
    var stopped:Dictionary={}
    for pass_no:int in 3:
        var locale:=other if pass_no==1 else home
        host.preferences.set_value("language",locale)
        for number:int in [[2,1,3],[1,3,2],[3,2,1]][pass_no]:
            var token:="anonymous:"+str(number)
            if not verify(journey.sort_unsigned(number) and journey.load_journey() and journey.token()==token,"select and reload "+token):return
            host.campaign.sync_time()
            await visit(journey.step_place())
            host.campaign.open_current(false,true)
            if not await show_carried_letter():return
            await settle(.5)
            var panel=node("CampaignConversation")
            if not verify(panel!=null,"start the selected letter "+token):return
            var pages:Dictionary=panel.get_node("DialogueSkim").pages
            if pass_no==0:
                if pages[home].size()>1:await key(KEY_PAGEDOWN)
                var current:Dictionary=pages[home][int(panel.get_meta("campaign_page"))]
                var matching:Dictionary={}
                for line:Dictionary in pages[other]:
                    if line.group!=current.group:continue
                    matching=line
                    if line.part>=current.part:break
                if not verify(not matching.is_empty(),"translation for "+token):return
                stopped[token]={home:current,other:matching}
            var expected:Dictionary=stopped[token][locale]
            verify(node("SpokenLine").get_parsed_text()==expected.text and node("Speaker").text==expected.speaker,"independent line "+token+" "+locale)
            if pass_no==2:await shot("unsent-"+str(number))
            if pass_no==1:await click("CloseDialogue")
            else:await key(KEY_ESCAPE)
            await settle(.36)
            if not verify(not is_instance_valid(host.modal) and journey.unsigned_remaining().size()==3,"each cancellation preserves all three letters"):return
    verify(journey.select("dog_gift") and journey.load_journey() and journey.select("anonymous"),"reselect the packet after an ordinary letter")
    verify(journey.unsigned_remaining().size()==3 and journey.token()=="anonymous:1","packet and active sheet survive another task")

# No previous bookmark is present here. The first English line needs two
# pages but can be read on one in Chinese. A first close must save page two.
func first_close_after_translation(revisit:int)->void:
    host.preferences.set_value("language","en")
    var morning:=revisit<0
    var label:="counter-2" if morning else "Rae-"+str(revisit)
    if morning:
        await start_route("returned_mayor",0,2,true)
        journey.state.briefings.clear()
        verify(journey.save(),"save before starting the morning briefing")
        host.campaign.open_desk()
    else:
        await start_route("rae",2,4)
        journey.state.events.rae.done=true
        journey.state.events.rae.step=journey.event("rae").steps.size()
        journey.state.selected="radio"
        journey.state.flags.rae_memories_heard=revisit
        journey.state.minute=1020
        host.core.state.minute=1020
        verify(journey.save(),"save before "+label)
        await visit("lookout")
        host.campaign.intercept_actor("lookout",true)
    await settle(.5)
    var panel=node("CampaignConversation")
    if not verify(panel!=null,"opening "+label):return
    var pages:Dictionary=panel.get_node("DialogueSkim").pages
    if not verify(pages.en.size()>1 and pages.en[1].group==0 and pages.en[1].part==1,label+" opens with a split English line"):return
    await key(KEY_PAGEDOWN)
    var wanted:String=pages.en[1].text
    verify(node("SpokenLine").get_parsed_text()==wanted,label+" second fragment")
    host.preferences.set_value("language","zh")
    await process_frame
    verify(panel.get_meta("campaign_page")==0 and node("SpokenLine").get_parsed_text()==pages.zh[0].text,label+" one Chinese page")
    await key(KEY_ESCAPE)
    await settle(.4)
    if not verify(not is_instance_valid(host.modal) and journey.load_journey(),label+" first close and reload"):return
    host.preferences.set_value("language","en")
    if morning:host.campaign.open_desk()
    else:host.campaign.intercept_actor("lookout",true)
    await settle(.5)
    panel=node("CampaignConversation")
    if not verify(panel!=null,label+" resume in English"):return
    verify(panel.get_meta("campaign_page")==1 and node("SpokenLine").get_parsed_text()==wanted,label+" first language switch keeps the second fragment")
    print("FIRST_STOP ",label," ",panel.get_meta("campaign_page"))
    await shot("first-"+label)
    await key(KEY_ESCAPE)
    await settle(.35)
