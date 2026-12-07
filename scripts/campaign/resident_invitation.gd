extends "res://scripts/rebuild/scene_dialogue.gd"
## Keep the exchange and Anne's answer on the same conversation paper.
const TALKS := {
    "trial":[
        ["咸鱼","东西都拿齐了？我看看——行，这几样能凑一锅。","Got everything? Let me see. Yes, we can make a panful with these."],
        ["Anne","这一锅你真让我来？","You’re really letting me cook this one?"],
        ["咸鱼","来，你自己来。我在旁边看着，锅糊了算你的，锅没糊才是我的。","Go on, you cook. I’ll keep an eye on it. If it burns, it’s yours. If it doesn’t, it’s mine."]],
    "kitchen":[
        ["咸鱼","等一下，盘子边上还烫。你拿这块布垫着。","Mind the rim. It’s still hot. Here, take it with this cloth."],
        ["Anne","你一边看火，还得腾出手来递盘子。","You’ve got one hand on the pan and the other handing out plates."],
        ["咸鱼","可不是。腾得出手来吗？锅铲给你，我来端盘子。","That’s about right. Got a hand free? You take the spatula. I’ll take the plates."]],
    "after_trial":[
        ["Anne","照片我收好了。剩下的菜，你也要做成刚才那样吗？","I’ve put the photo away. Are you cooking the rest the same way?"],
        ["咸鱼","你来定。锅还热着，想不想自己再炒一盘？","Your call. The pan’s still warm. Want to make another plate?"]],
    "cards":[
        ["Anne","这副也要数吗？","Shall I count this deck too?"],
        ["夏透明","这副是我的。坐会儿？挑一张你看着顺眼的。","That one’s mine. Got a minute? Pick whichever card catches your eye."]],
    "cards_return":[
        ["Anne","上回你说可以挑一张。","You said I could pick a card."],
        ["夏透明","当然。来，你挑。","Of course. Go on."]],
    "board":[
        ["Anne","没人陪你下的时候，两边都是你走？","When it’s just you, do you play both sides?"],
        ["Arthur","嗯。你坐下来，我就能少管一边。来一盘？","I do. Sit down and that’s one side off my hands. Fancy a game?"]]
}
const ACCEPT := {
    "trial":["锅铲给我吧。","Pass me the spatula."],"kitchen":["我来掌勺。","I’ll take the pan."],
    "after_trial":["那我再炒一盘。","I’ll make another plate."],"cards":["那我挑一张。","I’ll pick one."],
    "cards_return":["那我挑一张。","I’ll pick one."],"board":["我陪你下一盘。","I’ll play."]}

static func offer(host:Control, occasion:String, accepted:Callable, chat:=Callable())->void:
    host._close()
    var paper=new()
    paper.name="ResidentInvitation"
    paper.authored_text_enabled=true
    paper.light_source=host.walker
    paper.locale=host.preferences.values.language
    paper.set_meta("occasion",occasion)
    var turns:Array=TALKS[occasion]
    var resident:String=turns.back()[0]
    var bindings:Dictionary=preload("res://scripts/campaign/campaign_art.gd").get_binding("portraits",{})
    var portrait:String=bindings.get(resident,SuppliedCast.portrait_key(resident))
    host._hide_shop_speaker(not portrait.is_empty())
    host.modal=paper
    UI.place(paper,host,Rect2(0,0,1600,900))
    paper.cue.connect(host.sound.play)
    paper.closed.connect(host._close)
    paper.set_meta("turn",0)
    var show_turn:=func():
        var i:int=paper.get_meta("turn")
        var row:Array=turns[i]
        var english:bool=paper.locale=="en"
        var options:Array=[]
        if i==turns.size()-1:
            options.append({"id":"accept","text":ACCEPT[occasion][int(english)]})
            if chat.is_valid():options.append({"id":"chat","text":host._tr("我想跟你聊一会儿。","I’d like to stay and talk.")})
            var errands:bool=host.campaign.active() and not host.campaign.journey.day_complete()
            options.append({"id":"later","text":host._tr("我先跑完这趟。","Let me finish my round.") if errands else host._tr("我待会儿来。","I’ll come back in a bit.")})
        var speaker:String=host.campaign.EN_SPEAKERS.get(row[0],row[0]) if english else row[0]
        paper.configure(speaker,row[2 if english else 1],options,"courier_source.jpg",portrait)
        paper.set_text_rate(host.preferences.text_rate())
    paper.refresh_language=show_turn
    paper.advanced.connect(func():
        paper.set_meta("turn",mini(turns.size()-1,int(paper.get_meta("turn"))+1))
        show_turn.call())
    paper.chosen.connect(func(id:String):
        if host.modal!=paper:return
        host._close()
        if id=="accept":accepted.call()
        elif id=="chat" and chat.is_valid():chat.call())
    show_turn.call()
