extends RefCounted
## Local adapter only: do not change the host TranslationServer or authored food/recipe content.
const EN := {
	"餐车的小纸条":"A note from the truck", "食材架":"Ingredient shelf",
	"基础食材":"Ingredients", "调味料":"Seasoning", "甜品饮品":"Sweets & drinks", "怪异材料":"Curiosities",
	"需做熟":"Cook first", "自由处理":"Use freely", "剩余 1 件":"1 available", "已取走":"On the counter",
	"搜索食材，例如：番茄、虾、袜子…":"Find an ingredient, e.g. tomato or shrimp",
	"每种原料本班备一件；未加工原料和调料瓶可拖回原位，用过的瓶子保留余量。":"One of each item per shift. Return unused food and bottles to their shelf; bottles keep what is left.",
	"翻看菜谱":"Read recipes", "画张海报":"Make a poster", "知道了，回厨房":"Back to cooking",
	"从一颗番茄开始":"Start with a tomato", "按做饭顺序查阅，需要时随时回来看看。":"Follow these steps at your own pace. Come back whenever you need them.",
	"01  取材":"01  Choose ingredients", "02  切配与入锅":"02  Chop and add to the pan", "03  掌握火候":"03  Watch the heat", "04  留下你的招牌":"04  Keep your recipe", "05  下一锅之前":"05  Before the next dish",
	"点击拿取，再点击放下；台面上的食材也可以拖拽。":"Click to pick up and put down. You can also drag food across the counter.",
	"每件取出后原位留空。未加工原料和调料瓶可拖回原位，瓶内余量保留。":"Empty spaces show what you took. Return unused food and bottles to those spaces; bottle quantities are preserved.",
	"在灶台选火力，观察变色、焦边与沸腾；每块食材独立受热。":"Choose a heat setting. Watch colour, browning and boiling; every piece cooks separately.",
	"拿起铲子推拌。调料瓶口对准锅，按住出料，松开停止。":"Use the spatula to stir. Aim a bottle into the pan, hold to pour and release to stop.",
	"锅里的东西会占空间，太满就会洒出来。空手按 R，可以把锅慢慢扶正、放回灶台。":"A full pan can spill. With empty hands, press R to straighten it and return it to the stove.",
	"单击盘子打开摆盘，可移动、旋转食物或淋酱；拖锅时按住右键也能倾倒。":"Click the plate to arrange food and add sauce. Hold the right button while dragging the pan to pour.",
	"拍下成品，在菜谱纸上画画、贴照片、写做法，然后保存。":"Photograph your dish, draw and write on the recipe paper, then save it.",
	"保存后点“分享这一页”，朋友可以用浏览器阅读，也能导回游戏。":"Save, then export the page to share a readable recipe that can also be imported.",
	"关火并装盘后，拖起水槽旁的抹布，在水流下打湿，再拖过空锅擦掉残留。":"Turn off the stove and plate the food. Wet the cloth under the tap, then wipe the empty pan.",
	"脏抹布可以冲洗；未清洁的锅会把上一道菜的味道带进下一道菜。":"Rinse dirty cloths. Residue in an unwashed pan carries into the next dish.",
	"海绵用来擦台面溢出的水和调料。":"Use the sponge to wipe spills from the counter.",
	"街角厨房":"Food truck kitchen", "餐车厨房":"Food truck kitchen",
	"今天的午饭，就拜托你了。":"The kitchen is yours for lunch.",
	"先看看客人想吃什么。取好食材，切一切，再下锅。\n做好后装盘；喜欢的做法可以记进菜谱。":"Read the order, choose ingredients, chop and cook.\nPlate your food and keep your favourite dishes in the cookbook.",
	"拖动取放 · 握住刀柄切菜 · 点盘子摆盘":"Drag to pick up · Hold the knife handle to cut · Select the plate to arrange food",
	"开始今天的营业":"Start cooking for guests", "先在厨房练习":"Practise first",
	"收起围裙":"Return to the truck", "歇一会儿":"Take a break",
	"火和时钟都停在这里，回来接着做。":"The stove and clock are paused until you return.",
	"继续操作":"Keep cooking", "准备好了，开始营业":"Open for guests",
	"操作说明":"Controls", "声音：关":"Sound: off", "声音：开":"Sound: on",
	"提前收班并结算":"Finish this shift", "暂停 / 帮助":"Pause / Help",
	"准备营业":"Getting ready", "丢弃 / 清理台面":"Discard / Clean",
	"小火":"Low", "中火":"Medium", "大火":"High", "关火":"Off",
	"食材柜":"Ingredients", "菜谱":"Recipes", "出餐":"Serve", "手记":"Notebook",
	"关闭  ×":"Close ×", "合上手记":"Close book", "收班了":"Shift finished",
	"今日账目":"Kitchen ledger", "今天的招待":"Today's guests",
	"分成按营业收入的 30% 计算。":"The cook receives 30% of the shift's revenue.",
	"菜谱收好了，下次还能翻。":"Saved recipes will be here next time.",
	"翻开厨房手记":"Open the cookbook", "厨房手记":"Kitchen notebook",
	"先试试手。准备好了，从右上角开始营业。":"Take your time. Open for guests from the pause menu when ready.",
	"客人来了。先看看右边的点菜单。":"A guest has arrived. Read the order on the right.",
	"从锅里到盘中，每一块都是刚才做出来的。":"Each piece on the plate is the food you just cooked.",
	"做好了，端上桌":"Ready to serve", "听听客人怎么说  →":"Hear what the guest thinks →",
	"先把实际做好的食物装进餐具，再交给客人。":"Put the cooked food on a plate before serving.",
	"还有食物没装盘。点击餐具，把本次料理装好后再出餐。":"Some food is still in the pan. Plate it before serving.",
	"写一份新菜谱":"Write a recipe", "客人的留言":"Guest notes", "保存":"Save",
	"返回":"Back", "继续做菜":"Keep cooking", "拍照":"Photograph", "装盘":"Plate",
	"取消":"Cancel", "全部":"All", "搜索食材":"Find an ingredient"
}
static func english(text:String)->String:
	if EN.has(text):return EN[text]
	if text.begins_with("营业收入    ¥ "):
		return text.replace("营业收入", "Revenue").replace("主厨收入", "Cook's share")
	if text.begins_with("成功招待 "):return text.replace("成功招待 ","Served ").replace(" 位客人。"," guests.")
	if text.begins_with("离开 "):return text.replace("离开 ","Left: ").replace(" 位客人。"," guests.")
	return text
