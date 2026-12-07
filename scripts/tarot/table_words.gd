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
static func english_context(question:String)->String:
	var words := question.to_lower()
	for key:String in CONTEXTS:
		for phrase:String in CONTEXTS[key]:
			if words.contains(phrase):return key
	return "AUTO"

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
