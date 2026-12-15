extends RefCounted
const Thermal = preload("res://modules/restaurant/domain/food_thermal.gd")


const VOICES: = {
	"charred": {"role": "偏爱焦边的锅巴迷", "burnt": "这边多脆。锅底还有吗？", "raw": "边上是脆的，里头还生着。", "dislike": "焦边挺好，就是太甜了。", "seasoning": "酱少点，锅巴还能脆一会儿。", "liked": "这料我喜欢。下回再煎脆一点。", "good": "香。锅底那点也留给我。", "plain": "还能再煎一会儿。我想吃点脆的。", "strange": "这俩放一起啊？我还是想吃锅巴。"},
	"tired": {"role": "下班后来吃饭的人", "burnt": "有点苦。我今天就想好好吃顿饭。", "raw": "里头还没熟。没事，我等。", "dislike": "这一口我吃不惯。", "seasoning": "我先喝口水。酱有点多。", "strange": "嗯？我得再尝一口才知道。", "liked": "对，就想吃这个。今天总算吃上了。", "good": "好吃。下班到现在头一回坐下。", "plain": "垫垫肚子也好。"},
	"old_critic": {"role": "慢慢品味的老饕", "burnt": "这一口发苦。刚闻着还挺香。", "raw": "再回一趟锅吧。中间还生。", "dislike": "这味儿我吃不惯。别的倒还好。", "seasoning": "我尝到的净是酱。下回少放半勺。", "strange": "我先分开尝尝。这两样搁一块儿不好说。", "liked": "我喜欢这股鲜味。你用什么提的？", "good": "火候刚好。先别收盘子，我慢慢吃。", "plain": "还行。要是香味再出来一点就好了。"},
	"excited": {"role": "寻找新奇的冒险食客", "burnt": "哎，这边都苦了。里头那块还有吗？", "raw": "等一下。这块里面还是生的。", "dislike": "这味儿我不成。能喝口水吗？", "seasoning": "酱太多了。我猜不出底下是什么。", "strange": "等等，别说放了什么。我再猜一口。", "liked": "这两样还能一起做？我得记下来。", "good": "挺好吃。你这儿还有什么我没吃过的？", "plain": "这口我吃过。下次给我来点没吃过的。"},
	"fresh": {"role": "偏爱清爽的散步客", "burnt": "焦味有点重。我本来想吃清淡些。", "raw": "里头还生着。再煮一会儿吧。", "dislike": "这味儿有点冲。我平时吃得清淡。", "seasoning": "酱厚了点。我倒想尝尝底下的菜。", "strange": "这俩味儿拌在一起，我吃不惯。", "liked": "嗯，清清爽爽的。正想吃这一口。", "good": "这份吃着舒服。谢谢。", "plain": "还行。再清淡些我就更喜欢了。"},
	"chef": {"role": "盯着火候的同行", "burnt": "边上已经苦了。下回早点离火。", "raw": "出锅早了。里头还欠一点。", "dislike": "我想要的是鲜味。这味儿盖过它了。", "seasoning": "酱少放一点。现在一口全是酱。", "strange": "这两样各有味儿。放一锅里有点打架。", "liked": "鲜味出来了。你刚才加了什么？", "good": "这锅火候稳。吃完再聊。", "plain": "还能再试一锅。下回自己也先尝一口。"},
	"sweet": {"role": "为甜味专程而来", "burnt": "我先尝到苦味了。刚才闻着还甜呢。", "raw": "里面还生。再煮一会儿，我等你。", "dislike": "这味儿太冲了，我想吃甜一点的。", "seasoning": "这么多酱。我差点没尝出里面是什么。", "strange": "这口我得缓一下。刚才是什么味儿？", "liked": "对，就是这个甜味。给我留最后一口。", "good": "我还想再吃一口。下次有吗？", "plain": "还行。要是再甜一点我就喜欢了。"},
	"deadpan": {"role": "惜字如金的怪味鉴赏家", "burnt": "烧过头了。苦。", "raw": "没熟。回锅吧。", "dislike": "这个味道我吃不来。", "seasoning": "酱多了。", "strange": "有意思。配方留着。下次还点。", "liked": "这一口好。先别收。", "good": "挺好。就是我以前吃过。", "plain": "还行。我下次想试点别的。"},
	"starry": {"role": "观景台常客", "burnt": "焦味盖过头了。可惜。", "raw": "里面还没熟呢。我不赶时间。", "dislike": "味儿太冲，我吃不太下。", "seasoning": "净尝到酱了。下回能少放一点吗？", "liked": "这口清淡，我喜欢。看完海回来吃正好。", "good": "挺好。我在这儿慢慢吃。", "plain": "还行。我原本想吃清淡点。", "strange": "没想到会是这个味儿。我再尝一口。"},
	"playful": {"role": "下棋摊常客", "burnt": "这一边煎苦了。另一边呢？", "raw": "别急着端，里面还生的。", "dislike": "这一口我吃不惯。别的还行。", "seasoning": "酱多了点。下回让我自己蘸？", "liked": "这一口好。给我留一点，我带给棋摊那桌。", "good": "好吃。我吃完再回去下棋。", "plain": "能吃。下回试试别的搭法？", "strange": "咦，这两样搁一块还真行。"},
	"pet": {"role": "带狗散步的邻居", "burnt": "有点焦苦。刚到路口我还闻着香呢。", "raw": "这一块还生着。多煮一会儿吧。", "dislike": "这一口有点冲。我想吃清淡些的。", "seasoning": "酱挡住味道了。我还想尝尝底下的菜。", "liked": "散完步吃这一口，正好。", "good": "吃好了。等会儿再出去走一圈。", "plain": "还行。下次我想吃鲜一点。", "strange": "你是怎么想到把这俩放一块儿的？"},
	"regular": {"role": "街坊食客", "burnt": "尝着有点苦。下回早点关火吧。", "raw": "这块还没熟。再煮一会儿吧。", "dislike": "这一味我吃不惯。", "seasoning": "酱多了些。下回少放一点。", "strange": "这两样放一块儿，我有点吃不惯。", "liked": "正好是我爱吃的味儿。", "good": "挺好吃。谢谢招待。", "plain": "能吃。下次我再点别的。"}
}

