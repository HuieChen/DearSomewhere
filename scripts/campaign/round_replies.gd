extends RefCounted
## Delivery conversations read a private copy of the step. Nothing here changes
## the manuscript, scores a guess, or gives Anne knowledge from another slot.

static func _words(line:Dictionary,zh:String,en:String)->void:
    line.zh=zh
    line.en=en

static func last_stop(choices:Dictionary)->Array:
    # The older format never recorded the order. Give those players a true
    # shared memory without inventing a final stop or assuming they heard a clue.
    for id:String in ["1","2","3"]:
        var receipt:Dictionary=choices.get(id,{})
        if not receipt.get("last_stop",false) or not receipt.get("heard",false):continue
        match id:
            "1":return ["最后一封交给了宇星晴。站在观景台上，忽然觉得包轻了。","Yu Xingqing took the last one. Up on the lookout, my bag suddenly felt lighter."]
            "2":return ["最后一封送到了餐车。咸鱼的柜台底下，给晚来的人留着一份饭。","The last one went to Xianyu. Under the counter was a meal for whoever came late."]
            "3":return ["最后一封交给了夏透明。我记住了那块蓝布。","Xia Touming took the last one. I’ll remember that blue cloth."]
    return ["三封都送到了。望远镜、留给晚来的那份饭，还有那块蓝布。","All three delivered. A telescope, a meal set aside and a blue cloth."]

