extends "res://tests/five_day_playthrough.gd"

const Direction = preload("res://scripts/campaign/conversation_direction.gd")
const Supply = preload("res://scripts/rebuild/supplied_dialogue.gd")
const Flow = preload("res://scripts/campaign/five_day_campaign.gd")
const PanelScript = preload("res://scripts/rebuild/scene_dialogue.gd")
const Readings = preload("res://tests/spoken_readings_27.gd")
const ReviewStops = ["mayor:1", "offer:1", "xanni:0", "tarot_damage:2", "theo:0", "recipe:3", "blank:2", "anonymous:1", "solmere:1", "solmere:2", "solmere:3", "solmere:4", "solmere:5", "cover_letter:2", "performance:0", "anonymous:3", "maya_fracture:1"]
const FocusLines = [
    "那扇窗边","这首还没听完","周四都在","换个编法","我再跑一趟","她想我了","还在练","想找什么活儿","专挑有她",
    "我等这个消息","我想问问我外婆","专门收","没什么交情","那是几年前","她那时","我们在一起过","留下的东西","早上好啊晓六","那老太婆",
    "stand by that window","this song’s not over yet","she missed me","a few visits","I’ll try again","had our picture","very same tune",
    "a software subscription","late to deliver","barely knew","I’ve waited","I had fun"
]

func compact(s:String)->String:
    return s.replace("\n","").replace(" ","").replace("\t","")

func run()->void:
    var lang:="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    root.unfocusable=true
    root.size=Vector2i(960,540) if lang=="en" else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var source:Dictionary={}
    var archive:=PackedStringArray()
    var catalogue:=Supply.catalog()
    for t:Dictionary in catalogue.records:
        source[t.id]=t
        archive.append(t.id+"|"+t.speaker+"|"+t.text)
    verify("\n".join(archive).sha256_text()==Readings.SOURCE_DIGEST,"supplied speakers and source text unchanged")
    var reviewed:Dictionary={}
    var flow:=Flow.new()
    # Use the viewport scale for pagination, without simulating a town tick.
    flow.process_mode=Node.PROCESS_MODE_DISABLED
    root.add_child(flow)
    var panel:=PanelScript.new()
    panel.locale=lang
    panel.authored_text_enabled=true
    panel.size=Vector2(1600,900)
    root.add_child(panel)
    panel.speaker_portraits=preload("res://scripts/campaign/campaign_art.gd").get_binding("portraits",{}).duplicate()
    panel.configure("Anne","…",[],"courier_source.jpg","")
    await settle(.7)
    var line:=node("SpokenLine") as RichTextLabel
    var days:Dictionary={}
    var linked:=0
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
                verify(Readings.matches(t,source[id]),"spoken reading "+token+" "+id)
                if Readings.READINGS.has(id):reviewed[id]=true
                linked+=1
            Direction.prepare(s,token)
            var subsets:Array=[s.turns]
            if s.has("optional_question"):
                subsets=[s.turns.filter(func(t):return t.get("round_line",false)),s.turns.filter(func(t):return t.get("asked_line",false))]
            if s.has("variants"):subsets.append(s.variants.turns)
            var index:=await render_passages(flow,panel,line,subsets,lang,token)
            total+=index
            var day:=int(event.day)
            days[day]=days.get(day,0)+index
        var visits:Array=event.get("revisits",[])
        if not visits.is_empty():
            var n:=await render_passages(flow,panel,line,visits,lang,event.id+"-return")
            days[int(event.day)]+=n
            total+=n
        for scene:Array in visits:
            for turn:Dictionary in scene:
                if not turn.has("source_id"):continue
                var key:String=turn.source_id
                verify(source.has(key) and Readings.matches(turn,source[key]),"revisit "+key)
                if Readings.READINGS.has(key):reviewed[key]=true
                linked+=1
    var daytime:=0
    for n:int in days.values():daytime+=n
    verify(daytime==total,"each dialogue page is counted once")
    for actor:String in catalogue.ambient:
        var chat:Array=[]
        for row:Dictionary in catalogue.ambient[actor].lines:
            chat.append({"speaker":row.speaker,"speaker_en":row.get("speaker_en",row.speaker),"zh":row.text,"en":row.text_en})
        total+=await render_passages(flow,panel,line,[chat],lang,actor)
    verify(reviewed.size()==Readings.READINGS.size(),"all alternate readings accounted for")
    verify(days.size()==5 and linked>0 and total>0,"all days audited")
    print("ORIGINAL ",lang," pages=",total," by_day=",days," ambient=",total-daytime," linked=",linked," revised=",reviewed.size()," checks=",checks," failures=",errors.size())
    panel.queue_free()
    flow.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)

func render_passages(flow:Flow,panel:PanelScript,line:RichTextLabel,subsets:Array,lang:String,token:String)->int:
    var index:=0
    for turns:Array in subsets:
        var spoken:=""
        for t:Dictionary in turns:spoken+=t[lang]
        var printed:=""
        for page:Dictionary in flow._dialogue_pages(turns,lang):
            index+=1
            panel.set_line_immediately(page.speaker,page.text)
            panel.direct_page(page,null,true)
            await process_frame
            await RenderingServer.frame_post_draw
            var actual:=line.get_parsed_text()
            printed+=actual
            verify(not actual.is_empty() and line.get_content_height()<=line.size.y+1,"full line "+token+" "+str(index)+" "+actual)
            print("PAGE ",token," ",index," ",page.speaker," ",actual.replace("\n"," / "))
            for phrase:String in FocusLines:
                if token in ReviewStops or phrase in actual:
                    await shot(token.replace(":","-")+"-"+str(index))
                    break
        verify(compact(printed)==compact(spoken),"unabridged pages "+token)
    return index
