extends RefCounted

# English readings keep the semantic choices and card positions of the original engine.
const THEMES := {
	"开始":"beginnings", "行动":"action", "能力":"skill", "观察":"attention", "照料":"care",
	"结构":"structure", "学习":"learning", "连接":"connection", "选择":"choice", "坚持":"persistence",
	"温和":"gentleness", "内省":"reflection", "变化":"change", "公平":"fairness", "停顿":"a pause",
	"结束":"an ending", "平衡":"balance", "束缚":"attachment", "冲击":"upheaval", "希望":"hope",
	"不确定":"uncertainty", "清晰":"clarity", "喜悦":"joy", "认可":"recognition", "回顾":"looking back",
	"完成":"completion", "分歧":"disagreement", "负担":"a burden", "疲惫":"fatigue", "失落":"loss",
	"回忆":"memory", "合作":"cooperation", "资源":"resources", "安全":"safety", "分享":"sharing",
	"练习":"practice", "独立":"independence", "释放":"letting go", "错位":"misalignment",
	"过度":"excess", "迟滞":"delay"
}
const CONTEXTS := {
	"PERCEPTION":["impression","think of me"], "LOVE":["love","romance","partner"], "FRIENDSHIP":["friend"],
	"FAMILY":["family","parent","mother","father"], "CREATION":["artwork","create","writing","design"],
	"CAREER":["work","job","career"], "STUDY":["study","exam","school"], "MONEY":["money","income"],
	"BELONGING":["belong","lonely"], "CONFLICT":["fight","argument"], "CHANGE":["change","moving"],
	"CHOICE":["choose","choice","decide"], "FUTURE":["future","next year"], "SELF":["myself","confidence"],
	"RELATIONSHIP":["relationship","communicate"]
}
const TALE := [
	["the teashop", "The tea seller poured a little into each cup in turn. Cheng stopped hurrying and adjusted the cord on her lamp.", "They shared the last of the tea, leaving a little room in each cup."],
	["the stone steps", "The gatekeeper pointed to the dry side of the steps. He knew which stones the evening tide would reach.", "They took the dry way back, just as the gatekeeper had shown her."],
	["the market wheel", "The wind turned the wooden wheel half a turn. On the back of a painting Cheng recognized the blue window of her friend's old house.", "When Cheng mentioned the blue window, her friend finished the story for her."],
	["the old tower", "The storm had bent the scaffolding. Following the workmen's detour, Cheng caught a glimpse of sea she had never seen before.", "They agreed to take the detour tomorrow, just to see that little patch of sea."],
	["the grocer's scales", "A dried apricot rolled under the scales. Cheng picked it up. The grocer folded a few more into a paper bag for her.", "Her friend shared the apricots. The neat crease was still there in the paper bag."],
	["the repair bench", "The mender lent Cheng a length of string. She wound it around the loose lamp handle until it held steady.", "Her friend tried the mended handle and admired the knot. Cheng smiled."],
	["the coast road", "A cart carried her to the bend. When a wheel hit a crack, both Cheng and the driver reached for the lamp, then laughed.", "The cart passed again. This time the driver made room for two."],
	["the seaside garden", "The first star was out. Cheng steadied a gardener's bucket. Its reflection trembled for a moment and then lay still.", "They counted the stars reflected in the sea and let each other's totals stand."],
	["the window with two cups", "Two old friends shared a pastry by the window. Her own friend always called the harbour cakes too sweet, then reached for another.", "Her friend pronounced the cakes too sweet and quietly took the last one."],
	["the stone bridge", "A stallholder was picking up broken cups. Cheng gathered the whole ones into a basket. They chimed softly when she lifted it.", "On their way back, the stallholder raised one of the cups in greeting."],
	["the fork in the road", "Cheng took the street by the water. She marked the other in her notebook for a day when she felt like going that way.", "At the fork they tried the other street together. Its windows were lit too."],
	["the quay", "A chain had caught around a little crate. Cheng followed the links until she found the knot. Loosening one loop freed the box.", "Where the crate had been, there was room for two people to walk side by side."],
	["the square", "Neighbours argued over the festival poles. Cheng held her lamp over the chalk marks. They had been pointing at different lines.", "They passed between the poles and steadied the last little flag for a neighbour."],
	["the ferry landing", "Someone took down the season's timetable. Cheng waved to the last ferry. Beyond it, a night boat's lights had just appeared.", "Her friend tucked the old ticket into a notebook. Their evening together had only just begun."],
	["the moonlit lane", "In the moonlight a bush looked like a crouching cat. Up close it was a handful of leaves stirring in the wind.", "On the way home they saw the cat-shaped bush again. This time Cheng laughed first."],
	["the riverbank", "Under the bridge the river held an upside-down sky. Cheng watched a leaf drift out of the shadow. When she rose, the lamp hung steady.", "On the bridge their reflections drifted together and apart with the ripples."],
	["the harbour road", "A horn sounded. Even the stallholders looked up. Cheng recognized an arriving boat and followed the lamps down toward the water.", "A second horn sounded. This time the person she had been waiting for was already beside her."],
	["the bookshop", "Behind a half-drawn curtain the bookseller slipped a bookmark into a ship's log. On it was a lamp just like the one in Cheng's hand.", "They agreed to visit the bookshop tomorrow to see the little lamp on the bookmark."]
]

static func english_context(question:String)->String:
	var words := question.to_lower()
	for key:String in CONTEXTS:
		for phrase:String in CONTEXTS[key]:
			if words.contains(phrase):return key
	return "AUTO"

static func story(order:Array)->Array:
	var pages:Array=["At dusk Cheng lit her lamp. A friend was coming in by boat, and she wanted them to see a familiar light from the water."]
	for id:String in order:
		pages.append(TALE[int(id)-1][1])
	pages.append("At the harbour she raised the lamp above her shoulder. Someone waved from the deck. When the boat was tied up, her friend came down the gangplank. “I saw you from way out there.”")
	pages.append(TALE[int(order.back())-1][2])
	return pages

static func reading(snapshot:Dictionary, engine)->Array:
	var result:Array=[]
	var subject:String = str(snapshot.question)
	result.append("Let’s keep your question here with us. “%s” We’ll look at what you brought to the table, where you are now, and a direction you might explore." % subject)
	for i in range(3):
		var selected:Dictionary=snapshot.selected[i]
		var card:Dictionary=engine.source[selected.id]
		var terms:Array=selected.primary
		var position:String=["What you bring","Where you stand","A possible direction"][i]
		var direction: String = "reversed" if selected.orientation=="reversed" else "upright"
		result.append("%s · %s, %s. I see %s here, alongside %s. %s" % [position,card.name,direction,THEMES[terms[0].tag],THEMES[terms[1].tag],["Where has that shown up before?","Which part feels familiar today?","What small step would let you try that out?"][i]])
		if i>0:
			var edge:Dictionary=snapshot.graph[i-1]
			var relation:String={"REINFORCEMENT":"The two cards return to a shared concern.","CONTRADICTION":"These cards pull in different directions.","INTERNALIZATION":"The second card turns the first one's question inward.","RESOLUTION":"The next card leaves room to loosen something.","ESCALATION":"What was manageable on the first card may feel heavier here."}.get(edge.kind,"The emphasis changes as we move between these cards.")
			result.append("%s Think of %s beside %s." % [relation,engine.source[snapshot.selected[i-1].id].name,card.name])
	result.append("Looking back at “%s”, I keep coming back to %s. Where could you give that a little room this week?" % [subject,THEMES[snapshot.dominant_theme]])
	return result
