extends RefCounted
## Keys index the authored sorting options, never their position on screen.
## The hints describe relations among those same three unclaimed pieces.
const NAMES:={
    "theo":[["商号","Shop"],["家书","Family"],["退件","Return"]],
    "radio":[["衣物","Clothes"],["工具","Tools"],["返修","Repair"]]}
const LINES:={
    "theo":[["商号　跟家书同周，寄出港不同","Shop · same week as the family letter, other port"],
        ["家书　和退件从同一处寄来","Family · sent from the same port as the return"],
        ["退件　月初寄出，早于另外两封","Return · sent before the other two, early in the month"]],
    "radio":[["衣物　和返修件同架号，不同区","Clothes · same shelf as the repair, different wing"],
        ["工具　和返修件同区，不同架","Tools · same wing as the repair, different shelf"],
        ["返修　和衣物都放在十七号","Repair · number 17, just like the clothes"]]}
const LINK:={"theo":["c","a","b"],"radio":["eb17","wa17","wb17"]}
const BLANK:=["","",""]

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
        return ["照登记簿给两件配签，余下的一件就有着落了。","Match two items to the ledger. The last one follows."][lang]
    if id=="theo":
        if pair[2]!="b":return ["月初那封得先退回。","Only the early letter is a return."][lang]
        if pair[1]!="a":return ["退件上是北岸的戳。家书也该从那儿来。","The return bears a North Shore postmark. So should the family letter."][lang]
    if id=="radio":
        if str(pair[0]).left(1)==str(pair[2]).left(1):return ["衣物和返修件不在同一区。","The clothes and the repair are in different wings."][lang]
        if str(pair[1]).left(1)!=str(pair[2]).left(1):return ["工具和返修件该在同一区。","Tools and the repair belong to the same wing."][lang]
        if str(pair[0]).substr(1)!=str(pair[2]).substr(1):return ["衣物和返修件的架号没对上。","The shelf letters should match for clothes and the repair."][lang]
    return ""
