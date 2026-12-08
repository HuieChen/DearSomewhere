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
            for index in pages.size():
                for frame in 90:
                    if not paper.turning_page:break
                    await process_frame
                var doc:=node("CampaignDocument") as RichTextLabel
                var tag:="%s-%s-%d"%[lang,id,index]
                if not verify(is_instance_valid(doc),"page present "+tag):break
                verify(doc.get_parsed_text()==pages[index],"all words on page "+tag)
                verify(doc.get_content_height()<=doc.size.y+1,"ink fits page "+tag+" "+str(doc.get_content_height())+"/"+str(doc.size.y))
                var stock:=doc.get_parent().get_node("Authored_"+str(step.pull_sheet)) as Control
                var sheet_height:=Paper.AuthoredMail.stock_bounds(stock).size.y
                var fill:=doc.get_content_height()/sheet_height
                verify(fill>=.55 and fill<=.865,"page density "+tag+" "+str(fill))
                if index==0 or (id=="food_application" and index==pages.size()-1):await shot(tag)
                if index+1<pages.size():await click("PageNext" if key_name=="pages" else "EnclosureNext")
            if key_name=="letter_pages":
                await click("EnclosureBack")
                verify(node("ReadEnclosedLetter")!=null and journey.token()==id+":"+str(CASES[id]),"returns to same inspection or edit")
            host._close()
            await process_frame
    FileAccess.open(evidence+"receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":errors}))
    print("SIX_LETTERS ",checks," checks; ",errors.size()," failures")
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
