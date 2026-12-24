extends "res://scripts/rebuild/scene_dialogue.gd"
## Keep the exchange and Anne's answer on the same conversation paper.
const DialoguePaper = preload("res://scripts/rebuild/scene_dialogue.gd")
const TALKS := {
    "kitchen":[
        ["咸鱼","等一下，盘子边上还烫。你拿这块布垫着。","Mind the rim. It’s still hot. Here, take it with this cloth."],
        ["Anne","盘子我帮你端？","Want me to take the plates?"],
        ["咸鱼","盘子给我。你来试试这锅？","Here, I’ll take those. Want a turn at the stove?"]],
    "after_trial":[
        ["Anne","照片我收好了。你这儿还忙得过来吗？","I’ve put the photo away. Need a hand?"],
        ["咸鱼","那你来掌勺？围裙就挂在门边。","Want to take the pan? There’s an apron by the door."]],
    "cards":[
        ["Anne","这副也要数吗？","Shall I count this deck too?"],
        ["夏透明","这副是我自己用的。坐会儿？你想问什么，我就照着摆。","That’s the deck I use. Have a seat. We’ll choose a spread once you’ve picked a question."]],
    "cards_return":[
        ["Anne","上回你说，要给我看牌。","You offered me a reading last time."],
        ["夏透明","椅子还给你留着呢。坐下来慢慢想。","I’ve saved you a chair. Take your time."]],
    "answer_book":[
        ["Anne","我得把问题说出来吗？","Do I have to say my question out loud?"],
        ["夏透明","不用。上回我问的也没告诉你呀。","No. I kept mine to myself last time."]],
    "board":[
        ["Anne","没人陪你下的时候，两边都是你走？","When it’s just you, do you play both sides?"],
        ["Arthur","嗯。看了这么久，要不要过来下一局？","I do. You’ve been watching a while. Want to play?"]]
}
const ACCEPT := {
    "answer_book":["让我翻翻。","Let me try."],"kitchen":["我来掌勺。","I’ll take the pan."],
    "after_trial":["好，我来。","Sure, I’m in."],"cards":["好啊，我想想问什么。","All right. Let me think of a question."],
    "cards_return":["那我坐这儿了。","I’ll take that chair, then."],"board":["我陪你下一盘。","I’ll play."]}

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
    var continuing:bool=occasion in ["cards","cards_return"] and host._tarot_session.get("phase","ready") in ["drawing","turning","result"]
    if continuing:
        turns=[["Anne","刚才那副牌还在吗？","Is our deck still out?"],
            ["夏透明","在呢，一张也没动。","Right where you left it. I haven’t moved a card."]]
    var resident:String=turns.back()[0]
    var bindings:Dictionary=preload("res://scripts/campaign/campaign_art.gd").get_binding("portraits",{})
    var portrait:String=bindings.get(resident,SuppliedCast.portrait_key(resident))
    # Asking about another object continues the exchange with the same people.
    paper._presented = not portrait.is_empty() and previous_portrait == portrait
    # The invitation takes place at the hatch, outside the shop interior.
    # Let the paper portraits take over from the same two street actors.
    if host.view=="world" and occasion in ["kitchen","after_trial"]:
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
            var reply:String=host._tr("那咱们接着看。","Let’s pick up where we left off.") if continuing else ACCEPT[occasion][int(english)]
            options.append({"id":"accept","text":reply})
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
