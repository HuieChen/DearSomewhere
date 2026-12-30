extends RefCounted
## These small detours use the ordinary conversation's Back, advance and save.
## A later speaker can only call back to a reply the player stayed to hear.
const CHATS={
    "portfolio:0":[["怎么想到画被单的？","Why the bedsheet?"],
        ["周晓六","本来画的是楼下那棵树。被单一晾出来，树没了。","I started out drawing the tree downstairs. Then up went the sheet. No more tree."],
        ["Anne","你很早就知道自己想做什么了吧。真羡慕你。","You must’ve known what you wanted to do for ages. I envy that."],
        ["周晓六","我就知道我想画。在哪儿上班，给谁画……这几天才开始想。","I knew I wanted to draw. Where I’d work, who I’d draw for… I’ve only just started thinking about that."],
        ["周晓六","冥冥倒是看完就说，背面呢？我这才发现，楼上阿姨还在被单后面，两只手举着。","Mingming took one look and asked, ‘What’s on the other side?’ I’d forgotten the lady upstairs, holding it up with both hands."]],
    "recipe:3":[["两滴就够了？","Just two drops?"],
        ["咸鱼","她说是两滴。","She said two."],
        ["Anne","我外婆挤柠檬，得先把袖子挽起来。","Grandma used to roll up her sleeves before she squeezed a lemon."],
        ["咸鱼","对。站她对面的人得先把眼睛闭上。","Right. And whoever was facing her had to close their eyes."]],
    "blank:2":[["回信也寄白纸吗？","A blank page back?"],
        ["尘缘","有时。也有写满两张的时候。","Sometimes. Sometimes I fill two sheets."],
        ["Anne","要是写完了，又觉得没什么好说的呢？","What if you finish and it all seems too ordinary to send?"],
        ["尘缘","上回我写了两页我们这儿修路。她回了三页，说她们那儿也在修。","Last time I wrote two pages about the roadworks here. I got three back about the ones at her end."]],
    "maya_fracture:1":[["那天聊了什么？","What did you talk about?"],
        ["Maya","那天？我想想……","That day? Let me think."],
        ["Maya","她念，我替她听哪里该断句。念到一半，我们俩同时伸手去翻页。","She was reading aloud. I was listening for where to break a sentence. We both reached to turn the page at the same time."],
        ["Anne","那一页呢？","What happened to the page?"],
        ["Maya","还夹在书里。我明天找给你。","It’s tucked in a book. I’ll find it for you tomorrow."]],
    "maya_private:0":[["那两份稿子呢？","And the two copies?"],
        ["Maya","我分开夹了。先前摞在一起，找她自己说的那几句话，每回都得掀开上面那张。","I’ve put them in separately. I used to keep them together. Every time I wanted her own words I had to lift the top sheet."]],
    "rae:2":[["那张合照……","About the photo…"],
        ["Anne","这张怎么拍得两个人都快飞起来了？","How did you end up looking like you were about to take off?"],
        ["Rae","说好了数到三就站住。她偏要多跳一步。","We agreed to stand still on three. She had to get one more step in."],
        ["Anne","你也没站住呀。","You didn’t stand still either."],
        ["Rae","嗯。我知道她要往哪边去。","No. I knew which way she’d go."]],
    "cover_letter:2":[["被单背面画好了吗？","Did you draw the other side?"],
        ["周晓六","画好了。这回我把两张背靠背粘上了。","I did. This time I stuck the two drawings back to back."],
        ["Anne","那看完这一面……","So when they’ve seen this side…"],
        ["周晓六","就得动动手，翻过来看我画的阿姨。你寄的时候，可别粘死在底板上啊。","They’ll have to turn it over to see her. Don’t you go sticking it to the backing board when you post it."]],
    "performance:0":[["跳舞那一段呢？","The bit where you danced?"],
        ["Rae","那是在演完以后。录音里没有。","The show was over by then. That bit’s not on the recording."],
        ["Anne","嗯。","Oh."],
        ["Rae","往这边一步。对。她就是这么带我的。","One step this way. There. That’s how she led me."]]
}

static func asked(state:Dictionary,token:String)->bool:
    var bits:=token.split(":")
    return state.events.get(bits[0],{}).get("choices",{}).get(bits[1],{}).get("stayed_to_talk",false)

# cici has just mentioned both Grandma's second trip and the sound
# of rehearsals. Only Anne who uncovered the old label can follow up.
const SIDE_NOTES={
    "cici_forward:2":["cici 说，她一停下来，外婆就在楼下把后半句哼完了。","When cici stopped playing, Grandma hummed the rest of the phrase from the street."]
}

static func option(state:Dictionary,token:String)->Array:
    if token=="cici_forward:2":
        var label:Dictionary=state.events.get("cici_forward",{}).get("choices",{}).get("0",{})
        if not label.get("case_verified",false):return []
        return [["外婆来送信时，听过你练琴吗？","Did Grandma ever hear you practise?"],
            ["cici","还真有一回。那阵子巷口换门牌，我在楼上练琴，老在同一个地方弹错。","Once, yes. They were changing the house numbers on our street. I was upstairs practising, getting stuck in the same place."],
            ["cici","我一停，楼下就有人把后半句哼完了。","I stopped, and someone down below hummed the rest."],
            ["cici","探头一看，你外婆拿着封信，在底下给我打拍子呢。","I leaned out the window. There was your grandma, keeping time with an envelope."]]
    if token=="cover_letter:2" and not asked(state,"portfolio:0"):return []
    if token=="performance:0" and not asked(state,"rae:2"):return []
    if token=="maya_private:0" and not state.flags.get("maya_letter_read",false):return []
    return CHATS.get(token,[])

static func conversation(token:String,source:Array)->Array:
    var turns:=[]
    for i in range(1,source.size()):
        var row:Array=source[i]
        turns.append({"speaker":row[0],"zh":row[1],"en":row[2],"line_id":"visit/"+token+"/"+str(i)})
    return turns

static func on_the_way(turns:Array,state:Dictionary,token:String)->void:
    match token:
        "last_letter:0":
            if asked(state,"blank:2"):
                turns.insert(2,{"line_id":"echo/last_letter:0","speaker":"Anne","zh":"我连哪条街在修路都想写给她了。","en":"I even want to write to her about the roadworks."})
        "maya_truth:0":
            if asked(state,"maya_fracture:1"):
                turns.insert(1,{"line_id":"echo/maya_truth:0","speaker":"Maya","zh":"昨天答应给你找的那一页，还夹在我这本里。","en":"That page I promised to find yesterday was still tucked inside my copy."})
