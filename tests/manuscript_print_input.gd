extends "res://tests/five_day_playthrough.gd"

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var lang:="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language=lang
    host.core.new_game()
    var c=host.campaign
    var journey=c.journey
    journey.path="user://qa/manuscript-print/game.json"
    if not verify(journey.new_journey(),"isolated campaign writable"):quit(1);return
    host._post_office_room(1)
    for id:String in ["old_quarrel","cover_letter"]:
        var event:Dictionary=journey.event(id)
        if id=="cover_letter":
            var author:="Saturday" if lang=="en" else "周晓六"
            var draft:Array=event.steps[1]["draft_en" if lang=="en" else "draft"]
            verify(draft.back()==author,"the application is signed by "+author)
            var cast:=preload("res://scripts/rebuild/supplied_character_art.gd")
            verify(cast.portrait_key(author)=="supplied/zhou_portrait","same speaker portrait on language change")
            verify(preload("res://scripts/rebuild/character_handwriting.gd").identity(author)=="周晓六","both names use the same handwriting")
            for talk:Dictionary in [journey.event("offer").steps[1],journey.event("portfolio").steps[0],event.steps[0],event.steps[2]]:
                var names:Array=c._dialogue_pages(talk.turns,lang).map(func(page):return page.speaker)
                verify(author in names and not "Xiaoliu" in names,"speaker in "+str(talk.title))
        for i:int in event.steps.size():
            if event.steps[i].kind!="strike":continue
            for other:String in journey.state.events:journey.state.events[other].done=true
            journey.state.selected=id
            journey.state.day=event.day
            journey.state.events[id]={"step":i,"done":false,"work":{},"choices":{},"collected":true}
            journey.state.events[id].work[str(i)]={"answer":{"extracted":true}}
            if event.steps[i].has("when"):
                journey.state.events[id].choices["2"]={"choice":event.steps[i].when.value}
            var paper:=preload("res://scripts/campaign/campaign_paper.gd").new()
            host.modal=paper
            c.UI.place(paper,host,Rect2(0,0,1600,900))
            paper.configure(c,event.steps[i])
            await settle(.45)
            for line:Button in paper.find_children("Sentence_*","Button",true,false):
                var writer: String = "周晓六" if id=="cover_letter" else "闹闹"
                if id=="cover_letter":
                    var ink:RichTextLabel=line.wrapped_ink
                    verify(ink.get_theme_font("normal_font")==preload("res://scripts/rebuild/character_handwriting.gd").font_for(writer,lang=="en"),"cover letter retains Saturday’s handwriting")
                    verify(ink.get_content_height()<=ink.size.y,"editable clause fits its printed lines")
                    continue
                verify(line.get_theme_font("font")==preload("res://scripts/rebuild/character_handwriting.gd").font_for(writer,lang=="en"),"the amended sentence stays in its author’s hand")
                var width:=line.get_theme_font("font").get_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,line.get_theme_font_size("font_size")).x
                verify(width<=line.size.x,"the full sentence fits on the paper")
            var sentence:=node("Sentence_0")
            if not verify(is_instance_valid(sentence),"revisable manuscript open"):quit(1);return
            var span:Vector2=sentence.text_span()
            var position:Vector2=sentence.global_position+Vector2(0,sentence.size.y*.5)
            await slide_on_desk(position+Vector2(span.x,0),position+Vector2((span.x+span.y)*.5,0))
            verify(0 not in host.modal.answer.get("strikes",[]),"lifting halfway leaves the original words intact")
            await slide_on_desk(position+Vector2(span.x,0),position+Vector2(span.y,0))
            verify(0 in host.modal.answer.get("strikes",[]),"the submitted stroke crosses the words on the original sheet")
            await slide_on_desk(position+Vector2(span.y,0),position+Vector2(span.x,0))
            verify(0 not in host.modal.answer.get("strikes",[]),"stroking back restores the same words")
            sentence.grab_focus();await key(KEY_ENTER)
            verify(0 in host.modal.answer.get("strikes",[]),"the same edit can be made with the keyboard")
            await shot(id+"-"+lang)
            host._close()
            await settle()
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    print("MANUSCRIPT_PRINT ",checks," / ",errors.size())
    quit(int(not errors.is_empty()))
