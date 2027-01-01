extends RefCounted

const Thermal = preload("res://modules/restaurant/domain/food_thermal.gd")
const WARM_C := 45.0
const SOUP_TASTE_ML := 70.0
## New cooking dialogue, not authored correspondence. No single recipe solves a brief.
const REQUESTS := {
	"beetman": [
		["surprise", "我摊上还空着一格，想添个新口味的罐头。你给我做份怪的，越怪越好。", "I’ve got an empty spot on the shelf. I need a new flavour for my tins. The stranger the better."],
		["surprise", "我连罐头纸都裁好了，里头装什么还没想好。挑两样不搭的给我尝尝？", "I’ve cut the labels already. Still no idea what goes in the tins. Pick two things that don’t go together?"],
		["surprise", "这回我想试试怪味罐头。先别说放了什么，我猜。", "I want to try something unusual for my next tin. Don’t tell me what’s in it. I’ll guess."]],
	"mossner": [
		["free", "今天你想吃什么？给我也做一份。", "What would you have today? Make me one too."],
		["comfort", "信还没分完。我坐一会儿，吃口热的。", "Still more letters to sort. I'll sit here for something warm."],
		["recipe", "上回你写进菜谱的那道，还做吗？", "Do you still make that dish you put in your recipe book?"]],
	"xanni": [
		["surprise", "唱片听了一整天，换你给我一点新东西。", "I've had records on all day. Your turn to show me something new."],
		["free", "你随便做。我把这首听完。", "Make whatever you like. I'll finish this track."],
		["contrast", "想吃一口一个样的。别全拌匀。", "I'd like each bite to be different. Don't mix it all together."]],
	"chenyuan": [
		["comfort", "饿了。软一点的，拿勺子就能吃最好。", "I'm hungry. Something soft I can eat with a spoon would be nice."],
		["free", "今天不想选。你替我选吧。", "I don't feel like choosing today. You pick."],
		["comfort", "锅里要是有热的，给我盛一点。", "If there's something warm in the pan, I'll have some."]],
	"maya": [
		["free", "书看到一半，饭倒忘了。你手边有什么？", "Halfway through a book. Forgot about lunch. What have you got?"],
		["fresh", "刚才那杯茶太浓了，想吃点清爽的。", "That last tea was too strong. Something fresh, please."],
		["contrast", "一盘里能有两种不一样的味道吗？", "Could I have two different tastes on one plate?"]],
	"mingming": [
		["palette", "你看我今天这身，能做成一盘菜吗？", "Could you turn what I'm wearing into a plate of food?"],
		["free", "你摆得好看一点，我想画下来。", "Arrange it nicely? I'd like to draw it."],
		["sweet", "想吃点带甜味的，不用特地做甜品。", "Something a little sweet. It doesn't have to be a dessert."]],
	"zhou_xiaoliu": [
		["palette", "今天不画画了。借你的盘子配个色？", "No painting today. Could we try some colours on your plate?"],
		["contrast", "切得不一样也挺好，别为了整齐全切碎了。", "Different shapes are fine. No need to chop everything to match."],
		["free", "你想做什么就做什么。我坐这儿看看。", "Cook whatever you fancy. I'll sit here and watch."]],
	"xia_touming": [
		["surprise", "今天不抽牌，你帮我挑。猜猜我会不会喜欢。", "No cards today. You choose. See if you can guess what I'd like."],
		["free", "这次不问结果了。等端上来再看。", "I won't ask how this turns out. I'll see when it arrives."],
		["contrast", "看着一样，吃起来不一样。能试试吗？", "Could two things look alike but taste different? Want to try?"]],
	"yuxingqing": [
		["palette", "摆一小片夜空给我看看？", "Could you put a bit of night sky on a plate?"],
		["comfort", "山上风大。来点热的就行。", "It's windy up the hill. Something warm will do."],
		["free", "我坐窗边。你慢慢做。", "I'll sit by the window. Take your time."]],
	"naonao": [
		["contrast", "能摆得让我一口一口挑着吃吗？", "Could you arrange it so I can pick my way round the plate?"],
		["surprise", "给我一个没吃过的组合。", "Give me a combination I haven't tried."],
		["free", "刚才输了一局。吃什么这事，听你的。", "Lost that last game. I'll leave lunch up to you."]],
	"wu_wu": [
		["fresh", "刚走了一大圈。想吃点清爽的。", "We've been on a long walk. Something fresh would be good."],
		["free", "这是给我吃的，狗已经吃过了。你看着做。", "This one's for me. The dog's already eaten. You choose."],
		["comfort", "回去还得走一段，吃点热的再走。", "Still a walk home. Something warm before I go."]]
}

