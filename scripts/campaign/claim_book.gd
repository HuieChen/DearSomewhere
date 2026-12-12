extends RefCounted
## Keys index the authored sorting options, never their position on screen.
## The hints link the three letters and, later, four parcels on the counter.
const NAMES:={
    "theo":[["商号","Shop"],["家书","Family"],["退件","Return"]],
    "radio":[["衣物","Clothes"],["工具","Tools"],["返修","Repair"],["唱片","Records"]]}
const LINES:={
    "theo":[["商号　跟家书同周，戳边横线一样多","Shop · same week and bar count as the family letter"],
        ["家书　和退件从同一处寄来","Family · sent from the same port as the return"],
        ["退件　月初寄出，比商号早一班船","Return · early this month, one boat before the shop"]],
    "radio":[["衣物　和返修件同架号，不同区","Clothes · same shelf as the repair, different wing"],
        ["工具　和衣物箱上的横封条一样多","Tools · as many tape bands as the clothes"],
        ["返修　和工具箱放在同一区","Repair · stored in the same wing as the tools"],
        ["唱片　跟工具同架号，横封条少一条","Records · same shelf as tools, one band fewer"]]}
const LINK:={"theo":["c","a","b"],"radio":["eb17","wa17","wb17","ea17"]}
# One strip runs along every lid seam. Count only the crosswise bands.
const BANDS:={"eb17":2,"wa17":2,"wb17":1,"ea17":1}
const RACK:={"eb17":"B–17","ea17":"A–17","wb17":"·–17","wa17":"·–17"}

static func complete(id:String,data:Variant)->bool:
    return data is Array and LINK.has(id) and data==LINK[id]

static func move_pair(pair:Array,target:int,item:String)->Array:
    var result:=pair.duplicate()
    var old:=result.find(item)
    if old==target:
        result[target]=""
        return result
    if old!=-1:result[old]=result[target]
    result[target]=item
    return result

static func conflict(id:String,pair:Array,lang:int)->String:
    if "" in pair:
        return ["还有没配上的取件签。","There are still loose tags."][lang]
    if id=="theo":
        if pair[2]!="b":return ["月初那封得先退回。","Only the early letter is a return."][lang]
        if pair[1]!="a":return ["退件上是北岸的戳。家书也该从那儿来。","The return bears a North Shore postmark. So should the family letter."][lang]
    if id=="radio":
        var clothes:String=pair[0]
        var tools:String=pair[1]
        var repair:String=pair[2]
        var records:String=pair[3]
        if repair.begins_with("e"):return ["Arthur 的条子上写的是西区。","Arthur’s slip says West."][lang]
        if clothes.left(1)==repair.left(1):return ["衣物和返修件不在同一区。","Clothes and repair belong in different wings."][lang]
        if tools.left(1)!=repair.left(1):return ["工具箱该跟返修件放在同一区。","The tools go in the same wing as the repair."][lang]
        if RACK[clothes]!="B–17":return ["衣物的架号该和取件条上一样。","The clothes need the shelf on Arthur’s slip."][lang]
        if BANDS[clothes]!=BANDS[tools]:return ["衣物和工具箱的横封条数没对上。","Count the tape bands on the clothes and the tools again."][lang]
        if BANDS[records]+1!=BANDS[tools]:return ["唱片箱的横封条该比工具箱少一条。","The records should have one fewer band than the tools."][lang]
    return ""