static func adapt(step:Dictionary,token:String,journey)->void:
    var events:Dictionary=journey.state.events
    var turns:Array=step.turns
    match token:
        "offer:1":
            # Cici saw a dropped pen. Only Maya saw the drawing.
            var heard:Array=events.offer.work.get("1",{}).get("heard_referrals",[])
            for line:Dictionary in turns:
                if line.get("recalls_mail")!="offer":continue
                if "Maya" in heard:
                    line.erase("recalls_mail")
                    _words(line,"Maya 说有人在试笔纸上画了一排小鸭子。也是你？",
                        "Maya told me about a row of ducklings on her pen tester. Yours?")
                    turns.insert(turns.find(line)+1,{"speaker":"周晓六","round_line":true,"line_id":"offer/ducks",
                        "zh":"嗯。画完第一只，总觉得它自己排队怪可怜的。","en":"Yes. The first one looked lonely standing in line all by itself."})
                else:
                    _words(line,"cici 说你等餐时掉了支笔。我一看见你鞋上的小黄鸭就认出来了。",
                        "Cici told me you dropped a pen at lunch. The ducks on your shoes gave you away.")
                break
        "anonymous:1":
            # Do not ask Anne to check envelopes that were already delivered.
            if events.anonymous.choices.has("2") and events.anonymous.choices.has("3"):
                for line:Dictionary in turns:
                    if line.line_id=="anonymous:1/2":
                        _words(line,"望远镜说的是我。那天我在旁边笑，Rae 说回头能剪掉。这封我收啦。",
                            "The telescope? That’s me. I was laughing right next to the mic. Rae said she could cut it out. I’ll take the letter.")
            else:
                for line:Dictionary in turns:
                    if line.line_id=="anonymous:1/2":line.en="The telescope? That’s me. I’ll take this one. Better check the others, too."
            # A stranded agreement without an intervening question.
            step.turns=turns.filter(func(line:Dictionary):return line.line_id!="c16_0462")
        "anonymous:3":
            if step.place=="tarot_shop":
                _words(turns.front(),"蓝布在这儿呢。只有周三下午我才把它带去社区中心。",
                    "Here’s the blue cloth. I only take it to the community center on Wednesday afternoons.")
            if not journey.heard_mail_detail("anonymous") and events.anonymous.choices.get("2",{}).get("heard",false) and events.anonymous.choices.get("0",{}).has("first"):
                turns[1].erase("recalls_mail")
                _words(turns[1],"咸鱼说，你用它一裹，桌上的牌一张也没落下。","Xianyu said you wrapped every last card in it.")
                _words(turns.back(),"今天多裹一封信。你看，刚好。","One more thing to wrap up today. See? Your letter fits.")
            elif not journey.heard_mail_detail("anonymous"):
                _words(turns.back(),"信给我吧。刚好拿这只茶杯压个角。","I’ll take it. My cup can hold this corner down.")
            else:
                _words(turns[1],"咸鱼给你留的那杯茶，一点糖都没放。","Xianyu saved you a cup of tea. Not a grain of sugar in it.")
        "old_quarrel:7":
            # The existing ink variant still takes precedence for an edited letter.
            match journey.state.flags.get("quarrel_route",""):
                "contact":
                    if events.old_quarrel.choices.get("3",{}).get("heard",false):
                        turns.push_front({"speaker":"Anne","line_id":"quarrel/asked",
                            "zh":"闹闹让我交给你。她还在想，你记不记得那天。","en":"Naonao asked me to bring this. She wondered if you still remembered that day."})
                "hold":
                    if events.old_quarrel.choices.get("4",{}).get("choice")=="resume":
                        turns.push_front({"speaker":"Anne","line_id":"quarrel/held",
                            "zh":"在邮局搁了一阵。今天总算带来了。","en":"I put this aside at the post office for a while. Here it is at last."})
        "dog_gift:0":
            if events.returned_mayor.done and journey.state.flags.get("mayor_reply")=="decline":
                _words(turns.front(),"你问邻镇还有什么活动，他们寄了张野餐会的请帖来。南星想给那边的朋友寄点东西。",
                    "You asked what else was on. They sent an invitation to a picnic! Star South wants to send a parcel to a friend there.")
        "dog_gift:4":
            match events.dog_gift.choices.get("1",{}).get("choice"):
                "desk":_words(turns.front(),"选了办公桌那张呀。正好，南星的寄件号我也记在这张桌上。","The desk photo! I’ll write down his tracking number at that very desk.")
                "garden":_words(turns.front(),"院子那张呀。拍完它就跑了，我追了半个院子。来，寄件号给我吧。","The garden one! He bolted right after that shot. I chased him halfway across the yard. Let me jot down the tracking number.")
        "performance:0":
            if not events.anonymous.choices.get("1",{}).get("heard",false):
                step.optional_question=["风声也录进去了？","Did you catch the wind?"]
                for line:Dictionary in turns:
                    if not line.get("asked_line",false):continue
                    if line.speaker=="Anne":
                        _words(line,"那天的风也录进去了？","Did the wind make it onto the tape, too?")
                    else:
                        _words(line,"嗯。她听完说，这一段，海也得署名。","Mm. She listened back and said the sea deserved a credit on this one.")

