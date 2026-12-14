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
    "theo":[["商号信和家书的邮戳，横线一样多","Shop and family postmarks have equal bar counts."],
        ["家书和退件从同一岸寄来","Family and return came from the same shore."],
        ["退件比商号信寄得早","The return was posted before the shop letter."]],
    "radio":[["东区　B–17　两道封带","East · B–17 · two bands"],
        ["西区　A–17　两道封带","West · A–17 · two bands"],
        ["西区　B–17　一道封带","West · B–17 · one band"],
        ["东区　A–17　一道封带","East · A–17 · one band"]]}
const LINK:={"theo":["c","a","b"],"radio":["eb17","wa17","wb17","ea17"]}
# One strip runs along every lid seam. Count only the crosswise bands.
const BANDS:={"eb17":2,"wa17":2,"wb17":1,"ea17":1}
const RACK:={"eb17":"B–17","ea17":"A–17","wb17":"·–17","wa17":"·–17"}

static func complete(id:String,data:Variant)->bool:
    if not data is Array or not LINK.has(id) or data.size()!=LINK[id].size():return false
    if id!="radio":return data==LINK[id]
    # Only the requested parcel has to leave the shelf. A player may still
    # cross-check the others. Never invent tags for the untouched boxes.
    return data[2]==LINK.radio[2] and mismatch(id,data)<0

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
    if id=="radio":
        for row in [2,1,0,3]:
            if pair[row]!="" and pair[row]!=LINK.radio[row]:return row
        return -1
    if "" in pair:return -1
    if id=="theo":
        if BARS[pair[0]]!=BARS[pair[1]]:return 0
        if PORTS[pair[1]]=="south":return 1
    return -1

const BARS:={"a":2,"b":1,"c":2}
const PORTS:={"a":"","b":"north","c":"south"}

static func conflict(id:String,pair:Array,lang:int)->String:
    if id=="radio":
        var bad:=mismatch(id,pair)
        if bad<0:
            return "" if complete(id,pair) else ["先对照取件条，找出返修件。","Match the repair to Arthur’s slip."][lang]
        var parcel:String=pair[bad]
        var tag:String=NAMES.radio[bad][lang]
        if parcel.left(1)!=str(LINK.radio[bad]).left(1):
            return ["「%s」区名不符，转箱看侧签。","%s: check the wing on the side."][lang]%tag
        return ["「%s」封带数不符。","%s: count the bands across the lid."][lang]%tag
    if "" in pair:
        return ["还有纸签没贴。","Some tags are still loose."][lang]
    var row:=mismatch(id,pair)
    if row<0:return ""
    if id=="theo":
        if row==0:return ["再数数商号信和家书的横线。","Count the bars on the shop and family letters."][lang]
        return ["家书和退件的寄出地对得上吗？","Do the family letter and return share a shore?"][lang]
    return ""