static func apply(guest: Dictionary, day: int, english: bool) -> void:
	var options: Array = REQUESTS.get(str(guest.get("id", "")), [])
	if options.is_empty(): return
	var slot := posmod(day - 1, options.size())
	var request: Array = options[slot]
	# The fifth day otherwise repeats her second-day order. Keep days 1–4.
	if guest.id=="naonao" and day==5:
		request=["pungent","来份臭袜子味的！哎，袜子别放。洋葱加奶酪，隔着窗都闻得到的那种。","Something that smells like old socks! Hold the socks. Onion and cheese, strong enough to smell through the window."]
	guest["brief_kind"] = request[0]
	guest["brief_en"] = english
	guest["quote"] = request[2 if english else 1]
	# These are the request, not an invitation to expose hidden ingredient scores.
	guest["today_story"] = guest.quote
	guest.erase("ordered_recipe")
	if guest.id == "beetman":
		guest.kind = "adventurous"
		guest.likes_burnt = false
		guest.cut_preference = ""
		guest.review_voice = "deadpan"
		guest["guess_ingredients"] = slot == 2  # “先别说放了什么，我猜。”

static func first_orders(customers: Array, english: bool) -> Array[Dictionary]:
	var orders: Array[Dictionary] = []
	for id: String in ["chenyuan", "maya"]:
		for customer: Dictionary in customers:
			if customer.id != id:
				continue
			var guest := customer.duplicate(true)
			var hot := id == "chenyuan"
			guest.brief_kind = "comfort" if hot else "fresh"
			guest.brief_en = english
			guest.quote = ("Something hot, please. Soup would be lovely." if english else "想吃点热乎的，有汤更好。") if hot else ("Something fresh, with a light hand on the sauce." if english else "想吃点清爽的，酱放少一点。")
			guest.today_story = guest.quote
			guest.erase("ordered_recipe")
			orders.append(guest)
			break
	return orders

static func conversation(guest: Dictionary, turn: int) -> String:
	if turn % 2 == 0: return str(guest.quote)
	var en: bool = guest.get("brief_en", false)
	var kind := str(guest.get("brief_kind", "free"))
	if kind == "recipe" and guest.has("ordered_recipe"):
		return ("The one called ‘%s’. You can change it." if en else "就是《%s》那道。换个做法也行。") % guest.ordered_recipe.get("title", "")
	var lines := {
		"pungent": ["洋葱和奶酪都要。要是有蓝纹奶酪，单吃那个也行。","Onion and cheese together. Or just blue cheese, if you have some."],
		"surprise": ["先别告诉我放了什么，我尝尝。", "Let me taste it before you tell me what's in it."],
		"palette": ["颜色、形状都行，我想看看你怎么摆。", "Colours, shapes—I'd like to see how you arrange it."],
		"contrast": ["分开放就好，我自己挑着吃。", "Keep them separate. I'll pick what to try."],
		"comfort": ["不着急，做熟了趁热端来。有热汤也好。", "Take your time. Bring it while it is still warm. Soup would be nice too."],
		"fresh": ["调料别全盖上去，留点食材的味道。", "Go easy on the sauce. Leave me something to taste."],
		"sweet": ["有自然的甜味就够了，酱少一点。", "Something naturally sweet will do. Go easy on the sauce."],
		"free": ["你挑吧，我等着尝。", "You pick. I'm looking forward to it."]}
	return lines.get(kind, lines.free)[1 if en else 0]

