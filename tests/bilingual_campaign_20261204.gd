extends SceneTree

const Host = preload("res://scripts/rebuild/final_playable.gd")
const Paper = preload("res://scripts/campaign/campaign_paper.gd")
var host:Control
var checks:=0
var failures:=0
var captures:=""
var han:=RegEx.new()

func _initialize()->void:
    if not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):quit(1);return
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):captures=arg.trim_prefix("--qa-out=")
    han.compile("[\\x{3400}-\\x{9fff}]")
    run.call_deferred()

func check(ok:bool,detail:String)->void:
    checks+=1
    if not ok:
        failures+=1
        push_error(detail)

func check_english(text:String,detail:String)->void:
    check(han.search(text)==null and not "No words have been written" in text,detail+": "+text)

func scan_english(node:Node,step:String)->void:
    if node is Control and not node.is_visible_in_tree():return
    if node is Label or node is Button:
        check_english(node.text,step+" "+str(node.name))
    elif node is RichTextLabel:
        check_english(node.get_parsed_text(),step+" "+str(node.name))
    if node is OptionButton:
        for index:int in node.item_count:check_english(node.get_item_text(index),step+" recipient")
    for child:Node in node.get_children():scan_english(child,step)

func accept_prompt() -> void:
    await process_frame
    await process_frame
    var cue := host.modal.get_node_or_null("TalkPrompt") as BaseButton
    check(is_instance_valid(cue), "conversation starts at a speech bubble")
    if cue:cue.pressed.emit()
    await process_frame
    await process_frame

func prepare(event:Dictionary,index:int)->void:
    var journey=host.campaign.journey
    for id:String in journey.state.events:journey.state.events[id].done=true
    journey.state.day=event.day
    journey.state.selected=event.id
    journey.state.events[event.id]={"step":index,"done":false,"work":{},"choices":{}}
    journey.state.flags={}
    var step:Dictionary=event.steps[index]
    # Open the inspection and dialogue with the same prerequisites as the player.
    if event.id=="maya_truth" and index==1:
        journey.state.flags.merge({"maya_letter_permission":true,"maya_letter_read":true})
    if event.id=="radio" and index==3:
        journey.state.events.radio.work["3"]={"radio_tuned":true}
    if step.has("when"):
        journey.state.events[event.id].choices["2"]={"choice":step.when.value}
    if step.has("pull_sheet"):
        # This fixture checks wording on the opened page. The input route tests the draw gesture.
        journey.state.events[event.id].work[str(index)]={"answer":{"extracted":true}}

func check_complete_story(language:String)->bool:
    var solver=load("res://tests/five_day_state_smoke.gd")
    var journey=host.campaign.journey
    journey.path="user://qa/bilingual/story-"+language+".json"
    host.preferences.set_value("language",language)
    check(journey.new_journey(),"fresh "+language+" story")
    var count:=0
    while not journey.state.finished and count<160:
        count+=1
        if journey.day_complete():
            var day:int=journey.state.day
            for index:int in journey.catalog.nights[day-1].objects.size():
                check(journey.inspect_attic(index),"read attic objects before day "+str(day+1))
            check(journey.sleep(),"finish day "+str(day)+" in "+language)
            continue
        if journey.token()=="war_letter:0":
            check(journey.collect_mail("war_letter",["war_letter","cici_forward","blank"]),"pick up the old letter")
            continue
        var step:Dictionary=journey.current_step()
        if step.is_empty():break
        var token:String=journey.token()
        var answer:Dictionary=solver.solve(step,1)
        # Exercise the same prerequisites as the counter before advancing the story.
        if token=="returned_mayor:0":
            check(not journey.submit(token,answer,step.place).is_empty() and journey.token()==token,
                language+" both sides alone cannot file the signed return")
            answer.return_disposition="signed_return"
        if token=="food_application:2":
            check(not journey.submit(token,answer,step.place).is_empty() and journey.token()==token,
                language+" the conversation waits for the missing bag")
            check(journey.remember_fields("food_application",{"stash_recovered":true,"stash_undo":[]}),
                language+" record the bag recovered at the chess stall")
        if token in ["cat_letter:2","old_quarrel:2"] and answer.get("choice") in ["open","edit"]:
            answer.extracted=true
        if step.kind=="write":
            answer.text=host._tr("我想再走一段。","I think I'll walk a little farther.")
        if step.get("handoff_item","")=="bone":
            check(journey.give_bone(token,step.place),"give Nanxing a bone in "+language)
        if token=="radio:3":
            check(journey.remember("radio","radio_tuned",true),language+" record the tuned receiver before Arthur speaks")
        if step.kind=="talk":
            host.campaign._talk(step)
            await accept_prompt()
            var modal=host.modal
            var spoken:=modal.get_node_or_null("SpokenLine") as RichTextLabel
            if not is_instance_valid(spoken):
                check(false,language+" "+token+" expected dialogue, found "+str(modal.name))
                host._close()
                return false
            check(not spoken.get_parsed_text().strip_edges().is_empty(),token+" rendered in "+language)
            if language=="en":scan_english(modal,token)
            await process_frame
            await process_frame
            await process_frame
            host._close()
        var error:String=journey.submit(token,answer,step.place)
        check(error.is_empty(),language+" "+token+": "+error)
        if not error.is_empty():break
    check(journey.state.finished and int(journey.state.day)==5,language+" story reaches the ending")
    print("BILINGUAL_STORY ",language," steps=",count," finished=",journey.state.finished)
    return journey.state.finished and int(journey.state.day)==5

