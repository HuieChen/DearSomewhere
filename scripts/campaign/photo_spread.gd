extends RefCounted
## The order here is the order on the table, back to front, not an album checklist.
const Chat=preload("res://scripts/campaign/round_conversations.gd")
const Photos=preload("res://scripts/campaign/grandma_photos.gd")
const Print=preload("res://scripts/ui/kept_photo_view.gd")
const BOX=Rect2(45,195,374,387)
const DESK=Rect2(432,61,1127,617)
const PAGE=Vector2(316,261)
# The tall mount next to the window and the landscape frame directly below
# the childhood print. The tiny square above it sits behind the recorder.
const WALL=[Rect2(520,78,119,163),Rect2(413,276,96,72)]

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
    if "young_photo" in pair and "xanni_photo" in pair:
        text=["跟 Xanni 这张，我一眼就认出你了。梳辫子的时候，你看着跟我差不多大。","I knew you right away next to Xanni. With braids, Grandma, you look about my age."]
    elif "young_photo" in pair and "childhood_photo" in pair:
        text=["我还以为一照相就眨眼是我一个人的毛病。","I thought I was the only one who blinked in photos."]
    elif "young_photo" in pair and "last_photo" in pair:
        text=["外婆，这张你抿着嘴，我也看得出你在笑。","You’ve got your lips pressed together in this one, Grandma. I can still tell you’re smiling."]
    elif "young_photo" in pair and "departure_photo" in pair:
        text=["我还以为窗外那一点橘色也是花盆。原来是屋顶。","I thought that bit of orange was another flowerpot. It’s a rooftop."]
    elif "xanni_photo" in pair and "departure_photo" in pair and int(state.events.get("xanni",{}).get("step",0))>0:
        text=["Xanni 说你能站在窗边听完一整张唱片。那得站多久啊？","Xanni said you’d stand by the window for a whole record. How long was that?"]
    elif "food_truck_photo" in pair and "childhood_photo" in pair and Chat.asked(state,"recipe:3"):
        text=["光看你挤柠檬的照片，我都跟着眯了下眼。","I just squinted at a photograph of you squeezing a lemon."]
    elif "xanni_photo" in pair and "theo_photo" in pair and Chat.asked(state,"theo:4"):
        text=["Theo 说，吵完了她请客。等两个人坐下来，她接着吵。","Theo said she’d buy him a drink after an argument. Then she’d sit down and pick up where she left off."]
    elif "xanni_photo" in pair and "theo_photo" in pair and Chat.asked(state,"xanni:0"):
        text=["她坐在最后一排，好看清谁来了。那轮到她上台的时候呢？","She sat in the back row to see who came. I wonder who she looked for when she was on stage."]
    elif "xanni_photo" in pair and "maya_photo" in pair and 1 in state.attic.get("3",[]):
        text=["对上了。Maya 的名字就在周四晚场那一栏。","Thursday, late show. There’s Maya’s name in that very slot."]
    elif "maya_photo" in pair and "departure_photo" in pair and can_compare(state,"maya_photo"):
        text=["我还记得她打听过车票多少钱。印出来的那一份里，连车票也没了。","I remember she’d asked about the fare. Even the train ticket disappeared in print."]
    elif "rae_photo" in pair and "theo_photo" in pair:
        if Chat.asked(state,"rae:2"):
            text=["Rae 说数到三就站好。外婆，你这只手还在打拍子呢。","Rae said you were meant to stand still on three. You’re still keeping time, Grandma."]
        else:
            text=["鼓槌都放下了，这只手怎么还在打拍子呀？","No drumstick, and you’re still keeping time with that hand."]
    elif "rae_photo" in pair and "maya_photo" in pair and int(state.events.get("maya_fracture",{}).get("step",0))>=2:
        text=["那晚有两场。难怪 Maya 把 Rae 的借听单夹在晚场那一页。","Two shows that night. No wonder Maya tucked Rae’s request into the late programme."]
    elif "last_photo" in pair and "rae_photo" in pair:
        if Chat.asked(state,"performance:0"):
            text=["录音里听不到你们跳舞。还好 Rae 教了我那一步。","The dance isn’t on the recording. I’m glad Rae taught me that step."]
        elif int(state.events.get("performance",{}).get("step",0))>0:
            text=["Rae 那份录音留在家里。我们能一人听一份了。","Rae kept her copy at home. Now we can both listen."]
    elif "last_photo" in pair and "childhood_photo" in pair:
        text=["外婆，我有件小事想跟你讲。","Grandma, there’s a little thing I wanted to tell you."]
        if Chat.asked(state,"blank:2"):
            text=["连哪条街在修路，我都想写给你。","I even want to tell you which street they’re digging up."]
    elif "xanni_photo" in pair and "childhood_photo" in pair and 1 in state.attic.get("1",[]):
        text=["我又差点转过去问你，周四到底有什么事。","I nearly turned round again to ask you what was happening on Thursday."]
    return "" if text.is_empty() else text[int(en)]
