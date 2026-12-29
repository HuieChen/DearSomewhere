extends RefCounted
## The order here is the order on the table, back to front, not an album checklist.
const Chat=preload("res://scripts/campaign/round_conversations.gd")
const Photos=preload("res://scripts/campaign/grandma_photos.gd")
const Print=preload("res://scripts/ui/kept_photo_view.gd")
const BOX=Rect2(45,195,374,387)
const DESK=Rect2(432,61,1127,617)
const PAGE=Vector2(316,261)
const WALL=[Rect2(520,78,119,163),Rect2(461,90,38,50)]

static func layout(state:Dictionary)->Array:
    var queue:=Photos.owned(state)
    var result:=[]
    var saved:Variant=state.get("loft_spread",[])
    if saved is Array:
        for row in saved:
            if not row is Dictionary or row.get("id","") not in queue:continue
            if not (row.get("x") is float or row.get("x") is int):continue
            if not (row.get("y") is float or row.get("y") is int):continue
            queue.erase(row.id)
            result.append({"id":row.id,"box":bool(row.get("box",true)),"back":bool(row.get("back",false)),
                "r":clampi(int(row.get("r",0)),-3,3),"x":clampf(row.x,DESK.position.x,DESK.end.x),"y":clampf(row.y,DESK.position.y,DESK.end.y)})
    # Prints actually handed to Anne since the last visit go on top.
    for id in queue:
        result.append({"id":id,"box":true,"back":false,"r":0,"x":0,"y":0})
    return result

static func arrange_on_wall(room:Control,state:Dictionary)->Control:
    var old:=room.get_node_or_null("PrintsAboveBed")
    if old:
        room.remove_child(old)
        old.queue_free()
    if not state.has("loft_spread"):return null
    var layer:=Control.new()
    layer.name="PrintsAboveBed"
    layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
    room.add_child(layer)
    var entries:=layout(state)
    entries.reverse()
    var n:=0
    for row in entries:
        if row.box or row.back or row.id=="childhood_photo":continue
        var frame:Rect2=WALL[n]
        var image:=Print.place(layer,row.id,frame)
        image.mouse_filter=Control.MOUSE_FILTER_IGNORE
        image.pivot_offset=image.size*.5
        image.rotation=row.r*.032
        n+=1
        if n==WALL.size():break
    return layer

static func can_compare(state:Dictionary,id:String)->bool:
    return id=="maya_photo" and int(state.events.get("maya_truth",{}).get("step",0))>=2 and state.flags.get("maya_letter_read",false)

static func remember(state:Dictionary,a:Dictionary,b:Dictionary,en:bool)->String:
    # Only recall words Anne has actually heard. Don't explain the ending.
    var pair:=[a.id,b.id]
    var text:=[]
    if a.get("back",false) or b.get("back",false):return ""
    if "young_photo" in pair and "childhood_photo" in pair:
        text=["明明知道你那会儿还不认识我。我还是先在照片里找了找自己。","I know you hadn’t met me yet. I still looked for myself in the photo."]
    elif "young_photo" in pair and "last_photo" in pair:
        text=["是这边的嘴角。每次你要笑，总是这一边先动。","That corner of your mouth. It always went up first, just before you smiled."]
    elif "young_photo" in pair and "departure_photo" in pair:
        text=["两扇窗。这张她看着镜头，那张她看着窗外。","Two windows. In one she’s looking at the camera. In the other she’s looking out."]
    elif "xanni_photo" in pair and "departure_photo" in pair:
        text=["Xanni 说她听唱片的时候就站在窗边。坐下倒是很少。","Xanni said she used to stand by the window for a whole record."]
    elif "food_truck_photo" in pair and "rae_photo" in pair and Chat.asked(state,"recipe:3"):
        text=["我知道那只手下一秒要干什么了。闭眼。","I know what that hand’s about to do. Eyes shut."]
    elif "food_truck_photo" in pair and "childhood_photo" in pair:
        text=["原来是柠檬。她揉我头发的时候，我还以为是洗手的肥皂。","Lemon. All those times she ruffled my hair, I thought it was her soap."]
    elif "departure_photo" in pair and "childhood_photo" in pair:
        text=["外婆，那扇窗外面有什么？我小时候光顾着问后来呢，后来呢。","What was outside that window, Grandma? All I ever asked was, ‘And then? And then?’"]
    elif "xanni_photo" in pair and "theo_photo" in pair and Chat.asked(state,"theo:4"):
        text=["Theo 说，吵完了她请客。等两个人坐下来，她接着吵。","Theo said she’d buy him a drink after an argument. Then she’d sit down and pick up where she left off."]
    elif "xanni_photo" in pair and "theo_photo" in pair and Chat.asked(state,"xanni:0"):
        text=["她坐在最后一排，好看清谁来了。那轮到她上台的时候呢？","She sat in the back row to see who came. I wonder who she looked for when she was on stage."]
    elif "theo_photo" in pair and "childhood_photo" in pair:
        text=["敲碗的时候你倒嫌我吵。","And you used to tell me off for drumming on my bowl."]
    elif "xanni_photo" in pair and "maya_photo" in pair and 1 in state.attic.get("3",[]):
        text=["照片背面的章，节目单上 Maya 的名字。都是周四晚场。","The stamp on the print. Maya’s name on the programme. Both for the late show on Thursday."]
    elif "maya_photo" in pair and "departure_photo" in pair and can_compare(state,"maya_photo"):
        text=["我还记得她打听过车票多少钱。印出来的那一份里，连车票也没了。","I remember she’d asked about the fare. Even the train ticket disappeared in print."]
    elif "rae_photo" in pair and "theo_photo" in pair:
        text=["这两张得挨着放。你看，鼓槌拿掉了，胳膊还举得老高。","I like these two together. Even without the drumstick her arm’s still up in the air."]
    elif "rae_photo" in pair and "maya_photo" in pair:
        text=["那晚演了两场。还好 Maya 在晚场那一页夹了借听单。","Two shows that night. Good thing Maya kept Rae’s request tucked inside the late programme."]
    elif "last_photo" in pair and "rae_photo" in pair:
        if Chat.asked(state,"performance:0"):
            text=["刚才 Rae 把手递给我的时候，我差点就喊了声外婆。","When Rae held out her hand just now, I nearly said ‘Grandma’."]
        else:
            text=["Rae 那里也有一份。想听的时候，她不用来找我借。","Rae has her own copy. She won’t have to borrow mine when she wants to listen."]
    elif "last_photo" in pair and "childhood_photo" in pair:
        text=["外婆，我有件小事想跟你讲。","Grandma, there’s a little thing I wanted to tell you."]
        if Chat.asked(state,"blank:2"):
            text=["我想好写什么了。先写修路的事。","I know where to start. The roadworks."]
    elif "xanni_photo" in pair and "childhood_photo" in pair and 1 in state.attic.get("1",[]):
        text=["我又差点转过去问你，周四到底有什么事。","I nearly turned round again to ask you what was happening on Thursday."]
    return "" if text.is_empty() else text[int(en)]
