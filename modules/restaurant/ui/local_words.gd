extends RefCounted
## Local adapter only: do not change the host TranslationServer or authored food/recipe content.
const EN := {
	"提锅、轻颠 · 右键慢慢倾倒 · R 扶正回灶": "Lift or toss · Hold right mouse to pour · R to return to the stove",
	"扶正，放回灶上。": "Back on the stove.",
	"提住盖钮，移到锅口轻放 · Q 收回架子": "Lift the knob and lower the lid onto the pan · Q to return it to the rack",
	"轻移承托食物；滚轮倾勺。用完放回筒口。": "Slide under the food · Wheel to tip the spoon · Return it to the cup",
	"拖动翻拌，松手放下。用完放回筒口。": "Drag to stir, release to set down, or return it to the cup.",
	"慢慢放回筒里。": "Sliding back into the cup.",
	"放在这里了。": "Set down.",
	"放好了。": "Back in the cup.",
	"按住把手向下转开，向上回转关闭。": "Hold a knob. Pull down to open the tap or up to close it.",
	"水龙头已转开，把锅放在水流下接水。": "The tap is running. Move the pan under the stream.",
	"水龙头已回转关闭。": "The tap is off.",
	"放回原位":"Return to storage", "已加工":"Prepared", "先放下手中物品。":"Set down the item in your hand first.",
	"质量 %.2f kg，摩擦 %.2f，弹性 %.2f\n怪异度 %d%%":"Mass %.2f kg, friction %.2f, bounce %.2f\nOddity %d%%",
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
	"摆盘":"Plate the dish", "胡萝卜在冰箱里。你先挑一根，拿到砧板上。":"There are carrots in the fridge. Pick one out and bring it over to the chopping board.", "先从架上取出酱瓶。":"Take a sauce bottle from the shelf first.",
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
	"先试试手。准备好了，按 Esc 选「开始营业」。":"Take your time. Open for guests from the pause menu when ready.",
	"客人来了。先看看右边的点菜单。":"A guest has arrived. Read the order on the right.",
	"从锅里到盘中，每一块都是刚才做出来的。":"Each piece on the plate is the food you just cooked.",
	"做好了，端上桌":"Ready to serve", "听听客人怎么说  →":"Hear what the guest thinks →",
	"先把实际做好的食物装进餐具，再交给客人。":"Put the cooked food on a plate before serving.",
	"还有食物没装盘。点击餐具，把本次料理装好后再出餐。":"Some food is still in the pan. Plate it before serving.",
	"写一份新菜谱":"Write a recipe", "客人的留言":"Guest notes", "保存":"Save",
	"返回":"Back", "继续做菜":"Keep cooking", "拍照":"Photograph", "装盘":"Plate",
	"取消":"Cancel", "全部":"All", "搜索食材":"Find an ingredient"
}
const COOKING := {
	"选用成品容器":"Serving dish",
	"平盘":"Plate",
	"汤碗":"Bowl",
	"从锅盛汤（100 ml）":"Ladle 100 ml from the pan",
	"汤倒回锅":"Pour broth back",
	"按同一次切出的整组装盘":"Pieces from the same ingredient",
	"移动食物":"Arrange food",
	"成品淋酱":"Drizzle sauce",
	"逆时针":"Turn left",
	"顺时针":"Turn right",
	"清除酱汁":"Wipe sauce",
	"拖动食物；按钮或滚轮旋转。\n先从架上取出酱瓶，淋酱会扣瓶内余量。\n淋酱时按住鼠标，松手停止。":"Drag a piece to place it. Scroll to turn it.\nWith a sauce bottle from the shelf, hold to drizzle and release to stop.",
	"拍照并交给顾客":"Photograph and serve",
	"拍照并加入菜谱":"Keep photo in cookbook",
	"完成摆盘，回厨房":"Back to the stove",
	"照片没有生成，请再试一次。":"The photo did not develop. Try again.",
	"已换成平盘。":"Plate ready.",
	"已换成汤碗，可以盛汤。":"Bowl ready for broth.",
	"碗里还有汤；请先倒回锅，再换平盘。":"Pour the broth back before switching plates.",
	"汤碗里还没有汤。":"The bowl is empty.",
	"锅里空间不够，先倒出一些汤。":"Make room in the pan before pouring.",
	"客人":"Guest",
	"番茄酱":"Ketchup",
	"蛋黄酱":"Mayonnaise",
	"芥末":"Mustard",
	"辣椒酱":"Chilli sauce",
	"酱油":"Soy sauce",
	"蜂蜜":"Honey",
	"锅里还空着":"The pan is empty", "正在热锅":"Warming the pan", "先切好食材，再热锅。":"Prepare the ingredients, then warm the pan.",
	"开中火，翻动受热；变色后减火。":"Use medium heat; turn the food, then lower the heat.",
	"热锅":"Warm the pan", "中火翻炒":"Medium heat; stir", "小火煮":"Simmer", "小火慢化":"Melt gently", "加水煮":"Boil in water", "不用加热":"No heat needed",
	"煮开后转小火，留意水量。":"Bring to a boil, then simmer. Watch the water level.",
	"开小火，轻轻翻动；化开后就关火。":"Use low heat and stir gently. Turn off when melted.",
	"先接水，再煮面；干烧不会把面煮软。":"Add water first; dry heat will not soften noodles.",
	"这页菜谱是凉菜，拌好就能装盘。":"This recipe is served cold. Mix it and plate it.",
	"已经化开，关火后装盘；再烧容易粘底。":"Melted. Turn off and plate before it sticks.",
	"中火煎，蛋白变白后减小火；留意边缘，别煎焦。":"Use medium heat, then lower it when the white sets.",
	"锅太热了，减小火。":"The pan is too hot. Lower the heat.",
	"锅太热了，继续烧容易焦。":"Too hot; lower the heat before the food burns.",
	"有焦边了，先关火、翻面。":"The edges are charring. Turn off and turn the food.",
	"锅盖在积汽，继续大火会顶开；减火或揭盖。":"Steam is building up. Lower the heat or lift the lid.",
	"油温太高，继续烧会起火；先关火。":"The oil is too hot. Turn off the heat.",
	"着火了，关火、盖上锅盖。别往热油里倒水。":"Fire! Turn off and cover the pan. Do not add water.",
	"跳闸了，先关水，等积水退下去。":"Power is out. Stop the water and let it drain.",
	"从冰箱拿食材，放到右边菜板上。":"Take an ingredient to the board on the right.",
	"料理台":"Worktop", "主厨刀":"Chef's knife", "平底锅":"Pan",
	"食材先放在砧板；按住刀柄拖动切开，松手放下":"Put food on the board. Hold the knife, cut through, then release.",
	"顺箭头划完整刀线；R 转刀 90°，滚轮微调角度，松手放刀":"Cut fully through. R turns the knife; scroll to adjust; release to set down.",
	"空手点击开火 / 关火；食材拖入锅中":"Choose the heat below; drag ingredients into the pan.",
	"冷着，可直接吃":"Cold; ready to eat", "试试会发生什么":"See what happens", "开始焦了":"Starting to char",
	"还没化开":"Not melted yet", "正在化开":"Melting", "已经化开":"Melted", "还硬着":"Still firm", "面条软了":"Noodles are soft",
	"蛋白还透明":"The white is still clear", "蛋白正在凝固":"The white is setting", "蛋白凝固了，蛋黄还软":"White set; yolk soft", "蛋黄也凝固了":"Yolk set",
	"里面还没熟":"Still uncooked inside", "熟了，先关火":"Ready; turn off the heat"
}
static func english(text:String)->String:
	if EN.has(text):return EN[text]
	if COOKING.has(text):return COOKING[text]
	if text.contains(" · "):
		var parts=text.split(" · ",true,1)
		if COOKING.has(parts[1]):return parts[0]+" · "+COOKING[parts[1]]
	if text.begins_with("手中：") and text.ends_with("。松手或点击台面放下。"):
		var held := text.trim_prefix("手中：").trim_suffix("。松手或点击台面放下。")
		return "Holding " + english(held) + ". Release or click the counter to set it down."
	if text.begins_with("已放回") and text.ends_with("，保留原来的物品和余量。"):
		var item := text.trim_prefix("已放回").trim_suffix("，保留原来的物品和余量。")
		return english(item) + " is back on its shelf."
	if text.begins_with("拿起") and text.ends_with("。移动到台面点击放下；拖进锅里下锅。"):
		return "Holding "+text.trim_prefix("拿起").trim_suffix("。移动到台面点击放下；拖进锅里下锅。")+". Click to set down, or drag into the pan."
	if text.begins_with("营业收入    ¥ "):
		return text.replace("营业收入", "Revenue").replace("主厨收入", "Cook's share")
	if text.begins_with("成功招待 "):return text.replace("成功招待 ","Served ").replace(" 位客人。"," guests.")
	if text.begins_with("离开 "):return text.replace("离开 ","Left: ").replace(" 位客人。"," guests.")
	return text
