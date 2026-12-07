extends RefCounted
## Local adapter only: do not change the host TranslationServer or authored food/recipe content.
static var EXTRA: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://modules/restaurant/data/kitchen_en.json"))
static var _templates: Array = []
static var _templates_ready := false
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
	"摆盘":"Plate the dish", "从食材架上挑一根胡萝卜，拿到砧板上。":"Pick a carrot from the shelf and bring it over to the chopping board.", "先从架上取出酱瓶。":"Take a sauce bottle from the shelf first.",
	"街角厨房":"Food truck kitchen", "餐车厨房":"Food truck kitchen",
	"今天的午饭，就拜托你了。":"The kitchen is yours for lunch.",
	"先看看客人想吃什么。取好食材，切一切，再下锅。\n做好后装盘；喜欢的做法可以记进菜谱。":"Read the order, choose ingredients, chop and cook.\nPlate your food and keep your favourite dishes in the cookbook.",
	"拖动取放 · 握住刀柄切菜 · 点盘子摆盘":"Drag to pick up · Hold the knife handle to cut · Select the plate to arrange food",
	"开始今天的营业":"Start cooking for guests", "先在厨房练习":"Practise first",
	"来客了。":"Someone’s here.", "点台面放下。":"Click the counter to put it down.", "已关火":"Heat off",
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
	"石泳琪":"Xianyu",
	"后厨刚收拾好，想看看厨房的新食材能做出什么。":"I've tidied up the kitchen. Let's see what the new ingredients can do.",
	"今天我也坐下来尝一口。来份暖和的饭，辣味轻一点。":"My turn to sit and eat. Something warm, and easy on the chilli.",
	"开这家店以后，我总记得第一锅热饭的味道。":"I still remember the smell of the first pot of rice we cooked here.",
	"菜要热乎，调味别盖过食材":"Serve it hot. Let the ingredients come through.",
	"刚把蔬菜摊整理好，闻见锅边的香气就过来了。":"I finished packing up my vegetable stall and followed the smell over here.",
	"今天摊位收得早。要是有点锅巴焦边，我可想尝尝。":"I closed early today. I'd love a bit of that crisp crust.",
	"平时讲食材冷知识，最爱看同一样东西在火里怎么变。":"When I talk about vegetables at the stall, I like showing what heat does to them.",
	"喜欢一点焦边，但不吃夹生":"Crisp edges are lovely. A raw middle isn't.",
	"邮局今晚的信都分好了，想在这里坐一小会儿。":"I've sorted the evening post. Mind if I sit for a while?",
	"寄完最后一封信，想安静吃一份有鲜味的热菜。":"The last letter's away. Something hot and savoury would be lovely.",
	"写信要留一点停顿，做饭的火候好像也一样。":"A letter needs a pause here and there. Cooking seems much the same.",
	"慢慢吃，愿意聊做法":"I eat slowly. I like to hear how you cooked it.",
	"关掉唱片店的灯后，耳朵里还留着刚才那段节奏。":"I switched off the shop lights, but that last rhythm's still in my head.",
	"今天店里放了好听的唱片，想试试有新意的一道菜！":"We had a good record on today. Surprise me with something new.",
	"好听的采样总会有一点意料之外，食物也可以。":"The samples I remember have a little surprise in them. Food can do that too.",
	"乐意尝新搭配":"I like trying unfamiliar combinations.",
	"尘缘":"Chenyuan",
	"学完一段新东西才发现晚饭还没吃。":"I was learning something new and forgot about dinner.",
	"今天玩游戏忘了时间，想吃点软和、暖胃的。":"I lost track of time playing a game. Something soft and warm, please.",
	"上次在这里坐下，热饭的香气让我把手机先收了起来。":"Last time, the smell of hot rice made me put my phone away.",
	"吃热饭时想放慢一点":"A hot meal makes me slow down.",
	"今天书店里有人借走了我一直想推荐的那本书。":"Someone borrowed the book I've been hoping to recommend.",
	"书店忙了一天，想吃清爽一点的菜。":"It's been a long day in the shop. Something fresh, please.",
	"雨天整理书架时，我最想吃简单、干净的味道。":"When I sort the shelves on rainy days, I crave simple, clean flavours.",
	"喜欢食材本来的清爽":"I like tasting what's fresh in the ingredients.",
	"冥冥":"Mingming",
	"社区中心很热闹，我带着手账来歇一歇。":"The community centre's been busy. I brought my journal here for a break.",
	"手账写完啦。今晚想吃点温柔的、略甜的。":"My journal's done. I'd like something gentle and a little sweet.",
	"有时熬夜看剧，记得最清楚的是一小份甜点。":"After a late night watching a show, it's the little dessert I remember.",
	"甜味别太腻":"Just a little sweetness.",
	"周晓六":"Zhou Xiaoliu",
	"散步时聊着天，差点忘记自己还没吃晚饭。":"I got talking on my walk and nearly forgot about dinner.",
	"跑完一小段路，想吃口热的，别太辣。":"I've been out for a run. Something warm, and not too spicy.",
	"社区里总能碰到熟人，热饭也是一种招呼。":"You always run into someone in town. A hot meal is a kind of hello, too.",
	"想吃饱，记性偶尔不太好":"I forget things sometimes. I could use a filling meal.",
	"夏透明":"Xia Touming",
	"收好塔罗牌以后想找个地方安静坐着。":"I've put my cards away. I'd like somewhere quiet to sit.",
	"塔罗牌先收起来。今天让菜自己说话吧。":"The cards are away for today. Let's see what the food has to say.",
	"有时一张牌的第二层意思，要停一会儿才看见。":"Sometimes you only see a second meaning in a card if you sit with it.",
	"不介意出人意料的组合":"Unexpected combinations are welcome.",
	"宇星晴":"Yuxingqing",
	"今晚云少，观景台能看见几颗很亮的星。":"There are few clouds tonight. I could see some bright stars from the lookout.",
	"从观景台回来，想吃一份能慢慢尝的热菜。":"I'm back from the lookout. Something hot I can take my time over, please.",
	"拍山野照片时，总想留一点安静的空白。":"When I photograph the hills, I like leaving some quiet space in the frame.",
	"喜欢清楚的味道":"I like distinct flavours.",
	"闹闹":"Naonao",
	"棋摊上刚刚走了一步意料之外的好棋。":"Someone at the chess stall just played a move none of us saw coming.",
	"下棋下到饭点啦。给我来份有意思的！":"I played right through dinnertime. Make me something interesting!",
	"好玩的故事和一道菜一样，先猜不到结尾才有趣。":"A good story is like a meal. I like it when I can't guess the ending.",
	"乐意尝试新点子":"I'll try a new idea.",
	"CICI":"Cici",
	"陪狗散了一大圈，自己反倒先饿了。":"We went on a long walk. I seem to be hungrier than the dog.",
	"陪狗散完步，想吃一份清爽的；别给小狗喂。":"We've just been walking. Something fresh for me, please. The dog has its own food.",
	"以前玩游戏到深夜，最盼着一口热饭。":"When I used to play games late at night, all I wanted was a hot meal.",
	"自己吃饭，狗有自己的食物":"Just for me. The dog has its own food.",
	"现在没有客人可以聊天。":"There isn't a guest here right now.",
	"切块大小由你决定，我更在意味道。":"Any size is fine. I'm more interested in the flavour.",
	"如果方便，请切得细小一点；大小不匀，我一入口就能感觉到。":"Small, even pieces if you can. I notice the difference.",
	"我没有在街口看到海报，是顺路闻着香味来的。":"I didn't see a poster. I just followed the smell.",
	"我路过时看见了你贴的海报，纸上的手绘让我想进来尝尝。":"I saw your hand-drawn poster on the way here. It made me want to taste the food.",
	"火候稳一些就好，生的和烧苦的我都不想勉强。":"Keep the heat steady, please. I'd rather skip the raw or burnt bits.",
	"我确实喜欢焦边，但里面必须熟；焦香和夹生是两回事。":"I like crisp edges, as long as the middle is cooked.",
	"我不是来催你快做，剩余时间里把每一步做清楚就好。":"Take your time with it. I'm happy to wait.",
	"今天没有固定菜名，你可以按刚才聊的做。":"I don't have a particular dish in mind. Go with what we talked about.",
	"做好后把实际那一盘递给我吧，我会告诉你哪一口最好，也会认真说哪里还能改。":"Bring me the plate when you're ready. I'll tell you which bite I liked best.",
	"暖胃家常":"comfort food",
	"谷物":"grains",
	"辣味":"spice",
	"焦香淀粉":"crisp potatoes",
	"甜味":"sweetness",
	"鲜味":"savoury flavours",
	"蔬菜":"vegetables",
	"大胆搭配":"bold combinations",
	"香草":"herbs",
	"水果":"fruit",
	"清爽":"fresh flavours",
	"奶制品":"dairy",
	"蛋白质":"protein",
	"软嫩口感":"soft textures",
	"有新意的味道":"new flavours",
	"没有特别忌口":"nothing in particular",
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
	if EXTRA.has(text): return str(EXTRA[text])
	if text.begins_with("我吃饭有个习惯："):
		return english(text.trim_prefix("我吃饭有个习惯：").trim_suffix("。"))
	if text.begins_with("我今天想点你菜谱里的《"):
		return "I'd like the " + text.get_slice("《",1).get_slice("》",0) + " from your cookbook."
	if text.begins_with("合口的通常是"):
		var likes := text.trim_prefix("合口的通常是").get_slice("；",0).split("、")
		var dislikes := text.trim_suffix("最好少一点。").get_slice("；",1).split("、")
		for i in likes.size(): likes[i] = english(likes[i])
		for i in dislikes.size(): dislikes[i] = english(dislikes[i])
		return "I tend to like %s. A little less of these would suit me: %s." % [", ".join(likes), ", ".join(dislikes)]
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
	return _formatted(text)

