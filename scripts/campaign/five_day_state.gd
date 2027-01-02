extends RefCounted
## Versioned campaign beside the legacy exploration save. No global morality or
## irreversible failure: every document route remains completable.
const CATALOG = "res://data/campaign/five_days.json"
const FORMAT = "dear-somewhere-five-days"
const Photos = preload("res://scripts/campaign/grandma_photos.gd")
const MAX_BONE_QUANTITY := 9
# Only an acknowledged delivery earns a receipt. Handing over the bone alone does not.
const DELIVERY_MILESTONES := {
    "mayor:4":{"recipient":"南星","recipient_en":"Star South","item":"粉色公函","item_en":"Official letter","proof":"南星把右前爪按在了回执上。","proof_en":"Star South pressed his right forepaw onto the receipt."},
    "offer:1":{"recipient":"周晓六","recipient_en":"Saturday","item":"红色广告单","item_en":"Red flyer","proof":"晓六收下了红色广告单。","proof_en":"Saturday took the red flyer."},
    "theo:3":{"recipient":"Theo","recipient_en":"Theo","item":"生日卡","item_en":"Birthday card","proof":"Theo 收下了生日卡，想留着自己拆。","proof_en":"Theo took the birthday card to open himself."},
    "blank:2":{"recipient":"尘缘","recipient_en":"Chenyuan","item":"空白信","item_en":"Blank letter","proof":"尘缘收下了。没什么可写的时候，他们也会寄信。","proof_en":"Chenyuan took the letter. They write even when there’s nothing to say."},
    "visible:2":{"signer":"cici","recipient":"cici · 音乐交流","recipient_en":"cici · Music exchange","item":"音乐交流申请","item_en":"Music exchange application","proof":"cici 留下申请，说交流组会给 Visible 回信。","proof_en":"cici took the application. The music group will write back to Visible."},
    "rae:2":{"recipient":"Rae","recipient_en":"Rae","item":"外婆写给 Rae 的信","item_en":"Grandma’s letter to Rae","proof":"Rae 认出了外婆的字，想自己拆信。","proof_en":"Rae recognised Grandma’s handwriting and wanted to open it herself."},
    "radio:3":{"recipient":"Arthur","recipient_en":"Arthur","item":"修好的收音机","item_en":"Repaired radio","proof":"Arthur 试了试收音机。今晚下棋时有东西听了。","proof_en":"Arthur tried the radio. There’ll be music at the chess table tonight."},
    "music_home:2":{"recipient":"小浣熊","recipient_en":"Raccoon","item":"音乐贺卡","item_en":"Musical card","proof":"小浣熊听见怪兽吼，认出了朋友寄来的贺卡。","proof_en":"Raccoon heard the roar and recognised the card from their friend."}
}
const PublicRoute=preload("res://scripts/puzzles/public_route.gd")
const PERSONAL_LETTERS := ["grandmother","last_letter","somewhere"]

const Keepsakes=preload("res://scripts/campaign/heirloom_words.gd")
signal slip_earned(word:String)
signal task_marked(key: String)

# Impressions live in the transaction that earned them. Reopening an object,
# resuming a save, or retrying a failed write never earns a second mark.
func save_with_mark(key: String) -> bool:
    var day := str(int(state.day))
    var marks: Dictionary = state.get("task_marks", {})
    var today: Array = marks.get(day, [])
    if key in today:return save()
    var had_marks := state.has("task_marks")
    var previous := marks.duplicate()
    marks = marks.duplicate()
    marks[day] = today.duplicate()
    marks[day].append(key)
    state.task_marks = marks
    if save():
        task_marked.emit(key)
        return true
    if had_marks:state.task_marks = previous
    else:state.erase("task_marks")
    return false

var catalog:Dictionary = {}
var _events_by_id:Dictionary = {}
var mail_details:Dictionary = {}
const Week=preload("res://scripts/sharing/week.gd")
const Reply=preload("res://scripts/sharing/reply.gd")
var _classic_letter:Dictionary
var _sharing_route:=false
var state:Dictionary = {}:
    set(value):
        state=value
        if not _events_by_id.is_empty():_route_mail()
var path := "user://final_v2/five_days.json"
var last_error := ""
var recovered_backup := false

# Keep the unmodified story once per script. Each worker and each journey
# gets its own events, including the classic and Sharing Week variants.
static var _story_source:Dictionary=_load_story()

static func _load_story()->Dictionary:
    var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
    return parsed if parsed is Dictionary else {}

func _init()->void:
    catalog=_story_source.duplicate(true)
    for story:Dictionary in catalog.get("events",[]):
        _events_by_id[story.id]=story
        for step:Dictionary in story.steps:
            for turn:Dictionary in step.get("turns",[]):
                if turn.has("mentions_mail"):
                    mail_details[turn.mentions_mail]={"day":story.day,"turn":turn}

func heard_mail_detail(id:String)->bool:
    return state.get("heard_town_news",{}).has("mail/"+id)

func mail_small_talk(speaker:String)->String:
    for id:String in mail_details:
        var source:Dictionary=mail_details[id]
        if int(source.day)!=int(state.day) or source.turn.speaker!=speaker:continue
        if source.turn.has("small_talk") and not heard_mail_detail(id) and not state.events[id].done:return id
    return ""

func mail_turns(turns:Array,new_details:Array[String],casual_speaker:="")->Array:
    var spoken:Array=[]
    for turn:Dictionary in turns:
        if turn.has("recalls_mail") and not heard_mail_detail(turn.recalls_mail):continue
        if turn.has("mentions_mail"):
            var id:String=turn.mentions_mail
            if heard_mail_detail(id) or state.events[id].done:continue
            new_details.append(id)
        spoken.append(turn)
    if not casual_speaker.is_empty():
        var id:=mail_small_talk(casual_speaker)
        if not id.is_empty():
            var line:Array=mail_details[id].turn.small_talk
            spoken.append({"speaker":casual_speaker,"zh":line[0],"en":line[1]})
            new_details.append(id)
    return spoken

func active()->bool:return not state.is_empty()
# Rearrange only a new journey. Keep seven slots for the historic public letter.
# This runs for the worker's private copy as well as for chapter / backup loads.
func _route_mail()->void:
    var enabled:=Week.active(state)
    if _sharing_route!=enabled:
        var letter:=event("solmere")
        if _classic_letter.is_empty():_classic_letter=letter.duplicate(true)
        catalog.events.erase(letter)
        letter=_classic_letter.duplicate(true)
        _events_by_id["solmere"]=letter
        if enabled:
            letter.day=5
            letter.minute=540
            letter.after=[]
            letter.title="来自邻镇的回信"
            letter.title_en="A reply from the next town"
            event("rae").after=["maya_private","visible"]
            event("dog_gift").after=["solmere"]
        else:
            event("rae").after=["solmere"]
            event("dog_gift").after=[]
        catalog.events.insert(catalog.events.find(event("dog_gift" if enabled else "rae")),letter)
        _sharing_route=enabled
    if enabled:
        var letter_page:Dictionary=event("solmere").steps[0]
        var bundle:Dictionary=state.sharing_week.reply
        letter_page.letter_pages=bundle.get("zh",[])
        letter_page.letter_pages_en=bundle.get("en",[])

func commit_sharing(draft:Dictionary)->bool:
    if _letter_write!=null:_finish_letter(_letter_write)
    if not Week.unlocked(state) or not Week.valid(draft,int(state.day)):return false
    var original:Dictionary=state.sharing_week
    state.sharing_week=draft
    if not save():
        state.sharing_week=original
        return false
    return true

func open_sharing_reply()->bool:
    if not Week.active(state) or int(state.day)!=5:return false
    if not state.sharing_week.reply.is_empty():return true
    var draft:Dictionary=state.sharing_week.duplicate(true)
    var credits:=Week.credited(draft)
    # Opening a letter cannot stand in for the post office's missing stamp.
    if Reply._received(draft,credits).is_empty():return false
    draft.reply=Reply.compose(draft,credits)
    if draft.reply.is_empty() or not commit_sharing(draft):return false
    _route_mail()
    return true

func sharing_waiting()->bool:
    if not Week.active(state) or int(state.day)!=5 or not state.sharing_week.reply.is_empty():return false
    var w:Dictionary=state.sharing_week
    return Reply._received(w,Week.credited(w)).is_empty()

func retry_sharing_delivery()->bool:
    if not sharing_waiting():return false
    var draft:Dictionary=state.sharing_week.duplicate(true)
    if not Week.valid(draft,5):return false
    # Only an explicit request from the receipts screen may re-hand over
    # a returned parcel. Preserve its original ID, contents and sealed day.
    for day in range(1,5):
        var lot:Dictionary=draft.ledger.get(str(day),{})
        if lot.is_empty():continue
        lot.erase("returned")
        lot.delivered_at=0
        for item:Dictionary in lot.items:
            item.erase("returned")
            item.delivered_at=0
        if not Week.receive(draft,day):return false
    if Week.credited(draft).is_empty():return false
    return commit_sharing(draft)

func _first_morning()->Dictionary:
    var morning:={"format":FORMAT,"version":1,"day":1,"minute":540,"events":{},"flags":{},"evidence":{},"attic":{},"journal":[],"selected":"","finished":false,"location":"post_office","room":0}
    for event:Dictionary in catalog.events:
        morning.events[event.id]={"step":0,"done":false,"work":{},"choices":{}}
    # Preserve the v1 page indices. The first two slots belonged to a
    # counter handoff which no longer exists in a new game.
    morning.events.grandmother.step=2
    morning.events.grandmother.collected=true
    morning["private_opening"]=true
    morning["round_pockets"]=true
    Photos.restore_earned(morning)
    return morning

func new_journey(location:Dictionary={})->bool:
    var previous:=state
    var morning:=_first_morning()
    morning.sharing_week=Week.fresh()
    state=morning
    record_location(location)
    if save():return true
    state=previous
    return false

func chapter_available(day:int)->bool:
    if day<1 or day>5:return false
    if day==1 or day==int(state.get("day",0)):return true
    return _valid_chapter(day)

func _valid_chapter(day:int)->bool:
    var slots:Variant=state.get("chapter_saves",{})
    if not slots is Dictionary:return false
    var entry:Variant=slots.get(str(day))
    return entry is Dictionary and entry.has("sharing_week")==state.has("sharing_week") and entry.get("day")==day and _valid_save(entry)

func _snapshot()->Dictionary:
    var snapshot:=state.duplicate()
    snapshot.erase("chapter_saves")
    # One sheet belongs to the journey. Chapter replay must not revive erased drafts.
    snapshot.erase("private_sheet")
    return snapshot.duplicate(true)