## Look at the finished plate: two groups of bites, or sauce that reaches
## food on only one side. The middle is shared so a tight pile doesn't qualify.
static func plate_contrast(snapshot: Dictionary, catalog: Dictionary) -> String:
	var placed: Array[Dictionary] = []
	for item: Dictionary in snapshot.get("ingredients", []):
		var id := str(item.get("id", ""))
		var food: Dictionary = catalog.get(id, {})
		var position: Array = item.get("plate_position", [])
		if position.size() == 2 and not food.is_empty() and str(food.get("dispense_mode", "")).is_empty() and food.get("category", "") != "seasoning":
			placed.append({"id": id, "position": Vector2(float(position[0]), float(position[1]))})
	if placed.size() < 2:
		return ""

	var sauce_points := PackedVector2Array()
	for stroke: Dictionary in snapshot.get("presentation", {}).get("strokes", []):
		if float(stroke.get("amount_ml", 0.0)) < 0.75:
			continue
		for point: Array in stroke.get("points", []):
			sauce_points.append(Vector2(float(point[0]), float(point[1])))

	# Either orientation can separate two flavours. A bowl of broth shares
	# the seasoning between bites, so a dish with broth uses only the food layout.
	var separated_ingredients := false
	for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		var flavours := [{}, {}]
		var dressed := [false, false]
		var shared_middle := false
		for bite in placed:
			var distance: float = bite.position.dot(axis)
			if absf(distance) < 0.18:
				shared_middle = true
				continue
			var side := int(distance > 0.0)
			flavours[side][bite.id] = true
			for point in sauce_points:
				if bite.position.distance_squared_to(point) <= 0.24 * 0.24:
					dressed[side] = true
					break
		if shared_middle or flavours[0].is_empty() or flavours[1].is_empty():
			continue
		if float(snapshot.get("water_ml", 0.0)) <= 0.001 and dressed[0] != dressed[1]:
			return "sauce"
		if flavours[0] != flavours[1]:
			separated_ingredients = true
	return "ingredients" if separated_ingredients else ""

# Use the same colour groups at the shelf and at the first bite.
static func colour_group(definition: Dictionary) -> int:
	var colour := Color(str(definition.get("color", "cccccc")))
	return roundi(colour.h * 8.0)

static func plating_hint(guest: Dictionary) -> String:
	match guest.get("brief_kind", ""):
		"contrast": return "两边摆不同食材。没盛汤时，也可以只给一边淋酱。"
		"comfort": return "趁热端上。盛汤先选「汤碗」，再点「从锅盛汤」。"
		"fresh": return "让清鲜的食材做主味，少加一点调料。"
		"sweet": return "用本身带甜味的食材，酱汁少一点。"
	return ""

# Taste only what will be served. Water still in the pan does not warm a dry plate.
static func warm_serving(foods: Array, catalog: Dictionary, broth_ml: float, broth_c: float) -> bool:
	if broth_ml >= SOUP_TASTE_ML:
		return broth_c >= WARM_C
	var total_kg := 0.0
	var weighted_c := 0.0
	for item: Dictionary in foods:
		var definition: Dictionary = catalog.get(str(item.get("id", "")), {})
		if definition.is_empty() or definition.get("category", "") == "seasoning" or not str(definition.get("dispense_mode", "")).is_empty():
			continue
		var mass := maxf(0.0, float(item.get("mass_kg", 0.15)))
		total_kg += mass
		weighted_c += mass * float(item.get("thermal", {}).get("core_c", 22.0))
	return total_kg > 0.0 and weighted_c / total_kg >= WARM_C

# Keep the reaction tied to a bite the guest could actually take. In
# particular, a raw or burnt piece need not be the main ingredient.
static func _problem_line(reason: String, foods: Array, catalog: Dictionary, who: String) -> Array:
	if reason == "seasoning":
		var most := 0.0
		var flavour := ""
		var amounts := {}
		for item: Dictionary in foods:
			var id := str(item.get("id", ""))
			if str(catalog.get(id, {}).get("dispense_mode", "")).is_empty(): continue
			var ml := float(item.get("liquid_state", {}).get("volume_ml", item.get("amount_ml", 0.0)))
			amounts[id] = float(amounts.get(id, 0.0)) + ml
			if float(amounts[id]) > most:
				most = amounts[id]
				flavour = id
		match flavour:
			"vinegar": return ["好酸，醋放多了吧？", "Ooh, that's sour. How much vinegar went in?"]
			"salt", "soy_sauce": return ["有点咸，我得喝口水。", "That's salty. I need some water."]
			"oil", "sesame_oil": return ["吃了两口就有点腻了。", "It's a bit oily for me."]
			"sugar": return ["太甜了，吃两口就够了。", "A couple of bites is plenty. It's so sweet."]
			"pepper", "mustard", "chili_sauce": return ["呛着我了。", "Oof, that went straight up my nose."]
		return ["味儿太重了。", "That's a bit strong for me."]
	for item: Dictionary in foods:
		var id := str(item.get("id", ""))
		if reason == "raw" and catalog.get(id, {}).get("needs_cook", false) and not Thermal.is_cooked(item):
			match id:
				"potato": return ["这土豆还有点硬，没熟透吧？", "This potato's still crunchy in the middle."]
				"chicken", "beef", "pork": return ["等等，这块肉中间还是生的。", "Hang on, this piece is raw in the middle."]
				"mushroom": return ["这蘑菇好像没熟透。", "I don't think these mushrooms are cooked through."]
				"shrimp": return ["这虾还没熟吧？", "Is this shrimp still raw?"]
				"egg": return ["这蛋还没熟呢。", "This egg's still raw."]
		if reason == "burnt" and Thermal.is_scorched(item):
			match id:
				"onion": return ["洋葱有点糊了，吃着发苦。", "The onion's burnt. It's gone bitter."]
				"potato": return ["这块土豆有点糊。", "This bit of potato's burnt."]
				"egg": return ["鸡蛋有点煎糊了。", "The egg's a little burnt."]
	if reason == "raw":
		return ["这块还没熟，我先搁旁边了。", "This bit's still raw. I'll leave it."] if who == "chenyuan" else ["咦，里头还是生的。", "Oh, it's still raw inside."]
	match who:
		"xanni": return ["我说怎么有股糊味儿。", "So that's what I could smell burning."]
		"naonao": return ["好苦！这块我不吃了。", "Ugh, that's bitter!"]
		"chenyuan": return ["这块糊了，我就不吃了。", "I'll leave this bit. It's burnt."]
	return ["这块有点苦。", "This bit tastes bitter."]

