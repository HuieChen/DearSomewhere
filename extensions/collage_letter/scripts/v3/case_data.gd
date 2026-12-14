extends RefCounted
const CASES = {
 "Mara": {"recipient":"Elena Moreau", "ids":["mara_left","mara_right","receipt","train"], "required":{"SHARED_MEMORY":2}, "avoided":{"RETURN":3}, "matter":"June 17，那天我们一起坐过的桌子。", "boundary":"别让她以为我要回 Solmere。", "brief":[0,1], "reply":"她回信了。\n没有问我什么时候回来。\n她说，六号桌换了一盏灯。\n\n这个词，是她从信上剪下来的。", "reward":"STILL"},
 "Theo": {"recipient":"Nico Alvarez", "ids":["theo","mic","record"], "required":{"PERFORMED":2}, "avoided":{"APOLOGY":3}, "matter":"我终于在台上唱了 Summer Static。", "boundary":"别写成一封正式的道歉信。", "brief":[1,2], "reply":"Nico 来买了一张唱片。\n他没提从前那次争吵。\n只问我，下周还唱不唱。", "reward":"AGAIN"},
 "June": {"recipient":"Ms. Bell", "ids":["june_left","june_right","literature"], "required":{"GRATITUDE":2}, "avoided":{"FAREWELL":3}, "matter":"谢谢她在旧课本页边留下的那句话。", "boundary":"这不是悲伤的告别。", "brief":[2,0], "reply":"Bell 老师说，她也留下了我的作文。\n夹在一本封皮掉了的书里。\n她约我星期四去喝茶。", "reward":"ROOM"}
}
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
 # Reuse letterhead marks on the corresponding source documents.
 for d in a:
  match d.id:
   "mara_left","mara_right","receipt":d.correspondent="Mara"
   "theo","mic","record":d.correspondent="Theo"
   "june_left","june_right","literature":d.correspondent="June"
   "train":d.correspondent="Train"
 return a

static func library() -> Array:
 # Original modern town ephemera, not quotations or invented attributed literature.
 var entries=[
 ["daily","索尔米尔日报 · 日常","本周的海港，晴天多了一点。",2,["QUIETER","ANOTHER JUNE","REMEMBERED","今天","慢一点","明天","有人","生活","每一步","有答案","来不及","总担心","早班车","细雨","周三","小镇"]],
 ["novel","玛雅书店 · 留言卡","读者留下的日常便条。",1,["I REMEMBER","HERE","still","你","我","没说完的","话","留给","可以","不必","也可以换一种模样","只是","读到","那一页","还有","再见"]],
 ["flyer","唱片店 · 周末演出单","演出结束以后，我们还在这里。",4,["STILL","RETURN","HERE","一起","听见","再一次","不完美","也没关系","这一刻","唱完","我的歌","声音","第一首","散场","听见了","下一次"]],
 ["menu","柠檬咖啡馆 · 桌边小卡","六号桌，靠窗的位置。",1,["some places stay","LEMON","TWO","六号桌","给你","留了位置","喝一杯","柠檬汽水","我们","先","再","。","靠窗","热的","半杯","留给你"]],
 ["coast","海岸站 · 天气便条","往海边的公交，今天照常发车。",6,["看海","下雨的时候","太阳","还会","出来","海风","把","带走","等一等","出发","停下来","呼吸","海风里","傍晚","灯亮了","回去"]],
 ["neighbor","居民公告栏 · 小事","来自街坊的留言。",21,["给","那个","的","你","不用","一个人","撑着","我在","身边","有空","坐一会儿","吧","明早","楼下","见面","顺路"]],
 ["thanks","邮局 · 心意小条","不擅长开口，也可以慢慢拼。",3,["谢谢你","记得","那一天","一点点","勇气","已经","很好了","还有","新的","可能","想念","。","记住了","一声","问好","也好"]],
 ["common","连接词与标点","剪字、换顺序，用现成的纸片表达。",1,["我","你","我们","是","的","也","和","但","因为","所以","只是","可以","不必","了","在","再","把","给","。","，","？","！","……","一起","都","这","那","在一起","和你","等到","也许","吧"]]
 ]
 var result:=literary_library()
 result.append_array(picture_library())
 for entry in entries:
  var d=item(entry[0],entry[1],entry[2],"printed","来自索尔米尔居民的日常印刷品。",entry[3])
  for i in entry[4].size():
   var word=entry[4][i];var tags={}
   if word in ["ANOTHER JUNE","REMEMBERED","I REMEMBER","那一天"]:tags={"SHARED_MEMORY":2}
   if word=="RETURN":tags={"RETURN":3}
   if word=="谢谢你":tags={"GRATITUDE":3}
   var cut=region(word,tags);cut.print_variant=(result.size()+i/3)%7;cut.book_print=true;d.cuts.append(cut)
  result.append(d)
 return result
