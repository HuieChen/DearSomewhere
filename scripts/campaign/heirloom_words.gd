extends RefCounted

# Discovery order doubles as the initial order of the slips on the lid.
const WORDS := ["Wander","Eat","Hear","Observe","Make","Exchange","Sit","Rest","Exhale"]
const DAYS := [1,1,2,2,3,3,4,4,5]
const HINTS := [
    ["读完外婆的第一封信，再去街上走走。","Walk through town after reading Grandma’s first letter."],
    ["去餐车，买一份三明治。","Buy a sandwich from the cook at the food truck."],
    ["去唱片店，听一听旧录音。","Listen to the old recording at the record shop."],
    ["用放大镜看看外婆盒盖上的印记。","Look closely at the mark on Grandma’s box with the lens."],
    ["封好亲手做的信，或把自己的唱片压好上架。","Seal a letter you made, or press and shelve your own record."],
    ["在邮局取出回信或漂流信夹着的纸片。","Keep an enclosure from a reply or a sea letter at the post office."],
    ["在观景台坐一会儿。","Take a seat at the lookout."],
    ["第四晚回到床边，摸摸枕头下面。","Turn in on the fourth night. Feel beneath the pillow."],
    ["去海边，随潮水呼一口气。","Go to the shore and breathe out with the tide."]
]
const PASSWORD := "SOMEWHERE"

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

static func earn(controller, word:String) -> bool:
    if not controller.active() or word not in WORDS:return false
    var j=controller.journey
    var data:=read(j)
    if word in data.words:return true
    if int(j.state.day)<DAYS[WORDS.find(word)]:return false
    if word=="Eat":data.erase("lunch_waiting")
    data.words.append(word)
    data.order.append(word)
    if not write(j,data):
        controller.host._show_save_problem(controller.localized_error(j.last_error))
        return false
    controller.host._clear_save_problem()
    arrived(controller,word)
    return true

static func arrived(controller,word:String)->void:
    controller.host.sound.play("paper",-5.0)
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
    if data.words.size()!=9 or initials(data)!=PASSWORD:return false
    data.open=true
    return write(journey,data)
