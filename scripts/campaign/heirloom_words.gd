extends RefCounted

# Discovery order doubles as the initial order of the slips on the lid.
const WORDS := ["Wander","Eat","Hear","Observe","Make","Exchange","Sign","Rest","Exhale"]
const DAYS := [1,1,2,2,3,3,1,4,5]
# One optional ruling on the task slip. The closed label already names
# the suitcase. Do not displace another task or spill the clue onto a new page.
const HINTS := [
    ["读完外婆的信，去镇上走走。","After Grandma’s letter, walk into town."],
    ["点餐车旁的小立牌，吃完收起票根。","Use the sandwich sign. Keep the ticket."],
    ["唱片店那张旧唱片，还能放吗？","Can you play the shop’s old record?"],
    ["拿放大镜看看箱盖上的印记。","Try the lens on the suitcase lid."],
    ["封一封信，或把自己做的唱片上架。","Seal a letter or file a record you made."],
    ["拆一封漂流信，看看海上捎来了什么。","Open a bottle of sea mail."],
    ["第一封公函上，谁留下了爪印？","Whose paw print is on the first receipt?"],
    ["阁楼的枕头底下露出了一角纸。","Paper peeks out under the loft pillow."],
    ["点浅滩，按住深呼吸，圈满松开。","At the shore, breathe. Release at a full ring."]
]
const PASSWORD := "SOMEWHERE"
# Only a completed action supplies a provenance. Old slips keep their original blank back.
const SOURCES := {
    "card_sound":["Hear","音乐贺卡里的怪兽叫声","The roar on the musical card"],
    "rae_recording":["Hear","Rae 带来的那晚的录音","Rae’s recording of the performance"],
    "sent_reply":["Exchange","替南星寄出的回函","The reply sent for Star South"],
    "opened_bottle":["Exchange","从漂流瓶里拆出的信","A letter opened at the shore"],
    "resealed":["Make","重新封好的旧信","An old letter resealed"],
    "fourth_night":["Rest","第四晚在阁楼睡下","A fourth night in the loft"],
    "walk":["Wander","镇上的邮路","The town mail route"],
    "ticket":["Eat","餐车的三明治票根","Sandwich ticket from the food truck"],
    "old_disc":["Hear","唱片店的旧录音","Old recording at the record shop"],
    "case_mark":["Observe","阁楼箱角的柠檬贴纸","Lemon sticker on the suitcase"],
    "tarot_carton":["Observe","塔罗店凹进去的箱角","Dented corner of the tarot parcel"],
    "show_program":["Observe","手记与周四的节目单","The notebook and Thursday’s program"],
    "sealed_letter":["Make","在邮局封好的信","Letter sealed at the post office"],
    "pressed_record":["Make","在唱片店压制的唱片","Record pressed at the shop"],
    "sea_scrap":["Exchange","海上来信里取下的纸片","Paper scrap from a sea letter"],
    "reply_scrap":["Exchange","居民回信里夹着的纸片","Paper scrap tucked into a reply"],
    "paw_print":["Sign","南星的爪印回执","Star South’s signed receipt"],
    "pillow":["Rest","阁楼枕下的纸条","Slip from under the loft pillow"],
    "tide":["Exhale","海岸浅滩的潮水","Tide in the coastal shallows"]
}

static func back_of(data:Dictionary,word:String,english:bool)->PackedStringArray:
    var notes:Variant=data.get("origins",{})
    var entry:Variant=notes.get(word) if notes is Dictionary else null
    if entry is Dictionary:
        var id:Variant=entry.get("source")
        var day:Variant=entry.get("day")
        if id is String and SOURCES.has(id) and SOURCES[id][0]==word and (day is int or day is float) and day==int(day) and day>=1 and day<=5:
            return PackedStringArray([("Day %d" if english else "第 %d 天")%int(day),SOURCES[id][2 if english else 1]])
    return PackedStringArray(["","No mark on the back" if english else "背面没有留下印记"])

# Start with today's outing. Missed strips are still available on later days.
static func trail(journey, english:bool)->String:
    if not journey.state.evidence.has("attic_key") and not collected(journey):return ""
    if not collected(journey):
        return "Grandma’s suitcase is by the loft desk." if english else "上楼时看看书桌右手边，那里放着外婆的手提箱。"
    var data:=read(journey)
    if data.open:return ""
    for night in range(int(journey.state.day),0,-1):
        for i in WORDS.size():
            if DAYS[i]==night and WORDS[i] not in data.words:
                return HINTS[i][int(english)]
    if data.words.size()==WORDS.size():
        return "Nine slips. Compare the tag and latch." if english else "九张磁条齐了。把箱签和锁扣上的字对着看看。"
    return "More slips will turn up in a few days." if english else "余下的磁条，要在往后几天的镇上找。"

static func collected(journey) -> bool:
    var saved:Variant = journey.state.get("heirloom",{})
    return saved is Dictionary and (saved.get("collected",false) or saved.get("open",false) or saved.get("disc",false))

