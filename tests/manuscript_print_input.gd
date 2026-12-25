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
            for other:String in journey.state.events:
                journey.state.events[other].done=true
                journey.state.events[other].step=journey.event(other).steps.size()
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
            await shot(id+"-full")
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
            if id=="old_quarrel":
                await inspect_redaction(paper,lang)
            else:
                verify(sentence.wrapped_ink.text.begins_with("[s]") and not sentence.wrapped_ink.get_parsed_text().is_empty(),"the application remains legible")
                verify(node("ManuscriptPen")==null,"no black-out pen on the application")
            await shot(id+"-"+lang)
            host._close()
            await settle()
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    print("MANUSCRIPT_PRINT ",checks," / ",errors.size())
    quit(int(not errors.is_empty()))

func inspect_redaction(paper:Control,language:String)->void:
    var pen:=node("ManuscriptPen")
    if not verify(pen!=null and is_instance_valid(pen.face),"the letter office quill is on the desk"):return
    var row:=node("Sentence_0")
    verify(row.marked and row.text=="" and row.original_words!=row.accessibility_name and row.tooltip_text=="","nothing legible or spoken under the first band")
    if DisplayServer.get_name()!="headless":
        await RenderingServer.frame_post_draw
        var pixels:=root.get_texture().get_image()
        var scale_to_window:=Vector2(pixels.get_size())/Vector2(1600,900)
        var band:Vector2=row.text_span()
        var opaque:=true
        for dx in range(7):
            for dy in [-6.0,0.0,6.0]:
                var probe:Vector2=row.global_position+Vector2(lerpf(band.x,band.y,.1+dx*.13),row.size.y*.5+dy)
                var sample:=pixels.get_pixelv(Vector2i(probe*scale_to_window))
                if sample.v>.32:
                    if opaque: print("unexpected ink colour ",probe," ",sample)
                    opaque=false
        verify(opaque,"the entire ink band is dark above and below the baseline")
    verify(not pen.get_global_rect().intersects(node("ReadEnclosedLetter").get_global_rect()),"pen clears Read")
    verify(pen.size.x>=280,"the quill is long enough to pick up at desk scale")
    verify(not pen.get_global_rect().intersects(node("LoupeDock").get_global_rect()),"pen clears lens")
    await click("Sentence_0")
    verify(not row.marked and row.text==row.original_words,"tap restores the exact original")
    verify(paper.finish_button.disabled,"Xanni will only see an edit if a mark remains")
    var width:Vector2=row.text_span()
    var start:Vector2=row.global_position+Vector2(0,row.size.y*.5)
    await slide_on_desk(start+Vector2(width.y,0),start+Vector2(width.x,0))
    verify(row.marked and row.text.is_empty(),"right-to-left contact blacks out a fresh sentence")
    await slide_on_desk(start+Vector2(width.x,0),start+Vector2(width.y,0))
    verify(not row.marked,"left-to-right can also restore")
    await click("ManuscriptPen")
    verify(pen.held,"lift the pen")
    await click("Sentence_0")
    verify(row.marked and not pen.held,"put the nib on a line and return the pen")
    await slide_on_desk(pen.get_global_rect().get_center(),node("Sentence_2").get_global_rect().get_center())
    verify(node("Sentence_2").marked and not pen.held,"a direct drag from the pen also works")
    var disk:=preload("res://scripts/campaign/five_day_state.gd").new()
    disk.path=host.campaign.journey.path
    verify(disk.load_journey(),"re-open saved manuscript from disk")
    var saved:Array=disk.work("old_quarrel").get("answer",{}).get("strikes",[])
    verify(saved.size()==2 and int(saved[0])==0 and int(saved[1])==2,"only the committed line numbers survive")
    await shot("blackout")
    await click("ReadEnclosedLetter")
    var alt:="zh" if language=="en" else "en"
    for locale:String in [language,alt]:
        host.preferences.values.language=locale
        paper.refresh_language()
        await settle()
        var printed:=""
        var bars:=0
        for label:RichTextLabel in paper.reading_stack.documents:
            bars+=label.text.count("[fgcolor=#201d1b]")
            printed+=label.get_parsed_text()
        var words:Array=paper._labels("sentences")
        verify(bars>=2 and not printed.contains(words[0]) and not printed.contains(words[2]),"both leaves have no readable removed words in "+locale)
        verify(printed.contains(words[1]),"the unmarked sentence is still intact in "+locale)
        verify(printed.find("\ue000")==-1,"no unexpanded placeholder")
    await click("EnclosureBack")
    verify(node("Sentence_0").text=="" and node("Sentence_2").text=="","language refresh keeps both bands")
    host.preferences.values.language=language
    paper.refresh_language()
    await settle()
    await click("Sentence_2")
    verify(not node("Sentence_2").marked and node("Sentence_0").marked,"restore just one sentence after reopening")
    await click("Sentence_0")
    for line in [3,0,1,2]:
        await click("Sentence_"+str(line))
        if line not in [3,2]:continue
        var expected:Array=[3] if line==3 else [3,0,1,2]
        verify(disk.load_journey(),"read fresh marks")
        var reopened:Dictionary=disk.work("old_quarrel").answer
        verify(reopened.strikes.map(func(v):return int(v))==expected,"only chosen bands survive "+str(expected))
        verify(disk.validate(disk.current_step(),reopened)=="","valid marks "+str(expected))
        for n in 4:
            verify(node("Sentence_"+str(n)).marked==(n in expected),"visible mark "+str(n))