func select_chapter(day:int)->bool:
    if not chapter_available(day):return false
    if state.is_empty():return new_journey()
    if int(state.day)==day:return true
    var previous:=state
    var slots:Dictionary=state.get("chapter_saves",{}).duplicate()
    slots[str(state.day)]=_snapshot()
    # Old saves have no earlier chapters. Day one is always reconstructible.
    state=slots[str(day)].duplicate(true) if _valid_chapter(day) else _first_morning()
    if day==1 and previous.has("sharing_week") and not state.has("sharing_week"):
        state.sharing_week=Week.fresh()
        _route_mail()
    state["chapter_saves"]=slots
    if previous.has("private_sheet"):state.private_sheet=previous.private_sheet
    else:state.erase("private_sheet")
    _restore_active_chapter()
    if save():return true
    state=previous
    return false

func event(id:String)->Dictionary:
    return _events_by_id.get(id,{})

# These are Anne’s printed notes. Resolve them from the committed choice so an
# older save and a language change describe the same journey, without rewriting it.
func journal_note(id:String,english:bool,fallback:String="")->String:
    if id=="solmere" and Week.active(state):
        return "I pinned the reading room’s reply to the board." if english else "我把邻镇阅读室的回信贴到了邮局的公开栏。"
    if id=="somewhere" and state.events.somewhere.choices.get("0",{}).get("paper_flight",false):
        return "My last sheet of paper." if english else "我的最后一张信纸。"
    var item:=event(id)
    var flags:Dictionary=state.get("flags",{})
    var line:Array=[]
    match id:
        "war_letter":
            if flags.get("war_sealed",false):
                line=["门牌换了，旧职务还在。Arthur 收到信时，封口是好的。","The number had changed, but the old job title was still there. I gave Arthur the letter unopened."]
        "dog_gift":
            match flags.get("dog_photo",""):
                "desk":line=["桌边那张寄走了。cici 留下了院子里那张。","I sent the desk photo. Cici kept the garden one."]
                "garden":line=["院子里那张寄走了。cici 留下了桌边那张。","I sent the garden photo. Cici kept the desk one."]
        "returned_mayor":
            match flags.get("mayor_reply",""):
                "ask":line=["替南星问了一句，狗也能报名吗？","I asked if dogs could sign up too."]
                "decline":line=["替南星谢过了好意，又问了问邻镇还有什么活动。","I sent Star South’s thanks and asked what else was on in the next town."]
        "cat_letter":
            match flags.get("cat_open",""):
                "naonao":
                    line=[item.memory,item.memory_en]
                    if flags.get("doubao","")=="fed":
                        line=["年糕才吃了两口，豆包就来抢饭。晚上，它连赔给年糕的鱼干都叼走了。闹闹替它写了道歉信，爪印是它自己签的。","Niangao only got two bites before Doubao helped himself. That evening he even ran off with the dried fish meant to make up for it. Naonao wrote his apology. He signed it with a paw print."]
                "outside":line=["孩子认出了年糕的爪印。信送到豆包家时，封蜡还是好好的。","The child recognised Niangao’s paw print. The seal was intact when I handed it to Doubao’s family."]
                "open":line=["我拆了年糕的信，又把它封了回去。邻居看见封口翘起来了。","I opened Niangao’s letter and sealed it again. The neighbour noticed the loose seal."]
        "maya_truth":
            match flags.get("maya_response",""):
                "listen":line=["两份稿子都摊在桌上。我跟 Maya 说：「你要是还想说，我在听。」","We had both copies open at the bookshop. I told Maya I’d listen if she wanted to say more."]
                "acknowledge":line=["我跟 Maya 说，删掉买药那句，整段话的意思都变了。","I told Maya that cutting the line about buying medicine changed what the whole passage meant."]
        "old_quarrel":
            # The route belongs to Anne. Only the words left on the page
            # decide Xanni's reaction. Older saves may have strikes alone.
            var marked:bool=flags.get("quarrel_strikes") is Array and not flags.quarrel_strikes.is_empty()
            var reply:String=flags.get("quarrel_reply","mixed" if marked else "whole")
            match reply:
                "mixed":line=["Xanni 读完，想去找闹闹聊聊。","Xanni wanted to talk to Naonao after reading the letter."]
                "warm":line=["Xanni 笑着问我，这是不是一封情书。","Xanni laughed and asked if it was a love letter."]
                "quiet":line=["Xanni 收好信，说要去找闹闹。","Xanni put away the letter and went to find Naonao."]
                _:line=["Xanni 想再为那晚的事向闹闹道个歉。","Xanni wanted to apologise again for that night."]
            var route:=str(flags.get("quarrel_route",""))
            var action:=""
            match route:
                "intact":action="I delivered the letter unopened." if english else "我把信原封不动地送去了。"
                "contact":action="Naonao said, “Go on, give it to her.”" if english else "闹闹说：「给她吧。」"
                "hold":action="I left the letter in the tray for a while." if english else "信在待处理格里搁了一阵。"
                "edit":
                    if marked:action="I resealed the letter after my edits." if english else "我把改过的信重新封好了。"
                    else:action="I resealed the letter." if english else "我把信重新封好了。"
            if not action.is_empty():return action+(" " if english else "")+str(line[int(english)])
    if not line.is_empty():return line[int(english)]
    return str(item.get("memory_en" if english else "memory",fallback))

func available(id:String)->bool:
    if state.get("town_visit",false):return false
    var item:=event(id)
    if not active() or item.is_empty() or int(item.day)>int(state.day):return false
    # A carried envelope is physical inventory. The prior delivery unlocks its story.
    for dependency:String in item.get("after",[]):
        if not state.events.get(dependency,{}).get("done",false):return false
    return true

# Keys are the next step after the committed interaction. Event starts use the
# minutes supplied in the five-day manuscript. Optional mail never moves the sun.
const STEP_MINUTES := {
    "mayor":{4:675}, "offer":{1:738}, "portfolio":{2:930}, "xanni":{1:1075},
    "cat_letter":{1:668}, "recipe":{4:990}, "tarot_damage":{1:1090,2:1150},
    "maya_fracture":{1:1125}, "old_quarrel":{5:738}, "rae":{2:1075},
    "music_home":{1:668}, "last_letter":{2:1010}, "performance":{1:1110}
}

func progress_minute()->int:
    var next_minute:=1200
    var reached:=540
    var found_pending:=false
    for item:Dictionary in catalog.events:
        if int(item.day)!=int(state.day) or item.get("optional",false):continue
        var progress:Dictionary=state.events[item.id]
        var minute:=int(item.minute)
        var stops:Dictionary=STEP_MINUTES.get(item.id,{})
        for step:int in stops:
            if int(progress.step)>=step:minute=maxi(minute,int(stops[step]))
        if progress.done or int(progress.step)>0:
            reached=maxi(reached,minute)
        if not progress.done and not found_pending:
            next_minute=minute
            found_pending=true
    return maxi(reached,next_minute)

func current_id()->String:
    if not active() or state.get("town_visit",false):return ""
    var selected:=str(state.selected)
    if available(selected) and not state.events[selected].done:return selected
    for entry:Dictionary in catalog.events:
        if int(entry.day)==int(state.day) and not entry.get("optional",false) and available(entry.id) and not state.events[entry.id].done:return entry.id
    return ""

# Read only. A street may check several doors and the music radius in one
# frame. Resolve the actual appointment without building any dialogue turns.
func _step_source(id:String)->Dictionary:
    if not available(id) or state.events[id].done:return {}
    var item:=event(id)
    var index:=int(state.events[id].step)
    if index>=item.steps.size():return {}
    if id=="maya_truth" and index==1:
        if not state.flags.get("maya_letter_permission",false):return item.steps[0]
        if not state.flags.get("maya_letter_read",false):return item.desk_reading
    if id=="anonymous" and index==3 and int(state.day)!=3:
        var visit:Dictionary=item.steps[index].duplicate()
        visit.place="tarot_shop"
        return visit
    return item.steps[index]

func step_place(kind:String="",id:String="")->String:
    var source:=_step_source(current_id() if id.is_empty() else id)
    if not kind.is_empty() and source.get("kind")!=kind:return ""
    return source.get("place","")

func _waiting_for_mail(current:Dictionary,id:String)->void:
    var reply:String=state.flags.get("mayor_reply","")
    if reply not in ["ask","decline"]:return
    if id=="cici_forward":
        var first:Dictionary=current.turns.front()
        first.zh="给我的呀？我还当是南星的回信呢。你怎么认出来的？"
        first.en="For me? I thought it was the reply for Star South. How did you know?"
        if not current.get("lines",[]).is_empty():current.lines[0]=first.zh
        return
    for turn:Dictionary in current.turns:
        if not turn.get("awaiting_mayor_reply",false):continue
        if reply=="ask":
            turn.zh="邻镇回话了吗？就那句「狗也能报名吗」。你邮袋一响，它就往门口跑。"
            turn.en="Have they written back about dogs signing up? Every time your bag jingles, he runs to the door."
        else:
            turn.zh="邻镇还有什么活动，打听到了吗？你邮袋一响，南星就往门口跑。"
            turn.en="Any word about other events in the next town? Every time your bag jingles, Star South runs to the door."

# Only the committed reply and the print that went into the parcel count.
# Older chapter saves with neither choice keep the neutral lines.
func _personalise_gift(current:Dictionary,index:int)->void:
    var first:Dictionary=current.turns.front()
    if index==0:
        match state.flags.get("mayor_reply",""):
            "ask":
                first.zh="邻镇回信了！「狗当然能报名。请问它来，要带几个人？」南星想给人家回个礼。"
                first.en="They wrote back! “Of course dogs can sign up. How many people will he be bringing?” Star South wants to send a present."
            "decline":
                first.zh="你替南星问还有什么活动，他们寄了张野餐请帖来。南星想给人家回个礼。"
                first.en="You asked what else was on. They sent Star South an invitation to a picnic! He wants to send a present back."
    else:
        match state.flags.get("dog_photo",""):
            "garden":
                first.zh="院子里那张寄走啦？那办公桌这张归我。寄件号我记在背面了。"
                first.en="You sent the garden one? Then the desk photo’s mine. I wrote the tracking number on the back."
            "desk":
                first.zh="办公桌那张寄走啦？那院子里这张归我。寄件号我记在背面了。"
                first.en="You sent the desk one? Then the garden photo’s mine. I wrote the tracking number on the back."
    current.lines[0]=first.zh

func current_step(id:String="")->Dictionary:
    if id.is_empty():id=current_id()
    var current:=_step_source(id).duplicate(true)
    if current.is_empty():return current
    var index:=int(state.events[id].step)
    if id=="maya_truth" and index==1 and (not state.flags.get("maya_letter_permission",false) or not state.flags.get("maya_letter_read",false)):return current
    if current.get("kind")=="talk" and current.has("turns"):
        preload("res://scripts/campaign/conversation_direction.gd").prepare(current,id+":"+str(index))
    if (id=="cici_forward" and index==2) or (id=="solmere" and index==1):
        _waiting_for_mail(current,id)
    if id=="dog_gift" and index in [0,4]:_personalise_gift(current,index)
    # The Wednesday exchange says “here” because the two of them are at
    # the stall. Later deliveries find Xia back at her shop. Anne knows
    # the day from her sorting notes, but may not know the stall location.
    if id=="anonymous" and index==3 and current.place=="tarot_shop":
        var question:Dictionary=current.turns[1]
        var reply:Dictionary=current.turns[2]
        question.zh="周三下午，铺蓝布的那个摊子是你的吗？"
        question.en="Is the Wednesday stall with the blue tablecloth yours?"
        reply.zh="嗯，就在社区中心。收摊前我得把牌一张张擦干净。得按顺序擦，要不下次它们该闹脾气了。"
        reply.en="Yes, at the community center. I wipe the cards before I pack up. One by one, in order, or they get cranky next time."
        current.lines[1]=question.zh
        current.lines[2]=reply.zh
    if id=="anonymous" and index==2 and state.events.anonymous.choices.has("3"):
        # No need for the cook to identify a letter Anne already delivered.
        current.turns.pop_back()
        current.lines.pop_back()
    return current

