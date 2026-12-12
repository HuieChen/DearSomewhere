extends RefCounted
## Local adapter only: do not change the host TranslationServer or authored food/recipe content.
static var EXTRA: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://modules/restaurant/data/kitchen_en.json"))
static var _templates: Array = []
static var _templates_ready := false
const EN := {
	"把铲子伸到煎蛋底下。想翻面，手腕往上一挑。想装盘，就慢慢端过去，到了盘子上方再松手。": "Slip the spatula under the egg. Flick up to flip it, or lift it gently and let go over the plate.",
	"第一道菜": "First dish",
	"回厨房": "Back to the kitchen",
	"第一道菜 · 不计时": "First dish · No timer",
	"挑一份想做的，慢慢来。": "Choose one. Take your time.",
	"热汤或热菜": "Something warm",
	"清爽的一盘": "Something fresh",
	"例如胡萝卜和蘑菇。": "Try carrots and mushrooms.",
	"例如甜椒和西葫芦。": "Try a pepper and a zucchini.",
	"打开右边的冰箱，挑你想用的菜。": "Open the fridge on the right and choose your ingredients.",
	"把食材放到砧板上，再拿刀切。": "Set it on the cutting board, then take the knife.",
	"移到锅上方，按住调味，松手停。": "Hold over the pan to season. Release to stop.",
	"拿鸡蛋在锅沿磕一下。": "Tap the egg on the rim of the pan.",
	"不用切，直接放进锅里。": "Put it straight into the pan, whole.",
	"握住刀柄压切，松手就放下。": "Hold the handle to cut. Release to set it down.",
	"把切好的菜带进锅，或再拿一种。": "Move the pieces into the pan, or get another ingredient.",
	"把锅放稳在灶上，转到小火。也可以接水做汤。": "Seat the pan on the stove and turn to low, or add water for soup.",
	"能生吃的菜可直接摆盘，少放酱。需要煮熟的先开火。": "Plate food that can be eaten raw, lightly dressed. Cook the rest first.",
	"等食材熟了，关火，点左边的餐盘。": "Once cooked, turn off the heat and click the plate on the left.",
	"炉火已关": "Stove off",
	"菜装好后，拍照交给客人。": "Once plated, take a photo and serve it.",
	"提前收班": "Finish this shift",
	"已经收班了。": "The kitchen is closed.",
	"提锅、轻颠 · 右键慢慢倾倒 · R 扶正回灶": "Lift or toss · Hold right mouse to pour · R to return to the stove",
	"扶正，放回灶上。": "Back on the stove.",
	"提住盖钮，移到锅口轻放 · Q 收回架子": "Lift the knob and lower the lid onto the pan · Q to return it to the rack",
	"轻移承托食物；滚轮倾勺。用完放回筒口。": "Slide under the food · Wheel to tip the spoon · Return it to the cup",
	"拖动翻拌，松手放下。用完放回筒口。": "Drag to stir, release to set down, or return it to the cup.",
	"锅柄": "Pan handle",
	"握住锅柄移动，松手放下。": "Hold the handle to move the pan. Release to set it down.",
	"慢慢放回筒里。": "Sliding back into the cup.",
	"放在这里了。": "Set down.",
	"放好了。": "Back in the cup.",
	"水龙头": "Tap",
	"点一下开关，拖动把手调水量。": "Click to turn on or off. Drag the handle to adjust the flow.",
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
	"营业收入":"Revenue", "主厨分成（30%）":"Cook's share (30%)",
	"菜谱收好了，下次还能翻。":"Saved recipes will be here next time.",
	"翻开厨房手记":"Open the cookbook", "厨房手记":"Kitchen notebook",
	"先试试手。准备好了，按 Esc 选「开始营业」。":"Take your time. Open for guests from the pause menu when ready.",
	"客人来了。先看看右边的点菜单。":"A guest has arrived. Read the order on the right.",
	"从锅里到盘中，每一块都是刚才做出来的。":"Each piece on the plate is the food you just cooked.",
	"做好了，端上桌":"Ready to serve", "听听客人怎么说  ▶":"Hear what the guest thinks ▶",
	"先把实际做好的食物装进餐具，再交给客人。":"Put the cooked food on a plate before serving.",
	"还有食物没装盘。点击餐具，把本次料理装好后再出餐。":"Some food is still in the pan. Plate it before serving.",
	"写一份新菜谱":"Write a recipe", "客人的留言":"Guest notes", "保存":"Save",
	"返回":"Back", "继续做菜":"Keep cooking", "拍照":"Photograph", "装盘":"Plate",
	"取消":"Cancel", "全部":"All", "搜索食材":"Find an ingredient"
}
const SERVING := {
	"目前还没有反馈。完成一份料理并交给顾客后，这里会收到第一张纸。": "Serve a guest to receive your first note.",
	"客人的反馈纸会留在这里。写下回复并保存，下次仍能继续查看。": "Keep your guests’ notes and replies here.",
	"写回复……": "Write a reply…",
	"我的回信": "My reply",
	"客人的话": "The guest's note",
	"调料": "seasoning",
	"这道菜": "the dish",
	"这道菜，做好了": "Ready to serve",
	"看看客人的反馈  ▶": "Hear from the guest ▶",
	"这一口，客人怎么说": "At the guest's table",
	"%s的评价：%d 分": "%s’s rating · %d/100",
	"这一餐的感受": "Tasting notes",
	"餐前与餐后": "Before and after",
	"餐前 %d": "Before %d",
	"餐后 %d，变化 %+d": "After %d (%+d)",
	"本单账目": "Bill",
	"餐费 ¥%.2f，小费 ¥%.2f，赔偿 ¥%.2f。": "Meal ¥%.2f · Tip ¥%.2f · Compensation ¥%.2f",
	"本单净收入 ¥%.2f；本班合计 ¥%.2f。": "Earned ¥%.2f · Shift total ¥%.2f",
	"点单：《%s》，与菜谱实材匹配 %d%%。": "Ordered %s · Ingredient match %d%%",
	"给客人回一句": "Leave a reply",
	"写给这位客人的回复……": "Write a note to your guest…",
	"保存回复": "Save reply",
	"继续招待下一位": "Next guest",
	"把这道菜写入菜谱": "Write down this recipe",
	"厨房手作：留住这一餐": "A page for your cookbook",
	"收进我的菜谱": "Save to my cookbook",
	"保存修改": "Save changes",
	"另存为新菜谱": "Save as a new recipe",
	"先收起纸页": "Put the page away",
	"食客": "Guest",
	"谢谢招待。": "Thank you for the meal.",
	"满意地点点头": "Nods, pleased.",
	"放慢了筷子": "Slows down for a moment.",
	"把筷子轻轻放下": "Sets the chopsticks down.",
	"眼睛一下亮了": "Their eyes light up.",
	"歪着头又尝了一口": "Tilts their head and takes another bite.",
	"笑容停了一拍": "Their smile falters.",
	"细细咀嚼，点了点头": "Chews slowly, then nods.",
	"皱眉回味了一下": "Pauses to taste it again.",
	"夹起一口，又放回盘里": "Picks up a piece, then puts it back.",
	"饭店老板": "Restaurant owner",
	"卖菜兼罐头摊摊主": "Vegetable and preserves seller",
	"邮局 / 书信事务所老板": "Postmaster",
	"唱片店店主": "Record shop owner",
	"夜间常遇的居民": "A familiar face after dark",
	"书店老板": "Bookseller",
	"社区中心常客": "Community centre regular",
	"社区居民": "Neighbour",
	"塔罗店店主": "Tarot shop owner",
	"观景台常客": "Lookout regular",
	"下棋摊常客": "Chess stall regular",
	"带狗散步的邻居": "Neighbour out walking the dog",
	"给这一页取个名字……": "Name this recipe…",
	"写下海报的题目……": "Give your poster a title…",
	"做法、灵感，或留给下一位主厨的话……": "Write your method or a note for the next cook…",
	"在这里署名": "Sign here",
	"把这一餐，留在纸上": "Make a recipe page",
	"拿起一支笔，或拖一张小贴纸。": "Pick a pen or drag a sticker.",
	"移动素材": "Move",
	"画笔涂鸦": "Draw",
	"纸上写字": "Write",
	"剪出形状": "Cut",
	"细笔": "Fine",
	"铅笔": "Pencil",
	"宽笔": "Broad",
	"选择笔触粗细，在纸上按住拖动": "Choose a pen, then draw on the page",
	"小贴纸": "Stickers", "食材": "Ingredients",
	"星星": "Star",
	"爱心": "Heart",
	"叶子": "Leaf",
	"小花": "Flower",
	"柠檬": "Lemon",
	"太阳": "Sun",
	"波点": "Dots",
	"棋盘格": "Checks",
	"波浪": "Waves",
	"胶带": "Tape",
	"这一餐的材料，拖到纸上": "Drag an ingredient onto the page",
	"料理照片": "Dish photo",
	"这一页，由你写下": "Signed by",
	"加入料理照片": "Add dish photo",
	"导入照片": "Import photo",
	"撤销": "Undo",
	"复制": "Copy",
	"删除": "Delete",
	"移到底层": "To back",
	"恢复原图": "Restore",
	"重做": "Redo",
	"双击字迹可改写，拖动边角调整大小与方向": "Double-click to edit. Drag a corner to resize or turn.",
	"素材颜色": "Colour",
	"画笔颜色": "Ink",
	"长": "Length",
	"宽": "Width",
	"主厨": "Chef",
	"用完关火。": "Turn off the heat.",
	"我更喜欢切成小块，这份还得自己动刀。": "I'd cut this a little smaller next time.",
	"接着写刚才那一页。收进菜谱后会永久保存。": "Your draft is here. Save it to keep it in your cookbook.",
	"还有食物没装盘。点击餐具，把本单料理装好后再出餐。": "There's food in the pan. Put it on the plate before serving.",
	"这圈焦边好！就是这口脆香，我专门为它来的。": "That's the crunch I came for.",
	"外面焦了，里面也得熟。我爱锅巴，可不爱夹生。": "I like a crisp crust, but it still needs to cook inside.",
	"焦边对了，这个甜味可不对我的路数。": "The edges are right. The sweetness isn't for me.",
	"别把焦边泡软了，我就是来吃它的。": "Go easy on the sauce. I came for those crisp edges.",
	"材料挑得合意，下回再给它一点焦边。": "Good choice of ingredients. I'd give them a little more time to crisp up.",
	"这顿够香！来，把锅底的也留给我。": "That smells wonderful. Save me the bits from the bottom!",
	"做得太温柔了！我那口焦香还没出来呢。": "A bit gentle for me. Where's that toasted edge?",
	"这个搭配有点远，我还是惦记锅巴。": "That's quite a pairing. I'll have the crust next time.",
	"今天加班已经够火大了，这口也焦了。": "I've had a long shift. I think this has had one too.",
	"我能等，真的。再给它一点在锅里的时间吧。": "I can wait. Give it a little longer in the pan.",
	"我只是想安安稳稳吃顿饭，这口有点为难我。": "I just wanted something easy to eat after work.",
	"主厨，今天是酱料替食材上班吗？": "Chef, is the sauce doing the whole shift today?",
	"这份创意，我下班后的脑袋暂时接不住。": "I'll need a fresh head for that combination.",
	"嗯，就是这个味道。今天总算有件顺心的事。": "That's just what I wanted. One thing went right today.",
	"吃完有力气回家了。谢谢，主厨。": "That'll get me home. Thanks, chef.",
	"能填饱肚子。要是再合口一点，今天就圆满了。": "It fills the gap. I could have done with a little more flavour.",
	"焦香和焦苦，只差你晚关火的那一会儿。": "A moment less on the heat and that bitterness would have been a lovely toastiness.",
	"别急着端出来。筷子能夹起，不等于火候到了。": "Give it time. I can pick it up, but the centre's still raw.",
	"我这张嘴有些固执，这个味道实在不对路。": "My tastes are rather set. This one isn't for me.",
	"调味是托住食材，怎么反倒把主角压下去了？": "The seasoning should bring out the ingredients. Where have they gone?",
	"心思是新的，味道还得再琢磨。": "An interesting idea. The flavours still need some work.",
	"嗯，这一口鲜味抓住了。坐下来，咱们可以聊聊这道菜。": "There's that savoury note. Sit down and tell me how you did it.",
	"火候和搭配都有分寸，这顿饭值得慢慢吃。": "You've cooked it with care. This deserves to be eaten slowly.",
	"有想法，但离让人放下筷子还惦记着，差一点。": "I like the idea. I wonder if I'll remember it tomorrow.",
	"哇，这次直接探索到了焦炭星球！下次换个目的地？": "Well, we've landed on planet charcoal! Somewhere else next time?",
	"我想冒险，但不是和没熟的食材比胆量呀！": "I like an adventure, but raw food is pushing it!",
	"这个组合我也有点招架不住，今天算你赢。": "Even I can't handle that combination. You win.",
	"等等，这是酱料浴池？食材快出来打个招呼！": "Is that a sauce bath? I can hardly find the food!",
	"居然能这样搭！先别告诉我配方，让我再猜一口！": "Don't tell me what's in it yet. Let me guess again!",
	"对对对，就是这种没见过的主意！给这道菜起个响亮的名字吧！": "Now that's an idea! What are you calling it?",
	"好吃是好吃，可我带来的好奇心还没吃饱！": "It's good! Have you got something even stranger?",
	"这也太守规矩了吧！下次让我见识你的脑洞。": "Playing it safe today? Surprise me next time!",
	"本来想吃得轻快一点，这股焦味有点重。": "I was hoping for something lighter. The burnt taste is a bit much.",
	"这口还没准备好出锅吧？我可以再等一会儿。": "It needs a little longer. I'm happy to wait.",
	"嗯……这个味道我不太行，我还是喜欢清爽一点的。": "That's a bit strong for me. I like things fresh.",
	"酱有点厚，把食材本来的味道都盖住啦。": "The sauce is covering up the ingredients.",
	"这口转弯太突然，我还是想走清爽那条路。": "That was quite a turn. I'd rather keep it simple.",
	"这一口清清爽爽的，像散步时刚好吹来一阵风。": "That's as fresh as a breeze on my walk.",
	"不费劲就能吃完的一餐，挺舒服的。": "I could eat the whole plate quite happily.",
	"还可以，不过离我想吃的那口清爽差了一点。": "It's fine. I was hoping for something a little fresher.",
	"锅热，手就得跟上。这个焦边已经收不回来了。": "The pan was hot. You needed to catch it before those edges burned.",
	"这份火候还欠着，出锅早了。": "This came off the heat a little early.",
	"这味道把我想吃的鲜味带跑了。": "Something's drowning out the savoury flavour I wanted.",
	"下调料的时候手收一点，别让酱抢了整口锅。": "A lighter hand with the sauce next time.",
	"搭配够大胆，得再想想怎么让味道接得上。": "Bold pairing. Now find a way to bring those flavours together.",
	"鲜味出来了。看得出这锅你有照顾到。": "There's the flavour. You kept a good eye on the pan.",
	"这口可以。做饭的人知道，稳稳做好也不容易。": "Nicely cooked. I know what it takes to get it like that.",
	"流程走完了，味道还没到位。再试一锅。": "The steps are there. Have another go at the flavour.",
	"呜，这口的焦味把期待里的甜都挤走了。": "All I can taste is the burnt bit. I was looking forward to something sweet.",
	"好吃的东西值得等，要不再煮一会儿？": "Good things are worth waiting for. A little longer?",
	"这个味道有点凶，我想要的明明是软乎乎的那种。": "It's a bit fierce. I wanted something soft.",
	"这么多酱呀，食材都快藏起来了。": "That's a lot of sauce. The food's hiding in there.",
	"这份惊喜有点太大啦，我先缓一缓。": "That's quite a surprise. Give me a minute.",
	"是我盼着的那一口！今天的小奖励就是它了。": "Just the bite I wanted. My little treat for today.",
	"吃到最后一口还挺舍不得，下次还来。": "I'm sorry that's the last bite. I'll come back.",
	"还差一点让我眼睛亮起来的味道。": "It's missing that little something I was hoping for.",
	"烧焦。不是我说的那种黑暗料理。": "Burnt. Not what I meant by a dark dish.",
	"没熟。怪，和省略步骤，是两回事。": "Raw. Strange cooking still needs cooking.",
	"这口不在我的探索范围内。": "Outside my field of inquiry.",
	"酱很多。悬念很少。": "Plenty of sauce. Little mystery.",
	"有意思。配方留着。下次我还点。": "Interesting. Keep the recipe. I'll order it again.",
	"这口值得我摘下墨镜。": "Worth taking my sunglasses off for.",
	"正常。过于正常。": "Normal. Very normal.",
	"我绕了半座城，不是为了吃熟悉的东西。": "I didn't walk across town for something familiar.",
	"像拍照曝光过头了，焦边把原来的颜色都盖住了。": "Like an overexposed photograph. The burnt edges hide all the colour.",
	"这口还早了些，火候再等一会儿。": "A little soon. Let it cook a while.",
	"这个味道太冲，安静的部分都找不到了。": "The strong flavour drowns out the quieter ones.",
	"酱太密，食材的层次看不清。": "The sauce is so thick I can't taste the layers.",
	"清楚又轻快，像今晚抬头看见的那片天空。": "Clear and light, like the sky tonight.",
	"这份刚刚好，我想慢慢吃完。": "Just right. I'll take my time with this.",
	"能吃，不过还少一点让我记住的细节。": "It's fine, but there's nothing to take home with me.",
	"这个组合像陌生的星图，我再尝一口。": "An unfamiliar constellation. I'll have another bite.",
	"这步火下重啦，棋还能悔，锅里的焦味可退不回去。": "A heavy move with the heat. You can't take that one back.",
	"别急着落子，里面还没熟呢。": "Don't play your move yet. The centre's still raw.",
	"这个味道把好棋走歪了。": "That flavour took the game in the wrong direction.",
	"调料一下得太满，主角没地方走啦。": "You've filled the board with sauce. No room for the main ingredient!",
	"这一步有想法，我还想再试一口！": "Clever move! Let me try that again.",
	"有趣又好吃，这局算我输了。": "Good fun and good food. You win this one.",
	"开局稳稳的，下一步再大胆点？": "A safe opening. Try a bolder move next time?",
	"没想到能这么搭，这像一步妙手。": "I didn't see that pairing coming. Nicely played.",
	"遛完狗闻着香进来，结果焦味比饭香先到了。": "I followed my nose in after our walk. The first thing I smell is burning.",
	"这份还没熟，先让它在锅里多待一会儿。": "It still needs time in the pan.",
	"有点太刺激，我还是想吃清爽些的。": "A little strong for me. I'd like something fresh.",
	"酱盖住了食材，我都快分不清它们了。": "There's so much sauce I can hardly tell the ingredients apart.",
	"散步回来吃这口，舒服。": "Just the thing after a walk.",
	"吃好了，等会儿还能再陪狗走一段。": "That hit the spot. I've got another walk in me now.",
	"能填饱肚子，下次试点更鲜明的味道。": "I'm full. A little more flavour next time?",
	"这比我上回游戏里见的组合还意外。": "That's more unexpected than the combinations in my game!",
	"这口有些焦苦，下次早一点关火就好了。": "A little bitter. Take it off the heat sooner next time.",
	"我不着急，再做熟一点吧。": "I'm in no hurry. Let it cook through.",
	"这里面有我不爱吃的味道。": "There's a flavour in here I don't really like.",
	"调料多了些，我还是想吃到食材自己的味道。": "A little less seasoning would let me taste the food.",
	"这搭配有点超出我的接受范围。": "That's an unusual combination. It's not really for me.",
	"刚好有我喜欢的味道，这一餐吃得舒心。": "There's a flavour I love. That was a lovely meal.",
	"吃得挺满足，谢谢招待。": "I'm full and happy. Thank you.",
	"今天这份没有特别合我口味，下次再试试吧。": "It wasn't quite my thing today. I'll try again next time.",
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
	"趁热端上。想做汤的话，等锅里的汤热了再用汤碗盛。":"Serve it while it is warm. For soup, heat the broth before ladling it into a bowl.",
	"让清鲜的食材做主味，少加一点调料。":"Let fresh ingredients lead. Go easy on the seasoning.",
	"用本身带甜味的食材，酱汁少一点。":"Choose naturally sweet food and go easy on the sauce.",
	"碗里的汤还是热的。":"The broth is still warm.",
	"碗里的汤摸着有些凉。":"The broth feels cool.",
	"让客人分开尝两口。可以分开放食材，也可以只给一边淋酱。":"Let them taste two bites separately. Split up the food or drizzle just one side.",
	"逆时针":"Turn left",
	"顺时针":"Turn right",
	"清除酱汁":"Wipe sauce",
	"这瓶酱已经挤完了。":"The bottle is empty.",
	"盘里的酱已经有 120 ml 了。":"There’s already 120 ml of sauce on the dish.",
	"先从调料架取出有余量的酱瓶，再给成品淋酱。":"Take a bottle with some sauce left before you drizzle.",
	"成品最多保留 24 笔酱汁，可清除后重淋。":"There’s no room for another drizzle. Wipe the dish to start again.",
	"拖动食物；按钮或滚轮旋转。\n先从架上取出酱瓶，淋酱会扣瓶内余量。\n淋酱时按住鼠标，松手停止。":"Drag a piece to place it. Scroll to turn it.\nWith a sauce bottle from the shelf, hold to drizzle and release to stop.",
	"拍照并交给顾客":"Photo & serve",
	"拍照并加入菜谱":"Save recipe photo",
	"完成摆盘，回厨房":"Back to the stove",
	"里面还没熟。回锅再煮一会儿。":"Still raw in the middle. Give it a little longer.",
	"回锅再煮":"Back in the pan",
	"照样端上去":"Serve anyway",
	"照片没有生成，请再试一次。":"The photo did not develop. Try again.",
	"已换成平盘。":"Plate ready.",
	"已换成汤碗，可以盛汤。":"Bowl ready for broth.",
	"从锅里盛出 %.0f ml 汤；碗中共 %.0f ml。":"Added %.0f ml of broth. The bowl holds %.0f ml.",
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
	const ARRIVAL_SUFFIX := " 来了，聊聊再决定今晚的主厨推荐。"
	if text.ends_with(ARRIVAL_SUFFIX):
		return "%s is here. Ask what they'd like before choosing tonight's special." % english(text.trim_suffix(ARRIVAL_SUFFIX))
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
	if SERVING.has(text): return SERVING[text]
	if text.contains(" · "):
		var parts=text.split(" · ",true,1)
		if COOKING.has(parts[1]):return parts[0]+" · "+COOKING[parts[1]]
	if text.begins_with("全部装盘（") and text.ends_with(" 块）"):
		return "Plate all (%s pieces)" % text.trim_prefix("全部装盘（").trim_suffix(" 块）")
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

# Only the ingredient names and measurements vary in these archived tasting notes.
const REVIEW_LINES := {
	"^还有上一锅留下的(.+)味；两道菜之间把空锅擦洗一下会更清爽。$": "I can taste {0} from the last dish. Wash the empty pan between meals.",
	"^(.+)已经焦了，苦味很明显。$": "The {0} tastes burnt and bitter.",
	"^(.+)还没熟透，再给一点火候会更好。$": "The {0} needs a little longer in the pan.",
	"^(.+)碰到了我的忌口，这口没法喜欢。$": "I usually avoid {0}.",
	"^(.+)的焦边正合我的偏好。$": "I like those crisp edges on the {0}.",
	"^(.+)大约加了([0-9]+)毫升，盖过了食材本身。$": "About {1} ml of {0} was more than this dish needed.",
	"^(.+)加了不少，整份里用了([0-9]+)份调料。$": "I can taste the {0}. The dish has {1} portions of seasoning.",
	"^(.+)这个组合够出乎意料，我喜欢。$": "I never expected {0} together. I like it.",
	"^(.+)这个组合对我来说太奇怪了。$": "The combination of {0} is a little strange for me.",
	"^(.+)有我喜欢的味道。$": "I like the flavour of the {0}.",
	"^另外，(.+)也不是我喜欢的口味。$": "I'm not especially fond of {0}, either.",
	"^不过选了(.+)，口味方向是对的。$": "I do like your choice of {0}, though.",
}
static var review_patterns: Array[RegEx] = []

static func english_review(line: String, ingredient_names: Dictionary) -> String:
	if review_patterns.is_empty():
		for pattern: String in REVIEW_LINES:
			review_patterns.append(RegEx.create_from_string(pattern))
	for pattern in review_patterns:
		var matched := pattern.search(line)
		if not matched: continue
		var values: Array[String] = []
		for i in range(1, matched.get_group_count() + 1):
			var names := matched.get_string(i).split("、")
			for j in names.size():
				names[j] = str(ingredient_names.get(names[j], english(names[j]))).to_lower()
			values.append(" and ".join(names))
		return str(REVIEW_LINES[pattern.get_pattern()]).format(values)
	return english(line)
