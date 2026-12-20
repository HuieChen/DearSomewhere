extends "res://scripts/rebuild/scene_dialogue.gd"
## Keep the exchange and Anne's answer on the same conversation paper.
const DialoguePaper = preload("res://scripts/rebuild/scene_dialogue.gd")
const TALKS := {
    "trial":[
        ["咸鱼","菜洗好了。来，刀给你，我看火。","I’ve washed the vegetables. Here’s the knife. I’ll watch the heat."],
        ["Anne","这一锅你真让我来？","You’re really letting me cook this one?"],
        ["咸鱼","来，你自己来。我在旁边看着，锅糊了算你的，锅没糊才是我的。","Go on, you cook. I’ll keep an eye on it. If it burns, it’s yours. If it doesn’t, it’s mine."]],
    "kitchen":[
        ["咸鱼","等一下，盘子边上还烫。你拿这块布垫着。","Mind the rim. It’s still hot. Here, take it with this cloth."],
        ["Anne","盘子我帮你端？","Want me to take the plates?"],
        ["咸鱼","盘子给我。你来试试这锅？","Here, I’ll take those. Want a turn at the stove?"]],
    "after_trial":[
        ["Anne","照片我收好了。剩下的菜，你也要做成刚才那样吗？","I’ve put the photo away. Are you cooking the rest the same way?"],
        ["咸鱼","你来定。锅还热着，想不想自己再炒一盘？","Your call. The pan’s still warm. Want to make another plate?"]],
    "cards":[
        ["Anne","这副也要数吗？","Shall I count this deck too?"],
        ["夏透明","这副是我的。坐会儿？挑一张你看着顺眼的。","That one’s mine. Got a minute? Pick whichever card catches your eye."]],
    "cards_return":[
        ["Anne","上回你说可以挑一张。","You said I could pick a card."],
        ["夏透明","当然。来，你挑。","Of course. Go on."]],
    "answer_book":[
        ["Anne","我得把问题说出来吗？","Do I have to say my question out loud?"],
        ["夏透明","不用。上回我问的也没告诉你呀。","No. I kept mine to myself last time."]],
    "board":[
        ["Anne","没人陪你下的时候，两边都是你走？","When it’s just you, do you play both sides?"],
        ["Arthur","嗯。看了这么久，要不要过来下一局？","I do. You’ve been watching a while. Want to play?"]]
}
const ACCEPT := {
    "answer_book":["让我翻翻。","Let me try."],"trial":["锅铲给我吧。","Pass me the spatula."],"kitchen":["我来掌勺。","I’ll take the pan."],
    "after_trial":["那我再炒一盘。","I’ll make another plate."],"cards":["帮我看看今天吧。","What’s in the cards for me today?"],
    "cards_return":["那我来挑。看看今天怎么样。","My pick, then. Let’s see how today looks."],"board":["我陪你下一盘。","I’ll play."]}

static func offer(host:Control, occasion:String, accepted:Callable, chat:=Callable())->void:
    var previous_portrait := ""
    if host.modal is DialoguePaper:
        previous_portrait = host.modal._right_art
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
    # Asking about another object continues the exchange with the same people.
    paper._presented = not portrait.is_empty() and previous_portrait == portrait
    # The trial takes place at the hatch, outside the shop interior.
    # Let the paper portraits take over from the same two street actors.
    if host.view=="world" and occasion in ["trial","kitchen","after_trial"]:
        host._hide_courier_for_closeup(true)
        host._track_conversation_actors(paper,"chef")
    else:
        host._hide_shop_speaker(paper)
    host.modal=paper
    UI.place(paper,host,Rect2(0,0,1600,900))
    paper.cue.connect(host.sound.play)
    paper.closed.connect(host._close)
    paper.set_meta("turn",host.campaign.track_exchange(paper,occasion,"turn",turns.size()))
    var show_turn:=func():
        var i:int=paper.get_meta("turn")
        var row:Array=turns[i]
        var english:bool=paper.locale=="en"
        var options:Array=[]
        if i==turns.size()-1:
            options.append({"id":"accept","text":ACCEPT[occasion][int(english)]})
            if occasion in ["cards","cards_return"]:options.append({"id":"book","text":host._tr("我能翻翻旁边那本书吗？","May I look at the book beside you?")})
            if chat.is_valid():options.append({"id":"chat","text":host._tr("我想跟你聊一会儿。","I’d like to stay and talk.")})
            var errands:bool=host.campaign.active() and not host.campaign.journey.day_complete()
            options.append({"id":"later","text":host._tr("我先跑完这趟。","Let me finish my round.") if errands else host._tr("我待会儿来。","I’ll come back in a bit.")})
        var speaker:String=host.campaign.EN_SPEAKERS.get(row[0],row[0]) if english else row[0]
        paper.configure(speaker,row[2 if english else 1],options,"courier_source.jpg",portrait)
        if occasion=="answer_book" and not options.is_empty():
            var book := preload("res://scripts/tarot/answer_book.gd").new()
            book.name="OfferedAnswerBook"
            book.cover_only=true
            book.locale=paper.locale
            UI.place(book,paper,Rect2(960,548,180,90))
            paper.move_child(book,paper.get_node("DialogueLeaf").get_index())
        paper.set_text_rate(host.preferences.text_rate())
    paper.refresh_language=show_turn
    paper.advanced.connect(func():
        paper.set_meta("turn",mini(turns.size()-1,int(paper.get_meta("turn"))+1))
        show_turn.call())
    paper.chosen.connect(func(id:String):
        if host.modal!=paper:return
        if id=="accept":host._after_shop_conversation(paper,accepted)
        elif id=="book":host._after_shop_conversation(paper,host._ask_about_answer_book)
        elif id=="chat" and chat.is_valid():host._after_shop_conversation(paper,chat)
        else:paper.finish())
    show_turn.call()
    paper._blend_scene_actors()