func token(id:String="")->String:
    if not active():return id+":-1"
    if id.is_empty():id=current_id()
    if id=="maya_truth" and int(state.events[id].step)==1:
        if not state.flags.get("maya_letter_permission",false):return "maya_truth:permission"
        if not state.flags.get("maya_letter_read",false):return "maya_truth:letter"
    return id+":"+str(int(state.events.get(id,{}).get("step",-1)))

func select(id:String)->bool:
    if not available(id) or state.events[id].done:return false
    var previous:=str(state.selected);state.selected=id
    if save():return true
    state.selected=previous;return false

func may_extract(expected_token:String)->bool:
    if expected_token!=token():return false
    var step:=current_step()
    if not step.has("pull_sheet"):return false
    if not step.has("when"):return true
    var choice:Dictionary=state.events[current_id()].choices.get("2",{})
    return choice.get("choice",state.flags.get(step.when.key,""))==step.when.value

# Old, signed deliveries remain intact. Only pending mail uses the new
# reading route. Keep real page turns, and discard obsolete registry work.
func _restore_irene()->void:
    var letter:Dictionary=state.events.war_letter
    if letter.done:return
    if int(letter.step)==0 and not letter.get("collected",false) and letter.work.is_empty():return
    letter.collected=true
    if int(letter.step)==0:
        letter.choices["0"]={"seen":[0]}
        letter.step=1
    if int(letter.step)==2 and state.flags.get("war_sealed",false):
        letter.step=1
        letter.choices.erase("1")
        letter.work.erase("2")
        state.evidence.erase("war_identity")
    state.flags.erase("war_sealed")
    if int(letter.step)!=1:return
    var saved:Dictionary=letter.work.get("1",{}).get("answer",{})
    for key:String in ["leaf","case_verified","case_assisted"]:saved.erase(key)
    if not saved.get("seen",[]).is_empty():saved.extracted=true

# Older saves only tracked the handoff as a conversation step. The envelope
# stays in Anne's bag even when another piece of mail is in her hand.
func _restore_entrusted_mail()->void:
    var letter:Dictionary=state.events.maya_private
    if int(letter.step)==1 and not letter.done:letter.collected=true

func _restore_mail_decisions()->void:
    # The former register was between inspecting the envelope and delivery.
    # Preserve the original delivery index and any past completed deliveries.
    var forwarded:Dictionary=state.events.cici_forward
    if not forwarded.done and int(forwarded.step)==1:
        forwarded.step=2
        forwarded.collected=true
        forwarded.work.erase("1")
        state.get("task_marks",{}).get("3",[]).erase("step:cici_forward:1")
    # Naonao opens the envelope herself. An old undecided visit needs her
    # permission first. Resume an actual read or a finished one in place.
    var cat:Dictionary=state.events.cat_letter
    if not cat.done and int(cat.step) in [1,2,3,4,5] and state.flags.get("cat_open","")!="naonao":
        var before:int=int(cat.step)
        var was_read:bool=before==4 or (before==5 and cat.choices.has("3"))
        cat.step=5 if was_read else (3 if before==3 else 1)
        for key:String in ["1","5"]:
            var visit:Dictionary=cat.work.get(key,{})
            if visit.get("bookmark",{}).get("reader","")!="Naonao":visit.erase("bookmark")
        if cat.step==1:cat.choices.erase("1")
        for key:String in ["1","2","4"]:
            if key!="1" or cat.step==1:state.get("task_marks",{}).get("2",[]).erase("step:cat_letter:"+key)
        for key:String in ["2","4"]:
            cat.work.erase(key)
            cat.choices.erase(key)
        var page:Dictionary=cat.work.get("3",{}).get("answer",{})
        page.erase("flap_open")
        page.erase("extracted")
        if cat.step>1:state.flags.cat_open="naonao"
        else:state.flags.erase("cat_open")
    for id:String in ["old_quarrel"]:
        var progress:Dictionary=state.events[id]
        var steps:Array=event(id).steps
        if progress.done or int(progress.step)<=2:continue
        var flag:String=steps[2].flag
        var decision:String=progress.choices.get("2",{}).get("choice","")
        # The committed answer wins. Old saves can have just the flag. An
        # unknown ID must never skip every gated step and go to delivery.
        var options:Array=[]
        for option:Dictionary in steps[2].options:options.append(option.id)
        if decision not in options:
            var saved:Variant=state.flags.get(flag,"")
            if saved in options:
                decision=saved
                if not progress.choices.has("2"):progress.choices["2"]={}
                progress.choices["2"].choice=decision
            else:
                if not decision.is_empty() or state.flags.has(flag) or steps[int(progress.step)].has("when"):
                    progress.step=2
                    progress.choices.erase("2")
                    state.flags.erase(flag)
                continue
        state.flags[flag]=decision
        while int(progress.step)<steps.size():
            var gate:Dictionary=steps[int(progress.step)].get("when",{})
            if gate.is_empty() or gate.value==decision:break
            progress.step=int(progress.step)+1

func collect_mail(id:String,batch:Array,location:Dictionary={})->bool:
    if not active() or id not in batch or not state.events.has(id):return false
    if state.events[id].done:return false
    var before:=state.duplicate(true)
    state.events[id].collected=true
    if available(id):state.selected=id
    if id=="war_letter" and int(state.events[id].step)==0:
        # The sender's note is already on the envelope. Taking it opens the
        # flap interaction in the same save, with no separate clue hunt.
        state.events[id].choices["0"]={"seen":[0]}
        state.events[id].step=1
    if (save() if before.events[id].get("collected",false) else save_with_mark("pickup:"+id)):return true
    state=before
    return false

# The numbers on the three envelopes are stable identities, not a queue.
# Older saves already store completed handoffs in choices under the same keys.
func unsigned_remaining()->Array[int]:
    var result:Array[int]=[]
    if current_id()!="anonymous":return result
    for index in range(1,event("anonymous").steps.size()):
        if not state.events.anonymous.choices.has(str(index)):result.append(index)
    return result

func sort_unsigned(index:int,destination:String="")->bool:
    if index not in unsigned_remaining():return false
    var progress:Dictionary=state.events.anonymous
    var first:=int(progress.step)==0
    if not first and int(progress.step)==index and destination.is_empty():return true
    var before:=state.duplicate(true)
    if first:
        progress.choices["0"]={"seen":[0],"first":index}
    progress.step=index
    if not destination.is_empty():
        var notes:Dictionary=progress.work.get(str(index),{})
        notes.hypothesis=destination
        progress.work[str(index)]=notes
    if (save_with_mark("step:anonymous:0") if first else save()):return true
    state=before
    return false

# Keep observations and receipts on their own envelopes. Only the two
# pencil entries move, in one save, without selecting a different delivery.
func exchange_unsigned_guesses(a:int,b:int)->bool:
    if a==b or current_id()!="anonymous":return false
    var remaining:=unsigned_remaining()
    if a not in remaining or b not in remaining:return false
    var progress:Dictionary=state.events.anonymous
    var first:Dictionary=progress.work.get(str(a),{})
    var second:Dictionary=progress.work.get(str(b),{})
    var left:String=first.get("hypothesis","")
    var right:String=second.get("hypothesis","")
    if left.is_empty() or right.is_empty() or left==right:return false
    var before:=state.duplicate(true)
    first.hypothesis=right
    second.hypothesis=left
    if save():return true
    state=before
    return false

func record_guess(destination:String)->bool:
    return remember(current_id(),"hypothesis",destination)

func work(id:String)->Dictionary:
    return state.events[id].work.get(str(int(state.events[id].step)),{}).duplicate(true)

# A letter can be in Anne's hand before it is her next appointment. Only
# its outside is available early. Never expose a pull-out sheet or dialogue.
func waiting_exterior(id:String)->Dictionary:
    if not active() or not state.events.has(id) or available(id):return {}
    var progress:Dictionary=state.events[id]
    if not progress.get("collected",false) or progress.done or int(progress.step)!=0:return {}
    var item:=event(id)
    if item.is_empty() or int(item.day)!=int(state.day) or item.steps.is_empty():return {}
    var first:Dictionary=item.steps[0]
    if first.kind!="inspect" or first.place!="post_office" or first.has("pull_sheet") or first.has("when") or first.has("requires"):return {}
    return first.duplicate(true)

# Only an inspected outside may be put away early. Keep the appointment
# locked (and the clock unchanged) until its authored predecessor is done.
const ROUND_EXTERIORS:=["offer","cat_letter","blank","old_quarrel"]
func checked_outside(id:String,answer:Dictionary)->bool:
    if id not in ROUND_EXTERIORS or not state.events[id].get("collected",false):return false
    # Looking at the mark with the loupe and finishing the paper repair
    # both set seen[0]. A draft with only a partial repair has no mark.
    if answer.get("seen",[]).is_empty():return false
    return validate(event(id).steps[0],answer).is_empty()

func pocket_outside(id:String,answer:Dictionary)->bool:
    if _letter_write!=null:_finish_letter(_letter_write)
    if waiting_exterior(id).is_empty() or not checked_outside(id,answer):return false
    return _store_work(id,{"answer":answer,"pocketed":true})

func _use_checked_mail()->void:
    for id in ROUND_EXTERIORS:
        var letter:Dictionary=state.events[id]
        if int(letter.step)!=0 or not available(id) or int(event(id).day)!=int(state.day):continue
        var draft:Dictionary=letter.work.get("0",{})
        if not draft.get("pocketed",false) or not checked_outside(id,draft.get("answer",{})):continue
        letter.choices["0"]=draft.answer.duplicate(true)
        letter.step=1
        var day:=str(int(state.day))
        if not state.has("task_marks"):state.task_marks={}
        if not state.task_marks.has(day):state.task_marks[day]=[]
        var stamp:="step:"+str(id)+":0"
        if stamp not in state.task_marks[day]:state.task_marks[day].append(stamp)

func remember_exterior(id:String,expected:String,answer:Dictionary)->bool:
    if waiting_exterior(id).is_empty() or token(id)!=expected:return false
    if _letter_write!=null:_finish_letter(_letter_write)
    return _store_work(id,{"answer":answer})