func run()->void:
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    if not captures.is_empty():
        DirAccess.make_dir_recursive_absolute(captures)
        for language:String in ["zh","en"]:
            host.preferences.set_value("language",language)
            await create_timer(.7).timeout
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png(captures.path_join("title-"+language+".png"))
    host.core.new_game()
    host.campaign.journey.path="user://qa/bilingual/campaign.json"
    check(host.campaign.journey.new_journey(),"create isolated journey")
    var spoken_steps:=0
    for event:Dictionary in host.campaign.journey.catalog.events:
        for index:int in event.steps.size():
            var step:Dictionary=event.steps[index]
            if step.kind=="retired":continue
            var id:String="%s:%d"%[event.id,index]
            prepare(event,index)
            if step.kind=="talk":
                spoken_steps+=1
                var variants:Array=[step.turns]
                if step.has("variants"):variants.append(step.variants.turns)
                for lines:Array in variants:
                    for language:String in ["zh","en"]:
                        var pages:Array=host.campaign._dialogue_pages(lines,language)
                        check(not pages.is_empty(),id+" pages in "+language)
                        for page:Dictionary in pages:
                            check(not page.text.strip_edges().is_empty(),id+" has spoken text")
                            if language=="en":check_english(page.speaker+" "+page.text,id)
                host.preferences.set_value("language","zh")
                host.campaign._talk(step)
                await accept_prompt()
                var modal=host.modal
                var spoken:RichTextLabel=modal.get_node("SpokenLine")
                var heard:Array=step.turns
                if not step.get("optional_question",[]).is_empty():
                    heard=heard.filter(func(t):return t.get("round_line",false))
                var details:Array[String]=[]
                heard=host.campaign.journey.mail_turns(heard,details)
                var expected_en:Array=host.campaign._dialogue_pages(heard,"en")
                var original:String=spoken.get_parsed_text()
                host.preferences.set_value("language","en")
                check(host.modal==modal and spoken.get_parsed_text()==expected_en[0].text,id+" changes immediately to English")
                check(modal._choices.is_empty(),id+" has no dialogue options")
                host.preferences.set_value("language","zh")
                check(host.modal==modal and spoken.get_parsed_text()==original,id+" changes immediately back to Chinese")
                await process_frame
                await process_frame
                await process_frame
            elif step.kind!="purchase" and step.get("handoff_item","")!="bone":
                host.preferences.set_value("language","zh")
                if id=="war_letter:1" and not captures.is_empty():
                    host.core.state.location="post_office"
                    host._post_office_room()
                var paper:=Paper.new()
                host.modal=paper
                host.add_child(paper)
                paper.configure(host.campaign,step)
                await process_frame
                host.preferences.set_value("language","en")
                scan_english(paper,id)
                if step.kind=="read":
                    for page:int in range(1,step.pages.size()):
                        paper._page(1)
                        for tick in 180:
                            await process_frame
                            if paper.page==page:break
                        check(paper.page==page,id+" English sheet "+str(page+1))
                        await create_timer(.36).timeout
                        scan_english(paper,id)
                    if id=="war_letter:1" and not captures.is_empty():
                        await create_timer(.45).timeout
                        await RenderingServer.frame_post_draw
                        root.get_texture().get_image().save_png(captures.path_join("eileen-en.png"))
                    host.preferences.set_value("language","zh")
                    var shown=paper.find_child("CampaignDocument",true,false)
                    check(is_instance_valid(shown) and shown.get_parsed_text()==step.pages.back(),id+" stays on the same sheet page in Chinese")
            await process_frame
            host._close()
            await process_frame
    var recipe:Dictionary=host.campaign.journey.event("recipe")
    prepare(recipe,3)
    host.preferences.set_value("language","zh")
    host.campaign._talk(recipe.steps[3])
    await accept_prompt()
    var recipe_dialogue=host.modal
    await create_timer(.35).timeout
    check(recipe_dialogue.get_node("Speaker").text=="咸鱼","the food-truck owner finishes the recipe at her truck")
    check(not recipe.steps[3].turns.is_empty() and recipe.steps[3].turns.all(func(t):return t.speaker=="咸鱼"),"the recipe ending doesn't call the owner of the canned-food stall to the truck")
    var recipe_line:String=recipe_dialogue.get_node("SpokenLine").get_parsed_text()
    host.preferences.set_value("language","en")
    check(recipe_dialogue.get_node("Speaker").text=="Xianyu" and recipe_dialogue.get_node("SpokenLine").get_parsed_text()!=recipe_line,
        "the localized sign-off keeps the same food-truck owner")
    host.preferences.set_value("language","zh")
    check(recipe_dialogue.get_node("SpokenLine").get_parsed_text()==recipe_line,"mid-scene two-way switch restores the line")
    host._close()
    # Leave the campaign and its HUD in a valid state. Use each visitor's hours.
    check(host.campaign.journey.new_journey(),"fresh town for greetings")
    for actor:String in ["BEETMAN","guitarist","TarotGuest","Naonao","Siri","resident","record_clerk","FoodTruckGuest","bookseller","lookout","chef","grocer","community"]:
        host.preferences.set_value("language","zh")
        var town:Dictionary=host.campaign.journey.state
        town.day=4 if actor=="lookout" else (1 if actor in ["resident","bookseller"] else 2)
        town.minute=960 if actor=="lookout" else 735
        host.core.state.minute=town.minute
        for minute in [630,690,810,930,1020]:
            if host.campaign.resident_present(actor):break
            town.minute=minute
            host.core.state.minute=minute
        check(host.campaign.resident_present(actor),actor+" is here during visiting hours")
        check(host._supplied_conversation(actor),actor+" opens a conversation")
        if not is_instance_valid(host.modal):
            check(false,actor+" missing prompt")
            continue
        await accept_prompt()
        var dialogue=host.modal
        var spoken:RichTextLabel=dialogue.get_node("SpokenLine")
        var original:=spoken.get_parsed_text()
        check(original!="……",actor+" has authored text")
        host.preferences.set_value("language","en")
        check(host.modal==dialogue and spoken.get_parsed_text()!=original,actor+" switches the same dialogue window")
        scan_english(dialogue,actor)
        host.preferences.set_value("language","zh")
        check(spoken.get_parsed_text()==original,actor+" switches back on the same page")
        await process_frame
        await process_frame
        await process_frame
        host._close()
    if "--qa-through-story" in OS.get_cmdline_user_args():
        for language:String in ["zh","en"]:
            var completed:Variant=await check_complete_story(language)
            check(completed==true,language+" story runner returned from the ending")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    print("BILINGUAL_CAMPAIGN talks=%d checks=%d failures=%d"%[spoken_steps,checks,failures])
    quit(0 if failures==0 else 1)
