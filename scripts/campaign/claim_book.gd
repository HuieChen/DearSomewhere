extends RefCounted
## Stock numbers survive a shuffled counter. The IDs in old saves stay valid.
const TITLE:={
    "theo":["留局邮件签收单","Held mail · Receipt log"],
    "radio":["西区 B 架 · 17 号周转箱","West B · Collection crate 17"]}
const HEAD:={
    "theo":[["件号","No."],["寄出","Posted"],["寄局","Origin"],["收件人","Addressee"],["外封","Cover"],["签收","Release"]],
    "radio":[["运单","Waybill"],["到局","Arrival"],["交寄单位","Sender"],["品名","Contents"],["经手","Clerk"]]}
const WIDTH:={"theo":[74,117,131,121,86,112],"radio":[94,115,194,157,70]}
# Each column is printed separately. Dates and handwriting stay legible even
# where two records have virtually the same addressee and paper colour.
const CELLS:={
    "theo":[
        [["6138","6138"],["上周一","Last Mon"],["北岸","North Shore"],["Theo","Theo"],["浅黄","Yellow"],["本人签收","Signed"]],
        [["6156","6156"],["上周三","Last Wed"],["南港","S. Harbour"],["Théo 商店","Théo Shop"],["浅黄","Yellow"],["待领","Held"]],
        [["6165","6165"],["上周四","Last Thu"],["北岸","North Shore"],["Theo","Theo"],["浅黄","Yellow"],["待领","Held"]],
        [["6172","6172"],["本周一","This Mon"],["北岸","North Shore"],["Theo","Theo"],["灰","Grey"],["待退回","Return"]]],
    "radio":[
        [["3914","3914"],["09:15","09:15"],["海边裁缝铺","Tailor"],["外套","Coat"],["M.","M."]],
        [["3941","3941"],["10:20","10:20"],["北岸电器维修","Radio repair"],["收音机","Radio"],["M.","M."]],
        [["4012","4012"],["11:05","11:05"],["港口五金行","Hardware"],["工具","Tools"],["M.","M."]]]}
const TICKETS:={"a":"6165","b":"6172","c":"6156","wb17":"3941","wa17":"4012","eb17":"3914"}
const RETURNED:={"a":2,"b":3,"c":1,"wb17":1,"wa17":2,"eb17":0}
const ADDRESS:={"wb17":"Arthur","wa17":"Mossner","eb17":"Xanni"}
const NOTES:={
    "theo":[["这封已由本人签收。换一行，或再点本行取消。","Signed for. Switch rows or tap again to clear."],["这封是寄给商店的。","Addressed to the shop."],["",""],["这封要退回。","Marked for return."]],
    "radio":[["这是裁缝铺寄来的外套。","That’s a coat from the tailor."],["",""],["这是五金行寄来的工具。","Those are tools from the hardware shop."]]}
# The common inspection desk uses these strings for the glass and accessible names.
static var LINES:Dictionary=_lines()

static func _lines()->Dictionary:
    var table:={"theo":[],"radio":[]}
    for id:String in CELLS:
        for row:Array in CELLS[id]:
            var bilingual:=[]
            for lang in 2:
                var columns:=PackedStringArray()
                for col:Array in row:columns.append(col[lang])
                bilingual.append("  ".join(columns))
            table[id].append(bilingual)
    return table

# Both shelf ledgers are single sheets. On old saves a struck row could
# still be selected. Do not ask the player to fetch a number they ruled out.
static func marked_row(id:String,work:Dictionary)->int:
    var number:=str(work.get("receipt",""))
    var ruled_out:Variant=work.get("pencil_rows",{}).get("0",[])
    for i in CELLS[id].size():
        if CELLS[id][i][0][0]!=number:continue
        if ruled_out is Array:
            for index:Variant in ruled_out:
                if (index is int or index is float) and index==i:return -1
        return i
    return -1

static func complete(id:String,data:Variant)->bool:
    if not data is Array:return false
    if id=="theo":return data==["6165","a"] or data==["c","a","b"]
    if id=="radio":return data==["3941","wb17"] or data==["eb17","wa17","wb17","ea17"]
    return false