# Morning handoffs and visits do not belong to the selected envelope.
# In particular, writing into an uncollected letter would bypass its pickup.
func conversation_stop(slot:String,token_key:String)->Dictionary:
    var mark=state.get("conversation_stops",{}).get(slot,{})
    if mark is Dictionary and mark.get("token","")==token_key:return mark
    return {}

func save_conversation_stop(slot:String,mark:Dictionary)->bool:
    var previous:Dictionary=state.get("conversation_stops",{})
    var stops:=previous.duplicate()
    if mark.is_empty():stops.erase(slot)
    else:stops[slot]=mark
    if stops==previous:return true
    state.conversation_stops=stops
    if save():return true
    state.conversation_stops=previous
    return false

func remember(id:String,key:String,value:Variant)->bool:
    return remember_fields(id,{key:value})

# Commit related work (e.g. a board and its undo history) in one save.
func remember_fields(id:String,fields:Dictionary)->bool:
    if id=="somewhere":_letter_generation+=1
    # A direct close can happen before the delayed draft has returned.
    # Join it before changing work, never over the newer caret or words.
    if _letter_write!=null:_finish_letter(_letter_write)
    if not available(id) or state.events[id].done:return false
    return _store_work(id,fields)

func _store_work(id:String,fields:Dictionary)->bool:
    var before:=state.duplicate(true)
    var index:=str(int(state.events[id].step))
    if not state.events[id].work.has(index):state.events[id].work[index]={}
    state.events[id].work[index].merge(fields.duplicate(true),true)
    if save():return true
    state=before;return false

# Anne can still take her own sheet out of an open envelope. Only rewind
# this letter, and restore the submitted copy even if autosave never fired.
func revise_unsealed_letter() -> bool:
    if token()!="somewhere:1" or state.finished:return false
    var progress:Dictionary=state.events.somewhere
    var actions:Array=work("somewhere").get("answer",{}).get("actions",[])
    var sequence:Array=current_step().actions
    if actions.size()>2 or actions!=sequence.slice(0,actions.size()):return false
    var draft:Dictionary=progress.choices.get("0",{})
    if draft.is_empty():return false
    var before:=progress.duplicate(true)
    var writing:Dictionary=progress.work.get("0",{})
    writing.answer=draft.duplicate(true)
    progress.work["0"]=writing
    progress.work.erase("1")
    progress.choices.erase("0")
    progress.step=0
    if save():return true
    state.events.somewhere=before
    return false

func finish_rae_memory(index: int) -> bool:
    if not active() or not state.events.rae.done:
        return false
    var heard := int(state.flags.get("rae_memories_heard", 0))
    if index < heard:
        return true
    if index != heard or index >= event("rae").get("revisits", []).size():
        return false
    var previous: Dictionary = state.flags.duplicate(true)
    state.flags.rae_memories_heard = heard + 1
    if save_with_mark("memory:"+str(index)):
        return true
    state.flags = previous
    return false

func bone_given()->bool:
    return active() and (bool(state.flags.get("mayor_bone_given",false)) or int(state.events.mayor.step)>=5)

func delivery_record(completed_token:String)->Dictionary:
    if not active() or not DELIVERY_MILESTONES.has(completed_token):return {}
    var id:=completed_token.get_slice(":",0)
    var index:=int(completed_token.get_slice(":",1))
    var progress:Dictionary=state.events.get(id,{})
    # Derive from the committed answer so old saves need no format migration.
    # A bone flag alone, a wrong signer or an uncommitted step gives no check.
    if int(progress.get("step",0))<=index or not progress.get("choices",{}).has(str(index)):return {}
    var record:Dictionary=DELIVERY_MILESTONES[completed_token].duplicate(true)
    record["token"]=completed_token
    record["item"]=record.get("item",event(id).get("title","信件"))
    record["item_en"]=record.get("item_en","Letter")
    record["proof"]=record.get("proof","收件人已收下。")
    record["proof_en"]=record.get("proof_en","Received by the addressee.")
    return record

func knows_flyer()->bool:
    var flyer:Dictionary=state.events.offer
    return flyer.get("collected",false) and not flyer.done and (flyer.work.get("0",{}).get("pocketed",false) or int(flyer.step)>0)

func can_ask_about_flyer()->bool:
    if token()!="mayor:4" or not knows_flyer():return false
    var next:Dictionary=state.events.offer.work.get("1",{})
    return "咸鱼" not in next.get("heard_directions",[]) and "咸鱼" not in next.get("heard_referrals",[])

func heard_at_truck()->bool:
    if not can_ask_about_flyer():return false
    # The flyer may still be in its inspection slot. Store the answer on
    # the upcoming visit without selecting it or disturbing the bone order.
    var work_before:Dictionary=state.events.offer.work.duplicate(true)
    var visits:Dictionary=state.events.offer.work
    if not visits.has("1"):visits["1"]={}
    var directions:Array=visits["1"].get("heard_directions",[]).duplicate()
    directions.append("咸鱼")
    visits["1"].heard_directions=directions
    if save():return true
    state.events.offer.work=work_before
    return false

func bone_count()->int:
    if not active() or not state.evidence.has("bone"):
        return 0
    # Saves from the conversation-only route received exactly one bone.
    var purchase:Dictionary = state.events.mayor.choices.get("3",{})
    var received := clampi(int(purchase.get("quantity",1)),1,MAX_BONE_QUANTITY)
    return received - (1 if bone_given() else 0)

func give_bone(expected_token:String,place:String)->bool:
    if token()!=expected_token or expected_token!="mayor:4" or place!="community_center":
        return false
    if bone_given() or bone_count()<1 or not state.evidence.has("mayor_identity"):
        return false
    var before:Dictionary = state.flags.duplicate(true)
    state.flags["mayor_bone_given"] = true
    if save_with_mark("bone"):
        return true
    state.flags = before
    return false

func record_location(snapshot:Dictionary)->void:
    if snapshot.is_empty():return
    state.location=snapshot.location
    state.room=snapshot.room
    state.view=snapshot.view
    state.exploration=snapshot.exploration
    if snapshot.has("street_checkpoint"):
        state.street_checkpoint=snapshot.street_checkpoint
    else:
        state.erase("street_checkpoint")

# These are physical steps within the last event. Keep the same token,
# drafts and checkpoints in older games, including a flight already in progress.
func needs_case() -> bool:
    return token()=="somewhere:0" and not Keepsakes.read(self).open

func needs_last_page() -> bool:
    return token()=="somewhere:0" and not state.flags.get("farewell_page",false)

func submit(expected_token:String,answer:Dictionary,place:String,location_snapshot:Dictionary={})->String:
    var id:=current_id()
    if id.is_empty() or token(id)!=expected_token:return "这一步已经变化，请重新查看。"
    if expected_token=="solmere:0" and Week.active(state) and (state.sharing_week.reply.is_empty() or not answer.get("reply_read",false)):return "请先读邻镇寄来的回信。"
    if expected_token=="somewhere:0" and (needs_case() or needs_last_page()):return "还有记录尚未核对，可以在本子里查看。"
    var step:=current_step(id)
    if step.kind=="retired":return "这一步已经变化，请重新查看。"
    if step.has("pull_sheet") and not may_extract(expected_token):return "这一步已经变化，请重新查看。"
    if str(step.get("place","post_office"))!=place:return "先到信件所指的地点，再完成这一步。"
    for clue:String in step.get("requires",[]):
        if not state.evidence.has(clue):return "还有记录尚未核对，可以在本子里查看。"
    if step.get("handoff_item","")=="bone" and not bone_given():return "先把骨头交给南星。"
    if expected_token=="food_application:2" and not work(id).get("stash_recovered",false):
        return "面包袋还在棋摊下。"
    if expected_token=="returned_mayor:0":
        const ReconciliationRules = preload("res://scripts/campaign/postal_reconciliation_rules.gd")
        if not ReconciliationRules.return_discrepancy(answer).is_empty():
            return "归档签与签收记录对不上。"
    # Compare a real piece with its slip and put it in the bag on the same
    # counter. A legacy save already standing at the shelf still uses :2.
    var joint_pickup:bool=expected_token in ["theo:1","radio:1"]
    if joint_pickup:
        if not answer.has("claim_piece") or not preload("res://scripts/campaign/claim_book.gd").complete(id,answer.get("ties",[])):
            return "记录还对不上，再看看信封上的信息。"
        var mismatch:=validate(event(id).steps[2],{"choice":answer.claim_piece})
        if not mismatch.is_empty():return mismatch
    if expected_token=="war_letter:0":return "先拿起艾琳的信。"
    if expected_token=="war_letter:1" and (not state.events[id].get("collected",false) or not answer.get("extracted",false)):
        return "拆开艾琳的信。"
    var error:=validate(step,answer)
    if not error.is_empty():return error
    if expected_token=="dog_gift:2" and not gift_test(step,answer.get("positions",{})).is_empty():
        return "箱内相框还没固定好。"
    var before:=state.duplicate(true)
    # The signature and Anne's position share one verified transaction.
    # Neither the old slot nor the current location changes on failure.
    record_location(location_snapshot)
    if expected_token in ["future_self:0","maya_truth:letter"]:
        state.events[id].work.get(str(int(state.events[id].step)),{}).erase("reading_place")
    if expected_token in ["maya_truth:letter","maya_truth:permission"]:
        state.events[id].work.get(str(int(state.events[id].step)),{}).erase("bookmark")
        var flag:="maya_letter_read" if expected_token=="maya_truth:letter" else "maya_letter_permission"
        state.flags[flag]=true
        if save_with_mark("step:"+expected_token):return ""
        state=before
        return last_error
    var progress:Dictionary=state.events[id]
    # The bus-stop handoff is one action. Preserve the same witness field
    # and roll it back with the location and choice on a failed write.
    if expected_token=="blank:1":
        if not progress.work.has("1"):progress.work["1"]={}
        progress.work["1"].asked=step.speaker
    progress.choices[str(int(progress.step))]=answer.duplicate(true)
    if joint_pickup:
        # Both snapshots travel in a single disk transaction. A failed save
        # must not leave a completed register and an empty bag.
        progress.choices["2"]={"choice":answer.claim_piece}
        progress.step=2
    if expected_token=="maya_private:0":progress.collected=true
    if step.kind=="talk" and progress.work.has(str(int(progress.step))):
        progress.work[str(int(progress.step))].erase("bookmark")
    if step.kind=="talk" and answer.has("heard_mail"):
        var news:Dictionary=state.get("heard_town_news",{}).duplicate()
        for detail:String in answer.heard_mail:news["mail/"+detail]=true
        state.heard_town_news=news
    for key:String in step.get("gives",{}):
        # The private letter is read before Anne reaches Mossner. Only his
        # hand-off at the counter gives her the physical notebook.
        if key=="notebook" and expected_token=="grandmother:3":continue
        state.evidence[key]=step.gives[key]
    if expected_token=="war_letter:1":
        state.flags.erase("war_sealed")
        state.flags.war_opened=true
    if expected_token=="old_quarrel:5":
        state.flags.quarrel_reply=quarrel_reply(step,answer.get("strikes",[]))
        # The desk's mutable draft no longer owns the posted marks.
        state.flags.quarrel_strikes=answer.get("strikes",[]).duplicate()
    elif step.has("flag"):state.flags[step.flag]=answer.get("choice",answer.get("strikes",true))
    progress.step=int(progress.step)+1
    var item:=event(id)
    # Keep the photo at index 3 for existing saves and chapter snapshots.
    if expected_token=="solmere:0" and Week.active(state):
        state.sharing_week.seen.reply_read=bool(answer.get("reply_read",false))
        progress.step=6
    if expected_token=="recipe:0":progress.step=3
    if expected_token=="cici_forward:0":progress.step=2
    # Keep the two retired slots in v1 saves. Only the addressee opens it.
    if expected_token in ["cat_letter:1","cat_letter:3"]:
        state.flags.cat_open="naonao"
        progress.step=3 if expected_token=="cat_letter:1" else 5
    # A previous save that has already spent Tuesday evening upstairs
    # never receives a retroactive invitation.
    if expected_token=="cat_letter:5" and int(state.day)==2:
        state.flags.doubao="asked"
    # v1 encodes the old envelope and farewell as two extra steps. Retain
    # that slot count so old completed chapters and their backups still load.
    if expected_token=="somewhere:0":
        progress.choices["0"]["paper_flight"]=true
        progress.step=item.steps.size()
        progress.work.erase("0")
        state["flight_pending"]=true
    if id=="anonymous":
        var pending:=unsigned_remaining()
        progress.step=item.steps.size() if pending.is_empty() else pending[0]
    while int(progress.step)<item.steps.size():
        var next:Dictionary=item.steps[int(progress.step)]
        if not next.has("when") or state.flags.get(str(next.when.key),null)==next.when.value:break
        progress.step=int(progress.step)+1
    # A sheet drawn out by hand stays out when the reading surface replaces
    # the envelope. The route and the exposed sheet share one save.
    if expected_token=="old_quarrel:2" and answer.get("extracted",false):
        progress.work[str(int(progress.step))]={"answer":{"extracted":true,"flap_open":true}}
    if int(progress.step)>=item.steps.size():
        progress.done=true
        if id=="future_self":
            if not state.attic.has("3"):state.attic["3"]=[]
            if 0 not in state.attic["3"]:state.attic["3"].append(0)
        state.journal.append({"id":id,"day":state.day,"title":item.title,"text":journal_note(id,false,item.title)})
        state.selected=""
        if id=="somewhere":state.finished=true
        _use_checked_mail()
    state.minute=progress_minute()
    if (not location_snapshot.is_empty() or expected_token=="somewhere:0") and state.has("exploration"):
        state.exploration.minute=state.minute
    var earned_words:=Keepsakes.reconcile(self)
    if save_with_mark("step:"+expected_token):
        for word:String in earned_words:slip_earned.emit(word)
        return ""
    state=before
    return last_error

