extends "res://tests/dialogue_return_matrix.gd"
## Reconstruct each page's span from the original bilingual manuscript.
## This expectation must not depend on the runtime's speaker groups or page tags.
var passages:=0
var page_count:=0
var cross_turns:=0
var old_mismatch:=0

func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/turns/world.json"
    host.preferences.path="user://qa/turns/preferences.json"
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path="user://qa/turns/campaign.json"
    root.mode=Window.MODE_WINDOWED
    root.size=Vector2i(960,540) if "--small" in OS.get_cmdline_user_args() else Vector2i(1600,900)
    await process_frame
    journey.new_journey()
    for day:int in range(1,6):
        journey.state.day=day
        if day>1:audit("morning "+str(day),host.campaign._morning_words(day))
        audit("counter "+str(day),host.campaign._counter_reply(day))
    for event:Dictionary in journey.catalog.events:
        for memory:Array in event.get("revisits",[]):audit(event.id+" revisit",memory)
        for n:int in event.steps.size():
            var step:Dictionary=event.steps[n].duplicate(true)
            if step.kind!="talk":continue
            var token:String=event.id+":"+str(n)
            preload("res://scripts/campaign/conversation_direction.gd").prepare(step,token)
            var turns:Array=step.turns.duplicate()
            if step.has("optional_question"):
                audit(token+" reply",turns.filter(func(t:Dictionary):return t.get("asked_line",false)))
                turns=turns.filter(func(t:Dictionary):return t.get("round_line",false))
            host.campaign._add_round_line(turns,token)
            audit(token,turns)
            if step.has("variants"):
                var alternate:Array=step.variants.turns.duplicate()
                host.campaign._add_round_line(alternate,token)
                audit(token+" variant",alternate)
    verify(cross_turns>0 and old_mismatch>0,"exercised differing translations and shared page boundaries")
    for language:String in ["zh","en"]:
        en_locale=language
        english=language=="en"
        host.preferences.set_value("language",language)
        await check_scene(journey.event("maya_fracture"),1,false,-1,false,"bent corner" if english else "折角那份")
        if errors.is_empty():
            var visit_row:Dictionary=rows.back()
            var guide:="Shop guide" if english else "书店导览"
            verify(node("GuideTitle").text==guide and node("ShopGuide").tooltip_text==guide,"guide follows the active language")
            verify(node("BookshopLeft").tooltip_text==("Left shelves" if english else "左侧书架"),"bookshelf label switches with the guide")
            verify(node("BookshopPress").accessibility_name==("Local books" if english else "小镇印本"),"local books follow the active language")
            verify("bent corner" in visit_row.return_en.text and "折角那份" in visit_row.return_zh.text,"Maya keeps the folded copy across a reload")
    print("SOURCE_TURNS ",root.size," ",passages," exchanges ",page_count," pages ",cross_turns," shared ",old_mismatch," corrected ",checks," checks ",errors.size()," failures")
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

func compact(text:String)->String:
    return text.replace(" ","").replace("\n","").replace("\t","").replace("\r","")

func spans(turns:Array,pages:Array,language:String,label:String)->Array:
    var raw:=""
    var ids:Array[int]=[]
    for i:int in turns.size():
        var line:=compact(turns[i][language])
        raw+=line
        for k in line.length():ids.append(i)
    var found:Array=[]
    var offset:=0
    for page:Dictionary in pages:
        var text:=compact(page.text)
        if not verify(not text.is_empty() and raw.substr(offset,text.length())==text,"complete text "+label+" "+language):return []
        var start:int=ids[offset]
        offset+=text.length()
        var finish:int=ids[offset-1]
        found.append(range(start,finish+1))
        if start!=finish:cross_turns+=1
    verify(offset==raw.length(),"no omitted ending "+label)
    return found

func audit(label:String,turns:Array)->void:
    if turns.is_empty():return
    passages+=1
    var c=host.campaign
    var pages:Dictionary={}
    var indices:Dictionary={}
    for lang:String in ["zh","en"]:
        pages[lang]=c._dialogue_pages(turns,lang)
        indices[lang]=spans(turns,pages[lang],lang,label)
        if indices[lang].is_empty():return
    for lang:String in ["zh","en"]:
        var other:="en" if lang=="zh" else "zh"
        for i:int in pages[lang].size():
            var row:Dictionary=pages[lang][i]
            var source:int=indices[lang][i][0]
            var part:=0
            for prev:int in i:
                if source in indices[lang][prev]:part+=1
            var candidates:Array[int]=[]
            for j:int in indices[other].size():
                if source in indices[other][j]:candidates.append(j)
            if not verify(not candidates.is_empty(),label+" translated source exists"):continue
            var target:int=candidates[mini(part,candidates.size()-1)]
            var mark:Dictionary=c._speech_anchor(row)
            var legacy:={"line":row.line_id,"group":row.group,"part":row.part}
            verify(c._speech_index(pages[lang],legacy)==i,label+" old save keeps its page")
            verify(c._speech_index(pages[lang],mark)==i,label+" exact return "+lang)
            verify(c._speech_index(pages[other],mark)==target,label+" authored turn "+lang+" "+str(i))
            var previous:int=c._speech_index(pages[other],legacy)
            if previous!=target:
                old_mismatch+=1
                print("RELOCATED ",label," ",lang," ",i+1," -> ",other," ",target+1," (was ",previous+1,")")
            page_count+=1
