extends "res://tests/five_day_playthrough.gd"

const Paper=preload("res://scripts/campaign/campaign_paper.gd")
const CASES={"cat_letter":3,"food_application":0,"old_quarrel":5,"visible":0,"solmere":0,"last_letter":1}

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(1280,720)
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var journey=host.campaign.journey
    var prefix:="user://qa/six-letters/"
    journey.path=prefix+"campaign.json"
    host.core.save_path=prefix+"legacy.json"
    host.core.new_game()
    journey.new_journey()
    host._post_office_room(1)
    var cues:Array[String]=[]
    host.sound.cue_played.connect(func(kind:String,sample:String):
        if kind=="sheet_turn":cues.append(sample))
    for lang:String in ["zh","en"]:
        host.preferences.values.language=lang
        for id:String in CASES:
            var event:Dictionary=journey.event(id)
            for dep in event.get("after",[]):journey.state.events[dep].done=true
            journey.state.selected=id
            journey.state.day=event.day
            var progress:Dictionary=journey.state.events[id]
            progress.done=false
            progress.collected=true
            progress.step=CASES[id]
            var step:Dictionary=event.steps[CASES[id]]
            if step.has("when"):journey.state.flags[step.when.key]=step.when.value
            progress.work[str(CASES[id])]={"answer":{"extracted":true}}
            var paper:=Paper.new()
            host.modal=paper
            host.add_child(paper)
            paper.size=Vector2(1600,900)
            paper.configure(host.campaign,step)
            await process_frame
            var key_name:="pages" if step.kind=="read" else "letter_pages"
            var pages:Array=step[key_name+"_en"] if lang=="en" else step[key_name]
            if key_name=="letter_pages":
                if not verify(node("ReadEnclosedLetter")!=null,lang+id+" opened envelope has its enclosure"):
                    host._close()
                    continue
                await click("ReadEnclosedLetter")
            if key_name=="pages":
                var reading:Dictionary=paper.answer.duplicate(true)
                var prior:Array=step.prior_page_paragraphs[lang]
                paper.answer={"page":prior.size()-1,"seen":range(prior.size())}
                paper._restore_letter_layout(pages)
                verify(paper.answer.seen==range(pages.size()) and paper.answer.page==pages.size()-1,"completed older manuscript "+lang+id)
                paper.answer={"page":0,"seen":[0]}
                paper._restore_letter_layout(pages)
                verify(paper.answer.seen.is_empty() and paper.answer.page==0,"partial older manuscript "+lang+id)
                paper.answer=reading
            var pile=paper.reading_stack
            if not verify(is_instance_valid(pile) and pile.leaves.size()==pages.size(),"one loose sheet per authored page "+lang+id):
                host._close()
                continue
            var original_leaves:Array=pile.leaves.duplicate()
            for i in pages.size():
                verify(pile.documents[i].get_parsed_text()==pages[i] and pile.leaves[i].visible,"separate printed sheet "+lang+id+str(i))
                if i>0:verify(pile.leaves[i].position.distance_to(pile.leaves[i-1].position)>6,"exposed edge "+lang+id+str(i))
            var cue_start:=cues.size()
            pile.turn(-1)
            verify(cues.size()==cue_start,"first edge makes no sound")
            for index in pages.size():
                for frame in 90:
                    if not paper.turning_page:break
                    await process_frame
                var doc:=node("CampaignDocument") as RichTextLabel
                var tag:="%s-%s-%d"%[lang,id,index]
                if not verify(is_instance_valid(doc),"page present "+tag):break
                var writing=Paper.LetterInk.Hand
                var writer:String=Paper.LetterInk.AUTHORS[id]
                verify(doc.get_theme_font("normal_font")==writing.font_for(writer,lang=="en"),"same pen as dialogue "+tag)
                if id=="food_application":
                    verify(doc.get_theme_font("italics_font")==writing.font_for("海鸥",lang=="en"),"gull's interjection "+tag)
                verify(doc.get_parsed_text()==pages[index],"all words on page "+tag)
                verify(doc.get_content_height()<=doc.size.y+1,"ink fits page "+tag+" "+str(doc.get_content_height())+"/"+str(doc.size.y))
                var stock:=doc.get_parent().get_node("Authored_"+str(step.get("open_sheet",step.get("pull_sheet","")))) as Control
                var sheet_height:=Paper.AuthoredMail.stock_bounds(stock).size.y
                var fill:=doc.get_content_height()/sheet_height
                verify(fill>=.55 and fill<=.865,"page density "+tag+" "+str(fill))
                verify(pile.leaves==original_leaves and pile.current==index,"same physical sheets after turning "+tag)
                verify(cues.size()==cue_start+index,"one rustle per actual move "+tag)
                if index==0 or id in ["solmere","food_application","last_letter"]:await shot(tag)
                if index+1<pages.size():await click("PageNext" if key_name=="pages" else "EnclosureNext")
            if pile.turn_motion and pile.turn_motion.is_running():await pile.turn_motion.finished
            var last_count:=cues.size()
            pile.turn(1)
            verify(cues.size()==last_count,"last edge makes no sound")
            if pages.size()>1:
                pile.turn(-1)
                verify(cues.size()==last_count+1 and "paper_" in cues[-1],"returning a sheet plays its recording")
                if pile.turn_motion and pile.turn_motion.is_running():await pile.turn_motion.finished
                pile.turn(1)
            if key_name=="letter_pages":
                await click("EnclosureBack")
                verify(node("ReadEnclosedLetter")!=null and journey.token()==id+":"+str(CASES[id]),"returns to same inspection or edit")
            host._close()
            await process_frame
    for example:String in ["returned_mayor","war_letter"]:
        var event:Dictionary=journey.event(example)
        for dep in event.get("after",[]):journey.state.events[dep].done=true
        var step_index:=3 if example=="returned_mayor" else 1
        var progress:Dictionary=journey.state.events[example]
        journey.state.day=event.day
        journey.state.selected=example
        progress.done=false
        progress.collected=true
        progress.step=step_index
        progress.work[str(step_index)]={"answer":{"extracted":true}}
        var paper:=Paper.new()
        host.modal=paper
        host.add_child(paper)
        paper.size=Vector2(1600,900)
        paper.configure(host.campaign,event.steps[step_index])
        await process_frame
        if example=="returned_mayor":
            verify(node("DogImpression")!=null,"mayor's paw printed on its signed paper")
            await shot("mayor-dog")
        else:
            await settle(.35)
            var active_scan:=node("WarFacsimileScroll")
            if verify(active_scan!=null,"authored English scan is open"):
                var tray:=active_scan.get_parent()
                verify(tray.get_child_count()==7,"all seven original sheets on the desk")
                var before:=cues.size()
                for i in range(1,7):await click("PageNext")
                verify(cues.size()==before+6 and paper.facsimile_page==6,"turning to seventh original plays six rustles")
                verify(active_scan.get_parent()==tray and not active_scan.is_queued_for_deletion(),"first scan still in the same pile")
                await click("PagePrevious")
                verify(paper.facsimile_page==5 and cues.size()==before+7,"turning back an original")
        host._close()
        await process_frame
    FileAccess.open(evidence+"receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":errors}))
    print("SIX_LETTERS ",checks," checks; ",errors.size()," failures")
    # Let the real close path drain the last page rustle before the mixer stops.
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)