static func packing_rect(item: Dictionary, pos: Array) -> Rect2i:
    var size := Vector2i(item.w, item.h)
    if bool(pos[2]):
        size = Vector2i(size.y, size.x)
    return Rect2i(Vector2i(int(pos[0]), int(pos[1])), size)

static func packing_inserts(step: Dictionary) -> Array[Rect2i]:
    var inserts: Array[Rect2i] = []
    for dims: Array in step.get("packing_inserts", []):
        inserts.append(Rect2i(int(dims[0]), int(dims[1]), int(dims[2]), int(dims[3])))
    return inserts

# Keep usable positions from an in-progress box when its lining changes.
static func recover_packing(step: Dictionary, saved: Dictionary) -> Dictionary:
    var positions: Dictionary = {}
    for item: Dictionary in step.items:
        var position: Array = saved.get(item.id, [])
        if position.size() != 3:
            continue
        positions[item.id] = position if packing_error(step, item, position, positions).is_empty() else [-1, -1, bool(position[2])]
    return positions

static func packing_error(step: Dictionary, item: Dictionary, pos: Array, positions: Dictionary) -> String:
    var rect := packing_rect(item, pos)
    if not Rect2i(0, 0, int(step.columns), int(step.rows)).encloses(rect):
        return "物件要完整放进箱内。"
    for insert: Rect2i in packing_inserts(step):
        if insert.intersects(rect):
            return "内衬占了这个位置。"
    for other: Dictionary in step.items:
        if other.id == item.id:
            continue
        var placed: Array = positions.get(other.id, [])
        if placed.size() == 3 and int(placed[0]) >= 0 and rect.intersects(packing_rect(other, placed)):
            return "物件重叠了，挪开一点再封装。"
    return ""

static func _packing_side_contact(a: Rect2i, b: Rect2i) -> bool:
    return (a.end.x == b.position.x or b.end.x == a.position.x) and maxi(a.position.y, b.position.y) < mini(a.end.y, b.end.y)

static func _packing_end_contact(a: Rect2i, b: Rect2i) -> bool:
    return (a.end.y == b.position.y or b.end.y == a.position.y) and maxi(a.position.x, b.position.x) < mini(a.end.x, b.end.x)

static func _edge(a:Rect2i,b:Rect2i)->bool:
    return _packing_side_contact(a,b) or _packing_end_contact(a,b)

static func gift_test(step: Dictionary, positions: Dictionary) -> String:
    # Posting still requires every item, even when a partial trial felt firm.
    for item: Dictionary in step.items:
        var position: Array = positions.get(item.id, [])
        if position.size()!=3 or int(position[0])<0:return "unpacked"
    return gift_support(step,positions)

# The ball can also rest on a full strip of soft packing under both gifts.
# A bounding box with a notch in it is not a continuous layer.
static func _gift_padded_row(frame:Rect2i, ball:Rect2i, rope:Rect2i, pad:Rect2i)->bool:
    var pair:=frame.merge(ball)
    var lining:=rope.merge(pad)
    if pair.get_area()!=frame.get_area()+ball.get_area():return false
    if lining.get_area()!=rope.get_area()+pad.get_area():return false
    return (_packing_end_contact(pair,lining) and pair.position.x==lining.position.x and pair.size.x==lining.size.x) or \
        (_packing_side_contact(pair,lining) and pair.position.y==lining.position.y and pair.size.y==lining.size.y)

static func gift_support(step: Dictionary, positions: Dictionary) -> String:
    var layout: Dictionary = {}
    var needs_knot:=false
    for item: Dictionary in step.items:
        if item.id=="knot":needs_knot=true
        var position: Array = positions.get(item.id, [])
        if position.size()==3 and int(position[0])>=0:
            layout[item.id]=packing_rect(item,position)
    if not layout.has("frame"):return "unpacked"
    var frame: Rect2i = layout.frame
    if layout.has("bone") and (_packing_side_contact(frame, layout.bone) or _packing_end_contact(frame, layout.bone)):
        return "scrape"
    if not layout.has("toy"):return "slide"
    var ball_at_side := _packing_side_contact(frame, layout.toy)
    var ball_at_end := _packing_end_contact(frame, layout.toy)
    if not ball_at_side and not ball_at_end:
        return "slide"
    var wall_at_side := frame.position.x == 0 or frame.end.x == int(step.columns)
    var wall_at_end := frame.position.y == 0 or frame.end.y == int(step.rows)
    if not ((ball_at_side and wall_at_end) or (ball_at_end and wall_at_side)):
        return "pivot"
    if layout.has("knot") and layout.has("pad") and _gift_padded_row(frame,layout.toy,layout.knot,layout.pad):
        return ""
    # Otherwise the rope must actually brace the ball. The cushion can
    # wrap around it, but the two soft pieces must meet along an edge.
    if needs_knot and (not layout.has("knot") or not _edge(layout.toy,layout.knot)):
        return "roll"
    if layout.has("pad"):
        if not _edge(layout.toy,layout.pad):return "pad"
        if layout.has("knot") and not _edge(layout.knot,layout.pad):return "gap"
    return ""

func validate(step:Dictionary,answer:Dictionary)->String:
    if step.has("desk_work"):
        if not preload("res://scripts/campaign/postal_reconciliation_rules.gd").discrepancy(step.desk_work,answer).is_empty():
            return "记录还对不上，再看看信封上的信息。"
    if step.has("card_cue_seconds") and answer.get("card_listened")!=true:
        return "先听到贺卡里的那声怪兽吼。"
    if step.has("card_match") and answer.get("card_match")!=step.card_match:
        return "声音没对上，再打开听一次。"
    match str(step.kind):
        "read","inspect":
            var seen:Array=answer.get("seen",[]).map(func(value:Variant):return int(value))
            for i in step.get("pages",[]).size():
                if i not in seen:return "还有一页没有看过。"
        "manuscript":
            if answer.get("read_sheets",[])!=step.manuscripts:return "还有一页没有看过。"
        "purchase":
            var quantity:Variant = answer.get("quantity",0)
            if not (quantity is int or quantity is float) or quantity<1 or quantity>MAX_BONE_QUANTITY or quantity!=floorf(float(quantity)):
                return "请选择 1 到 %d 根骨头。"%MAX_BONE_QUANTITY
        "talk":
            if not answer.get("heard",false):return "先听完这段交谈。"
        "choice","sort":
            var found:=false
            for option:Dictionary in step.options:
                if str(option.id)==str(answer.get("choice","")):found=true
            if not found:return "请选择一个处理方向。"
            if step.has("correct") and str(answer.choice)!=str(step.correct):return str(step.get("retry","记录还对不上，再看看信封上的信息。"))
        "pack":
            var positions:Dictionary=answer.get("positions",{})
            for item: Dictionary in step.items:
                var pos: Array = positions.get(item.id, [])
                if pos.is_empty():return "还有物件没有装好。"
                if pos.size()!=3:return "摆放位置无效。"
                var error := packing_error(step, item, pos, positions)
                if not error.is_empty():return error
        "sequence","order":
            if answer.get("actions",[])!=step.actions:return "按物件当前状态继续操作。"
            if step.has("outbox_item") and answer.get("dispatched",false)!=true:return "邮件还在邮局桌上。"
        "listen":
            if not (step.get("can_keep",false) and answer.get("kept",false)==true):
                if float(answer.get("elapsed",0))<float(step.seconds):return "录音还在播放。"
        "strike":
            var strokes:Variant=answer.get("strikes",[])
            if not strokes is Array:return "划改位置无效。"
            if step.has("tone") and strokes.size()!=_distinct_ink(strokes).size():return "划改位置无效。"
            for index:Variant in strokes:
                if not (index is int or index is float) or float(index)!=float(int(index)) or int(index)<0 or int(index)>=step.sentences.size():return "划改位置无效。"
        "write":
            if step.get("kind")=="write" and token()!="somewhere:0":
                if str(answer.get("text","")).strip_edges().is_empty():return "写下一句话就好。"
                if str(answer.get("recipient","")).strip_edges().is_empty():return "先写上收件人。"
            if str(answer.get("text","")).length()>2000:return "这张纸最多容纳两千字。"
            if str(answer.get("address","")).length()>80:return "称呼最多八十字。"
        "sound":
            if not answer.get("found",false):return "走近声音的来源，再拿起贺卡。"
        _:
            return "未知的物件操作，进度没有改变。"
    return ""

