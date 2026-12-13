extends RefCounted
## Keys index the authored sorting options, never their position on screen.
## The hints link the three letters and, later, four parcels on the counter.
const NAMES:={
    "theo":[["商号","Shop"],["家书","Family"],["退件","Return"]],
    "radio":[["衣物","Clothes"],["工具","Tools"],["返修","Repair"],["唱片","Records"]]}
const TITLE:={
    "theo":["帮 Theo 找到姑妈的信","Find the letter from Theo’s aunt"],
    "radio":["帮 Arthur 取回收音机","Find Arthur’s repaired radio"]}
# The slip gives a time or shelf. The other two observations come from
# comparing the actual cancellations or turning the parcels, not their order.
const LINES:={
    "theo":[["商号信和家书的邮戳，横线一样多","Shop and family letters have the same number of bars."],
        ["家书和退件从同一岸寄来","The family letter and return came from the same shore."],
        ["退件比商号信寄得早","The return was posted before the shop letter."]],
    "radio":[["衣物和返修件同架号，不同区","Clothes and repair share a shelf number, in different wings."],
        ["工具和衣物的横封条一样多","Tools and clothes have the same number of bands."],
        ["返修件和工具在同一区","Repair and tools are in the same wing."],
        ["唱片与工具同架号，横封条少一条","Records share the tools’ shelf number, with one fewer band."]]}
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

# Return the row to re-read, never the correct position. Compare visible
# facts only. A worn-out postmark or missing shelf letter is not evidence.
static func mismatch(id:String,pair:Array)->int:
    if "" in pair:return -1
    if id=="theo":
        if BARS[pair[0]]!=BARS[pair[1]]:return 0
        if PORTS[pair[1]]=="south":return 1
    elif id=="radio":
        var clothes:String=pair[0]
        var tools:String=pair[1]
        var repair:String=pair[2]
        var records:String=pair[3]
        if repair.begins_with("e"):return 2
        if clothes.left(1)==repair.left(1) or RACK[clothes]!="B–17":return 0
        if tools.left(1)!=repair.left(1):return 2
        if BANDS[clothes]!=BANDS[tools]:return 1
        if BANDS[records]+1!=BANDS[tools]:return 3
    return -1

const BARS:={"a":2,"b":1,"c":2}
const PORTS:={"a":"","b":"north","c":"south"}

static func conflict(id:String,pair:Array,lang:int)->String:
    if "" in pair:
        return ["还有纸签没贴。","Some tags are still loose."][lang]
    var row:=mismatch(id,pair)
    if row<0:return ""
    if id=="theo":
        if row==0:return ["再数数商号信和家书的横线。","Count the bars on the shop and family letters."][lang]
        return ["家书和退件的寄出地对得上吗？","Do the family letter and return share a shore?"][lang]
    if row==0:return ["对照取件条，核对衣物和返修件的架号与区名。","Check both wings and shelf numbers against the slip."][lang]
    if row==1:return ["再数数工具和衣物箱上的横封条。","Recount the bands on tools and clothes."][lang]
    if row==2:return ["转过箱子，核对工具、返修件和取件条上的区名。","Check the wings on tools, repair and the slip."][lang]
    return ["再比比唱片和工具箱上的横封条。","Compare the bands on records and tools."][lang]
