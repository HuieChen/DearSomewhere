extends RefCounted

# Discovery order doubles as the initial order of the slips on the lid.
const WORDS := ["Wander","Eat","Hear","Observe","Make","Exchange","Sit","Rest","Exhale"]
const DAYS := [1,1,2,2,3,3,4,4,5]
const HINTS := [
    ["读完外婆的第一封信，再去街上走走。","Walk through town after reading Grandma’s first letter."],
    ["餐车窗口旁立着三明治餐牌。换过午餐券，再翻看票根。","Try the sandwich board by the food truck window. Look at the ticket after lunch."],
    ["唱片店的唱机旁有张旧唱片。把它放到转盘上，再落针。","There’s an old sleeve by the record player. Set the disc on the platter and lower the needle."],
    ["用放大镜看看外婆盒盖上的印记。","Look closely at the mark on Grandma’s box with the lens."],
    ["邮局窗边的椅子可以坐。亲手写信、封口；也可以去唱片店压好一张自己的唱片。","Sit at the post office window to write and seal a letter, or press and shelve a record at the shop."],
    ["坐到邮局窗边，翻翻回信或漂流信。里面夹了什么能取下来？","Sit by the post office window. Is there anything tucked into a reply or a sea letter that you can lift out?"],
    ["观景台有张长椅。坐下来，在那里待一会儿。","There’s a bench at the lookout. Sit for a little while."],
    ["阁楼的枕头边露着一角纸，伸手就能取。","A corner of paper sticks out from beneath the loft pillow."],
    ["海边的浅水里有一圈涟漪。在那里停下，跟潮水一起呼吸。","Look for the shallows at the shore. Stop there and breathe with the tide."]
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
        return "Upstairs, beside the desk: Grandma’s suitcase." if english else "上楼时看看书桌右手边，那里放着外婆的手提箱。"
    var data:=read(journey)
    if data.open:return ""
    for night in range(int(journey.state.day),0,-1):
        for i in WORDS.size():
            if DAYS[i]==night and WORDS[i] not in data.words:
                return ("Suitcase · " if english else "遗物箱 · ")+HINTS[i][int(english)]
    if data.words.size()==WORDS.size():
        return "Nine strips. Compare the luggage tag with the latch." if english else "九张磁条齐了。把箱签和锁扣上的字对着看看。"
    return "Look for more strips in the days ahead." if english else "余下的磁条，要在往后几天的镇上找。"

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