func day_complete()->bool:
    if not active():return false
    for item:Dictionary in catalog.events:
        if int(item.day)==int(state.day) and not item.get("optional",false) and not state.events[item.id].done:return false
    return true

func attic_unlocked_day()->int:
    if not active() or not state.evidence.has("attic_key"):return 0
    return int(state.day) if day_complete() else maxi(0,int(state.day)-1)

func inspect_attic(index:int,night:int=0)->bool:
    if not active():return false
    if night==0:night=int(state.day)
    if night<1 or night>attic_unlocked_day() or index<0 or index>=catalog.nights[night-1].objects.size():return false
    var before:=state.duplicate(true);var day_key:=str(night)
    if not state.attic.has(day_key):state.attic[day_key]=[]
    var first_look:bool=index not in state.attic[day_key]
    if first_look:state.attic[day_key].append(index)
    var photo_id:String=catalog.nights[night-1].objects[index].get("photo","")
    if Photos.has(photo_id):state.evidence[photo_id]=Photos.info(photo_id).note
    if (save_with_mark("attic:%d:%d"%[night,index]) if first_look else save()):return true
    state=before;return false

func allow_archived_maya_letter()->bool:
    if not active() or int(state.events.maya_truth.step)<2:return false
    if state.flags.get("maya_letter_permission",false):return true
    state.flags.maya_letter_permission=true
    if save():return true
    state.flags.erase("maya_letter_permission")
    return false

func last_photo_available()->bool:
    return active() and int(state.day)>=5 and int(state.events.performance.step)>=1

func decide_last_photo(choice:String)->bool:
    if not last_photo_available() or choice not in ["keep","later","rae"]:return false
    if state.evidence.has("last_photo"):return choice=="keep"
    var before:=state.duplicate(true)
    state.flags.last_photo_choice=choice
    if choice=="keep":state.evidence.last_photo=Photos.info("last_photo").note
    if save():return true
    state=before;return false

func next_evening_object()->int:
    if not active() or int(state.day)>=5:return -1
    var seen:Array=state.attic.get(str(state.day),[])
    for index in catalog.nights[int(state.day)-1].objects.size():
        if index not in seen:return index
    return -1

func can_sleep()->bool:
    return active() and int(state.day)<5 and day_complete() and next_evening_object()==-1

func sleep()->bool:
    if not can_sleep() or Week.pending(state):return false
    var next_day:=int(state.day)+1
    if _valid_chapter(next_day):return select_chapter(next_day)
    var before:=state.duplicate(true)
    if not state.has("chapter_saves"):state["chapter_saves"]={}
    if Week.active(state):Week.receive(state.sharing_week,int(state.day))
    state.chapter_saves[str(state.day)]=_snapshot()
    state.day=int(state.day)+1;state.selected="";state.location="post_office";state.room=0;state["minute"]=540
    state["view"]="post_office_room"
    if state.get("exploration") is Dictionary:
        state.exploration["location"]="post_office"
        state.exploration["minute"]=540
    var earned_words:=Keepsakes.reconcile(self)
    if save():
        for word:String in earned_words:slip_earned.emit(word)
        return true
    state=before;return false

func has_save()->bool:return FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak")

func archive_before_restart()->bool:
    # Starting from the cover need not call load_journey first. In that case
    # the only readable journey may be .bak, which the next two saves rotate.
    var suffix:=".before-new-"+str(Time.get_unix_time_from_system())
    for source:String in [path,path+".bak"]:
        if not FileAccess.file_exists(source):continue
        var filename:=ProjectSettings.globalize_path(source)
        var target:=filename+suffix
        if FileAccess.file_exists(target) or DirAccess.copy_absolute(filename,target)!=OK:return false
        var digest:=FileAccess.get_sha256(filename)
        if digest.is_empty() or FileAccess.get_sha256(target)!=digest:return false
    return true

# JSON decodes even integer page numbers as floats. Validate the active
# chapter before replacing state so a bad checkpoint can fall back to .bak.
static func _index(value:Variant)->bool:
    return (value is int or value is float) and value>=0 and value<2147483648 and value==int(value)

static func _indices(values:Variant)->bool:
    if not values is Array:return false
    for value in values:
        if not _index(value):return false
    return true

static func _readable_answer(data:Variant)->bool:
    if not data is Dictionary:return false
    for key in ["seen","prepared_pages","trace_marks"]:
        if data.has(key) and not _indices(data[key]):return false
    if not data.get("actions",[]) is Array:return false
    return true

# Page cursors are optional. A damaged cursor must not roll the player
# back to yesterday's backup or erase other people’s answers.
static func _readable_stop(mark:Variant)->bool:
    if not mark is Dictionary or not mark.get("token") is String:return false
    if not mark.get("line","") is String:return false
    if not mark.get("asked",false) is bool or not mark.get("in_reply",true) is bool:return false
    for field in ["page","turn","group","fragment","part"]:
        if mark.has(field) and not _index(mark[field]):return false
    return true

func _valid_save(parsed:Variant)->bool:
    if not parsed is Dictionary or parsed.get("format")!=FORMAT or parsed.get("version")!=1:return false
    if bool(parsed.get("town_visit",false))!=path.ends_with(".town.json"):return false
    if not _index(parsed.get("day")) or parsed.day<1 or parsed.day>5:return false
    if parsed.has("sharing_week") and (parsed.get("town_visit",false) or not Week.valid(parsed.sharing_week,int(parsed.day))):return false
    if not _index(parsed.get("room",0)) or not parsed.get("finished",false) is bool:return false
    if not parsed.get("flight_pending",false) is bool:return false
    if not _index(parsed.get("intro_turn",0)) or not parsed.get("intro_seen",false) is bool:return false
    if not parsed.get("private_sheet","") is String:return false
    for key in ["task_marks","heard_town_news","briefings","exploration"]:
        if not parsed.get(key,{}) is Dictionary:return false
    for completed in parsed.get("briefings",{}).values():
        if not completed is bool:return false
    for marks in parsed.get("task_marks",{}).values():
        if not marks is Array:return false
    if not parsed.get("events") is Dictionary or not parsed.get("flags") is Dictionary or not parsed.get("evidence") is Dictionary:return false
    for item:Dictionary in catalog.events:
        var progress:Variant=parsed.events.get(item.id)
        if not progress is Dictionary or not progress.get("work") is Dictionary or not progress.get("choices") is Dictionary:return false
        if not _index(progress.get("step")) or not progress.get("done") is bool:return false
        if not progress.get("collected",false) is bool:return false
        # v1 originally had one more counter visit after the paw signature.
        var old_receipt:bool=item.id=="mayor" and ((progress.step==5 and not progress.done) or (progress.step==6 and progress.done))
        var old_photo:bool=item.id=="theo" and progress.step==4 and progress.done
        if not old_receipt and not old_photo and (progress.step>item.steps.size() or progress.done!=(int(progress.step)==item.steps.size())):return false
        if item.id=="old_quarrel" and not progress.done and progress.step>2:
            var decision:Variant=progress.choices.get("2",{})
            if not decision is Dictionary or not decision.get("choice",parsed.flags.get(item.steps[2].flag,"")) is String:return false
        for choice in progress.choices.values():
            if not _readable_answer(choice):return false
        for checkpoint in progress.work.values():
            if not checkpoint is Dictionary:return false
            if checkpoint.has("answer") and not _readable_answer(checkpoint.answer):return false
    var batch:Dictionary=parsed.events.recipe.work.get("2",{}).get("answer",{})
    if not batch.get("trial_cuts",[]) is Array:return false
    if not parsed.get("attic") is Dictionary or not parsed.get("journal") is Array:return false
    for seen in parsed.attic.values():
        if not _indices(seen):return false
    for note in parsed.journal:
        if not note is Dictionary:return false
    return true

func _restore_last_draft()->void:
    var progress:Dictionary=state.events.somewhere
    if progress.done or int(progress.step) not in [1,2]:return
    var work_page:Dictionary=progress.work.get("0",{})
    work_page.answer=progress.choices.get("0",work_page.get("answer",{})).duplicate(true)
    progress.work["0"]=work_page
    progress.step=0

# Upgrade only the loaded chapter, including backups and chapter replays.
# Never replay a delivery cue or count a bone as a signature.
func _restore_mayor_receipt()->void:
    var mail:Dictionary=state.events.mayor
    if int(mail.step)<5 or (int(mail.step)==5 and mail.done):return
    var item:=event("mayor")
    mail.work.erase("5")
    mail.choices.erase("5")
    state.get("task_marks",{}).get("1",[]).erase("step:mayor:5")
    if mail.done:
        mail.step=item.steps.size()
        return
    if mail.choices.get("4",{}).get("choice","")!="paw":
        mail.step=4
        mail.choices.erase("4")
        return
    mail.step=item.steps.size()
    mail.done=true
    state.evidence.receipt=item.steps.back().gives.receipt
    if state.selected=="mayor":state.selected=""
    if not state.journal.any(func(note:Dictionary)->bool:return note.get("id")=="mayor"):
        state.journal.append({"id":"mayor","day":item.day,"title":item.title,"text":journal_note("mayor",false,item.title)})

# Restored chapter slots may have been written before the current route,
# even when the top-level save has previously been migrated. The snapshot
# is a private deep copy. Do not touch any other suspended day.
# Both earlier drafts (three and four clauses) used different sentence IDs.
const QUARREL_INK:="concert_v2"
# In concert_v2, "what a joke" and "how could I be so stupid" alone give
# no reason for the argument. The missed night can be recognised from the
# wait, the lack of warning, the appointment or the hours spent waiting.
const QUARREL_ASIDES:=[4,12]
const QUARREL_MEETING:=[1,2,9,14]

static func _distinct_ink(marks:Array)->Dictionary:
    var hidden:={}
    for index in marks:
        if index is float or index is int:hidden[int(index)]=true
    return hidden

# A translation or a line wrap never changes the meaning of an edit.
static func quarrel_reply(step:Dictionary,marks:Array)->String:
    var hidden:=_distinct_ink(marks)
    var grievance:=false
    var grievance_cut:=false
    var meeting:=false
    var affection:=false
    for i in step.tone.size():
        if i in QUARREL_ASIDES:continue
        if step.tone[i]=="anger":
            if hidden.has(i):grievance_cut=true
            else:
                grievance=true
                if i in QUARREL_MEETING:meeting=true
        elif step.tone[i]=="warm" and not hidden.has(i):affection=true
    if not grievance:return "warm" if affection else "quiet"
    # Don't imply Xanni read a tender line or recognised the date if the
    # only words left are an isolated insult.
    if not affection:return "whole" if meeting else "quiet"
    return "mixed" if grievance_cut else "whole"

