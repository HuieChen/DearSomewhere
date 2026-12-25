extends RefCounted

# Discovery order doubles as the initial order of the slips on the lid.
const WORDS := ["Wander","Eat","Hear","Observe","Make","Exchange","Sit","Rest","Exhale"]
const DAYS := [1,1,2,2,3,3,4,4,5]
# One optional ruling on the task slip. The closed label already names
# the suitcase. Do not displace another task or spill the clue onto a new page.
const HINTS := [
    ["读完外婆的信，去镇上走走。","After Grandma’s letter, walk into town."],
    ["餐车的三明治票根上有什么？","Look at the food truck’s sandwich ticket."],
    ["唱片店那张旧唱片，还能放吗？","Can you play the shop’s old record?"],
    ["拿放大镜看看箱盖上的印记。","Try the lens on the suitcase lid."],
    ["封一封信，或把自己做的唱片上架。","Seal a letter or file a record you made."],
    ["回信和漂流信里，夹了什么能取下来？","What’s tucked into replies or sea mail?"],
    ["去观景台的长椅上坐坐。","Try the bench at the lookout."],
    ["阁楼的枕头底下露出了一角纸。","Paper peeks out under the loft pillow."],
    ["在浅滩上，跟着潮水的起落呼吸。","Breathe with the tide in the shallows."]
]
const PASSWORD := "SOMEWHERE"
# Only a completed action supplies a provenance. Old slips keep their original blank back.
const SOURCES := {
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
    "bench":["Sit","观景台的长椅","Bench at the lookout"],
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

static func earn(controller, word:String, source:String="") -> bool:
    if not controller.active() or word not in WORDS:return false
    var j=controller.journey
    var data:=read(j)
    if word in data.words:return true
    if int(j.state.day)<DAYS[WORDS.find(word)]:return false
    if word=="Eat":data.erase("lunch_waiting")
    data.words.append(word)
    data.order.append(word)
    if SOURCES.has(source) and SOURCES[source][0]==word:
        if not data.get("origins") is Dictionary:data.origins={}
        data.origins[word]={"source":source,"day":int(j.state.day)}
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