static func _escape_literal(value: String) -> String:
	var escaped := ""
	for letter in value.replace("%%", "%"):
		if letter in "\\.^$|?*+()[]{}": escaped += "\\"
		escaped += letter
	return escaped

static func _formatted(text: String) -> String:
	if not _templates_ready:
		_templates_ready = true
		var token := RegEx.new()
		token.compile("%[-+0-9.]*[sdf]")
		for source: String in EXTRA:
			var found := token.search_all(source)
			if found.is_empty(): continue
			var expression := "^"
			var types: Array[String] = []
			var cursor := 0
			for part: RegExMatch in found:
				expression += _escape_literal(source.substr(cursor, part.get_start()-cursor))
				var kind := part.get_string().right(1)
				types.append(kind)
				expression += "(.+?)" if kind == "s" else "([+-]?[0-9]+(?:\\.[0-9]+)?)"
				cursor = part.get_end()
			expression += _escape_literal(source.substr(cursor)) + "$"
			var pattern := RegEx.new()
			if pattern.compile(expression) == OK: _templates.append({"pattern":pattern,"types":types,"target":str(EXTRA[source])})
	for item: Dictionary in _templates:
		var matched: RegExMatch = item.pattern.search(text)
		if matched == null: continue
		var values: Array = []
		for i in item.types.size():
			var value := matched.get_string(i+1)
			match item.types[i]:
				"d": values.append(value.to_int())
				"f": values.append(value.to_float())
				_: values.append(english(value))
		return str(item.target) % values
	return text