static func read(journey) -> Dictionary:
    var raw:Variant=journey.state.get("heirloom",{})
    var data:Dictionary=raw.duplicate(true) if raw is Dictionary else {}
    # v1 slips keep their slot, order, and any unlocked suitcase.
    for field in ["words","order"]:
        if data.get(field) is Array:
            for i in data[field].size():
                if data[field][i] =="Sit":data[field][i]="Sign"
    var earned:Array=[]
    for word in data.get("words",[]) if data.get("words") is Array else []:
        if word in WORDS and word not in earned:earned.append(word)
    var order:Array=[]
    for word in data.get("order",[]) if data.get("order") is Array else []:
        if word in earned and word not in order:order.append(word)
    for word in earned:
        if word not in order:order.append(word)
    data.words=earned
    data.order=order
    data.open=bool(data.get("open",false)) and earned.size()==WORDS.size()
    data.disc=bool(data.get("disc",false)) and data.open
    return data

static func write(journey, data:Dictionary) -> bool:
    var previous:Variant=journey.state.get("heirloom")
    journey.state.heirloom=data
    if journey.save():return true
    if previous==null:journey.state.erase("heirloom")
    else:journey.state.heirloom=previous
    return false

# Add only proven actions to the active chapter. Bookmarks, picking up a
# recording without hearing it and opening a shop are not completed acts.
static func _add(data:Dictionary,word:String,source:String,day:int)->void:
    if word=="Eat":data.erase("lunch_waiting")
    data.words.append(word)
    data.order.append(word)
    if SOURCES.has(source) and SOURCES[source][0]==word:
        if not data.get("origins") is Dictionary:data.origins={}
        data.origins[word]={"source":source,"day":day}

static func _answer(state:Dictionary,id:String,index:int)->Dictionary:
    var record:Dictionary=state.events.get(id,{})
    if int(record.get("step",0))<=index:return {}
    var answer:Variant=record.get("choices",{}).get(str(index))
    return answer if answer is Dictionary else {}

static func reconcile(journey)->Array[String]:
    var state:Dictionary=journey.state
    var day:=int(state.day)
    var data:=read(journey)
    var added:Array[String]=[]
    var acts:Dictionary={}
    if "Sign" not in data.words and _answer(state,"mayor",4).get("choice")=="paw":
        acts.paw_print=1
    if "Hear" not in data.words:
        if _answer(state,"music_found",0).get("card_listened")==true:acts.card_sound=1
        elif day==5 and _answer(state,"music_home",1).get("card_listened")==true:acts.card_sound=5
        elif day==5 and float(_answer(state,"performance",1).get("elapsed",0))>=12:acts.rae_recording=5
    if day>=2 and "Observe" not in data.words:
        if 0 in _answer(state,"tarot_damage",0).get("seen",[]):acts.tarot_carton=2
        elif day>=4 and 0 in _answer(state,"rae",0).get("seen",[]):acts.show_program=4
    if day>=2 and "Exchange" not in data.words and _answer(state,"returned_mayor",3).get("dispatched")==true:
        acts.sent_reply=2
    if day>=4 and "Make" not in data.words:
        var seal:Array=_answer(state,"old_quarrel",6).get("actions",[])
        if "放回原信封" in seal and ("合上封舌" in seal or "封好折口" in seal):acts.resealed=4
        elif _answer(state,"maya_private",1).get("dispatched")==true:acts.sealed_letter=4
        elif day==5 and _answer(state,"cover_letter",3).get("dispatched")==true:acts.sealed_letter=5
    if day==5 and "Rest" not in data.words and state.get("chapter_saves",{}).has("4") and 1 in state.get("attic",{}).get("4",[]):
        acts.fourth_night=4
    for source:String in acts:
        var word:String=SOURCES[source][0]
        _add(data,word,source,acts[source])
        added.append(word)
    if not added.is_empty():state.heirloom=data
    return added

static func earn(controller, word:String, source:String="") -> bool:
    if not controller.active() or word not in WORDS:return false
    var j=controller.journey
    var data:=read(j)
    if word in data.words:return true
    # The studio and correspondence are available before their suggested day.
    # A real seal, pressing or enclosure can be a one-off, so never discard it.
    var made_early:bool=word in ["Make","Exchange"] and SOURCES.has(source) and SOURCES[source][0]==word
    if not made_early and int(j.state.day)<DAYS[WORDS.find(word)]:return false
    _add(data,word,source,int(j.state.day))
    if not write(j,data):
        controller.host._show_save_problem(controller.localized_error(j.last_error))
        return false
    controller.host._clear_save_problem()
    arrived(controller,word)
    return true

static func arrived(controller,word:String)->void:
    controller.host.sound.play("paper",-5.0)
    controller._refresh_task_caption()
    var waiting:Array=controller.get_meta("arriving_word_slips",[])
    waiting.append(word)
    controller.set_meta("arriving_word_slips",waiting)

static func move(journey, source:int, target:int) -> bool:
    var data:=read(journey)
    if data.open or source<0 or target<0 or source>=data.order.size() or target>=data.order.size():return false
    var word:String=data.order.pop_at(source)
    data.order.insert(target,word)
    return write(journey,data)

static func initials(data:Dictionary) -> String:
    var letters:=""
    for word:String in data.order:letters+=word.left(1)
    return letters

static func unlock(journey) -> bool:
    var data:=read(journey)
    if int(journey.state.day)<5 or data.words.size()!=9 or initials(data)!=PASSWORD:return false
    data.open=true
    return write(journey,data)
