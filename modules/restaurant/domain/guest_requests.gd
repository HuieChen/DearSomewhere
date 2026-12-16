extends RefCounted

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
		["palette", "摆一小片夜空给我看看？不用像。", "Could you put a bit of night sky on a plate? Doesn't have to be exact."],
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
	var request: Array = options[posmod(day - 1, options.size())]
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
		"surprise": ["不必照菜谱。反正我真会吃一口。", "No need for a recipe. I really will try a bite."],
		"palette": ["颜色、形状都行，我想看看你怎么摆。", "Colours, shapes—I'd like to see how you arrange it."],
		"contrast": ["分开放就好，我自己挑着吃。", "Keep them separate. I'll pick what to try."],
		"comfort": ["不着急，做熟了趁热端来。有热汤也好。", "Take your time. Bring it while it is still warm. Soup would be nice too."],
		"fresh": ["调料别全盖上去，留点食材的味道。", "Go easy on the sauce. Leave me something to taste."],
		"sweet": ["有自然的甜味就够了，酱少一点。", "Something naturally sweet will do. Go easy on the sauce."],
		"free": ["不用再问我了，端来我尝。", "No need to ask me again. Bring it over and I'll try it."]}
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

static func plating_hint(guest: Dictionary) -> String:
	match guest.get("brief_kind", ""):
		"contrast": return "让客人分开尝两口。可以分开放食材，也可以只给一边淋酱。"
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
		var lines := {
			"raw":["里面还生着，这一口我先不吃了。","It's still raw inside. I'll leave this bite."],
			"burnt":["这口有点苦，底下焦了。","That bite's bitter. It's burnt underneath."],
			"seasoning":["调料太多了，我尝不出原来的味道。","Too much seasoning. I can't taste what's underneath."]}
		result.reason = physical
		result.feedback = lines[physical][int(en)]
		result.detail = ""
		return false
	var ids: Dictionary = {}
	var dry_edge := false
	var set_egg := false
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
		if "fresh" in tags:
			fresh_mass += mass
		if "sweet" in tags:
			sweet_mass += mass
		ids[id] = true
		var state: Dictionary = item.get("thermal", {})
		var marks: Array = state.get("char", [0.0,0.0])
		dry_edge = dry_edge or (marks.size()>=2 and maxf(float(marks[0]),float(marks[1]))>.03)
		set_egg = set_egg or (id=="egg" and float(state.get("egg_white_set",0))>=.95 and float(state.get("egg_yolk_set",0))<.90)
		var colour := Color(str(definition.get("color", "cccccc")))
		colours[roundi(colour.h * 8.0)] = true
	var kind := str(guest.get("brief_kind", "free"))
	var matched := false
	var words: Array
	var curious:bool = kind=="surprise" or guest.get("kind","")=="adventurous"
	var unusual := float(snapshot.get("weirdness",0)) >= .48
	if dry_edge:
		words = ["边上这圈有点硬。我先把中间的吃了，下一份早点起锅吧。", "The edges are a bit tough. I’ll take the middle. A little less time on the heat next time?"]
		result.reason = "overdone"
	elif unusual and not curious:
		words = ["咦，这一口我还真没猜到。下回给我做份家常的就好。", "Oh! I wasn’t expecting that. Could I have something more familiar next time?"]
		result.reason = "unexpected"
	elif kind == "surprise":
		var seasoned: bool = float(result.get("seasoning_ml", 0.0)) > 0.0 or not snapshot.get("presentation", {}).get("strokes", []).is_empty()
		if guest.get("id","")=="beetman" and unusual:
			matched = true
			words = ["慢点收，给我再尝一口。嗯……那格罐头就装这个！", "Wait, one more bite. Mm… I think I’ve found what goes in that tin!"]
		elif ids.size() >= 2:
			matched = true
			words = ["这两样居然能放一起。再给我一口。", "Those two actually go together. Let me try another bite."]
		elif ids.size() == 1 and seasoned:
			words = ["调味倒是有意思。下次再搭一样菜？", "I like the seasoning. What else could we add next time?"]
		else:
			words = ["这回先吃原味的？也行。下次再试两样。", "Just one this time? All right. Try two next time."]
	elif kind == "palette":
		words = ["这几个颜色放一起挺好看，先别收盘子。", "Those colours work together. Leave the plate here a moment."] if colours.size() >= 2 else ["只用了一个色调啊。我看看你摆的形状。", "Just one colour? Let me look at the shapes you've made."]
	elif kind == "comfort":
		var broth := float(snapshot.get("water_ml", 0.0))
		var broth_temperature := float(snapshot.get("presentation", {}).get("broth_c", 22.0))
		matched = warm_serving(snapshot.get("ingredients", []), catalog, broth, broth_temperature)
		if matched and broth >= SOUP_TASTE_ML:
			words = ["这一勺热汤喝下去，手也暖回来了。", "That warm spoonful even warmed my hands."]
		elif matched:
			words = ["端来的时候还热乎。先给我来一口。", "Still warm when it got here. Let me have a bite."]
		else:
			words = ["我还是想吃口热的。下次锅里热了再端。", "I was hoping for something warm. Bring it over hot next time."]
	elif kind in ["fresh", "sweet"]:
		var sweet := kind == "sweet"
		var main_flavour_mass := sweet_mass if sweet else fresh_mass
		if food_mass > 0.0 and float(result.get("seasoning_ml", 0.0)) > maxf(4.0, food_mass * 55.0):
			words = ["酱味先到了。下次少一点，让我尝尝食材。", "The sauce came through first. Use a little less so I can taste the food."]
		elif food_mass > 0.0 and main_flavour_mass >= food_mass * 0.4:
			matched = true
			words = ["甜味是从食材里出来的。刚刚好。", "The sweetness comes from the food itself. Just right."] if sweet else ["有一点清鲜味，还尝得出来是食材本身。", "Bright and light. I can still taste the food itself."]
		else:
			words = ["我本来想找一点自然的甜味。", "I was looking for a little natural sweetness."] if sweet else ["挺实在的一口。我下次想吃清爽一点。", "A hearty bite. Next time I'd like something a little lighter."]
	elif kind == "contrast":
		var contrast := plate_contrast(snapshot, catalog)
		matched = not contrast.is_empty()
		match contrast:
			"sauce":
				words = ["这口沾点酱，那口吃原味。我还想比一比。", "Sauce on this bite, plain on that one. Let me try them again."]
			"ingredients":
				words = ["我先尝这边，再尝那边。嗯，确实不一样。", "This side first, then that side. Yes, they're different."]
			_:
				words = ["我这一勺什么都舀到了。下次留一边让我单独尝尝。", "I got a bit of everything in one bite. Leave me a side to taste on its own next time."]
	else:
		words = ["嗯，再给我留一口。", "Mm. Leave me another bite."] if float(snapshot.get("quality", 0)) >= .65 else ["能吃。下次火候再试试，我还来。", "It's all right. Try the heat a little differently next time. I'll be back."]
	if matched and set_egg and kind=="comfort" and float(snapshot.get("water_ml",0.0)) < SOUP_TASTE_ML:
		words = ["蛋白刚凝住，蛋黄还能蘸着吃。还有面包吗？", "The white’s just set and the yolk’s still runny. Any bread for dipping?"]
	result.feedback = words[1 if en else 0]
	result.detail = ""
	if not dry_edge and (not unusual or curious): result.reason = "guest_request"
	return matched