static func _warm_words(ids: Dictionary, who: String, soup: bool, warm: bool) -> Array:
	if not warm:
		if soup: return ["汤都凉了。", "The soup's gone cold."]
		return ["怎么都凉了？", "Oh, it's gone cold."]
	if soup:
		if ids.has("tomato"): return ["这汤酸酸的，挺开胃。", "I like that little bit of tang in the soup."]
		if ids.has("mushroom"): return ["这蘑菇汤真鲜。", "The mushrooms make such a good broth."]
		if ids.has("carrot"): return ["这汤喝着还有点甜呢。", "There's a little sweetness to the soup."]
		if ids.has("potato"): return ["汤还有吗？再来半碗就行。", "Any soup left? Just half a bowl."]
		return ["喝完暖和多了。", "I needed that hot soup."]
	if ids.has("mushroom"): return ["蘑菇趁热吃真香。", "I love mushrooms straight from the pan."]
	if ids.has("potato"): return ["土豆还是得趁热吃。", "Potatoes are so good straight out of the pan."]
	if ids.has("pumpkin"): return ["南瓜真甜。", "That pumpkin's so sweet."]
	if ids.has("carrot"): return ["这胡萝卜哪儿买的？真甜。", "Where'd you get these carrots? They're so sweet."]
	if who == "yuxingqing": return ["可算吃上热乎的了。", "Finally, a hot meal."]
	return ["嗯，吃点热的舒服多了。", "A hot meal really hits the spot."]

static func _free_words(who: String, good: bool, ids: Dictionary) -> Array:
	if not good:
		match who:
			"naonao": return ["还行吧，我吃饱了。", "It was okay. I'm full."]
			"maya", "chenyuan": return ["我吃这些就够了，谢谢。", "That's plenty for me, thanks."]
		return ["还行。", "It was okay."]
	match who:
		"mossner": return ["好吃。你给自己留了没？", "That's good. Did you save yourself some?"]
		"xanni": return ["一首歌都没听完，我就吃完了。", "I'm done already? The song's still playing."]
		"chenyuan": return ["下回还让你挑。", "You can pick for me next time, too."]
		"maya": return ["刚才饿得我一行字看了三遍。", "I was so hungry I read the same line three times."]
		"mingming": return ["我光顾着吃，忘了画了。", "Oh, I forgot to draw it before I dug in."]
		"zhou_xiaoliu": return ["刚才看你做就馋了。", "I was getting hungry just watching you cook."]
		"xia_touming":
			if ids.has("mushroom"): return ["蘑菇我还能再吃点儿。", "I could go for a few more mushrooms."]
			return ["嗯，好吃。", "Mm, that's good."]
		"naonao": return ["吃饱了！我得把刚才那局赢回来。", "Right, I'm full. Time for a rematch!"]
		"wu_wu": return ["还好没分它一半。", "Glad I didn't split it with the dog."]
		"yuxingqing": return ["咦？我还以为剩了一口呢。", "Oh, I thought I had one bite left."]
	return ["好吃，谢谢。", "That was good, thanks."]