func _restore_quarrel_draft()->void:
    var mail:Dictionary=state.events.old_quarrel
    if mail.done or int(mail.step)!=5 or mail.choices.has("5"):return
    var draft:Dictionary=mail.work.get("5",{}).get("answer",{})
    if draft.is_empty():return
    var sheet:Dictionary=event("old_quarrel").steps[5]
    var current:bool=draft.get("ink_text")==QUARREL_INK
    var valid:=validate(sheet,draft).is_empty()
    if not draft.has("ink_text") and valid:
        # No earlier short draft could mark the fifth or a later clause.
        for index in draft.get("strikes",[]):
            if index>=4:current=true
    if not current or not valid:
        if draft.has("strikes"):
            draft.previous_ink=draft.strikes
            draft.strikes=[]
            draft.extracted=true
    # Undo must never reapply old sentence numbers to a different letter.
    if draft.has("ink_history"):
        var history_ok:bool=current and valid and draft.ink_history is Array
        if history_ok:
            for marks in draft.ink_history:
                if not validate(sheet,{"strikes":marks}).is_empty():
                    history_ok=false
                    break
        if not history_ok:
            draft.previous_ink_history=draft.ink_history
            draft.erase("ink_history")
    if not _index(draft.get("ink_anchor",0)):draft.erase("ink_anchor")
    draft.ink_text=QUARREL_INK

func _restore_active_chapter()->void:
    state.day=int(state.day)
    _restore_mayor_receipt()
    _restore_quarrel_draft()
    if state.events.theo.done and int(state.events.theo.step)==4:
        state.events.theo.step=event("theo").steps.size()
    # Resume a legacy unfinished letter in private with its actual cord,
    # fold and page checkpoints. Never replay a film already watched.
    if not state.get("private_opening",false):
        var personal:Dictionary=state.events.grandmother
        if not personal.done:
            personal.step=maxi(2,int(personal.step))
            personal.collected=true
            state.selected="grandmother"
        elif state.get("intro_seen",false):
            if not state.has("briefings"):state.briefings={}
            state.briefings["1"]=true
        state["private_opening"]=true
    # Older early inspections only kept the page answers. A complete
    # seal inspection can be carried forward, never a half-solved insert.
    if not state.get("round_pockets",false):
        for id in ROUND_EXTERIORS:
            var draft:Dictionary=state.events[id].work.get("0",{})
            if checked_outside(id,draft.get("answer",{})):draft.pocketed=true
        state.round_pockets=true
    _use_checked_mail()
    _restore_irene()
    var future:Dictionary=state.events.future_self
    future.erase("collected")
    # A pre-manuscript save may have seen the old counter summaries and
    # stopped on the folding step. Keep finished events and reopen only
    # that unfinished envelope at its new location.
    if int(future.step)==1 and not future.choices.get("0",{}).has("read_sheets"):
        future.step=0
        future.choices.erase("0")
        future.work.erase("0")
        future.work.erase("1")
    for record:Dictionary in catalog.events:
        var id:String=record.id
        var progress:Dictionary=state.events[id]
        progress.step=int(progress.step)
        # JSON stores numeric indices as floats. Desk and resident code use integer membership.
        var answers:Array=progress.choices.values()
        for checkpoint:Dictionary in progress.work.values():
            if checkpoint.has("bookmark") and not _readable_stop(checkpoint.bookmark):checkpoint.erase("bookmark")
            if checkpoint.has("answer"):answers.append(checkpoint.answer)
        for answer:Dictionary in answers:
            for key:String in ["seen","prepared_pages","trace_marks"]:
                if answer.has(key):answer[key]=answer[key].map(func(value:Variant):return int(value))
    # Both removed detours rejoin Xianyu before the photo. A completed
    # conversation remains completed, including when revisiting an old day.
    var recipe:Dictionary=state.events.recipe
    if int(recipe.step) in [1,2]:recipe.step=3
    for old_index:String in ["1","2"]:
        recipe.work.erase(old_index)
        recipe.choices.erase(old_index)
    state.evidence.erase("ingredients")
    if not state.get("conversation_stops",{}) is Dictionary:state.erase("conversation_stops")
    var stops:Dictionary=state.get("conversation_stops",{})
    for slot in stops.keys():
        if slot=="exchange/trial" or not _readable_stop(stops[slot]):stops.erase(slot)
    var cloth:Dictionary=state.events.blank
    cloth.choices.get("0",{}).erase("trace_marks")
    var outside:Dictionary=cloth.work.get("0",{}).get("answer",{})
    outside.erase("trace_marks")
    var visit:Dictionary=cloth.work.get("1",{})
    visit.erase("heard_referrals")
    if visit.get("hypothesis","")=="food_truck":visit.erase("hypothesis")
    _restore_last_draft()
    _restore_mail_decisions()
    _restore_entrusted_mail()
    for day:String in state.attic:state.attic[day]=state.attic[day].map(func(value:Variant):return int(value))
    Photos.restore_earned(state)
    if state.evidence.get("last_photo") in ["外婆。","Grandma."]:state.evidence.last_photo=Photos.info("last_photo").note
    # Old saves after the welcome already carried the book. Keep them,
    # including old chapter snapshots without a separate hand-off flag.
    if (int(state.day)>1 or state.get("briefings",{}).get("1",false)) and state.events.grandmother.done and not state.evidence.has("notebook"):
        state.evidence.notebook=event("grandmother").steps[3].gives.notebook
    Keepsakes.reconcile(self,true)
    state["location"]=str(state.get("location","post_office"));state["room"]=clampi(int(state.get("room",0)),0,1)
    state.minute=progress_minute()

func load_journey()->bool:
    last_error=""
    for candidate:String in [path,path+".bak"]:
        if not FileAccess.file_exists(candidate):continue
        var reader:=JSON.new()
        if reader.parse(FileAccess.get_file_as_string(candidate))!=OK:continue
        var parsed:Variant=reader.data
        if parsed is Dictionary and parsed.has("sharing_week"):
            Week.restore_receipt(parsed)
            if parsed.get("chapter_saves") is Dictionary:
                for key:String in ["4","5"]:Week.restore_receipt(parsed.chapter_saves.get(key))
        if not _valid_save(parsed):continue
        state=parsed;state["selected"]=str(state.get("selected",""));state["finished"]=bool(state.get("finished",false))
        if not state.get("chapter_saves",{}) is Dictionary:state.erase("chapter_saves")
        if not state.get("town_visit",false):_restore_active_chapter()
        recovered_backup=candidate.ends_with(".bak")
        return true
    last_error="旅程记录暂时无法读取，原文件已保留。"
    return false

class LetterWrite:
    var task:=-1
    var snapshot:Dictionary
    var message:Dictionary
    var slot:String
    var recovered:bool
    var operation:String
    var location:Dictionary
    var event_id:String
    var step_key:String
    var place:="post_office"
    var error:=""
    var saved:=false
    var finished:=false
    var observed:=false

    func write(script:Script)->void:
        if operation in ["arrival","table","stash","witness"]:
            error=script._store_checked(slot,snapshot,recovered)
            saved=error.is_empty()
            return
        var copy=script.new()
        copy.state=snapshot
        copy.path=slot
        copy.recovered_backup=recovered
        match operation:
            "draft":
                saved=copy.remember("somewhere","answer",message)
            "unsigned":
                saved=copy.sort_unsigned(message.index,message.destination)
            "sharing_reply":
                saved=copy.open_sharing_reply()
            "packing":
                saved=copy.commit_sharing(message)
            "pickup":
                saved=copy.collect_mail(event_id,message.batch,location)
            "unfold","handoff","seal","flyer","conversation","filing":
                error=copy.submit(step_key,message,place,location)
                saved=error.is_empty()
            "send":
                error=copy.submit("somewhere:0",message,"post_office")
                saved=error.is_empty()
            "land":
                copy.state.erase("flight_pending")
                saved=copy.save()
        snapshot=copy.state
        if not saved and error.is_empty():error=copy.last_error

var _letter_write:LetterWrite
var _letter_generation:=0

func landing_in_progress()->bool:
    return _letter_write!=null and _letter_write.operation=="land"

# A close, checkpoint or Send may overtake a draft. The old write must
# finish first, and only the matching generation may acknowledge it.
func _finish_letter(job:LetterWrite)->void:
    if job.finished:return
    WorkerThreadPool.wait_for_task_completion(job.task)
    job.finished=true
    if job!=_letter_write:return
    _letter_write=null
    if job.slot!=path:
        job.saved=false
        return
    last_error=job.error
    if not job.saved:return
    recovered_backup=false
    match job.operation:
        "table","stash","witness":
            # A forced close can join this job before its coroutine resumes.
            # Only advance this draft, never replace unrelated live progress.
            var progress:Dictionary=state.events[job.event_id]
            if str(int(progress.step))==job.step_key and not progress.done:
                progress.work[job.step_key]=job.snapshot.events[job.event_id].work[job.step_key]
                if job.observed:
                    state.heirloom=job.snapshot.heirloom
                    slip_earned.emit("Observe")
        "sharing_reply","packing":
            state.sharing_week=job.snapshot.sharing_week
            _route_mail()
        "draft":
            if token()=="somewhere:0":
                state.events.somewhere.work=job.snapshot.events.somewhere.work
        "unfold","handoff","seal","flyer","conversation","filing","pickup","unsigned":
            var key:="step:"+job.step_key
            if job.operation=="pickup":
                key="pickup:"+job.event_id
            var day:=str(int(state.day))
            var earned:bool=key in job.snapshot.get("task_marks",{}).get(day,[]) and not key in state.get("task_marks",{}).get(day,[])
            # A verified transaction continues the same reading session.
            # Only starting or loading a journey should reset the book's place.
            state.flags.assign(job.snapshot.flags)
            job.snapshot.flags=state.flags
            var previous_words:Array=state.get("heirloom",{}).get("words",[])
            state=job.snapshot
            if earned:task_marked.emit(key)
            for word:String in state.get("heirloom",{}).get("words",[]):
                if word not in previous_words:slip_earned.emit(word)
        "send":
            state=job.snapshot
            task_marked.emit("step:somewhere:0")
        "land":
            state.erase("flight_pending")

# Start once the room has its final location. Keep the same single-writer
# fence as drafts and direct saves, without replacing live state on completion.
func begin_arrival(location:Dictionary)->LetterWrite:
    if _letter_write!=null or not active():return null
    record_location(location)
    return _begin_snapshot("arrival")

func _begin_snapshot(operation:String,id:String="",answer:Dictionary={},observation:String="")->LetterWrite:
    var job:=LetterWrite.new()
    job.operation=operation
    job.slot=path
    job.snapshot=state.duplicate(true)
    job.recovered=recovered_backup
    if operation in ["table","stash","witness"]:
        job.event_id=id
        var progress:Dictionary=job.snapshot.events[id]
        job.step_key=str(int(progress.step))
        if not progress.work.has(job.step_key):progress.work[job.step_key]={}
        if operation in ["stash","witness"]:
            progress.work[job.step_key].merge(answer.duplicate(true),true)
        else:
            progress.work[job.step_key].answer=answer.duplicate(true)
            # A fresh lens mark and its word are a single observation. The
            # player must never see the slip before the answer is durable.
            if not observation.is_empty() and 0 in answer.get("seen",[]):
                var words:=Keepsakes.read(self)
                if "Observe" not in words.words and int(state.day)>=2:
                    Keepsakes._add(words,"Observe",observation,int(state.day))
                    job.snapshot.heirloom=words
                    job.observed=true
    _letter_write=job
    job.task=WorkerThreadPool.add_task(job.write.bind(get_script()),true,"Journey "+operation)
    return job

