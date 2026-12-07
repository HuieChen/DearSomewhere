extends RefCounted
static func item(id:String,title:String,body:String,kind:String="note",back:String="",style:int=1) -> Dictionary:
 return {"id":id,"title":title,"body":body,"kind":kind,"back":back,"style":style,"tags":{},"cuts":[]}
static func region(word:String,tags:Dictionary={}) -> Dictionary:
 return {"word":word,"tags":tags}
static func objects() -> Array:
 var a = [
 item("mara_left","HELP ME SAY IT","FROM  Mara\nTO  Elena Moreau\n\nJune 17.\nShe will remember.","tear_left","奶油色信纸，蓝色圆珠笔。\n我怕自己写着写着，又答应了做不到的事。",1),
 item("theo","HELP ME SAY IT","FROM THEO\nTO  Nico Alvarez\n\nI finally did it.\nDon't turn it into\nan apology.","note","他的字总是方方正正的。\n这次我想借你们的纸片，说一句没说出口的话。",4),
 item("june_left","HELP ME SAY IT","FROM  June\nTO  Ms. Bell\n\nFifteen years old.","tear_left","淡黄纸，红铅笔。\n她讨厌夸张的致辞。我想她会喜欢你们贴出来的小信。",3),
 item("receipt","LEMON CAFÉ","JUNE 17\nTABLE 6\nLEMON SODA × TWO\n\n2 drinks · 6.00","receipt","same table next year?\n\n（蓝色笔迹，与 Mara 的便笺相同。）",1),
 item("train","SOLMERE RAIL","SOLMERE → MARSEILLE\nJUNE 18\nONE WAY\n\n07:42    SEAT 18","ticket","蓝色的墨迹透过薄纸。\n票背没有返程日期。",2),
 item("mic","SOLMERE RECORDS","OPEN MIC\nJULY 14\n\nN. said I never would.","ticket","黑色打字墨水。\n演出单背面留着揭下胶带的浅印。",4),
 item("record","SIDE B","Summer Static  ◯\nAfter 11\nFirst Light","record","Summer Static 被黑笔圈了两次。",2),
 item("literature","LITERATURE · 1998","Don't make yourself\nsmaller just because\nthe room is.\n\n— B.","literature","红色铅笔写在课本页边。\n贝尔老师留在课本旁边的一句话。",3),
 item("mara_right","…","Please don't make it\nsound like I'm\ncoming home.","tear_right","右边的撕口，和一张奶油色便笺吻合。",1),
 item("june_right","…","You wrote something\nin the margin\nwhen I was fifteen.\nI kept it.","tear_right","红色铅笔轻轻划过纸背。",3),
 item("address","ADDRESS","14 HARBOR LANE\nE. M______","label","邮政标签，被雨水浸开的蓝墨水。",1),
 item("index","SOLMERE DIRECTORY","Elena Moreau\nSolmere Records\n14 Harbor Lane","label","名录索引 · 去书里确认收件人。",2)]
 for d in a:
  match d.id:
   "mara_left": d.cuts=[region("PLEASE"),region("REMEMBER",{"SHARED_MEMORY":2,"CONTINUITY":1})]
   "mara_right": d.cuts=[region("HOME",{"HOME":2,"RETURN":1}),region("SOUND LIKE"),region("not HOME",{"HOME":2,"RETURN":-2})]
   "receipt": d.cuts=[region("JUNE 17",{"SHARED_MEMORY":3}),region("TWO"),region("LEMON")]
   "train": d.cuts=[region("ONE WAY",{"SEPARATION":2,"RETURN":-2}),region("SOLMERE"),region("MARSEILLE")]
   "theo": d.cuts=[region("I FINALLY DID IT",{"PERFORMED":3}),region("SORRY",{"APOLOGY":3})]
   "mic": d.cuts=[region("ON STAGE",{"PERFORMED":2}),region("JULY 14")]
   "record": d.cuts=[region("SUMMER STATIC",{"PERFORMED":2}),region("SIDE B")]
   "june_left": d.cuts=[region("FIFTEEN"),region("THANK YOU",{"GRATITUDE":3})]
   "june_right": d.cuts=[region("I KEPT IT",{"GRATITUDE":2}),region("THE MARGIN",{"GRATITUDE":2})]
   "literature": d.cuts=[region("DON'T MAKE YOURSELF SMALLER",{"GRATITUDE":3}),region("ROOM"),region("GOODBYE",{"FAREWELL":3})]
 return a