## Returns whether the plate met a request with a gameplay bonus.
static func review(snapshot: Dictionary, guest: Dictionary, catalog: Dictionary, result: Dictionary) -> bool:
	var en: bool = guest.get("brief_en", false)
	# React to the food that is there, without a lecture or a hidden shopping list.
	var physical := str(result.get("reason", ""))
	if bool(snapshot.get("burnt", false)):
		physical = "burnt"
	elif int(snapshot.get("raw_count", 0)) > 0:
		physical = "raw"
	if physical in ["raw", "burnt", "seasoning"]:
		result.reason = physical
		result.feedback_pair = _problem_line(physical, snapshot.get("ingredients", []), catalog, str(guest.get("id", "")))
		result.feedback = result.feedback_pair[int(en)]
		result.detail = ""
		return false
	var ids: Dictionary = {}
	var dry_edge := false
	var set_egg := false
	var kind := str(guest.get("brief_kind", "free"))
	var colours: Dictionary = {}
	var food_mass := 0.0
	var fresh_mass := 0.0
	var sweet_mass := 0.0
	for item: Dictionary in snapshot.get("ingredients", []):
		var id := str(item.get("id", ""))
		var definition: Dictionary = catalog.get(id, {})
		if definition.is_empty() or definition.get("category", "") == "seasoning" or not str(definition.get("dispense_mode", "")).is_empty():
			continue
		var mass := maxf(0.0, float(item.get("mass_kg", 0.15)))
		var tags: Array = definition.get("tags", [])
		food_mass += mass
		# A lightly dressed mild protein can carry a light order on its own.
		# Keep sweet, rich and starchy sides out of this allowance.
		if "fresh" in tags or ("mild" in tags and ("protein" in tags or "plant_protein" in tags) and "rich" not in tags):
			fresh_mass += mass
		if "sweet" in tags:
			sweet_mass += mass
		ids[id] = true
		var state: Dictionary = item.get("thermal", {})
		var marks: Array = state.get("char", [0.0,0.0])
		dry_edge = dry_edge or (marks.size()>=2 and maxf(float(marks[0]),float(marks[1]))>.03)
		set_egg = set_egg or (id=="egg" and float(state.get("egg_white_set",0))>=.95 and float(state.get("egg_yolk_set",0))<.90)
		if kind == "palette":
			colours[colour_group(definition)] = true
	var matched := false
	var words: Array
	var curious:bool = kind in ["surprise","pungent"] or guest.get("kind","")=="adventurous"
	var unusual := float(snapshot.get("weirdness",0)) >= .48
	var who := str(guest.get("id", ""))
	if dry_edge:
		words = ["边上这儿有点硬，嚼不动。", "The edges are a bit tough to chew."] if who == "chenyuan" else ["边上有点硬。", "It's a bit tough around the edges."]
		result.reason = "overdone"
	elif kind=="pungent" and who=="naonao":
		var inedible:=false
		for id in ids:
			if "non_food" in catalog[id].get("tags",[]):inedible=true
		matched=not inedible and (ids.has("blue_cheese") or (ids.has("onion") and ids.has("cheese")))
		if inedible:words=["我只要那个味儿！换成洋葱和奶酪吧。","Just the smell! Let’s stick to onion and cheese."]
		elif matched:words=["对，就是这个味儿！先别开窗，我还没吃完。","That’s the smell! Don’t open the window yet. I’m still eating."]
		else:words=["还差点意思。洋葱和奶酪，得让它俩碰个面。","Almost. Let the onion and the cheese meet on the plate."]
	elif unusual and not curious:
		words = ["啊，这个味儿我吃不惯。", "Oh, I don't think this one's for me."]
		result.reason = "unexpected"
	elif kind == "surprise":
		var seasoned: bool = float(result.get("seasoning_ml", 0.0)) > 0.0 or not snapshot.get("presentation", {}).get("strokes", []).is_empty()
		if who == "beetman" and unusual:
			matched = true
			words = ["真做成罐头，我得给自己留两罐。", "If I do tin this, I'm keeping a couple for myself."]
		elif ids.size() > 2:
			matched = true
			words = ["我还以为这么多样放一起会串味儿。挺好吃的。", "I thought all those flavours would clash. This is good."]
		elif ids.size() == 2:
			matched = true
			match who:
				"beetman": words = ["你别说，这俩还挺搭。", "Those two go together surprisingly well."]
				"naonao": words = ["咦？分开吃还没这么好吃。", "Hey, they're better together!"]
				"xia_touming": words = ["你猜对了，我喜欢。", "You guessed right. I like it."]
				_: words = ["没想到这么搭。", "I wouldn't have put those together. They're good."]
		elif ids.size() == 1 and seasoned:
			words = ["这黄瓜怎么拌的？挺好吃的。", "What did you put on this cucumber? It's good."] if ids.has("cucumber") else ["你放了什么呀？我没尝出来。", "What did you put in this? I can't quite place it."]
		elif ids.has("cucumber"):
			words = ["就黄瓜呀？", "Just cucumber?"]
		else:
			words = ["就这一样啊？", "Is that it?"]
		if matched and guest.get("guess_ingredients", false):
			words = ["番茄我尝出来了。另一样呢？", "I got the tomato. What was the other one?"] if ids.size() == 2 and ids.has("tomato") else ["猜不出来，还是你说吧。", "I give up. What was in it?"]
	elif kind == "palette":
		matched = colours.size() >= 2
		if who == "mingming":
			words = ["我今天穿得有这么素吗？", "Is my outfit really that plain?"] if not matched else ["还真有点像我这身。", "It does look a bit like my outfit."]
		elif not matched:
			words = ["我还以为颜色会多一点呢。", "I thought there'd be more colour."]
		elif who == "zhou_xiaoliu":
			words = ["这几个颜色我回去也试试。", "I might try those colours together when I get home."]
		else:
			words = ["摆得真好看，都有点舍不得吃了。", "It's almost too pretty to eat."]
	elif kind == "comfort":
		var broth := float(snapshot.get("water_ml", 0.0))
		var broth_temperature := float(snapshot.get("presentation", {}).get("broth_c", 22.0))
		matched = warm_serving(snapshot.get("ingredients", []), catalog, broth, broth_temperature)
		words = _warm_words(ids, who, broth >= SOUP_TASTE_ML, matched)
	elif kind in ["fresh", "sweet"]:
		var sweet := kind == "sweet"
		var main_flavour_mass := sweet_mass if sweet else fresh_mass
		if food_mass > 0.0 and float(result.get("seasoning_ml", 0.0)) > maxf(4.0, food_mass * 55.0):
			words = ["味儿有点重，我吃不太惯。", "A little strong for me."]
		elif food_mass > 0.0 and main_flavour_mass >= food_mass * 0.4:
			matched = true
			if sweet:
				words = ["这胡萝卜怎么这么甜呀？", "How did you get the carrots so sweet?"] if ids.has("carrot") else ["甜丝丝的，我喜欢。", "Just a little sweet. I like it."]
			elif ids.has("tomato") and ids.has("mushroom"):
				words = ["蘑菇配着番茄吃还挺鲜的。", "I like the mushrooms with a bit of tomato."]
			elif ids.has("tomato"):
				words = ["我就爱吃这种带点酸的番茄。", "I love tomatoes with a bit of tang."]
			elif ids.has("cucumber"):
				words = ["还是黄瓜吃着清爽。", "That cucumber's so refreshing."]
			elif ids.has("tofu"):
				words = ["这豆腐咸淡正好。", "The tofu's seasoned just right."]
			else:
				words = ["嗯，挺清爽的。", "Nice and light."]
		else:
			words = ["我还以为会甜一点呢。", "I thought it'd be a little sweeter."] if sweet else ["我今天还是想吃清淡点儿。", "I was in the mood for something lighter."]
	elif kind == "contrast":
		var contrast := plate_contrast(snapshot, catalog)
		matched = not contrast.is_empty()
		match contrast:
			"sauce":
				words = ["我倒更喜欢没蘸酱的。", "I like the ones without sauce better."] if who == "maya" else ["还是蘸了酱的好吃。", "I like it better with the sauce."]
			"ingredients":
				words = ["我把喜欢的留到最后吃了。", "I saved the best bits for last."] if who == "naonao" else ["我更喜欢这边的。", "I liked this side better."]
			_:
				words = ["我怎么吃着都一个味儿？", "It all tasted pretty much the same to me."]
	else:
		words = _free_words(who, float(snapshot.get("quality", 0)) >= .65, ids)
	if matched and set_egg and kind=="comfort" and float(snapshot.get("water_ml",0.0)) < SOUP_TASTE_ML:
		words = ["面包蘸着蛋黄，正好。", "That bread was perfect for the yolk."] if ids.has("bread") else ["我特意把蛋黄留到最后了。", "I saved the yolk for last."]
	result.feedback_pair = words
	result.feedback = words[int(en)]
	result.detail = ""
	if not dry_edge and (not unusual or curious): result.reason = "guest_request"
	return matched