# Optional second question. The first witness has to have finished speaking.
# The envelope still carries exactly the original direction, in either order.
const SECOND_QUESTIONS:={
    "offer:1":{
        "咸鱼":["Maya","鸭子也在车上？","Any ducks on it?",
            "Maya 说她爱画小鸭子。那辆车上也有吗？","Maya saw her draw ducklings. Any on the truck?",
            "有，坐我那把椅子上。倒是我，站在外头排队。","One in my chair. She drew me outside, waiting in line."],
        "Maya":["咸鱼","她还画过餐车？","And the truck?",
            "咸鱼说，她给餐车画了四个轮子。","Xianyu said she put four wheels on the food truck.",
            "画过。那张小票太窄，车头画在正面，车尾在背面。","Yes. The receipt was so narrow she put the cab on one side and the back of the truck on the other."]},
    "cat_letter:1":{
        "冥冥":["咸鱼","两只碗挨着吗？","Side by side?",
            "咸鱼说两家门口都摆着碗。挨着放的？","Xianyu saw two bowls. Are they side by side?",
            "隔了一级台阶。上头那只缺个口，孩子拿贝壳补的。","A step apart. One of the kids patched a chip in the top one with a shell."],
        "咸鱼":["冥冥","谁给你开门？","Who lets you in?",
            "冥冥说那几个孩子认得每只猫。你去送饭，谁给你开门？","Mingming says the kids know every cat. Who lets you in at lunchtime?",
            "个子最小的那个。开一条缝，先伸两只手出来拦。","The littlest one. Opens the door a crack and sticks both arms out to block the gap."]},
    "old_quarrel:1":{
        "Xanni":["Maya","擦了两回？","Twice?",
            "Maya 那张节目单上，铅笔字擦了两回。","Maya’s copy was rubbed out twice.",
            "第二回是我。把她的名字擦掉了，才想起来，错的是我那一行。","The second time was me. I rubbed her name out, then realised it was my line that was wrong."],
        "Maya":["Xanni","谁先换的？","Who went first?",
            "Xanni 说，她们到现在还在争谁先提的。","Xanni says they still argue over whose idea it was.",
            "我只记得开场报幕的时候，两个人一起走上去了。","All I remember is the announcer calling the first name. They both walked out."]},
    "music_home:2":{
        "咸鱼":["cici","面包袋呢？","The bread bag?",
            "cici 说 Siri 听见怪兽叫，把面包袋都扔了。袋子呢？","Cici said Siri dropped the bread bag at the first roar. Where did it go?",
            "我捡的。里头就半块面包，还夹着一张写了“明早”的纸。","I picked it up. Half a roll left, with a little note tucked inside. “Breakfast.”"],
        "cici":["咸鱼","隔多远听见的？","How far did it carry?",
            "咸鱼在餐车都听见 Siri 学怪兽了。","Xianyu heard Siri’s roar all the way over at the truck.",
            "那我得去问问隔壁。刚刚有人来借梯子，说屋顶上有东西。","I’d better go next door. They just borrowed a ladder to see what was on the roof."]}
}

static func connect_clues(reply:Dictionary,journey)->void:
    var token:String=reply.referral_token
    var person:String=reply.speaker
    var pair:Array=SECOND_QUESTIONS.get(token,{}).get(person,[])
    if token=="anonymous:3" and person=="cici":
        var receipts:Dictionary=journey.state.events.anonymous.choices
        if not receipts.get("2",{}).get("heard",false) or not receipts.get("0",{}).has("first"):return
        pair=["","蓝布怎么收？","How does she pack up?",
            "咸鱼说，她把牌裹进蓝布里，一张都不会落下。","Xianyu said she wraps every card in that cloth.",
            "四个角对着打结。上回她教我包饭盒，我到中午也没解开。","She knots the opposite corners. She showed me how to wrap my lunch. Come noon, I couldn’t get it open."]
    else:
        if pair.is_empty():return
        var heard:Array=journey.work(token.get_slice(":",0)).get("heard_referrals",[])
        if pair[0] not in heard or person in heard:return
    reply.optional_question=[pair[1],pair[2]]
    reply.turns[0].round_line=true
    reply.turns.append({"speaker":"Anne","asked_line":true,"zh":pair[3],"en":pair[4]})
    reply.turns.append({"speaker":person,"asked_line":true,"zh":pair[5],"en":pair[6]})