static func compose(snapshot: Dictionary, customer: Dictionary, catalog: Dictionary, score: int) -> Dictionary:
	var kind: = str(customer.get("kind", "regular"))
	var fallback: = "old_critic" if kind == "gourmet" else ("excited" if kind == "adventurous" else "regular")
	var voice: Dictionary = VOICES.get(str(customer.get("review_voice", fallback)), VOICES[fallback])
	var burnt: Array[String] = []
	var raw: Array[String] = []
	var avoided: Array[String] = []
	var liked: Array[String] = []
	var strange: Array[String] = []
	var seasonings: Array[String] = []
	var seasoning_batches: Dictionary = {}
	var seasoning_volume_ml := 0.0
	var food_mass_kg := 0.0
	var entries: Array = snapshot.get("ingredients", [])
	for index in entries.size():
		var item: Dictionary = entries[index]
		var def: Dictionary = catalog.get(str(item.get("id", "")), {})
		if def.is_empty(): continue
		var title: = str(def.get("name", item.id))
		if Thermal.is_scorched(item) and not burnt.has(title): burnt.append(title)
		if def.get("needs_cook", false) and not Thermal.is_cooked(item) and not raw.has(title): raw.append(title)
		for tag in def.get("tags", []):
			if customer.get("dislikes", []).has(tag) and not avoided.has(title): avoided.append(title)
			if customer.get("likes", []).has(tag) and not liked.has(title): liked.append(title)
		if float(def.get("weirdness", 0)) >= 0.35 and not strange.has(title): strange.append(title)
		if not str(def.get("dispense_mode", "")).is_empty():
			var batch := str(item.get("batch_uid", ""))
			if batch.is_empty(): batch = "%s_portion_%d" % [str(item.get("id", "")), index]
			seasoning_batches[batch] = true
			seasoning_volume_ml += float(item.get("liquid_state", {}).get("volume_ml", item.get("amount_ml", 0.0)))
			if not seasonings.has(title): seasonings.append(title)
		else:
			food_mass_kg += float(item.get("mass_kg", 0.15))
	var seasoning_count := seasoning_batches.size()
	var excessive_volume := seasoning_volume_ml > maxf(30.0, food_mass_kg * 300.0)
	var reason: = "plain"
	var details: Array[String] = []
	for trace in snapshot.get("pan_carryover", {}).values():
		if float(trace.get("mass_kg", 0)) >= 0.00005:
			details.append("还尝得到上一锅的%s。下次先洗锅。" % str(trace.get("title", "调料")))
			for tag in trace.get("tags", []):
				if customer.get("dislikes", []).has(tag) and not avoided.has(str(trace.title)):
					avoided.append(str(trace.title))
	if not burnt.is_empty() and not bool(customer.get("likes_burnt", false)):
		reason = "burnt"
		details.append("%s已经焦了，苦味很明显。" % _names(burnt))
	elif not raw.is_empty():
		reason = "raw"
		details.append("%s里面还没熟。" % _names(raw))
	elif not avoided.is_empty():
		reason = "dislike"
		details.append("我不吃%s。" % _names(avoided))
	elif not burnt.is_empty() and bool(customer.get("likes_burnt", false)):
		reason = "burnt"
		details.append("我喜欢%s煎出来的脆边。" % _names(burnt))
	elif (seasoning_count >= 3 and seasoning_count * 2 >= entries.size()) or excessive_volume:
		reason = "seasoning"
		details.append("%s大约加了%d毫升，盖过了食材本身。" % [_names(seasonings), roundi(seasoning_volume_ml)] if excessive_volume else "%s加了不少，整份里用了%d份调料。" % [_names(seasonings), seasoning_count])
	elif float(snapshot.get("weirdness", 0)) > 0.45:
		reason = "strange"
		details.append("%s这个组合%s。" % [_names(strange if not strange.is_empty() else liked), "够出乎意料，我喜欢" if kind == "adventurous" else "对我来说太奇怪了"])
	elif not liked.is_empty():
		reason = "liked"
		details.append("%s有我喜欢的味道。" % _names(liked))
	elif score >= 65: reason = "good"
	if reason in ["burnt", "raw", "seasoning"] and not avoided.is_empty():
		details.append("另外，%s也不是我喜欢的口味。" % _names(avoided))
	elif reason in ["burnt", "raw"] and not liked.is_empty():
		details.append("不过%s我爱吃。" % _names(liked))
	if str(customer.get("cut_preference", "")) == "small" and int(snapshot.get("cut_count", 0)) == 0:
		details.append("这份切小一点，我吃起来更方便。")
	var reaction: = "满意地点点头" if score >= 75 else ("放慢了筷子" if score >= 45 else "把筷子轻轻放下")
	if kind == "adventurous": reaction = "眼睛一下亮了" if score >= 75 else ("歪着头又尝了一口" if score >= 45 else "笑容停了一拍")
	elif kind == "gourmet": reaction = "细细咀嚼，点了点头" if score >= 75 else ("皱眉回味了一下" if score >= 45 else "夹起一口，又放回盘里")
	return {"feedback": str(voice.get(reason, voice.plain)), "detail": "\n".join(details), "reaction": reaction, "role": str(customer.get("role", voice.role)), "reason": reason, "seasoning_ml": seasoning_volume_ml}

static func _names(values: Array[String]) -> String:
	return "、".join(values.slice(0, 2)) if not values.is_empty() else "这道菜"
