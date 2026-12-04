extends Node
const AuthoredMail=preload("res://scripts/campaign/authored_mail.gd")
const DailyDesk=preload("res://scripts/campaign/daily_mail_desk.gd")
const State=preload("res://scripts/campaign/five_day_state.gd")
const Paper=preload("res://scripts/campaign/campaign_paper.gd")
const StoryRecording=preload("res://scripts/campaign/story_recording.gd")
const CLOSING_STORY_EVENTS:=["maya_fracture","maya_truth","maya_private","rae","last_letter","performance","somewhere"]
const BoneTrade=preload("res://scripts/campaign/campaign_bone_trade.gd")
const DeliveryReceipt=preload("res://scripts/campaign/delivery_receipt.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Dialogue=preload("res://scripts/rebuild/scene_dialogue.gd")
const Arrival=preload("res://scripts/rebuild/street_arrival.gd")
const AuthoredCast=preload("res://scripts/rebuild/authored_cast.gd")
const SuppliedCast=preload("res://scripts/rebuild/supplied_character_art.gd")
const NAMES={"post_office":"邮局工作桌","community_center":"社区中心","residential":"海阶居民楼","food_truck":"餐车","record_store":"唱片店","market":"菜摊","chess_stall":"树下棋摊","tarot_shop":"塔罗店","bookstore":"书店","lookout":"观景台"}
const FAMILIES={"community_center":"community","food_truck":"community","market":"community","residential":"residential","lookout":"residential","chess_stall":"postal","bookstore":"postal","tarot_shop":"coastal","record_store":"coastal"}
const ACTORS={"community":"cici","chef":"咸鱼","record_clerk":"Xanni","bookseller":"Maya","lookout":"Rae","FoodTruckGuest":"尘缘","TarotGuest":"夏透明","Siri":"Siri","Naonao":"闹闹","grocer":"冥冥","guitarist":"Theo","resident":"Arthur","BEETMAN":"BEETMAN"}
const EN_SPEAKERS={"周晓六":"Xiaoliu","咸鱼":"Xianyu","尘缘":"Chenyuan","夏透明":"Xia Touming","宇星晴":"Yu Xingqing","冥冥":"Mingming","闹闹":"Naonao","巫巫":"cici","邻居":"Neighbor","小孩":"Child","Arthur":"Arthur","Mossner":"Mossner","Maya":"Maya","Rae":"Rae","Xanni":"Xanni","Theo":"Theo","BEETMAN":"BEETMAN","Anne":"Anne","cici":"cici","吉他手":"Guitarist","小浣熊":"Raccoon","海鸥":"Gull"}
const AMBIENT={
    "chef":["锅还热着呢。想吃什么，待会儿过来。","The pan's still hot. Swing by if you want a bite."],
    "community":["柜台开着呢！要核对地址，把信封拿来就好。","The desk's open! Bring the envelope over if you want me to check the address."],
    "bookseller":["我在理书。你想坐会儿就坐吧。","I'm sorting the books. You're welcome to sit for a while."],
    "lookout":["今天天气好，海上看得特别远。","It's so clear today. You can see way out past the bay."],
    "grocer":["菜还鲜着呢。我晚点收摊。","Still fresh. I'll be here a little while yet."],
    "TarotGuest":["牌就放这儿。你慢慢走。","I'll leave the cards here. Take your time."],
    "Siri":["Siri 看了看你，把尾巴收回菜筐旁。","Siri glances at you and tucks its tail in beside the vegetable basket."],
    "Naonao":["棋摊那边还有空位。","There's still a seat by the chessboard."],
    "BEETMAN":["别看那根萝卜，我还没想好拿它做什么呢。","Don't mind that radish. I haven't worked out what to do with it yet."],
    "guitarist":["有些曲子，我喜欢归喜欢。编曲有问题，我也照说。","I can like a song and still have a thing or two to say about the arrangement."],
}
const JOURNEY_NOTES := {
    "grandmother:0": ["到柜台找 Mossner。", "Find Mossner at the counter."],
    "grandmother:1": ["把信封翻过来，看看背面写了什么。", "Turn the envelope over. Is there anything on the back?"],
    "grandmother:2": ["再看看信封上的名字。这封信该给谁？", "Check the name on the envelope. Who should get this letter?"],
    "grandmother:3": ["找个地方，把外婆的信读完。", "Find a spot to read Grandma’s letter."],
    "mayor:0": ["桌上那封公函，先看看是寄给谁的。", "Check who the official letter on the desk is for."],
    "mayor:2": ["问过 cici 了，再到值班台核对签收记录。", "I’ve spoken to cici. Now check the receipt at the front desk."],
    "mayor:3": ["去餐车买根骨头，带回去给南星。", "Pick up a bone at the food truck for Nanxing."],
    "mayor:4": ["摊开回执，请南星按个爪印。", "Unfold the receipt for Nanxing’s paw print."],
    "mayor:5": ["把签好的回执放进今天的夹页。", "File the signed receipt with today’s mail."],
    "offer:0": ["这封信印着 Congratulations。看看是写给谁的。", "This one says ‘Congratulations.’ Who’s it for?"],
    "portfolio:1": ["把简历、作品集和附件装在一起。", "Pack the résumé, portfolio, and inserts together."],
    "portfolio:2": ["材料齐了。把信封好，贴上邮票。", "Everything’s packed. Seal the envelope and put a stamp on it."],
    "xanni:1": ["唱片店柜台上有张合照，走近看看。", "Take a closer look at the photo on the record shop counter."],
    "music_found:0": ["长椅底下有音乐声。去看看是什么。", "There’s music coming from under the bench. Go take a look."],
    "music_found:1": ["看看贺卡上有没有名字，再找个地方收好。", "Check the card for a name before putting it away."],
    "returned_mayor:0": ["昨天那封公函又回来了。把回执找出来看看。", "Yesterday’s letter came back. Find the receipt and have a look."],
    "returned_mayor:2": ["答应替南星回信了。想想这封信该怎么写。", "I said I’d help Nanxing reply. What should the letter say?"],
    "returned_mayor:3": ["把给南星写好的回函装进信封。", "Put the reply I wrote for Nanxing in an envelope."],
    "cat_letter:0": ["这封信没写名字。先看看封蜡上压了什么。", "There’s no name on this one. Take a look at the seal."],
    "cat_letter:2": ["孩子认出了年糕的印。信封还封着。", "The child recognised Niangao’s paw. The envelope is still sealed."],
    "cat_letter:3": ["里头有张折起来的纸，把它摊开看看。", "There’s a folded piece of paper inside. Unfold it and have a look."],
    "cat_letter:4": ["沿着原来的折痕收好信纸，再封回去。", "Fold the paper along its old creases and seal it back up."],
    "food_application:0": ["把申请袋里的清单和纸片摊开看看。", "Lay out the list and the scrap of paper from the bag."],
    "theo:1": ["翻翻积压件的索引，看看那张生日卡还在不在。", "Check the backlog for Theo’s birthday card."],
    "theo:2": ["索引上有几件长得很像。哪一件才是 Theo 等的？", "A few entries look alike. Which one is Theo waiting for?"],
    "recipe:1": ["看看菜摊上有什么，再回餐车试做。", "See what’s at the market before heading back to cook."],
    "recipe:2": ["跟着菜谱，先做一小份尝尝。", "Follow the recipe and make a small batch to taste."],
    "tarot_damage:0": ["先看外箱和封条，再看看里头的牌。", "Check the box and seal, then look at the cards inside."],
    "tarot_damage:1": ["把亲眼看到的损坏记下来。", "Write down the damage I actually saw."],
    "war_letter:0": ["这封信的地址很旧了。看看外封上还有什么。", "That address is old. See what else is on the envelope."],
    "war_letter:1": ["把艾琳的信读完，再想想该去问谁。", "Read Eileen’s letter before deciding who to ask."],
    "cici_forward:0": ["信封上叠着几张转递标签，逐张看看。", "Several forwarding labels overlap. Look at them one by one."],
    "cici_forward:1": ["摊开几张转递标签，看看哪张最早。", "Lay out the forwarding labels and see which came first."],
    "future_self:0": ["几页信纸套在一起。慢慢展开，一页一页读。", "The letters are tucked inside one another. Unfold and read them in order."],
    "future_self:1": ["顺着折痕，一层层把信纸收回去。", "Follow the folds and tuck the pages back in order."],
    "blank:0": ["布封背面有一行很浅的压痕。", "There is a faint impression on the back of the cloth envelope."],
    "blank:1": ["看看餐车前的来客，谁和信封上写的对得上？", "Look at the people by the food truck. Who fits the note?"],
    "maya_fracture:0": ["到书店翻翻 Maya 留下的节目单。", "Look through Maya’s programme at the bookshop."],
    "anonymous:0": ["这三封信都没署名。看看地址那一栏写了什么。", "None of the three letters is signed. Check what each says for the address."],
    "maya_truth:1": ["把两份记录摆在一起，看看哪几句没印出来。", "Set the two accounts side by side. Which lines were left out?"],
    "maya_truth:2": ["听过 Maya 的话了。想想我能怎么回应。", "I’ve heard Maya out. What can I say in return?"],
    "old_quarrel:0": ["这封旧信又回到柜台了。看看是谁寄的。", "An old letter is back on the counter. Check who sent it."],
    "old_quarrel:2": ["听过闹闹的说法，再决定这封信怎么办。", "I’ve heard Naonao’s side. Decide what to do with the letter."],
    "old_quarrel:4": ["信还在待处理格里。想好再拿出来。", "The letter’s still in the hold tray. Take a moment before picking it up."],
    "old_quarrel:5": ["看看原信上的话，决定哪几句要划掉。", "Read the original and decide which lines to cross out."],
    "old_quarrel:6": ["把信纸折回去，放进原来的信封。", "Fold the pages and put them back in their original envelope."],
    "maya_private:1": ["把 Maya 的信收好，只处理外面的信封。", "Put Maya’s letter away and handle the outer envelope."],
    "visible:0": ["读读 Visible 的申请，看看想参加什么。", "Read Visible’s application. What are they hoping to join?"],
    "visible:1": ["带着申请去社区中心，找能接这份申请的人。", "Take the application to the community centre and find who handles it."],
    "solmere:0": ["信封上写的是 Solmere。看看信里怎么说。", "The envelope says Solmere. See what the letter says."],
    "solmere:6": ["把写给小镇的信贴到邮局的公开栏。", "Pin the letter to the town on the post office noticeboard."],
    "rae:0": ["把本子里的「周四」和旧节目单放在一起看看。", "Compare the Thursday note in the journal with the old programme."],
    "rae:1": ["带着外婆的信去观景台，再核对一下那次约定。", "Take Grandma’s letter to the lookout and check the details of that meeting."],
    "radio:1": ["翻翻包裹架的索引，找 Arthur 的收音机。", "Check the parcel index for Arthur’s radio."],
    "radio:2": ["记下索引上的位置，再去架子上取。", "Note the shelf in the index before getting the parcel."],
    "dog_gift:1": ["挑张合照，想想哪张放进礼盒里合适。", "Choose a photo to go in the gift box."],
    "dog_gift:2": ["把骨头、玩具和相框放进礼盒。", "Fit the bone, toy, and frame into the gift box."],
    "dog_gift:3": ["礼盒装好了。系上纸带，贴好收件签。", "The box is packed. Wrap the paper band around it and add the tag."],
    "music_home:1": ["把待认领的贺卡打开，听听是不是刚才那首。", "Open the unclaimed card. Is it the tune I just heard?"],
    "cover_letter:1": ["和周晓六一起读求职信，看看哪几句可以删。", "Read the letter with Xiaoliu and see which lines could go."],
    "cover_letter:3": ["把确认过的稿子和作品索引一起寄出去。", "Send the final draft with the portfolio index."],
    "last_letter:1": ["信上写着我的名字。找个安静的地方读。", "My name’s on the envelope. Find somewhere quiet to read it."],
    "last_letter:2": ["读完了。想把外婆这封信收在哪儿呢？", "I’ve read it. Where do I want to keep Grandma’s letter?"],
    "performance:1": ["在栏杆边听一会儿。录音也可以带回去。", "Listen by the railing, or take the copy home."],
    "somewhere:0": ["轮到我写一封信了。", "My turn to write a letter."],
    "somewhere:1": ["把自己的信折好，装进信封。", "Fold my letter and put it in an envelope."]
}
const CONVERSATION_NOTES := {
    "mayor:1": ["带公函找 cici，问问南星在哪儿。", "Take the letter to cici and ask where to find Nanxing."],
    "offer:1": ["把那封印着 Congratulations 的信拿给周晓六。", "Take the envelope marked ‘Congratulations’ to Xiaoliu."],
    "portfolio:0": ["去找周晓六拿要寄出的材料。", "Pick up the application materials from Xiaoliu."],
    "xanni:0": ["去唱片店找 Xanni，问问外婆以前来不来。", "Ask Xanni if Grandma used to visit the record shop."],
    "music_found:2": ["跟 Mossner 说一声，贺卡已经收好了。", "Let Mossner know the card’s been put away."],
    "returned_mayor:1": ["把退回来的公函给 cici 看看。", "Show cici the letter that came back."],
    "cat_letter:1": ["谁家的猫按过这样的印？去居民楼问问。", "Which cat left that mark? Ask at the houses."],
    "cat_letter:5": ["把投诉信带到隔壁豆包家。", "Take the complaint next door to Doubao’s family."],
    "food_application:1": ["拿着菜单碎片去菜摊找 Siri。", "Take the menu scrap to Siri at the market."],
    "food_application:2": ["跟到树下棋摊，给 Arthur 看看这张清单。", "Show Arthur the list at the chess table."],
    "food_application:3": ["把食物清单交给餐车的咸鱼。", "Hand the food list to Xianyu at the food truck."],
    "theo:0": ["到唱片柜边问 Theo，在等什么样的信。", "Ask Theo by the record shelves what mail he’s expecting."],
    "theo:3": ["拿着找到的信回唱片店，请 Theo 认一认。", "Take the letter back to Theo and ask him to check it."],
    "recipe:0": ["去餐车问咸鱼，那张菜谱缺了什么。", "Ask Xianyu what’s missing from the recipe."],
    "recipe:3": ["让咸鱼尝尝刚做的这一份。", "Let Xianyu taste the batch I just made."],
    "tarot_damage:2": ["把包裹的检查记录拿给夏透明看。", "Show Xia Touming what I wrote down about the parcel."],
    "war_letter:2": ["带上艾琳的信，到棋摊找 Arthur。", "Take Eileen’s letter to Arthur at the chess table."],
    "cici_forward:2": ["把理好的转递标签拿给 cici，核对新地址。", "Show cici the forwarding labels and check the new address."],
    "blank:2": ["把信交给餐车旁的尘缘。", "Give the letter to Chenyuan by the food truck."],
    "maya_fracture:1": ["把两份演出资料拿给 Maya，听听她怎么记得那天。", "Show Maya the two accounts and ask what she remembers."],
    "anonymous:1": ["信上写着傍晚到高处去的人。", "The first envelope mentions someone who watches clouds from high up."],
    "anonymous:2": ["收摊前留一份饭。去哪儿能看到柜台下层？", "Someone saves a meal at closing time. Where could I check the lower shelf?"],
    "anonymous:3": ["周三摆摊的人，会在收摊前擦牌。", "A Wednesday stall. Someone wipes the cards before packing up."],
    "maya_truth:0": ["到书店找 Maya，问她愿不愿意再谈那场演出。", "Ask Maya if she’d like to talk about the performance again."],
    "old_quarrel:1": ["拿着退回的旧信去棋摊找闹闹。", "Take the returned letter to Naonao at the chess table."],
    "old_quarrel:3": ["再问闹闹一句，这封旧信还要不要寄。", "Ask Naonao if the old letter should still be delivered."],
    "old_quarrel:7": ["把收好的旧信带去唱片店，交给 Xanni。", "Take the old letter to Xanni at the record shop."],
    "maya_private:0": ["去书店找 Maya，看看她有什么要寄。", "See what Maya wants to send from the bookshop."],
    "visible:2": ["把 Visible 的申请交给 cici。", "Hand Visible’s application to cici."],
    "solmere:1": ["先把写给小镇的信拿给 cici 读。", "Let cici read the letter to the town first."],
    "solmere:2": ["路过唱片店，也给 Xanni 看看这封信。", "Stop by the record shop and show the letter to Xanni."],
    "solmere:3": ["下一站是书店，把信给 Maya 看看。", "Stop at the bookshop and let Maya read the letter."],
    "solmere:4": ["把信带到餐车，给咸鱼读一读。", "Take the letter to the food truck for Xianyu to read."],
    "solmere:5": ["走到树下，让 Arthur 也看看这封信。", "Take the letter over to Arthur at the chess table."],
    "rae:2": ["到栏杆边找 Rae，把外婆的信交给她。", "Find Rae by the railing and hand her Grandma’s letter."],
    "radio:0": ["到棋摊问 Arthur，修好的收音机寄到哪一格了。", "Ask Arthur where the repair shop sent his radio."],
    "radio:3": ["把修好的收音机带去棋摊，交还 Arthur。", "Take the repaired radio back to Arthur at the chess table."],
    "dog_gift:0": ["去社区中心找 cici，问问南星的礼盒还缺什么。", "Ask cici what’s still needed for Nanxing’s gift box."],
    "dog_gift:4": ["把寄件号带回社区中心，留给南星。", "Bring the posting number back to Nanxing at the community centre."],
    "music_home:0": ["到观景台问宇星晴，认不认得贺卡的曲子。", "Ask Yu Xingqing at the lookout if the tune sounds familiar."],
    "music_home:2": ["把会唱歌的贺卡带到塔罗店，交给夏透明。", "Take the musical card to Xia Touming at the tarot shop."],
    "cover_letter:0": ["去找周晓六，听听她想在求职信里写什么。", "Ask Xiaoliu what she wants her cover letter to say."],
    "cover_letter:2": ["把改过的求职信拿给周晓六，再读一遍。", "Read the revised cover letter through with Xiaoliu."],
    "last_letter:0": ["回柜台找 Mossner，看看有没有留给我的信。", "Check with Mossner at the counter for any letters he’s kept for me."],
    "performance:0": ["去栏杆边找 Rae，问问演出的录音。", "Find Rae by the railing and ask about the recording."],
    "somewhere:2": ["信寄出去了。在柜台边再待一会儿。", "My letter’s been sent. Stay by the counter a moment longer."]
}
var host:Control
var journey:RefCounted=State.new()
var target:Button
var music:AudioStreamPlayer
var tune_clock:=0.0
var tune_note:=0
var opening:=false
var hand_over_batch:=false
var supplied_actor:TextureRect

func has_mail_to_present()->bool:
    var item:Dictionary=journey.event(journey.current_id())
    if item.is_empty():return false
    var index:int=int(journey.state.events[item.id].step)
    if index<1 or index>=item.steps.size():return false
    if item.id == "anonymous": return item.steps[index].kind == "talk"
    return item.steps[index].kind in ["talk","sort"] and item.steps[index].place!="post_office" and item.steps[index-1].kind in ["inspect","read"] and item.steps[index-1].place=="post_office"

func remember_map_guess(destination:String)->bool:
    if not active() or not has_mail_to_present():return true
    if journey.record_guess(destination):return true
    host._show_save_problem(localized_error(journey.last_error))
    return false

func _morning_seen()->bool:
    return journey.state.get("briefings",{}).get(str(int(journey.state.day)),false) or (int(journey.state.day)==1 and int(journey.state.events.grandmother.step)>0)

func open_desk()->void:
    if not at("post_office"):return
    if not _morning_seen():
        if int(journey.state.day)==1:open_current()
        else:_morning_handoff()
        return
    var current:Dictionary=journey.current_step()
    if not current.is_empty() and current.place=="post_office" and not _awaiting_pickup() and current.kind not in ["inspect","read"]:
        open_current()
        return
    _show_pile()

func take_counter_loupe()->void:
    if host.busy or is_instance_valid(host.modal):return
    _show_pile(true)

func _show_pile(take_loupe:=false)->void:
    host._close()
    var desk:=DailyDesk.new()
    desk.name="DailyMailDesk"
    host.modal=desk
    UI.place(desk,host,Rect2(0,0,1600,900))
    DailyDesk.counter(desk)
    desk.configure(self,false,hand_over_batch)
    var tool:=Paper.Desk.new()
    UI.place(tool,desk,Rect2(Vector2.ZERO,desk.size))
    tool.configure_reader(host.preferences.values.language=="en",DailyDesk.MAIL_SURFACE,DailyDesk.LOUPE_REST)
    tool.tool_lifted.connect(func():host.sound.play("tool"))
    if take_loupe:tool.take_from_tray()
    hand_over_batch=false
    hide_journey_note_for_closeup()

func pick_desk_letter(id:String)->void:
    if not at("post_office") or (host.busy and not opening):return
    if not _morning_seen():
        open_desk()
        return
    var batch:Array=DailyDesk.BATCHES[int(journey.state.day)-1]
    if not journey.collect_mail(id,batch):
        host._show_save_problem(localized_error(journey.last_error))
        return
    host.sound.play("paper")
    mount()
    if journey.token()=="grandmother:1":
        var error:=complete("grandmother:1",{"addressed_pickup":true},"post_office")
        if not error.is_empty():host._show_save_problem(localized_error(error))
        return
    if at(journey.current_step().place):open_current()
    else:
        host._close()
        host._say(journey_note(journey.current_step(),host.preferences.values.language=="en"))

func _awaiting_pickup()->bool:
    var id:String=journey.current_id()
    var progress:Dictionary=journey.state.events.get(id,{})
    return id in DailyDesk.BATCHES[int(journey.state.day)-1] and not progress.get("collected",false) and (int(progress.step)==(1 if id=="grandmother" else 0)) and journey.work(id).is_empty()

func _morning_handoff()->void:
    var day:=int(journey.state.day)
    var lines:Array=[
        ["","","",""],
        ["这几封是今天到的。我把退件放在最上头了。","This is today’s post. I’ve left the returned letter on top.","跑完这一趟就随你了。海边有风，楼上的钥匙也在老地方。","When you’re done, take a stroll if you like. The upstairs key is in its usual spot."],
        ["新信在柜台上。那封旧地址的，纸已经很脆了。","The new letters are here. Go gently with the one bearing the old address.","认不出的先带回来，我给你留着位置。","Bring back anything you can’t place. I’ll keep a space for it."],
        ["今天这几封，你想先拿哪封都行。","Here’s today’s pile. Start with whichever one you like.","外面碰到有人托你带信，就等他们亲手交给你。","If someone in town has mail for you, let them hand it over themselves."],
        ["这是前几天留下的音乐贺卡。今天也许能替它找到主人。","Here’s that musical card we kept. Perhaps today you’ll find its owner.","剩下的是几个约定。忙完就去走走，或者回来歇歇脚。","The rest are appointments. Take a walk afterward, or come back and put your feet up."]
    ]
    var row:Array=lines[day-1]
    _talk({"speaker":"Mossner","briefing":true,"ambient":true,"turns":[{"speaker":"Mossner","zh":row[0],"en":row[1]},{"speaker":"Mossner","zh":row[2],"en":row[3]}]})

func _finish_briefing()->bool:
    var had_briefings:bool=journey.state.has("briefings")
    var previous:Dictionary=journey.state.get("briefings",{}).duplicate()
    var marks:=previous.duplicate()
    marks[str(int(journey.state.day))]=true
    journey.state.briefings=marks
    if not journey.save():
        if had_briefings:journey.state.briefings=previous
        else:journey.state.erase("briefings")
        return false
    hand_over_batch=true
    host._clear_save_problem()
    mount()
    _show_pile()
    return true

func resident_present(id:String)->bool:
    if not active():return true
    var current:Dictionary=journey.current_step()
    var day:=int(journey.state.day)
    var minute:=int(journey.state.get("minute",540))
    var who:String=str(current.get("speaker",""))
    if day==5 and journey.state.events.last_letter.done and id=="bookseller":return true
    if id=="resident":return day==1 and minute<960
    if id == "TarotGuest" and journey.token() == "anonymous:3" and current.place == "community_center":
        return is_instance_valid(host._street_road) and host._street_road.family == "community"
    if ACTORS.get(id,"-")==who:return true
    match id:
        "lookout":return day>=4 and minute>=930
        "bookseller":return minute<1080 and day!=2
        "record_clerk","grocer":return minute>=600 and minute<1110
        "FoodTruckGuest":return minute>=690 and minute<870
        "TarotGuest":return day in [2,4,5] and minute>=660
        "Siri":return day in [2,3,5] and minute<900
        "Naonao":return day>=2 and minute<1095
    return true

func sync_time()->void:
    if not active():return
    var item:Dictionary=journey.event(journey.current_id())
    var desired:int=int(item.get("minute",1195))
    journey.state["minute"]=maxi(int(journey.state.get("minute",540)),desired)
    host.core.state.minute=int(journey.state.minute)

func begin_arrival()->void:
    if journey.state.get("intro_seen",false):
        host._post_office_room(int(journey.state.get("room",0)))
        return
    # The first playable moment is the supplied post-office interior. Keep the
    # checkpoint fields for older saves, but do not route a new player through
    # a staged envelope animation before the authored first conversation.
    journey.state["intro_seen"]=true
    journey.state["intro_turn"]=2
    host.core.state.location="post_office"
    host._post_office_room()
    if not persist():
        journey.state["intro_seen"]=false
        host._show_save_problem(localized_error(journey.last_error))
        return

func setup(value:Control)->void:
    host=value
    journey.path=host.core.save_path.get_basename()+"_five_days.json"
    music=AudioStreamPlayer.new();music.bus="SolmereAmbience";add_child(music)
    music.stream=load("res://assets/audio/foley/bell.wav")

func active()->bool:return journey.active()

func journey_note(current: Dictionary, english: bool) -> String:
    var language_index := 1 if english else 0
    if current.get("handoff_item","")=="bone" and not journey.bone_given():
        return "Bring Nanxing the bone at the community center." if english else "把骨头带到社区中心，交给南星。"
    if has_mail_to_present():
        var guess:String=journey.work(journey.current_id()).get("hypothesis","")
        if guess.is_empty():return "Where would I ask about the markings on this envelope?" if english else "信封上的记号，该带去哪里问问呢？"
        return ("I’ll ask here about the envelope." if english else "我想在这里问问，有没有人认得这个信封。")
    var token: String = journey.token()
    var note: Array = JOURNEY_NOTES.get(token, CONVERSATION_NOTES.get(token, []))
    if not note.is_empty():return note[language_index]
    var kind := str(current.kind)
    if kind == "talk":
        var speaker := str(current.get("speaker", ""))
        if speaker == "Mossner":return "Find Mossner at the counter." if english else "到柜台找 Mossner。"
        if speaker == "Anne":return "Take a moment to think about the letter I sent." if english else "想一想刚寄出去的那封信。"
        if speaker == "邻居":return "Ask around. Someone here might recognise the envelope." if english else "问问附近的邻居，谁认得这个信封。"
        if speaker == "小孩":return "Talk to the child about the letter." if english else "找那个孩子，说说这封信的事。"
        var person := str(EN_SPEAKERS.get(speaker, speaker)) if english else speaker
        return ("Have a word with %s." if english else "去找 %s 说说话。") % person
    return "Check what’s left to do on this page." if english else "翻翻手边的记录，看看还剩哪件事。"
func persist()->bool:
    if not active():return true
    journey.state.location=host._nearest_landmark() if host.view=="world" else "post_office"
    journey.state.room=host.post_office_room_index
    journey.state["view"]=host.view
    journey.state["exploration"]=host.core.state.duplicate(true)
    return journey.save()

func resume()->bool:
    if not journey.load_journey():host._show_save_problem(localized_error(journey.last_error));return false
    host.core.new_game()
    if journey.state.get("exploration") is Dictionary:host.core.state=journey.state.exploration.duplicate(true)
    sync_time()
    if not journey.state.get("intro_seen",false):
        begin_arrival();open_current.call_deferred(true);return true
    if journey.state.get("view")=="postal_loft":_build_loft()
    elif journey.state.get("view","post_office_room")=="world":
        var destination:String=journey.state.location
        host.core.state.location=_district(destination);host._world(destination)
    else:host._post_office_room(int(journey.state.room))
    return true

func _district(destination:String)->String:
    if destination in ["post_office","bookstore"]:return "post_office"
    if destination in ["community_center","grocery","market","food_truck"]:return "community_center"
    if destination in ["residential","lookout","bus_stop","chess_stall"]:return destination
    return "tarot_shop"

func _anchor(place:String)->float:
    return 12100.0 if place=="food_truck" else float(Arrival.SOURCE_X.get(place,0))*1.5-180.0

func at(place:String)->bool:
    if place=="post_office":return host.view=="post_office_room"
    if host.view!="world" or not is_instance_valid(host._street_road) or not is_instance_valid(host.walker):return false
    return host._street_road.family==FAMILIES.get(place,"") and absf(host.walker.foot.x-_anchor(place))<420.0

func mount()->void:
    if not active():return
    if is_instance_valid(target):target.get_parent().remove_child(target);target.queue_free()
    target=null
    if is_instance_valid(supplied_actor) and supplied_actor.name=="SuppliedCampaignActor":
        if host.view=="world" and is_instance_valid(host._street_road):host._street_road.ambient_figures.erase(supplied_actor)
        supplied_actor.get_parent().remove_child(supplied_actor);supplied_actor.queue_free()
    supplied_actor=null
    if host.view=="world":
        for child:Node in host._street_road.world.get_children():
            if child.has_meta("campaign_resident") and child is CanvasItem:
                child.visible=resident_present(str(child.get_meta("campaign_resident")))
        _mount_supplied_actor()
    if host.view=="world" and host._street_road.family=="postal" and int(journey.state.day)>=2:
        if journey.state.events.radio.done:
            host._street_road.field_sound.enable_arthur_radio()
        var board := host._street_road.world.get_node_or_null("ArthurChess") as Button
        if board == null:
            board=UI.paper_action(host._street_road.world,"",Rect2(570,598,170,55),func():
                if host.busy or is_instance_valid(host.modal):return
                host.walker.walk_to(Vector2(645,872),open_chess))
            board.name="ArthurChess";board.z_index=3
        board.text = host._tr("对弈","Play chess") if _chess_open() else host._tr("查看摆摊时间","Stall hours")
    if host.view=="post_office_room":
        var old_pile:=host.stage.get_node_or_null("CounterMailPile") as Control
        if is_instance_valid(old_pile):host.stage.remove_child(old_pile);old_pile.queue_free()
        if _morning_seen():
            var pile:=DailyDesk.new();pile.name="CounterMailPile"
            UI.place(pile,host.stage,Rect2(0,0,1600,900))
            pile.z_index=2
            pile.configure(self,true)
        var old:Node=host.stage.get_node_or_null("AtticEntry")
        if old!=null:
            host.stage.remove_child(old)
            old.queue_free()
        if journey.state.evidence.has("attic_key"):
            var attic:=UI.button(host.stage,host._tr("↑ 二楼","↑ Upstairs"),Rect2(1330,113,170,54),open_attic)
            DailyDesk.bare(attic)
            attic.name="AtticEntry";attic.z_index=3
        var interior:Node=host.stage.get_node_or_null("PostOfficeInterior")
        if interior!=null and not interior.room_changed.is_connected(_show_room_objects):
            interior.room_changed.connect(_show_room_objects)
        _show_room_objects(host.post_office_room_index)
        return
    var current:Dictionary=journey.current_step()
    if current.is_empty() or host.view!="world":return
    var place:String=current.place
    if host._street_road.family!=FAMILIES.get(place,""):return
    var label:String=_interaction_label(current)
    target=UI.button(host._street_road.world,label,Rect2(_anchor(place)-60,670,140,55),func():
        if host.busy or is_instance_valid(host.modal):return
        host.walker.walk_to(Vector2(_anchor(place),872),open_current))
    target.name="CampaignInteract";target.z_index=3
    DailyDesk.bare(target)
    target.accessibility_name=label
    target.tooltip_text=label
    if is_instance_valid(supplied_actor) and (SuppliedCast.CHIBIS.has(str(current.get("speaker",""))) or current.get("speaker","")=="Arthur" or current.get("handoff_item","")=="bone"):
        target.position=supplied_actor.position
        target.size=supplied_actor.size
        target.text=""

func _show_room_objects(index:int)->void:
    var pile:=host.stage.get_node_or_null("CounterMailPile") as Control
    var attic:=host.stage.get_node_or_null("AtticEntry") as Control
    if pile!=null:pile.visible=index==0
    if attic!=null:attic.visible=index==1

func _interaction_label(current:Dictionary)->String:
    match journey.token():
        "maya_fracture:0","maya_truth:1":return host._tr("看节目单","See programme")
        "rae:1":return host._tr("核对信封","Check envelope")
        "performance:1":return host._tr("听录音","Recording")
    if current.kind=="sound":return host._tr("拾起贺卡","Pick up the card")
    if current.kind=="purchase":return host._tr("买骨头","Buy bones")
    if current.get("handoff_item","")=="bone":return host._tr("南星","Nanxing")
    return host._tr("交谈","Talk") if current.kind=="talk" else host._tr("查看","Inspect")

func refresh_stage_language()->void:
    if not is_instance_valid(host.stage):return
    var attic:Button=host.stage.find_child("AtticEntry",true,false) as Button
    var board:Button=host.stage.find_child("ArthurChess",true,false) as Button
    if attic!=null:attic.text=host._tr("↑ 二楼","↑ Upstairs")
    if board!=null:board.text=host._tr("对弈","Play chess")
    if is_instance_valid(target) and active():
        var step:Dictionary=journey.current_step()
        if not step.is_empty():target.text=_interaction_label(step)

func _mount_supplied_actor()->void:
    var current:Dictionary=journey.current_step()
    var evening: bool = int(journey.state.day)==5 and journey.state.events.last_letter.done
    if current.is_empty() and not evening:return
    var speaker:String=str(current.get("speaker",""))
    var key:String=str(SuppliedCast.CHIBIS.get(speaker,""))
    var place:String=str(current.get("place",""))
    var family: String=host._street_road.family
    var visiting_xiaoliu := evening and family=="residential" and key.is_empty()
    if visiting_xiaoliu:
        key="zhou_chibi"
        place="residential"
    var at_card_table: bool = family == "community" and journey.token() == "anonymous:3" and place == "community_center"
    if at_card_table:
        key = "tarot_guest"
    elif family=="community":
        place="community_center"
        key="nanxing_happy" if journey.current_id()=="dog_gift" else ("nanxing_neutral" if journey.current_id()=="returned_mayor" else "nanxing_world")
    var arthur_at_chess:bool=speaker=="Arthur" and place=="chess_stall"
    if host._street_road.family=="postal" and int(journey.state.day)>=2 and (evening or int(journey.state.get("minute",540)) in range(600,1081)) and key.is_empty():
        arthur_at_chess=true;place="chess_stall"
    if (key.is_empty() and not arthur_at_chess) or host._street_road.family!=FAMILIES.get(place,""):return
    var height:float=AuthoredCast.NEIGHBOUR_WORLD_HEIGHT
    if key.begins_with("nanxing"):
        var actor:=host._street_road.world.get_node_or_null("NanxingWorld") as TextureRect
        if is_instance_valid(actor) and actor.get_meta("world_art","nanxing_world")!=key:
            host._street_road.ambient_figures.erase(actor)
            actor.get_parent().remove_child(actor)
            actor.queue_free()
            actor=null
        if not is_instance_valid(actor):
            actor=host._add_supplied_world_actor(host._street_road,key,"NanxingWorld",AuthoredCast.NANXING_WORLD_FOOT,height)
            actor.set_meta("world_art",key)
        supplied_actor=actor
        return
    supplied_actor=TextureRect.new();supplied_actor.name="SuppliedCampaignActor"
    if at_card_table:
        supplied_actor.texture = SuppliedCast.world_texture("res://assets/authoring/neighbours_20261109/tarot_guest.png",Rect2i(2151,165,309,750))
    elif arthur_at_chess:
        supplied_actor.texture=preload("res://scripts/rebuild/authored_dialogue_art.gd").texture("cast/resident_chibi.png")
    else:
        supplied_actor.texture=SuppliedCast.texture(key)
    supplied_actor.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    supplied_actor.mouse_filter=Control.MOUSE_FILTER_IGNORE
    supplied_actor.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    var dims:Vector2=supplied_actor.texture.get_size()*height/supplied_actor.texture.get_height()
    UI.place(supplied_actor,host._street_road.world,Rect2(Vector2(_anchor(place)-240.0-dims.x*.5,850-height),dims))
    supplied_actor.modulate=host.walker.modulate
    supplied_actor.z_index=1
    host._street_road.ambient_figures.append(supplied_actor)
    if visiting_xiaoliu:
        var talk := DailyDesk.bare(Button.new())
        talk.name="XiaoliuAtWork"
        talk.accessibility_name=host._tr("周晓六","Xiaoliu")
        talk.tooltip_text=talk.accessibility_name
        talk.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
        UI.place(talk,supplied_actor,Rect2(Vector2.ZERO,supplied_actor.size))
        talk.pressed.connect(func():
            if host.busy or is_instance_valid(host.modal):return
            host.walker.walk_to(Vector2(_anchor("residential")-105,872),func():
                _talk({"speaker":"周晓六","ambient":true,"turns":[
                    {"speaker":"周晓六","zh":"借我挡一下风。刚把第一页放到最后，那张纸就想自己走了。","en":"Block the wind for me a second? I moved the first page to the back and now it’s trying to leave altogether."},
                    {"speaker":"Anne","zh":"我按着了。你慢慢排。","en":"I’ve got it. Take your time."}]})))

func _unhandled_key_input(event:InputEvent)->void:
    if not active() or host.busy or is_instance_valid(host.modal):return
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E:
        var current:Dictionary=journey.current_step()
        if not current.is_empty() and at(current.place):
            get_viewport().set_input_as_handled();open_current()

func intercept_actor(id:String)->bool:
    if active() and not resident_present(id):return true
    if active() and has_mail_to_present() and ACTORS.has(id):
        var current:Dictionary=journey.current_step()
        if str(current.get("speaker",""))!=ACTORS[id] and not (id=="lookout" and journey.token()=="rae:1"):
            _present_letter(current,str(ACTORS[id]))
            return true
    if id=="resident":
        _talk({"speaker":"Arthur","lines":[],"ambient":true,"turns":[
            {"speaker":"Arthur","zh":"我得去摆棋摊了。今天还没人输给我呢。","en":"I'd better set up the board. Haven't beaten anyone yet today."}
        ]})
        return true
    if active():
        var current:Dictionary=journey.current_step()
        var token:String=journey.token()
        var maya_materials:=id=="bookseller" and token in ["maya_fracture:0","maya_truth:1","maya_truth:2"]
        var rae_materials:=id=="lookout" and token in ["rae:1","performance:1"]
        if (maya_materials or rae_materials) and at(str(current.place)):
            open_current()
            return true
        if current.get("kind")=="purchase" and id=="chef" and at(current.place):
            open_current()
            return true
        if current.get("kind")=="talk" and at(current.place):
            if str(current.speaker)==ACTORS.get(id,"") or (id=="BEETMAN" and journey.token()=="recipe:3"):
                open_current()
                return true
    if active() and id == "lookout" and journey.state.events.rae.done:
        var memories: Array = journey.event("rae").get("revisits", [])
        var heard := int(journey.state.flags.get("rae_memories_heard", 0))
        if heard >= 0 and heard < memories.size():
            _talk({"speaker":"Rae", "ambient":true, "revisit":heard, "turns":memories[heard]})
            return true
    if active():
        var turns := _resident_after_work(id)
        if not turns.is_empty():
            _talk({"speaker":ACTORS[id],"ambient":true,"turns":turns})
            return true
    if AMBIENT.has(id):
        var greeting:Array=AMBIENT[id]
        _talk({"speaker":ACTORS[id],"ambient":true,"turns":[
            {"speaker":ACTORS[id],"zh":greeting[0],"en":greeting[1]}
        ]})
        return true
    return false

func _resident_after_work(id: String) -> Array:
    var events: Dictionary = journey.state.events
    match id:
        "chef":
            if events.solmere.done:
                return [{"speaker":"咸鱼","zh":"Arthur 借走我的夹子，说要夹一张信纸。你看我现在怎么翻鱼。","en":"Arthur borrowed my tongs to hold a sheet of paper flat. Now watch me turn this fish."},
                    {"speaker":"Anne","zh":"用两把勺？","en":"With two spoons?"},
                    {"speaker":"咸鱼","zh":"嘘。快翻过去了。","en":"Shh. Nearly got it."}]
        "bookseller":
            if events.maya_private.done:
                return [{"speaker":"Maya","zh":"伸一下手。就托住最底下那本。","en":"Give me a hand? Just hold the bottom book."},
                    {"speaker":"Anne","zh":"这本？","en":"This one?"},
                    {"speaker":"Maya","zh":"嗯。好了。谢谢你，Anne。","en":"Mm. There we go. Thanks, Anne."}]
        "guitarist":
            if events.theo.done:
                return [{"speaker":"Theo","zh":"你把这一段再哼一次。我总把最后一个音唱早。","en":"Hum that bit again, would you? I keep coming in early on the last note."},
                    {"speaker":"Anne","zh":"我也不知道该在哪儿进。","en":"I don’t know when it comes in either."},
                    {"speaker":"Theo","zh":"那正好。咱俩各唱各的，我听听哪个顺耳。","en":"Perfect. You do yours, I’ll do mine. Let’s hear which one works."}]
        "TarotGuest":
            if events.music_home.done:
                return [{"speaker":"夏透明","zh":"我合上了，脑子里还在响。等宇星晴来，我倒要问问，怎么就偏挑了这个调子。","en":"I closed the card and it’s still playing in my head. Next time I see Yu Xingqing I’m asking why it had to be that tune."}]
        "lookout":
            if events.performance.done:
                return [{"speaker":"Anne","zh":"刚才我连咳嗽都忍着。忘了这是录下来的。","en":"I was holding in a cough just now. I forgot it was a recording."},
                    {"speaker":"Rae","zh":"我也这样。一放，手就去找琴弦了。","en":"I do that too. Soon as it starts, my fingers go looking for the strings."},
                    {"speaker":"Rae","zh":"你走里面。靠栏杆这块木板，一踩就溅一裤脚的水。","en":"Take the inside. Step on that board by the rail and you’ll get a trouser leg full of water."},
                    {"speaker":"Anne","zh":"你怎么知道？","en":"How do you know?"},
                    {"speaker":"Rae","zh":"你看我这只袜子。","en":"Look at my sock."}]
    return []

func open_current(during_passage:bool=false)->void:
    if (host.busy and not during_passage) or opening:return
    var current:Dictionary=journey.current_step()
    if current.is_empty():satchel();return
    if not at(str(current.place)):satchel();return
    host._close()
    if is_instance_valid(host.walker):host.walker.cancel();host.walker.manual_enabled=false
    if at("post_office") and _awaiting_pickup() and _morning_seen():
        _show_pile()
        return
    if current.kind=="talk" and has_mail_to_present():
        _present_letter(current)
        return
    if current.kind=="talk":_talk(current);return
    if current.kind=="purchase" or (current.get("handoff_item","")=="bone" and not journey.bone_given()):
        var root:Control = host._overlay(false,0.10)
        root.name = "CampaignBoneTrade"
        var trade := BoneTrade.new()
        UI.place(trade,root,Rect2(0,0,1600,900))
        trade.configure(self,current.kind=="purchase")
        return
    var paper:=Paper.new();host.modal=paper
    UI.place(paper,host,Rect2(0,0,1600,900));paper.configure(self,current)
    _hide_story_hint(paper)

func _present_letter(current:Dictionary,other_person:String="")->void:
    var root:Control=host._overlay(false,0.0)
    root.name="ShowCarriedLetter"
    hide_journey_note_for_closeup()
    if is_instance_valid(target) and target.visible:
        host._closeup_hidden_residents.append(weakref(target))
        target.hide()
    var item:=Button.new()
    item.name="PresentEnvelope";item.flat=true
    DailyDesk.bare(item)
    item.accessibility_name=host._tr("出示信封","Show the envelope")
    item.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    UI.place(item,root,Rect2(556,537,488,236))
    AuthoredMail.place(item,AuthoredMail.sealed_for(journey.current_id()),Rect2(0,0,488,222))
    if journey.current_id() == "anonymous":
        var address: Array = current.get("outside", [])
        if address.size() == 2:
            var inscription := UI.label(item, host._tr(address[0],address[1]),Rect2(110,152,268,61),18,DailyDesk.INK)
            inscription.add_theme_color_override("font_color",Color("51443c"))
            inscription.add_theme_font_override("font",preload("res://scripts/campaign/envelope_trace.gd").HAND)
            inscription.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var caption:=UI.label(item,item.accessibility_name,Rect2(56,233,376,44),26,DailyDesk.INK)
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.add_theme_color_override("font_outline_color",Color("513425"))
    caption.add_theme_constant_override("outline_size",4)
    item.pressed.connect(func():
        var person:String=str(current.get("speaker","")) if other_person.is_empty() else other_person
        if not journey.remember(journey.current_id(),"asked",person):
            host._show_save_problem(localized_error(journey.last_error));return
        if not other_person.is_empty():
            var words := ["我认不出这个记号。信先带着吧。","I don’t recognise that mark. You’d better hang on to the letter."]
            if journey.current_id()=="offer" and other_person=="咸鱼":
                words=["有个学生等三明治的时候也爱画。她吃完总往海阶居民楼那边走。","A student sketches while she waits for a sandwich. She always heads back towards the Sea Steps flats."]
            _talk({"speaker":person,"ambient":true,"turns":[{"speaker":person,"zh":words[0],"en":words[1]}]})
        elif at(str(current.place)):_talk(current))
    DailyDesk.bare(UI.paper_action(root,"×",Rect2(1450,42,74,62),host._dismiss_modal.bind(true)))

func _hide_story_hint(overlay:Control)->void:
    var hint:Control=host.tutorial_card
    if journey.current_id() not in CLOSING_STORY_EVENTS or not is_instance_valid(hint) or not hint.visible:return
    hint.hide()
    overlay.tree_exiting.connect(func():
        if is_instance_valid(hint):hint.show())

func _talk(current:Dictionary)->void:
    host._close()
    if is_instance_valid(host.walker):host.walker.cancel();host.walker.manual_enabled=false
    var turns:Array=current.turns
    if not current.get("ambient",false) and journey.token()=="grandmother:0":
        turns=turns.duplicate()
        turns.append({"speaker":"Mossner","zh":"你的信和今天要送的两封都在桌上。拿起来看看吧。跑完可以在镇上走走，想休息了就回来上楼。","en":"Your letter’s on the counter with the two for today’s round. Pick one up. When you’re done, take a walk around town, or come back and head upstairs."})
    var variant:Dictionary=current.get("variants",{})
    if not variant.is_empty() and journey.state.get("flags",{}).get(variant.flag)==variant.value:
        turns=variant.turns
    var pages:Dictionary={"zh":_dialogue_pages(turns,"zh"),"en":_dialogue_pages(turns,"en")}
    var dialogue:=Dialogue.new()
    dialogue.name="CampaignConversation"
    dialogue.authored_text_enabled=true
    dialogue.locale=host.preferences.values.language
    dialogue.light_source=host.walker
    host.modal=dialogue
    UI.place(dialogue,host,Rect2(0,0,1600,900))
    var portraits:Dictionary=preload("res://scripts/campaign/campaign_art.gd").get_binding("portraits",{})
    dialogue.speaker_portraits=portraits.duplicate()
    for speaker:String in portraits:
        dialogue.speaker_portraits[EN_SPEAKERS.get(speaker,speaker)]=portraits[speaker]
    var first:Dictionary=pages[dialogue.locale][0]
    var portrait:String=str(portraits.get(current.speaker,SuppliedCast.portrait_key(str(current.speaker))))
    # The approved room painting and the conversational cast are separate layers.
    # Keep Anne and the resident visible through replies and language changes.
    dialogue.configure(first.speaker,first.text,[],"courier_source.jpg",portrait)
    dialogue.set_text_rate(host.preferences.text_rate())
    dialogue.cue.connect(host.sound.play)
    if not current.get("ambient",false):_hide_story_hint(dialogue)
    dialogue.set_meta("campaign_page",0)
    var cursor:Dictionary={"language":dialogue.locale,"group":0,"part":0}
    dialogue.refresh_language=func():
        var localized:Array=pages[dialogue.locale]
        var index:int=0
        for i:int in localized.size():
            if localized[i].group==cursor.group:
                index=i
                if localized[i].part>=cursor.part:break
        cursor.language=dialogue.locale
        dialogue.set_meta("campaign_page",index)
        dialogue.set_line_immediately(localized[index].speaker,localized[index].text)
    var expected:=""
    if not current.get("ambient",false):
        dialogue.set_meta("campaign_event_id",journey.current_id())
        expected=journey.token()
    dialogue.closed.connect(host._close)
    dialogue.advanced.connect(func():
        var index:int=int(dialogue.get_meta("campaign_page"))+1
        var localized:Array=pages[cursor.language]
        if index>=localized.size():
            var error:=""
            if current.get("briefing",false):
                if _finish_briefing():return
                error=journey.last_error
            elif current.has("revisit"):
                if journey.finish_rae_memory(int(current.revisit)):
                    host._close(true)
                    return
                error=journey.last_error
            elif current.get("ambient",false):host._close(true);return
            else:
                error=complete(expected,{"heard":true},str(current.place))
                if error.is_empty():return
            # Advancing locks the dialogue until its owner supplies another
            # page. A rejected save is not a completed turn: keep this page
            # readable and re-arm its input for a retry without replaying it.
            var last:Dictionary=localized.back()
            dialogue.set_line_immediately(last.speaker,last.text)
            host._show_save_problem(localized_error(error))
            return
        var next:Dictionary=localized[index]
        cursor.group=next.group
        cursor.part=next.part
        dialogue.set_meta("campaign_page",index)
        dialogue.set_line(next.speaker,next.text))
    host.sound.play("paper")

func _dialogue_pages(turns:Array,language:String)->Array:
    var groups:Array=[]
    for turn:Dictionary in turns:
        var speaker:String=turn.speaker
        var text:String=turn[language]
        if not groups.is_empty() and groups.back().speaker==speaker:
            groups.back().text+="\n"+text
        else:
            groups.append({"speaker":speaker,"speaker_en":turn.get("speaker_en",EN_SPEAKERS.get(speaker,speaker)),"text":text})
    var result:Array=[]
    var supply=preload("res://scripts/rebuild/supplied_dialogue.gd")
    for group:int in groups.size():
        var entry:Dictionary=groups[group]
        var who:String=entry.speaker_en if language=="en" else entry.speaker
        var parts:Array=supply.paginate([{"speaker":who,"text":entry.text}])
        for part:int in parts.size():
            parts[part].group=group
            parts[part].part=part
        result.append_array(parts)
    return result

func complete(expected:String,answer:Dictionary,place:String)->String:
    if not at(place):return "请回到这封信所对应的地点。"
    var error:String=journey.submit(expected,answer,place)
    if not error.is_empty():return error
    var quiet_story:=expected.get_slice(":",0) in CLOSING_STORY_EVENTS
    if expected=="somewhere:1":
        host.sound.play("snap")
    elif not quiet_story and expected!="grandmother:2":
        host.sound.play("paper")
    if expected=="grandmother:0":hand_over_batch=true
    sync_time()
    host._save()
    var next:Dictionary=journey.current_step()
    var delivery:Dictionary=journey.delivery_record(expected)
    if not delivery.is_empty():
        host._close();mount()
        var root:Control=host._overlay(false,0.0)
        root.name="DeliveryAcknowledgement"
        var receipt:=DeliveryReceipt.new()
        UI.place(receipt,root,Rect2(0,0,1600,900))
        receipt.configure(host,delivery)
        receipt.acknowledged.connect(func():_show_next_step(next))
    elif quiet_story:
        host._change_scene(func():_show_next_step(next,true))
    else:
        _show_next_step(next)
    return ""

func _show_next_step(next:Dictionary,in_passage:bool=false)->void:
    if not in_passage:host._close()
    mount()
    if not next.is_empty() and next.kind=="talk":
        # Arriving or finishing another task never speaks for the player.
        if not has_mail_to_present():host._say(journey_note(next,host.preferences.values.language=="en"))
        return
    if not next.is_empty() and at(next.place):
        if in_passage:open_current(true)
        else:open_current.call_deferred()
    elif journey.state.finished:
        return
    elif journey.day_complete():
        host._say(journey_rest_note())
    else:
        host._say(journey_note(next,host.preferences.values.language=="en"))

func journey_rest_note()->String:
    if journey.state.finished:
        return host._tr("这一趟送完了。路上的事都记在本子里。","My rounds are done. I’ve written them down in my journal.")
    if at("post_office"):
        return host._tr("今天的信送完了。可以出门走走，想休息了就从右边房间上楼。","The round is done. I can take a walk or go upstairs from the workroom to rest.")
    return host._tr("今天的信送完了。可以在镇上逛逛，也可以回邮局上楼歇一会儿。","The round is done. I can wander a while or go back upstairs at the post office.")

func _satchel_action(current:Dictionary)->String:
    if not at(current.place):return host._tr("看地图","Open map")
    if current.get("handoff_item","")=="bone" and not journey.bone_given():
        return host._tr("把骨头交给南星","Give Nanxing a bone")
    match str(current.kind):
        "talk":
            var who := str(current.speaker)
            if who=="Anne":return host._tr("在柜台边待一会儿","Stay a moment")
            return host._tr("找 %s 说话" % who,"Talk to %s" % EN_SPEAKERS.get(who,who))
        "inspect":return host._tr("拿起来看","Take a closer look")
        "read":return host._tr("展开信纸","Read the letter")
        "sort", "order":return host._tr("摊开核对","Lay it out")
        "choice":return host._tr("想想怎么处理","Decide what to do")
        "sequence":return host._tr("放到手边","Set it on the table")
        "pack":return host._tr("装进去","Pack it up")
        "strike":return host._tr("摊开原稿","Open the draft")
        "sound":return host._tr("去看看贺卡","Look at the card")
        "cook":return host._tr("试做一份","Make a small batch")
        "listen":return host._tr("听录音","Listen to the recording")
        "write":return host._tr("拿张信纸","Take a sheet of paper")
        "purchase":return host._tr("买骨头","Buy bones")
    return host._tr("接着做","Continue")

func hide_journey_note_for_closeup()->void:
    var guide:Control = host.tutorial_card
    if is_instance_valid(guide) and guide.visible:
        host._closeup_hidden_residents.append(weakref(guide))
        guide.hide()

func _satchel_button(parent:Control,caption:String,rect:Rect2,callback:Callable,over_scene:bool=false)->Button:
    var button := UI.button(parent,caption,rect,callback)
    var empty := StyleBoxEmpty.new()
    for state:String in ["normal","hover","pressed","hover_pressed","disabled"]:
        button.add_theme_stylebox_override(state,empty)
    var ink := UI.PAPER if over_scene else UI.INK
    var hover := Color("ffe1ab") if over_scene else Color("916041")
    button.add_theme_color_override("font_color",ink)
    button.add_theme_color_override("font_focus_color",ink)
    for state:String in ["font_hover_color","font_pressed_color","font_hover_pressed_color"]:
        button.add_theme_color_override(state,hover)
    if over_scene:
        button.add_theme_color_override("font_outline_color",Color("3b342c"))
        button.add_theme_constant_override("outline_size",4)
    return button

func _resume_from_bag()->void:
    var current:Dictionary=journey.current_step()
    if current.get("kind","")=="talk" and host.view=="world":
        host._close(true)
        return
    open_current()

func _bag_letters(bag:Control)->void:
    var held:Array[String]=[]
    for id:String in journey.state.events:
        var progress:Dictionary=journey.state.events[id]
        if progress.get("collected",false) and not progress.done:held.append(id)
    for i in held.size():
        var id:String=held[i]
        var words:Array=DailyDesk.LABELS[id]
        var label:String=words[1 if host.preferences.values.language=="en" else 0]
        var letter:=Button.new();letter.name="BagLetter_"+id
        letter.flat=true;DailyDesk.bare(letter)
        letter.accessibility_name=label if not label.is_empty() else host._tr("无名信封","Unmarked envelope")
        letter.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
        UI.place(letter,bag,Rect2(279+i*55,279+i*7,155,78))
        letter.rotation=-.10+float(i)*.049
        if id=="grandmother":
            var cut:=AtlasTexture.new();cut.atlas=preload("res://scripts/campaign/campaign_art.gd").texture("grandmother_closed")
            cut.region=Rect2(165,490,1170,850)
            var mail:=UI.texture(letter,"",Rect2(0,0,155,78));mail.texture=cut;mail.mouse_filter=Control.MOUSE_FILTER_IGNORE
        else:
            var role:=AuthoredMail.sealed_for(id)
            AuthoredMail.place(letter,role,Rect2(0,0,155,78))
            if role=="ordinary_closed":UI.label(letter,label,Rect2(11,20,130,32),15,Color("4d4138"))
        letter.pressed.connect(func():
            if not journey.select(id):
                host._show_save_problem(localized_error(journey.last_error));return
            mount()
            var selected:Dictionary=journey.current_step()
            if selected.place=="post_office" and at("post_office"):open_current()
            else:satchel())

func satchel()->void:
    if not active():return
    var current:Dictionary=journey.current_step()
    var root:Control=host._overlay(true,0.15);root.name="CampaignSatchel"
    hide_journey_note_for_closeup()
    var bag:=TextureRect.new();bag.name="OpenedBackpackArtwork"
    bag.texture=load("res://assets/authoring/backpack_20261204/backpack_open_cw90.png") as Texture2D
    bag.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;bag.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    bag.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;bag.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(bag,root,Rect2(18,24,910,850))
    _bag_letters(bag)
    var count:int = journey.bone_count()
    if count>0:
        BoneTrade._bone(bag,Rect2(197,414,94,43)).name="BagBones"
        BoneTrade._caption(bag,"× %d" % count,Rect2(186,460,119,32),21).name="ItemQuantity"
    var photos := _satchel_button(bag,host._tr("照片","Photos"),Rect2(188,528,115,92),func():
        host._bag_photos_visible=true
        host._bag())
    photos.name="SatchelPhotos"
    var recordings := _satchel_button(bag,host._tr("录音","Recordings"),Rect2(335,528,115,92),host._bag_recordings)
    recordings.name="SatchelRecordings"
    recordings.add_theme_font_size_override("font_size",18)

    var note:=UI.place(Control.new(),root,Rect2(885,310,595,256))
    note.name="MailbagNote"
    var header:String = host._tr("第 %d 日 · 邮袋","Day %d · Mailbag") % int(journey.state.day)
    var title := UI.label(note,header,Rect2(0,0,595,52),31,UI.PAPER)
    title.add_theme_color_override("font_outline_color",Color("3b342c"))
    title.add_theme_constant_override("outline_size",4)
    var copy:String = journey_rest_note() if current.is_empty() else journey_note(current,host.preferences.values.language=="en")
    var signed_receipt:bool=journey.current_id()=="mayor" and not journey.delivery_record("mayor:4").is_empty()
    if signed_receipt:copy=host._tr("已签收 · 回执待归档\n","Signed · Receipt awaiting filing\n")+copy
    var instructions := UI.body(note,copy,Rect2(0,66,595,110),26)
    if signed_receipt:instructions.name="SignedReceiptStatus"
    instructions.add_theme_color_override("default_color",UI.PAPER)
    instructions.add_theme_color_override("font_outline_color",Color("3b342c"))
    instructions.add_theme_constant_override("outline_size",4)
    var action:Button
    if not current.is_empty():
        var here := at(current.place)
        action=_satchel_button(note,_satchel_action(current),Rect2(0,184,595,54),_resume_from_bag if here else host._map,true)
    elif not journey.state.finished:
        var here := at("post_office")
        var caption: String = host._tr("上二楼","Go upstairs") if here else host._tr("看地图","Open map")
        action=_satchel_button(note,caption,Rect2(0,184,595,54),open_attic if here else host._map,true)
    if action!=null:
        action.name="CampaignNext"
        action.alignment=HORIZONTAL_ALIGNMENT_LEFT
    _satchel_button(root,"×",Rect2(1470,63,54,52),host._dismiss_modal.bind(true),true).name="CloseBag"

func journal()->void:
    var root:Control=host._overlay();root.name="CampaignJournal"
    var paper:=UI.panel(root,Rect2(300,100,1000,700),Color("faf3e5"))
    UI.label(paper,host._tr("小镇手记","Town journal"),Rect2(45,25,520,60),31)
    if journey.state.evidence.has("notebook"):
        UI.paper_action(paper,host._tr("外婆的第一封信","Grandma’s first letter"),Rect2(565,28,310,56),_reread_grandma).name="KeptGrandmaLetter"
    UI.button(paper,"×",Rect2(905,20,60,58),host._dismiss_modal.bind(true))
    var text:=""
    for completed:String in State.DELIVERY_MILESTONES:
        var receipt:Dictionary=journey.delivery_record(completed)
        if not receipt.is_empty():
            text+=host._tr("投递回执 · %s\n%s\n\n","Delivered · %s\n%s\n\n")%[receipt.recipient_en if host.preferences.values.language=="en" else receipt.recipient,receipt.proof_en if host.preferences.values.language=="en" else receipt.proof]
    var english:bool=host.preferences.values.language=="en"
    for entry:Dictionary in journey.state.journal:
        var item:Dictionary=journey.event(str(entry.get("id","")))
        var title:String=str(item.get("title_en","Mail record")) if english else str(entry.title)
        var note:String=str(item.get("memory_en","")) if english else str(entry.text)
        text+=host._tr("第 %d 日 · %s\n%s\n\n","Day %d · %s\n%s\n\n")%[int(entry.day),title,note]
    var translated:Dictionary={}
    if english:
        for item:Dictionary in journey.catalog.events:
            for step:Dictionary in item.steps:translated.merge(step.get("gives_en",{}),true)
    if has_mail_to_present():
        var guess:String=journey.work(journey.current_id()).get("hypothesis","")
        if not guess.is_empty():
            var names:Array=preload("res://scripts/rebuild/final_paper_map.gd").DESTINATION_NAMES.get(guess,[guess,guess])
            text+=host._tr("我想去%s问问。","My hunch: ask at %s.")%str(names[1 if english else 0])+"\n\n"
    var observed:Dictionary=preload("res://data/campaign/inspection_pages.json").data
    for id:String in journey.state.events:
        var progress:Dictionary=journey.state.events[id]
        var records:Array=[]
        for saved_index:String in progress.choices:
            var observation:Dictionary=observed.get(id+":"+saved_index,{})
            for seen_page in progress.choices[saved_index].get("seen",[]):
                if int(seen_page)<observation.get("pages",[]).size():
                    records.append(observation.pages[int(seen_page)].note[1 if english else 0])
        if not records.is_empty():text+="\n"+"\n".join(records)+"\n"
    var full_records:=""
    for key:String in journey.state.evidence:
        var record:String=str(translated.get(key,"")) if english else str(journey.state.evidence[key])
        if record.is_empty():continue
        full_records+=record+"\n\n"
        text+="· "+_journal_excerpt(record)+"\n"
    if text.is_empty():text=host._tr("路上遇到的人和收到的信，会记在这里。","The people I meet and the letters I receive go here.")
    UI.body(paper,text,Rect2(45,105,905,450),25)
    if not full_records.is_empty():
        UI.button(paper,host._tr("翻看信件记录","Read the notes"),Rect2(730,594,220,60),func():host._sheet(host._tr("信件记录","Mail notes"),full_records,[]))
    if int(journey.state.day)>=3 and journey.available("anonymous") and not journey.state.events.anonymous.done:
        UI.button(paper,host._tr("看看那三封匿名信","Three unsigned letters"),Rect2(45,594,280,60),func():
            if journey.select("anonymous"):mount();satchel())
    if journey.state.evidence.has("performance"):
        UI.button(paper,host._tr("听演出录音","Hear the recording"),Rect2(340,594,230,60),replay_recording)
    UI.button(paper,host._tr("回邮袋","Back to the mailbag"),Rect2(45,650,905,48),func():journey.state.selected="";journey.save();mount();satchel())

func _reread_grandma()->void:
    host._close()
    var paper:=Paper.new();host.modal=paper
    UI.place(paper,host,Rect2(0,0,1600,900))
    paper.configure(self,journey.event("grandmother").steps[3],true)

func localized_error(message:String)->String:
    if host.preferences.values.language!="en" or message.is_empty():return message
    return {
        "这一步已经变化，请重新查看。":"This step has changed. Take another look.",
        "先到信件所指的地点，再完成这一步。":"Go to the location on the letter first.",
        "还有记录尚未核对，可以在本子里查看。":"There's still a clue to check. Look in the notebook.",
        "先把骨头交给南星。":"Give Nanxing the bone first.",
        "还有一页没有看过。":"There is still a page to read.",
        "先听完这段交谈。":"Hear the conversation through first.",
        "请选择一个处理方向。":"Choose how to handle this item.",
        "记录还对不上，再看看信封上的信息。":"That doesn't match the record. Check the envelope again.",
        "还有物件没有装好。":"There are still items to pack.",
        "摆放位置无效。":"That position won't work.",
        "物件要完整放进箱内。":"Fit the whole item inside the box.",
        "物件重叠了，挪开一点再封装。":"The items overlap. Move them apart before sealing the box.",
        "按物件当前状态继续操作。":"Check the item and try the next step again.",
        "味道还没对上，再看看菜摊记录，可以重新试做。":"The taste is off. Check the market notes and try another batch.",
        "这一份还没有完成。":"This batch isn't finished yet.",
        "录音还在播放。":"The recording is still playing.",
        "划改位置无效。":"That line can't be crossed out.",
        "写下一句话就好。":"Write at least one line.",
        "这张纸最多容纳两千字。":"This sheet can hold up to 2,000 characters.",
        "先写上收件人。":"Add a recipient first.",
        "走近声音的来源，再拿起贺卡。":"Go closer to the sound and pick up the card.",
        "旅程记录暂时无法读取，原文件已保留。":"The original save is safe, but the journey couldn't be loaded.",
    }.get(message,"This step couldn't be saved or completed. Please try again.")

func _journal_excerpt(value:String)->String:
    var one_line:String=value.replace("\n"," ").strip_edges()
    var stop:int=one_line.find(". " if host.preferences.values.language=="en" else "。")
    if stop>=0:one_line=one_line.left(stop+1)
    if one_line.length()>54:one_line=one_line.left(53)+"…"
    return one_line

func open_attic()->void:
    if host.busy:return
    if host.view!="post_office_room" or not journey.state.evidence.has("attic_key"):return
    host._change_scene(_build_loft)

func _build_loft()->void:
    host._new_stage("postal_loft")
    var loft:=preload("res://scripts/campaign/postal_loft.gd").new()
    UI.place(loft,host.stage,Rect2(0,0,1600,900));loft.configure(self)
    host.sound.set_location("post_office",int(host.core.state.minute),true)
    persist()

func _sleep()->void:
    if not journey.sleep():host._show_save_problem(localized_error(journey.last_error));return
    journey.state.minute=540
    host.core.state.minute=540
    host._change_scene(func():
        host._post_office_room()
        if persist():_morning_handoff())

func _chess_open() -> bool:
    var current: Dictionary = journey.current_step()
    var minute := int(journey.state.get("minute",540))
    if int(journey.state.day)==5 and journey.state.events.last_letter.done:return true
    return (current.get("speaker","")=="Arthur" and current.get("place","")=="chess_stall") or (minute>=600 and minute<=1080)

func open_chess()->void:
    if not _chess_open():
        host._say(host._tr("棋子收起来了。Arthur 通常十点到傍晚在这里摆摊。","The pieces are put away. Arthur sets up here from ten until early evening."))
        return
    host._close()
    if is_instance_valid(host.walker):host.walker.cancel();host.walker.manual_enabled=false
    var board:=preload("res://scripts/campaign/arthur_board.gd").new()
    host.modal=board;UI.place(board,host,Rect2(0,0,1600,900));board.configure(self)

func replay_recording()->void:
    var root:Control=host._overlay()
    root.name="SavedRaeRecording"
    var sleeve:=UI.stationery(root,Rect2(448,294,704,312))
    UI.label(sleeve,host._tr("Rae 的录音","Rae’s recording"),Rect2(32,26,548,46),30,Color("435b57"))
    var close:=UI.paper_action(sleeve,"×",Rect2(630,23,46,46),host._dismiss_modal.bind(true))
    close.name="CloseRaeRecording"
    var inset:=UI.panel(sleeve,Rect2(32,89,640,191),Color("f0e1c6"))
    inset.add_theme_stylebox_override("panel",UI.style(Color("f0e1c6"),Color("e1cfad"),12))
    var recorder_art:=UI.texture(inset,"res://assets/authoring/quickbar_20261106/recorder.png",Rect2(24,28,144,124))
    recorder_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    UI.label(inset,host._tr("吉他演奏","Guitar recording"),Rect2(184,30,426,38),24,Color("634f3a"))
    var recording:=StoryRecording.new()
    UI.place(recording,inset,Rect2(184,90,434,72))
    recording.configure(host.sound,host.preferences.values.language)

func _process(delta:float)->void:
    if not active() or host.view!="world" or not is_instance_valid(host.walker):return
    var current:Dictionary=journey.current_step()
    var place:=""
    if current.get("kind")=="sound":place=str(current.place)
    elif journey.token() == "music_home:0":place="lookout"
    elif journey.state.evidence.has("music_delivered"):place="tarot_shop"
    if place.is_empty() or host._street_road.family!=FAMILIES.get(place,""):return
    var distance:float=absf(host.walker.foot.x-_anchor(place))
    if distance>1300 or is_instance_valid(host.modal):return
    tune_clock-=delta
    if tune_clock<=0:
        tune_clock=.6 if tune_note%4!=3 else 1.2
        music.pitch_scale=[1.0,1.25,1.5,1.125][tune_note%4]
        music.volume_db=linear_to_db(clampf(1.0-distance/1300.0,.01,1.0)*.22)
        music.play();tune_note+=1