# Wait for a verified draft without blocking the renderer or racing an arrival.
func remember_table(tree:SceneTree,id:String,expected:String,answer:Dictionary,exterior:=false,examined:=false)->bool:
    while _letter_write!=null:
        await tree.process_frame
    if token(id)!=expected:return false
    if exterior:
        if waiting_exterior(id).is_empty():return false
    elif not available(id) or state.events[id].done:return false
    var observation:=""
    if examined and not exterior:
        match expected:
            "tarot_damage:0": observation="tarot_carton"
            "rae:0": observation="show_program"
    return await finish_arrival(tree,_begin_snapshot("table",id,answer,observation))

# Only record a witness once the envelope reaches the recipient. Like a
# counter draft this updates the current work entry, never the whole journey.
func remember_witness(tree:SceneTree,expected:String,person:String)->bool:
    while _letter_write!=null:
        await tree.process_frame
    var id:=current_id()
    if id.is_empty() or token(id)!=expected or not available(id) or state.events[id].done:return false
    return await finish_arrival(tree,_begin_snapshot("witness",id,{"asked":person}))

# The board may be a few gestures ahead of the verified slot. Keep its
# entire layout + undo history together and never let a late move clear a win.
func remember_stash(tree:SceneTree,fields:Dictionary)->bool:
    while _letter_write!=null:
        await tree.process_frame
    if token()!="food_application:2" or work("food_application").get("stash_recovered",false):return false
    return await finish_arrival(tree,_begin_snapshot("stash","food_application",fields))

# Choosing an envelope can write a full five-day slot and its backup.
# Reuse the single writer, including its close-window join and mark delivery.
func file_unsigned(tree:SceneTree,expected:String,index:int,destination:String)->bool:
    while _letter_write!=null:
        await tree.process_frame
    if token()!=expected or index not in unsigned_remaining():return false
    var job:=LetterWrite.new()
    job.operation="unsigned"
    job.step_key=expected
    job.message={"index":index,"destination":destination}
    return await _file_step(tree,job,{})

# Finish a box with the same checked write as a direct counter save.
# The desk holds its pieces still until this exact transaction settles.
func file_packing(tree:SceneTree,day:int,draft:Dictionary)->bool:
    if _letter_write!=null:_finish_letter(_letter_write)
    if not Week.unlocked(state) or int(state.day)!=day:return false
    var job:=LetterWrite.new()
    job.operation="packing"
    job.message=draft.duplicate(true)
    return await _file_step(tree,job,{})

func finish_packing()->bool:
    var job:=_letter_write
    if job==null or job.operation!="packing":return false
    _finish_letter(job)
    return job.saved

func file_sharing_reply(tree:SceneTree)->bool:
    while _letter_write!=null:
        await tree.process_frame
    if token()!="solmere:0" or not Week.unlocked(state) or int(state.day)!=5:return false
    if not state.sharing_week.reply.is_empty():return true
    if sharing_waiting():return false
    var job:=LetterWrite.new()
    job.operation="sharing_reply"
    return await _file_step(tree,job,{})

func file_pickup(tree:SceneTree,id:String,batch:Array,location:Dictionary)->bool:
    while _letter_write!=null:
        await tree.process_frame
    var job:=LetterWrite.new()
    job.operation="pickup"
    job.event_id=id
    job.step_key=token(id)
    job.message={"batch":batch.duplicate()}
    return await _file_step(tree,job,location)

# Each counter action commits together with its location.
# Use the normal validation and backup path on a detached journey.
const COUNTER_WRITES:={"grandmother:2":"unfold","grandmother:3":"filing",
    "offer:0":"flyer","returned_mayor:0":"filing",
    "blank:1":"filing",
    "future_self:0":"filing","maya_truth:letter":"filing",
    "visible:0":"filing","visible:1":"filing","music_found:0":"filing",
    "rae:0":"filing","rae:1":"filing","solmere:0":"filing",
    "cover_letter:1":"filing","cover_letter:3":"filing","performance:1":"filing",
    "mayor:4":"filing","cat_letter:3":"filing",
    "mayor:0":"filing","food_application:0":"filing","blank:0":"filing",
    "music_found:1":"filing","music_home:1":"filing","last_letter:2":"filing",
    "old_quarrel:2":"filing","old_quarrel:5":"filing","old_quarrel:6":"seal",
    "theo:1":"filing","radio:1":"filing",
    "theo:2":"filing","radio:2":"filing", # Legacy saves already at the shelf.
    "maya_private:1":"filing","solmere:6":"filing","last_letter:1":"filing",
    "portfolio:1":"filing","portfolio:2":"seal",
    "dog_gift:2":"filing","dog_gift:3":"seal"}

func file_step(tree:SceneTree,expected:String,answer:Dictionary,location:Dictionary,place:String,motion:Tween=null)->String:
    while _letter_write!=null:
        await tree.process_frame
    if token()!=expected or (not COUNTER_WRITES.has(expected) and current_step().get("kind")!="talk"):
        return "这一步已经变化，请重新查看。"
    var job:=LetterWrite.new()
    job.message=answer.duplicate(true)
    job.step_key=expected
    job.operation=COUNTER_WRITES.get(expected,"conversation")
    job.place=place
    if await _file_step(tree,job,location,motion):return ""
    return job.error if not job.error.is_empty() else "暂时无法写入旅程记录。"

func _file_step(tree:SceneTree,job:LetterWrite,location:Dictionary,motion:Tween=null)->bool:
    job.slot=path
    job.snapshot=state.duplicate(true)
    job.location=location.duplicate(true)
    job.recovered=recovered_backup
    _letter_write=job
    job.task=WorkerThreadPool.add_task(job.write.bind(get_script()),true,"Journey "+job.operation)
    # Publish progress and the next task only once the visible check ends.
    if motion and motion.is_running():await motion.finished
    return await finish_arrival(tree,job)

func finish_arrival(tree:SceneTree,job:LetterWrite)->bool:
    while not job.finished and not WorkerThreadPool.is_task_completed(job.task):
        await tree.process_frame
    _finish_letter(job)
    return job.saved

func write_last_letter(tree:SceneTree,operation:String,message:Dictionary={},checkpoint:Dictionary={})->bool:
    # A newer draft, direct save or submission supersedes any waiting draft.
    _letter_generation+=1
    var generation:=_letter_generation
    while _letter_write!=null:
        await tree.process_frame
    if operation=="draft" and generation!=_letter_generation:return false
    if operation=="land":
        if not state.get("flight_pending",false):return true
    elif token()!="somewhere:0" or needs_case() or needs_last_page():return false
    var job:=LetterWrite.new()
    job.slot=path
    job.snapshot=state.duplicate(true)
    job.snapshot.merge(checkpoint,true)
    if operation=="send":job.snapshot.erase("street_checkpoint")
    job.message=message.duplicate(true)
    job.recovered=recovered_backup
    job.operation=operation
    _letter_write=job
    job.task=WorkerThreadPool.add_task(job.write.bind(get_script()),true,"Last letter checkpoint")
    while not job.finished and not WorkerThreadPool.is_task_completed(job.task):
        await tree.process_frame
    _finish_letter(job)
    return job.saved

# Each action still writes, reads back and parses the complete
# slot. Only reuse the JSON of unchanged past chapters. The binary key also
# picks up edits inside nested arrays and on returning to an earlier day.
var _chapter_bytes:=PackedByteArray()
var _chapter_json:=""
func _past_chapters()->String:
    var slots:Variant=state.get("chapter_saves")
    if not slots is Dictionary or slots.size()<2:return ""
    if OS.get_thread_caller_id()!=OS.get_main_thread_id():return ""
    var key:=var_to_bytes(slots)
    if key.is_empty():return ""
    if _chapter_bytes!=key:
        _chapter_json=JSON.stringify(slots,"",false)
        _chapter_bytes=key
    return _chapter_json

func save()->bool:
    if _letter_write!=null:_finish_letter(_letter_write)
    if not active():return true
    last_error=_store_checked(path,state,recovered_backup,_past_chapters())
    if not last_error.is_empty():return false
    recovered_backup=false
    return true

# Main-thread and background saves use the same verified replacement. Only
# the snapshot and the captured slot cross the thread boundary.
static func _store_checked(slot:String,contents:Dictionary,keep_backup:bool,history:="")->String:
    var directory:=ProjectSettings.globalize_path(slot.get_base_dir())
    if not DirAccess.dir_exists_absolute(directory):
        var parent:=directory
        while not DirAccess.dir_exists_absolute(parent):
            if FileAccess.file_exists(parent) or parent==parent.get_base_dir():
                return "无法创建旅程记录目录。"
            parent=parent.get_base_dir()
        if DirAccess.make_dir_recursive_absolute(directory)!=OK:return "无法创建旅程记录目录。"
    var temporary:=slot+".tmp"
    var file:=FileAccess.open(temporary,FileAccess.WRITE)
    if file==null:return "暂时无法写入旅程记录。"
    # Serialize once. Check the exact bytes and parse the disk copy before
    # backing up the last valid slot. Chapter histories grow throughout the week.
    var payload:PackedByteArray
    if history.is_empty():
        payload=JSON.stringify(contents,"",false).to_utf8_buffer()
    else:
        # Photographs or a saved board can first appear after chapter_saves.
        # Preserve the same top-level key order as an ordinary full write.
        var earlier:Dictionary={}
        var later:Dictionary={}
        var part:=earlier
        for key in contents:
            if key=="chapter_saves":
                part=later
            else:
                part[key]=contents[key]
        var fields:=PackedStringArray()
        if not earlier.is_empty():fields.append(JSON.stringify(earlier,"",false).substr(1).left(-1))
        fields.append('"chapter_saves":'+history)
        if not later.is_empty():fields.append(JSON.stringify(later,"",false).substr(1).left(-1))
        payload=("{"+",".join(fields)+"}").to_utf8_buffer()
    file.store_buffer(payload)
    file.flush()
    var write_error:=file.get_error();file.close()
    var written:=FileAccess.get_file_as_bytes(temporary)
    if write_error!=OK or written!=payload or not JSON.parse_string(written.get_string_from_utf8()) is Dictionary:
        return "旅程记录未能完整写入，原文件已保留。"
    var destination:=ProjectSettings.globalize_path(slot)
    var backup:=ProjectSettings.globalize_path(slot+".bak")
    if FileAccess.file_exists(slot) and not keep_backup:
        if DirAccess.copy_absolute(destination,backup)!=OK:return "无法备份上一份旅程。"
    if DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary),destination)!=OK:
        return "无法替换旅程记录，上一份记录已保留。"
    return ""
