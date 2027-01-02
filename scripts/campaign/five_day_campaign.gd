extends Node
const AuthoredMail=preload("res://scripts/campaign/authored_mail.gd")
const FoodStash=preload("res://scripts/campaign/food_stash.gd")
const DailyDesk=preload("res://scripts/campaign/daily_mail_desk.gd")
const State=preload("res://scripts/campaign/five_day_state.gd")
const Paper=preload("res://scripts/campaign/campaign_paper.gd")
const StoryRecording=preload("res://scripts/campaign/story_recording.gd")
const CLOSING_STORY_EVENTS:=["maya_fracture","maya_truth","maya_private","rae","last_letter","performance","somewhere"]
const BoneTrade=preload("res://scripts/campaign/campaign_bone_trade.gd")
const DeliveryReceipt=preload("res://scripts/campaign/delivery_receipt.gd")
const SaturdayComic=preload("res://scripts/campaign/saturday_comic.gd")
const Photos=preload("res://scripts/campaign/grandma_photos.gd")
const PhotoView=preload("res://scripts/ui/kept_photo_view.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Dialogue=preload("res://scripts/rebuild/scene_dialogue.gd")
const Arrival=preload("res://scripts/rebuild/street_arrival.gd")
const AuthoredCast=preload("res://scripts/rebuild/authored_cast.gd")
const SuppliedCast=preload("res://scripts/rebuild/supplied_character_art.gd")
const NAMES={"post_office":"邮局工作桌","community_center":"社区中心","residential":"海阶居民楼","food_truck":"餐车","record_store":"唱片店","market":"菜摊","chess_stall":"树下棋摊","tarot_shop":"塔罗店","bookstore":"书店","lookout":"观景台","bus_stop":"公交站"}
const FAMILIES={"grocery":"community","statue":"coastal","bus_stop":"residential","community_center":"community","food_truck":"community","market":"community","residential":"residential","lookout":"residential","chess_stall":"postal","bookstore":"postal","tarot_shop":"coastal","record_store":"coastal"}
const ShopHours = preload("res://scripts/campaign/shop_hours.gd")
const ACTORS={"community":"cici","chef":"咸鱼","record_clerk":"Xanni","bookseller":"Maya","lookout":"Rae","FoodTruckGuest":"尘缘","TarotGuest":"夏透明","Siri":"Siri","Naonao":"闹闹","grocer":"冥冥","guitarist":"Theo","resident":"Arthur","BEETMAN":"BEETMAN"}
const EN_SPEAKERS={"周晓六":"Saturday","咸鱼":"Xianyu","尘缘":"Chenyuan","夏透明":"Xia Touming","宇星晴":"Yu Xingqing","冥冥":"Mingming","闹闹":"Naonao","巫巫":"cici","邻居":"Neighbor","小孩":"Child","Arthur":"Arthur","Mossner":"Mossner","Maya":"Maya","Rae":"Rae","Xanni":"Xanni","Theo":"Theo","BEETMAN":"BEETMAN","Anne":"Anne","cici":"cici","吉他手":"Guitarist","小浣熊":"Raccoon","海鸥":"Gull"}
const LETTER_REFERRALS := {
    "mayor:1": {
        "咸鱼":["社区值班？我办餐车的手续时，社区中心的柜台就盖这个圆戳。","Community duty? The desk at the community center stamped my food truck papers with that round seal."],
        "Maya":["上回社区中心寄还的借书单，也盖了这个戳。爪子刚好印在还书日期上。","The community center sent a loan slip back with that stamp. The paw landed right on the due date."]
    },
    "food_application:1": {
        "咸鱼":["我还纳闷菜单怎么缺了个角。早上送回集市的空菜筐里，有只爪子扒着筐沿不肯走。","I did wonder what happened to my menu. A little paw was clinging to one of the empty crates going back to the market this morning."]
    },
    "cat_letter:1": {
        "咸鱼":["豆包？闹闹家的狗呀。她这会儿在海阶居民楼前。","Doubao? That’s Naonao’s dog. She’s outside the Sea Steps flats."],
        "冥冥":["豆包是闹闹家的狗。去海阶居民楼找她吧。","Doubao is Naonao’s dog. You’ll find her at the seaside residences."]
    },
    "anonymous:1": {
        "咸鱼":["看云？我傍晚去观景台吹风，常见有人在那儿架望远镜。","Clouds? I often see someone setting up a telescope when I go up to the lookout in the evening."]
    },
    "anonymous:2": {
        "冥冥":["我去餐车收菜筐，咸鱼总要叮嘱我一句，别碰翻柜台底下那盒饭。","When I pick up my crates at the food truck, Xianyu always tells me to mind the box of food under the counter."]
    },
    "anonymous:3": {
        "cici":["周三她在我们社区中心铺蓝布，平时在塔罗店。我值班还得绕开那张桌子。","On Wednesdays she lays it out here at the community center. Other days she’s at the tarot shop. I have to squeeze past her table on duty."]
    },
    "cici_forward:2": {
        "咸鱼":["找 cici？我常给她送午饭。她在社区中心值班，旁边那只小狗一听见纸袋响就抬头。","Looking for cici? I take lunch to her at the community centre. The dog by her desk looks up whenever my paper bag rustles."]
    },
    "returned_mayor:1": {
        "咸鱼":["爪子签的？昨天你不是为了那张回执，特地来我这儿拿骨头么？","A paw signature? You came to my truck for a bone for that receipt yesterday, remember?"]
    },
    "war_letter:2": {
        "cici":["树下那位 Arthur 记得旧门牌。你拿给他看看。","Arthur remembers the old house numbers. Show him the envelope. He’s under the tree."]
    },
    "old_quarrel:1": {
        "Maya":["我那份节目单上，出场顺序也改了。铅笔写的，擦过两回，斜着看还看得见。","The running order changed on my copy too. Pencil, rubbed out twice. You can still see it at an angle."],
        "Xanni":["X. 是我。那晚我没去成。昨天在棋摊碰上给我留座的人，我还没来得及打招呼。","I’m X. I missed that show. I saw the friend who saved me a seat at the chess table yesterday, but I didn’t get to say hello."]
    },
    "visible:1": {
        "Xanni":["节目我倒是能帮你瞧。要报镇上的音乐交流，收申请的桌子在社区中心。","I can look at a set list. For the town music exchange, though, they take applications at the community center."]
    },
    "solmere:1": {
        "咸鱼":["全镇的人都能读？我这儿只来吃饭的。要是放到社区中心，来办事的人也能看见。","Everyone in town can read it? I only see the lunch crowd. At the community center, anyone coming in on an errand would see it."]
    },
    "rae:1": {
        "Maya":["Rae 要借听的，是晚场那一份。","Rae asked to hear the late show."],
        "Xanni":["节目单我收过一份。你想问那晚听起来是什么样，去观景台吧。那边有人比我记得清楚。","I kept a programme. If you want to know what it sounded like, try the lookout. Someone there remembers it better than I do."]
    },
    "music_home:2": {
        "cici":["小浣熊常去树下找 Arthur。","Raccoon often goes to see Arthur under the tree."],
        "咸鱼":["小浣熊？它刚往棋摊那边跑，嘴里还学怪兽叫呢。","Raccoon? It just ran towards the chess corner, doing its best monster impression."]
    },
    "offer:1": {
        "cici":["这支笔？海阶居民楼下有个姑娘常用它画画。她一晃脚，鞋上的小黄鸭就跟着点头。","That pencil? A girl sketches with it outside the Sea Steps flats. When she swings her feet, the little yellow ducks on her shoes nod along."],
        "Maya":["我记得这支笔。有人在我店里试过，试笔纸上画了一排小鸭子。","I know that pencil. Someone tried one here and left a whole row of ducklings on the scrap paper."],
        "咸鱼":["这支铅笔？海阶居民楼前画画的姑娘常用。","That pencil? A girl sketches with one at the Sea Steps flats."]
    }
}
# First line is Anne's question before choosing a place. The second is a
# concrete next stop she can write down after showing the outside to someone.
const SORTING_NOTES = preload("res://scripts/campaign/map_mail.gd").SLIPS
const ROUND_LEADS := {
    "cici_forward:2": ["上次她陪南星按爪印，是在哪儿来着？","Where was she when Star South left that paw print?",
        "社区中心的值班台旁边，南星一听见纸袋响就抬头。","Star South’s by the community centre desk."],
    "mayor:1": ["谁会用这枚「社区值班」的章？","Who uses the “community duty” stamp?",
        "社区中心有个值班台。","Try the desk at the community centre."],
    "offer:1": ["红纸角上这支铅笔，谁常用它画画？","Who uses a pencil like this one?",
        "cici 或餐车的咸鱼，也许认得。","Cici or Xianyu at the food truck might know."],
    "returned_mayor:1": ["这枚爪印，昨天在哪儿签过？","Where did I see this paw print yesterday?",
        "就在社区中心，昨天签收的地方。","At the community centre duty desk."],
    "cat_letter:1": ["海阶居民楼，豆包家收。","Doubao’s family, Sea Steps.",
        "去海阶居民楼找闹闹。","Find Naonao at the Sea Steps flats."],
    "food_application:1": ["谁天天守在集市的菜筐边？","Who waits by the produce crates at the market?",
        "集市摊边，有条尾巴露在筐外。","Look for a tail by the market stall."],
    # These two stops are already on the folded slip. No second destination to reveal.
    "war_letter:2": ["把信交给棋摊的 Arthur。","Take the letter to Arthur at the chess stall."],
    "blank:1": ["环镇线 · 公交站","Town Loop · Bus stop"],
    "anonymous:1": [SORTING_NOTES[0][0],SORTING_NOTES[0][1],
        "望远镜，栏杆……去观景台。","Binoculars and a railing. Try the lookout."],
    "anonymous:2": [SORTING_NOTES[1][0],SORTING_NOTES[1][1],
        "去餐车问那份预留餐。","Ask about the meal set aside at the food truck."],
    "anonymous:3": [SORTING_NOTES[2][0],SORTING_NOTES[2][1],
        "去塔罗店，看看桌上的便条。","Read the note on the table at the tarot shop."],
    "old_quarrel:1": ["谁认得旧邮戳旁的缩写？","Who might know the initials by the old postmark?",
        "去树下棋摊打听那场演出。","Ask about the show at the chess table under the tree."],
    "visible:1": ["哪儿办社区的音乐交流？","Where do people sign up for the town music exchange?",
        "带申请去社区中心。","Take the application to the community centre."],
    "solmere:1": ["写给全镇的信，从哪儿传起？","Where can a letter to the whole town start its rounds?",
        "从社区中心的值班台传起。","Start at the community centre’s duty desk."],
    "rae:1": ["谁还记得周四那场演出？","Who remembers that Thursday concert?",
        "带上节目单，去观景台。","Take the programme to the lookout."],
    "music_home:2": ["小浣熊 Siri 这会儿在哪儿？","Where’s Siri right now?",
        "Siri 在树下棋摊。","Siri’s at the chess table under the tree."]
}
# Earlier saves can contain a generic answer from these witnesses, before they had directions.
const NEW_ANONYMOUS_WITNESSES := {"anonymous:1":"咸鱼","anonymous:2":"冥冥"}
const WEDNESDAY_NOTICE := ["周三下午去社区中心摆桌。牌盒我带走了。","On Wednesday afternoons I set up at the community center. I’ve taken the box of cards with me."]

const AMBIENT={
    "chef":["锅还热着呢。想吃什么，待会儿过来。","The pan's still hot. Swing by if you want a bite."],
    "community":["我这儿有本旧地址簿，连改过三回名的街都查得到。","I keep the old address book handy. One street’s changed names three times."],
    "bookseller":["我在理书。要找哪本？","I’m sorting the shelves. Looking for a book?"],
    "lookout":["刚才那艘船，你瞧见没？烟囱比船身还高。","Did you see that boat go by? All smokestack, hardly any boat."],
    "grocer":["菜还鲜着呢。我晚点收摊。","Still fresh. I'll be here a little while yet."],
    "TarotGuest":["我看看……好，又拿倒了。","Let’s see… Ah. Upside down again."],
    "Siri":["唧？","Chirp?"],
    "BEETMAN":["别看那根萝卜，我还没想好拿它做什么呢。","Don't mind that radish. I haven't worked out what to do with it yet."],
    "guitarist":["刚才那一段，我再弹一遍。你听听，最后那两个音是不是多了？","Let me play that bit again. Do you think I need those last two notes?"],
}
var host:Control
var journey:RefCounted=State.new()
const TaskSlip = preload("res://scripts/campaign/task_slip.gd")
var task_hud_day:=0
var task_hud_text:=""
var task_hud_mark:=""
var task_hud_checks:Array[String]=[]
var task_announced:Dictionary={}
var task_pencil_pending:=false
# Keep a single keyboard target for the errand. Only the inked part of
# its picture catches the pointer, just like the ordinary chat prompt.
class StreetInvitation extends Button:
    var outline:BitMap
    func _has_point(point:Vector2)->bool:
        if not Rect2(Vector2.ZERO,size).has_point(point):return false
        if outline==null:return true
        var pixel:=Vector2i(point/size*Vector2(outline.get_size()))
        return outline.get_bit(pixel.x,pixel.y)

var target:Button
var music:AudioStreamPlayer
const MUSIC_CARD_TRACK := preload("res://assets/audio/story/kaiju_card.wav")
const MUSIC_CARD_BOOST_DB := 2.0
const MusicPopUp := preload("res://scripts/campaign/music_pop_up.gd")
const CARD_PICKUP_DISTANCE := 102.0
const CARD_HEARING_DISTANCE := 1120.0
var street_music_gain := 0.0
var opening:=false
var supplied_actor:TextureRect

func has_mail_to_present(id:String="")->bool:
    if id.is_empty():id=journey.current_id()
    var item:Dictionary=journey.event(id)
    if item.is_empty():return false
    # The artist has already taken the flyer. A cancelled lift or a
    # conversation with a witness leaves no bookmark on this delivery.
    if item.id=="offer" and _flyer_reply_paused():return false
    var index:int=int(journey.state.events[item.id].step)
    if index<1 or index>=item.steps.size():return false
    if _handoff_paused(id):return false
    if item.id == "anonymous": return item.steps[index].kind == "talk"
    if item.id == "cici_forward" and index == 2:
        # Only cici's own interrupted reply leaves a bookmark on this step.
        # A cancelled lift or a witness conversation still needs the handoff.
        return not _visit_paused(id)
    return item.steps[index].kind in ["talk","sort"] and item.steps[index].place!="post_office" and item.steps[index-1].kind in ["inspect","read"] and item.steps[index-1].place=="post_office"

func remember_map_guess(destination:String)->bool:
    if not active() or not has_mail_to_present():return true
    if journey.record_guess(destination):return true
    host._show_save_problem(localized_error(journey.last_error))
    return false

func _morning_seen()->bool:
    return journey.state.get("briefings",{}).get(str(int(journey.state.day)),false)

func open_desk()->void:
    if in_town_visit():return
    if not at("post_office"):return
    if not _morning_seen():
        if host.post_office_room_index==1:
            _return_to_mossner()
            return
        _morning_handoff()
        return
    var current:Dictionary=journey.current_step()
    if journey.token()=="maya_truth:letter":
        var letter:=host.stage.get_node_or_null("DeskMayaLetter") as Button
        if is_instance_valid(letter) and letter.is_visible_in_tree():letter.grab_focus()
        else:_show_pile()
        return
    if not current.is_empty() and current.place=="post_office" and not _awaiting_pickup():
        open_current()
        return
    _show_pile()

# Anne can put down the cord or the last letter before choosing where to
# keep it. Neither is another pickup or an entry in the delivery register.
func reads_at_counter()->bool:
    var id:String=journey.current_id()
    return not id.is_empty() and (journey.step_place("read",id)=="post_office" or journey.token(id)=="last_letter:2")

# The bare counter and the task sheet both return to the item Anne carried
# back. Keep a deliberate click on a different envelope independent.
func counter_work_label()->String:
    if not at("post_office") or not _morning_seen() or _awaiting_pickup():return ""
    match journey.token():
        "returned_mayor:3":return host._tr("南星的回信","Star South’s reply")
        "portfolio:1","portfolio:2":return host._tr("取材料","Papers")
        "music_found:1","music_home:1":return host._tr("取贺卡","Card")
        "theo:1","radio:1":return host._tr("查取件簿","Claim ledger")
        "rae:0":
            var saved:Dictionary=journey.work("rae").get("answer",{})
            if saved.get("seen",[]).is_empty():
                if not saved.get("signature_reflected",false):return host._tr("看署名","Read signature")
                if not saved.get("enclosure_returned",false):return host._tr("放回信纸","Put letter back")
            match _remaining_source(saved):
                0:return host._tr("核对索引","Check index")
                1:return host._tr("核对登记","Check register")
            return host._tr("记下发现","Keep notes")
        "theo:2","radio:2":return host._tr("核对取件","Check claim")
        "old_quarrel:2","old_quarrel:4","old_quarrel:5","old_quarrel:6":return host._tr("取旧信","Old letter")
        "maya_private:1":return host._tr("取信封","Envelope")
        "solmere:6":return host._tr("取公开信","Open letter")
        "dog_gift:2","dog_gift:3":return host._tr("取礼盒","Gift box")
        "cover_letter:3":return host._tr("取定稿","Final draft")
    return ""

func approach_sorting_counter(letter_id:String="")->void:
    var room:Node=host.stage.get_node_or_null("PostOfficeInterior")
    if host.busy or opening or is_instance_valid(host.modal) or room==null or room.transitioning or room.room_index!=0:return
    var current:Dictionary=journey.current_step()
    var inspecting:bool=current.get("place")=="post_office" and current.get("kind")=="inspect"
    var in_hand:bool=(inspecting or reads_at_counter()) and _morning_seen() and not _awaiting_pickup()
    if letter_id.is_empty() and (in_hand or not counter_work_label().is_empty()):
        open_current()
        return
    _show_pile(false,letter_id)

func take_counter_loupe()->void:
    if host.busy or opening or is_instance_valid(host.modal):return
    var room:Node=host.stage.get_node_or_null("PostOfficeInterior")
    if room==null or room.transitioning or room.room_index!=0:return
    var current:Dictionary=journey.current_step()
    if current.get("place")=="post_office" and current.get("kind") in ["inspect","read"] and _morning_seen() and not _awaiting_pickup():
        open_current(false,false,false)
        if host.modal is Paper:host.modal.pick_up_loupe()
        return
    _show_pile(true)

func _show_pile(take_loupe:=false,approached_letter:="")->void:
    host._close()
    var desk:=DailyDesk.new()
    desk.name="DailyMailDesk"
    host.modal=desk
    UI.place(desk,host,Rect2(0,0,1600,900))
    DailyDesk.counter(desk,int(host.core.state.minute))
    desk.configure(self)
    var tool:=Paper.Desk.new()
    tool.name="CounterReader"
    UI.place(tool,desk,Rect2(Vector2.ZERO,desk.size))
    tool.configure_reader(host.preferences.values.language=="en",DailyDesk.MAIL_SURFACE,DailyDesk.LOUPE_REST)
    tool.tool_lifted.connect(func():host.sound.play("tool"))
    if take_loupe:tool.take_from_tray()
    elif not approached_letter.is_empty():desk.invite.call_deferred(approached_letter)

func pick_desk_letter(id:String)->void:
    if not at("post_office") or (host.busy and not opening):return
    if not _morning_seen():
        open_desk()
        return
    var batch:Array=DailyDesk.batch_for(journey,int(journey.state.day))
    var location:=_location_snapshot()
    var desk:Control=host.modal
    if not is_instance_valid(desk):return
    var mode:=desk.process_mode
    desk.process_mode=Node.PROCESS_MODE_DISABLED
    host.busy=true
    var picked:bool=await journey.file_pickup(get_tree(),id,batch,location)
    if not is_inside_tree():return
    host.busy=false
    if is_instance_valid(desk):desk.process_mode=mode
    if not picked:
        host._window_close_deferred=false
        var retry:String=host._tr("这次没存上，信还在桌上，再拿一次","Couldn’t save. Your mail is still on the desk. Pick it up again.")
        host._show_save_problem(retry,journey.last_error)
        return
    host._clear_save_problem()
    if host._window_close_deferred:host._close_window_after_save.call_deferred()
    mount()
    if not journey.available(id):
        if inspect_waiting_mail(id):return
        # A sealed packet can travel now, but its contents must wait. Do not
        # reset the loupe or rebuild the rest of the batch after taking it.
        var neighbour:Button=desk.next_piece(id) if desk is DailyDesk else null
        if neighbour:
            mail_kept(id,desk)
            desk.retire_piece(id,neighbour)
        else:
            mail_kept(id)
            host._close()
        return
    if at(journey.current_step().place):open_current()
    else:
        mail_kept(id)
        host._close()

func inspect_waiting_mail(id:String,from_bag:=false)->bool:
    if not _morning_seen() or id not in DailyDesk.batch_for(journey,int(journey.state.day)):return false
    var exterior:Dictionary=journey.waiting_exterior(id)
    if exterior.is_empty():return false
    host._close()
    if is_instance_valid(host.walker):host.walker.cancel();host.walker.manual_enabled=false
    var paper:=Paper.new()
    host.modal=paper
    UI.place(paper,host,Rect2(0,0,1600,900))
    paper.return_to_bag=from_bag
    paper.configure(self,exterior,false,id)
    paper.open_pending_insert()
    return true

func _awaiting_pickup()->bool:
    var id:String=journey.current_id()
    var progress:Dictionary=journey.state.events.get(id,{})
    return id in DailyDesk.batch_for(journey,int(journey.state.day)) and not progress.get("collected",false) and int(progress.step)==0 and journey.work(id).is_empty()

func has_current_bag_item()->bool:
    if not _morning_seen():return false
    return not _awaiting_pickup()

var _briefing_draw_until:=-1

func _morning_handoff()->void:
    # A restored morning may not have passed through the overnight cover.
    # Let Mossner and his first line be drawn before other portrait uploads.
    _briefing_draw_until=Engine.get_process_frames()+2
    var turns:=_counter_exchange(int(journey.state.day))
    if int(journey.state.day)==1 and journey.state.flags.get("welcomed_at_door",false):
        turns=turns.slice(1)
    _start_conversation({"speaker":"Mossner","briefing":true,"ambient":true,"turns":turns})

func doorstep_greeting()->void:
    if host.view!="post_office_gate" or host.busy or is_instance_valid(host.modal):return
    host.stage.get_meta("door_greeting").hide()
    _start_conversation({"speaker":"Mossner","ambient":true,"doorstep":true,"turns":_counter_mail(1).slice(0,1)})


# The first object is already on the counter. Save the longer recollection for
# the notes, without changing a letter, a choice, or the handoff checkpoint.
func _counter_exchange(day:int)->Array:
    var turns:=_counter_mail(day)
    var key:="morning:%d"%day
    # An old journal can only quote the morning that was actually played.
    if not journey.state.get("briefings",{}).get(str(day),false) or journey.state.flags.get(key,false):
        _add_round_line(turns,key)
    if day==1 and (journey.state.flags.get("notebook_handover",false) or not journey.state.evidence.has("notebook")):
        turns.append({"speaker":"Mossner","zh":"差点忘了。喏，你外婆的本子。她出门送信，总带着它。","en":"Oh, before I forget. This is your grandma’s notebook. She always took it on her rounds."})
        turns.append({"speaker":"Anne","zh":"这搭扣还在啊。小时候我两只手都掰不开。","en":"It’s still got that clasp. When I was little I couldn’t open it with both hands."})
        turns.append({"speaker":"Mossner","zh":"收好。路上歇脚的时候，翻翻她写了些什么。","en":"Here, take it. When you stop for a rest, have a look at what she wrote."})
    return turns

func _counter_mail(day:int)->Array:
    match day:
        1:
            return [
                {"speaker":"Mossner","zh":"Anne？哎哟，快进来。箱子搁门后就行。","en":"Anne? Well, come on in! Leave your bag behind the door."},
                {"speaker":"Anne","zh":"你还认得我啊？","en":"You still recognise me?"},
                {"speaker":"Mossner","zh":"你进门前还在门垫上蹭了三下。跟小时候一模一样。","en":"You wiped your feet three times on the mat. You did that as a kid."},
                {"speaker":"Anne","zh":"以前踩一脚沙进来，外婆就把扫帚塞给我。","en":"If I tracked in so much as a grain of sand, Grandma handed me the broom."},
                {"speaker":"Mossner","zh":"去年夏天还说要来呢，怎么拖到现在？","en":"I thought we’d see you last summer. What happened?"},
                {"speaker":"Anne","zh":"那会儿老加班。总想等忙完这阵再走，一晃又一年。","en":"Overtime. I kept thinking I’d come when things quietened down. Then a whole year went by."},
                {"speaker":"Anne","zh":"这回我请了几天假。她走过的那条邮路，我想自己走一趟。","en":"I’ve got a few days off now. I’d like to walk her route."},
                {"speaker":"Mossner","zh":"行啊。今天有张红单，还有这封粉的。昨晚窗没关严，这封的地址糊了。","en":"There’s a red flyer today, and this pink envelope. I left the window ajar last night. The ink on the pink one ran."},
                {"speaker":"Anne","zh":"还得本人签收……咦，放大镜还在老地方。","en":"Signature required… Oh, the magnifying glass is right where it used to be."},
                {"speaker":"Mossner","zh":"嗯，认不准就问问街坊，别把人家的信拆了。右边是书信事务所，有人来托写，你也可以帮个忙。","en":"If you get stuck, ask around. Just keep their mail sealed. We help folks write letters in the room on the right, too."}]
        2:
            return [{"speaker":"Mossner","zh":"喏，昨天那封又退回来了。回执就在旁边。那只压瘪的包裹先别拆，留着和收件人一起看。","en":"Look what came back. Yesterday’s letter. The receipt’s right beside it. Leave the dented parcel shut till you can open it with its owner."}]
        3:
            return [{"speaker":"Mossner","zh":"今天三封。布面那封不急，另两封随你挑。写着旧地址的，我贴了张条。另一封转了好几手。对了，楼上那封「给将来的我」，你外婆说过，你能拆。","en":"Three letters today. The cloth one can wait. Take your pick of the other two. I put a note on the one with the old address. The other’s been forwarded a few times. Oh, and that ‘For my future self’ letter upstairs? Your grandma said you could open it."}]
        4:
            return [{"speaker":"Mossner","zh":"你瞧，这戳都快看不清了。碰见写信的人，问一句，还寄不寄？还有这封，写着「Visible」的。咱们可以拆开核对。你看看他写给谁的。","en":"You can barely read that postmark. If you run into whoever wrote it, ask if they still want it sent. We can open the one marked ‘Visible’ to check the address. See who he’s writing to."}]
        5:
            if Sharing.active(journey.state):
                # The community centre call is about Star South. It is not proof
                # that the separate consignment to the reading room arrived.
                if _waiting_at_roll_call():
                    return [{"speaker":"Mossner","zh":"这几趟都没见签收。咱们对对底单。待认领那格还剩张贺卡。","en":"No signatures back yet. Let’s check the receipts. There’s a card in the unclaimed tray, too."}]
                return [{"speaker":"Mossner","zh":"阅读室寄来一封信，写给大伙儿的。待认领那格还剩张贺卡。","en":"The reading room wrote back. It’s for everyone. There’s a card in the unclaimed tray, too."}]
            return [{"speaker":"Mossner","zh":"待认领那格还剩张贺卡。","en":"There’s still a card in the unclaimed tray."}]
    return []

# The question on the paper is Anne's first line. Only a completed exchange
# goes in the journal, in the same save as the handoff.
const COUNTER_QUESTIONS := {
    1:["以前大家也来这儿找外婆？","Did people come here to see Grandma?"],
    2:["缺了一件呢？","What if one’s missing?"],
    3:["搬过两次呢？","Moved twice?"],
    4:["要是改主意了呢？","Second thoughts?"],
    5:["头一天捡的那张？","The one I found on my first day?"]
}

func _counter_reply(day:int)->Array:
    match day:
        1:
            return [
                {"speaker":"Mossner","zh":"嗯。刚替她看店那阵，谁推门进来都要问我一句：「她今天不在啊？」","en":"Yes. For weeks, everyone asked, ‘Is she off today?’"}]
        2:
            return [
                {"speaker":"Mossner","zh":"那格就空着。上回我挪了一件去补，数到最后，倒像是少了只箱子。","en":"Leave its space empty. I shifted everything along once. By the end it looked as though we’d lost a whole crate."}]
        3:
            return [
                {"speaker":"Mossner","zh":"上回我也碰上过。两个地址都没错，就差了一个星期。幸亏我又看了一眼存根上重投的日子。","en":"Both were right, a week apart. The date on the stub settled it."}]
        4:
            return [
                {"speaker":"Mossner","zh":"还没寄出去的话，就还给写信的人。","en":"If it hasn’t gone out yet, give it back to the sender."}]
        5:
            return [
                {"speaker":"Mossner","zh":"嗯，一直没人来领。","en":"Yes. Nobody’s come for it yet."}]
    return []

# A recovered delivery must not rewrite what Anne heard that morning.
func _waiting_at_roll_call()->bool:
    if journey.state.get("briefings",{}).get("5",false):
        return journey.state.flags.get("morning_receipts_pending",false)
    return journey.sharing_waiting()

func _morning_words(day:int)->Array:
    var turns:=_counter_exchange(day).duplicate()
    var asked:bool=journey.state.flags.get("counter_question_%d"%day,false)
    if asked:
        var question:Array=COUNTER_QUESTIONS[day]
        turns.append({"speaker":"Anne","zh":question[0],"en":question[1]})
        turns.append_array(_counter_reply(day))
    return turns

func _morning_transcript(english:bool,marks:Dictionary={})->String:
    var lines:Array[String]=[]
    for day in range(int(journey.state.day),0,-1):
        if not journey.state.get("briefings",{}).get(str(day),false):continue
        marks[day]=0 if lines.is_empty() else "\n\n".join(lines).count("\n")+2
        lines.append(host._tr("第 %d 天","Day %d")%day)
        for turn:Dictionary in _morning_words(day):
            lines.append(str(turn.speaker)+"\n"+str(turn.en if english else turn.zh))
    return "\n\n".join(lines)

func _offer_notebook(asked:bool,heard_tip:bool)->void:
    var sheet:Control=host._overlay(false,.11,true)
    sheet.name="NotebookHandover"
    var book:=DailyDesk.DeskLetter.new()
    book.name="TakeNotebook"
    book.accessibility_name=host._tr("收下外婆的本子","Take Grandma’s notebook")
    book.set_meta("owns_interaction_feedback",true)
    book.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    DailyDesk.bare(book)
    book.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    sheet.add_child(book)
    var cover:=TextureRect.new()
    cover.texture=FieldBook.CLOSED
    cover.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    cover.mouse_filter=Control.MOUSE_FILTER_IGNORE
    cover.size=cover.texture.get_size()*(316.0/cover.texture.get_height())
    book.add_child(cover)
    book.footprint=DailyDesk.CounterProjection.mount(book,cover,Vector2(730,728),-.095)
    book.track_contact(book.get_node("LetterFace"),book.get_node("ContactShadow"))
    book.pressed.connect(func():
        if host.modal!=sheet or book.disabled:return
        book.disabled=true
        if not _finish_briefing(asked,heard_tip,true):
            book.disabled=false
            host._show_save_problem(localized_error(journey.last_error))
            return
        host.sound.play("book_close"))
    UI.tool_close(sheet,Vector2(1450,760),host._dismiss_modal.bind(true)).name="LeaveNotebook"
    var label:=UI.paper_action(sheet,book.accessibility_name,Rect2(565,819,330,56),func():book.pressed.emit())
    label.name="AcceptNotebook"
    label.set_meta("owns_interaction_feedback",true)
    book.grab_focus()
    host.sound.play("letter_wood",3.0)

func _finish_briefing(asked:bool=false,heard_tip:bool=false,taking_book:bool=false)->bool:
    if int(journey.state.day)==1 and not journey.state.evidence.has("notebook") and not taking_book:
        _offer_notebook(asked,heard_tip)
        return true
    var had_briefings:bool=journey.state.has("briefings")
    var previous:Dictionary=journey.state.get("briefings",{}).duplicate()
    var marks:=previous.duplicate()
    marks[str(int(journey.state.day))]=true
    journey.state.briefings=marks
    var question_key:="counter_question_%d"%int(journey.state.day)
    var flags:Dictionary=journey.state.flags.duplicate()
    if taking_book:
        journey.state.flags.notebook_handover=true
        journey.state.evidence.notebook=journey.event("grandmother").steps[3].gives.notebook
    if asked:journey.state.flags[question_key]=true
    if int(journey.state.day)==5 and journey.sharing_waiting():
        journey.state.flags.morning_receipts_pending=true
    var morning:="morning:%d"%int(journey.state.day)
    if heard_tip and morning in PASSING_WORDS:journey.state.flags[morning]=true
    if not journey.save_with_mark("briefing"):
        if taking_book:journey.state.evidence.erase("notebook")
        journey.state.flags=flags
        if had_briefings:journey.state.briefings=previous
        else:journey.state.erase("briefings")
        return false
    host._clear_save_problem()
    mount()
    _show_pile()
    return true

const KEEPER_SHOPS := {"bookseller":"bookstore","TarotGuest":"tarot_shop","record_clerk":"record_store"}

func theo_at_counter()->bool:
    return active() and _morning_seen() and journey.token() in ["theo:0","theo:1","theo:2","theo:3"]

func theo_in_shop()->bool:
    return active() and journey.token() in ["theo:4","theo:5"]

func keeper_location(place:String)->String:
    # Keep the person who admitted Anne until she leaves. Signing or
    # switching an envelope can end the appointment while both are seated.
    if place=="tarot_shop" and host.view==place and active():
        var today:=int(journey.state.day)
        if today==2 and journey.state.events.tarot_damage.done:return "inside"
        if today in [4,5] and is_instance_valid(host.stage):
            if host.stage.get_meta("keeper_location","")=="inside":return "inside"
            if not host.stage.has_meta("keeper_location") and journey.state.get("view","")==place:
                if journey.state.get("exploration",{}).get("xia_at_table_day",0)==today:return "inside"
                # Older saves did not record the seat. Outside opening hours
                # an unsigned letter was the only way into this room.
                if int(journey.state.events.anonymous.step)>0 and not ShopHours.regular_open(place,today,int(host.core.state.minute)):
                    return "inside"
    if not shop_open(place):return "away"
    if free_visit() or host._shop_invited(place):return "inside"
    if active() and journey.state.get("keeper_entered",{}).get(place,[])==[int(journey.state.day),int(host.core.state.minute)]:return "inside"
    if active() and (journey.current_step().get("place")==place or paused_delivery_at(place)):return "inside"
    # At 12:30 Maya normally airs books outside. Her appointment still stands
    # if Anne picks up the music application on her way back to the shop.
    if place=="bookstore" and active() and int(journey.state.day)==4:
        if not _pending_maya_visit().is_empty():return "inside"
        # Keep the same room until Anne walks out. Once she is on the street,
        # Maya is free to resume her errand instead of vanishing on the last line.
        if host.view==place and host.stage.get_meta("keeper_location","")=="inside" and journey.token()=="maya_private:1":
            return "inside"
    var minute:=int(host.core.state.minute)
    var day:=int(journey.state.get("day",1))
    match place:
        "bookstore":
            if day in [1,4] and minute>=730 and minute<755:return "doorstep"
        "tarot_shop":
            if day in [2,5] and minute>=660 and minute<680:return "doorstep"
        "record_store":
            if day in [1,4] and minute>=1070 and minute<1085:return "doorstep"
    return "inside"

# Short errands use the same story checkpoints as the sky. A named meeting
# wins over an errand, so returning to town can never strand a delivery.
func resident_foot(id:String)->Vector2:
    var home:Vector2=AuthoredCast.RESIDENTS[id].foot
    if not active():return home
    var day:=int(journey.state.day)
    var minute:=int(journey.state.get("minute",540))
    if _hosts_visit(id,journey.current_step()):return home
    if id=="community" and day==2 and journey.state.events.cat_letter.done and not journey.state.events.food_application.done:
        return Vector2(_anchor("market")-190,850)
    if id=="grocer" and day==2 and journey.state.events.theo.done and int(journey.state.events.recipe.step)==0:
        return Vector2(_anchor("food_truck")-420,850)
    if id=="guitarist" and day in [1,4] and minute>=1020 and minute<1140:
        return Vector2(_anchor("statue")-190,850)
    return home

func _news_key(id:String,words:String)->String:
    return id+"/"+words.sha256_text().left(16)

func _pending_maya_visit()->String:
    if int(journey.state.day)!=4 or not _morning_seen() or journey.current_id()!="visible":return ""
    for event_id:String in ["maya_truth","maya_private"]:
        if journey.current_step(event_id).get("place")=="bookstore":return event_id
    return ""

# A paper, choice or handoff can still belong to the person who just
# spoke. Re-enter it through the same resident until submission succeeds.
const VISIT_HOSTS := {
    "cat_letter:3":"Naonao", "mayor:2":"community", "mayor:4":"community", "returned_mayor:2":"community",
    "xanni:1":"record_clerk", "mayor:3":"chef",
    "tarot_damage:0":"TarotGuest", "tarot_damage:1":"TarotGuest",
    "maya_fracture:0":"bookseller",
    "maya_truth:1":"bookseller", "maya_truth:2":"bookseller",
    "visible:1":"community", "dog_gift:1":"community",
    "rae:1":"lookout", "performance:1":"lookout"
}

func _hosts_visit(id:String,current:Dictionary)->bool:
    if current.is_empty():return false
    if current.get("speaker","")==ACTORS.get(id,"-"):return true
    return VISIT_HOSTS.get(journey.token(),"")==id

func _visit_paused(id:String)->bool:
    var progress:Dictionary=journey.state.events[id]
    if progress.done:return false
    var work:Dictionary=progress.work.get(str(int(progress.step)),{})
    return work.has("bookmark") and work.bookmark.get("token","")==journey.token(id) and journey.available(id)

# These visits begin with one physical handoff. A witness, a withdrawn grip
# and a failed write cannot create the recipient's conversation bookmark.
# The unsigned letters have a separate rule at each stop.
const HANDOFF_REPLIES := {
    "mayor":1, "returned_mayor":1, "food_application":1, "war_letter":2,
    "old_quarrel":1, "solmere":1, "music_home":2
}

func _handoff_paused(id:String="")->bool:
    if id.is_empty():id=journey.current_id()
    return id in HANDOFF_REPLIES and int(journey.state.events[id].step)==HANDOFF_REPLIES[id] and _visit_paused(id)

func _handoff_note(id:String="",brief:=false)->String:
    if id.is_empty():id=journey.current_id()
    var step:Dictionary=journey.event(id).steps[HANDOFF_REPLIES[id]]
    var who:String="Siri" if step.speaker=="小浣熊" else step.speaker
    var action:String=host._tr("和%s接着聊"%who,"Talk to %s"%EN_SPEAKERS.get(who,who))
    if at(step.place):return action
    var names:Array=preload("res://scripts/rebuild/final_paper_map.gd").DESTINATION_NAMES[step.place]
    return host._tr(names[0],names[1])+("\n" if brief else " · ")+action

# A delayed unsigned letter can still be in conversation when Anne
# changes envelopes. Only an actual, paused handoff extends the appointment.
func paused_delivery_at(place:String)->bool:
    return active() and _visit_paused("anonymous") and journey.step_place("talk","anonymous")==place

# A different envelope may be in hand. The bubble and the click must
# agree on which unfinished conversation can resume here, without
# changing the selected letter just because someone came into view.
func _paused_visit_for(id:String,carried:String)->String:
    if not ACTORS.has(id):return ""
    for item:Dictionary in journey.catalog.events:
        if item.id==carried:continue
        if int(item.day)!=int(journey.state.day) and not item.get("optional",false):continue
        if not _visit_paused(item.id):continue
        var step:Dictionary=journey.current_step(item.id)
        if step.get("speaker","")!=ACTORS[id] or not at(step.place):continue
        return item.id
    return ""

func resume_visit(id:String,from_cue:=true)->bool:
    if not active():return false
    var current:Dictionary=journey.current_step()
    if _hosts_visit(id,current) and at(current.place):
        open_current(false,from_cue)
        return true
    var carried:String=journey.current_id()
    var paused:=_paused_visit_for(id,carried)
    if not paused.is_empty():
        if journey.select(paused):
            host._clear_save_problem()
            # Returning through a street door can switch the active envelope.
            # Rebind the invitation before opening the paper, so cancelling
            # a second time still leaves the right person available.
            if host.view=="world":mount()
            open_current(false,from_cue)
        else:host._show_save_problem(localized_error(journey.last_error))
        return true
    var reminder:=_waiting_turn(id,current,carried)
    if reminder.is_empty():return false
    _talk({"speaker":ACTORS[id],"ambient":true,"turns":[reminder.duplicate(true)]},Callable(),from_cue)
    return true

func _waiting_turn(id:String,current:Dictionary,carried:String)->Dictionary:
    if current.get("place","")!="post_office" and carried!="visible":return {}
    # Between a request and its return, the person is still waiting. Repeat
    # the relevant line without replaying rewards or marking the visit done.
    var reminder:Dictionary={}
    var waiting:String=journey.token()
    if carried=="visible":
        if id=="bookseller" and journey.token("maya_truth")=="maya_truth:letter":waiting="maya_truth:letter"
        if id=="Naonao" and journey.token("old_quarrel")=="old_quarrel:2":waiting="old_quarrel:2"
    match waiting:
        "maya_truth:letter":
            if id=="bookseller":reminder=journey.event("maya_truth").steps[0].turns.back()
        "radio:1","radio:2":
            if id=="resident":reminder=journey.event("radio").steps[0].turns.front()
        "old_quarrel:2":
            if id=="Naonao":reminder={"speaker":"闹闹","zh":"拿回邮局看看吧。留哪句，你来定。","en":"Take it back to the post office. I trust you to decide what stays."}
        "theo:1","theo:2":
            if id=="guitarist":reminder={"speaker":"Theo","zh":"姑妈上周从北岸寄的。信封嘛，应该是浅黄色的。","en":"My aunt sent it from the North Shore last week. A pale yellow envelope, I think."}
        "dog_gift:2","dog_gift:3":
            if id=="community":
                reminder={"speaker":"cici","zh":"寄好了，记得告诉我寄件号。","en":"When you’ve sent it, could you bring me the tracking number?"}
    return reminder

const Doubao=preload("res://scripts/campaign/doubao_trail.gd")

func resident_cue(id:String)->String:
    if id=="Naonao" and Doubao.available(journey):return "news"
    if not active():return ""
    if id=="bookseller" and not _pending_maya_visit().is_empty():return "news"
    var current:Dictionary=journey.current_step()
    var speaker:String=ACTORS.get(id,"")
    if has_mail_to_present() and not speaker.is_empty():
        # An unresolved address should never put a delivery marker over the
        # answer. Witnesses and the receiving resident offer the same cue.
        var heard:Array=_heard_referrals(journey.token(),journey.work(journey.current_id()))
        if _hosts_visit(id,current) or (_recognizes_letter(journey.token(),speaker) and speaker not in heard):
            return "news"
    if id=="community" and journey.token() in ["returned_mayor:2","dog_gift:1"]:return ""
    if _hosts_visit(id,current):return "delivery"
    if not _paused_visit_for(id,journey.current_id()).is_empty():return "news"
    if not paused_exchange("ambient/"+id).is_empty():return "news"
    if not _waiting_turn(id,current,journey.current_id()).is_empty():return "news"
    if id=="lookout" and journey.state.events.rae.done and int(journey.state.flags.get("rae_memories_heard",0))<journey.event("rae").get("revisits",[]).size():return "news"
    if id=="TarotGuest" and host.view=="tarot_shop":
        if not host.stage.get_meta("tarot_invited",false):return "news"
        for key:String in ["answer_book","cards","cards_return"]:
            if not paused_exchange(key).is_empty():return "news"
    if not journey.mail_small_talk(speaker).is_empty():return "news"
    var turns:=_resident_after_work(id)
    var key:=""
    if not turns.is_empty():key=_news_key(id,str(turns[0].zh))
    else:
        var words:=_habit_words(id)
        if not words.is_empty():key=_news_key(id,str(words[0]))
    return "news" if not key.is_empty() and not journey.state.get("heard_town_news",{}).has(key) else ""

func refresh_conversation_cues()->void:
    if host.view=="world":refresh_street_residents()
    elif host.view in host.SHOP_INTERIORS:
        var cue:=host.stage.get_node_or_null("ShopConversation") as BaseButton
        if cue!=null:
            var kind:=resident_cue(host._shop_actor(host.view))
            cue.set_meta("available",not kind.is_empty())
            host._sync_shop_speech()
            var mark:=cue.get_node_or_null("SpeechMark") as Label
            if mark!=null:mark.text="!" if kind=="delivery" else "…"

func refresh_street_residents()->void:
    if in_town_visit():return
    if host.view!="world" or not is_instance_valid(host._street_road):return
    var known:=preload("res://scripts/rebuild/food_truck_resident.gd").familiar_faces(journey,ACTORS,host._street_road)
    var appointment:Dictionary=journey.current_step() if not known.is_empty() else {}
    var visitor:Control=host._street_road.world.get_node_or_null("ChessVisitor")
    if visitor!=null:
        visitor.refresh()
        _sync_chess_siri()
    preload("res://scripts/campaign/team_meeting.gd").refresh(host)
    for child:Node in host._street_road.world.get_children():
        if not child.has_meta("campaign_resident") or not child is CanvasItem:continue
        var id:=str(child.get_meta("campaign_resident"))
        if child.has_method("set_daily_stop"):
            if id=="community":
                # Anne can stand beside Star South or cici during the same handoff.
                child.shared_stop_x=_anchor("community_center") if journey.token()=="mayor:4" else INF
            var passing:bool=known.has(id) and not _hosts_visit(id,appointment)
            child.set_daily_stop(resident_foot(id) if AuthoredCast.RESIDENTS.has(id) else child.foot,resident_cue(id),passing)
        if child.name=="WednesdayCardReader":
            child.visible=_wednesday_stall()
        elif KEEPER_SHOPS.has(id):
            child.visible=keeper_location(KEEPER_SHOPS[id])=="doorstep"
        else:
            child.visible=resident_present(id)

# Leave Anne one clear place between Xia and Star South, whether she walks
# over, arrives by map or reaches for a different envelope at the table.
const CARD_TABLE_MEETING_X:=AuthoredCast.NANXING_WORLD_FOOT.x-Arrival.PERSONAL_SPACE

func mount_weekday_stall(road:Control)->void:
    # Stay a While keeps Xia in her shop and skips street schedule updates.
    if in_town_visit():return
    var figure:=AuthoredCast.scene_figure("TarotGuest")
    figure.name="WednesdayCardReader"
    figure.set_meta("campaign_resident","TarotGuest")
    figure.set_meta("depicted_speaker",ACTORS["TarotGuest"])
    var height:=AuthoredCast.street_height("TarotGuest")
    var dims:=figure.texture.get_size()*height/figure.texture.get_height()
    var x:=CARD_TABLE_MEETING_X-Arrival.PERSONAL_SPACE
    UI.place(figure,road.world,Rect2(Vector2(x-dims.x*.5,850-height),dims))
    figure.z_index=1
    road.ambient_figures.append(figure)
    var talk:=DailyDesk.bare(Button.new())
    talk.name="TalkAtCardTable"
    talk.accessibility_name=host._tr("和夏透明说话","Talk to Xia Touming")
    talk.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    UI.place(talk,figure,Rect2(Vector2.ZERO,dims))
    var still_here:=func()->bool:
        return is_instance_valid(road) and host._street_road==road and road.can_interact.call() and host.SpeechArt.painted(figure)
    talk.pressed.connect(func():
        if not still_here.call():return
        var expected:String=journey.token()
        var delivering:=expected=="anonymous:3"
        if delivering and supplied_actor==figure and is_instance_valid(target) and target.is_visible_in_tree():
            target.pressed.emit()
            return
        # A shoulder can be in reach before the bubble clears the edge of
        # the screen. Walk into range and recheck the letter on arrival.
        var stop:=CARD_TABLE_MEETING_X if delivering or host.walker.foot.x>=x else x-Arrival.PERSONAL_SPACE
        host.walker.walk_to(Vector2(stop,872),func():
            if still_here.call() and journey.token()==expected:host._supplied_conversation("TarotGuest",true)))

func street_guest(family:String)->String:
    if family=="postal":return chess_guest()
    if family!="residential" or not active():return ""
    if int(journey.state.day)==3:return "FoodTruckGuest"
    var step:Dictionary=journey.current_step()
    if step.get("place")=="lookout" and step.get("speaker")=="宇星晴":return "宇星晴"
    return ""

func chess_guest()->String:
    if in_town_visit():return "resident"
    var day:=int(journey.state.get("day",1))
    var minute:=int(host.core.state.minute)
    var current:Dictionary=journey.current_step() if active() else {}
    var place:String=current.get("place","")
    var speaker:String=current.get("speaker","")
    var appointment:=speaker=="Arthur" and place=="chess_stall"
    if day==3 and active() and _visit_paused("war_letter"):appointment=true
    if active() and (journey.state.events.radio.done or (day==2 and journey.state.get("sandwich_team",{}).get("stage","")=="posted")) and speaker!="Arthur":
        return "resident"
    var guest:String=preload("res://scripts/chess_corner/visitor.gd").visitor_for(day,minute,appointment)
    if not active() or appointment:return guest
    # Arthur saves the black stones for Anne after she delivers the list.
    # This is a single evening appointment, not a change to the weekly roster.
    if day==2 and speaker!="Arthur" and journey.day_complete() and journey.state.events.food_application.done:
        return "resident"
    var reserved:bool=speaker==ACTORS.get(guest,"-") or (guest=="南星" and place=="community_center")
    if guest=="community":
        reserved=reserved or place=="community_center" or (day==2 and journey.state.events.cat_letter.done and not journey.state.events.food_application.done)
    if guest=="chef":reserved=reserved or shop_open("food_truck")
    # On Tuesday Naonao is at home. The postal street must not also
    # seat her at the chess table while she is waiting at Sea Steps.
    if day==2 and (guest=="Naonao" or reserved):return "resident"
    if reserved:return "Naonao" if speaker!="闹闹" else "resident"
    return guest

func resident_present(id:String)->bool:
    if id=="Naonao" and host.view=="world" and is_instance_valid(host._street_road):
        var visitor:Node=host._street_road.world.get_node_or_null("ChessVisitor")
        if visitor!=null and visitor.guest=="Naonao":return false
    if not active():return true
    var current:Dictionary=journey.current_step()
    var day:=int(journey.state.day)
    if id in ["community","南星","NanxingWorld","Siri"] and preload("res://scripts/campaign/team_meeting.gd").centre(host):return false
    # The market sprite, its hit area and delayed talk prompts share this
    # schedule. At the chess corner Arthur may be holding Siri instead.
    if id=="Siri":
        if day==2 and int(journey.state.events.food_application.step)>=2:return false
        if day==5 and int(journey.state.events.music_home.step)>=2:return false
    var minute:=int(journey.state.get("minute",540))
    var who:String=str(current.get("speaker",""))
    var chess_id:="南星" if id=="NanxingWorld" else id
    if host.view=="world" and chess_id in ["resident","Naonao","chef","community","南星"] and chess_guest()==chess_id:return false
    if day==5 and journey.state.events.last_letter.done and id=="bookseller":return true
    if id=="resident":return (who=="Arthur" and current.place=="residential") or (day==1 and minute<960)
    if id=="TarotGuest" and _wednesday_stall():
        return host.view=="world" and is_instance_valid(host._street_road) and host._street_road.family == "community"
    if id=="guitarist" and (theo_at_counter() or theo_in_shop()):return host.view=="record_store" and theo_in_shop()
    if _hosts_visit(id,current):return true
    if KEEPER_SHOPS.has(id):return keeper_location(KEEPER_SHOPS[id])!="away"
    match id:
        "lookout":return day>=4 and minute>=930
        "grocer":return minute>=600 and minute<1110
        "chef":return shop_open("food_truck")
        "FoodTruckGuest":return minute>=690 and minute<870
        "Siri":return day in [2,3,5] and minute<900
        "Naonao":return (day>=2 and minute<1095) or Doubao.available(journey)
    return true

func _wednesday_stall()->bool:
    if not active() or int(journey.state.day)!=3 or journey.step_place()=="tarot_shop":return false
    var minute:=int(host.core.state.minute)
    # The optional bundle is sorted after closing. Xia stays to wipe the
    # cards, even when Anne switches envelopes or has just handed hers over.
    return (minute>=720 and minute<990) or int(journey.state.events.anonymous.step)>0

# The post-credit cover can still be unlocked while the player is
# replaying Day 1. Never change chapters or file a letter in that slot.
var _return_shift:Dictionary={}

func in_town_visit()->bool:
    return not _return_shift.is_empty()

func enter_town()->void:
    if host.busy or host.view!="title" or is_instance_valid(host.modal) or in_town_visit():return
    if not preload("res://scripts/bookshop/profile.gd").unlocked(journey):return
    var visit=State.new()
    visit.path=journey.path+".town.json"
    var first_visit:bool=not visit.has_save()
    if not first_visit:
        if not visit.load_journey():
            host._show_save_problem(localized_error(visit.last_error))
            return
    else:
        visit.state=visit._first_morning()
        visit.state.merge({"town_visit":true,"finished":true,"day":5,"minute":902,
                "intro_seen":true,"briefings":{"5":true},"location":"post_office","private_opening":false},true)
        visit.state.evidence.notebook="外婆的手记"
        visit.state.flags.journal_clasp_released=true
        visit.state.flags.notebook_seen=4095
    # A town slot used the day-one template, which puts Grandma's unopened
    # envelope in the bag. Retire that pickup in old slots as well.
    var inherited_envelope:bool=visit.state.events.grandmother.get("collected",false)
    visit.state.events.grandmother.erase("collected")
    if first_visit or inherited_envelope:
        var previous=State.new()
        previous.path=journey.path
        var prior:Dictionary=journey.state
        if not prior.get("finished",false) and previous.has_save() and previous.load_journey():prior=previous.state
        if prior.get("finished",false) and not prior.get("flight_pending",false):
            # Keep just the prints Anne owns, without copying errands or draft mail.
            for id:String in Photos.owned(prior):
                if not visit.state.evidence.has(id):
                    visit.state.evidence[id]=Photos.info(id).note
            if first_visit:
                for key in ["exploration","stamp_run","squares"]:
                    if prior.get(key) is Dictionary or prior.get(key) is Array:
                        visit.state[key]=prior[key].duplicate(true)
            if prior.get("closing_photos") is Array:
                var newer:Array=visit.state.closing_photos if visit.state.get("closing_photos") is Array else []
                var prints:Array=prior.closing_photos.filter(func(file):return file is String and file not in newer)
                visit.state.closing_photos=(prints+newer).slice(-24)
    _return_shift={"state":journey.state,"path":journey.path,"core":host.core.state,
        "recovered":journey.recovered_backup,"error":journey.last_error,"room":host.post_office_room_index}
    journey.path=visit.path
    journey.state=visit.state
    journey.recovered_backup=visit.recovered_backup
    host.core.new_game()
    if journey.state.get("exploration") is Dictionary:
        host.core.state=journey.state.exploration.duplicate(true)
    # Always arrive outdoors. No lost time, no active shop conversation.
    var arrival:=str(journey.state.get("location","post_office"))
    if arrival not in ["post_office","food_truck"] and arrival not in Arrival.SOURCE_X:arrival="post_office"
    host.core.state.location=_district(arrival)
    sync_time()
    host._change_scene(host._enter_district.bind(host.core.state.location,arrival),false,host._street_family(host.core.state.location),"",true)

func leave_town()->void:
    if not in_town_visit():return
    journey.state=_return_shift.state
    journey.path=_return_shift.path
    journey.recovered_backup=_return_shift.recovered
    journey.last_error=_return_shift.error
    host.core.state=_return_shift.core
    host.post_office_room_index=_return_shift.room
    _return_shift={}

func free_visit()->bool:
    # Sending the letter starts the film. Only its saved landing opens the town.
    return active() and journey.state.get("finished",false) and not journey.state.get("flight_pending",false)

func shop_open(place: String) -> bool:
    if free_visit() and place in ["bookstore","record_store","tarot_shop","food_truck"]:return true
    var minute := int(host.core.state.minute)
    var day := int(journey.state.get("day",1))
    if active() and place=="record_store" and day==5:
        var keepsake:=preload("res://scripts/campaign/heirloom_words.gd").read(journey)
        if keepsake.disc or (journey.state.finished and "Hear" not in keepsake.words):return true
    if active() and place=="bookstore" and int(journey.state.day)==5 and journey.state.events.last_letter.done:return true
    if active() and (journey.step_place()==place or paused_delivery_at(place)):
        # A visit written into the story is an appointment with that resident.
        return true
    if place=="tarot_shop" and active() and journey.token()=="anonymous:3":
        return false
    return ShopHours.regular_open(place,day,minute)

func can_enter_shop(place: String) -> bool:
    if shop_open(place):
        return true
    return place=="tarot_shop" and _wednesday_stall()

func sync_time()->void:
    if not active():return
    host.core.state.minute=int(journey.state.get("minute",540))

func _awaiting_invitation()->bool:
    # Saves made before the first click can still meet him outside. Do not
    # move an interrupted counter conversation or a later delivery outdoors.
    return (int(journey.state.day)==1 and not _morning_seen()
        and not journey.state.flags.get("welcomed_at_door",false)
        and not journey.state.get("conversation_stops",{}).has("counter")
        and journey.state.events.grandmother.done and int(journey.state.events.mayor.step)==0)

func begin_arrival(spread_arrival:bool=false)->void:
    task_hud_checks.clear()
    task_announced.clear()
    task_pencil_pending=false
    if journey.state.get("intro_seen",false) and not _awaiting_invitation():
        await host._post_office_room(int(journey.state.get("room",0)),spread_arrival)
        return
    journey.state.flags.erase("anne_on_resume")
    journey.state["intro_seen"]=true
    journey.state["intro_turn"]=2
    host.core.state.location="post_office"
    if _awaiting_invitation():
        await host._world("post_office",spread_arrival,true)
    else:
        await host._post_office_room(0,spread_arrival)
    if spread_arrival:
        await get_tree().process_frame
    if not persist():
        journey.state["intro_seen"]=false
        host._show_save_problem(localized_error(journey.last_error))
        return

func setup(value:Control)->void:
    host=value
    journey.path=host.core.save_path.get_basename()+"_five_days.json"
    journey.task_marked.connect(_task_hud_completed)
    journey.slip_earned.connect(func(word:String):preload("res://scripts/campaign/heirloom_words.gd").arrived(self,word))
    music=AudioStreamPlayer.new()
    music.bus="SolmereAmbience"
    host.sound.add_child(music)
    music.stream=MUSIC_CARD_TRACK

func active()->bool:return journey.active()

const FieldBook = preload("res://scripts/campaign/grandma_notebook.gd")

# Only store a reference to an unlocked, authored paragraph. A change of
# language re-reads the same passage, and never changes the mail or its address.
func can_excerpt()->bool:
    return active() and journey.state.evidence.has("notebook") and has_mail_to_present()

func _excerpt(saved:Dictionary)->Dictionary:
    if not journey.state.evidence.has("notebook"):return {}
    var mark:Variant=saved.get("journal_excerpt")
    if not mark is Dictionary:return {}
    var page:=int(mark.get("page",-1))
    var paragraph:=int(mark.get("paragraph",-1))
    var day:=clampi(int(journey.state.day),1,FieldBook.COUNTS.size())
    if page<0 or page>=FieldBook.COUNTS[day-1] or paragraph<0:return {}
    var entry:Dictionary=FieldBook.entry_at(page)
    var lines:Array=entry.get(host.preferences.values.language,[])
    if paragraph>=lines.size():return {}
    return {"page":page,"paragraph":paragraph,"text":str(lines[paragraph])}

func current_excerpt(id:String="")->Dictionary:
    if id.is_empty():id=journey.current_id()
    if not has_mail_to_present(id):return {}
    return _excerpt(journey.work(id))

func toggle_excerpt(token:String,page:int,paragraph:int)->bool:
    if not can_excerpt() or journey.token()!=token:return false
    var ref:Dictionary={"page":page,"paragraph":paragraph}
    if _excerpt({"journal_excerpt":ref}).is_empty():return false
    var previous:=current_excerpt()
    if previous.get("page",-1)==page and previous.get("paragraph",-1)==paragraph:ref={}
    if journey.remember(journey.current_id(),"journal_excerpt",ref):return true
    host._show_save_problem(localized_error(journey.last_error))
    return false

func book_caption()->String:
    var mark:=current_excerpt()
    if mark.is_empty():return host._tr("外婆的本子","Notebook")
    return host._tr("本子 · %02d","Book · %02d") % (int(mark.page)+1)

func excerpt_line(mark:Dictionary)->String:
    # The compact Chinese attribution belongs to the quotation. Ordinary
    # spaces leave it alone on line one in the fallback line breaker.
    return host._tr("外婆·%02d「%s」","Grandma · %02d “%s”") % [int(mark.page)+1,mark.text]

func current_hunch(id:String="")->String:
    if id.is_empty():id=journey.current_id()
    if not has_mail_to_present(id):return ""
    return str(journey.work(id).get("hypothesis",""))

func carried_observations(id:String)->Array:
    if not has_mail_to_present(id):return []
    return _observed_facts(id,host.preferences.values.language=="en")

func _show_rae_ink(id:String)->bool:
    if id!="rae":return false
    var event:Dictionary=journey.state.events.rae
    var repair:Dictionary=event.work.get("0",{}).get("answer",{})
    return int(event.step)>0 or repair.get("exterior_restored",false) or not repair.get("seen",[]).is_empty()

func place_carried_exterior(parent:Control,id:String,box:Rect2)->Control:
    var role:=AuthoredMail.sealed_for(id)
    var face:=AuthoredMail.place(parent,role,box,_show_rae_ink(id),host.preferences.values.language=="en")
    if id=="mayor":
        const Dust = preload("res://scripts/campaign/mail_dust.gd")
        Dust.on_carried(face,journey,id,host.preferences.values.language=="en")
    if not has_mail_to_present(id):return face
    var native_size:=AuthoredMail.envelope_size(role)
    var ratio:=minf(box.size.x/native_size.x,box.size.y/native_size.y)
    var offset:=(box.size-native_size*ratio)*.5
    if id=="cici_forward":
        var routing:Dictionary=journey.state.events[id].choices.get("1",{})
        if not routing.is_empty():
            const Reconciliation = preload("res://scripts/campaign/postal_reconciliation.gd")
            Reconciliation.carry_forwarding_label(face,offset,native_size,ratio,routing,host.preferences.values.language=="en")
    if id=="anonymous":
        var address:Array=journey.current_step(id).get("outside",[])
        if address.size()==2:
            const MapMail=preload("res://scripts/campaign/map_mail.gd")
            MapMail.tint_outside(face)
            MapMail.address_outside(face,int(journey.state.events[id].step),host._tr(address[0],address[1]))
    var inspection:Dictionary=preload("res://data/campaign/inspection_pages.json").data.get(id+":0",{})
    var pages:Array=inspection.get("pages",[])
    if pages.is_empty() or 0 not in journey.state.events[id].choices.get("0",{}).get("seen",[]):return face
    var mark:String=pages[0].get("trace","")
    if mark in ["civic","returned","fur"]:
        var trace:=preload("res://scripts/campaign/envelope_trace.gd").new()
        UI.place(trace,face,Rect2(offset,native_size))
        trace.scale=Vector2.ONE*ratio
        trace.configure(mark,true,face,host.preferences.values.language=="en")
    return face

func _at_cici_desk()->bool:
    return journey.token()=="cici_forward:2" and at("community_center") and resident_present("community")

func _cici_return_note(brief:=false)->String:
    var place:String=host._tr("社区中心","Community center")
    var action:String=host._tr("和 cici 接着聊","Talk to cici")
    if _at_cici_desk():return action
    return place+("\n" if brief else " · ")+action

func mailbag_note(id:String="")->String:
    if _handoff_paused(id):return _handoff_note(id)
    if id in ["","offer"] and _flyer_reply_paused():return _flyer_return_note()
    if id.is_empty():id=journey.current_id()
    if id=="cici_forward" and journey.token(id)=="cici_forward:2" and _visit_paused(id):
        return _cici_return_note()
    if id in State.ROUND_EXTERIORS and not journey.waiting_exterior(id).is_empty():
        # A pencilled address can be reread even while another delivery is
        # pending. Don't manufacture a destination for an unopened letter.
        var found:=_observed_facts(id,host.preferences.values.language=="en")
        if not found.is_empty():return str(found.front())
    if not has_mail_to_present(id):return ""
    var notes:=PackedStringArray()
    var facts:=carried_observations(id)
    if not facts.is_empty():notes.append(facts.front())
    var mark:=current_excerpt(id)
    if not mark.is_empty():notes.append(host._tr("外婆的本子 · 第 %02d 页","Grandma’s notebook · p. %02d") % (int(mark.page)+1))
    return "\n".join(notes)

func start_journey()->bool:
    # Store exploration and the first morning in one verified snapshot.
    return journey.new_journey(_location_snapshot())

func persist()->bool:
    if not active():return true
    journey.record_location(_location_snapshot())
    return journey.save()

func _location_snapshot()->Dictionary:
    var place:String=host._nearest_landmark() if host.view=="world" or host.view in host.SHOP_INTERIORS else "post_office"
    var current:={"location":place,"room":host.post_office_room_index,"view":host.view,
        "exploration":host.core.state.duplicate(true)}
    # Remember this room only. On day five an empty room with Xia at the
    # door and a seated appointment are both possible at the same minute.
    current.exploration.erase("xia_at_table_day")
    if host.view=="tarot_shop" and active() and int(journey.state.day) in [4,5] and not in_town_visit() \
            and host.stage.get_meta("keeper_location","")=="inside":
        current.exploration["xia_at_table_day"]=int(journey.state.day)
    # Older readers can safely fall back to the first counter greeting.
    if host.view=="post_office_gate":
        current.view="post_office_room"
        current.room=0
    if host.view=="world":
        current["street_checkpoint"]=preload("res://scripts/rebuild/street_arrival.gd").checkpoint(host._street_road)
    return current

func resume()->bool:
    if not journey.load_journey():host._show_save_problem(localized_error(journey.last_error));return false
    task_hud_checks.clear()
    task_pencil_pending=false
    task_hud_day=int(journey.state.day)
    task_announced.clear()
    task_announced[_task_hud_expected_mark()]=true
    host.core.new_game()
    if journey.state.get("exploration") is Dictionary:host.core.state=journey.state.exploration.duplicate(true)
    sync_time()
    if not journey.state.events.grandmother.done:
        host._begin_private_letter()
        return true
    if int(journey.state.day)==1 and not journey.state.get("intro_seen",false):
        host._letter_background()
        _resume_film.call_deferred()
        return true
    if _awaiting_invitation():
        host.core.state.location="post_office"
        host._world("post_office",false,true)
    elif journey.state.get("view")=="postal_loft":_build_loft()
    elif journey.state.get("view","") in host.SHOP_INTERIORS:
        host._shop_room(str(journey.state.view))
    elif journey.state.get("view","post_office_room")=="world":
        var destination:String=journey.state.location
        host.core.state.location=_district(destination);host._world(destination)
        preload("res://scripts/rebuild/street_arrival.gd").restore(host._street_road,journey.state.get("street_checkpoint"))
    else:host._post_office_room(int(journey.state.room))
    return true

func _resume_film()->void:
    # Continue can be inside a scene wipe. Give it back its own input
    # guard before the film takes charge of the stage.
    while is_inside_tree() and host.busy:await get_tree().process_frame
    if is_inside_tree() and not journey.state.get("intro_seen",false):
        host._play_arrival()

func _district(destination:String)->String:
    if destination in ["post_office","bookstore"]:return "post_office"
    if destination in ["community_center","grocery","market","food_truck"]:return "community_center"
    if destination in ["residential","lookout","bus_stop","chess_stall"]:return destination
    return "tarot_shop"

func _anchor(place:String)->float:
    return 12100.0 if place=="food_truck" else float(Arrival.SOURCE_X.get(place,0))*1.5-180.0

func at(place:String)->bool:
    if place=="post_office_door":
        return host.view=="world" and is_instance_valid(host._street_road) and host._street_road.at_post_office_door()
    if host.view in host.SHOP_INTERIORS:return place==host.view
    if place=="postal_loft":return host.view=="postal_loft"
    if place=="post_office":return host.view=="post_office_room" or (host.view=="private_letter" and journey.current_id()=="grandmother")
    if host.view!="world" or not is_instance_valid(host._street_road) or not is_instance_valid(host.walker):return false
    return host._street_road.family==FAMILIES.get(place,"") and absf(host.walker.foot.x-_anchor(place))<420.0

func _task_hud_completed(key:String)->void:
    if key=="step:somewhere:0":return
    # Taking an extra item does not cross off the current appointment.
    # The saved pickup mark remains in the book. Its paper already travels
    # to the bag, so avoid a second, delayed completion and pencil sound.
    if key.begins_with("pickup:") and host.modal is DailyDesk and key.get_slice(":",1)!=journey.current_id():
        _refresh_task_caption()
        return
    # Cross off what actually happened, never a guess about whom to ask.
    var delivered:bool=key.begins_with("step:") and not journey.delivery_record(key.trim_prefix("step:")).is_empty()
    # A conversation or a look inside the same letter changes the note in
    # place. Reserve the pencil stroke for a receipt or a change of mail.
    if key.begins_with("step:") and not delivered and key.get_slice(":",1)==journey.current_id():
        var next:=_task_hud_expected_mark()
        if next.begins_with("step:") and next!=key:
            task_announced[next]=true
            _refresh_task_caption()
            return
    var completed:=task_hud_text if key==task_hud_mark and not delivered else TaskSlip.Marks.describe(self,key)
    if not completed.is_empty() and not key.begins_with("memory:") and key!="bone":
        task_hud_checks.append(completed)
        task_pencil_pending=true
    _refresh_task_caption()

func _task_hud_expected_mark()->String:
    var token:String=journey.token()
    if not _morning_seen():return "briefing"
    var id:String=journey.current_id()
    if not id.is_empty():
        return "pickup:"+id if _awaiting_pickup() else "step:"+token
    if host.view=="postal_loft":
        var next_object:int=journey.next_evening_object()
        if next_object>=0:return "attic:%d:%d"%[int(journey.state.day),next_object]
    return ""

var _slip_stop:=""
var _slip_near:=false
var _invitation_stop:=""
var _invitation_near:=false

func _refresh_task_caption()->void:
    if not is_instance_valid(host.stage):return
    # Closing an inspection need not advance the event or remount the room.
    if host.view in ["bookstore","tarot_shop"] and journey.token() in ["maya_fracture:0","tarot_damage:0"]:
        var action:=host.stage.get_node_or_null("CampaignInteract") as Button
        if action!=null and action==target:
            action.text=_interaction_label(journey.current_step())
            _fit_shop_action()
    elif host.view=="post_office_room" and journey.token()=="rae:0":
        var source:=host.stage.get_node_or_null("CounterMailPile/CounterWork_rae") as Control
        if source!=null:source.accessibility_name=counter_work_label()
    if journey.token()=="somewhere:0":
        var tab:=host.stage.get_node_or_null("OpenPostalDesk/OutgoingLetterTab") as Label
        if tab:
            tab.text=last_tab()
            tab.get_parent().accessibility_name=tab.text
    var button:=host.stage.find_child("OpenTasks",true,false) as TaskSlip.TaskPreview
    if button!=null:TaskSlip.refresh(button,self)
    _slip_stop=""
    _invitation_stop=""
    if active() and host.view=="world":
        var token:String=journey.token()
        if token in INVITED_WALKS and _walk_available(token):
            _invitation_stop=str(INVITED_WALKS[token][0])
            _invitation_near=at(_invitation_stop)
        var step:Dictionary=journey.current_step()
        var place:=str(step.get("place",""))
        if journey.token() in WALK_WITH or journey.token() in RETURN_VISITS or journey.token() in ["music_found:0","food_application:2","mayor:1","mayor:3","offer:1","portfolio:0","cici_forward:2"] or (place in host.SHOP_INTERIORS and not has_mail_to_present()):
            _slip_stop=str(WALK_WITH[journey.token()][0]) if journey.token() in WALK_WITH else place
            _slip_near=at(_slip_stop)
        elif token=="old_quarrel:2" or (token=="music_home:2" and _card_plan_heard()):
            _slip_stop="chess_stall"
            _slip_near=at(_slip_stop)
        elif token=="cover_letter:0" or (Doubao.reminder(self) and host._street_road.family=="residential"):
            _slip_stop="residential"
            _slip_near=at(_slip_stop)
        elif int(journey.state.day)<5 and journey.current_id().is_empty() and journey.day_complete():
            _slip_stop="post_office_door"
            _slip_near=at(_slip_stop)

# Keep a single full-resolution portrait in preparation at a time. The
# supplied art includes several 2480 x 3508 poses for the mayor. Decoding
# those during a drag made his first reaction look like a missed gesture.
var _upcoming_portraits:Array[String]=[]
var _portrait_day:=0
var _paper_index:=0
var _warm_card_ink:=false
var _paper_count:=0
const RadioTuner=preload("res://scripts/campaign/arthur_radio_tuner.gd")
var _radio_bank:Dictionary={}

# Hold the same immutable scans used by AuthoredMail.place for one postal
# day. Do not build ink, controls or a player's answer before opening the mail.
const DESK_PAPERS := {
    1:["cici_closed","zhou_ad","cici_sheet","thanks_sheet","war_sheet"],
    # Keep the first day's scan through the second shift, so its decode
    # cannot start again while mounting the third morning's envelopes.
    2:["cici_open","cici_sheet","thanks_sheet","war_sheet"],
    3:["war_sheet"],
    4:["cici_sheet","ordinary_closed","thanks_open","thanks_closed","thanks_sheet","rae_closed"],
    5:["zhou_sheet","zhou_note","collage_empty","collage_closed"],
}
var _desk_day:=0
var _desk_sharing:=false
var _desk_papers:Dictionary={}
var _desk_queue:Array[String]=[]
var _desk_request:=""
var _desk_request_wanted:=false

func prepare_desk(day:int)->void:
    var shared:=day in range(1,6) and Sharing.active(journey.state)
    if day==_desk_day and _desk_sharing==shared:return
    _desk_day=day
    _desk_sharing=shared
    _desk_queue.clear()
    var next:Dictionary={}
    # Retain tomorrow's covers across the change of date, including a direct
    # load into the office. Release yesterday's sheets only after this pass.
    var paths:=DailyDesk.morning_art(day,journey)
    for role:String in DESK_PAPERS.get(day,[]):
        paths.append(AuthoredMail.stock_path(role))
    if shared:
        paths.append_array(SharingDesk.Art.desk_prints(day))
    _desk_request_wanted=_desk_request in paths
    for path in paths:
        var texture:=ResourceLoader.get_cached_ref(path)
        if texture!=null:next[path]=texture
        elif path!=_desk_request:_desk_queue.append(path)
    _desk_papers=next

func _warm_mail()->void:
    if not _desk_request.is_empty():
        if ResourceLoader.load_threaded_get_status(_desk_request)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
        var texture:=ResourceLoader.load_threaded_get(_desk_request)
        if _desk_request_wanted and texture!=null:_desk_papers[_desk_request]=texture
        _desk_request=""
        return
    var path:String=_desk_queue.pop_front()
    var resident:=ResourceLoader.get_cached_ref(path)
    if resident!=null:_desk_papers[path]=resident
    elif ResourceLoader.load_threaded_request(path,"AudioStream" if path.ends_with(".wav") else "Texture2D")==OK:
        _desk_request=path
        _desk_request_wanted=true

# An immediate bedtime hands the unstarted requests back to the transition.
# Let the existing request finish before a second caller can claim its result.
func take_morning(paths:Array[String])->void:
    if int(journey.state.day)==2:
        SuppliedCast.prepare_portrait("chenyuan_portrait")
    await take_papers(paths)

func take_papers(paths:Array[String])->void:
    for path in paths:_desk_queue.erase(path)
    while _desk_request in paths and is_inside_tree():
        await get_tree().process_frame

func _queue_portraits()->void:
    var day:=int(journey.state.day)
    if _portrait_day==day:return
    _portrait_day=day
    _paper_index=0
    _warm_card_ink=day==1 or (day==5 and not journey.state.events.music_home.done)
    _radio_bank.clear()
    match day:
        1:_paper_count=preload("res://scripts/campaign/campaign_art.gd").LETTER_LAYERS.size()
        2:_paper_count=preload("res://scripts/campaign/postal_reconciliation_rules.gd").INITIAL.size()
        3:_paper_count=0 if journey.state.events.cici_forward.done else 1
        4:_paper_count=2 if journey.state.events.radio.done else 3
        5:_paper_count=1 if not journey.state.events.dog_gift.done else 0
        _:_paper_count=0
    match day:
        1:_upcoming_portraits.assign(["nanxing_smile","nanxing_neutral","nanxing_happy","zhou_portrait",
            "cast/community_portrait.png","cast/chef_portrait.png","cast/record_clerk_portrait.png"])
        2:_upcoming_portraits.assign(["cast/guitarist_portrait.png",SuppliedCast.NAONAO_PORTRAIT,"xia_portrait","cast/resident_portrait.png","cast/chef_portrait.png"])
        3:_upcoming_portraits.assign(["chenyuan_portrait","cast/bookseller_portrait.png"])
        4:_upcoming_portraits.assign([SuppliedCast.NAONAO_PORTRAIT,"cast/lookout_portrait.png","cast/grocer_portrait.png"])
        5:
            _upcoming_portraits.assign(["nanxing_smile","yu_portrait","zhou_portrait"])
            # Keep only the immutable take. Each visit still owns a fresh,
            # silent player and its own playback position.
            _prepare_recording(get_tree(),_radio_bank)
            if not journey.state.events.dog_gift.done:
                _upcoming_portraits.append_array(["nanxing_neutral","nanxing_happy","cast/community_portrait.png"])
        _:_upcoming_portraits.clear()
    # A save loaded after the private letter may not have its score yet.
    # Reuse the finale's worker. This never starts playback.
    if day>=3:
        preload("res://scripts/campaign/ending_reel.gd").warm_letter_score(host.sound)

static func _prepare_recording(tree:SceneTree,bank:Dictionary)->void:
    var path:=str(preload("res://scripts/campaign/campaign_art.gd").get_binding("performance_audio"))
    if path.is_empty() or ResourceLoader.load_threaded_request(path,"AudioStream")!=OK:return
    while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
        await tree.process_frame
    var take:=ResourceLoader.load_threaded_get(path) as AudioStream
    if take:bank["rae_performance"]=take

# The writing desk and its first prints used to compete with the recording
# and the reel for disk access on the frame that mounted the text editor.
# Use the same locked, read-only roll as the folio. No hidden editor,
# envelopes or audio players are created during the return to the office.
static func _prepare_print_roll(tree:SceneTree)->void:
    var read:=func():preload("res://modules/letter_office/atelier/postage.gd").print_roll()
    var job:=WorkerThreadPool.add_task(read,false,"Folio print roll")
    while not WorkerThreadPool.is_task_completed(job):await tree.process_frame
    WorkerThreadPool.wait_for_task_completion(job)

func mount(spread_arrival:bool=false)->void:
    if not active():return
    if in_town_visit():
        if host.view=="world" and is_instance_valid(host._street_road):
            var visitor=host._street_road.world.get_node_or_null("ChessVisitor")
            if visitor:visitor.refresh()
        return
    prepare_desk(int(journey.state.day))
    _queue_portraits()
    _refresh_task_caption()
    if is_instance_valid(target):target.get_parent().remove_child(target);target.queue_free()
    target=null
    if is_instance_valid(supplied_actor) and supplied_actor.name=="SuppliedCampaignActor":
        if host.view=="world" and is_instance_valid(host._street_road):host._street_road.ambient_figures.erase(supplied_actor)
        supplied_actor.get_parent().remove_child(supplied_actor);supplied_actor.queue_free()
    supplied_actor=null
    if host.view=="world":
        refresh_street_residents()
        _mount_supplied_actor()
        if host._street_road.family=="residential" and Doubao.available(journey):
            _queue_papers([Doubao.Beam.CAT,Doubao.Beam.ICON,Doubao.PACKET,Doubao.TROT])
        # The counter and the open folder share this print. Queue it on
        # the way back, retaining the office fallback for direct restores.
        if journey.token()=="portfolio:1":
            _queue_papers([Paper.PORTFOLIO_PRINT])
    if host.view=="world" and host._street_road.family=="postal" and int(journey.state.day)>=2:
        if journey.state.events.radio.done:
            host._street_road.field_sound.enable_arthur_radio()
    if host.view=="post_office_room":
        if journey.token()=="somewhere:0" and not host.stage.has_meta("preparing_last_desk"):
            host.stage.set_meta("preparing_last_desk",true)
            if journey.needs_last_page():
                # Reuse the desk's one-at-a-time reads. Keep the score silent
                # until the normal notebook surface actually opens.
                _queue_papers(["res://assets/authoring/grandma_journal_20261205/paper_p12.png",
                    "res://assets/authoring/grandma_journal_20261205/p12.png",
                    "res://assets/audio/ds_v2/Peace_C.wav"])
            _queue_papers([preload("res://scripts/campaign/ending_reel.gd").LOFT])
            _prepare_print_roll(get_tree())
        # Hold only the artwork for this room. The folder still opens on
        # the player's click and the private letter stays sealed until pulled.
        if journey.token()=="portfolio:1" and not host.stage.has_meta("portfolio_stock"):
            _hold_paper_texture(host.stage,Paper.PORTFOLIO_PRINT,"portfolio_stock")
        if journey.token() in ["old_quarrel:2","old_quarrel:5"] and not host.stage.has_meta("quarrel_stock"):
            var sheet:Dictionary=AuthoredMail.CATALOG.data[journey.event("old_quarrel").steps[5].pull_sheet]
            _hold_paper_texture(host.stage,AuthoredMail.ROOT+str(sheet.get("cutout",sheet.file)),"quarrel_stock")
        if journey.token()=="rae:0" and not host.stage.has_meta("rae_stock"):
            # The four torn faces share the same scan. Keep only its texture
            # in this room, without creating a scrap or recording a find.
            var stock:Dictionary=AuthoredMail.CATALOG.data["rae_closed"]
            _hold_paper_texture(host.stage,AuthoredMail.ROOT+str(stock.get("cutout",stock.file)),"rae_stock")
        var old_pile:=host.stage.get_node_or_null("CounterMailPile") as DailyDesk
        if spread_arrival or not is_instance_valid(old_pile) or not old_pile.refresh_room_pile():
            if is_instance_valid(old_pile):host.stage.remove_child(old_pile);old_pile.queue_free()
            var pile:=DailyDesk.new();pile.name="CounterMailPile"
            UI.place(pile,host.stage,Rect2(0,0,1600,900))
            pile.z_index=2
            await pile.configure(self,true,spread_arrival)
        var old:Node=host.stage.get_node_or_null("AtticEntry")
        if old!=null:
            host.stage.remove_child(old)
            old.queue_free()
        if journey.state.evidence.has("attic_key"):
            var attic:=UI.paper_action(host.stage,host._tr("▲ 二楼","▲ Upstairs"),Rect2(1330,147,170,54),open_attic)
            attic.name="AtticEntry";attic.z_index=3
        var interior:Node=host.stage.get_node_or_null("PostOfficeInterior")
        if interior!=null and not interior.room_changed.is_connected(_office_room_changed):
            interior.room_changed.connect(_office_room_changed)
        if interior!=null and journey.state.events.solmere.done:
            preload("res://scripts/campaign/kept_letter_viewer.gd").post_town_letter(host,interior)
        _mount_maya_letter()
        host._mount_morning_mossner()
        _show_room_objects(host.post_office_room_index)
        return
    var current:Dictionary=journey.current_step()
    _round_link()
    if host.view in host.SHOP_INTERIORS:
        if host.stage.get_meta("keeper_location")!=keeper_location(host.view) or host.stage.get_meta("shop_actor")!=host._shop_actor(host.view):
            host._shop_room(host.view)
            return
        # Hold the print for the duration of this visit. Its handoff, diary
        # entry and dialogue still require the original conversation.
        if host.view=="bookstore" and journey.token()=="maya_fracture:1" and not host.stage.has_meta("next_print"):
            _prepare_print(host.stage,current)
        if host.view=="tarot_shop":
            var note:=host.stage.get_node_or_null("CardTableNote") as Control
            var away:=_wednesday_stall()
            if away and note==null:_mount_card_table_note()
            elif not away and note!=null:
                host.stage.remove_child(note)
                note.queue_free()
        refresh_conversation_cues()
        var talks_at_bubble: bool = current.get("kind") == "talk" and host.stage.has_node("ShopConversation")
        if current.get("place","") == host.view and not talks_at_bubble:
            target=UI.paper_action(host.stage,_interaction_label(current),Rect2(665,690,240,52),open_current)
            target.name="CampaignInteract"
            _fit_shop_action()
        return
    if current.is_empty() or host.view!="world":return
    var place:String=current.place
    if place in host.SHOP_INTERIORS:return
    if place=="chess_stall" and current.get("speaker")=="Arthur":
        if host._street_road.family=="postal" and _needs_food_stash():
            _mount_food_stash()
        return
    if host._street_road.family!=FAMILIES.get(place,""):return
    if current.kind=="sound":
        _mount_dropped_card(place)
        return
    var label:String=_interaction_label(current)
    var request:=RefCounted.new()
    var approach:=func():
        if not _current_invitation(request):return
        var start:=func():
            if _current_invitation(request) and at(place):open_current(false,true)
        if at(place):start.call()
        else:
            var x:=_anchor(place)
            if journey.token()=="anonymous:3":x=CARD_TABLE_MEETING_X
            elif place=="community_center":x-=160.0
            host.walker.walk_to(Vector2(x,872),start)
    var figure_hit:bool=is_instance_valid(supplied_actor) and (SuppliedCast.CHIBIS.has(str(current.get("speaker",""))) or current.get("speaker","") in ["Arthur","小浣熊"] or current.get("handoff_item","")=="bone")
    var person:=_street_speaker(current)
    if not figure_hit and not is_instance_valid(person):
        var area:=Rect2(_anchor(place)-118,406,236,52)
        target=UI.paper_action(host._street_road.world,label,area,approach)
        target.set_meta("place_action",true)
        target.set_meta("invitation",request)
        target.set_meta("step",journey.token())
        target.name="CampaignInteract"
        target.z_index=3
        target.accessibility_name=label
        return
    if figure_hit:
        target=UI.button(host._street_road.world,"",Rect2(_anchor(place)-60,670,140,55),approach)
    else:
        target=StreetInvitation.new()
        UI.place(target,host._street_road.world,Rect2(Vector2.ZERO,Vector2(104,69)))
        target.add_child(preload("res://scripts/ui/button_press_feedback.gd").new())
        target.mouse_entered.connect(host.sound.play.bind("title_hover"))
        target.pressed.connect(host.sound.play.bind("paper"))
        target.pressed.connect(approach)
    target.name="CampaignInteract";target.z_index=3
    target.set_meta("invitation",request)
    target.set_meta("step",journey.token())
    DailyDesk.bare(target)
    target.accessibility_name=label
    target.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    if figure_hit:
        if supplied_actor.name!="RaccoonAtChess":target.set_meta("body_owner",weakref(supplied_actor))
        target.position=supplied_actor.position
        target.size=supplied_actor.size
        if supplied_actor.name=="RaccoonAtChess":_sync_chess_siri()
        target.text=""
        if current.get("speaker","")=="周晓六":
            _add_xiaoliu_bubble(target)
        elif current.get("speaker","")=="宇星晴" and place=="lookout":
            var cue:=_street_bubble(host._tr("和宇星晴说话","Talk to Yu Xingqing"))
            cue.name="YuConversation"
            UI.place(cue,target,Rect2(target.size.x*.62,-81,104,69))
            cue.pressed.connect(target.pressed.emit)
    else:
        _mount_resident_cue(person,label,place=="community_center")

func _current_invitation(request:RefCounted)->bool:
    if host.busy or host.view!="world" or is_instance_valid(host.modal):return false
    if not is_instance_valid(target) or not target.is_visible_in_tree() or not target.has_meta("invitation"):return false
    if target.get_meta("invitation")!=request or target.get_meta("step")!=journey.token():return false
    for key in ["street_speaker","body_owner","held_by"]:
        if not target.has_meta(key):continue
        var actor:=target.get_meta(key).get_ref() as Control
        if not host.SpeechArt.painted(actor) or not host._street_road.world.is_ancestor_of(actor):return false
        if actor.get_parent().has_method("share_story_cue") and actor.get_parent().entering_shop:return false
    return true

func _street_speaker(current:Dictionary)->Control:
    if journey.token() in ["returned_mayor:2","dog_gift:1","anonymous:3"]:return supplied_actor
    var who:String=current.get("speaker","")
    var id:String=VISIT_HOSTS.get(journey.token(),"")
    if who.is_empty() and id.is_empty():return null
    return host.resident_portrait(who if not who.is_empty() else ACTORS[id],id)

func _street_bubble(label:String)->TextureButton:
    var cue:TextureButton=host._new_dialogue_bubble(label)
    preload("res://scripts/rebuild/food_truck_resident.gd").style_bubble(cue)
    var dots:Label=cue.get_node("SpeechMark")
    dots.position=Vector2(12,12)
    dots.size=Vector2(80,42)
    dots.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    dots.add_theme_font_size_override("font_size",27)
    return cue

func _mount_resident_cue(person:Control,label:String,community:bool)->void:
    var cue:TextureButton=_street_bubble(label)
    cue.name="CommunityConversation" if community else "StreetConversation"
    (target as StreetInvitation).outline=cue.texture_click_mask
    target.set_meta("street_speaker",weakref(person))
    # The bare campaign button owns both focus and the entire visible cue.
    cue.mouse_filter=Control.MOUSE_FILTER_IGNORE
    cue.focus_mode=Control.FOCUS_NONE
    target.size=Vector2(104,69)
    target.pivot_offset=target.size*.5
    UI.place(cue,target,Rect2(Vector2.ZERO,target.size))
    var keeper=person.get_parent()
    if keeper.has_method("share_story_cue"):
        keeper.share_story_cue(target)
        if keeper.conversation_kind=="delivery":cue.get_node("SpeechMark").text="!"
    else:
        target.position=person.position+Vector2((person.size.x-target.size.x)*.5,-target.size.y-12)

func _mount_dropped_card(place: String) -> void:
    var x:=_anchor(place)
    target=DailyDesk.bare(Button.new())
    target.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    target.name="CampaignInteract"
    target.z_index=2
    target.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    target.accessibility_name=_interaction_label(journey.current_step())
    UI.place(target,host._street_road.world,Rect2(x-51,826,102,48))
    var card:=MusicPopUp.new()
    card.name="DroppedMusicCard"
    card.ground_pose=true
    card.modulate=host.walker.modulate
    UI.place(card,target,Rect2(4,0,94,46))
    var button:=target
    var feel:=func():
        card.feel_edge(0.0 if button.button_pressed else (1.0 if button.is_hovered() or button.has_focus() else 0.0))
    for changed:Signal in [button.mouse_entered,button.mouse_exited,button.focus_entered,button.focus_exited,button.button_up]:
        changed.connect(feel)
    button.button_down.connect(card.feel_edge.bind(0.0))
    button.pressed.connect(_approach_ground_card.bind(card,x))

func _approach_ground_card(card:MusicPopUp,x:float)->void:
    if host.busy or is_instance_valid(host.modal) or card.lifting:return
    if absf(host.walker.foot.x-x)<CARD_PICKUP_DISTANCE:
        _lift_ground_card(card,x)
    else:
        var stop:=Vector2(x-42 if host.walker.foot.x<x else x+42,872)
        host.walker.walk_to(stop,_lift_ground_card.bind(card,x))

func _lift_ground_card(card:MusicPopUp,x:float)->void:
    if not is_instance_valid(card) or not card.is_inside_tree() or card.get_parent()!=target:return
    if card.lifting or host.busy or is_instance_valid(host.modal):return
    host.sound.play("letter_lift")
    card.lift_from_ground(func():
        if host.view!="world" or host.busy or is_instance_valid(host.modal) or absf(host.walker.foot.x-x)>=CARD_PICKUP_DISTANCE:
            card.settle_on_ground()
            return
        open_current()
        if is_instance_valid(host.modal):
            card.hide()
            host.modal.tree_exited.connect(card.settle_on_ground,CONNECT_ONE_SHOT)
        else:card.settle_on_ground())

func _needs_food_stash()->bool:
    return journey.token()==FoodStash.TOKEN and not journey.work(FoodStash.EVENT).get("stash_recovered",false)

func _mount_food_stash()->void:
    var x := _anchor("chess_stall")+143
    target=DailyDesk.bare(UI.button(host._street_road.world,"",Rect2(x,792,83,66),func():
        if host.busy or is_instance_valid(host.modal):return
        host.walker.walk_to(Vector2(x,871),func():
            if _needs_food_stash() and at("chess_stall"):open_current())))
    target.name="StashAtTree"
    target.accessibility_name=host._tr("棋摊前的红色薯条盒","Red fry carton by the chess table")
    target.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    target.z_index=3
    var carton:=TextureRect.new()
    carton.texture=FoodStash.sprite(1)
    carton.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    carton.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(carton,target,Rect2(13,3,55,54))
    carton.rotation=-.14

func _after_food_stash()->void:
    if journey.token()!=FoodStash.TOKEN or not at("chess_stall"):return
    host._close()
    mount()
    _start_conversation(journey.current_step())

func _mount_maya_letter()->void:
    var old:=host.stage.get_node_or_null("DeskMayaLetter") as Button
    if is_instance_valid(old):
        host.stage.remove_child(old)
        old.queue_free()
    if not journey.state.flags.get("maya_letter_permission",false):return
    var bounds:=Rect2(1074,754,130,57)
    var envelope:=DailyDesk.bare(UI.button(host.stage,"",bounds,_show_manuscript.bind("maya_truth")))
    envelope.name="DeskMayaLetter"
    envelope.z_index=2
    envelope.accessibility_name=host._tr("Jo 写给 Maya 的信","Jo’s letter to Maya")
    AuthoredMail.place(envelope,"ordinary_closed",Rect2(Vector2.ZERO,bounds.size))
    var address:=UI.label(envelope,"Maya",Rect2(47,29,62,22),17,Color("503b32"))
    address.mouse_filter=Control.MOUSE_FILTER_IGNORE
    address.add_theme_font_override("font",preload("res://assets/fonts/Caveat.ttf"))

# Two later visits also begin with Mossner. The room can have been
# rebuilt since the morning, so the speaker is derived from the live step.
func counter_conversation_pending()->bool:
    if in_town_visit():return false
    if not _morning_seen():return true
    var current:Dictionary=journey.current_step()
    return current.get("place")=="post_office" and current.get("kind")=="talk" and current.get("speaker") in ["Mossner","Theo"]

# The sorting tray and the keyboard can both reach Mossner's next line
# while Anne is still by the window. Bring his counter into view first.
func _return_to_mossner()->void:
    var room:Node=host.stage.get_node_or_null("PostOfficeInterior")
    if room==null or room.transitioning or room.room_index!=1:return
    var token:String=journey.token()
    room.show_room(0)
    if not room.transitioning:return
    await room.room_changed
    if not is_instance_valid(room) or not room.is_inside_tree() or room.get_parent()!=host.stage:return
    if not active() or opening or not at("post_office") or journey.token()!=token:return
    host._open_mossner_guide()

func _morning_prompt(index:int)->void:
    var cue:=host.stage.find_child("TheoCounterBubble" if theo_at_counter() else "OpeningMossnerBubble",true,false) as Control
    if cue!=null:
        cue.set_meta("pending",index==0 and (counter_conversation_pending() or theo_at_counter()))
        host._sync_morning_speech()

# The panorama changes without a new scene or a completed step.
# Host has already switched the active counter, desk and exit.
func _office_room_changed(index:int)->void:
    _show_room_objects(index)
    _refresh_task_caption()

const Sharing = preload("res://scripts/sharing/week.gd")
const SharingDesk = preload("res://scripts/sharing/desk.gd")

func open_sharing_book(book:String)->void:
    if not host.busy and Sharing.unlocked(journey.state):SharingDesk.present(host,"book",book)

func _show_room_objects(index:int)->void:
    SharingDesk.mount(self,index)
    var mossner:=host.stage.find_child("TheoCounterLayer" if theo_at_counter() else "OpeningMossnerLayer",true,false) as Control
    if mossner!=null:mossner.visible=index==0
    _morning_prompt(index)
    var pile:=host.stage.get_node_or_null("CounterMailPile") as Control
    var attic:=host.stage.get_node_or_null("AtticEntry") as Control
    if pile!=null:pile.visible=index==0
    if attic!=null:
        attic.visible=index==1
        # Start only after the stairs are accessible. Let the ordinary desk
        # queue fetch one print at a time, then retire them on the day change.
        if index==1 and journey.state.evidence.has("attic_key"):
            _queue_papers(preload("res://scripts/campaign/postal_loft.gd").passage_images(journey))
    var letter:=host.stage.get_node_or_null("DeskMayaLetter") as Button
    if letter!=null:letter.visible=index==1

# The same slip is refitted when the player changes language. In the
# bookshop it belongs on the counter apron, below the guide, above the cat
# and left of the low shelf. The shelf must still accept its own first pull.
func _fit_shop_action()->void:
    if journey.token() in ["maya_fracture:0","tarot_damage:0"]:target.accessibility_name=target.text
    target.clip_text=false
    target.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
    target.size.x=maxf(240.0,ceilf(target.get_combined_minimum_size().x)+8.0)
    if host.view=="bookstore":
        target.position=Vector2(548,618)-target.size*.5
    else:
        target.position.x=785.0-target.size.x*.5
    target.pivot_offset=target.size*.5

func _interaction_label(current:Dictionary)->String:
    if _handoff_paused():return _handoff_note()
    match journey.token():
        "cat_letter:1":return host._tr("把信交给闹闹","Give Naonao the letter")
        "cat_letter:3":return host._tr("帮闹闹读信","Read with Naonao")
        "cat_letter:5":return host._tr("告诉闹闹","Tell Naonao")
    if journey.token()=="offer:1":
        if _flyer_reply_paused():return _artist_prompt()
        return host._tr("出示广告单","Show the flyer")
    match journey.token():
        "food_application:2":
            if _needs_food_stash():return host._tr("看看棋摊前的红色薯条盒","Check the red fry carton by the chess table")
        "blank:1":return host._tr("出示布面信封","Show cloth envelope")
        "xanni:1":return host._tr("看合照","Look at the photo")
        "tarot_damage:0","maya_fracture:0":
            return _resume_inspection(journey.token(),journey.work(journey.current_id()).get("answer",{}),true)
        "tarot_damage:1":return host._tr("清点塔罗牌","Check the cards")
        "maya_truth:1":return host._tr("对照两份访谈","Compare the interviews")
        "maya_truth:2":return host._tr("把原稿交给 Maya","Show Maya the draft")
        "rae:1":return host._tr("核对信封","Check envelope")
        "performance:1":return host._tr("听录音","Recording")
    if current.kind=="sound":return host._tr("拾起贺卡","Pick up the card")
    if current.kind=="purchase":return host._tr("买骨头","Buy bones")
    if current.get("handoff_item","")=="bone":return host._tr("南星","Star South")
    if current.kind=="talk":
        if has_mail_to_present():return host._tr("出示信件","Show the letter")
        var who:String=current.speaker
        return host._tr("和 %s 交谈"%who,"Talk to %s"%EN_SPEAKERS.get(who,who))
    return host._tr("查看","Inspect")

func refresh_stage_language()->void:
    if not is_instance_valid(host.stage):return
    _refresh_task_caption()
    if host.view=="world" and is_instance_valid(host._street_road):
        var talk:=host._street_road.world.get_node_or_null("WednesdayCardReader/TalkAtCardTable") as Button
        if talk:talk.accessibility_name=host._tr("和夏透明说话","Talk to Xia Touming")
    var notice:=host.stage.get_node_or_null("CardTableNote") as TextureButton
    if notice!=null:
        var title:String=host._tr("周三出摊","Wednesday stall")
        notice.get_node("Caption").text=title
        notice.accessibility_name=title
    var posted:=host.stage.find_child("TownLetter",true,false) as Button
    if posted!=null:
        posted.accessibility_name=host._tr("重读来自邻镇的回信","Reread the reply from the next town") if Sharing.active(journey.state) else host._tr("重读《致 Solmere》","Read the letter to Solmere again")
    if host.view=="post_office_room":
        host._label_letter_office()
        var pile:=host.stage.get_node_or_null("CounterMailPile") as DailyDesk
        if pile!=null:pile.refresh_room_language.call_deferred()
    var attic:Button=host.stage.find_child("AtticEntry",true,false) as Button
    if attic!=null:UI.NavigationMark.caption(attic,host._tr("▲ 二楼","▲ Upstairs"))
    if is_instance_valid(supplied_actor):
        var hit:BaseButton=supplied_actor.get_node_or_null("XiaoliuAtWork")
        if hit==null:hit=target
        if is_instance_valid(hit) and hit.has_node("XiaoliuConversation"):
            hit.get_node("XiaoliuConversation").accessibility_name=_artist_prompt()
            if hit.name=="XiaoliuAtWork":hit.accessibility_name=_artist_name()
    if is_instance_valid(target) and active():
        var step:Dictionary=journey.current_step()
        if not step.is_empty():
            var label:=_interaction_label(step)
            target.accessibility_name=label
            if not target.text.is_empty():
                target.text=label
                if host.view in host.SHOP_INTERIORS and target.name=="CampaignInteract":_fit_shop_action()

# Arthur's small drawing already includes Siri. Keep the card handoff
# on the visible raccoon, including when the visitor changes during a visit.
func _sync_chess_siri()->void:
    var world:Control=host._street_road.world
    var floor_siri:=world.get_node_or_null("RaccoonAtChess") as TextureRect
    if floor_siri==null:return
    if host.modal is Dialogue and host.modal.siri_holder==floor_siri:return
    var visitor=world.get_node_or_null("ChessVisitor")
    var held:bool=visitor!=null and visitor.guest=="resident" and is_instance_valid(visitor.figure)
    floor_siri.visible=not held
    if not is_instance_valid(target) or supplied_actor!=floor_siri:return
    var area:=floor_siri.get_rect()
    if held:
        var body:Rect2=visitor.figure.get_rect()
        area=Rect2(visitor.position+body.position+body.size*Vector2(.28,.32),body.size*Vector2(.72,.35))
    target.set_meta("held_by",weakref(visitor.figure if held else floor_siri))
    target.position=area.position
    target.size=area.size

func _mount_supplied_actor()->void:
    var current:Dictionary=journey.current_step()
    var evening: bool = int(journey.state.day)==5 and journey.state.events.last_letter.done
    var speaker:String=str(current.get("speaker",""))
    var key:String=str(SuppliedCast.CHIBIS.get(speaker,""))
    var place:String=str(current.get("place",""))
    var family: String=host._street_road.family
    var drawing_today := int(journey.state.day)==1
    var visiting_xiaoliu := family=="residential" and (
        (drawing_today and (place!="residential" or speaker!="周晓六")) or (evening and key.is_empty()))
    if current.is_empty() and not visiting_xiaoliu:return
    if visiting_xiaoliu:
        key="zhou_chibi"
        place="residential"
    if family=="community":
        var at_card_table:bool=journey.token()=="anonymous:3" and place=="community_center"
        supplied_actor=host._street_road.world.get_node_or_null("WednesdayCardReader" if at_card_table else "NanxingWorld") as TextureRect
        return
    if speaker=="小浣熊" and place=="chess_stall" and family=="postal":
        supplied_actor=host._street_road.world.get_node_or_null("RaccoonAtChess") as TextureRect
        if is_instance_valid(supplied_actor):return
        supplied_actor=AuthoredCast.scene_figure("Siri")
        supplied_actor.name="RaccoonAtChess"
        supplied_actor.modulate=host.walker.modulate
        supplied_actor.z_index=1
        var siri_size:=Vector2(supplied_actor.texture.get_size().aspect(),1.0)*AuthoredCast.street_height("Siri")
        # Leave space for Anne at the handoff mark, clear of Siri's ears.
        var siri_foot:=Vector2(_anchor(place)-193,848)
        UI.place(supplied_actor,host._street_road.world,Rect2(siri_foot-siri_size*Vector2(.5,1),siri_size))
        host._street_road.ambient_figures.append(supplied_actor)
        return
    var arthur_at_chess:bool=speaker=="Arthur" and place=="chess_stall"
    if arthur_at_chess:return # The chess visitor owns Arthur and his speech bubble here.
    if key.is_empty() or family!=FAMILIES.get(place,""):return
    var scene_id: String = "周晓六" if visiting_xiaoliu else speaker
    var height:=AuthoredCast.street_height(scene_id)
    supplied_actor = AuthoredCast.scene_figure(scene_id)
    supplied_actor.set_meta("depicted_speaker","周晓六" if visiting_xiaoliu else speaker)
    supplied_actor.name = "SuppliedCampaignActor"
    supplied_actor.add_to_group("street_arrival_figure")
    var dims:Vector2=supplied_actor.texture.get_size()*height/supplied_actor.texture.get_height()
    UI.place(supplied_actor,host._street_road.world,Rect2(Vector2(_anchor(place)-240.0-dims.x*.5,850-height),dims))
    supplied_actor.modulate=host.walker.modulate
    supplied_actor.z_index=1
    host._street_road.ambient_figures.append(supplied_actor)
    if visiting_xiaoliu:
        var talk := DailyDesk.bare(Button.new())
        talk.name="XiaoliuAtWork"
        talk.accessibility_name=_artist_name()
        talk.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
        UI.place(talk,supplied_actor,Rect2(Vector2.ZERO,supplied_actor.size))
        _add_xiaoliu_bubble(talk)
        var artist:=supplied_actor
        var still_here:=func()->bool:
            return is_instance_valid(artist) and artist==supplied_actor and host.SpeechArt.painted(artist) and is_instance_valid(host._street_road) and host._street_road.can_interact.call() and host._street_road.world.is_ancestor_of(artist)
        talk.pressed.connect(func():
            if not still_here.call():return
            host.walker.walk_to(Vector2(_anchor("residential")-105,872),func():
                if not still_here.call():return
                var turns := [
                    {"speaker":"周晓六","zh":"帮我按一下这张，好吗？风一吹，刚排好的又乱了。","en":"Would you hold this one down? I just got them in order and the wind’s caught them again."},
                    {"speaker":"Anne","zh":"我按着了。你慢慢排。","en":"I’ve got it. Take your time."}]
                if drawing_today:
                    turns = [
                        {"speaker":"Anne","zh":"咦，你画的是楼上那床花被单？","en":"Oh, is that the flowered sheet up there?"},
                        {"speaker":"周晓六","zh":"对呀。刚画好一朵，风一吹，花又跑到背面去了。","en":"Yeah. Every time I get a flower down, the wind flips it over."}]
                    if journey.token()=="mayor:3" and journey.knows_flyer():
                        turns.append_array([
                            {"speaker":"Anne","zh":"我得去餐车买根骨头哄南星签字。等我回来，你帮我看看这张红单？","en":"I need a bone from the food truck before Star South will sign this letter. Can I come back and show you a red flyer?"},
                            {"speaker":"周晓六","zh":"行啊。我还差半床花没画呢。","en":"Sure. I’ve still got half a sheet of flowers to draw."}])
                _start_conversation({"speaker":"周晓六","ambient":true,"turns":turns})))

# Her first flyer reply is her introduction. The earlier street chat,
# including a visit before buying the bone, is just about her drawing.
func _artist_unknown()->bool:
    if int(journey.state.day)!=1 or journey.state.events.offer.done:return false
    # A paused reply already showed her name, even without a signed receipt.
    var reply:Dictionary=journey.state.events.offer.work.get("1",{}).get("bookmark",{})
    return reply.get("token","")!="offer:1"

func _artist_name()->String:
    if _artist_unknown():return host._tr("画画的姑娘","the artist")
    return host._tr("周晓六","Saturday")

func _artist_prompt()->String:
    return host._tr("和%s说话","Talk to %s")%_artist_name()

# A witness or an early street chat only saves a visit. Only the actual
# handoff leaves a dialogue bookmark on the flyer itself.
func _flyer_reply_paused()->bool:
    if int(journey.state.get("day",0))!=1:return false
    return journey.token()=="offer:1" and _visit_paused("offer")

func _flyer_return_note()->String:
    if at("residential"):return host._tr("和周晓六接着聊。","Finish talking to Saturday.")
    return host._tr("回海阶居民楼下，和周晓六接着聊。","Go back to Sea Steps to finish talking to Saturday.")

func _add_xiaoliu_bubble(hit:Button)->void:
    var cue:TextureButton=_street_bubble(_artist_prompt())
    cue.name="XiaoliuConversation"
    UI.place(cue,hit,Rect2(hit.size.x*.62,0,104,69))
    cue.position.y=-cue.size.y-12.0
    cue.pressed.connect(hit.pressed.emit)

func interact_here(approach_card:bool=false)->bool:
    if in_town_visit():return false
    if not active() or opening or host.busy or is_instance_valid(host.modal):return false
    if at("post_office"):
        var room:Node=host.stage.get_node_or_null("PostOfficeInterior")
        if room==null or room.transitioning:return false
        if room.room_index==0 and not _morning_seen():host._open_mossner_guide()
        else:open_desk()
        return true
    if host.view=="tarot_shop":
        var note:=host.stage.get_node_or_null("CardTableNote") as TextureButton
        if note!=null:
            note.pressed.emit()
            return true
    if host.view in host.SHOP_INTERIORS:
        var bubble:=host.stage.get_node_or_null("ShopConversation") as BaseButton
        if bubble!=null and bubble.is_visible_in_tree() and not bubble.disabled and not host.stage.has_node("CampaignInteract"):
            bubble.pressed.emit()
            return true
    var current:Dictionary=journey.current_step()
    if current.is_empty() or not at(str(current.place)):return false
    if current.kind=="sound":
        var x:=_anchor(current.place)
        if not is_instance_valid(target):return false
        if not approach_card and absf(host.walker.foot.x-x)>=CARD_PICKUP_DISTANCE:return false
        var card:=target.get_node_or_null("DroppedMusicCard") as MusicPopUp
        if card==null:return false
        _approach_ground_card(card,x)
        return true
    if host.view=="world" and is_instance_valid(target) and target.has_meta("invitation"):
        if not _current_invitation(target.get_meta("invitation")):return false
        target.pressed.emit()
        return true
    open_current()
    return true

func intercept_actor(id:String, from_dialogue_cue:=false)->bool:
    if active() and not resident_present(id):return true
    if id=="Naonao" and host.view=="world" and at("residential") and Doubao.available(journey):
        Doubao.visit(self,from_dialogue_cue)
        return true
    if active() and from_dialogue_cue and id=="bookseller" and at("bookstore"):
        var visit:=_pending_maya_visit()
        if not visit.is_empty():
            if journey.select(visit):open_current(false,true)
            else:host._show_save_problem(localized_error(journey.last_error))
            return true
    if resume_visit(id,from_dialogue_cue):return true
    if active() and has_mail_to_present() and ACTORS.has(id):
        var current:Dictionary=journey.current_step()
        var person: String = ACTORS[id]
        var heard: Array = _heard_referrals(journey.token(),journey.work(journey.current_id()))
        if journey.token()!="blank:1" and person != str(current.get("speaker","")) and person not in heard and not (id=="lookout" and journey.token()=="rae:1"):
            _present_letter(current,person)
            return true
    if id=="resident" and not (active() and journey.current_step().get("speaker","")=="Arthur" and at(str(journey.current_step().place))):
        _greet(id,["刚有个抱画夹的姑娘在台阶上看棋。我走错一步，她都瞧见了。","A girl with a sketchbook was watching from the steps. Caught the one bad move I made, too."],from_dialogue_cue)
        return true
    if active() and id=="bookseller" and int(journey.state.events.maya_truth.step)>=2 and not journey.state.flags.get("maya_letter_permission",false):
        var consent:Dictionary=journey.event("maya_truth").steps[0].turns.back()
        _talk({"speaker":"Maya","ambient":true,"turns":[consent]},func():
            if not journey.allow_archived_maya_letter():return false
            host._close(true)
            return true,from_dialogue_cue)
        return true
    if active() and id=="lookout":
        var memories: Array = journey.event("rae").get("revisits", [])
        var heard := int(journey.state.flags.get("rae_memories_heard", 0))
        var can_talk:bool=journey.state.events.rae.done and heard>=0 and heard<memories.size()
        # An unanswered invitation may resume. Once answered, the print is
        # an optional action on Rae's visits, even after her fourth memory.
        if journey.last_photo_available() and not journey.state.evidence.has("last_photo") and not _deferred_photo():
            if from_dialogue_cue:offer_last_photo()
            else:host.offer_dialogue_cue("Rae",Vector2(1104,304),offer_last_photo)
            return true
        if can_talk:
            _talk({"speaker":"Rae", "ambient":true, "revisit":heard, "turns":memories[heard]},Callable(),from_dialogue_cue)
            return true
    if id=="TarotGuest" and offer_tarot_return():
        return true
    # Only the first idle conversation in the shop. Deliveries and story visits take precedence.
    if id=="bookseller" and from_dialogue_cue and host.view=="bookstore":
        var shelf:=preload("res://scripts/bookshop/profile.gd").new()
        if not shelf.data.seen.has("maya_guide"):
            _talk({"speaker":"Maya","ambient":true,"casual":true,"turns":[
                {"speaker":"Maya","zh":"小说在左边，推理的得往右找。中间那几本是街坊们包的，连我也不知道书名。柜台上有份导览，你慢慢逛。","en":"Fiction on the left, mysteries on the right. The neighbours wrapped those in the middle. Even I don’t know the titles. There’s a guide on the counter. Take your time."}
            ]},func():
                # A dismissed guide remains available on the next visit.
                shelf.store("seen","maya_guide",true)
                host.modal.finish()
                return true,true)
            return true
    if active():
        var turns := _resident_after_work(id)
        if not turns.is_empty():
            _talk({"speaker":ACTORS[id],"ambient":true,"casual":true,"news_key":_news_key(id,str(turns[0].zh)),"turns":turns},Callable(),from_dialogue_cue)
            return true
    var habit:=_habit_words(id)
    if not habit.is_empty():
        _greet(id,habit,from_dialogue_cue)
        return true
    if id=="Naonao" and host.view=="world" and is_instance_valid(host._street_road):
        var neighbour:=host._street_road.world.get_node_or_null("Naonao") as TextureRect
        if is_instance_valid(neighbour) and neighbour.is_visible_in_tree():
            var invitation:=neighbour.get_node_or_null("NeighbourChess")
            if invitation==null:
                invitation=preload("res://scripts/chess_corner/visitor.gd").new()
                invitation.name="NeighbourChess"
            invitation.invite_neighbour(host,neighbour)
            return true
    if AMBIENT.has(id):
        _greet(id,AMBIENT[id],from_dialogue_cue)
        return true
    if active() and ACTORS.has(id) and not journey.mail_small_talk(ACTORS[id]).is_empty():
        _talk({"speaker":ACTORS[id],"ambient":true,"casual":true,"turns":[]},Callable(),from_dialogue_cue)
        return true
    return false

# Only an optional second hello uses these replies. Use the same saved key
# in both languages. A cancelled hello stays available and a reply never
# creates a second notification, a delivery, or another checkpoint.
func _familiar_reply(id:String)->Array:
    match id:
        "resident":return ["我说的那一步，你可别告诉她我想悔棋。","Don’t tell her I wanted to take that move back."]
        "chef":
            if journey.state.events.recipe.done:return ["就这半个柠檬，我挤了三回了。","Third time I’ve squeezed this same half a lemon."]
            return ["小心袖口，刚擦过，还有点油。","Mind your sleeve. That spot’s still a bit greasy."]
        "community":
            if journey.state.events.dog_gift.done:return ["南星还在等你收它的邮费呢。","Star South’s still waiting for you to accept his postage."]
            if journey.state.events.mayor.done:return ["南星，爪子。……另一只。","Paw, Star South. …The other one."]
            return ["你等我翻一下，旧街名都写在后头。","Just a moment. The old street names are in the back."]
        "bookseller":
            if host.view=="bookstore":return ["借过，拿下你背后那本。","Excuse me, I just need that one behind you."]
            return ["幸好今天带了夹子。","Good thing I brought the pegs."]
        "record_clerk":
            if host.view=="record_store":return ["听完放这儿就行，我来收。","Just leave it here when you’re done. I’ll put it away."]
            return ["你眼睛好，帮我瞧瞧，还有吗？","You’ve got good eyes. See any more?"]
        "lookout":return ["瞧，就剩一道白浪了。","Just the wake now. See?"]
        "grocer":
            if int(host.core.state.minute)<720:return ["嘿，你这回站得好，正好替我挡太阳。","Stay right there. You’re keeping the sun off my greens."]
            return ["这把葱是咸鱼订的，可卖不得。","These spring onions are spoken for. Xianyu’s order."]
        "TarotGuest":
            if host.view=="tarot_shop":return ["嗯，这下平了。","There. Nice and flat."]
            if _wednesday_stall():return ["风一停，我就能腾出手喝茶了。","Once the wind drops I’ll have a hand free for my tea."]
            return ["好了。刚才数到哪儿了？","Right. Where was I?"]
        "FoodTruckGuest":
            if int(journey.state.day)==3:return ["远处那辆？不对，不是这班。","That one in the distance? No, wrong bus."]
            return ["嘶……还得再等等。","Ow. Still hot."]
        "Siri":return ["唧唧！","Chirp chirp!"]
        "BEETMAN":return ["……腌上也行。","…I could pickle it."]
        "guitarist":return ["嗯，少两个音，顺耳多了。","Mm. Better without those two notes."]
    return []

func _greet(id:String,first:Array,from_cue:bool)->void:
    var speaker:String=ACTORS[id]
    var key:=_news_key(id,first[0])
    var turns:Array=[]
    if active() and journey.state.get("heard_town_news",{}).has(key):
        # The resident's own pending news takes priority over an encore.
        if journey.mail_small_talk(speaker).is_empty():
            var reply:=_familiar_reply(id)
            if reply.is_empty():reply=first
            turns.append({"speaker":speaker,"zh":reply[0],"en":reply[1]})
    else:
        turns.append({"speaker":speaker,"zh":first[0],"en":first[1]})
    _talk({"speaker":speaker,"ambient":true,"casual":true,"news_key":key,"turns":turns},Callable(),from_cue)

func _habit_words(id:String)->Array:
    var minute:=int(host.core.state.minute)
    if host.view=="world" and KEEPER_SHOPS.has(id) and keeper_location(KEEPER_SHOPS[id])=="doorstep":
        match id:
            "bookseller":return ["书脊还有点潮，得摊开晾一会儿。","The spine’s still damp. I’ll leave it open to dry."]
            "TarotGuest":return ["等一下，我把牌收好。","Just a second, let me put these away."]
            "record_clerk":return ["还好，是根头发。我以为唱片划了。","Oh, it’s a hair. I thought the record was scratched."]
    match id:
        "record_clerk":
            if host.view=="record_store":return ["想听哪张？我正好歇会儿。","What do you fancy hearing? I could use a break."]
        "community":
            if int(journey.state.day)==2 and journey.state.events.cat_letter.done and not journey.state.events.food_application.done:
                return ["给中心买点橘子。南星鼻子可灵了，我得把袋口系好。","I’m getting oranges for the center. Star South can sniff these out. I’d better tie the bag shut."]
            if journey.state.events.mayor.done:
                return ["昨天那枚爪印晾了好久才干。","That paw print took ages to dry yesterday."] if int(journey.state.day)==2 else ["等我把这张收好，别又让南星踩上去了。","Let me put this away before Star South steps on it again."]
        "bookseller":
            if host.view=="bookstore":return ["梯子旁边的书刚收回来，书脊还潮着。你先翻架上那本吧。","The books by the ladder just came in. The spines are still damp. Try the one on the shelf."]
        "TarotGuest":
            if host.view=="world" and _wednesday_stall():return ["这边风比店里大。抽一张就压一张，上礼拜我追着一张牌跑了半条街。","It’s windier out here. I weigh each card down as I turn it. Last week I chased one halfway down the street."]
            if host.view=="tarot_shop":return ["布角又卷起来了，我拿牌盒压一压。","That corner keeps curling. I’ll weigh it down with the card box."]
        "grocer":
            if minute<720:return ["叶子朝里放。这边早上晒得快，摆反了，中午就蔫。","Leaves facing in. The sun hits this side early. Other way round and they’ll wilt by lunch."]
        "FoodTruckGuest":
            if int(journey.state.day)==3:return ["你也等环镇线？我替你往那头瞧着。","Waiting for the Loop too? I’ll keep an eye out."]
            if minute>=720 and minute<780:return ["我的那份先搁着，还烫呢。","I’ll let mine cool a bit."]
    return []

# Neighbours talk about something Anne actually delivered. Let the player
# leave mid-conversation and pick it up later, like any other town news.
const ROUND_VISITS := {
    "mayor:4": ["community", [
        ["cici","南星签完名，又往我的便签上踩了一脚。","Star South signed, then stepped right on my notepad."]
    ]],
    "theo:3": ["record_clerk", [
        ["Xanni","Theo 收到他姑妈那张卡了。谢谢你帮他找。","Theo got his aunt’s card. Thanks for finding it."]
    ]],
    "radio:3": ["record_clerk", [
        ["Xanni","Arthur 打电话来，问店里有没有刚才广播里那张唱片。","Arthur called to ask if I had the record he’d just heard on the radio."]
    ]],
    "music_home:2": ["community", [
        ["cici","小浣熊把贺卡举到南星耳朵边上了。","Raccoon held the card right up to Star South’s ear."],
        ["Anne","吓着它了？","Did it startle him?"],
        ["cici","没呀。每回一合上，它就拿鼻子拱开。","Nope. Every time it shut, he nudged it open with his nose."]
    ]]
}

# A signature gives Anne a keepsake. The Town Loop delivery has no extra visit.
const ROUND_POSTMARKS := ["mayor:4","theo:3","blank:2","radio:3","music_home:2"]

func round_postmarks()->Array[String]:
    var signed_mail:Array[String]=[]
    for token:String in ROUND_POSTMARKS:
        if not journey.delivery_record(token).is_empty():signed_mail.append(token)
    return signed_mail

func heard_round_visits()->Array[String]:
    # The desk receives only public event IDs, never dialogue or the text of a letter.
    var heard:Array[String]=[]
    var news:Dictionary=journey.state.get("heard_town_news",{})
    for token:String in ROUND_VISITS:
        var visit:Array=ROUND_VISITS[token]
        if news.has(_news_key(visit[0],visit[1][0][1])):heard.append(token)
    return heard

func _round_conversation(id:String)->Array:
    var day:int=int(journey.state.day)
    for token:String in ROUND_VISITS:
        var visit:Array=ROUND_VISITS[token]
        if visit[0]!=id:continue
        var on_day:=int(journey.event(token.get_slice(":",0)).day)
        if day<on_day or day>on_day+1 or journey.delivery_record(token).is_empty():continue
        if journey.state.get("heard_town_news",{}).has(_news_key(id,visit[1][0][1])):continue
        var turns:Array=[]
        for line:Array in visit[1]:
            turns.append({"speaker":line[0],"zh":line[1],"en":line[2]})
        return turns
    return []

func _resident_after_work(id: String) -> Array:
    var local_news:=_round_conversation(id)
    if not local_news.is_empty():return local_news
    var story:=_after_work_story(id)
    if story.is_empty() or journey.state.get("heard_town_news",{}).has(_news_key(id,story[0].zh)):return []
    return story

func _after_work_story(id:String)->Array:
    var events: Dictionary = journey.state.events
    match id:
        "community":
            # The second joke only makes sense if Anne stayed to hear
            # what happened to the notepad, not just the official stamp.
            if int(journey.state.day)>=2 and "mayor:4" in heard_round_visits() and not journey.delivery_record("mayor:4").is_empty():
                return [{"speaker":"Anne","zh":"南星踩的那张便签，你还留着吗？","en":"Did you keep that slip Star South stepped on?"},
                    {"speaker":"cici","zh":"夹在值班簿里了。","en":"I use it to mark my place in the duty book."},
                    {"speaker":"cici","zh":"现在一翻到那页，它就把爪子伸过来。","en":"Every time I open it there, out comes his paw."}]
        "bookseller":
            if events.maya_private.done:
                return [{"speaker":"Maya","zh":"伸一下手。就托住最底下那本。","en":"Give me a hand? Just hold the bottom book."},
                    {"speaker":"Anne","zh":"这本？","en":"This one?"},
                    {"speaker":"Maya","zh":"嗯。好了。谢谢你，Anne。","en":"Mm. There we go. Thanks, Anne."}]
    return []

const Invitation=preload("res://scripts/campaign/resident_invitation.gd")

func writing_reply()->bool:
    return active() and journey.token()=="returned_mayor:3" and _morning_seen()

func last_tab()->String:
    if journey.needs_case():
        return host._tr("遗物箱","Suitcase") if JourneyWords.collected(journey) else host._tr("上阁楼","Attic")
    if journey.needs_last_page():return host._tr("外婆的手记","Journal")
    return host._tr("写信","Write")

const JourneyWords=preload("res://scripts/campaign/heirloom_words.gd")

func _before_writing(short:bool)->String:
    if journey.needs_case():
        if JourneyWords.collected(journey):
            return host._tr("打开外婆的遗物箱","Open Grandma’s suitcase") if short else host._tr("九张纸条都在了。试试外婆箱子上的锁。","All nine strips are here. Try the lock on Grandma’s suitcase.")
        if host.view=="postal_loft":return host._tr("看看外婆留下的箱子","Look inside Grandma’s suitcase")
        return host._tr("邮局阁楼 · 外婆的箱子","Post office attic · Grandma’s suitcase") if short else host._tr("回邮局，从右间上阁楼。外婆的箱子还在那儿。","Head upstairs from the post office workroom. Grandma’s suitcase is in the attic.")
    if journey.needs_last_page():
        return host._tr("窗边书桌 · 外婆的手记","Window desk · Grandma’s journal") if short else host._tr("把外婆的手记带到邮局右间，坐在窗边翻一翻。","Take Grandma’s journal to the window desk in the post office workroom.")
    return ""

func _after_last_page()->void:
    if not is_inside_tree() or journey.token()!="somewhere:0" or journey.needs_case() or journey.needs_last_page():return
    if at("post_office") and not is_instance_valid(host.modal) and not host.busy:
        open_current.call_deferred()

func open_current(during_passage:bool=false, from_dialogue_cue := false, open_insert:=true)->void:
    if (host.busy and not during_passage) or opening:return
    var current:Dictionary=journey.current_step()
    if current.is_empty():satchel();return
    if journey.needs_case():
        host._close()
        if JourneyWords.collected(journey):
            preload("res://scripts/campaign/heirloom_box.gd").show_box(host)
        elif host.view=="post_office_room" and host.post_office_room_index==1:open_attic()
        elif host.view=="postal_loft":
            var suitcase:=host.stage.find_child("LoftKeepsakeCase",true,false) as BaseButton
            if suitcase:suitcase.grab_focus()
        else:satchel()
        return
    if not at(str(current.place)) and not field_mail():satchel();return
    if current.kind=="sound" and absf(host.walker.foot.x-_anchor(current.place))>=CARD_PICKUP_DISTANCE:
        host._close()
        interact_here(true)
        return
    if host.view=="world" and str(current.place) in host.SHOP_INTERIORS:
        host._enter_shop(str(current.place))
        return
    host._close()
    # A shortcut can bypass the street bubble. Never drop a handoff in the
    # middle of an empty street while Siri or Arthur's drawing is absent.
    if host.view=="world" and journey.token() in ["food_application:1","music_home:2"]:
        var receiver:Control=host.resident_portrait("Siri")
        if journey.token()=="music_home:2":
            if not is_instance_valid(target) or not target.has_meta("held_by"):return
            receiver=target.get_meta("held_by").get_ref() as Control
        if not host.SpeechArt.painted(receiver) or not host._street_road.world.is_ancestor_of(receiver):return
    if is_instance_valid(host.walker):host.walker.cancel();host.walker.manual_enabled=false
    if at("post_office") and _awaiting_pickup() and _morning_seen():
        _show_pile()
        return
    if at("post_office") and host.post_office_room_index==1 and current.kind=="talk" and current.get("speaker") in ["Mossner","Theo"]:
        _return_to_mossner()
        return
    # Star South already chose the wording. Only enclosing and posting
    # the reply are left; use the public counter from every entry point.
    if writing_reply() and host.post_office_room_index==1:
        var room=host.stage.get_node_or_null("PostOfficeInterior")
        if room==null or room.transitioning:return
        room.show_room(0)
        if not room.transitioning:return
        await room.room_changed
        if not is_instance_valid(room) or not room.is_inside_tree() or host.busy or is_instance_valid(host.modal):return
        if host.post_office_room_index!=0 or not writing_reply():return
    if _needs_food_stash():
        var overlay:Control=host._overlay(false,.45)
        overlay.name="FoodStash"
        for figure in host._street_road.ambient_figures:
            if is_instance_valid(figure) and figure.visible and figure.has_meta("campaign_resident"):
                figure.hide()
                overlay.tree_exiting.connect(figure.show,CONNECT_ONE_SHOT)
        if is_instance_valid(target) and target.name=="StashAtTree":
            var clue:Control=target
            clue.hide()
            overlay.tree_exiting.connect(func():
                if is_instance_valid(clue):clue.visible=_needs_food_stash(),CONNECT_ONE_SHOT)
        var board:=FoodStash.new()
        board.name="StashBoard"
        UI.place(board,overlay,Rect2(0,0,1600,900))
        board.configure(self)
        return
    if _handoff_paused():
        _start_conversation(current)
        return
    # The recipient opens her own mail. Witnesses elsewhere can still
    # identify the exterior without starting the delivery.
    if _flyer_reply_paused() or journey.token() in ["cat_letter:1","cat_letter:5","theo:0","theo:3","theo:4","theo:5"]:
        _start_conversation(current)
        return
    # The loan slip established who can recognise the handwriting. Let
    # Anne show the closed envelope to that person here, without choosing
    # a name a second time. Only the ensuing conversation gives a receipt.
    if journey.token()=="rae:1" and has_mail_to_present():
        _present_letter(current.merged({"speaker":"Rae"},true))
        return
    if (current.kind=="talk" or journey.token()=="blank:1") and has_mail_to_present():
        _present_letter(current)
        return
    if current.kind=="talk":
        # The first presentation returned above. Resume at the saved sentence.
        if from_dialogue_cue or journey.token()=="cici_forward:2":_start_conversation(current)
        else:_talk(current)
        return
    if current.kind=="purchase" or (current.get("handoff_item","")=="bone" and not journey.bone_given()):
        var root:Control = host._overlay(false,0.10)
        root.name = "CampaignBoneTrade"
        var trade := BoneTrade.new()
        UI.place(trade,root,Rect2(0,0,1600,900))
        trade.configure(self,current.kind=="purchase")
        return
    if current.kind=="manuscript":
        _show_manuscript(journey.current_id())
        return
    _open_paper(current)
    if open_insert and host.modal is Paper:host.modal.open_pending_insert()

# Only the current scene holds its next print, until the viewer takes over.
# No evidence, inventory entry or click target exists before submit succeeds.
var _loading_print: String = ""

func _prepare_print(holder: Control, current: Dictionary) -> void:
    if not _loading_print.is_empty() or current.get("ambient",false):return
    for key:String in current.get("gives",{}):
        if not Photos.has(key):continue
        _hold_paper_texture(holder,str(Photos.info(key).path),"next_print")
        return

func prepare_irene_stock(holder:Control)->void:
    # Warm only the blank stock under the flap. The seven scans still wait
    # for collection and reading permission in CampaignPaper.
    var stock:Dictionary=AuthoredMail.CATALOG.data["war_sheet"]
    _hold_paper_texture(holder,AuthoredMail.ROOT+str(stock.get("cutout",stock.file)),"blank_stock")

func _hold_paper_texture(holder:Control,path:String,key:StringName)->void:
    if not _loading_print.is_empty():return
    if ResourceLoader.has_cached(path):
        holder.set_meta(key,load(path))
        return
    if ResourceLoader.load_threaded_request(path,"Texture2D")!=OK:return
    _loading_print=path
    while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
        await get_tree().process_frame
        if _loading_print!=path:return
    var texture:=ResourceLoader.load_threaded_get(path) as Texture2D
    _loading_print=""
    if texture!=null and is_instance_valid(holder) and holder.is_inside_tree():
        holder.set_meta(key,texture)

func _exit_tree()->void:
    if not _desk_request.is_empty():
        ResourceLoader.load_threaded_get(_desk_request)
        _desk_request=""
    if not _loading_print.is_empty():
        ResourceLoader.load_threaded_get(_loading_print)
        _loading_print=""

func _open_paper(current:Dictionary)->void:
    if journey.token()=="solmere:0" and Sharing.active(journey.state):
        if journey.sharing_waiting():
            SharingDesk.present(host,"recover")
            return
        # Keep pickup and opening as two separate durable actions. The
        # existing writer owns both; the page only appears after verification.
        if journey.state.sharing_week.reply.is_empty():
            if has_meta("opening_public_reply"):return
            set_meta("opening_public_reply",true)
            var was_busy:bool=host.busy
            host.busy=true
            var filed:bool=await journey.file_sharing_reply(get_tree())
            remove_meta("opening_public_reply")
            if not is_inside_tree():return
            host.busy=was_busy
            if not filed:
                host._window_close_deferred=false
                host._show_save_problem(host._tr("回信没存上，再打开一次","Couldn’t save the reply. Open it again to retry."),journey.last_error)
                return
            host._clear_save_problem()
            if host._window_close_deferred and not was_busy:
                host._close_window_after_save.call_deferred()
                return
            if journey.token()!="solmere:0":return
        current=journey.current_step()
    if journey.token()=="anonymous:0":
        host._map()
        return
    var prints:Array[Texture2D]=[]
    var last:bool=journey.token()=="somewhere:0"
    var previous:bool=host.busy
    if last:
        if journey.needs_case():return
        if journey.needs_last_page():
            FieldBook.show_book(host,_after_last_page,false,true)
            return
        if has_meta("opening_last_sheet"):return
        set_meta("opening_last_sheet",true)
        host.busy=true
        prints=await Paper.prepare_last_sheet(get_tree(),journey.state)
        remove_meta("opening_last_sheet")
        if not is_inside_tree():return
        host.busy=previous
        if host._window_close_deferred and not previous:
            host._close_window_after_save.call_deferred()
            return
        if journey.token()!="somewhere:0":return
    var paper:=Paper.new();host.modal=paper
    # Mount the sheet, type controls and photograph on separate frames.
    # Expose them together, with the caret live on the first visible frame.
    if last:
        host.busy=true
        paper.set_meta("mounting_letter",true)
        # The desk now shows these two photographs on proof, not on open.
        # Retain their textures until the paper leaves, including edits.
        paper.set_meta("farewell_prints",prints)
        paper.process_mode=Node.PROCESS_MODE_DISABLED
        paper.modulate.a=0.0
    UI.place(paper,host,Rect2(0,0,1600,900))
    _prepare_print(paper,current)
    await paper.configure(self,current)
    if last:
        if not is_inside_tree():return
        host.busy=previous
        if is_instance_valid(paper) and host.modal==paper:
            paper.remove_meta("mounting_letter")
            paper.process_mode=Node.PROCESS_MODE_INHERIT
            paper.modulate.a=1.0
            paper.editor.grab_focus()
        if host._window_close_deferred and not previous:host._close_window_after_save.call_deferred()
    if journey.token() in ["grandmother:3","last_letter:1"]:
        host.sound.play_emotional(paper)

func _show_manuscript(id:String)->void:
    if id=="future_self":
        if host.view!="postal_loft" or not journey.state.evidence.has("attic_key") or not journey.available(id):return
    elif id=="maya_truth":
        if host.view!="post_office_room" or not journey.state.flags.get("maya_letter_permission",false):return
        var room:Node=host.stage.get_node_or_null("PostOfficeInterior")
        if room==null or room.transitioning or room.room_index!=1:return
    else:return
    var progress:Dictionary=journey.state.events[id]
    var pending_maya_read:bool=id=="maya_truth" and int(progress.step)==1 and not journey.state.flags.get("maya_letter_read",false)
    if not progress.done and (id=="future_self" or pending_maya_read):
        # A second pickup of the same active letter has no selection change.
        if journey.state.selected!=id and not journey.select(id):
            host._show_save_problem(localized_error(journey.last_error))
            return
        if journey.current_step().kind=="sequence":
            open_current()
            return
    var expected:String=journey.token(id)
    var step:Dictionary=journey.event(id).steps[0] if id=="future_self" else journey.event(id).desk_reading
    var finish:=func(read_sheets:Array)->void:
        if not progress.done and expected in ["future_self:0","maya_truth:letter"]:
            if host.busy or not is_instance_valid(host.modal):return
            var error:=await complete_filed_step(host.modal,expected,{"read_sheets":read_sheets},str(step.place))
            if not is_inside_tree():return
            if not error.is_empty():host._show_save_problem(localized_error(error))
        else:
            if id=="future_self" and journey.attic_unlocked_day()>=3 and not journey.inspect_attic(0,3):
                host._show_save_problem(localized_error(journey.last_error))
                return
            host._close(true)
    preload("res://scripts/campaign/kept_letter_viewer.gd").show_manuscript(host,id,step.manuscripts,finish)
    if id=="maya_truth" and is_instance_valid(host.modal):
        var envelope:=host.stage.get_node_or_null("DeskMayaLetter") as Button
        if is_instance_valid(envelope):
            envelope.hide()
            host.modal.tree_exited.connect(envelope.show,CONNECT_ONE_SHOT)

var _strip_art: Dictionary = {}
var _strip_started_frame:=-1

func _prepare_saturday_strip() -> void:
    # Start as soon as the flyer is picked up. Keep the same warm-up for
    # players resuming with it already in hand. The comic is still shown
    # only after Saturday has signed and the delivery is committed.
    if _strip_art.has("pending"):return
    # Keep the first texture upload out of the frame that retires the flyer.
    _strip_started_frame=Engine.get_frames_drawn()
    SaturdayComic.prepare(_strip_art)
    _strip_art["pending"]=true

# A hello costs no stamp. Only offer fresh conversation, and use the same
# rule for the addressee as for anyone else on that street.
func _unheard_hello(id:String)->Dictionary:
    if not ACTORS.has(id):return {}
    var person:String=ACTORS[id]
    var turns:=_resident_after_work(id)
    if turns.is_empty():
        var words:=_habit_words(id)
        if words.is_empty():words=AMBIENT.get(id,[])
        if not words.is_empty() and not journey.state.get("heard_town_news",{}).has(_news_key(id,words[0])):
            turns.append({"speaker":person,"zh":words[0],"en":words[1]})
    var chat:={"speaker":person,"ambient":true,"casual":true,"turns":turns}
    if not turns.is_empty():chat.news_key=_news_key(id,turns[0].zh)
    elif journey.mail_small_talk(person).is_empty():return {}
    return chat

func _offer_hello(root:Control,notes:Control,person:String,body:Rect2,envelope:Rect2)->void:
    if not body.has_area() or host.view=="post_office_room":return
    var actor_id:Variant=ACTORS.find_key(person)
    if actor_id==null:return
    var chat:=_unheard_hello(str(actor_id))
    if chat.is_empty():return
    var extent:=Vector2(104,69)
    var avoid:Array[Rect2]=[envelope.grow_individual(0,0,0,66)]
    if host.view=="world" and is_instance_valid(host.walker):
        var courier=host.walker
        var local:=root.get_global_transform_with_canvas().affine_inverse()
        avoid.append(local*courier.get_global_transform_with_canvas()*courier._actor_rect())
    var position:=preload("res://scripts/rebuild/authored_dialogue_art.gd").speech_position(body,extent,Rect2(18,22,1564,848),avoid)
    if Rect2(position,extent).intersects(avoid[0]):return
    var label:String=host._tr("和%s聊聊","Chat with %s")%host._tr(person,EN_SPEAKERS.get(person,person))
    var bubble:TextureButton=host._new_dialogue_bubble(label)
    bubble.name="NeighbourHello"
    bubble.tooltip_text=label
    UI.place(bubble,notes,Rect2(position,extent))
    if is_instance_valid(notes.slip):
        notes.slip.visibility_changed.connect(func():bubble.visible=not notes.slip.visible)
    var token:String=journey.token()
    bubble.pressed.connect(func():
        if host.modal!=root or host.busy or host._modal_dismissing_id!=0 or journey.token()!=token:return
        if root.get_meta("offering",false) or not bubble.is_visible_in_tree():return
        _start_conversation(chat))

func _present_letter(current:Dictionary,other_person:String="")->void:
    var root:Control=host._overlay(false,.14,true)
    root.name="ShowCarriedLetter"
    var person:String=str(current.get("speaker","")) if other_person.is_empty() else other_person
    if journey.token()=="offer:1" and person=="周晓六":
        _prepare_saturday_strip()
    var recipient_anchor:=Vector2(797,488)
    var portrait_area:=Rect2()
    var actor:Control=host.resident_portrait(person)
    # At the chess table the seated guest can replace the street sprite.
    # Only the actual recipient is a drop target, never the player opposite.
    if not is_instance_valid(actor) and current.get("place")=="chess_stall" and host.view=="world" and is_instance_valid(host._street_road):
        var visitor=host._street_road.world.get_node_or_null("ChessVisitor")
        if visitor and visitor.guest=="resident" and person=="Arthur" and is_instance_valid(visitor.figure) and visitor.figure.is_visible_in_tree():
            actor=visitor.figure
    if not is_instance_valid(actor) and other_person.is_empty() and person in ["南星","小浣熊","镇长"] and is_instance_valid(supplied_actor):
        actor=target if person=="小浣熊" and is_instance_valid(target) else supplied_actor
    if is_instance_valid(actor):
        var to_paper:=root.get_global_transform_with_canvas().affine_inverse()*actor.get_global_transform_with_canvas()
        var center:=to_paper*(actor.size*Vector2(.52,.54))
        if Rect2(46,64,1508,762).has_point(center):
            recipient_anchor=center
            # Exclude the clear gutters around the resident. Some shop art is
            # much wider than the counter, so stay within the receiving lane.
            portrait_area=to_paper*Rect2(actor.size*Vector2(.15,.06),actor.size*Vector2(.70,.88))
    if is_instance_valid(target) and target.visible:
        host._closeup_hidden_residents.append(weakref(target))
        target.hide()
    var item:=preload("res://scripts/campaign/postal_object_transfer.gd").OfferedLetter.new()
    item.station=root
    item.name="PresentEnvelope";item.flat=true
    DailyDesk.bare(item)
    item.set_meta("owns_interaction_feedback",true)
    item.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    item.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    # The resident and the paper label form one button and one drop target.
    var receive_at:=Rect2(clampf(recipient_anchor.x-150,16,1284),clampf(recipient_anchor.y-50,64,722),300,162)
    # Leave the street and both faces clear. Opening notes never moves a hit target.
    var role:=AuthoredMail.sealed_for(journey.current_id())
    var native:=AuthoredMail.envelope_size(role)
    var upright:=native.y>native.x
    # Keep a portrait card tall, with its own strip of space below the art.
    var area:=Vector2(330,376) if upright else Vector2(460,270)
    var dimensions:=native*minf(1.15,minf(area.x/native.x,area.y/native.y))
    var middle:=1250 if recipient_anchor.x<800 else 292
    var item_rect:=Rect2(middle-area.x*.5,30 if upright else 72,area.x,area.y+60)
    UI.place(item,root,item_rect)
    var face:=Control.new()
    face.name="Face"
    face.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(face,item,Rect2(Vector2.ZERO,item_rect.size))
    place_carried_exterior(face,journey.current_id(),Rect2((area-dimensions)*.5,dimensions))
    if journey.current_id() in ["rae","blank"]:
        var outside:=UI.label(face,host._tr("收件人亲启","For the recipient only"),Rect2(50,160,360,42),22,Color("48392f"))
        outside.name="RecipientOnly"
        outside.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        outside.add_theme_font_override("font",preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf"))
        outside.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var recipient:=preload("res://scripts/campaign/postal_object_transfer.gd").Destination.new()
    recipient.name="OfferToResident"
    recipient.station=root
    item.recipient=recipient
    DailyDesk.bare(recipient)
    recipient.set_meta("owns_interaction_feedback",true)
    recipient.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    var addressee:String=host._tr(person,EN_SPEAKERS.get(person,person))
    if person=="周晓六":addressee=_artist_name()
    # A witness and the eventual recipient have the same affordance. Only
    # their reply tells Anne whether this letter belongs here.
    recipient.accessibility_name=host._tr("给%s看","Show to %s")%addressee
    # The raccoon on the chess street is the same Siri met at the market.
    # Keep the authored speaker key for portraits and existing saves.
    if person in ["小浣熊","Siri"]:recipient.accessibility_name=host._tr("给 Siri 看","Show to Siri")
    recipient.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    UI.place(recipient,root,receive_at)
    recipient.portrait_hit=portrait_area.intersection(receive_at.grow_individual(0,190,0,0))
    recipient.portrait_hit.position-=receive_at.position
    recipient.enable_receiving_mark()
    recipient.hide()
    var is_flyer:bool=journey.current_id()=="offer"
    var action:String=host._tr("拿起广告单","Pick up the flyer") if is_flyer else host._tr("拿起信件","Pick up the letter")
    if role=="music_folded":action=host._tr("拿起贺卡","Pick up the card")
    var instruction:=UI.label(face,action,Rect2((area.x-330)*.5,area.y+12,330,48),28,UI.ACTION_INK)
    instruction.name="LetterAction"
    var pick_up_text:=instruction.text
    item.accessibility_name=pick_up_text
    if role=="cloth_closed":item.accessibility_description=host._tr("布面信封","Cloth envelope")
    instruction.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    UI.contain_caption(instruction)
    instruction.size=Vector2(330,48)
    instruction.add_theme_stylebox_override("normal",UI.label_stock(Color("f4ead7"),Vector2(6,2)))
    var destination_label:=UI.label(recipient,recipient.accessibility_name,Rect2(0,102,300,60),26,UI.ACTION_INK)
    destination_label.name="ReceiveLabel"
    destination_label.add_theme_font_override("font",UI.ACTION_FONT)
    destination_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    UI.contain_caption(destination_label)
    destination_label.size=Vector2(300,60)
    destination_label.add_theme_stylebox_override("normal",UI.label_stock(Color("f4ead7"),Vector2(6,2)))
    face.pivot_offset=item_rect.size*.5
    face.position.y=29.0
    face.modulate.a=0.0
    var arrive:=face.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    arrive.tween_property(face,"position:y",0.0,.22)
    arrive.tween_property(face,"modulate:a",1.0,.22)
    var notes:=preload("res://scripts/campaign/postal_object_transfer.gd").FieldNotes.new()
    UI.place(notes,root,Rect2(0,0,1600,900))
    var inside_shop:=is_instance_valid(actor) and actor.name=="ShopResident"
    # Leave the flyer and Saturday in view. Keep the evidence in the journal.
    var sources:Array[String]=[]
    if not (is_flyer and person=="周晓六"):
        sources=_presentation_sources()
    notes.setup(sources,item_rect,host.preferences.values.language=="en",inside_shop)
    _offer_hello(root,notes,person,portrait_area,item_rect)
    notes.paper_handled.connect(func(kind:String):host.sound.play(kind,-3.0))
    var lift:=func():
        if recipient.visible or root.get_meta("offering",false):return
        item.lift_id+=1
        item.comparing=is_instance_valid(notes.slip) and notes.slip.is_visible_in_tree()
        item.set_process_input(true)
        notes.hide()
        arrive.kill()
        face.modulate.a=1.0
        instruction.text=host._tr("放回","Put down")
        item.accessibility_name=instruction.text
        recipient.show()
        host.sound.play("letter_lift")
    item.focus_entered.connect(func():face.position.y=-5.0)
    item.focus_exited.connect(func():face.position.y=-10.0 if recipient.visible else 0.0)
    # The held original turns toward the resident when their hand has focus.
    var hand_tilt:float=signf(receive_at.get_center().x-item_rect.get_center().x)*.045
    recipient.focus_entered.connect(func():face.rotation=hand_tilt)
    recipient.focus_exited.connect(func():face.rotation=0.0)
    item.picked.connect(lift)
    var put_back:=func():
        if recipient.visible or root.get_meta("offering",false):
            host.sound.play("letter_return",-2.0)
        if item.lift_motion!=null:item.lift_motion.kill()
        item.set_process_input(false)
        root.set_meta("offering",false)
        item.mouse_filter=Control.MOUSE_FILTER_STOP
        face.scale=Vector2.ONE
        recipient.hide()
        notes.show()
        instruction.text=pick_up_text
        item.accessibility_name=pick_up_text
        instruction.show()
        face.position=Vector2(0,-5.0 if item.has_focus() else 0.0)
        face.rotation=0.0
        item.grab_focus()
    item.returned.connect(put_back)
    item.pressed.connect(func():
        if item.released_outside or root.get_meta("offering",false):return
        if recipient.visible:
            put_back.call()
            return
        lift.call()
        item.lift_motion=item.create_tween()
        item.lift_motion.tween_property(face,"position:y",-10.0,.14).set_trans(Tween.TRANS_SINE)
        recipient.grab_focus())
    var presented_token:String=journey.token()
    # Until the paper arrives the player may take it back. A cancelled
    # transfer must never overwrite a previous witness, even on disk.
    var delivered:=func():
        if host.modal!=root or journey.token()!=presented_token:return
        if other_person.is_empty() and presented_token!="blank:1" and not at(str(current.place)):
            put_back.call()
            return
        # Once received, a focus change must not recall the letter mid-write.
        item.set_process_input(false)
        # These sealed handoffs advance through a single verified save.
        # A visit to another witness still leaves the envelope in the bag.
        var showing_original:=presented_token in ["blank:1","rae:1"] and other_person.is_empty()
        if not showing_original:
            var mode:int=root.process_mode
            root.process_mode=Node.PROCESS_MODE_DISABLED
            host.busy=true
            var recorded:bool=await journey.remember_witness(get_tree(),presented_token,person)
            if not is_inside_tree():return
            host.busy=false
            if is_instance_valid(root):root.process_mode=mode
            if not recorded:host._window_close_deferred=false
            elif host._window_close_deferred:host._close_window_after_save.call_deferred()
            if not is_instance_valid(root) or host.modal!=root or journey.token()!=presented_token:return
            if not recorded:
                put_back.call()
                host._show_save_problem(localized_error(journey.last_error));return
            host._clear_save_problem()
        # Keep the search intact until the actual handoff. If the player
        # closes the conversation, the same letter is still in the bag.
        if presented_token=="mayor:1" and other_person.is_empty():_refresh_task_caption()
        # Hand-to-hand paper, never a signature or a verdict on this guess.
        host.sound.play("letter_slide",-3.0)
        if not other_person.is_empty():
            var words := _referral_words(presented_token,person)
            var reply := {"speaker":person,"ambient":true,"referral_token":presented_token,
                "turns":[{"speaker":person,"zh":words[0],"en":words[1]}]}
            _start_conversation(reply)
        elif showing_original:
            var match_id:="rae" if presented_token=="rae:1" else "chen"
            var error:=await complete_filed_step(root,presented_token,{"choice":match_id},str(current.place))
            if not is_inside_tree():return
            if not error.is_empty():
                put_back.call()
                host._show_save_problem(localized_error(error))
            else:
                _start_conversation(journey.current_step())
        else:_start_conversation(current)
    var offer:=func(held:int):
        if host.modal!=root or journey.token()!=presented_token or root.get_meta("offering",false):return
        # A queued drop belongs only to the lift that produced it.
        if not recipient.visible or held!=item.lift_id:return
        root.set_meta("offering",true)
        if item.lift_motion!=null:item.lift_motion.kill()
        recipient.hide()
        instruction.hide()
        item.mouse_filter=Control.MOUSE_FILTER_IGNORE
        var time:=.30
        var handoff:=root.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        handoff.tween_property(face,"position",receive_at.get_center()-item_rect.position-face.pivot_offset,time)
        handoff.tween_property(face,"scale",Vector2(.33,.33),time)
        handoff.tween_property(face,"rotation",hand_tilt,time)
        item.lift_motion=handoff
        handoff.finished.connect(delivered,CONNECT_ONE_SHOT)
    recipient.pressed.connect(func():offer.call(item.lift_id))
    recipient.received.connect(func(source):
        face.position=item.release_at-source.grip
        offer.call_deferred(item.lift_id))
    var dismiss:=func():
        if item.lift_motion!=null:item.lift_motion.kill()
        item.set_process_input(false)
        host._dismiss_modal(true)
    var close:=UI.tool_close(root,Vector2(minf(1518,item_rect.end.x+12),maxf(12,item_rect.position.y-8)),dismiss)
    close.name="ClosePresentEnvelope"
    close.accessibility_name=host._tr("收回信封","Put the envelope away")
    # A keyboard arrival should be able to pick up the paper immediately.
    item.grab_focus()

func _recognizes_letter(token:String,person:String)->bool:
    return LETTER_REFERRALS.get(token,{}).has(person)

func _heard_referrals(token:String,saved:Dictionary)->Array:
    if saved.has("heard_directions"):
        var directions:Array=saved.heard_directions.duplicate()
        # The bone purchase can supply a lead before the flyer is active.
        # Older saves filed later conversations in a second list.
        if token=="offer:1":
            for person:String in saved.get("heard_referrals",[]):
                if person not in directions:directions.append(person)
        return directions
    var heard:Array=saved.get("heard_referrals",[]).duplicate()
    if NEW_ANONYMOUS_WITNESSES.has(token):heard.erase(NEW_ANONYMOUS_WITNESSES[token])
    return heard

# A first miss draws attention to something already on the outside.
# Only LETTER_REFERRALS are eyewitness accounts that belong on the map.
const SECOND_LOOK := {
    "mayor:1":["爪印旁边还有一行小字。","There’s small print beside the paw print."],
    "offer:1":["右下角印着一支铅笔。","There’s a pencil in the bottom right corner."],
    "returned_mayor:1":["名字涂掉了，爪印倒清楚。","The name’s gone, but the paw print is clear."],
    "cat_letter:1":["封蜡里粘了根毛。","There’s a hair in the wax."],
    "food_application:1":["像是从菜单上撕下来的。","It looks like a scrap of a menu."],
    "cici_forward:2":["旧标签底下是 cici 的名字。","That’s cici’s name under the labels."],
    "war_letter:2":["找 Arthur？他在树下摆棋呢。","Arthur? He’s setting up his chessboard under the tree."],
    "blank:1":["环镇线","Town Loop"],
    "anonymous:1":["傍晚看云？得找个屋顶挡不住的地方。","Watching clouds at dusk? Somewhere above the rooftops."],
    "anonymous:2":["收摊了还留着一份饭。","Someone set aside a meal at closing time."],
    "anonymous:3":["你说的那块蓝布，我没见过。","I haven’t seen that blue cloth."],
    "old_quarrel:1":["邮戳边上有两个字母。","There are two initials beside the postmark."],
    "visible:1":["是报名表。上面写着「音乐交流」。","It’s an application. It says “Music Exchange.”"],
    "solmere:1":["给全镇的？放我这儿可没几个人看得见。","For the whole town? Hardly anyone would see it here."],
    "rae:1":["节目单可没写台下坐着谁。","A programme won’t tell you who was in the audience."],
    "music_home:2":["找 Siri？面包袋一响，它耳朵就竖起来了。","Looking for Siri? One rustle of a bread bag and his ears prick right up."]
}

const LOCAL_REPLIES := {
    "闹闹":["没见过这笔迹。","I’ve never seen that handwriting."],
    "尘缘":["小心，杯底有水。你先拿着吧。","Careful, the table’s wet. Hang on to it."],
    "BEETMAN":["我手上全是泥，先别给我。","My hands are muddy. You hold it."],
    "Maya":["我也认不出来。","I can’t place it either."],
    "咸鱼":["拿高点，我手上全是油。嗯，不是我的。","Hold it up a little. My hands are greasy. No, that’s not mine."],
    "cici":["我看看背面……还是认不出来。","Let me see the back… No, I can’t tell."],
    "Xanni":["我也没见过。","I haven’t seen it either."],
    "Arthur":["这封你得再问问。","You’ll have to ask around."],
    "冥冥":["我没见过。别放这儿，筐底下有水。","I haven’t seen it. Mind the water under the crate."],
    "Rae":["拿稳了，风大。我也认不出来。","Hold on tight, it’s windy. I can’t place it."],
    "Theo":["抱歉，帮不上忙。","Sorry, I can’t help with that one."],
    "夏透明":["这封不是给我的。","That one isn’t for me."]
}

func _referral_words(token:String,person:String)->Array:
    if token=="blank:1":return SECOND_LOOK[token]
    var local:Array=LETTER_REFERRALS.get(token,{}).get(person,[])
    if not local.is_empty():return local
    if person=="Siri":return ["Siri 嗅了嗅信封，把它推回 Anne 手边。","Siri sniffs the envelope and nudges it back into Anne’s hand."]
    var saved:Dictionary=journey.work(token.get_slice(":",0))
    if _heard_referrals(token,saved).is_empty() and SECOND_LOOK.has(token):
        return SECOND_LOOK[token]
    if person=="尘缘" and int(journey.state.day)==3:return ["不是我的。","It’s not mine."]
    return LOCAL_REPLIES.get(person,["这封我也认不出。","I don’t recognise this one either."])

# A folded task slip has three short lines. Keep the distinctive part
# Anne heard. The complete spoken words stay on the map and in the journal.
# A partial clue can still be followed up from the open slip.
const WITNESS_NOTES := {
    "mayor:1":{
        "咸鱼":["社区中心的\n圆戳","Community\ncenter stamp"],
        "Maya":["社区中心寄的\n借书单上有爪印","Loan slip from\nthe community\ncenter"]},
    "offer:1":{
        "Maya":["试笔纸上的\n一排小鸭子","A row of ducks\non scrap paper"],
        "咸鱼":["海阶居民楼前\n画画的姑娘","Sketching at\nSea Steps"],
        "cici":["海阶居民楼下的\n小黄鸭鞋","Duck shoes at\nSea Steps"]},
    "returned_mayor:1":{"咸鱼":["昨天那根骨头\n是给谁的？","Who got\nyesterday’s\nbone?"]},
    "cat_letter:1":{
        "咸鱼":["海阶居民楼前\n找闹闹","Sea Steps\nFind Naonao"],
        "冥冥":["海阶居民楼前\n找闹闹","Sea Steps\nFind Naonao"]},
    "food_application:1":{"咸鱼":["回集市的菜筐里\n伸出一只爪子","A paw in a\nmarket crate"]},
    "cici_forward:2":{"咸鱼":["社区中心\n找 cici","Find cici at the\ncommunity centre"]},
    "war_letter:2":{"cici":["树下的 Arthur\n记得旧门牌","Arthur knows\nthe old address"]},
    "anonymous:1":{"咸鱼":["观景台上\n有人架望远镜","A telescope\nat the lookout"]},
    "anonymous:2":{"冥冥":["餐车柜台下\n留着一盒饭","A meal under\nthe food truck\ncounter"]},
    "anonymous:3":{"cici":["周三在社区中心\n铺蓝布","Blue cloth at\nthe center\non Wednesdays"]},
    "old_quarrel:1":{
        "Maya":["节目单上的\n铅笔擦痕","Eraser marks\non the bill"],
        "Xanni":["昨天在棋摊\n看见留座的人","Saw a friend at\nthe chess table\nyesterday"]},
    "visible:1":{"Xanni":["音乐交流在\n社区中心报名","Sign up at\nthe community\ncenter"]},
    "solmere:1":{"咸鱼":["社区中心能让\n更多人看见","More readers\nat the center"]},
    "rae:1":{
        "Maya":["Rae 想听\n晚场的录音","Rae wants the\nlate show"],
        "Xanni":["观景台有人\n记得那场演出","Someone at\nthe lookout\nremembers"]},
    "music_home:2":{
        "cici":["Siri 常去树下\n找 Arthur","Siri visits\nArthur under\nthe tree"],
        "咸鱼":["Siri 往棋摊\n那边跑了","Siri ran to\nthe chess table"]}
}
const OPEN_LEADS := {
    "offer:1":"Maya", "returned_mayor:1":"咸鱼", "food_application:1":"咸鱼",
    "old_quarrel:1":"Maya", "rae:1":"Maya"
}

# A later detail (e.g. ducks drawn in Maya's shop) must not displace
# a place that somebody already mentioned. Never use an unplayed line.
func _route_witness(token:String,heard:Array)->String:
    var partial:String=OPEN_LEADS.get(token,"")
    for i in range(heard.size()-1,-1,-1):
        var person:=str(heard[i])
        if person!=partial and _recognizes_letter(token,person):return person
    return partial if not partial.is_empty() and partial in heard and _recognizes_letter(token,partial) else ""

# A note can take Anne to a place she picked or was actually told about.
# Never infer a destination from the objective. The map still accepts a wrong guess.
const SPOKEN_STOPS := {
    "mayor:1":"community_center", "offer:1":"residential", "cat_letter:1":"residential",
    "cici_forward:2":"community_center", "war_letter:2":"chess_stall",
    "anonymous:1":"lookout", "anonymous:2":"food_truck", "old_quarrel:1":"chess_stall",
    "visible:1":"community_center", "solmere:1":"community_center", "rae:1":"lookout",
    "music_home:2":"chess_stall"
}

# Only the person who actually names a place can offer a direct walk.
# Partial leads, guesses and the changing Wednesday table stay in the notes.
func _spoken_stop(token:String,person:String)->String:
    if token.is_empty() or not _recognizes_letter(token,person) or person==OPEN_LEADS.get(token,""):return ""
    # “Under the tree” lets Anne draw her own conclusion. Xianyu names the stall.
    if person=="cici" and token in ["war_letter:2","music_home:2"]:return ""
    var stop:String=SPOKEN_STOPS.get(token,"")
    return "" if stop.is_empty() or _already_there(stop) else stop

func pencilled_stop()->String:
    # A return visit is known even when Anne found the artist on her own.
    if _flyer_reply_paused() and (host.view=="world" or at("post_office") or host.view in host.SHOP_INTERIORS):
        return "" if at("residential") else "residential"
    if host.view not in ["world","post_office_room"] and host.view not in host.SHOP_INTERIORS:return ""
    if not active() or not _morning_seen() or _awaiting_pickup():return ""
    var token:String=journey.token()
    # Anne has already met cici here, even if nobody gave her directions.
    if token=="cici_forward:2" and _visit_paused("cici_forward"):
        return "" if at("community_center") else "community_center"
    if not has_mail_to_present():return ""
    var work:Dictionary=journey.work(journey.current_id())
    var stop:=""
    var witness:=_route_witness(token,_heard_referrals(token,work))
    if token=="anonymous:3" and work.get("read_shop_note",false) and journey.current_step().place=="community_center":
        stop="community_center"
    elif token=="anonymous:3" and witness=="cici":
        stop="community_center" if journey.current_step().place=="community_center" else "tarot_shop"
    elif token=="food_application:1" and witness=="咸鱼":stop="market"
    elif token=="music_home:2" and _card_plan_heard():stop="chess_stall"
    elif not witness.is_empty() and witness!=OPEN_LEADS.get(token,""):
        stop=SPOKEN_STOPS.get(token,"")
    elif journey.current_id()=="anonymous":
        # Keep the pencil mark on the map. Once a resident named a place,
        # don't send Anne back to a guess made during sorting.
        stop=work.get("hypothesis","")
        # A pencilled Wednesday address survives the night as handwriting,
        # but the dated note no longer offers a trip to the empty table.
        if token=="anonymous:3" and stop=="community_center" and work.get("read_shop_note",false):return ""
        if not preload("res://scripts/rebuild/final_paper_map.gd").DESTINATION_NAMES.has(stop):stop=""
    return "" if stop.is_empty() or _already_there(stop) else stop

func _already_there(stop:String)->bool:
    return at(stop) or (stop=="post_office" and at("post_office_door"))

func follow_pencil(sheet:Control,token:String,stop:String)->void:
    if host.busy or host.modal!=sheet or journey.token()!=token or stop.is_empty() or pencilled_stop()!=stop:return
    host._close()
    host._visit_map_destination(stop)

func _witness_task(token:String,work:Dictionary,brief:bool)->String:
    var en:=int(host.preferences.values.language=="en")
    var speaker:=_route_witness(token,_heard_referrals(token,work))
    var note:Array=WITNESS_NOTES.get(token,{}).get(speaker,[])
    if token=="cici_forward:2" and not note.is_empty() and _at_cici_desk():
        return host._tr("把信交给 cici","Give cici the letter")
    if token=="anonymous:3":
        if work.get("read_shop_note",false) and journey.current_step().place=="community_center":
            speaker="塔罗店便条" if not en else "Shop note"
            note=["周三下午在\n社区中心摆桌","Community\ncenter on\nWed afternoon"]
        elif speaker=="cici" and journey.current_step().place=="tarot_shop":
            note=["平时在塔罗店","Tarot shop on\nother days"]
        elif speaker.is_empty() and not _cook_memory(en==1).is_empty():
            speaker="咸鱼"
            note=["夏透明用蓝布\n包着一副牌","Xia Touming’s\nblue cloth"]
    if note.is_empty():return ""
    var clue:String=note[en]
    if brief:return clue
    var who:String=EN_SPEAKERS.get(speaker,speaker) if en else speaker
    return who+" · "+clue.replace("\n"," " if en else "")

# Anne names the chess table at the lookout. Older saves can lack this exchange.
func _card_plan_heard()->bool:
    return journey.state.events.music_home.choices.get("0",{}).get("heard",false)

# A voluntary second look after arrival. The folded slip should not
# signal a correct guess just because Anne walks past the right door.
const AT_THE_STOP := {
    "mayor:1":["把公函给值班的人看看。","Show the letter to whoever’s on duty."],
    "returned_mayor:1":["问问值班的人还记不记得这枚爪印。","Ask at the desk about the paw print."],
    "offer:1":["她在这儿画画，问问她认不认得这支笔？","She sketches here. Would she recognise the pencil?"],
    "food_application:1":["摊边还有谁在等吃的？","Who else is waiting for food at the stall?"],
    "cici_forward:2":["问问值班的人认不认识这个名字。","Ask at the desk about the name under the label."],
    "anonymous:1":["把信拿给栏杆边的人看看。","Show the letter to someone by the railing."],
    "anonymous:2":["在取餐口问问那份预留餐。","Ask at the window about the meal set aside."],
    "old_quarrel:1":["拿着旧信，问问谁还记得那场演出。","Show the old letter and ask about the concert."],
    "visible:1":["报名表上填的是哪个项目？","Which programme is on the form?"],
    "solmere:1":["先把信给值班的人看看。","Show the letter to the person on duty first."],
    "rae:1":["拿节目单问问，谁去听了那一场？","Show the programme and ask who went."],
}

# Both the lens and the repair reveal the drawing. A sealed envelope alone
# is not evidence, and Anne's association is never a resident's testimony.
func _flyer_on_steps(brief:bool)->String:
    var heard:=_heard_referrals("offer:1",journey.work("offer"))
    if "cici" in heard and "Maya" in heard:
        if brief:return host._tr("试笔纸和鞋上\n都是小黄鸭","Ducks on paper\nand on shoes")
        return host._tr("Maya 的试笔纸上有一排小鸭子。她脚上这双，是 cici 说的那双吗？","A row of ducks on Maya’s scrap paper. Are those the shoes cici told me about?")
    if "cici" in heard:
        if brief:return host._tr("cici 说的\n小黄鸭鞋？","The duck shoes\ncici mentioned?")
        return host._tr("cici 说的那双小黄鸭鞋，是她脚上这双吗？","Are those the yellow duck shoes cici mentioned?")
    if "Maya" in heard:
        if brief:return host._tr("试笔纸上也有\n这样的鸭子。","Her ducks on\nMaya’s paper?")
        return host._tr("她鞋上也有小鸭子。Maya 店里那一排鸭子，会是她画的吗？","Ducks on her shoes, too. Did she draw those at Maya’s?")
    if brief:return host._tr("画画的姑娘\n认得这支笔吗？","Would she know\nthis pencil?")
    return host._tr("她在这儿画画，问问她认不认得红单上的铅笔？","Would she know the pencil on the flyer?")

func _saw_flyer_pencil()->bool:
    var first:Dictionary=journey.state.events.offer.choices.get("0",{})
    return first.get("case_verified",false) or 0 in first.get("seen",[])

# This is the borrowing slip, not a delivery receipt. Older records may not have it.
func _recognised_signature()->bool:
    return journey.token()=="rae:1" and 1 in journey.state.events.rae.choices.get("0",{}).get("seen",[])

func route_suggestion()->String:
    var token:String=journey.token()
    var leads:Array=ROUND_LEADS.get(token,[])
    if leads.size()<4 or not _morning_seen() or not has_mail_to_present() or _awaiting_pickup():return ""
    if token=="cat_letter:1" and at("residential"):return ""
    if _recognised_signature() and at("lookout"):return ""
    var work:Dictionary=journey.work(journey.current_id())
    var heard:=_heard_referrals(token,work)
    var witness:=_route_witness(token,heard)
    if not witness.is_empty() and witness!=OPEN_LEADS.get(token,""):
        return "" # This account already locates the next stop.
    if token=="offer:1" and at("residential") and (_saw_flyer_pencil() or "Maya" in heard):return ""
    if token in AT_THE_STOP and at(journey.current_step().place):
        return AT_THE_STOP[token][int(host.preferences.values.language=="en")]
    if _recognised_signature():return host._tr("去观景台问问 Rae。","Ask Rae at the lookout.")
    if token=="offer:1" and _saw_flyer_pencil():
        return host._tr("去海阶居民楼下，问问画画的人。","Ask the artist outside the Sea Steps flats.")
    if token=="offer:1" and at("community_center"):return host._tr("cici 认得这支铅笔吗？","Would cici know this pencil?")
    if token=="offer:1" and at("food_truck"):return host._tr("咸鱼认得这支笔吗？","Would Xianyu know the pencil?")
    if token=="music_home:2" and _card_plan_heard():return ""
    if token=="anonymous:3":
        if journey.current_step().place=="tarot_shop":
            if host.view=="tarot_shop":return host._tr("问问那块蓝布。","Ask about the blue cloth.")
            return host._tr("去塔罗店问问那块蓝布。","Ask about the blue cloth at the tarot shop.")
        if work.get("read_shop_note",false):return ""
    return leads[2+int(host.preferences.values.language=="en")]

func round_question()->String:
    var token:String=journey.token()
    var heard:Array=_heard_referrals(journey.token(),journey.work(journey.current_id()))
    var en:int=int(host.preferences.values.language=="en")
    if token=="anonymous:3" and journey.current_step().place=="community_center" and journey.work("anonymous").get("read_shop_note",false):
        return WEDNESDAY_NOTICE[en]
    var informed:=_route_witness(token,heard)
    if not informed.is_empty():return _referral_words(token,informed)[en]
    if _recognised_signature():return host._tr("借听单上签的是 Rae。她认得信封上的笔迹吗？","Rae signed the slip. Would she know the handwriting on the envelope?")
    if token=="offer:1" and _saw_flyer_pencil():
        return host._tr("海阶楼下画画的那个人，用的是这种铅笔吗？","Sea Steps… Does the artist there use this pencil?")
    if token=="music_home:2" and _card_plan_heard():
        return host._tr("把音乐贺卡带回树下的棋摊。","Take the musical card back to the chess table.")
    return ROUND_LEADS.get(token,["拿信封问问街坊。","Show the envelope to a neighbour."])[en]

# The same words appear in the scene and, after that conversation is
# committed, on the map. They never unlock a stop or add a compulsory visit.
const PASSING_WORDS := {
    "portfolio:0":{
        "next":"xanni:0","speaker":"周晓六",
        "zh":"这几张就拜托你带回邮局装箱啦。对了，Xanni 说我画唱片店的橱窗时漏了一个人。你外婆常站在那儿听歌。",
        "en":"Could you pack these at the post office? Xanni says I left someone out of my drawing of the record shop window. Your grandma used to stand there listening.",
        "note":["外婆听歌的\n那扇橱窗","Where Grandma\nstopped to listen"]},
    "xanni:0":{
        "next":"music_found:0","speaker":"Anne",
        "zh":"咦，唱针都抬起来了，怎么还有声音？好像在树下的棋摊那边。",
        "en":"Wait. The needle’s up. Is that sound coming from the chess table under the tree?",
        "note":["棋摊那边的声音","That sound by\nthe chess table"]},
    "food_application:3":{
        "next":"theo:0","speaker":"咸鱼",
        "zh":"哎，Theo 的薯条还在这儿呢。刚听说邮局到了新信，他撒腿就跑了。",
        "en":"Oh, Theo left his fries! The second he heard the mail was in, he ran off to the post office.",
        "note":["Theo 跑去邮局了","Theo ran to\nthe post office"]},
    "theo:5":{
        "next":"recipe:0","speaker":"Anne",
        "zh":"刚才路过餐车，听见锅里噼里啪啦的。咸鱼又在试什么新菜呢？",
        "en":"I heard something sizzling at the food truck. I wonder what Xianyu’s cooking up.",
        "note":["谁的锅在响？","Whose pan is\nsizzling?"]},
    "recipe:3":{
        "next":"tarot_damage:0","speaker":"Anne",
        "zh":"照片得收好，别让那个瘪包裹压着了。到了塔罗店，先问问夏透明肯不肯当面拆。",
        "en":"I’ll keep the photo away from that dented parcel. At the tarot shop I’ll ask Xia Touming if we can open it together.",
        "note":["塔罗店的瘪包裹","Dented parcel\nTarot shop"]},
    "morning:3":{
        "next":"maya_fracture:0","speaker":"Mossner",
        "zh":"Maya 从书架后头翻出一张旧节目单。她说不急，等你忙完环镇线那封，再去书店看。",
        "en":"Maya found an old programme behind the shelves. She’ll have it at the bookshop once you’re done with the loop bus letter.",
        "note":["Maya 留的节目单","Maya’s old\nprogramme"]},
    "morning:4":{
        "next":"maya_truth:0","speaker":"Mossner",
        "zh":"Maya 一早就从书店打了电话。昨天你们聊起的那篇访谈，她找着两份。",
        "en":"Maya rang from the bookshop first thing. She has two copies of that interview you asked about yesterday.",
        "note":["Maya 找到了\n两份访谈","Maya found\ntwo copies"]},
    "old_quarrel:7":{
        "next":"maya_private:0","speaker":"Xanni",
        "zh":"对了，Maya 刚来找过你。她攥着封信，等了一会儿，又带回书店去了。",
        "en":"Maya was looking for you. She stood here holding a letter for a while, then took it back to the bookshop.",
        "note":["Maya 手里那封信","The letter in\nMaya’s hand"]},
    "rae:2":{
        "next":"radio:0","speaker":"Anne","recall":"radio",
        "zh":"咸鱼说，今天连棋子落下的声音都听得清。Arthur 没开收音机吗？",
        "en":"Xianyu could hear the chess pieces click today. Didn’t Arthur have his radio on?",
        "note":["棋摊上只听见\n落子的声音","Just the click\nof chess pieces"]},
    "morning:5":{
        "next":"dog_gift:0","speaker":"Mossner",
        "zh":"刚才社区中心来了电话。cici 一说邻镇回信了，南星就在听筒那头叫个不停。",
        "en":"Cici called from the community centre. As soon as she said the next town had written back, all I could hear was Star South barking.",
        "note":["听筒那头的\n狗叫声","Barking on\nthe phone"]},
    "dog_gift:0":{
        "next":"dog_gift:4","speaker":"cici",
        "zh":"等你在邮局寄好了，回来把寄件号念给我听听。我就记在留下那张的背面。",
        "en":"When you’ve posted the parcel, come back and read me the tracking number. I’ll jot it on the back of the photo I keep.",
        "note":["cici 等着记寄件号","Cici needs the\ntracking number"]},
    "dog_gift:4":{
        "next":"music_home:0","speaker":"cici",
        "zh":"你们那儿有张会叫的贺卡吗？观景台那边有人来问。还隔着电话学了一声，吓我一跳。",
        "en":"Have you got a card that growls? Someone called from the lookout about it. Did the growl down the phone, too. Made me jump!",
        "note":["谁在打听\n会叫的贺卡？","A card that\ngrowls?"]},
    "music_home:2":{
        "next":"cover_letter:0","speaker":"小浣熊",
        "zh":"我拿去吓吓晓六……算了。她在海阶楼下写信呢，橡皮都快擦没了。",
        "en":"I could sneak up on Saturday with this… Better not. She’s writing a letter down at Sea Steps. She’s nearly worn out her eraser.",
        "note":["晓六还在\n海阶楼下写信","Saturday’s writing\nat Sea Steps"]},
    "performance:0":{
        "next":"somewhere:0","speaker":"Anne",
        "zh":"我想带回去再听一遍。……对了，外婆还给我留了些东西。",
        "en":"I’d like to hear it again back at the post office. Oh… Grandma left me something there, too.",
        "note":["带回去再听一遍","One more listen"]}
}

func _add_round_line(turns:Array,source:String)->String:
    if not PASSING_WORDS.has(source):return ""
    var line:Dictionary=PASSING_WORDS[source]
    # Let Rae finish in her own words. The sound at the chess table
    # comes from Xianyu's earlier account, never from this conversation.
    if line.has("recall"):return line.next if journey.heard_mail_detail(line.recall) else ""
    turns.append({"speaker":line.speaker,"line_id":source+"/lead","zh":line.zh,"en":line.en})
    return line.next

func _heard_round_line(target:String)->Dictionary:
    for source:String in PASSING_WORDS:
        var line:Dictionary=PASSING_WORDS[source]
        if line.next!=target:continue
        if line.has("recall") and not journey.heard_mail_detail(line.recall):return {}
        if source.begins_with("morning:"):
            return line if journey.state.flags.get(source,false) else {}
        var event:Dictionary=journey.state.events[source.get_slice(":",0)]
        var spoken:Dictionary=event.choices.get(source.get_slice(":",1),{})
        return line if spoken.get("lead","")==target else {}
    return {}

func _map_quote(speaker:String,words:String)->String:
    if speaker.is_empty() or speaker=="Anne":return words
    return host._tr("%s：「%s」","%s: “%s”") % [host._tr(speaker,EN_SPEAKERS.get(speaker,speaker)),words]

# A resident may change the subject before saying goodbye. Use the
# spoken handoff, keeping the closing remark available on the map.
func _relay_line(turns:Array)->Dictionary:
    for turn:Dictionary in turns:
        if turn.get("relay",false):return turn
    return turns.back()

func map_letter_notes()->Array[String]:
    if in_town_visit():return []
    if _flyer_reply_paused():return _heard_letter_notes()
    var notes:Array[String]=[]
    var index:int=int(journey.state.events.solmere.step)
    if journey.current_id()=="solmere" and Sharing.active(journey.state) and index==6:
        notes.append(host._tr("这封回信写给全镇，贴到邮局的公开栏。","This reply is for everyone. Pin it to the noticeboard in the post office."))
        return notes
    if journey.current_id()=="solmere" and index>=2 and index<=6:
        var steps:Array=journey.event("solmere").steps
        for i in range(index-1,0,-1):
            var turns:Array=steps[i].turns
            var lead:=_relay_line(turns)
            notes.append(_map_quote(lead.speaker,host._tr(lead.zh,lead.en)))
            var closing:Dictionary=turns.back()
            if closing!=lead:
                notes.append(_map_quote(closing.speaker,host._tr(closing.zh,closing.en)))
        return notes
    if _handoff_paused():
        notes=_heard_letter_notes()
        notes.push_front(_handoff_note())
        return notes
    if has_mail_to_present():
        notes=_heard_letter_notes()
        if notes.is_empty():notes.append(round_question())
        return notes
    var current:=map_letter_note()
    if not current.is_empty():notes.append(current)
    return notes

# Map prompts are questions. Only something Anne heard or read belongs on the letter.
func _cook_memory(english:bool)->String:
    # A real line from the completed food-truck visit. Turning the
    # envelope over or marking the truck on the map isn't enough.
    var progress:Dictionary=journey.state.events.anonymous
    if not progress.choices.get("2",{}).get("heard",false) or not progress.choices.get("0",{}).has("first"):return ""
    # The last line is omitted if Xia already has her letter. The first
    # envelope selected is only a guess. Use the signed visits, which
    # retain their order across days and reloads, even in a v1 save.
    if progress.choices.has("3"):
        var visits:Array[String]=[]
        var marks:Dictionary=journey.state.get("task_marks",{})
        for day in range(int(journey.event("anonymous").day),int(journey.state.day)+1):
            for mark in marks.get(str(day),[]):
                if mark in ["step:anonymous:2","step:anonymous:3"]:visits.append(mark)
        if visits!=["step:anonymous:2","step:anonymous:3"]:return ""
    var turn:Dictionary=journey.event("anonymous").steps[2].turns.back()
    return _map_quote(turn.speaker,turn.en if english else turn.zh)

func _heard_letter_notes()->Array[String]:
    var notes:Array[String]=[]
    var token:String=journey.token()
    var work:Dictionary=journey.work(journey.current_id())
    if _flyer_reply_paused():
        # Keep the selected passage and testimony behind the return address.
        notes.append(_flyer_return_note())
        var mark:=_excerpt(work)
        if not mark.is_empty():notes.append(excerpt_line(mark))
    if token=="anonymous:3" and journey.current_step().place=="community_center" and work.get("read_shop_note",false):
        notes.append(host._tr("塔罗店的便条：「%s」","Tarot shop note: “%s”") % round_question())
    var heard:=_heard_referrals(token,work)
    if OPEN_LEADS.has(token):
        # A later detail must not bury the place another witness named.
        var best:=_route_witness(token,heard)
        if not best.is_empty():
            heard.erase(best)
            heard.append(best)
    for i in range(heard.size()-1,-1,-1):
        var person:String=heard[i]
        if not _recognizes_letter(token,person):continue
        var words:=_referral_words(token,person)
        var line:=_map_quote(person,host._tr(words[0],words[1]))
        if line not in notes:notes.append(line)
    if token=="anonymous:3":
        var memory:=_cook_memory(host.preferences.values.language=="en")
        if not memory.is_empty():notes.append(memory)
    return notes

func _presentation_sources()->Array[String]:
    var sources:Array[String]=[]
    if not has_mail_to_present():return sources
    var facts:=carried_observations(journey.current_id())
    if not facts.is_empty():sources.append(facts.pop_front())
    var mark:=current_excerpt()
    if not mark.is_empty():sources.append(excerpt_line(mark))
    sources.append_array(_heard_letter_notes())
    sources.append_array(facts)
    return sources

# On a return trip the place is already known. Pair it with the unfinished
# action, using the same name as the map. Never resolve a search this way.
const RETURN_VISITS := {
    "mayor:2":["看值班台照片","Desk photo"],
    "xanni:1":["看柜台照片","Counter photo"],
    "returned_mayor:2":["替南星挑回信","Pick a reply for Star South"],
    "cat_letter:3":["帮闹闹读信","Read with Naonao"],
    "tarot_damage:1":["清点牌盒","Check the deck"],
    "tarot_damage:2":["问夏透明","Talk to Xia Touming"],
    "blank:2":["问问等车的人","Talk to the passenger"],
    "maya_fracture:1":["问问借听单","Ask about the slip"],
    "maya_truth:2":["把纸还给 Maya","Return the page"],
    "old_quarrel:3":["再问问闹闹","Ask Naonao"],
    "old_quarrel:7":["把信交给 Xanni","Give Xanni the letter"],
    "visible:2":["送报名表","Drop off form"],
    "rae:2":["问问 Rae","Talk to Rae"],
    "dog_gift:1":["挑张合照","Pick a photo"],
    "cover_letter:1":["一起改求职信","Edit the draft"],
    "cover_letter:2":["给晓六过目","Show Saturday"],
    "performance:1":["听那晚的录音","Play the recording"]
}

func _return_visit(step:Dictionary,brief:bool)->String:
    var action:Array=RETURN_VISITS.get(journey.token(),[])
    if action.is_empty() or has_mail_to_present() or _awaiting_pickup() or not _morning_seen():return ""
    var place:String=step.get("place","")
    if at(place) and not (host.view=="world" and place in host.SHOP_INTERIORS):return ""
    var names:Array=preload("res://scripts/rebuild/final_paper_map.gd").DESTINATION_NAMES.get(place,[])
    if names.is_empty():return ""
    var en:=int(host.preferences.values.language=="en")
    if journey.token()=="mayor:2":
        var draft:Dictionary=journey.work("mayor").get("answer",{})
        if not draft.get("seen",[]).is_empty() or int(draft.get("page",0))==1:
            return names[en]+("\n" if brief else " · ")+_resume_inspection("mayor:2",draft,true)
    if brief and en and journey.token()=="returned_mayor:2":return names[1]+"\nPick a reply"
    return names[en]+("\n" if brief else " · ")+action[en]

func map_letter_note()->String:
    if in_town_visit():return ""
    if _handoff_paused():return _handoff_note()
    if journey.needs_case() and not at("post_office") and not at("postal_loft"):
        var thought:=_heard_round_line(journey.token())
        if not thought.is_empty():return _map_quote(thought.speaker,host._tr(thought.zh,thought.en))+"\n"+_before_writing(true)
    if journey.needs_case() or journey.needs_last_page():return _before_writing(false)
    if _flyer_reply_paused():return _flyer_return_note()
    if has_mail_to_present():
        var notes:=_heard_letter_notes()
        return round_question() if notes.is_empty() else notes[0]
    if journey.current_id().is_empty() and int(journey.state.day)<5 and journey.day_complete():
        return _task_summary()
    # This letter is passed on by word of mouth. Recall the line Anne actually heard.
    if journey.current_id()=="solmere":
        var index := int(journey.state.events.solmere.step)
        if index==6 and Sharing.active(journey.state):return host._tr("把邻镇的回信贴到邮局公开栏。","Pin the reply on the post office noticeboard.")
        if index>=2 and index<=6:
            var turns:Array = journey.event("solmere").steps[index-1].turns
            var lead:=_relay_line(turns)
            return host._tr(lead.zh,lead.en)
    # Siri saw Saturday writing, but only Saturday can ask Anne to edit it.
    if journey.token()=="cover_letter:0" and _visit_paused("cover_letter"):
        if at("residential"):return host._tr("和晓六接着聊。","Keep talking to Saturday.")
        return host._tr("回海阶楼下，和晓六接着聊。","Go back to Sea Steps to finish talking to Saturday.")
    if _morning_seen() and not at(journey.step_place()):
        var memory:=_heard_round_line(journey.token())
        if not memory.is_empty():return _map_quote(memory.speaker,host._tr(memory.zh,memory.en))
    # The morning card belongs to a later handoff. Visit the lookout first.
    if journey.token()=="music_home:0":return host._tr("去观景台打听那张贺卡。","Ask about the card at the lookout.")
    # The next piece of mail may still be on the counter. Don't describe
    # its marks to someone who hasn't collected it.
    if _awaiting_pickup():
        if not _morning_seen():return ""
        if journey.token()=="offer:0":return host._tr("粉色公函已签收，红纸还在邮局柜台上","Pink envelope signed for, red flyer still at the post office")
        if not at("post_office"):return host._tr("回邮局柜台取信。","Collect the mail at the post office counter.")
        return ""
    # These directions are only known after finishing the preceding conversation.
    match journey.token():
        "cici_forward:2":
            if _visit_paused("cici_forward"):return _cici_return_note()
        "war_letter:1":
            if not at("post_office"):return host._tr("回邮局读艾琳的信。","Read Irene’s letter at the post office.")
            var reading:Dictionary=journey.work("war_letter").get("answer",{})
            if reading.get("extracted",false):return host._tr("读完艾琳的信。","Finish Irene’s letter.")
            if reading.get("flap_open",false):return host._tr("抽出信纸。","Pull out the letter.")
            return host._tr("拆开艾琳的信。","Open Irene’s letter.")
        "mayor:3":return host._tr("cici 说餐车窗口有骨头卖，南星在值班台等我","cici said the food truck sells bones. Star South’s waiting at the desk.")
        "mayor:4":
            if journey.bone_given():return host._tr("骨头给南星了，公函还得找 cici 或南星签收","Star South has the bone. See cici or Star South for the signature.")
            return host._tr("带骨头回社区中心，公函还等南星签收","Take the bone back to the community centre. Star South still has a letter to sign for.")
        "theo:1","theo:2":return host._tr("上周北岸寄来的信，邮局的签收单上应该有记录","Check the post office log for last week’s North Shore mail.")
        "theo:3":return host._tr("把生日卡交给柜台前的 Theo。","Give Theo his card at the counter.")
        "theo:4":return host._tr("跟 Theo 去唱片店看看外婆的照片。","Meet Theo at the record shop for Grandma’s photo.")
        "theo:5":return host._tr("找唱片店的 Theo 聊聊怎么做唱片。","Ask Theo at the record shop how to make a record.")
        "recipe:3":return host._tr("回餐车找咸鱼拿照片。","Get the photo from Xianyu at the food truck.")
        "radio:1","radio:2":return host._tr("邮局西区 B 架，找 17 号箱","At the post office counter, check crate 17 on shelf B in the west section.")
        "radio:3":return host._tr("把收音机带给树下棋摊的 Arthur。","Take the radio to Arthur at the chess table.")
        "dog_gift:2":
            if not at("post_office"):return host._tr("回邮局帮南星装礼盒。","Pack Star South’s gift at the post office.")
        "dog_gift:4":return host._tr("回社区中心，把寄件号报给 cici。","Give Cici the tracking number at the community centre.")
        "returned_mayor:3":
            if at("post_office") and host.post_office_room_index==0:
                var actions:Array=journey.work("returned_mayor").get("answer",{}).get("actions",[])
                if not actions.is_empty():return Paper.sequence_caption(journey.token(),journey.current_step(),actions.size(),host.preferences.values.language=="en")
                return host._tr("把南星的回信装进粉色信封。","Put Star South’s reply in the pink envelope.")
            return host._tr("回邮局左边的柜台，帮南星寄回信。","Post Star South’s reply at the left counter in the post office.")
        "cover_letter:3":return host._tr("晓六选好了，带这份回邮局寄","This is the draft Saturday chose to send from the post office.")
        "performance:0":return host._tr("Rae 昨天说会带录音来，去观景台找她","Rae’s bringing the recording to the lookout")
        "offer:0":return host._tr("在邮局柜台看看红色广告单。","Examine the red flyer at the post office counter.")
        "portfolio:1":return host._tr("回邮局，把晓六的求职材料装好。","Pack Saturday’s application at the post office.")
        "maya_truth:1":return host._tr("回书店，和 Maya 对照两份访谈。","Compare the two interviews with Maya at the bookshop.")
        "maya_truth:letter":
            return host._tr("Maya 同意我读 Jo 的信，信在邮局右边的工作间","Maya said I could read Jo’s letter in the right-hand room at the post office.")
        "somewhere:0":
            if at("post_office") and host.post_office_room_index==1:
                return host._tr("窗下的分信格上有张「写信」的纸签","Choose “Write” on the sorting tray under the window.")
            if at("post_office"):return host._tr("去邮局右间的书信事务所。","The Letter Office is in the room on the right.")
            return host._tr("回邮局右间的书信事务所写信。","Write at the Letter Office in the right room of the post office.")
        "music_home:1":
            return host._tr("回邮局柜台，取那张会响的贺卡。","Pick up the musical card at the post office counter.")
        "last_letter:0":
            return host._tr("回邮局柜台找 Mossner。","Catch up with Mossner at the post office counter.")
        "food_application:2":
            if _needs_food_stash():return host._tr("棋摊那边掉了什么？","What fell by the chess table?")
            return host._tr("面包袋找到了，问问棋摊的 Arthur","Found the bread bag. Ask Arthur about it.")
        "food_application:3":
            return host._tr("Arthur 托我把清单捎给餐车的咸鱼","Arthur asked me to take the list to Xianyu at the food truck.")
        "cat_letter:5":
            return host._tr("把年糕的意思告诉闹闹。","Tell Naonao what Niangao meant.") if at("residential") else host._tr("海阶居民楼，找闹闹说说年糕的信。","Talk to Naonao at the Sea Steps flats about Niangao’s letter.")
    # Unclaimed rounds can name a public stop without identifying the owner of a mystery letter.
    if not _morning_seen():return ""
    var current:Dictionary = journey.current_step()
    if current.is_empty():return ""
    var returning:=_return_visit(current,false)
    if not returning.is_empty():return returning
    if current.place=="post_office" and not at("post_office") and str(current.kind) not in ["talk","write"]:
        if current.kind=="inspect":return host._tr("回邮局柜台 · %s","Post office counter · %s") % host._tr(str(current.title),str(current.title_en))
        return host._tr("回邮局 · %s","Post office · %s") % host._tr(str(current.title),str(current.title_en))
    match journey.token():
        "portfolio:0":return host._tr("晓六收下了红单，作品集还摊在海阶楼下的桌上","Saturday took the flyer. Her portfolio is still spread out on the table at Sea Steps.")
        "xanni:0":return host._tr("去唱片店打听外婆的事。","Ask about Grandma at the record shop.")
        "music_found:0":
            if at("chess_stall"):return host._tr("捡起棋摊旁地上那张对折的卡片。","Pick up the folded card on the ground by the chess table.")
            return host._tr("回邮局前，先去树下的棋摊。","Stop by the chess table under the tree before heading back.")
        "theo:0":return host._tr("Theo 在邮局柜台等着取信","Theo is waiting at the post office counter.")
        "recipe:0":return host._tr("去餐车问问咸鱼。","Catch up with Xianyu at the food truck.")
        "tarot_damage:0":return host._tr("到塔罗店，当面看看包裹。","Stop by the tarot shop to check the parcel together.")
        "maya_fracture:0","maya_truth:0","maya_private:0":return host._tr("到书店找 Maya。","Call on Maya at the bookshop.")
        "radio:0":
            if journey.heard_mail_detail("radio"):
                return host._tr("棋摊今天怎么没开收音机？问问 Arthur","The radio’s quiet today. Ask Arthur at the chess table.")
            return host._tr("去树下的棋摊找 Arthur。","Meet Arthur at the chess table.")
        "dog_gift:0":return host._tr("早班先去社区中心，看看南星。","Check on Star South at the community center.")
        "cover_letter:0":
            if at("residential"):return host._tr("跟晓六打个招呼。","Say hi to Saturday.")
            return host._tr("去海阶楼下找晓六。","Find Saturday at Sea Steps.")
    return ""

func _mount_card_table_note()->void:
    var note:=TextureButton.new()
    note.name="CardTableNote"
    note.focus_mode=Control.FOCUS_ALL
    note.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    var title:String=host._tr("周三出摊","Wednesday stall")
    note.accessibility_name=title
    UI.place(note,host.stage,Rect2(709,654,155,116))
    note.pivot_offset=note.size*.5
    note.rotation=-.06
    UI.painted_stock(note)
    var ink:=UI.label(note,"",Rect2(22,27,111,60),19,Color("503e33"))
    ink.name="Caption"
    ink.add_theme_font_override("font",preload("res://scripts/rebuild/character_handwriting.gd").font_for("夏透明",host.preferences.values.language=="en"))
    ink.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    ink.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    ink.text=title
    note.pressed.connect(func():
        if host.busy or is_instance_valid(host.modal):return
        if journey.token()=="anonymous:3" and not journey.work("anonymous").get("read_shop_note",false):
            if not journey.remember("anonymous","read_shop_note",true):
                host._show_save_problem(localized_error(journey.last_error))
                return
        host._sheet(note.accessibility_name,host._tr(WEDNESDAY_NOTICE[0],WEDNESDAY_NOTICE[1]),[])
        host.sound.play("paper")
        _refresh_task_caption())

func _talk(current:Dictionary, after_conversation:Callable=Callable(), from_dialogue_cue:=false)->void:
    if from_dialogue_cue:
        _start_conversation(current,after_conversation)
        return
    var scene: Control = host.stage
    var expected: String = journey.token()
    var where := Vector2(1034,268) if host.view=="post_office_room" else Vector2(1104,304)
    var begin := func():
        if host.stage==scene and journey.token()==expected:
            _start_conversation(current,after_conversation)
        else:
            host._close(true)
    if not host.offer_dialogue_cue(str(current.speaker),where,begin,str(EN_SPEAKERS.get(current.speaker,current.speaker))):
        # Required exchanges at a doorway or on paper can have no street sprite.
        if not current.get("ambient",false):begin.call()
        elif is_instance_valid(host.walker) and not is_instance_valid(host.modal):host.walker.manual_enabled=true

func listen_at_table()->void:
    if host.busy or is_instance_valid(host.modal) or journey.delivery_record("radio:3").is_empty():return
    if is_instance_valid(host.walker):
        host.walker.cancel()
        host.walker.manual_enabled=false
    var board:=RadioTuner.new()
    board.name="ArthurRadioTuner"
    host.modal=board
    UI.place(board,host,Rect2(0,0,1600,900))
    # Day five's recording cache belongs to Rae. Never use it as a station.
    var bank:Dictionary=_radio_bank if _portrait_day==4 else {}
    board.configure(RadioTuner.STATIONS[RadioTuner.SONG],host.preferences.values.language=="en",func():
        host._close(true),bank)
    host.sound.play("paper",-6.0)

const RoundChats=preload("res://scripts/campaign/round_conversations.gd")

func _start_conversation(current:Dictionary, after_conversation:Callable=Callable())->void:
    host._close()
    if is_instance_valid(host.walker):host.walker.cancel();host.walker.manual_enabled=false
    var turns:Array=current.turns
    if journey.token()=="cat_letter:5" and int(journey.state.day)==2 and not current.get("ambient",false):
        turns=turns.duplicate()
        turns.append(Doubao.INVITATION)
    if journey.token()=="offer:1" and current.speaker=="周晓六" and not current.get("ambient",false):
        _prepare_saturday_strip()
    var variant:Dictionary=current.get("variants",{})
    if not variant.is_empty() and journey.state.get("flags",{}).get(variant.flag)==variant.value:
        turns=variant.turns
    if journey.token()=="old_quarrel:7" and current.has("replies"):
        var reply:String=journey.state.flags.get("quarrel_reply","mixed" if not journey.state.flags.get("quarrel_strikes",[]).is_empty() else "whole")
        turns=[current.replies.get(reply,current.turns.front()).duplicate(true)]
    var question:Array=current.get("optional_question",[])
    var extra:Array=[]
    var counter:bool=current.get("briefing",false)
    if counter:
        var day:=int(journey.state.day)
        question=COUNTER_QUESTIONS[day]
        extra=_counter_reply(day)
    elif not question.is_empty():
        extra=turns.filter(func(turn:Dictionary):return turn.get("asked_line",false))
        turns=turns.filter(func(turn:Dictionary):return turn.get("round_line",false))
    var new_details:Array[String]=[]
    var passing:=""
    if counter:
        passing=PASSING_WORDS.get("morning:%d"%int(journey.state.day),{}).get("next","")
    if active():
        turns=journey.mail_turns(turns,new_details,str(current.speaker) if current.get("casual",false) else "")
        if current.get("kind")=="talk" and not current.get("ambient",false):
            passing=_add_round_line(turns,journey.token())
            RoundChats.on_the_way(turns,journey.state,journey.token())
            if question.is_empty() and not current.has("revisit"):
                var visit:=RoundChats.option(journey.state,journey.token())
                if not visit.is_empty():
                    question=visit[0]
                    extra=RoundChats.conversation(journey.token(),visit)
    var pages:Dictionary={"zh":_dialogue_pages(turns,"zh"),"en":_dialogue_pages(turns,"en")}
    var dialogue:=Dialogue.new()
    dialogue.name="CampaignConversation"
    dialogue.authored_text_enabled=true
    dialogue.locale=host.preferences.values.language
    dialogue.light_source=host.walker
    host.modal=dialogue
    UI.place(dialogue,host,Rect2(0,0,1600,900))
    _prepare_print(dialogue,current)
    if host.view=="post_office_room" and journey.token()=="theo:0" and current.speaker=="Theo" and not current.get("ambient",false):
        DailyDesk.reserve_ledger(host.stage,dialogue)
    if current.has("revisit") or (not current.get("ambient",false) and journey.token() in ["maya_fracture:1","maya_private:0","rae:2","last_letter:0","somewhere:2"]):
        host.sound.play_emotional(dialogue)
    var portraits:Dictionary=preload("res://scripts/campaign/campaign_art.gd").get_binding("portraits",{})
    dialogue.speaker_portraits=portraits.duplicate()
    if current.speaker=="周晓六" and current.get("ambient",false) and _artist_unknown():
        dialogue.speaker_captions={"周晓六":"画画的姑娘","Saturday":"The artist"}
    for speaker:String in portraits:
        dialogue.speaker_portraits[EN_SPEAKERS.get(speaker,speaker)]=portraits[speaker]
    if current.speaker=="Siri":
        dialogue.speaker_portraits["Siri"]="chess_raccoon"
        dialogue.siri_leaves=journey.token()=="food_application:1" and not current.get("ambient",false)
    var birthday:bool=journey.token()=="music_home:2" and current.speaker=="小浣熊"
    if journey.token()==FoodStash.TOKEN or birthday:
        dialogue.speaker_portraits["小浣熊"]="chess_raccoon"
        dialogue.speaker_portraits["Raccoon"]="chess_raccoon"
        if host.view=="world":
            var visitor=host._street_road.world.get_node_or_null("ChessVisitor")
            if visitor!=null and visitor.guest=="resident":
                dialogue.siri_holder=visitor.figure
            elif birthday:
                dialogue.siri_holder=host._street_road.world.get_node_or_null("RaccoonAtChess")
    var first:Dictionary=pages[dialogue.locale][0]
    var portrait:String=str(portraits.get(current.speaker,SuppliedCast.portrait_key(str(current.speaker))))
    if current.speaker=="小浣熊":portrait=""
    if host.view == "world":
        host._hide_courier_for_closeup(true)
        # The campaign also supplies visiting speakers outside the resident registry.
        if is_instance_valid(supplied_actor) and supplied_actor.get_meta("depicted_speaker","")==current.speaker:
            dialogue.track_scene_actors(host.walker,supplied_actor)
        else:
            host._track_conversation_actors(dialogue, str(ACTORS.find_key(str(current.speaker))))
    elif host.view in host.SHOP_INTERIORS:
        # A story conversation replaces the seated keeper and shop controls
        # just like a casual chat, including when switching carried letters.
        host._hide_shop_speaker(dialogue)
    if current.get("doorstep",false):
        dialogue.track_scene_actors(host.walker,host.stage.find_child("OpeningMossner",true,false))
    if counter or (host.view=="post_office_room" and current.speaker in ["Mossner","Theo"]):
        # The counter portrait takes over from the small figure just like a
        # street conversation. The prompt and the body target are siblings.
        var small:=host.stage.find_child("TheoCounter" if current.speaker=="Theo" else "OpeningMossner",true,false) as TextureRect
        if small!=null:
            dialogue.track_scene_actors(null,small)
            dialogue.set_meta("morning_closeup",true)
            _morning_prompt(host.post_office_room_index)
            dialogue.tree_exited.connect(func():
                if is_instance_valid(small) and small.is_inside_tree() and active():
                    _morning_prompt(host.post_office_room_index))
    # Keep the live room behind both portraits on every morning. Only a
    # completed handoff opens the sorting desk, including on the first day.
    dialogue.configure(first.speaker,first.text,[],"courier_source.jpg",portrait)
    dialogue.set_text_rate(host.preferences.text_rate())
    dialogue.cue.connect(func(kind:String):
        if kind=="flip" and dialogue.get_meta("emotion","") in ["thoughtful","reserved","hesitant","disappointed"]:return
        host.sound.dialogue_feedback(kind))
    if birthday:
        var card_sound:=AudioStreamPlayer.new()
        card_sound.stream=MUSIC_CARD_TRACK
        card_sound.bus=music.bus
        card_sound.volume_db=-13.0+MUSIC_CARD_BOOST_DB
        dialogue.add_child(card_sound)
        card_sound.play()
        host.sound.focus_story_recording(card_sound)
    dialogue.set_meta("campaign_page",0)
    dialogue.direct_page(first,host.sound)
    var skim:=preload("res://scripts/campaign/dialogue_skim.gd").new()
    skim.install(dialogue,pages)
    # Reserve the same lower paper margin for the hand-drawn arrow, the
    # question and the folio. Native scrolling stays inside the ink area.
    var words:=dialogue.get_node("SpokenLine") as RichTextLabel
    var footer_y:float=dialogue.get_node(dialogue.advance_name).position.y
    # Mossner's English handwriting needs the full two-line height at 960.
    # Use the space below the name tag instead of clipping the last row.
    words.position.y=footer_y-words.size.y-2.0
    var cursor:Dictionary={"anchor":_speech_anchor(first),"asked":false,"in_reply":false}
    # Keep the opening pages for Back. The reply and the original exchange
    # have separate group/part numbers, including after a language change.
    var opening_pages:=pages.duplicate()
    var reply_pages:Dictionary={}
    var switch_section:=func(in_reply:bool):
        if in_reply and reply_pages.is_empty():
            for language:String in ["zh","en"]:
                reply_pages[language]=_dialogue_pages(extra,language)
        cursor.in_reply=in_reply
        dialogue.set_meta("reviewing_before_reply",not in_reply)
        for language:String in ["zh","en"]:
            pages[language]=reply_pages[language] if in_reply else opening_pages[language]
    var ask:Button
    var question_rect:=Rect2(365,footer_y,350,43)
    if not extra.is_empty():
        # The existing advance arrow always continues the delivery. Asking is
        # an optional line of conversation and never acknowledges the letter.
        # Even the first handoff wraps at small sizes. It needs the same
        # writing area as the other mornings, with the question underneath.
        ask=UI.tool_action(dialogue,"",question_rect,func():
            var button:Button=dialogue.get_node("AskResident")
            if button.disabled or not button.visible or not dialogue.can_leave_passage():return
            button.disabled=true
            button.hide()
            cursor.asked=true
            switch_section.call(true)
            var first_extra:Dictionary=pages[dialogue.locale][0]
            cursor.anchor=_speech_anchor(first_extra)
            dialogue.set_meta("campaign_page",0)
            dialogue.direct_page(first_extra,host.sound)
            dialogue.set_line(first_extra.speaker,first_extra.text)
            dialogue.get_node(dialogue.advance_name).grab_focus())
        ask.name="AskResident"
        ask.hide()
    var update_question:=func(index:int):
        if not is_instance_valid(ask) or ask.disabled:return
        var language:=int(dialogue.locale=="en")
        ask.text=question[language]
        # Reserve one tab per language across all five mornings, including
        # the longer last question. Its right edge stays clear of the arrow.
        var font:=ask.get_theme_font("font")
        var padding:=ask.get_theme_stylebox("normal").get_minimum_size().x+4.0
        var ink:=font.get_string_size(ask.text,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x
        if counter:
            for prompt:Array in COUNTER_QUESTIONS.values():
                ink=maxf(ink,font.get_string_size(prompt[language],HORIZONTAL_ALIGNMENT_LEFT,-1,21).x)
            ask.size.y=51.0
        ask.size.x=maxf(question_rect.size.x,ceilf(ink+padding))
        ask.position.x=question_rect.end.x-ask.size.x
        ask.pivot_offset=ask.size*.5
        UI.fit_action(ask,26,21)
        ask.visible=index==pages[dialogue.locale].size()-1
    var spoken_stop:=_spoken_stop(current.get("referral_token",""),current.speaker)
    if not spoken_stop.is_empty():
        # A separate tap, never the default arrow or skimming, accepts the walk.
        var walk:=UI.tool_action(dialogue,"",question_rect,func():
            if host.modal!=dialogue or host.busy or not dialogue.spoken_stop.is_visible_in_tree():return
            if journey.token()!=current.referral_token or not dialogue.can_leave_passage():return
            cursor.walk=true
            dialogue._advance())
        walk.name="FollowSpokenStop"
        walk.hide()
        dialogue.spoken_stop=walk
    var previous_button:=Dialogue.paper_button(dialogue,"",Rect2(966,footer_y,114,43))
    previous_button.name="PreviousSpokenLine"
    previous_button.add_theme_font_size_override("font_size",25)
    previous_button.hide()
    var folio:=UI.label(dialogue,"",Rect2(1086,footer_y,107,43),24,Dialogue.WORDS)
    folio.name="SpokenPageNumber"
    folio.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    folio.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    folio.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var review:=func(index:int):
        var total:int=pages[dialogue.locale].size()
        var en:bool=dialogue.locale=="en"
        folio.visible=total>1
        folio.text="%d / %d"%[index+1,total]
        previous_button.visible=index>0 or cursor.in_reply
        UI.NavigationMark.caption(previous_button,"◀ Back" if en else "◀ 回看",20)
        previous_button.tooltip_text="Previous page · Page Up" if en else "上一页 · 向上翻页键"
        previous_button.accessibility_name=previous_button.tooltip_text
        update_question.call(index)
        if not spoken_stop.is_empty():
            var walk:Button=dialogue.spoken_stop
            var names:Array=preload("res://scripts/rebuild/final_paper_map.gd").DESTINATION_NAMES[spoken_stop]
            walk.text=("Walk to " if en else "去")+names[int(en)]
            UI.fit_action(walk,24,19)
            walk.set_meta("last_page",index==total-1)
            walk.hide()
        dialogue._focus_paper()
    # Keep the source position until an actual turn of the page. The other
    # language may fit several turns on one page, or need several for one.
    var restore_page:=func(index:int,anchor:Dictionary={}):
        var entry:Dictionary=pages[dialogue.locale][index]
        cursor.anchor=_speech_anchor(entry) if anchor.is_empty() else anchor
        dialogue.set_meta("campaign_page",index)
        review.call(index)
        dialogue.direct_page(entry,host.sound,true)
        dialogue.set_line_immediately(entry.speaker,entry.text)
    previous_button.pressed.connect(func():
        if not previous_button.visible or dialogue._locked or dialogue._closing or dialogue._entering:return
        dialogue.cue.emit("flip")
        var target:=int(dialogue.get_meta("campaign_page"))-1
        if target<0:
            switch_section.call(false)
            target=pages[dialogue.locale].size()-1
        restore_page.call(target))
    review.call(0)
    if is_instance_valid(ask):
        ask.pressed.connect(func():
            if cursor.asked:review.call(0))
    dialogue.refresh_language=func():
        var index:=_speech_index(pages[dialogue.locale],cursor.anchor)
        skim.refresh_hint()
        var pickup:=dialogue.get_node_or_null("TakeDeferredPhoto") as Button
        if is_instance_valid(pickup):
            pickup.text=host._tr("拿回照片","Take the photo")
            UI.fit_action(pickup,26,21)
        if index>=0:restore_page.call(index,cursor.anchor)
    var expected:=""
    if not current.get("ambient",false):
        dialogue.set_meta("campaign_event_id",journey.current_id())
        expected=journey.token()
    # A close is a pause. Keep the speaker group and its part rather than
    # an absolute page number, which changes with language and window size.
    var letter:String=journey.current_id() if not expected.is_empty() else ""
    var slot:String="counter" if counter else "visit/"+str(current.speaker)
    var tag:String=expected
    var bookmark:Dictionary={}
    if not letter.is_empty():
        bookmark=journey.work(letter).get("bookmark",{})
    elif active():
        tag=str(int(journey.state.day))+"/"+str(current.get("revisit",""))+"/"+JSON.stringify(turns).sha256_text().left(16)
        bookmark=journey.conversation_stop(slot,tag)
    if not tag.is_empty() and bookmark.get("token","")==tag:
        if bookmark.get("asked",false) and is_instance_valid(ask):
            # A pre-update save in the optional reply skipped the new last line.
            if bookmark.get("lead","")!=passing:passing=""
            ask.hide()
            ask.disabled=true
            cursor.asked=true
            switch_section.call(bookmark.get("in_reply",true))
        var matched:=_speech_index(pages[dialogue.locale],bookmark)
        if matched>=0:
            var anchor:=_speech_anchor(pages[dialogue.locale][matched])
            if bookmark.has("turn"):
                anchor.turn=int(bookmark.turn)
                anchor.fragment=int(bookmark.get("fragment",0))
            else:
                # Older saves know only the page within the speaker group.
                anchor.fragment+=maxi(0,int(bookmark.get("part",0))-int(anchor.part))
            anchor.part=int(bookmark.get("part",anchor.part))
            restore_page.call(matched,anchor)
    dialogue.save_passage=func(interrupted:bool)->bool:
        if not interrupted or not active():return true
        if not letter.is_empty() and journey.token()!=expected:return true
        var mark:Dictionary=cursor.anchor.duplicate()
        mark.merge({"token":tag,"asked":cursor.asked,"in_reply":cursor.in_reply})
        if cursor.asked and not passing.is_empty():mark["lead"]=passing
        if not letter.is_empty():
            if letter=="cat_letter":mark.reader="Naonao"
            return journey.remember(letter,"bookmark",mark)
        if not bookmark.is_empty() or cursor.asked or mark.group>0 or mark.part>0 or mark.turn>0 or mark.fragment>0:
            return journey.save_conversation_stop(slot,mark)
        return true
    dialogue.closed.connect(func():
        if not dialogue.save_passage.call(dialogue.get_meta("interrupted",false)):
            host._show_save_problem(localized_error(journey.last_error))
        elif expected=="cover_letter:0" and dialogue.get_meta("interrupted",false):
            _refresh_task_caption.call_deferred()
        var invited:bool=current.get("doorstep",false) and not dialogue.get_meta("interrupted",false)
        host._close()
        if expected=="offer:1" and _flyer_reply_paused():refresh_stage_language()
        if invited:host.enter_after_greeting())
    if letter in HANDOFF_REPLIES:
        dialogue.closed.connect(func():
            if journey.token()==expected and _handoff_paused(letter):refresh_stage_language(),CONNECT_ONE_SHOT)
    if current.get("ambient",false) and current.speaker=="Rae" and _deferred_photo() and not is_instance_valid(ask):
        var take:=UI.tool_action(dialogue,host._tr("拿回照片","Take the photo"),Rect2(365,footer_y,234,43),func():
            if host.modal!=dialogue or dialogue._closing or not _deferred_photo():return
            # Use the ordinary interruption path so taking the photo mid-story
            # neither consumes this memory nor loses Anne's place in it.
            dialogue.closed.connect(func():
                if _deferred_photo():
                    PhotoView.show_photo.call_deferred(host,"last_photo",host._close,func():return journey.decide_last_photo("keep")),CONNECT_ONE_SHOT)
            dialogue.request_close())
        take.name="TakeDeferredPhoto"
        UI.fit_action(take,26,21)
    if expected=="cici_forward:2":
        # Wait until the close handler has saved the passage and put the paper away.
        dialogue.closed.connect(func():
            if _visit_paused("cici_forward"):refresh_stage_language(),CONNECT_ONE_SHOT)
    dialogue.advanced.connect(func():
        var index:int=int(dialogue.get_meta("campaign_page"))+1
        var localized:Array=pages[dialogue.locale]
        if index>=localized.size():
            if cursor.asked and not cursor.in_reply:
                switch_section.call(true)
                restore_page.call(0)
                return
            var error:=""
            # Consume a remembered morning or visit in the same save as its
            # transcript. A failed save below must keep the old position.
            var had_stop:bool=letter.is_empty() and not bookmark.is_empty()
            if had_stop:journey.state.conversation_stops.erase(slot)
            var asked_mossner:bool=counter and cursor.asked
            if current.get("briefing",false):
                if _finish_briefing(asked_mossner,not passing.is_empty()):return
                error=journey.last_error
            elif current.has("revisit"):
                if journey.finish_rae_memory(int(current.revisit)):
                    dialogue.finish()
                    return
                error=journey.last_error
            elif current.get("flyer_at_truck",false):
                if not cursor.asked or not journey.can_ask_about_flyer():
                    dialogue.finish()
                    return
                if journey.heard_at_truck():
                    host._clear_save_problem()
                    dialogue.finish()
                    _refresh_task_caption()
                    return
                error=journey.last_error
            elif current.has("referral_token"):
                if journey.token() != current.referral_token:
                    dialogue.finish()
                    return
                var id: String = journey.current_id()
                var heard: Array = _heard_referrals(journey.token(),journey.work(id))
                if current.speaker in heard:
                    dialogue.finish()
                    return
                heard.append(current.speaker)
                var key := "heard_directions" if NEW_ANONYMOUS_WITNESSES.has(current.referral_token) or journey.work(id).has("heard_directions") else "heard_referrals"
                var walk_now:bool=cursor.get("walk",false)
                cursor.erase("walk")
                if journey.remember(id,key,heard):
                    if walk_now and not spoken_stop.is_empty() and pencilled_stop()==spoken_stop:
                        var route:String=current.referral_token
                        dialogue.closed.connect(func():
                            if not host.busy and not is_instance_valid(host.modal) and journey.token()==route and pencilled_stop()==spoken_stop:
                                host._visit_map_destination(spoken_stop),CONNECT_ONE_SHOT)
                    _refresh_task_caption()
                    refresh_conversation_cues()
                    dialogue.finish()
                    return
                error=journey.last_error
            elif current.get("ambient",false) and (not new_details.is_empty() or (current.has("news_key") and not journey.state.get("heard_town_news",{}).has(current.news_key))):
                var previous:Dictionary=journey.state.get("heard_town_news",{})
                var heard_news:=previous.duplicate()
                if current.has("news_key"):heard_news[current.news_key]=true
                for id:String in new_details:heard_news["mail/"+id]=true
                journey.state.heard_town_news=heard_news
                if journey.save():
                    refresh_conversation_cues()
                    if after_conversation.is_valid():after_conversation.call()
                    else:dialogue.finish()
                    return
                journey.state.heard_town_news=previous
                error=journey.last_error
            elif after_conversation.is_valid():
                if after_conversation.call():return
                error=journey.last_error
            elif current.get("ambient",false):
                if not had_stop or journey.save():
                    dialogue.finish()
                    return
                error=journey.last_error
            else:
                var answer:={"heard":true}
                if not passing.is_empty():answer["lead"]=passing
                if asked_mossner:answer["asked_mossner"]=true
                if cursor.asked and current.get("kind")=="talk":answer["stayed_to_talk"]=true
                if not new_details.is_empty():answer["heard_mail"]=new_details
                if current.get("kind")=="talk":
                    error=await complete_filed_step(dialogue,expected,answer,str(current.get("place","post_office")))
                else:
                    error=complete(expected,answer,str(current.place))
                if error.is_empty():return
            if had_stop:journey.state.conversation_stops[slot]=bookmark
            # Advancing locks the dialogue until its owner supplies another
            # page. A rejected save is not a completed turn: keep this page
            # readable and re-arm its input for a retry without replaying it.
            var last:Dictionary=localized.back()
            dialogue.set_line_immediately(last.speaker,last.text)
            host._show_save_problem(localized_error(error))
            return
        var next:Dictionary=localized[index]
        review.call(index)
        dialogue.direct_page(next,host.sound)
        cursor.anchor=_speech_anchor(next)
        dialogue.set_meta("campaign_page",index)
        dialogue.set_line(next.speaker,next.text))
    host.sound.play("paper")

# line/group identify the same speaker block as existing saves. Within it,
# identify the authored turn and then the fragment of that turn.
static func _speech_anchor(page:Dictionary)->Dictionary:
    return {"line":page.line_id,"group":page.group,"part":page.part,"turn":page.turn,"fragment":page.fragment}

static func _speech_index(pages:Array,anchor:Dictionary)->int:
    var line:=str(anchor.get("line",""))
    var turn:=int(anchor.get("turn",-1))
    var remaining:=int(anchor.get("fragment",0))
    var found:=-1
    for i:int in pages.size():
        var page:Dictionary=pages[i]
        if not line.is_empty():
            if page.line_id!=line:continue
        elif page.group!=int(anchor.get("group",0)):continue
        if turn<0:
            found=i
            if page.part>=int(anchor.get("part",0)):break
        elif page.turn<=turn and turn<=page.last_turn:
            found=i
            if remaining<=0:break
            remaining-=1
    return found

func _dialogue_pages(turns:Array,language:String)->Array:
    var groups:Array=[]
    for turn:Dictionary in turns:
        var speaker:String=turn.speaker
        var text:String=turn[language]
        var line_id:String=turn.get("line_id","")
        var beat:Array=preload("res://scripts/campaign/conversation_direction.gd").beat(line_id)
        if not groups.is_empty() and groups.back().speaker==speaker and beat[0]=="neutral":
            groups.back().text+="\n"+text
            groups.back().ends.append(groups.back().text.length())
        else:
            groups.append({"speaker":speaker,"speaker_en":turn.get("speaker_en",EN_SPEAKERS.get(speaker,speaker)),"text":text,"beat":beat,"line_id":line_id,"ends":[text.length()]})
    var result:Array=[]
    var supply=preload("res://scripts/rebuild/supplied_dialogue.gd")
    var fit:=get_viewport().get_final_transform().get_scale().abs().x if is_inside_tree() else 1.0
    for group:int in groups.size():
        var entry:Dictionary=groups[group]
        var who:String=entry.speaker_en if language=="en" else entry.speaker
        var parts:Array=supply.paginate([{"speaker":who,"text":entry.text}],language,fit)
        # Pagination preserves the source string. Locate the first and
        # last visible characters before trimming page-edge separators.
        var offset:=0
        var turn:=0
        for part:int in parts.size():
            var raw:String=parts[part].text
            var first:=offset+raw.length()-raw.strip_edges(true,false).length()
            var end:=offset+raw.strip_edges(false,true).length()
            offset+=raw.length()
            while turn+1<entry.ends.size() and first>=entry.ends[turn]:turn+=1
            parts[part].turn=turn
            var fragment:=0
            if part>0 and parts[part-1].last_turn==turn:
                fragment=1+int(parts[part-1].fragment) if parts[part-1].turn==turn else 1
            parts[part].fragment=fragment
            while turn+1<entry.ends.size() and end>entry.ends[turn]+1:turn+=1
            parts[part].last_turn=turn
            # A separator between consecutive turns can land on a page edge.
            # It must not consume a third line in a two-line dialogue box.
            parts[part].text=str(parts[part].text).strip_edges()
            parts[part].group=group
            parts[part].part=part
            parts[part].line_id=entry.line_id
            parts[part].beat=entry.beat
        result.append_array(parts)
    return result

func complete(expected:String,answer:Dictionary,place:String)->String:
    if not at(place) and not (place=="post_office" and field_mail()):return "请回到这封信所对应的地点。"
    var error:String=journey.submit(expected,answer,place,_location_snapshot())
    if not error.is_empty():return error
    _after_committed_step(expected,true)
    return ""

func complete_filed_step(sheet:Control,expected:String,answer:Dictionary,place:="post_office")->String:
    if not at(place) and not (place=="post_office" and field_mail()):return "请回到这封信所对应的地点。"
    var mode:=sheet.process_mode
    sheet.process_mode=Node.PROCESS_MODE_DISABLED
    host.busy=true
    # Keep the physical check and the verified save in the same interval.
    # Neither a quick disk nor a second click should cut the shake short.
    var motion:Tween=sheet._steady_gift_box() if expected=="dog_gift:2" else null
    var error:String=await journey.file_step(get_tree(),expected,answer,_location_snapshot(),place,motion)
    if not is_inside_tree():return "这一步已经变化，请重新查看。"
    host.busy=false
    if is_instance_valid(sheet):sheet.process_mode=mode
    if not error.is_empty():
        host._window_close_deferred=false
        return error
    _after_committed_step(expected,true)
    if host._window_close_deferred:host._close_window_after_save.call_deferred()
    return ""

func complete_last_letter(sheet:Control,answer:Dictionary,place:String)->String:
    if not at(place) or place!="post_office":return "请回到这封信所对应的地点。"
    var mode:=sheet.process_mode
    sheet.process_mode=Node.PROCESS_MODE_DISABLED
    host.busy=true
    # Keep exploration and the final step in the same verified transaction.
    # At this desk the checkpoint belongs to the post office, never the street.
    var data:={"location":"post_office","room":host.post_office_room_index,
        "view":host.view,"exploration":host.core.state.duplicate(true)}
    var saved:bool=await journey.write_last_letter(get_tree(),"send",answer,data)
    if not is_instance_valid(sheet) or not is_inside_tree():return "这一步已经变化，请重新查看。"
    host.busy=false
    sheet.process_mode=mode
    if not saved:
        if host._window_close_deferred:host._window_close_deferred=false
        return journey.last_error if not journey.last_error.is_empty() else "暂时无法写入旅程记录。"
    host._clear_save_problem()
    _after_committed_step("somewhere:0",true)
    return ""

func _after_committed_step(expected:String,world_saved:=false)->void:
    if expected in ["grandmother:2","grandmother:3"]:
        host._close()
        if expected=="grandmother:2":
            _open_paper(journey.current_step())
        elif journey.state.get("intro_seen",false):
            begin_arrival()
        else:
            host._play_arrival()
        return
    if expected in ["offer:0","mayor:4"] and journey.token()=="offer:1":_prepare_saturday_strip()
    if expected in BAG_CHECKS:
        mail_kept(expected.get_slice(":",0))
    var finished_event := expected.get_slice(":",0)
    var quiet_story:=finished_event in CLOSING_STORY_EVENTS or finished_event=="war_letter"
    # A voice, a bone or the stamp that's about to land already has its
    # own sound. Don't turn every change of story state into a sheet turn.
    if not quiet_story and expected not in BAG_CHECKS and not State.DELIVERY_MILESTONES.has(expected):
        var index:=expected.get_slice(":",1)
        if index.is_valid_int():
            var kind:String=journey.event(finished_event).steps[int(index)].kind
            if kind in ["read","inspect","strike","sort"]:
                host.sound.play("letter_return")
    sync_time()
    if expected=="somewhere:0":
        if world_saved:
            host._close_last_shift()
            return
        # submit() has saved the exact words and the pending flight. Keep
        # the second exploration checkpoint and stage teardown on their
        # own frames while the same letter is still visible and locked.
        host.busy=true
        if is_instance_valid(host.modal):host.modal.process_mode=Node.PROCESS_MODE_DISABLED
        var tree:=get_tree()
        if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
        await tree.process_frame
        host._save()
        await tree.process_frame
        host.busy=false
        host._close_last_shift()
        return
    if world_saved:
        host._clear_save_problem()
        host._refresh_time_of_day()
    else:
        host._save()
    var next:Dictionary=journey.current_step() if journey.current_id()==finished_event else {}
    var delivery:Dictionary=journey.delivery_record(expected)
    if expected=="recipe:0" and journey.token()=="recipe:3":
        # Continue in the same conversation, with a resumable photo step.
        _start_conversation(next)
        return
    if expected=="theo:3" and journey.token()=="theo:4":
        # The card stays sealed. Arrival is saved separately so an interrupted
        # trip can resume in the shop without handing over a second card.
        host._close()
        await host._change_scene(host._shop_room.bind("record_store"),false,"","record_store",true)
        if is_inside_tree() and host.view=="record_store" and journey.token()=="theo:4" and not is_instance_valid(host.modal):
            _start_conversation(next)
        return
    if expected=="offer:1" and not delivery.is_empty():
        # The strip takes the place of the receipt. The signed entry is still in the log.
        # _overlay already retires the conversation. Keep the same street
        # and Saturday behind the print until _show_next_step remounts once.
        var strip:Control=host._overlay(true,.48,true)
        strip.set_script(SaturdayComic)
        strip.connect("paper_handled",func(kind:String):host.sound.play(kind,-2.0))
        strip.present(host,func():_show_next_step(next),_strip_art)
        _strip_art.clear()
    elif not delivery.is_empty():
        host._close();mount()
        var root:Control=host._overlay(false,0.0)
        root.name="DeliveryAcknowledgement"
        var receipt:=DeliveryReceipt.new()
        UI.place(receipt,root,Rect2(0,0,1600,900))
        receipt.configure(host,delivery)
        receipt.acknowledged.connect(func():_after_step_photo(expected,next))
        var preview:=host.stage.find_child("OpenTasks",true,false) as TaskSlip.TaskPreview
        if preview!=null:receipt.acknowledged.connect(preview.receipt_kept)
    else:
        _after_step_photo(expected,next)

func _after_step_photo(expected:String,next:Dictionary)->void:
    if expected=="performance:0":
        offer_last_photo(func():_show_next_step(next))
        return
    if expected in ["maya_truth:letter","maya_truth:permission"]:
        _show_next_step(next)
        return
    var step:Dictionary=journey.event(expected.get_slice(":",0)).steps[int(expected.get_slice(":",1))]
    for key:String in step.get("gives",{}):
        if Photos.has(key):
            host._close();mount()
            PhotoView.show_photo(host,key,func():_show_next_step(next))
            return
    if expected=="tarot_damage:2" and host.view=="tarot_shop" and host.stage.has_node("TarotDeck"):
        # The invitation takes the current portrait and retires its paper.
        mount()
        Invitation.offer(host,"cards",_take_up_cards)
        return
    _show_next_step(next)

func _deferred_photo()->bool:
    return journey.last_photo_available() and not journey.state.evidence.has("last_photo") and journey.state.flags.get("last_photo_choice","") in ["later","rae"]

func offer_last_photo(done:Callable=Callable())->void:
    if not journey.last_photo_available() or journey.state.evidence.has("last_photo"):return
    var leave:Callable=done if done.is_valid() else func():host._close()
    # Rae's invitation belongs to the conversation. Once Anne takes the print,
    # its viewer has exactly the same two actions as every other photograph.
    host._close()
    var dialogue:=Dialogue.new()
    dialogue.name="LastPhotoInvitation"
    dialogue.authored_text_enabled=true
    dialogue.locale=host.preferences.values.language
    dialogue.light_source=host.walker
    dialogue.advance_name="LastPhotoOfferContinue"
    host.modal=dialogue
    UI.place(dialogue,host,Rect2(0,0,1600,900))
    var portraits:Dictionary=preload("res://scripts/campaign/campaign_art.gd").get_binding("portraits",{})
    dialogue.speaker_portraits=portraits.duplicate()
    var choices:=[
        {"id":"keep","text":host._tr("我想带着。","I’d like to keep it.")},
        {"id":"later","text":host._tr("晚一点再看吧。","A little later.")},
        {"id":"rae","text":host._tr("先放你这里。","Leave it with you for now.")}]
    dialogue.configure("Rae",host._tr("这张照片，也交给你。你想晚点再看也可以。","This photograph is for you, too. You can look at it later, if you like."),choices,"courier_source.jpg",str(portraits.get("Rae",SuppliedCast.portrait_key("Rae"))))
    dialogue.set_text_rate(host.preferences.text_rate())
    dialogue.cue.connect(host.sound.dialogue_feedback)
    dialogue.closed.connect(func():leave.call_deferred())
    dialogue.chosen.connect(func(choice:String):
        if choice=="keep":
            PhotoView.show_photo.call_deferred(host,"last_photo",leave,func():return journey.decide_last_photo("keep"))
        elif journey.decide_last_photo(choice):leave.call_deferred()
        else:
            dialogue._locked=false
            host._show_save_problem(localized_error(journey.last_error)))

func _show_next_step(next:Dictionary,in_passage:bool=false)->void:
    if not in_passage:host._close()
    mount()
    if journey.needs_case() or journey.needs_last_page():return
    if next.get("kind")=="talk" and ((journey.token()=="theo:3" and at("post_office")) or (journey.token()=="theo:5" and host.view=="record_store")):
        _start_conversation(next)
        return
    if journey.token()=="cat_letter:5" and next.get("kind")=="talk" and at("residential"):
        _start_conversation(next)
        return
    if journey.token()=="cat_letter:3" and next.get("kind")=="read" and at("residential"):
        _open_paper(next)
        return
    # Keep the three letters in hand after “Put away”. The reading has
    # committed, but each fold still belongs to the player. Esc can leave
    # the stack here and picking it up later resumes the same sequence.
    if next.is_empty() or next.kind=="talk":return
    var folding:bool=journey.token()=="future_self:1" and host.view=="postal_loft" and next.kind=="sequence"
    if not folding and (host.view!="post_office_room" or next.place!="post_office"):return
    var station:Control=host.stage
    var token:String=journey.token()
    var continue_on_table:=func():
        if host.stage==station and journey.token()==token and not is_instance_valid(host.modal):
            open_current(in_passage)
    if in_passage:continue_on_table.call()
    else:continue_on_table.call_deferred()

func _satchel_action(current:Dictionary)->String:
    if journey.needs_case() and JourneyWords.collected(journey):return last_tab()
    if journey.token()=="somewhere:0" and at("post_office"):return last_tab()
    if field_mail():return host._tr("取出旧信","Take out the letter") if journey.token()=="old_quarrel:2" else host._tr("取出看看","Take a look")
    if not at(current.place):return host._tr("看地图","Open map")
    if _handoff_paused():return _handoff_note()
    if journey.current_id()=="cat_letter" and current.place=="residential":return _interaction_label(current)
    if current.get("handoff_item","")=="bone" and not journey.bone_given():
        return host._tr("把骨头交给南星","Give Star South a bone")
    match str(current.kind):
        "talk":
            var who := str(current.speaker)
            if who=="Anne":return host._tr("在柜台边待一会儿","Stay a moment")
            return host._tr("和%s聊聊" % who,"Talk to %s" % EN_SPEAKERS.get(who,who))
        "inspect":return host._tr("拿起来看","Take a closer look")
        "read":return host._tr("展开信纸","Read the letter")
        "sort", "order":return host._tr("摊开核对","Lay it out")
        "choice":return host._tr("拿个主意","Decide")
        "sequence":return host._tr("放到手边","Set it on the table")
        "pack":return host._tr("装进去","Pack it up")
        "strike":return host._tr("摊开原稿","Open the draft")
        "sound":return host._tr("去看看贺卡","Look at the card")
        "listen":return host._tr("听录音","Listen to the recording")
        "write":return host._tr("拿张信纸","Take a sheet of paper")
        "purchase":return host._tr("买骨头","Buy bones")
    return host._tr("接着做","Continue")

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
        var label:String=host._bag_mail_label(id,journey.event(id))
        var letter:=Button.new();letter.name="BagLetter_"+id
        letter.flat=true;DailyDesk.bare(letter)
        letter.accessibility_name=label if not label.is_empty() else host._tr("无名信封","Unmarked envelope")
        letter.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
        UI.place(letter,bag,Rect2(279+i*55,279+i*7,155,78))
        letter.rotation=-.10+float(i)*.049
        var role:=AuthoredMail.sealed_for(id)
        if id in ["mayor","anonymous"]:
            place_carried_exterior(letter,id,Rect2(0,0,155,78))
        else:
            AuthoredMail.place(letter,role,Rect2(0,0,155,78),_show_rae_ink(id),host.preferences.values.language=="en")
            if role=="ordinary_closed":UI.label(letter,label,Rect2(11,20,130,32),15,Color("4d4138"))
        letter.pressed.connect(func():
            if not journey.available(id):
                inspect_waiting_mail(id,true)
                return
            if not journey.select(id):
                host._show_save_problem(localized_error(journey.last_error));return
            mount()
            var selected:Dictionary=journey.current_step()
            if selected.place=="post_office" and at("post_office"):open_current()
            else:satchel())

func satchel()->void:
    if not active():return
    host._bag("",true,true)

func _observed_facts(id:String, english:bool)->Array:
    var observed:Dictionary=preload("res://data/campaign/inspection_pages.json").data
    var progress:Dictionary=journey.state.events[id]
    var records:Array=[]
    # A player can put the glass down and go outside between two observations.
    # Completed choices and the current desk checkpoint use the same page ids.
    var examined:Dictionary=progress.choices.duplicate()
    var current:=str(int(progress.step))
    if not progress.done and not examined.has(current):
        var draft:Dictionary=progress.work.get(current,{}).get("answer",{})
        if draft.has("seen") or draft.get("case_verified",false):examined[current]=draft
    for saved_index:String in examined:
        var observation:Dictionary=observed.get(id+":"+saved_index,{})
        if id=="solmere" and saved_index=="0":
            observation=preload("res://scripts/sharing/reply.gd").inspection(journey.state,observation)
        var pages:Array=observation.get("pages",[])
        var answer:Dictionary=examined[saved_index]
        var observation_note:=preload("res://scripts/puzzles/folio.gd").finding(id+":"+saved_index,answer,english)
        # The bag shows a single line. Lead with the addressee once read,
        # keeping the old tray number as supporting evidence.
        var route_note:=id=="cici_forward" and saved_index=="0" and not observation_note.is_empty()
        if not route_note and not observation_note.is_empty():
            records.append(observation_note)
            # The mended flyer identifies the same drawing more precisely.
            if id=="offer" and saved_index=="0":continue
        for seen_page in answer.get("seen",[]):
            var index:=int(seen_page)
            if index<0 or index>=pages.size():continue
            var record:Dictionary=pages[index]
            if record.has("trace_notes"):
                for mark_index in answer.get("trace_marks",[0,1]):
                    var mark:=int(mark_index)
                    if mark<0 or mark>=record.trace_notes.size():continue
                    var finding:String=record.trace_notes[mark][int(english)]
                    if finding not in records:records.append(finding)
            else:
                var entry_text:String=record.get("field_note",record.note)[int(english)]
                if not entry_text.is_empty() and entry_text not in records:records.append(entry_text)
        if route_note:records.append(observation_note)
    var conclusion := _postal_conclusion(id,progress.choices)
    if not conclusion.is_empty():records.append(conclusion)
    if journey.heard_mail_detail(id) and journey.mail_details.has(id):
        records.append(journey.mail_details[id].turn.field_note[int(english)])
    return records

func _postal_conclusion(id:String,choices:Dictionary) -> String:
    match id:
        "returned_mayor":
            if choices.get("0",{}).get("return_disposition")=="signed_return":
                return host._tr("07 号签收后退回。爪印是昨天盖的。","No. 07 was signed for yesterday and came back today.")
        "cici_forward":
            const Rules = preload("res://scripts/campaign/postal_reconciliation_rules.gd")
            var decision:Dictionary=choices.get("1",{})
            var row:=int(decision.get("entry",-1))
            var boundary:=int(decision.get("boundary",-1))
            if row in range(Rules.REGISTER.size()) and boundary in range(Rules.REGISTER.size()):
                return host._tr("6 月 12 日重投。47 号用的是 %d 日的地址，%d 日才换。","Ref. 47 used this address from June %d until June %d. Redelivery was on June 12.") % [Rules.REGISTER[row][0],Rules.REGISTER[boundary][0]]
        "radio":
            if not journey.delivery_record("radio:3").is_empty():
                return host._tr("修好的收音机就搁在棋桌上。","The repaired radio is on the chess table.")
        "dog_gift":
            var packing:Dictionary=choices.get("2",{})
            if not packing.get("positions",{}).is_empty():
                var garden:bool=journey.state.flags.get("dog_photo","garden")=="garden"
                return host._tr("胶球抵着相框。框里是院子的那张合照。","The ball braces the frame. Inside it is the photograph from the garden.") if garden else host._tr("胶球抵着相框。框里是书桌旁的那张合照。","The ball braces the frame. Inside it is the photograph beside the desk.")
    return ""

func evening_lead(english:bool)->String:
    var index:int=journey.next_evening_object()
    if index>=0:
        var object:Dictionary=journey.catalog.nights[int(journey.state.day)-1].objects[index]
        return str(object.room_hint_en if english else object.room_hint)
    var tomorrow:=int(journey.state.day)+1
    if journey.chapter_available(tomorrow):
        return ("Select the bed to return to Day %d." if english else "点床铺，回到第 %d 天。") % tomorrow
    return "Select the bed to sleep until morning." if english else "点床铺，睡到明早。"

# Morning mail can already be in the bag when another errand ends.
# This does not move the claim book, held items or unread mail off the counter.
const BAG_CHECKS := ["mayor:0","offer:0","cat_letter:0","food_application:0","blank:0","old_quarrel:0","solmere:0","cici_forward:0","music_home:1"]
func mail_kept(id:String,desk:Control=null,paused:=false)->void:
    # This is a local bookmark, not a route selection or a new save field.
    # Leave it behind when Anne moves on to another room or another errand.
    host.stage.set_meta("pocketed_mail",{"id":id,"token":journey.token(),"day":journey.state.day})
    host.sound.play("paper_stop" if paused else "letter_slide",-2.0)
    var surface:Control=desk if desk!=null else host.stage
    for key:String in ["FiledInBag","SetAsideMail"]:
        var old:=surface.get_node_or_null(key)
        if old!=null:
            surface.remove_child(old)
            old.queue_free()
    var item:String=host._bag_mail_label(id,journey.event(id))
    match id:
        "mayor":item=host._tr("粉色公函","Pink letter")
        "cat_letter":item=host._tr("给豆包家的信","Letter for Doubao’s family")
        "offer":item=host._tr("红色广告单","Red flyer")
    var text:String=host._tr("%s收进邮袋了。","In the bag · %s")%item.replace("\n"," ").strip_edges()
    if paused:
        text=host._tr("%s放在邮袋里，待会儿接着看。","%s · Back in the bag for later")%item
    var slip:=UI.label(surface,text,Rect2(478,780,644,58),24,UI.INK)
    slip.name="SetAsideMail" if paused else "FiledInBag"
    slip.autowrap_mode=TextServer.AUTOWRAP_OFF
    slip.mouse_filter=Control.MOUSE_FILTER_IGNORE
    slip.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    slip.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    slip.add_theme_stylebox_override("normal",UI.label_stock(Color("fff0ce"),Vector2(20,6)))
    var ink_width:=slip.get_theme_font("font").get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,slip.get_theme_font_size("font_size")).x
    var width:=clampf(ceilf(ink_width)+72.0,254.0,780.0)
    slip.size=Vector2(width,58)
    slip.position.x=roundf(800.0-width*.5)
    slip.z_index=12
    var origin:=Vector2(740,440)
    var face:Control
    if host.modal is Paper and is_instance_valid(host.modal.area):
        var inspection:=host.modal.area.get_node_or_null("EvidenceDesk") as Paper.Desk
        if is_instance_valid(inspection):origin=inspection.get_global_transform()*inspection.key_rect.get_center()
    elif host.modal is DailyDesk:
        face=host.modal.get_node_or_null("DeskLetter_"+id+"/LetterFace") as Control
        if face:origin=face.get_global_transform()*(face.size*.5)
    preload("res://scripts/campaign/mail_handoff.gd").new().tuck(host,id,slip,origin,desk,face)
    var fade:=slip.create_tween()
    fade.tween_interval(2.1)
    fade.tween_property(slip,"modulate:a",0.0,.32)
    fade.tween_callback(slip.queue_free)

func field_mail()->bool:
    if host.view!="world" and host.view not in host.SHOP_INTERIORS:return false
    if not _morning_seen():return false
    var id:String=journey.current_id()
    if id.is_empty() or not journey.state.events[id].get("collected",false):return false
    # Never bring a desk, a sealed private enclosure or a claim ledger out
    # to satisfy a shortcut. A pending decision can be made beside Naonao.
    match journey.token():
        "offer:0","cat_letter:0","blank:0","old_quarrel:0","food_application:0","solmere:0","music_home:1":return true
        "old_quarrel:2":return at("chess_stall")
    return false

# These are invitations already made in person. Unknown recipients still
# require looking at the object, asking a witness or choosing a destination.
const WALK_WITH := {
    "mayor:3":["community_center","去餐车买骨头","Visit the food truck"],
    "mayor:4":["food_truck","给南星捎回去","Back to Star South"],
    "food_application:2":["market","跟上 Siri","Follow Siri"],
    "food_application:3":["chess_stall","把申请捎给咸鱼","Take it to Xianyu"],
    "solmere:3":["record_store","捎给 Maya 看","Show Maya"],
    "solmere:4":["bookstore","捎给咸鱼看","Show Xianyu"],
    "solmere:5":["food_truck","去听听 Arthur 怎么说","Ask Arthur"],
    "radio:3":["post_office_door","给 Arthur 送收音机","Take Arthur his radio"],
    "dog_gift:4":["post_office_door","带上寄件号","Take the parcel number"]
}
# Only offer a walk from the place where Anne learned where to go.
# Keep the usual map visit and let the player handle the letter on arrival.
const INVITED_WALKS := {
    "offer:1":["community_center","去海阶看看","Visit Sea Steps"],
    "theo:0":["food_truck","回邮局找 Theo","Meet Theo at the post office"],
    "maya_fracture:0":["bus_stop","去书店看节目单","See Maya’s programme"],
    "solmere:2":["community_center","带给 Xanni 看","Show Xanni"],
    "solmere:6":["chess_stall","带回邮局","Back to the post office"],
    "cover_letter:0":["chess_stall","去海阶找晓六","See Saturday at Sea Steps"]
}

func _walk_available(token:String)->bool:
    if token in WALK_WITH:return true
    if token not in INVITED_WALKS or not _morning_seen():return false
    if token=="offer:1":
        if _flyer_reply_paused():return true
        if not has_mail_to_present():return false
        var person:=_route_witness(token,_heard_referrals(token,journey.work("offer")))
        return _saw_flyer_pencil() or (not person.is_empty() and person!=OPEN_LEADS[token])
    if token.begins_with("solmere:"):
        return journey.state.events.solmere.choices.has(str(int(token.get_slice(":",1))-1))
    return not _heard_round_line(token).is_empty()

# A neighbour who has just offered to take Anne somewhere is already a
# route. Both the street and the open note use exactly the same invitation.
func walking_invitation()->String:
    if host.view!="world" and host.view not in host.SHOP_INTERIORS:return ""
    if not _morning_seen() or _awaiting_pickup() or field_mail():return ""
    var token:String=journey.token()
    var route:Array=WALK_WITH.get(token,INVITED_WALKS.get(token,[]))
    if route.is_empty() or not at(route[0]) or at(journey.step_place()) or not _walk_available(token):return ""
    return host._tr(route[1],route[2])

func follow_invitation(token:String,sheet:Control=null)->void:
    if host.busy or host.modal!=sheet or journey.token()!=token or walking_invitation().is_empty():return
    if sheet!=null:host._close()
    host._visit_map_destination(journey.step_place())

func _round_link()->void:
    var previous:Node=host.stage.get_node_or_null("AlongTheWay")
    if previous!=null:
        host.stage.remove_child(previous)
        previous.queue_free()
    if host.view!="world" and host.view not in host.SHOP_INTERIORS:return
    var token:String=journey.token()
    var words:=walking_invitation()
    var action:Callable=follow_invitation.bind(token)
    if field_mail():
        words=host._tr("看看邮袋里的信","Check carried mail")
        if token=="old_quarrel:2":words=host._tr("和闹闹商量","Talk it over")
        action=func():
            if not host.busy and not is_instance_valid(host.modal) and journey.token()==token and field_mail():open_current()
    if words.is_empty():return
    var go:=UI.paper_action(host.stage,words,Rect2(1190,752,334,54),action)
    go.name="AlongTheWay"
    UI.fit_action(go,22)

func _carried_note(brief:bool)->String:
    var id:String=journey.current_id()
    var label:String=host._bag_mail_label(id,journey.event(id))
    if label.is_empty():return host._tr("信在邮袋里","Mail in the bag")
    if brief:return host._tr("邮袋里\n%s","In my bag\n%s")%label
    return host._tr("邮袋里 · %s","In my bag · %s")%label

func carried_inspection()->bool:
    if field_mail():return journey.token()!="old_quarrel:2"
    if host.view!="post_office_room" or not _morning_seen():return false
    var id:String=journey.current_id()
    if id not in DailyDesk.batch_for(journey,int(journey.state.day)):return false
    var letter:Dictionary=journey.state.events[id]
    return int(letter.step)==0 and letter.get("collected",false) and journey.current_step().get("kind")=="inspect"

func can_inspect_here()->bool:
    var step:Dictionary=journey.current_step()
    return (step.get("kind")=="inspect" and step.get("place")=="post_office"
        and ((host.view=="post_office_room" and host.post_office_room_index==0) or carried_inspection())
        and _morning_seen() and not _awaiting_pickup())

# A page turn records a position, never an observation. When neither sheet
# has been checked, describe the one that will actually reopen.
static func _remaining_source(work:Dictionary)->int:
    var seen:Array=work.get("seen",[])
    var first:=0 in seen or 0.0 in seen
    var second:=1 in seen or 1.0 in seen
    if first and second:return -1
    if first:return 1
    if second:return 0
    return clampi(int(work.get("page",0)),0,1)

# Resume from the physical work on the desk. A pencil mark is a guess,
# never a finding. Give the next action without naming the matching row.
func _resume_inspection(token:String,work:Dictionary,brief:bool)->String:
    var seen:Array=work.get("seen",[])
    if token=="solmere:0" and Sharing.active(journey.state):
        if work.get("reply_read",false) and not seen.is_empty():return host._tr("拿去张贴","Take to the board")
        if not seen.is_empty() or (work.get("extracted",false) and not work.get("reply_read",false)):
            return host._tr("接着读回信","Read on")
        return host._tr("看公开栏的附签","Check the posting slip") if work.get("reply_read",false) else host._tr("读邻镇的回信","Read the reply")
    var page:=int(work.get("page",0))
    var first:=0 in seen or 0.0 in seen
    var second:=1 in seen or 1.0 in seen
    if token=="mayor:2":
        match _remaining_source(work):
            0:
                if seen.is_empty():return host._tr("照片里还有谁？","Who else is in\nthe photo?") if brief else host._tr("看看值班台上的照片。","Check the photo at the duty desk.")
                return host._tr("核对照片名牌","Check the name tag") if brief else host._tr("看看照片上的名牌。","Check the name tag in the photo.")
            1:return host._tr("核对签收存根","Check the stub") if brief else host._tr("看看签收存根上是谁签的。","Who signed the delivery stub?")
        return host._tr("收好照片和存根","Put both away")
    if token=="tarot_damage:0":
        match _remaining_source(work):
            0:
                if seen.is_empty():return host._tr("检查包裹","Inspect the parcel") if brief else host._tr("和夏透明一起检查包裹。","Check the parcel with Xia Touming.")
                return host._tr("检查外箱","Check the carton")
            1:return host._tr("检查牌盒","Check the case")
        return host._tr("收好包裹","Put the parcel away")
    if token=="maya_fracture:0":
        match _remaining_source(work):
            0:
                if seen.is_empty():return host._tr("看节目单","Read the programme")
                return host._tr("核对节目单","Check the programme")
            1:return host._tr("看访谈原稿","Read the interview")
        return host._tr("放回节目单","Put it back") if brief else host._tr("把节目单放回去。","Put the programme back.")
    if token in ["theo:1","radio:1"]:
        # A saved row is a selection, even when wrong. Never substitute the
        # correct number, or print arbitrary text from an older save.
        var book:=preload("res://scripts/campaign/claim_book.gd")
        var id:=token.get_slice(":",0)
        var index:int=book.marked_row(id,work)
        if index>=0:
            var selected:String=book.CELLS[id][index][0][0]
            if id=="theo" and index==0:
                return host._tr("6138 已签收","6138 signed for") if brief else host._tr("6138 已签收，Theo 等的另有一封","Theo already signed for 6138. Which letter is still here for him?")
            if brief:return host._tr("核对所选件号 %s","You marked %s") % selected
            if token=="theo:1":
                return host._tr("你标了 %s。和信封上的件号对得上吗？","You marked %s. Does it match the number on the envelope?") % selected
            return host._tr("你标了 %s。和包裹上的运单号对得上吗？","You marked %s. Does it match the parcel label?") % selected
    if token=="theo:1":
        return host._tr("查签收单","Check the log") if brief else host._tr("查签收单，按件号取出姑妈的信。","Check the receipt log and collect the letter from Theo’s aunt.")
    if token=="radio:1":
        return host._tr("核对寄件方","Check the sender") if brief else host._tr("对照寄件方，找出 Arthur 的包裹。","Check the sender to find Arthur’s parcel.")
    if token=="returned_mayor:0":
        if not first:
            if page==1:return host._tr("翻回退件看外封","Check the envelope") if brief else host._tr("翻回信封，用放大镜看收件栏旁的印记。","Turn back to the envelope. Check the mark by the address with the lens.")
            return host._tr("核对收件栏旁的印记","Check the mark") if brief else host._tr("用放大镜看收件栏旁的印记。","Check the mark by the address with the lens.")
        if not second:
            return host._tr("对照昨日签收簿","Check the register") if brief else host._tr("在昨日签收簿里对号。","Match the number in yesterday’s register.")
        if page==0 and work.get("return_disposition","")!="signed_return":
            if work.has("return_disposition"):
                return host._tr("翻到签收簿核对爪印","Check the paw print\nin the register") if brief else host._tr("翻到昨日签收簿，核对爪印后改签。","Turn to the register and check the paw print before changing the slip.")
            return host._tr("翻到签收簿选签","Pick a filing slip\nby the register") if brief else host._tr("翻到昨日签收簿，选一张归档签。","Turn to yesterday’s register to choose a filing slip.")
        if not work.has("return_disposition"):
            return host._tr("选一张归档签","Pick a filing slip") if brief else host._tr("在签收簿旁选一张归档签。","Choose a filing slip by the register.")
        if work.return_disposition!="signed_return":
            return host._tr("核对爪印，重选归档签","Recheck the paw print") if brief else host._tr("对照签收簿里的爪印，重选归档签。","Check the paw print in the register and choose another filing slip.")
        return host._tr("确认退件","File the return") if brief else host._tr("收好退件。","File the return.")
    if token=="music_home:1":
        if not work.get("card_listened",false):return host._tr("打开贺卡听一听","Open the card and listen")
        var matched:bool=work.get("card_match")!=null and work.get("card_match")==journey.current_step().get("card_match")
        if not work.get("unfolded",false) and (not first or not matched):return host._tr("重新打开贺卡","Reopen the card")
        if not matched:return host._tr("照着吼声敲卡上的小孔","Tap the holes to echo the roars")
        if not first:return host._tr("用放大镜看孔边的声纹","Check the waves above the holes")
    if token=="rae:0":
        if seen.is_empty():
            if not work.get("signature_reflected",false):return host._tr("看信封上的署名","Read the signature")
            if not work.get("enclosure_returned",false):return host._tr("把信装回信封","Put the letter back")
        match _remaining_source(work):
            0:return host._tr("核对演出索引","Check the concert index")
            1:return host._tr("核对借听登记","Check the register")
        return host._tr("记下查到的事","Keep these notes")
    if seen.is_empty():return ""
    var sheets:int=journey.current_step().get("pages",[]).size()
    if sheets==2 and first!=second:
        if token=="music_found:1":
            return host._tr("合上贺卡看外页","Check the outside") if first else host._tr("打开贺卡看内页","Look inside the card")
        return host._tr("查看另一面","Check the other side") if page==int(second) else ""
    if sheets>0 and seen.size()>=sheets:
        return host._tr("收好查过的邮件","Put the mail away")
    return ""

# Only clues already available on the envelope or in the preceding scene.
# Asking for a direction remains optional, and never adds witness evidence.
const ROUND_CUES := {
    "mayor:1":["找社区值班台","Find the duty desk"],
    "offer:1":["谁用这支铅笔？","Whose pencil?"],
    "returned_mayor:1":["认认昨天的爪印","Yesterday’s paw print"],
    "cat_letter:1":["海阶居民楼\n豆包家收","Sea Steps\nDoubao’s family"],
    "food_application:1":["集市的菜筐旁","By the crates\nat the market"],
    "cici_forward:2":["谁陪南星按过爪印？","Who was by Star South?"],
    "anonymous:1":["找带望远镜的人","Look for binoculars"],
    "anonymous:2":["谁留了份饭？","Who saved a meal?"],
    "anonymous:3":["谁摆摊时铺蓝布？","Whose blue cloth?"],
    "old_quarrel:1":["谁认得戳旁的缩写？","Whose initials?"],
    "visible:1":["去哪儿报音乐交流？","Music sign-up"],
    "solmere:1":["全镇的信先交给谁？","Who reads it first?"],
    "rae:1":["谁听过周四那场演出？","Thursday’s concert"],
    "music_home:2":["Siri 跑哪儿去了？","Where’s Siri?"]
}

# Point back to the physical counter only for work that happens there.
# Jo's letter, the sorting tray and the stairs belong to the other room.
func _counter_direction()->String:
    if host.view!="post_office_room" or host.post_office_room_index!=1:return ""
    var token:String=journey.token()
    if token in ["maya_truth:letter","somewhere:0"] or token.is_empty():return ""
    if theo_at_counter():return host._tr("回左边柜台找 Theo","Meet Theo at the left counter")
    if counter_conversation_pending():return host._tr("去左边柜台找 Mossner","Meet Mossner at the left counter")
    if token=="music_home:0" or host.modal is Paper:return ""
    if carried_inspection():return ""
    if _awaiting_pickup():return host._tr("到左边柜台取信","Collect mail at the left counter")
    var step:Dictionary=journey.current_step()
    if token=="war_letter:1":return host._tr("回左边柜台看艾琳的信","Irene’s letter at the left counter")
    if token=="last_letter:2":return host._tr("回左边柜台收好信","Put the letter away at the left counter")
    if reads_at_counter():
        return host._tr("回左边柜台看信","Read at the left counter")
    if not counter_work_label().is_empty() or (step.get("place","")=="post_office" and step.get("kind","")=="inspect"):
        return host._tr("回左边的分信柜台","Return to the left counter")
    return ""

# Offer navigation in the existing tool slot. Never complete a step by
# opening the task list or moving through the doorway.
# Called during task refresh. Leave the full pose validation to dispatch.
const PARCEL_TAGS:={
    "P01":["书和画具","Books & art"], "P02":["模型","Model"],
    "P03":["日用品","Toiletries"], "P04":["开窗信封","Envelope"],
    "P05":["唱片","Records"], "P06":["散开的纸带","Loose bands"],
    "P07":["徽章","Pins"], "P08":["暖灯唱片","Lamplight"]}

func _tray_task(brief:bool)->String:
    var upstairs:bool=host.view=="postal_loft"
    var day:=int(journey.state.day)
    var w:Dictionary=journey.state.sharing_week
    var place:String=host._tr("邮局托盘","Office tray")
    if upstairs:place=host._tr("楼下托盘","Downstairs")
    elif host.view=="post_office_room":place=host._tr("分享周托盘","Sharing tray")
    var waiting:=""
    for job:String in Sharing.TASKS[day]:
        if job in w.done:continue
        if not waiting.is_empty():
            # Until Anne has handled a parcel, mention only the destination
            # and (if present) the sender who actually entrusted it to her.
            if brief:return place+host._tr("\n寄往邻镇","\nNext town")
            for code:String in w.offered:
                var g:Dictionary=Sharing.Gifts.data[code]
                if int(g.day)!=day:continue
                var sender:String=host._tr(g.name[0],g.name[1])
                return host._tr("%s上有替 %s 捎的那份","%s · Parcel from %s")%[place,sender]
            return host._tr("寄往邻镇的包裹在%s上","%s · Parcels for the next town")%place
        waiting=job
    if waiting.is_empty():
        if brief:return place+host._tr("\n寄件清单","\nPacking list")
        return host._tr("箱子封好了，寄件清单在%s上","%s · Packing list for the sealed boxes")%place
    var pair:Array=PARCEL_TAGS[waiting]
    var item:String=host._tr(pair[0],pair[1])
    if brief:return place+"\n"+item
    return host._tr("%s上还留着%s","%s · %s for the next town")%[place,item]

func sharing_due()->bool:
    return Sharing.pending(journey.state) and journey.current_id().is_empty() and journey.day_complete()

func task_room()->int:
    if sharing_due():return -1
    if host.view!="post_office_room":return -1
    if not _counter_direction().is_empty():return 0
    if host.post_office_room_index!=0:return -1
    if journey.token() in ["maya_truth:letter","somewhere:0"]:return 1
    if journey.current_step().get("place","")=="postal_loft":return 1
    if journey.current_id().is_empty() and int(journey.state.day)<5 and journey.day_complete():return 1
    return -1

# The town map has no upstairs stop. Only offer the next flight when
# the same physical stairs are available and the task changes floors.
func task_stairs()->String:
    if sharing_due():
        return "down" if host.view=="postal_loft" and journey.next_evening_object()==-1 and host.stage.has_node("PostalSecondFloor/LoftDownstairs") else ""
    var place:String=journey.current_step().get("place","")
    if journey.needs_case():
        if host.view=="postal_loft" or JourneyWords.collected(journey):return ""
        place="postal_loft"
    if host.view=="postal_loft":
        if not place.is_empty() and place!="postal_loft" and host.stage.has_node("PostalSecondFloor/LoftDownstairs"):
            return "down"
        return ""
    if host.view!="post_office_room" or host.post_office_room_index!=1:return ""
    if not journey.state.evidence.has("attic_key") or not host.stage.has_node("AtticEntry"):return ""
    if place=="postal_loft":return "up"
    if int(journey.state.day)<5 and journey.current_id().is_empty() and journey.day_complete():return "up"
    return ""

# Use the same door Anne can reach on foot. Do not point out the correct
# shop when identifying the addressee is still part of the puzzle.
func task_door()->String:
    if host.view!="world" or field_mail():return ""
    var place:=str(journey.current_step().get("place",""))
    # The fifth morning's card has to be recognised at the lookout before
    # it can be retrieved. An untouched mail batch alone is not a route.
    if journey.token()=="music_home:0" and _morning_seen():return ""
    if not _morning_seen() or place in ["post_office","postal_loft"] or (place.is_empty() and int(journey.state.day)<5 and journey.day_complete()):
        return "post_office" if at("post_office_door") else ""
    if has_mail_to_present() or place not in host.SHOP_INTERIORS or not host._shop_fronts.has(place):return ""
    if not host._near_shop_front(place) or not can_enter_shop(place) or not host._shop_door_ready(place):return ""
    return place

func enter_task_door(place:String,sheet:Control)->void:
    if host.busy or host.modal!=sheet or place.is_empty() or task_door()!=place:return
    if place!="post_office":
        host._close()
        host._approach_shop_door(place)
        return
    enter_office_from_slip()

func enter_office_from_slip()->void:
    if host.busy or not at("post_office_door"):return
    var road=host._street_road
    host._close()
    # The street re-enables the real door on the first frame without a sheet.
    for frame in 3:
        await get_tree().process_frame
        if not is_instance_valid(road) or host.busy or is_instance_valid(host.modal) or host._street_road!=road:return
        if road.entry_ready and at("post_office_door"):
            road.entry_hint.pressed.emit()
            return

func follow_task_stairs(direction:String)->void:
    if host.busy or direction.is_empty() or task_stairs()!=direction:return
    if direction=="up":
        var interior:Node=host.stage.get_node_or_null("PostOfficeInterior")
        if interior==null or interior.transitioning:return
    host._close()
    if direction=="up":open_attic()
    else:go_downstairs()

func go_to_task_room()->void:
    var next:=task_room()
    if next<0 or host.busy:return
    var room:Node=host.stage.get_node_or_null("PostOfficeInterior")
    if room==null or room.transitioning:return
    host._close()
    room.show_room(next)

# On the clipped three-line slip lead with the place, person or object.
# Its opened sheet and accessible description retain the complete instruction.
# Keep Anne’s full thought on the open slip. On the small one, make the
# direction visible before the last word would fall off the third line.
const EVENING_DIRECTIONS:=[
    [["右边书桌\n看旧照片","Right desk\nOld photo"],["右墙\n周四的字条","Right wall\nThursday note"]],
    [["左边\n外婆的照片","Left side\nGrandma’s photo"],["右墙\n被划掉的日期","Right wall\nCrossed dates"]],
    [["书桌右边\n折好的信纸","Desk on right\nFolded letters"],["右墙\n节目单","Right wall\nProgramme"]],
    [["桌沿\n和 Rae 的合照","Desk edge\nPhoto with Rae"],["合照右边\n桌上的空处","Desk space\nright of photo"]]
]

# The stairs always have their own label. The slip can tell Anne why
# she wanted to go up. Keep the next unread keepsake after a trip downstairs.
const UPSTAIRS:=[
    [["Mossner 的照片","Mossner’s photo"],["周四的字条","Thursday’s note"]],
    [["外婆的照片","Grandma’s photo"],["划掉的日子","Crossed dates"]],
    [["折好的信纸","Folded letters"],["节目单","Programme"]],
    [["和 Rae 的合照","Rae’s photo"],["合照旁的空处","By the photo"]]
]

func _upstairs_note(brief:bool)->String:
    var day:=int(journey.state.day)-1
    var index:int=journey.next_evening_object()
    if index<0 or day<0 or day>=UPSTAIRS.size() or index>=UPSTAIRS[day].size():
        return host._tr("上二楼休息","Upstairs to rest")
    var item:Array=UPSTAIRS[day][index]
    var words:String=host._tr(item[0],item[1])
    if brief:return host._tr("二楼\n%s","Upstairs\n%s")%words
    return host._tr("上二楼看看%s。","Upstairs · %s")%words

func _short_task(full:String)->String:
    if in_town_visit():return ""
    if _handoff_paused():return _handoff_note("",true)
    if journey.needs_case() or journey.needs_last_page():return _before_writing(true)
    if Doubao.reminder(self):return Doubao.caption(self,true)
    var night:int=int(journey.state.day)
    if night>=1 and night<=EVENING_DIRECTIONS.size() and journey.current_id().is_empty() and journey.day_complete():
        if sharing_due() and (host.view!="postal_loft" or journey.next_evening_object()==-1):
            return _tray_task(true)
        if host.view=="postal_loft":
            var next_item:int=journey.next_evening_object()
            if next_item>=0 and next_item<EVENING_DIRECTIONS[night-1].size():
                var direction:Array=EVENING_DIRECTIONS[night-1][next_item]
                return host._tr(direction[0],direction[1])
            if journey.can_sleep():
                if journey.chapter_available(night+1):
                    return host._tr("点床铺\n回到第 %d 天","Select the bed\nReturn to Day %d") % (night+1)
                return host._tr("点床铺\n睡到明早","Select the bed\nto sleep until\nmorning")
            return full
        if host.view=="post_office_room":
            if host.post_office_room_index==0:return host._tr("右边工作间\n有楼梯","Stairs in the\nright room")
            return _upstairs_note(true)
        if at("post_office_door"):return host._tr("进邮局\n上阁楼休息","Enter the\npost office")
        return host._tr("回邮局\n上阁楼休息","Post office\nRest upstairs")
    if journey.state.get("finished",false) and journey.current_id().is_empty():
        return host._tr("最后一封写好了","Letter written")
    var token:String=journey.token()
    if field_mail() and not host.modal is Paper:
        return host._tr("旧信还寄吗？","Send it?") if token=="old_quarrel:2" else _carried_note(true)
    if not _counter_direction().is_empty():return full
    if host.post_office_room_index==1 and carried_inspection() and not host.modal is Paper:
        return host._tr("查看邮袋里的信","Check the mail\nin your bag")
    if not _morning_seen() and not full.is_empty():
        if at("post_office") and host.post_office_room_index==0:
            return host._tr("找 Mossner","Meet Mossner")
        return host._tr("邮局柜台找 Mossner","Meet Mossner at the counter")
    if token=="war_letter:1" and not at("post_office") and full==map_letter_note():
        return host._tr("回邮局\n读艾琳的信。","Read Irene’s letter at the post office.")
    if token=="war_letter:1" and at("post_office"):
        var letter:Dictionary=journey.work("war_letter").get("answer",{})
        if not letter.get("extracted",false) and not letter.get("flap_open",false):
            return host._tr("拆开艾琳的信","Open Irene’s letter")
    if token=="mayor:3" and journey.knows_flyer() and not host.modal is Paper:
        return host._tr("餐车买骨头\n红单在邮袋里","Food truck · bone\nFlyer in bag")
    if _flyer_reply_paused():
        if at("residential"):return host._tr("和周晓六接着聊","Talk to Saturday")
        return host._tr("海阶楼下\n找周晓六","Sea Steps\nSee Saturday")
    if token=="mayor:1" and at("community_center") and journey.work("mayor").get("asked","")=="cici":
        return host._tr("给 cici 看公函","Show cici the letter")
    if token=="cover_letter:0" and _visit_paused("cover_letter"):
        if at("residential"):return host._tr("和晓六接着聊","Keep talking\nto Saturday")
        return host._tr("回海阶楼下\n找晓六","Sea Steps\nBack to Saturday")
    # The folded slip keeps an observation. Opening it still gives the
    # full direction. Leave room for a neighbour's actual reply to replace it.
    if not is_instance_valid(host.modal) and not at(journey.step_place()) and _morning_seen():
        var memory:=_heard_round_line(token)
        if not memory.is_empty():return host._tr(memory.note[0],memory.note[1])
    if not is_instance_valid(host.modal) and not _awaiting_pickup():
        # Keep Anne’s own plan on the folded paper even before she asks a
        # neighbour. The full note and the map use the same heard flag.
        var knows_card_stop:=token=="music_home:2" and _card_plan_heard()
        if token in ROUND_CUES and not knows_card_stop and has_mail_to_present() and not at(journey.step_place()):
            var work_here:Dictionary=journey.work(journey.current_id())
            # A shop notice and an earlier conversation are kept separately
            # from the witness list. Neither should revert to "blue cloth".
            if token=="anonymous:3":
                var stall_note:=_witness_task(token,work_here,true)
                if not stall_note.is_empty():return stall_note
            if _recognised_signature() and _heard_referrals(token,work_here).is_empty():
                return host._tr("找 Rae\n认一认笔迹","Would Rae\nknow this hand?")
            if _heard_referrals(token,work_here).is_empty() and not work_here.has("asked") and not work_here.has("hypothesis"):
                if token=="offer:1" and _saw_flyer_pencil():return host._tr("海阶楼下\n画画的人？","The artist at\nSea Steps?")
                var clue:Array=ROUND_CUES[token]
                return host._tr(clue[0],clue[1])
        match token:
            "mayor:2":
                if at("community_center"):return _resume_inspection(token,journey.work("mayor").get("answer",{}),true)
            "theo:2":return host._tr("哪一封是浅黄色的？","Which one's\npale yellow?")
            "blank:1":
                if 0 in journey.state.events.blank.choices.get("0",{}).get("seen",[]):
                    return host._tr("环镇线 · 公交站","Town Loop · Bus stop")
                return host._tr("环镇线在哪儿停？","Where does the\nloop bus stop?")
            "old_quarrel:2":return host._tr("当年的气话，还寄吗？","Send those\nangry words?")
            "cover_letter:1":
                if at("residential"):return host._tr("哪句不像晓六写的？","What sounds\nunlike Saturday?")
    if at("post_office") and not host.modal is Paper:
        match token:
            "portfolio:1":return host._tr("在柜台装求职材料","Pack the papers")
            "music_found:1":
                if journey.work("music_found").get("answer",{}).get("seen",[]).is_empty():
                    return host._tr("在柜台看贺卡","Check the card")
    if token=="portfolio:0" and at("residential"):return host._tr("晓六的作品集","Saturday’s\nportfolio")
    if token=="music_home:0":return host._tr("去观景台问贺卡","Lookout\nAsk about the card")
    if at("post_office") and theo_at_counter() and counter_conversation_pending():return host._tr("和 Theo 聊聊","Talk to Theo")
    if at("post_office") and counter_conversation_pending():return host._tr("和 Mossner 聊聊","Talk to Mossner")
    if token=="offer:0" and _awaiting_pickup():
        if at("post_office"):return host._tr("柜台上的红纸","Red flyer on\nthe counter")
        return host._tr("邮局柜台\n还有张红纸","A red flyer at\nthe post office")
    if _awaiting_pickup() and not at("post_office"):return host._tr("回邮局取信","Collect mail at the post office")
    if token=="returned_mayor:3" and not host.modal is Paper:
        if not at("post_office") or host.post_office_room_index==1:
            return host._tr("邮局左边柜台\n寄南星的回信","Left counter\nStar South’s\nreply")
        if journey.work("returned_mayor").get("answer",{}).get("actions",[]).is_empty():
            return host._tr("南星的回信\n装进粉色信封","Pink envelope\nStar South’s\nreply")
    if token=="somewhere:0":
        if at("post_office") and host.post_office_room_index==1:return host._tr("窗下分信格 · 写信","Sorting tray · Write")
        return host._tr("邮局右间 · 书信事务所","Post office · Right room")
    if token=="food_application:2" and _needs_food_stash():
        return host._tr("地上掉了什么？","What fell here?") if at("chess_stall") else host._tr("跟 Siri 去棋摊","Follow Siri to the chess stall")
    if token=="music_found:0":
        if at("chess_stall"):return host._tr("拾起地上的贺卡","Pick up the card")
        return host._tr("去树下的棋摊","Chess table\nUnder the tree")
    if token=="future_self:1" and not at("postal_loft"):
        return host._tr("回阁楼收好信","Loft · Put the letters back")
    if token=="future_self:0":
        if at("postal_loft"):return host._tr("拆开书桌右侧的信","Open the letter\non the right")
        if at("post_office") and host.post_office_room_index==1:return host._tr("从书桌旁上楼","Stairs by the desk")
        return host._tr("邮局右间\n从书桌旁上楼","Post office\nStairs on right")
    if token=="maya_truth:letter" and not (at("post_office") and host.post_office_room_index==1):
        return host._tr("邮局右间\n读 Jo 的信","Post office\nRight room\nJo’s letter")
    if token=="maya_truth:1" and host.view=="bookstore":
        var seen:Array=journey.work("maya_truth").get("answer",{}).get("seen",[])
        if seen.is_empty():return host._tr("用放大镜对照两份访谈","Compare copies\nwith the lens")
    if can_inspect_here():
        var work:Dictionary=journey.work(journey.current_id()).get("answer",{})
        var insert:=Paper.CaseLeaf.pending_title(token,work,host.preferences.values.language=="en")
        if not insert.is_empty():return insert
        var exterior:=preload("res://scripts/campaign/sealed_address_work.gd")
        if token in exterior.KINDS and not work.get("exterior_restored",false) and work.get("seen",[]).is_empty():
            match exterior.KINDS[token]:
                "dust":return host._tr("刷净信封地址","Brush the address")
                "flap":return host._tr("展开纸角，抚平折痕","Smooth the folds")
        var next:=_resume_inspection(token,work,true)
        if not next.is_empty():return next
        return host._tr("对照两份文字","Compare both texts") if journey.current_step().get("folio","")=="comparison" else host._tr("用放大镜细看","Inspect with the lens")
    if token=="theo:2" and at("post_office"):return host._tr("核对后交给 Theo","Check and give\nto Theo")
    if token=="cici_forward:2" and _visit_paused("cici_forward"):return _cici_return_note(true)
    if token in RETURN_VISITS:
        var returning:=_return_visit(journey.current_step(),true)
        if not returning.is_empty():return returning
    if token=="returned_mayor:2" and at("community_center") and host.preferences.values.language=="en":
        return "Pick a reply\nfor Star South"
    if token=="offer:1" and at("residential") and has_mail_to_present():return _flyer_on_steps(true)
    if token=="cat_letter:1" and at("residential"):return host._tr("把信交给闹闹","Give Naonao\nthe letter")
    if token=="blank:1" and has_mail_to_present():return host._tr("环镇线 · 公交站","Town Loop · Bus stop")
    if token=="war_letter:2" and has_mail_to_present():return host._tr("棋摊找 Arthur","Arthur · Chess stall")
    if token in ROUND_LEADS and has_mail_to_present():
        if _recognised_signature() and at("lookout"):return host._tr("给 Rae 看信封","Show Rae\nthe envelope")
        if token=="music_home:2" and _card_plan_heard() and at("chess_stall"):return full
        var note:=_witness_task(token,journey.work(journey.current_id()),true)
        if not note.is_empty():return note
        if token=="music_home:2" and _card_plan_heard():return host._tr("带贺卡去棋摊","Chess table\nBring the card")
        if _recognised_signature():return host._tr("找 Rae\n认一认笔迹","Would Rae\nknow this hand?")
        if full==round_question() and not route_suggestion().is_empty():
            var cue:Array=ROUND_CUES.get(token,["拿信问街坊","Ask a neighbour"])
            return host._tr(cue[0],cue[1])
    if full.is_empty() or full!=map_letter_note():return full
    match token:
        # Only the small preview needs a two-line form. The expanded
        # checklist and the map retain the complete spoken words.
        "xanni:0":return host._tr("去唱片店打听外婆的事","Record shop\nAsk about Grandma")
        "solmere:2":return host._tr("唱片店\n给 Xanni 看","Record shop\nShow Xanni")
        "solmere:3":return host._tr("书店\n给 Maya 看","Bookshop\nShow Maya")
        "solmere:4":return host._tr("餐车\n给咸鱼看","Food truck\nShow Xianyu")
        "solmere:5":return host._tr("棋摊\n给 Arthur 看","Chess table\nShow Arthur")
        "solmere:6":return host._tr("贴到邮局公开栏","Post office\nNoticeboard")
        "dog_gift:0":return host._tr("社区中心看南星","Community center\nSee Star South")
        "dog_gift:2":return host._tr("回邮局帮南星装礼盒","Post office\nPack the gift")
        "dog_gift:4":return host._tr("社区中心\n给 cici 寄件号","Community center\nTracking ID")
        "cat_letter:5":return host._tr("告诉闹闹","Tell Naonao") if at("residential") else host._tr("海阶居民楼\n找闹闹","Sea Steps\nFind Naonao")
        "food_application:3":return host._tr("餐车\n交清单给咸鱼","Food truck\nList for Xianyu")
        "theo:1","theo:2":return host._tr("邮局查上周\n北岸来信","Post office\nNorth Shore\nLast week")
        "maya_truth:1":return host._tr("书店找 Maya\n对照两份访谈","Bookshop\nCompare copies\nwith Maya")
        "radio:1","radio:2":return host._tr("邮局柜台\n西区 B 架\n17 号箱","Post office\nWest shelf B\nCrate 17")
        "music_home:1":return host._tr("邮局柜台\n取音乐贺卡","Post office\nGet musical card")
        "cover_letter:3":return host._tr("回邮局寄出\n晓六选的那一稿","Post office\nPost Saturday’s\nchosen draft")
        "recipe:0":return host._tr("餐车找咸鱼","Food truck\nMeet Xianyu")
        "recipe:3":return host._tr("餐车找咸鱼","Food truck\nMeet Xianyu")
        "mayor:3":return host._tr("餐车窗口买骨头","Food truck\nBuy a bone")
        "mayor:4":
            if journey.bone_given():return host._tr("回社区中心签收","Community center\nGet the signature")
            return host._tr("带骨头回社区中心","Community center\nBring the bone")
        "theo:3":return host._tr("邮局柜台\n给 Theo 生日卡","Post office\nTheo’s card")
        "theo:0":return host._tr("邮局柜台找 Theo","Post office\nMeet Theo")
        "theo:4":return host._tr("跟 Theo 去唱片店","Record shop\nMeet Theo")
        "theo:5":return host._tr("唱片店\n找 Theo 聊聊","Record shop\nTalk to Theo")
        "radio:3":return host._tr("带收音机回棋摊","Chess table\nBring the radio")
        "radio:0":
            if journey.heard_mail_detail("radio"):return host._tr("去棋摊\n问问收音机","Chess table\nAsk about\nthe radio")
            return host._tr("去棋摊找 Arthur","Chess table\nMeet Arthur")
        "portfolio:0":return host._tr("海阶楼下\n晓六的作品集","Sea Steps\nSaturday’s art")
        "cover_letter:0":
            if at("residential"):return host._tr("跟晓六打个招呼","Say hi\nto Saturday")
            return host._tr("海阶楼下找晓六","Sea Steps\nMeet Saturday")
        "tarot_damage:0":return host._tr("塔罗店验包裹","Tarot shop\nCheck the parcel")
        "maya_fracture:0","maya_truth:0","maya_private:0":return host._tr("书店找 Maya","Bookshop\nMeet Maya")
        "performance:0":return host._tr("观景台找 Rae","Lookout\nMeet Rae")
    return full

func _task_summary()->String:
    if in_town_visit():return ""
    if _handoff_paused():return _handoff_note()
    if journey.needs_case() or journey.needs_last_page():return _before_writing(false)
    if Doubao.reminder(self):return Doubao.caption(self,false)
    if journey.state.get("finished",false) and journey.current_id().is_empty():
        return host._tr("最后一封信写好了。","Your letter is finished.")
    if int(journey.state.day)<5 and journey.current_id().is_empty() and journey.day_complete():
        if Sharing.pending(journey.state) and (host.view!="postal_loft" or journey.next_evening_object()==-1):
            return _tray_task(false)
        if host.view=="postal_loft":
            return evening_lead(host.preferences.values.language=="en")
        if host.view=="post_office_room":
            if host.post_office_room_index==0:return host._tr("阁楼的楼梯在右边工作间","Go right to the workroom for the attic stairs.")
            return _upstairs_note(false)
        if at("post_office_door"):return host._tr("进邮局往右走就是楼梯","Go inside, then head right for the stairs.")
        return host._tr("回邮局，上阁楼休息。","Head back to the post office to rest upstairs.")
    if journey.token()=="maya_truth:letter":
        if at("post_office") and host.post_office_room_index==1:
            return host._tr("Jo 的信在书桌上","Read Jo’s letter on the desk.")
        return host._tr("Jo 的信在邮局右边的工作间","Read Jo’s letter in the room on the right at the post office.")
    if journey.token()=="blank:1" and has_mail_to_present() and 0 in journey.state.events.blank.choices.get("0",{}).get("seen",[]) and not at("bus_stop"):
        return host._tr("环镇线公交站，带上布面信封","Town Loop bus stop · Cloth envelope")
    if field_mail() and not host.modal is Paper:
        if journey.token()=="old_quarrel:2":return host._tr("闹闹还在这儿，这封旧信还寄吗？","Naonao’s still here. Should the old letter go?")
        return _carried_note(false)
    var way_back:=_counter_direction()
    if not way_back.is_empty():return way_back
    if host.post_office_room_index==1 and carried_inspection() and not host.modal is Paper:
        if journey.token()=="cat_letter:0":return host._tr("有爪印的信在邮袋里","Check the letter with the paw print in your bag.")
        return host._tr("刚收的信在邮袋里","Check the mail in your bag.")
    if not _morning_seen():
        if host.view=="post_office_room" and host.post_office_room_index==0:
            return host._tr("找 Mossner 取今天的信。","Ask Mossner for today’s mail.")
        return host._tr("回邮局柜台，找 Mossner 接信。","Meet Mossner at the post office counter.")
    if at("post_office") and counter_conversation_pending():
        if theo_at_counter():return host._tr("Theo 在柜台前等我","Talk to Theo at the counter.")
        return host._tr("Mossner 在柜台后面","Talk to Mossner at the counter.")
    if journey.token()=="mayor:3" and journey.knows_flyer() and not host.modal is Paper:
        return host._tr("餐车有骨头卖，红单还在邮袋里","Food truck for Star South’s bone. Red flyer in my bag.")
    if _flyer_reply_paused():return _flyer_return_note()
    if journey.token()=="offer:1" and at("residential") and has_mail_to_present():
        return _flyer_on_steps(false)
    if journey.token()=="music_home:0":return map_letter_note()
    if _awaiting_pickup():
        if journey.token()=="offer:0" or not at("post_office"):return map_letter_note()
        return host._tr("拿上柜台的信。","Pick up the mail at the counter.")
    var id:String=journey.current_id()
    if id.is_empty():
        return host._tr("回邮局交班","Head back to the post office to clock out.")
    var item:Dictionary=journey.event(id)
    var current:Dictionary=journey.current_step()
    var place:=str(current.get("place",""))
    if journey.token() in ["visible:0","last_letter:1"]:
        if not at("post_office"):
            return host._tr("回邮局柜台看信","Post office counter")
        var reading:Dictionary=journey.work(id).get("answer",{})
        if not reading.get("seen",[]).is_empty():return host._tr("接着读上次那页","Continue reading")
        if journey.may_extract(journey.token()):
            if reading.get("extracted",false):return host._tr("读申请资料","Read the form") if id=="visible" else host._tr("读写给 Anne 的信","Read Anne’s mail")
            if reading.get("flap_open",false):return host._tr("捏住纸边抽出来","Pull out the paper")
            return host._tr("拆开申请资料","Open the application") if id=="visible" else host._tr("拆开「Anne 亲启」","Open Anne’s mail")
    if journey.token()=="old_quarrel:4" and at("post_office"):
        return host._tr("取回暂存的旧信","Pick up the held letter")
    if journey.token()=="returned_mayor:3" and not host.modal is Paper:
        if not at(place) or host.post_office_room_index==1 or journey.work(id).get("answer",{}).get("actions",[]).is_empty():
            return map_letter_note()
    if at("post_office") and not host.modal is Paper:
        match journey.token():
            "portfolio:1":return host._tr("晓六的求职材料还在柜台上，得装箱寄走","Pack Saturday’s papers at the counter.")
            "music_found:1":
                if journey.work(id).get("answer",{}).get("seen",[]).is_empty():
                    return host._tr("用柜台的放大镜看贺卡里外两面","At the counter, check both sides with the lens.")
    if current.get("kind")=="sequence" and at(place):
        var token:String=journey.token()
        var saved:Dictionary=journey.work(id).get("answer",{})
        var actions:=Paper.sequence_actions(token,current,saved)
        if token=="future_self:1" and actions.is_empty() and not host.modal is Paper:
            return host._tr("桌上摊着三封信。","Three letters lie open on the desk.")
        return Paper.sequence_caption(token,current,actions.size(),host.preferences.values.language=="en")
    if place=="postal_loft":
        if journey.token()=="future_self:1" and not at(place):
            return host._tr("回邮局阁楼，把信纸按原样收好。","Go back to the post office loft to put the letters away.")
        if at("post_office") and host.post_office_room_index==1:return host._tr("从书桌旁上楼。","Go upstairs by the writing desk.")
        if at(place):return host._tr("拆开书桌右边那封「给将来的我」。","Open “For my future self” on the right of the desk.")
        return host._tr("从邮局右边的工作间上楼。","Post office · Stairs in the right room")
    if journey.token()=="cat_letter:1" and at("residential"):
        return host._tr("把信交给闹闹。","Give Naonao the letter.")
    if journey.token()=="mayor:1" and at(place) and journey.work(id).get("asked","")=="cici":
        return host._tr("再把公函递给 cici。","Show cici the letter again.")
    if journey.token()=="mayor:4" and at("community_center"):
        if journey.bone_given():return host._tr("请南星签收公函","Get the signature")
        return host._tr("把骨头给南星","Give Star South the bone")
    if journey.token()=="music_home:2" and at("chess_stall") and _card_plan_heard():
        return host._tr("给小浣熊看贺卡","Show the raccoon the card")
    if has_mail_to_present():
        if _recognised_signature() and at("lookout"):
            return host._tr("给 Rae 看信封上的字","Show Rae the writing on the envelope.")
        var note:=_witness_task(journey.token(),journey.work(id),false)
        if not note.is_empty():return note
        # The name was read on the envelope. Passing the right door alone
        # must neither reveal the destination nor count as asking someone.
        if journey.token()=="cici_forward:2" and 0 in journey.state.events.cici_forward.choices.get("0",{}).get("seen",[]):
            return host._tr("给 cici 送信","Deliver to cici")
        return round_question()
    if at(place):
        if host.view=="world" and place in host.SHOP_INTERIORS:
            # The shop itself offers Enter. Keep the reason for the visit
            # on the paper while Anne is still walking towards its door.
            var errand:=map_letter_note()
            if not errand.is_empty():return errand
            return host._tr("走到门口就能进店","Go in through the shop door.")
        if _needs_food_stash():return _interaction_label(current)
        if journey.token()=="cat_letter:3":return host._tr("帮闹闹读信。","Read the letter with Naonao.")
        if host.view in host.SHOP_INTERIORS:
            match journey.token():
                "maya_truth:2":return _interaction_label(current)
                "xanni:1":return host._tr("照片就在柜台上","Look at the photo on the counter.")
                "tarot_damage:0","maya_fracture:0":
                    return _resume_inspection(journey.token(),journey.work(id).get("answer",{}),false)
        if journey.token()=="mayor:2":return _resume_inspection(journey.token(),journey.work(id).get("answer",{}),false)
        if journey.token()=="mayor:3":return host._tr("窗口有骨头卖","Buy a bone at the window.")
        if journey.token()=="theo:2":return host._tr("凭取件条把信交给 Theo","Check the slip and give Theo his letter.")
        if journey.token()=="radio:2":return host._tr("核对包裹件号","Match the parcel number.")
        if journey.token()=="portfolio:1":return host._tr("装好晓六的求职材料。","Pack Saturday’s application.")
        if journey.token()=="dog_gift:2":return host._tr("帮南星装好礼盒。","Pack Star South’s gift.")
    if journey.token()=="maya_truth:1" and host.view=="bookstore":
        var pages_seen:Array=journey.work(id).get("answer",{}).get("seen",[])
        if pages_seen.size()>=2:return host._tr("收好两份访谈。","Put both copies away.")
        if 0 in pages_seen:return host._tr("用放大镜看刊印版。","Check the printed copy with the lens.")
        if 1 in pages_seen:return host._tr("用放大镜看访谈原稿。","Check the original with the lens.")
        return host._tr("用放大镜对照原稿和刊印版。","Compare the draft and the printed copy with the lens.")
    if can_inspect_here():
        var work:Dictionary=journey.work(id).get("answer",{})
        var token:String=journey.token()
        var insert:=Paper.CaseLeaf.pending_title(token,work,host.preferences.values.language=="en")
        if not insert.is_empty():return insert
        var exterior:=preload("res://scripts/campaign/sealed_address_work.gd")
        if token in exterior.KINDS and not work.get("exterior_restored",false) and work.get("seen",[]).is_empty():
            var directions:Array=exterior.CUES[exterior.KINDS[token]]
            return host._tr(directions[0],directions[1])
        var next:=_resume_inspection(token,work,false)
        if not next.is_empty():return next
        if current.get("folio","")=="comparison":
            return host._tr("用放大镜对照两页。","Compare both pages with the lens.")
        return host._tr("拿起柜台上的放大镜。","Pick up the lens on the counter.")
    if at(place) and current.kind=="talk":
        match journey.token():
            "radio:3":return host._tr("把收音机交给 Arthur","Give Arthur the radio")
            "dog_gift:4":return host._tr("把寄件号报给 cici","Give cici the tracking ID")
            "performance:0":return host._tr("问 Rae 拿录音","Ask Rae for the recording")
            "food_application:3":return host._tr("把清单交给咸鱼","Give Xianyu the list")
            "theo:3":return host._tr("把生日卡交给 Theo","Give Theo his card")
            "tarot_damage:2":return host._tr("和夏透明说说缺的牌","Ask Xia Touming about the missing card")
            "maya_fracture:1":return host._tr("问 Maya 借听单的事","Ask Maya about the slip")
            "old_quarrel:7","cover_letter:2":
                var action:Array=RETURN_VISITS[journey.token()]
                return host._tr(action[0],action[1])
            "solmere:2","solmere:3","solmere:4","solmere:5":
                var reader:String=current.speaker
                return host._tr("把信给 %s 看" % reader,"Show %s the letter" % EN_SPEAKERS.get(reader,reader))
            "portfolio:0":return host._tr("晓六收下了红单，她想把桌上那叠画寄出去","Saturday took the flyer. She wants to post the drawings on the table.")
            "dog_gift:0":return host._tr("问 cici 南星怎么样了","Ask cici about Star South")
            "cover_letter:0":return map_letter_note()
        if journey.token() in ["cat_letter:5","cici_forward:2"]:
            return map_letter_note()
        return _satchel_action(current)
    var lead:=map_letter_note()
    if not lead.is_empty():return lead
    if at(place):
        return _satchel_action(current) if current.kind=="talk" else host._tr(str(current.title),str(current.title_en))
    var names:Array=preload("res://scripts/rebuild/final_paper_map.gd").DESTINATION_NAMES.get(place,[])
    if not names.is_empty() and not has_mail_to_present():
        var stop:String=host._tr(names[0],names[1])
        return host._tr("下一站，%s。","Next stop: %s.")%stop
    return host._bag_mail_label(id,item)

func show_tasks()->void:
    if in_town_visit():return
    preload("res://scripts/campaign/task_slip.gd").open(self)

# Rebuild the notebook from committed play, grouping each observation,
# conversation and receipt with its own piece of mail. No new diary save.
func _letter_history(english:bool,marks:Dictionary={},receipts:Dictionary={})->String:
    var selected:String=journey.current_id()
    var sections:Dictionary={}
    for id:String in journey.state.events:
        if id in State.PERSONAL_LETTERS:continue
        var facts:=_observed_facts(id,english)
        if id=="anonymous" and journey.state.events[id].done:
            # The completed journal replaces the pending sorting instruction.
            # Leave actual addresses, witness words and guesses untouched.
            var sorting:Dictionary=preload("res://data/campaign/inspection_pages.json").data["anonymous:0"].pages[0]
            facts.erase(sorting.note[int(english)])
        if id=="cici_forward" and journey.state.events[id].done and facts.size()>1:
            # The signed entry already names cici under the return label.
            # Keep record 47 as independent proof, and leave the loose label intact.
            var label:Dictionary=preload("res://data/campaign/inspection_pages.json").data["cici_forward:0"].pages[0]
            facts.erase(label.note[int(english)])
        if not facts.is_empty():sections[id]=["\n".join(facts)]
    # File exact words with the conversation they came from. This remains
    # readable during intervening errands without crowding the bag description.
    for source:String in PASSING_WORDS:
        var id:=source.get_slice(":",0)
        if id=="morning" or id in State.PERSONAL_LETTERS:continue
        var line:Dictionary=PASSING_WORDS[source]
        # The cook's field note is already filed under the radio.
        if line.has("recall") or _heard_round_line(line.next).is_empty():continue
        if not sections.has(id):sections[id]=[]
        var name_in_notes:String=EN_SPEAKERS.get(line.speaker,line.speaker) if english else line.speaker
        sections[id].append(name_in_notes+"\n"+(line.en if english else line.zh))
    for token:String in ROUND_LEADS:
        var id:=token.get_slice(":",0)
        if id in State.PERSONAL_LETTERS:continue
        var progress:Dictionary=journey.state.events[id]
        var saved:Dictionary=progress.work.get(token.get_slice(":",1),{})
        var memory:=_cook_memory(english) if token=="anonymous:3" else ""
        if saved.is_empty() and memory.is_empty():continue
        var lines:Array[String]=[]
        if not memory.is_empty():lines.append(memory)
        var mark:=_excerpt(saved)
        if not mark.is_empty():lines.append(excerpt_line(mark))
        if token=="anonymous:3" and saved.get("read_shop_note",false):
            lines.append(host._tr("塔罗店桌上的便条","Note on the tarot shop table")+"\n"+WEDNESDAY_NOTICE[int(english)])
        var heard:=_heard_referrals(token,saved)
        heard.reverse()
        for person:String in heard:
            if not _recognizes_letter(token,person):continue
            var words:=_referral_words(token,person)
            lines.append("%s\n%s" %[EN_SPEAKERS.get(person,person) if english else person,words[int(english)]])
        if lines.is_empty():continue
        if id=="anonymous":
            var index:=int(token.get_slice(":",1))
            var address:String=journey.event(id).steps[index].outside[int(english)]
            lines.push_front("%02d   %s"%[index,address])
        if not sections.has(id):sections[id]=[]
        sections[id].append_array(lines)
    # Personal observations stay with that day's envelope, ahead of its receipt.
    for token:String in RoundChats.SIDE_NOTES:
        if not RoundChats.asked(journey.state,token) or RoundChats.option(journey.state,token).is_empty():continue
        var id:=token.get_slice(":",0)
        if not sections.has(id):sections[id]=[]
        sections[id].append(RoundChats.SIDE_NOTES[token][int(english)])
    for token:String in State.DELIVERY_MILESTONES:
        var receipt:Dictionary=journey.delivery_record(token)
        if receipt.is_empty():continue
        var id:=token.get_slice(":",0)
        if id in State.PERSONAL_LETTERS:continue
        var day:=int(journey.event(id).day)
        if day>int(journey.state.day):continue
        receipts[id]={"record":receipt,"day":day}
        if not sections.has(id):sections[id]=[]
        sections[id].append(host._tr("投递回执 · %s\n%s","Delivered · %s\n%s")%[receipt.recipient_en if english else receipt.recipient,receipt.proof_en if english else receipt.proof])
    var text:=""
    if sections.has(selected):
        marks[0]=0
        var heading:String=host._tr("手上这封信","The letter in hand")
        text=heading+" · "+host._bag_mail_label(selected,journey.event(selected))+"\n"
        text=_append_mail_details(text,selected,sections,receipts)
        sections.erase(selected)
    for index in range(journey.state.journal.size()-1,-1,-1):
        var entry:Dictionary=journey.state.journal[index]
        var id:=str(entry.get("id",""))
        if id in State.PERSONAL_LETTERS:continue
        var item:Dictionary=journey.event(id)
        var title:String=str(item.get("title_en","Mail record")) if english else str(entry.title)
        var note:String=journey.journal_note(id,english,"" if english else str(entry.text))
        if not marks.has(int(entry.day)):marks[int(entry.day)]=text.count("\n")
        text+=host._tr("第 %d 天 · %s\n%s\n\n","Day %d · %s\n%s\n\n")%[int(entry.day),title,note]
        if sections.has(id):
            text=_append_mail_details(text,id,sections,receipts)
            sections.erase(id)
    for id:String in sections:
        text+=host._bag_mail_label(id,journey.event(id))+"\n"
        text=_append_mail_details(text,id,sections,receipts)
    return text

# The signed entry is the final paragraph group of its letter. Anchor its
# margin button at composition time, independent of language or line wrap.
func _append_mail_details(prefix:String,id:String,sections:Dictionary,receipts:Dictionary)->String:
    var parts:Array=sections[id]
    var text:=prefix+"\n\n".join(parts)+"\n\n"
    if receipts.has(id):
        receipts[id].paragraph=text.count("\n")-2-str(parts.back()).count("\n")
    return text

func show_mail_records(scroll_position:=0.0,reading_chat:=false,chat_position:=0.0,back_to_tasks:Callable=Callable())->void:
    var root:Control=host._overlay(false,.20,true);root.name="MailRecords"
    var paper:=UI.stationery(root,Rect2(490,135,620,630))
    paper.name="DeliveryRecordsPaper"
    UI.paper_shadow(paper, paper.size)
    paper.move_child(paper.get_node("PaperStock"), -1)
    UI.reading_scale(paper,1.24)
    UI.paper_heading(paper,host._tr("随信手记","Journal"),Rect2(65,41,449,47)).name="MailRecordsHeading"
    UI.tool_close(paper,Vector2(530,22),host._dismiss_modal.bind(true)).name="CloseMailRecords"
    var english:bool=host.preferences.values.language=="en"
    var marks:Dictionary={}
    var receipts:Dictionary={}
    var text:=_letter_history(english,marks,receipts)
    var translated:Dictionary={}
    if english:
        for item:Dictionary in journey.catalog.events:
            for step:Dictionary in item.steps:translated.merge(step.get("gives_en",{}),true)
        if journey.state.flags.get("war_sealed",false):translated.war_identity=journey.PublicRoute.NOTE[1]
    for night in range(1,mini(4,int(journey.state.day))+1):
        var objects:Array=journey.catalog.nights[night-1].objects
        for index:int in journey.state.attic.get(str(night),[]):
            if index<0 or index>=objects.size():continue
            var keepsake:Dictionary=objects[index]
            if keepsake.has("photo") or keepsake.has("manuscript"):continue
            if not marks.has(-1):marks[-1]=0 if text.is_empty() else text.count("\n")+1
            text+="\n"+host._tr("第 %d 晚 · %s","Night %d · %s")%[night,host._tr(keepsake.title,keepsake.title_en)]+"\n"+host._tr(keepsake.text,keepsake.text_en)+"\n"
    # An old note stays in the save. Once the tape is in Anne's hands,
    # don't leave a second note saying that Rae will bring it tomorrow.
    for key:String in journey.state.evidence:
        if key=="recording_promised" and journey.state.evidence.has("performance"):continue
        var record:String=Photos.text(key,"note",english) if Photos.has(key) else (str(translated.get(key,"")) if english else str(journey.state.evidence[key]))
        match key:
            "attic_key":record=host._tr("阁楼的钥匙在我这儿。","I’ve got the attic key.")
            "recording_promised":record=host._tr("Rae 答应带一份那晚的录音来。","Rae said she’d bring me a copy of the recording.")
            "performance":record=host._tr("本子里夹着 Rae 给我的录音。","Rae’s recording is tucked in my notebook.")
        if not record.is_empty():text+="\n"+record+"\n"
    if text.is_empty():
        text=host._tr("这页还是空的。","This page is still blank.")
    var body:=UI.body(paper,text.strip_edges(),Rect2(65,112,490,424),26)
    body.name="CampaignJournalText"
    body.add_theme_stylebox_override("focus",UI.ink_focus(Color("9470480a")))
    body.add_theme_constant_override("line_separation",5)
    body.add_theme_font_override("normal_font",preload("res://scripts/rebuild/character_handwriting.gd").font_for("Anne",host.preferences.values.language=="en"))
    body.focus_mode=Control.FOCUS_ALL
    body.grab_focus()
    UI.page_edges(paper,body,Rect2(20,550,580,54),english)
    var chat_marks:Dictionary={}
    var transcript:=_morning_transcript(english,chat_marks)
    var index:=preload("res://scripts/ui/mail_record_index.gd").new()
    index.mount(host,paper,body,marks,transcript,chat_marks,english,scroll_position,reading_chat,chat_position)
    var has_map:bool=host.view in host.SHOP_INTERIORS or host.view in ["world","counter","post_office_room"]
    var has_book:=can_excerpt()
    var reopen:=show_mail_records.bind(back_to_tasks)
    index.add_receipts(receipts,journey.state.journal,reopen)
    var two_actions:=has_map!=has_book
    if has_map:
        var open_map:=UI.tool_action(paper,host._tr("地图","Map"),Rect2(83,550,222 if two_actions else 124,54),func():
            host._map(index.return_to(reopen),false))
        open_map.name="MapFromMailRecords"
        var map_key:=InputEventKey.new()
        map_key.keycode=KEY_M
        open_map.shortcut=Shortcut.new()
        open_map.shortcut.events=[map_key]
    if has_book:
        var book:=UI.tool_action(paper,book_caption(),Rect2(83,550,222,54) if two_actions else Rect2(214,550,188,54),func():
            FieldBook.show_book(host,index.return_to(reopen),true))
        book.name="BookFromMailRecords"
    var task_box:=Rect2(409,550,128,54)
    if two_actions:task_box=Rect2(315,550,222,54)
    elif not has_map:task_box=Rect2(199,550,222,54)
    var tasks:=UI.tool_action(paper,host._tr("备忘","Notes"),task_box,back_to_tasks if back_to_tasks.is_valid() else show_tasks)
    tasks.name="BackToTasks"
    preload("res://scripts/ui/paper_presentation.gd").enter(paper)

func localized_error(message:String)->String:
    if message.is_empty():return ""
    if message==journey.last_error and journey.current_step().get("kind") in ["sequence","pack"]:
        return host._tr("没能保存，请再试一次。","Couldn’t save. Try again.")
    if message in ["按物件当前状态继续操作。","邮件还在邮局桌上。"] and journey.current_step().get("kind")=="sequence":
        return _task_summary()
    var statuses:Dictionary={
        "面包袋还在棋摊下。":["面包袋还在棋摊下。","The bread bag is still under the chess stall."],
        "这一步已经变化，请重新查看。":["进度已更新，请重开备忘。", "Progress changed. Reopen your notes."],
        "先到信件所指的地点，再完成这一步。":["先去信上写的地方。", "Head to the address on the letter first."],
        "还有记录尚未核对，可以在本子里查看。":["还有一条没核对，翻翻本子。", "There’s still a detail to check in your notes."],
        "先把骨头交给南星。":["先把骨头交给南星。", "Give Star South the bone first."],
        "还有一页没有看过。":["还有一页没有看过。", "There is still a page to read."],
        "先听完这段交谈。":["等他们把话说完。", "Let them finish first."],
        "请选择一个处理方向。":["这件事，你打算怎么办？", "What would you like to do?"],
        "记录还对不上，再看看信封上的信息。":["和信封对不上。", "That doesn’t match the envelope."],
        "还有物件没有装好。":["还没装完。", "Keep packing."],
        "摆放位置无效。":["这里放不下。", "It won’t fit here."],
        "物件要完整放进箱内。":["往里挪一点。", "Move it further in."],
        "内衬占了这个位置。":["避开内衬。", "Keep clear of the lining."],
        "物件重叠了，挪开一点再封装。":["别叠放。", "Keep items separate."],
        "先拿起艾琳的信。":["先拿起艾琳的信。","Pick up Irene’s letter."],
        "拆开艾琳的信。":["拆开艾琳的信。","Open Irene’s letter."],
        "按物件当前状态继续操作。":["还差一步，再看一眼手里的东西。", "Take another look at what you’re holding."],
        "邮件还在邮局桌上。":["邮件还在邮局桌上。", "The mail is still on the counter."],
        "这一份还没有完成。":["这一份还没有完成。", "This batch isn't finished yet."],
        "录音还在播放。":["录音还在播放。", "The recording is still playing."],
        "先听到贺卡里的那声怪兽吼。":["先听到贺卡里的那声怪兽吼。","Listen until the monster roars."],
        "声音没对上，再打开听一次。":["声音不对，再听一次。","Not a match. Listen again."],
        "划改位置无效。":["这行得留着。", "Keep this line."],
        "写下一句话就好。":["写一句就好。", "One line is enough."],
        "这张纸最多容纳两千字。":["这张纸最多容纳两千字。", "This sheet can hold up to 2,000 characters."],
        "先写上收件人。":["先写上收件人。", "Add a recipient first."],
        "走近声音的来源，再拿起贺卡。":["再走近一点就能拿到贺卡了。", "A little closer and you can reach the card."],
        "旅程记录暂时无法读取，原文件已保留。":["旅程记录暂时无法读取，原文件已保留。", "The original save is safe, but the journey couldn't be loaded."],
    }
    if statuses.has(message):return str(statuses[message][1 if host.preferences.values.language=="en" else 0])
    return host._tr(message,"This step couldn’t be saved or completed. Please try again.")

func open_attic()->void:
    if host.busy:return
    if host.view!="post_office_room" or not journey.state.evidence.has("attic_key"):return
    host._change_scene(_render_loft,false,"","",true)

func go_downstairs()->void:
    if host.busy or host.view!="postal_loft":return
    host._change_scene(return_from_loft)

# The loft itself is freed while the counter is being prepared. Keep the
# pending action on the campaign, which survives that frame.
func return_from_loft(open_unsigned:bool=false)->void:
    await host._post_office_room(1,false,true)
    if not is_inside_tree():return
    if persist() and open_unsigned:open_current(true)

# Direct restores have no scene passage to own the checkpoint.
func _build_loft()->void:
    _render_loft()
    persist()

func _queue_papers(paths:Array[String])->void:
    for path in paths:
        if not path.is_empty() and path!=_desk_request and not _desk_papers.has(path) and not _desk_queue.has(path):
            _desk_queue.append(path)

func _render_loft()->void:
    host._new_stage("postal_loft")
    # Reading tonight's pages gives tomorrow's envelopes a head start.
    # An immediate bedtime still uses the regular scene handoff.
    prepare_desk(int(journey.state.day))
    _queue_papers(DailyDesk.morning_art(_desk_day+1,journey))
    var loft:=preload("res://scripts/campaign/postal_loft.gd").new()
    UI.place(loft,host.stage,Rect2(0,0,1600,900));loft.configure(self)
    host._hud("postal_loft",false)
    host.sound.set_location("post_office",int(host.core.state.minute),true)

func _sleep()->void:
    if host.busy or host.view!="postal_loft" or is_instance_valid(host.modal) or not journey.can_sleep():return
    if Sharing.pending(journey.state):
        host._change_scene(func():await host._post_office_room(1,true))
        return
    host._change_scene(func():
        var rejoining:bool=journey.chapter_available(int(journey.state.day)+1)
        if not journey.sleep():
            host._show_save_problem(localized_error(journey.last_error))
            return
        if rejoining:
            resume()
            return
        host.core.state.minute=540
        host.core.state.location="post_office"
        # sleep() already saved the new day and the office location. Keep
        # the previous night as the rollback point until the next action.
        # Keep the fade opaque while the completed save and the next
        # morning's counter construction land on separate frames.
        await get_tree().process_frame
        if not is_inside_tree() or not is_instance_valid(host):return
        await host._post_office_room(0,true)
        # The envelopes have drawn. Use the existing covered frame before
        # uncovering the counter, and never wait for an unfinished decode.
        if is_inside_tree() and int(journey.state.day)==3:
            SuppliedCast.prepare_one("chenyuan_portrait"),true)

# Short invitations have their own controls and no mail step. Keep a
# separate place for each exchange, never a receipt or a choice.
func paused_exchange(key:String)->Dictionary:
    if not active():return {}
    var scope:="cards" if key=="cards" else str(int(journey.state.day))
    return journey.conversation_stop("exchange/"+key,scope)

func track_exchange(paper:Control,key:String,field:String,count:int,lines:Array=[])->int:
    if not active():return 0
    var stop:=paused_exchange(key)
    var scope:="cards" if key=="cards" else str(int(journey.state.day))
    var slot:="exchange/"+key
    var dialogue:=paper as Dialogue
    dialogue.save_passage=func(interrupted:bool)->bool:
        if not active():return true
        var mark:Dictionary={}
        if interrupted:
            mark={"token":scope,"page":int(paper.get_meta(field,0))}
            if not lines.is_empty():
                var page:=clampi(int(mark.page),0,lines.size()-1)
                mark.turn=lines[page].source_turn
                mark.part=paper.get_meta("supplied_part",lines[page].source_part)
        if mark.is_empty() and stop.is_empty():return true
        return journey.save_conversation_stop(slot,mark)
    paper.closed.connect(func():
        if not dialogue.save_passage.call(paper.get_meta("interrupted",false)):
            host._show_save_problem(localized_error(journey.last_error)))
    var index:=clampi(int(stop.get("page",0)),0,count-1)
    if stop.has("turn") and not lines.is_empty():
        var part:=maxi(0,int(stop.get("part",0)))
        var matching:=preload("res://scripts/rebuild/supplied_dialogue.gd").page_for_turn(lines,int(stop.turn),part)
        if matching>=0:
            paper.set_meta("supplied_part",part)
            return matching
    return index

func offer_tarot_return()->bool:
    if host.view!="tarot_shop" or not active() or not host.stage.has_node("TarotDeck"):return false
    if not paused_exchange("answer_book").is_empty():
        host._ask_about_answer_book()
        return true
    if not journey.state.events.tarot_damage.done:return false
    var occasion:="cards_return" if paused_exchange("cards").is_empty() else "cards"
    if journey.state.events.music_home.done and paused_exchange(occasion).is_empty():return false
    Invitation.offer(host,occasion,_take_up_cards)
    return true

func _take_up_cards()->void:
    host._open_tarot_table()

func open_chess()->void:
    if host.view!="world" or not is_instance_valid(host._street_road):return
    var visitor:Node=host._street_road.world.get_node_or_null("ChessVisitor")
    if visitor!=null:visitor.approach()

func replay_recording()->void:
    var root:Control=host._overlay()
    root.name="SavedRaeRecording"
    var sleeve:=UI.paper_leaf(root,Rect2(486,314,628,272))
    UI.paper_heading(sleeve,host._tr("Rae 的录音","Rae’s recording"),Rect2(43,29,487,46))
    var close:=UI.paper_close(sleeve,Rect2(541,25,46,46),host._dismiss_modal.bind(true))
    close.name="CloseRaeRecording"
    var recording:=StoryRecording.new()
    recording.name="StoryRecording"
    UI.place(recording,sleeve,Rect2(41,91,546,149))
    recording.configure_copy(host.sound,host.preferences.values.language,
        host._tr("吉他演奏","Guitar recording"),host._tr("Rae 留给 Anne 的一份","A copy for Anne, from Rae"))

func _process(delta:float)->void:
    if Engine.get_process_frames() % 6 == 0:
        preload("res://scripts/sharing/visits.gd").refresh(self)
    if not _desk_request.is_empty() or not _desk_queue.is_empty():
        _warm_mail()
    if not _strip_art.is_empty():
        if host.view=="title" or not active() or journey.token()!="offer:1":
            _strip_art.clear()
        elif _strip_art.get("pending",false) and (DisplayServer.get_name()=="headless" or Engine.get_frames_drawn()!=_strip_started_frame):
            SaturdayComic.warm_next(_strip_art)
    # Walking to a stop never remounts the HUD. Only reprint on crossing
    # the same arrival boundary used by interaction, not on every footstep.
    if host.view=="world" and not host.busy and not is_instance_valid(host.modal):
        if (not _slip_stop.is_empty() and at(_slip_stop)!=_slip_near) or (not _invitation_stop.is_empty() and at(_invitation_stop)!=_invitation_near):
            _refresh_task_caption()
            _round_link()
    if _paper_index<_paper_count and active() and not host.busy and host.view not in ["title","ending_still"] and Engine.get_process_frames()>_briefing_draw_until:
        if _portrait_day==1:
            if preload("res://scripts/campaign/campaign_art.gd").prepare_layer(_paper_index):_paper_index+=1
        elif _portrait_day==5:
            if preload("res://scripts/campaign/gift_photo.gd").prepare_courtyard():_paper_index+=1
        elif _portrait_day==3:
            if preload("res://scripts/puzzles/register.gd").prepare_paper():_paper_index+=1
        elif _portrait_day==4 and _paper_index==2:
            if RadioTuner.prepare_audio(_radio_bank):_paper_index+=1
        elif preload("res://scripts/campaign/desk_props.gd").prepare_one(_portrait_day,_paper_index):
            _paper_index+=1
    elif not host.busy and not _upcoming_portraits.is_empty() and active() and host.view!="title" and host.view!="ending_still" and Engine.get_process_frames()>_briefing_draw_until:
        var next_portrait:=_upcoming_portraits[0]
        if next_portrait.begins_with("cast/"):
            if preload("res://scripts/rebuild/authored_dialogue_art.gd").prepare_cast(next_portrait):_upcoming_portraits.pop_front()
        elif SuppliedCast.prepare_one(next_portrait):_upcoming_portraits.pop_front()
    elif _warm_card_ink and not host.busy and active() and host.view=="post_office_room":
        if preload("res://scripts/campaign/music_card_ink.gd").prepare_next():_warm_card_ink=false
    elif _portrait_day==2 and host.view=="postal_loft" and not host.busy and not SuppliedCast.cache.has("chenyuan_portrait") and _desk_queue.is_empty() and _desk_request.is_empty():
        # The print in the loft is already visible. Use its quiet reading
        # time, keeping a short path through bedtime for a quick return.
        SuppliedCast.prepare_one("chenyuan_portrait")
    if not is_instance_valid(music):return
    if not active() or host.view!="world" or not is_instance_valid(host.walker) or is_instance_valid(host.modal):
        music.stop()
        street_music_gain=0.0
        return
    var aim:=0.0
    var place:String=journey.step_place("sound")
    if not place.is_empty() and is_instance_valid(host._street_road):
        if host._street_road.family==FAMILIES.get(place,""):
            var distance := absf(host.walker.foot.x-_anchor(place))
            var proximity := clampf(1.0-distance/CARD_HEARING_DISTANCE,0.0,1.0)
            aim=.38*pow(proximity,1.65)
    street_music_gain=move_toward(street_music_gain,aim,delta*.62)
    if street_music_gain<.001:
        if music.playing:music.stop()
        return
    music.volume_db=linear_to_db(street_music_gain)+MUSIC_CARD_BOOST_DB
    if not music.playing:music.play()
