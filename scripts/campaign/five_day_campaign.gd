extends Node
const State=preload("res://scripts/campaign/five_day_state.gd")
const Paper=preload("res://scripts/campaign/campaign_paper.gd")
const BoneTrade=preload("res://scripts/campaign/campaign_bone_trade.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Dialogue=preload("res://scripts/rebuild/scene_dialogue.gd")
const Arrival=preload("res://scripts/rebuild/street_arrival.gd")
const SuppliedCast=preload("res://scripts/rebuild/supplied_character_art.gd")
const NAMES={"post_office":"邮局工作桌","community_center":"社区中心","residential":"海阶居民楼","food_truck":"餐车","record_store":"唱片店","market":"菜摊","chess_stall":"树下棋摊","tarot_shop":"塔罗店","bookstore":"书店","lookout":"观景台"}
const FAMILIES={"community_center":"community","food_truck":"community","market":"community","residential":"residential","lookout":"residential","chess_stall":"postal","bookstore":"postal","tarot_shop":"coastal","record_store":"coastal"}
const ACTORS={"community":"cici","chef":"咸鱼","record_clerk":"Xanni","bookseller":"Maya","lookout":"Rae","FoodTruckGuest":"尘缘","TarotGuest":"夏透明","Siri":"Siri","Naonao":"闹闹"}
const EN_SPEAKERS={"周晓六":"Xiaoliu","咸鱼":"Xianyu","尘缘":"Chenyuan","夏透明":"Xia Touming","宇星晴":"Yu Xingqing","冥冥":"Mingming","闹闹":"Naonao","巫巫":"cici","邻居":"Neighbor","小孩":"Child","Arthur":"Arthur","Mossner":"Mossner","Maya":"Maya","Rae":"Rae","Xanni":"Xanni","Theo":"Theo","BEETMAN":"BEETMAN","Anne":"Anne","cici":"cici"}
const JOURNEY_NOTES := {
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
    "cat_letter:2": ["邻居的话听过了。还有办法认出这封信吗？", "I’ve asked the neighbour. Is there another way to identify the letter?"],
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
    "blank:0": ["信封里夹着一小件东西，先拿出来看看。", "Something small is tucked inside. Take a look."],
    "blank:1": ["看看餐车前的来客，谁和信封上写的对得上？", "Look at the people by the food truck. Who fits the note?"],
    "maya_fracture:0": ["翻翻书店那份演出资料，记下日期。", "Look through the show notes at the bookshop and note the date."],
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
    "performance:1": ["在栏杆边，听完 Rae 留下的那段录音。", "Listen to Rae’s recording by the railing."],
    "somewhere:0": ["轮到我写一封信了。", "My turn to write a letter."],
    "somewhere:1": ["把自己的信折好，装进信封。", "Fold my letter and put it in an envelope."]
}
const EVENT_LEADS={
    "grandmother":{"zh":"信封底下还压着一张旧便签。上面只写着：先看信，再问人。","en":"An old note is tucked under the envelope. It says: read the letter before asking around."},
    "mayor":{"zh":"回执边上沾着一小撮狗毛，爪印落在名字下面。","en":"A little dog hair is stuck to the receipt. The paw print sits below the name."},
    "offer":{"zh":"外封的 Congratulations 很醒目。名字印得没错，内容却不是入职。","en":"The word Congratulations is loud on the envelope. The name is right, but it is not a job offer."},
    "portfolio":{"zh":"文件夹里还缺最后一页。简历的名字那一行，被人用手压平了。","en":"The folder is still missing its last page. Someone has pressed the name line flat."},
    "xanni":{"zh":"照片边角卷了。外婆站在最后一排，旁边的人笑得有点歪。","en":"The photo has a curled corner. Your grandmother is in the back row, next to someone with a crooked smile."},
    "music_found":{"zh":"长椅下面还留着一小段音乐。有人刚把贺卡落在这里。","en":"A short tune is still playing under the bench. Someone has just left the card behind."},
    "returned_mayor":{"zh":"退件上盖了三次章，最后一次压过了地址。","en":"The returned mail has three stamps. The last one covers part of the address."},
    "cat_letter":{"zh":"封口有两种爪印。信封没有署名，字却写得很整齐。","en":"There are two kinds of paw marks on the seal. The envelope is unsigned, but the writing is neat."},
    "food_application":{"zh":"信里列了小鱼干、薯条和面包边。收件人一栏只画了几只爪子。","en":"The list asks for fish treats, fries, and bread ends. The recipient line has only paw marks."},
    "theo":{"zh":"生日卡上的日期改过两次。字很小，笔压却很重。","en":"The date on the birthday card was changed twice. The writing is small and pressed hard."},
    "recipe":{"zh":"菜谱缺了一行。南星知道那道味道。","en":"One line is missing from the recipe. Nanxing knows that taste."},
    "tarot_damage":{"zh":"包裹从侧边裂开，里面的牌没有散出来。","en":"The parcel split along one side. The cards inside stayed put."},
    "war_letter":{"zh":"旧地址还在用。寄件人的称呼换过一遍。","en":"The old address is still being used. The sender changed the way they signed it."},
    "cici_forward":{"zh":"这封信又回来了。转寄栏里留着同一个人的笔迹。","en":"The letter has come back again. The forwarding line is in the same handwriting."},
    "future_self":{"zh":"外婆给未来写信，日期只写了“以后”。","en":"Your grandmother wrote to the future. The date only says “later.”"},
    "blank":{"zh":"空信封也占着格位。封口没有拆过。","en":"The empty envelope still has a slot. Its seal has not been opened."},
    "maya_fracture":{"zh":"两份记录都写着同一天，结论却不一样。","en":"Both records carry the same date. Their conclusions do not match."},
    "anonymous":{"zh":"三封无署名信的纸张不一样，折痕却很像。","en":"The three unsigned letters use different paper, but the folds are alike."},
    "maya_truth":{"zh":"标题已经印出来，正文被留在未刊的那一页。","en":"The headline was printed. The body was left on the page that never ran."},
    "old_quarrel":{"zh":"这场争吵隔了很久才寄出来。收件地址写得很慢。","en":"The argument was mailed long after it happened. The address was written slowly."},
    "maya_private":{"zh":"这封信没有走公开地址。信纸边上写着“请勿转交”。","en":"This letter did not use a public address. The edge says “do not forward.”"},
    "visible":{"zh":"申请表有两格没填。写满的经历反而被划掉了一行。","en":"Two boxes on the application are blank. One full line has been crossed out."},
    "solmere":{"zh":"信写给 Solmere，没有写要谁回信。","en":"The letter is addressed to Solmere. It does not say who should answer."},
    "rae":{"zh":"旧信夹着一段旋律，纸边有演出场地的折痕。","en":"A melody is tucked into the old letter. The paper is folded where the venue was written."},
    "radio":{"zh":"收音机缺一个小零件。桌上留着等它响的便签。","en":"The radio is missing a small part. A note on the desk says to wait for it."},
    "dog_gift":{"zh":"礼盒里只差一件。南星会认得那件东西。","en":"The gift box is missing one thing. Nanxing will know it."},
    "music_home":{"zh":"会响的卡片没人签名。第一句旋律却很熟。","en":"The musical card is unsigned. Its first few notes are familiar."},
    "cover_letter":{"zh":"求职信有几句太标准。删掉后，剩下的才像她自己。","en":"A few lines in the cover letter sound too standard. What remains sounds like her."},
    "last_letter":{"zh":"最后一封信只写了日期，没有催回信。","en":"The last letter has only a date. It does not ask for a reply."},
    "performance":{"zh":"录音停在掌声之前。有人把整晚保存下来了。","en":"The recording stops just before the applause. Someone kept the whole night."},
    "somewhere":{"zh":"信纸最下面空着一行。那一行留给你自己。","en":"There is one blank line at the bottom. It is yours."}
}
const KIND_LEADS={
    "talk":{"zh":"先听人把话说完。","en":"Let them finish."},
    "inspect":{"zh":"信封两面都有东西。","en":"There is something on both sides."},
    "read":{"zh":"读完再动手。","en":"Read it before touching anything."},
    "choice":{"zh":"两个办法都像办法。先看看手里那件东西。","en":"Both options look possible. Check what is in your hand."},
    "sort":{"zh":"先把这些放在一起，看日期。","en":"Put these together first. Check the dates."},
    "pack":{"zh":"别硬塞。先让大件进去。","en":"Do not force it. Put the larger piece in first."},
    "sequence":{"zh":"顺序会影响纸面留下什么。","en":"The order changes what stays on the paper."},
    "order":{"zh":"四步都在桌上，按你看到的顺序做。","en":"All four steps are on the desk. Follow what you see."},
    "cook":{"zh":"味道和记录要一起对。","en":"Check the taste against the note."},
    "listen":{"zh":"先听完整一遍。","en":"Listen all the way through once."},
    "strike":{"zh":"删掉一句，看看剩下的像不像她。","en":"Cross out one line. See if the rest sounds like her."},
    "write":{"zh":"先留空，想清楚再写。","en":"Leave it blank for now."}
}
var host:Control
var journey:RefCounted=State.new()
var target:Button
var music:AudioStreamPlayer
var tune_clock:=0.0
var tune_note:=0
var opening:=false
var supplied_actor:TextureRect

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
        host._show_save_problem(journey.last_error)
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
    var specific: Array = JOURNEY_NOTES.get(journey.token(), [])
    if not specific.is_empty():return specific[language_index]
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
    if not journey.load_journey():host._show_save_problem(journey.last_error);return false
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
    if is_instance_valid(supplied_actor):
        supplied_actor.get_parent().remove_child(supplied_actor);supplied_actor.queue_free()
    supplied_actor=null
    if host.view=="world":_mount_supplied_actor()
    if host.view=="world" and host._street_road.family=="postal" and int(journey.state.day)>=2:
        if host._street_road.world.get_node_or_null("ArthurChess")==null:
            var board:=UI.button(host._street_road.world,"对弈",Rect2(570,598,140,55),func():
                if host.busy or is_instance_valid(host.modal):return
                host.walker.walk_to(Vector2(645,872),open_chess))
            board.name="ArthurChess";board.z_index=3
    if host.view=="post_office_room":
        var old:Node=host.stage.get_node_or_null("AtticEntry")
        if old!=null:old.queue_free()
        if journey.state.evidence.has("attic_key"):
            var attic:=UI.button(host.stage,"↑ 二楼",Rect2(1330,113,170,54),open_attic)
            attic.name="AtticEntry";attic.z_index=3
            attic.visible=host.post_office_room_index==1
            var room:Node=host.stage.get_node_or_null("PostOfficeInterior")
            if room!=null:room.room_changed.connect(func(index:int):attic.visible=index==1)
        return
    var current:Dictionary=journey.current_step()
    if current.is_empty() or host.view!="world":return
    var place:String=current.place
    if host._street_road.family!=FAMILIES.get(place,""):return
    var label:="交谈" if current.kind=="talk" else "查看"
    if current.kind=="sound":label="拾起贺卡"
    if current.kind=="purchase":label=host._tr("买骨头","Buy bones")
    elif current.get("handoff_item","")=="bone":label=host._tr("南星","Nanxing")
    target=UI.button(host._street_road.world,label,Rect2(_anchor(place)-60,670,140,55),func():
        if host.busy or is_instance_valid(host.modal):return
        host.walker.walk_to(Vector2(_anchor(place),872),open_current))
    target.name="CampaignInteract";target.z_index=3
    if is_instance_valid(supplied_actor) and (SuppliedCast.CHIBIS.has(str(current.get("speaker",""))) or current.get("handoff_item","")=="bone"):
        target.position=supplied_actor.position+Vector2(supplied_actor.size.x*.5-70,-65)

func _mount_supplied_actor()->void:
    var current:Dictionary=journey.current_step()
    if current.is_empty():return
    var speaker:String=str(current.get("speaker",""))
    var key:String=str(SuppliedCast.CHIBIS.get(speaker,""))
    var place:String=str(current.place)
    if host._street_road.family=="community":
        place="community_center"
        key="nanxing_happy" if journey.current_id()=="dog_gift" else ("nanxing_neutral" if journey.current_id()=="returned_mayor" else "nanxing_smile")
    if key.is_empty() or host._street_road.family!=FAMILIES.get(place,""):return
    if key.begins_with("nanxing"):
        var existing:=host._street_road.world.get_node_or_null("NanxingWorld") as TextureRect
        if is_instance_valid(existing):
            existing.texture=SuppliedCast.texture(key)
            supplied_actor=existing
            return
    supplied_actor=TextureRect.new();supplied_actor.name="SuppliedCampaignActor"
    supplied_actor.texture=SuppliedCast.texture(key)
    supplied_actor.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    supplied_actor.mouse_filter=Control.MOUSE_FILTER_IGNORE
    supplied_actor.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    var height:=240.0 if key.begins_with("nanxing") else 310.0
    var dims:Vector2=supplied_actor.texture.get_size()*height/supplied_actor.texture.get_height()
    var offset:=210.0 if key.begins_with("nanxing") else -240.0
    UI.place(supplied_actor,host._street_road.world,Rect2(Vector2(_anchor(place)+offset-dims.x*.5,850-height),dims))
    supplied_actor.modulate=host.walker.modulate
    supplied_actor.z_index=1
    host._street_road.ambient_figures.append(supplied_actor)

func _unhandled_key_input(event:InputEvent)->void:
    if not active() or host.busy or is_instance_valid(host.modal):return
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E:
        var current:Dictionary=journey.current_step()
        if not current.is_empty() and at(current.place):
            get_viewport().set_input_as_handled();open_current()

func intercept_actor(id:String)->bool:
    if not active():return false
    var current:Dictionary=journey.current_step()
    if current.get("kind")=="purchase" and id=="chef" and at(current.place):
        open_current()
        return true
    if current.get("kind")=="talk" and str(current.speaker)==ACTORS.get(id,"") and at(current.place):
        open_current();return true
    var greetings:Dictionary={"chef":"今天的锅还热着。你先忙，想吃点东西时再过来。","community":"柜台还开着。要核对收件信息，可以把信封拿过来。","bookseller":"我在整理书。你想坐一会儿也可以。","lookout":"今天能看见很远的海面。","grocer":"菜还新鲜，晚点收摊。","TarotGuest":"卡片先放在这里。你慢慢走。","Siri":"Siri 看了看你，把尾巴收回菜筐旁。","Naonao":"棋摊那边还有空位。"}
    if greetings.has(id):
        _talk({"speaker":ACTORS[id],"lines":[greetings[id]],"place":host._nearest_landmark(),"ambient":true})
        return true
    return false

func open_current(during_passage:bool=false)->void:
    if (host.busy and not during_passage) or opening:return
    var current:Dictionary=journey.current_step()
    if current.is_empty():satchel();return
    if not at(str(current.place)):satchel();return
    host._close()
    if is_instance_valid(host.walker):host.walker.cancel();host.walker.manual_enabled=false
    if current.kind=="talk":_talk(current);return
    if current.kind=="purchase" or (current.get("handoff_item","")=="bone" and not journey.bone_given()):
        var root:Control = host._overlay(false)
        root.name = "CampaignBoneTrade"
        var trade := BoneTrade.new()
        UI.place(trade,root,Rect2(0,0,1600,900))
        trade.configure(self,current.kind=="purchase")
        return
    var paper:=Paper.new();host.modal=paper
    UI.place(paper,host,Rect2(0,0,1600,900));paper.configure(self,current)

func _talk(current:Dictionary)->void:
    host._close()
    if is_instance_valid(host.walker):host.walker.cancel();host.walker.manual_enabled=false
    var lines:Array=current.lines.duplicate()
    var variant:Dictionary=current.get("variants",{})
    if not variant.is_empty() and journey.state.flags.get(variant.flag)==variant.value:lines=variant.lines.duplicate()
    # Use the retained authored notebook renderer and the correct available portrait.
    var pages:Array=[]
    var turns:Array=current.get("turns",[])
    if turns.is_empty():
        if host.preferences.values.language=="en":
            turns.append({"speaker":str(current.speaker),"speaker_en":str(EN_SPEAKERS.get(str(current.speaker),current.speaker)),"zh":"","en":"No words have been written here yet."})
        else:
            for text:String in lines:turns.append({"speaker":str(current.speaker),"zh":text})
    var grouped:Array=[]
    for turn:Dictionary in turns:
        var language_is_english:bool=host.preferences.values.language=="en"
        var speaker_key:=str(turn.get("speaker_en",EN_SPEAKERS.get(str(turn.speaker),turn.speaker))) if language_is_english else str(turn.speaker)
        var source_text:=str(turn.get("en","")) if language_is_english else str(turn.get("zh",turn.get("text","")))
        if not grouped.is_empty() and str(grouped.back().speaker)==speaker_key:
            grouped.back().text+="\n"+source_text
        else:
            grouped.append({"speaker":speaker_key,"text":source_text})
    for turn:Dictionary in grouped:
        var english:bool=host.preferences.values.language=="en"
        var text:String=str(turn.text)
        var person:String=str(turn.speaker)
        if english and (_contains_cjk(text) or text.strip_edges().is_empty()):
            text="No words have been written here yet."
        if english and _contains_cjk(person):person="Narrator"
        var divided:Array=preload("res://scripts/rebuild/supplied_dialogue.gd").paginate([{"speaker":person,"text":text}])
        pages.append_array(divided)
    var dialogue:=Dialogue.new();dialogue.name="CampaignConversation"
    dialogue.authored_text_enabled=true;dialogue.locale=host.preferences.values.language
    dialogue.light_source=host.walker;host.modal=dialogue
    UI.place(dialogue,host,Rect2(0,0,1600,900))
    var portraits:Dictionary=preload("res://scripts/campaign/campaign_art.gd").get_binding("portraits",{})
    var portrait:String=str(portraits.get(current.speaker,""))
    dialogue.configure(str(pages[0].speaker),str(pages[0].text),[],"courier_source.jpg",portrait)
    dialogue.set_text_rate(host.preferences.text_rate());dialogue.cue.connect(host.sound.play)
    dialogue.set_meta("campaign_page",0)
    dialogue.set_meta("campaign_event_id",journey.current_id())
    var expected:String=journey.token()
    dialogue.closed.connect(host._close)
    dialogue.advanced.connect(func():
        var index:int=int(dialogue.get_meta("campaign_page"))+1
        if index>=pages.size():
            if current.get("ambient",false):host._close(true);return
            var error:String=complete(expected,{"heard":true},str(current.place))
            if not error.is_empty():host._show_save_problem(error)
        else:dialogue.set_meta("campaign_page",index);dialogue.set_line(str(pages[index].speaker),str(pages[index].text)))
    host.sound.play("paper")

func _contains_cjk(value:String)->bool:
    for character:String in value:
        var code:=character.unicode_at(0)
        if code>=0x3400 and code<=0x9fff:return true
    return false

func complete(expected:String,answer:Dictionary,place:String)->String:
    if not at(place):return "请回到这封信所对应的地点。"
    var error:String=journey.submit(expected,answer,place)
    if not error.is_empty():return error
    host.sound.play("deliver")
    host._close();mount()
    sync_time()
    host._save()
    var next:Dictionary=journey.current_step()
    if not next.is_empty() and at(next.place):
        open_current.call_deferred()
    elif journey.state.finished:
        host._sheet("Dear Somewhere","自己的信已经寄出。小镇还开着门，照片和本子都可以慢慢看。",[])
    elif journey.day_complete():host._say("桌面已经空出一块。楼上还留着一盏灯，去看看吧。")
    else:host._say(_ambient_arrival(next))
    return ""

func _ambient_arrival(next:Dictionary)->String:
    if next.is_empty():return "邮袋里还压着一页没有折好的纸。"
    var item:Dictionary=journey.event(journey.current_id())
    var lead:String=_lead_for(item,next)
    var language:String="en" if is_instance_valid(host) and is_instance_valid(host.preferences) and host.preferences.values.language=="en" else "zh"
    return lead+("\n\nOne small mark is still on the map." if language=="en" else "\n\n地图上还留着一个小标记。")

func _lead_for(item:Dictionary,step:Dictionary)->String:
    var language:String="en" if is_instance_valid(host) and is_instance_valid(host.preferences) and host.preferences.values.language=="en" else "zh"
    var id:String=str(item.get("id",journey.current_id()))
    var event_lead:Dictionary=EVENT_LEADS.get(id,{})
    if id=="mayor":
        if step.kind=="purchase":
            return host._tr("餐车有南星爱吃的骨头。买好后，带回社区中心。","The food truck sells the bones Nanxing likes. Bring one back to the community center.")
        if step.get("handoff_item","")=="bone":
            return host._tr("等南星吃到骨头，就可以请他在回执上留下爪印。","Give Nanxing a bone, then ask him to leave a paw print on the receipt.")
    if event_lead.has(language):return str(event_lead[language])
    var kind:String=str(step.get("kind","inspect"))
    var kind_lead:Dictionary=KIND_LEADS.get(kind,{})
    if kind_lead.has(language):return str(kind_lead[language])
    return "有一处细节还没有和手里的纸对上。" if language=="zh" else "One detail still does not match the paper in your hand."

func satchel()->void:
    if not active():return
    var current:Dictionary=journey.current_step()
    var root:Control=host._overlay();root.name="CampaignSatchel"
    var bag:=TextureRect.new();bag.name="OpenedBackpackArtwork"
    bag.texture=load("res://assets/authoring/backpack_20261204/backpack_open_cw90.png") as Texture2D
    bag.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;bag.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    bag.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;bag.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(bag,root,Rect2(18,24,910,850))
    var paper:=UI.panel(root,Rect2(825,105,715,690),Color("faf3e5"))
    paper.add_theme_stylebox_override("panel",preload("res://scripts/ui/paper_presentation.gd").backing(Color("faf3e5")))
    var header:String = host._tr("第 %d 日 · 邮袋","Day %d · Mailbag") % int(journey.state.day)
    UI.label(paper,header,Rect2(42,28,590,60),30)
    var close:=UI.button(paper,"×",Rect2(647,20,48,56),host._dismiss_modal.bind(true));close.name="CloseBag"
    var copy:String = host._tr("桌面已经空出一块。楼上那扇门还没有关上。","There’s room on the desk again. The upstairs door is still open.")
    if journey.state.finished:
        copy = host._tr("这段记录已经写进本子。小镇还在原来的地方。","It’s all in the journal now. The town is right where you left it.")
    if not current.is_empty():
        var item:Dictionary=journey.event(journey.current_id())
        copy=_lead_for(item,current)
    UI.body(paper,copy,Rect2(42,116,628,140 if journey.bone_count()>0 else 260),27)
    if journey.bone_count()>0:
        BoneTrade.item_row(paper,Rect2(42,266,400,96),journey.bone_count()).name="BagBones"
    if not current.is_empty():
        var here := at(current.place)
        var caption:String = host._tr("展开这页","Open this page") if here else host._tr("摊开地图","Unfold the map")
        if here and current.kind=="purchase":
            caption=host._tr("买骨头","Buy bones")
        elif here and current.get("handoff_item","")=="bone" and not journey.bone_given():
            caption=host._tr("把骨头交给南星","Give Nanxing a bone")
        var action:=UI.button(paper,caption,Rect2(42,416,628,64),open_current if here else host._map)
        action.name="CampaignNext"
    elif not journey.state.finished and host.view=="post_office_room":
        UI.button(paper,host._tr("上二楼","Go upstairs"),Rect2(42,416,628,64),open_attic).name="CampaignNext"
    UI.button(paper,host._tr("照片","Photos"),Rect2(42,500,300,62),func():host._bag_photos_visible=true;host._bag())
    UI.button(paper,host._tr("录音","Recordings"),Rect2(370,500,300,62),host._bag_recordings)

func journal()->void:
    var root:Control=host._overlay();root.name="CampaignJournal"
    var paper:=UI.panel(root,Rect2(300,100,1000,700),Color("faf3e5"))
    UI.label(paper,"小镇手记",Rect2(45,25,850,60),31)
    UI.button(paper,"×",Rect2(905,20,60,58),host._dismiss_modal.bind(true))
    var text:=""
    for entry:Dictionary in journey.state.journal:
        text+="第 %d 日 · %s\n%s\n\n"%[int(entry.day),entry.title,entry.text]
    var full_records:=""
    for key:String in journey.state.evidence:
        var record:String=str(journey.state.evidence[key])
        full_records+=key+"\n"+record+"\n\n"
        text+="· "+_journal_excerpt(record)+"\n"
    if text.is_empty():text="还没有记下新的事情。"
    UI.body(paper,text,Rect2(45,105,905,450),25)
    if not full_records.is_empty():
        UI.button(paper,"摊开原始记录",Rect2(730,594,220,60),func():host._sheet("原始记录",full_records,[]))
    if int(journey.state.day)>=3 and journey.available("anonymous") and not journey.state.events.anonymous.done:
        UI.button(paper,"匿名信 · 支线",Rect2(45,594,280,60),func():
            if journey.select("anonymous"):mount();satchel())
    if journey.state.evidence.has("performance"):
        UI.button(paper,"演出录音",Rect2(340,594,230,60),replay_recording)
    UI.button(paper,"回到今日的信",Rect2(45,650,905,48),func():journey.state.selected="";journey.save();mount();satchel())

func _journal_excerpt(value:String)->String:
    var one_line:String=value.replace("\n"," ").strip_edges()
    var stop:int=one_line.find("。")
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
    if not journey.sleep():host._show_save_problem(journey.last_error);return
    journey.state.minute=540
    host.core.state.minute=540
    host._change_scene(func():host._post_office_room();persist())

func open_chess()->void:
    host._close()
    if is_instance_valid(host.walker):host.walker.cancel();host.walker.manual_enabled=false
    var board:=preload("res://scripts/campaign/arthur_board.gd").new()
    host.modal=board;UI.place(board,host,Rect2(0,0,1600,900));board.configure(self)

func replay_recording()->void:
    var page:Control=host._sheet("演出录音","Rae 留存的那一晚。",[])
    var player:=AudioStreamPlayer.new();player.stream=load(str(preload("res://scripts/campaign/campaign_art.gd").get_binding("performance_audio")))
    player.bus="SolmereMusic";player.volume_db=-7;page.add_child(player);player.play()
    host.sound.recorder_focus=true
    page.tree_exiting.connect(func():host.sound.recorder_focus=false)
    player.finished.connect(player.play)

func _process(delta:float)->void:
    if not active() or host.view!="world" or not is_instance_valid(host.walker):return
    var current:Dictionary=journey.current_step()
    var place:=""
    if current.get("kind")=="sound":place=str(current.place)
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