static func literary_library()->Array:
 var titles=[
  ["hometown","故乡 · 鲁迅","My Old Home · Lu Xun","1921  ·  鲁迅","1921  ·  Lu Xun",["希望","他们","一起","生活","地上","走","的人","多了","也","成了","路","新的","月亮","海边","记得","远近"],"https://zh.wikisource.org/zh-hans/故乡"],
  ["rush_days","匆匆 · 朱自清","Rush · Zhu Ziqing","1922  ·  朱自清","1922  ·  Zhu Ziqing",["日子","过去","早上","太阳","我","手边","的时候","眼前","伸出手","看","又","回来","燕子","桃花","微风","痕迹"],"https://zh.wikisource.org/zh-hans/匆匆"],
  ["garden","秘密花园 · 伯内特","The Secret Garden","1911  ·  弗朗西丝·伯内特","1911  ·  Frances Hodgson Burnett",["it","was","the key","a door","the garden","home","her hands","slowly","once","glad","I will","come","spring","a robin","the sun","quiet"],"https://www.gutenberg.org/ebooks/17396"],
  ["green_gables","绿山墙的安妮 · 蒙哥马利","Anne of Green Gables","1908  ·  露西·蒙哥马利","1908  ·  L. M. Montgomery",["one day","I think","time","here","morning","come back","letters","little","a friend","my","dreams","tomorrow","October","flowers","trees","happy"],"https://www.gutenberg.org/ebooks/45"],
  ["wind_willows","柳林风声 · 格雷厄姆","The Wind in the Willows","1908  ·  肯尼思·格雷厄姆","1908  ·  Kenneth Grahame",["the river","water","on the way","light","garden","back","old","house","friend","with","and","return","spring","willows","boats","the road"],"https://www.gutenberg.org/ebooks/289"]
 ]
 var out:Array=[]
 var swatches:=[1,4,3,6,0,5]
 for entry in titles:
  var page:=item(entry[0],entry[1],entry[3],"printed","",1+out.size()%4)
  page.title_en=entry[2]
  page.body_en=entry[4]
  page.source_url=entry[6]
  for word:String in entry[5]:
   # The clipping carries its print stock from the folio onto the letter.
   var clipping:=region(word)
   clipping.print_variant=swatches[(page.cuts.size()+out.size())%swatches.size()]
   clipping.book_print=true
   page.cuts.append(clipping)
  out.append(page)
 return out

static func picture_library()->Array:
 var photo:=item("current_town_views","镇上的照片","今日日景","printed","",1)
 photo.title_en="Photographs of Solmere"
 photo.body_en="Views from the town"
 photo.cuts=[
  image_scrap("邮局窗边","photo","res://assets/authoring/post_office_20261120/post_office_base_no_clock.png",[.06,.04,.47,.90]),
  image_scrap("社区中心","photo","res://assets/authoring/streets_20261101/community_noon.png",[.32,.16,.25,.56]),
  image_scrap("玛雅书店","photo","res://assets/authoring/coastal_shop_interiors_20261206/bookstore.webp",[.11,.12,.78,.74]),
  image_scrap("唱片店","photo","res://assets/authoring/coastal_shop_interiors_20261206/record_store.webp",[.11,.12,.78,.74]),
  image_scrap("塔罗小屋","photo","res://assets/authoring/coastal_shop_interiors_20261206/tarot_shop.webp",[.11,.12,.78,.74]),
  image_scrap("回家的街","photo","res://assets/authoring/streets_20261101/residential_morning.png",[.22,.20,.35,.62])
 ]
 var art:="res://modules/letter_office/studio/assets/folio_sources/"
 var ornaments:=item("museum_patterns","织物与花边","馆藏纹样","printed","",2)
 ornaments.title_en="Ornament and Lace"
 ornaments.body_en="Museum prints and textile details"
 ornaments.cuts=[
  image_scrap("洛可可刺绣","ornament",art+"rococo.jpg",[.13,.17,.76,.29],"black"),
  image_scrap("罗马马赛克","ornament",art+"roman.jpg",[.13,.26,.66,.27]),
  image_scrap("扇形蕾丝","ornament",art+"lace.jpg",[.01,.29,.98,.44],"gray"),
  image_scrap("手绘花边","ornament",art+"floral.jpg",[.03,.015,.94,.21]),
  image_scrap("枝叶刺绣","ornament",art+"rococo.jpg",[.60,.20,.26,.23],"black"),
  image_scrap("单枚蕾丝","ornament",art+"lace.jpg",[.29,.32,.42,.37],"gray")
 ]
 return [photo,ornaments]

static func image_scrap(word:String,kind:String,path:String,crop:Array,matte:="")->Dictionary:
 return {"word":word,"kind":kind,"asset_path":path,"asset_crop":crop,"asset_matte":matte,"tags":{}}

static func validate(fragments:Array,required:Dictionary,avoided:Dictionary) -> Dictionary:
 var totals = {}; var seen = {};var phrases={}
 for fragment in fragments:
  if not fragment.has("phrase_id"):continue
  var id=str(fragment.phrase_id)
  if not phrases.has(id):phrases[id]={"indices":[],"count":int(fragment.segment_count),"tags":fragment.original_tags}
  if not phrases[id].indices.has(fragment.segment_index):phrases[id].indices.append(fragment.segment_index)
 var counted=fragments.duplicate()
 for id in phrases:
  if phrases[id].indices.size()==phrases[id].count:counted.append({"id":id,"tags":phrases[id].tags})
 for fragment in counted:
  if fragment.get("typed",false): continue
  var id = str(fragment.get("instance_id",fragment.get("id","")))
  if seen.has(id):continue
  seen[id]=true
  for key in fragment.get("tags",{}): totals[key]=float(totals.get(key,0))+float(fragment.tags[key])
 var missing=[];var violations=[]
 for key in required:
  if totals.get(key,0)<required[key]:missing.append(key)
 for key in avoided:
  if totals.get(key,0)>=avoided[key]:violations.append(key)
 return {"passed":missing.is_empty() and violations.is_empty(),"missing":missing,"violations":violations,"totals":totals}