# Closed loops, one per witness. Only a completed handoff AND a conversation
# with this particular neighbour can unlock their answer. Keys name the first
# inquiry, not the later step where somebody finally takes the letter.
const THANKS:={
    "offer:1":{
        "Maya":["试笔纸上又多了只小鸭子。","Another duckling on the pen tester.",
            "还排得下吗？","Is there room?",
            "我把两张纸拼起来了。","I taped two sheets together."],
        "咸鱼":["画餐车那姑娘，找着了？","Did you find the girl who drew my truck?",
            "找着了。四个轮子还嫌少？","I did. Aren’t four wheels enough?",
            "四个轮子够了。能不能添个刹车？","Four wheels are plenty. Could I get a brake?"]},
    "cat_letter:1":{
        "冥冥":["海阶的孩子认得那根毛吗？","Did the kids at Sea Steps recognise the fur?",
            "认得。连豆包几点来蹭饭都知道。","Yes. They even knew when Doubao comes over for a bite.",
            "三点吧？我去送菜，刚好赶上它吃第二顿。","Three o’clock? I deliver the vegetables just in time for the second helping."],
        "咸鱼":["海阶那两只碗，认对了？","Were those the right two bowls?",
            "认对了。豆包两头吃。","Yes. Doubao eats at both houses.",
            "明天我只按一次门铃，看看能来几个。","Tomorrow I’ll ring just one bell and see how many come running."]},
    "war_letter:2":{"cici":["树下那位还记得旧门牌吗？","Did the man under the tree remember the old number?",
        "信是给他本人的。","The letter was for him.",
        "那我这张新旧门牌对照表，得请他再校一遍。","I’ll get him to check my list of new numbers again."]},
    "cici_forward:2":{"咸鱼":["河西路那封，到了？","Did the Hexi Road letter get there?",
        "嗯。你说的那只狗也在。","Yes. The dog you mentioned was there, too.",
        "我就知道。上次我没带纸袋，它都没认出我。","I knew it. Last time I went without a paper bag he didn’t recognise me."]},
    "anonymous:2":{"冥冥":["柜台底下那盒饭还在吧？","Was the meal still under the counter?",
        "在，信也送着了。","It was. And the letter found its way.",
        "好。我下回收筐也从另一头伸手。","Good. I’ll keep reaching in from the other side for my crates."]},
    "old_quarrel:1":{"Maya":["节目单上那两个人，找到了？","Did you find both names on the programme?",
        "找到了。信也送到了。","Yes. I delivered the letter, too.",
        "我把两张节目单都留下了。各有各的出场顺序。","I kept both programmes. A different running order on each."]},
    "visible:1":{"Xanni":["那张报名表交上了？","Did you get the entry form in?",
        "交给 cici 了。","Cici took it.",
        "那我给橱窗空一块。贴节目单。","I’ll save a spot in the window for the programme."]},
    "music_home:2":{"cici":["Siri 硬说我学得不像。差哪儿了？","Siri says my roar sounds all wrong. What am I missing?",
        "中间还得歇口气。","You need a breath in the middle.",
        "怪不得。南星，咱们再试一回！","That explains it. Star South, let’s try again!"],
        "咸鱼":["那声怪兽叫追到树下了？","Did you follow that roar to the tree?",
        "嗯。Siri 收到卡了。","Yes. Siri got the card.",
        "这下好了。明早我一掀锅盖，它准得吼一声。","Good. Tomorrow I’ll lift the lid and get a roar for my trouble."]}
}

static func visit(campaign:Node,id:String)->Array:
    var speaker:String=campaign.ACTORS.get(id,"")
    var journey=campaign.journey
    var news:Dictionary=journey.state.get("heard_town_news",{})
    for token:String in THANKS:
        if not THANKS[token].has(speaker):continue
        var event:Dictionary=journey.state.events[token.get_slice(":",0)]
        var index:=token.get_slice(":",1)
        if token=="anonymous:2":
            if not event.choices.get(index,{}).get("heard",false):continue
        elif not event.done:continue
        if not campaign._recognizes_letter(token,speaker):continue
        if speaker not in campaign._heard_referrals(token,event.work.get(index,{})):continue
        var reply:Array=THANKS[token][speaker]
        if news.has(campaign._news_key(id,reply[0])):continue
        return [{"speaker":speaker,"zh":reply[0],"en":reply[1]},
            {"speaker":"Anne","zh":reply[2],"en":reply[3]},
            {"speaker":speaker,"zh":reply[4],"en":reply[5]}]
    return []
