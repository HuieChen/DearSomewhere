extends "res://scripts/puzzles/leaf.gd"
## Only compare the two marks on the outside. Arthur confirms in person.
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const CLUES=["number","title"]
const ROWS=["current","old","vacant"]
const CHANGES={
    "c13_0180":["门牌换过了。信封上这个旧职务，是您以前用过的吗？","The street was renumbered. Is that your old job title on the envelope?"],
    "c13_0181":["是我的。封口还好好的。\n你先坐，我看看。","It is. Still sealed, too.\nHave a seat while I read it."],
    "c13_0183":["寄信的是艾琳？","Is that from Irene?"],
    "c13_0185":["你们怎么认识的？","How did you meet?"],
    "c13_0187":["她知道是母亲让她先走的吗？","Did she know her mother wanted her to go ahead?"],
    "c13_0188":["她怪了我好多年。\n成年以后知道了真相，才开始写信。","She blamed me for years.\nShe only started writing when she learned the truth as an adult."],
    "c13_0191":["隔了这么久，她还记得。","After all this time, she still remembers."]
}
const NOTE=["旧址已经停用。旧职务和换号前的门牌都指向树下棋摊。","The address has expired. The former title and old street number both point to the chess stall."]
static func untouched(a:Dictionary)->bool:
    return not a.get("flap_open",false) and not a.get("extracted",false) and a.get("seen",[]).is_empty()
static func proven(a:Dictionary)->bool:
    var marks:Dictionary=a.get("leaf",{})
    return untouched(a) and a.get("case_verified",false) and marks.get("number",false) and marks.get("title",false) and marks.get("match","")=="old"

func _ready()->void:
    Mail.place(self,"war_closed",Rect2(24,12,543,311))

func paint()->void:
    sheet(Rect2(40,349,505,228),Color("faf0d5"))
    ink(Rect2(57,356,470,44),tr2("信封抄录    /    艾琳寄","Cover details   /   From Irene"),24)
    var records:=[[tr2("门牌已划去","Number crossed out"),tr2("旧职务仍在","Former job title")],
        [tr2("现行门牌","Current number"),tr2("旧职务","Former title")],
        [tr2("换号前门牌","Old number"),tr2("旧职务","Former title")],
        [tr2("换号前门牌","Old number"),tr2("无职务记录","No title on file")]]
    for i in 2:
        var mark:=Rect2(58,408+i*76,468,62)
        draw_line(mark.position,mark.position+Vector2(mark.size.x,0),Color("aa956e"),1.4)
        ink(mark,records[0][i],28)
        if d.get(CLUES[i],false):
            draw_circle(mark.position+Vector2(34,31),14,Color("823725"),false,3,true)
        hot(CLUES[i],mark)
    sheet(Rect2(606,32,773,548),Color("90553d"))
    for offset in [6,3,0]:sheet(Rect2(617+offset,42+offset,736,517),Color("f6e9c8"))
    for y in range(80,550,64):
        draw_circle(Vector2(646,y),7,Color("633d29"))
        draw_line(Vector2(603,y-2),Vector2(646,y-2),Color("b29162"),7,true)
    ink(Rect2(677,58,650,66),tr2("旧址转递   /   交叉索引","Forwarding   /   Cross index"),31)
    var locations:=[tr2("书店","Bookshop"),tr2("树下棋摊","Chess stall"),tr2("集市","Market")]
    for i in 3:
        var line:=Rect2(673,149+123*i,659,122)
        draw_line(line.position,line.position+Vector2(659,0),Color("a48864"),2)
        ink(Rect2(line.position,Vector2(188,122)),locations[i],27,Color("7a3021"))
        for j in 2:
            var cell:=Rect2(line.position+Vector2(191+j*232,0),Vector2(232,122))
            draw_line(cell.position,cell.position+Vector2(0,122),Color("b69d78"),1.4)
            if d.get(CLUES[j],false) and (i!=0 if j==0 else i!=2):
                draw_line(cell.position+Vector2(16,85),cell.position+Vector2(216,83),Color("2e6351"),3,true)
            ink(cell.grow(-6),records[i+1][j],24)
        if d.get("match","")==ROWS[i]:draw_rect(line,Color("803720"),false,4)
        hot(ROWS[i],line)

func act(key:String,_at:Vector2,_drag:bool)->void:
    if key in CLUES:
        d[key]=true
        note(prompt(),"flip")
    elif not (d.get("number",false) and d.get("title",false)):note(prompt())
    elif key=="old":
        d["match"]="old"
        solve(NOTE[int(english)])
    elif key=="current":note(tr2("书店这一栏写着现行门牌，信上的已经划掉了。","The bookshop uses a current number. Ours has been crossed out."))
    else:note(tr2("集市那栏少了职务，信封上还写着旧职务。","The market has no title on file. The envelope does."))

func prompt()->String:
    if d.get("title",false) and not d.get("number",false):
        return tr2("职务圈好了。信上哪一处改过？","Title marked. Where was the address changed?")
    if d.get("number",false) and not d.get("title",false):
        return tr2("门牌圈好了。以前大家怎么称呼他？","Number marked. What did people call him then?")
    return tr2("两处都对得上的是哪一行？","Which row matches both marks?") if d.get("title",false) and d.get("number",false) else tr2("圈出左边抄件的两处线索，对照右页，保持信封完好。","Mark both details on the left. Compare the ledger without breaking the seal.")

func hints()->Array:
    if not d.get("number",false):
        return [tr2("划掉的字也算线索。","A crossed-out detail still counts."),tr2("留意改过的门牌。","Look for a change of house number."),tr2("点左页被划掉的门牌。","Mark the crossed-out number on the left.")]
    if not d.get("title",false):
        return [tr2("除了住址，信封上还写着什么？","What else is on the envelope besides the address?"),tr2("找一句旧称呼。","Look for a former title."),tr2("点左页的旧职务。","Mark the former title on the left.")]
    return [tr2("先排除少写了一项的那行。","Rule out the row with a missing entry."),tr2("现行门牌和信上的划痕对不上。","A current number would not be crossed out."),tr2("旧门牌、旧职务。圈完两项，选树下棋摊。","Mark both details. The chess stall has the old number and former title.")]

func assist()->void:
    for key:String in CLUES:
        if not d.get(key,false):act(key,Vector2.ZERO,false);return
    act("old",Vector2.ZERO,false)
