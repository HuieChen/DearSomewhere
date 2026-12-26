extends "res://tests/five_day_playthrough.gd"

const Direction = preload("res://scripts/campaign/conversation_direction.gd")
const Supply = preload("res://scripts/rebuild/supplied_dialogue.gd")
const FocusLines = ["我等这个消息","a software subscription","我想问问我外婆","专门收","没什么交情","那是几年前","她那时","我们在一起过","留下的东西","早上好啊晓六","那老太婆","late to deliver","barely knew","I’ve waited","I had fun"]

func compact(s:String)->String:
    return s.replace("\n","").replace(" ","").replace("\t","")

func run()->void:
    var lang:="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    root.unfocusable=true
    root.size=Vector2i(960,540) if lang=="en" else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var source:Dictionary={}
    for t:Dictionary in Supply.catalog().records:source[t.id]=t
    var flow:=preload("res://scripts/campaign/five_day_campaign.gd").new()
    # Use the viewport scale for pagination, without simulating a town tick.
    flow.process_mode=Node.PROCESS_MODE_DISABLED
    root.add_child(flow)
    var panel:=preload("res://scripts/rebuild/scene_dialogue.gd").new()
    panel.locale=lang
    panel.authored_text_enabled=true
    panel.size=Vector2(1600,900)
    root.add_child(panel)
    panel.speaker_portraits=preload("res://scripts/campaign/campaign_art.gd").get_binding("portraits",{}).duplicate()
    panel.configure("Anne","…",[],"courier_source.jpg","")
    await settle(.7)
    var line:=node("SpokenLine") as RichTextLabel
    var days:Dictionary={}
    var retained:=0
    var total:=0
    var source_data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/five_days.json"))
    for event:Dictionary in source_data.events:
        for i in event.steps.size():
            var s:Dictionary=event.steps[i].duplicate(true)
            if not s.has("turns"):continue
            var token:String=event.id+":"+str(i)
            for t:Dictionary in s.turns:
                var id:String=t.get("source_id","")
                if not source.has(id):continue
                var text:String=source[id].text
                if id=="c23_0818":text=text.replace("（思考）","\n")
                verify(t.zh==text and t.speaker==source[id].speaker,"original voice "+token+" "+id)
                retained+=1
            Direction.prepare(s,token)
            var subsets:Array=[s.turns]
            if s.has("optional_question"):
                subsets=[s.turns.filter(func(t):return t.get("round_line",false)),s.turns.filter(func(t):return t.get("asked_line",false))]
            var index:=0
            for turns:Array in subsets:
                var spoken:=""
                for t:Dictionary in turns:spoken+=t[lang]
                var printed:=""
                for page:Dictionary in flow._dialogue_pages(turns,lang):
                    index+=1
                    total+=1
                    panel.set_line_immediately(page.speaker,page.text)
                    panel.direct_page(page,null,true)
                    await process_frame
                    await RenderingServer.frame_post_draw
                    var actual:=line.get_parsed_text()
                    printed+=actual
                    verify(not actual.is_empty() and line.get_content_height()<=line.size.y+1,"full line "+token+" "+str(index)+" "+actual)
                    print("PAGE ",token," ",index," ",page.speaker," ",actual.replace("\n"," / "))
                    for phrase:String in FocusLines:
                        if phrase in actual:
                            await shot(token.replace(":","-")+"-"+str(index))
                            break
                verify(compact(printed)==compact(spoken),"unabridged pages "+token)
            var day:=int(event.day)
            days[day]=days.get(day,0)+index
    verify(days.size()==5 and retained>0 and total>0,"all days audited")
    print("ORIGINAL ",lang," pages=",total," by_day=",days," matched=",retained," checks=",checks," failures=",errors.size())
    panel.queue_free()
    flow.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
