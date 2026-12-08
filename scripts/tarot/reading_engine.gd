extends RefCounted

const VERSION := "solmere-reading-2"
const POSITIONS := ["带来的背景", "眼下的处境", "可探索的方向"]
const CATEGORY_WORDS := {
	"PERCEPTION":["怎么看我","看待我","觉得我","印象","看见我的","理解我","别人眼","评价我"],
	"LOVE":["喜欢我","恋爱","爱情","复合","对象","暧昧","伴侣","分手"],
	"FRIENDSHIP":["朋友","友谊","友情"],"FAMILY":["家人","父母","母亲","父亲","家庭","孩子"],
	"CREATION":["作品","创作","设计","画画","写作","灵感","画得","游戏开发"],
	"CAREER":["工作","同事","老板","求职","职业","升职","事业","辞职"],
	"STUDY":["学习","考试","考研","上学","课程","成绩","复习"],
	"MONEY":["金钱","赚钱","钱","投资","收入","财务","花销"],
	"BELONGING":["归属","融入","被接纳","孤独","不属于"],
	"CONFLICT":["吵架","矛盾","冲突","争执","分歧"],
	"CHANGE":["变化","改变","转变","搬家","重新开始"],
	"CHOICE":["选择","选哪个","要不要","该不该","决定"],
	"FUTURE":["以后","未来","接下来","明年","将来"],
	"SELF":["自己","我是谁","自信","我的性格","认识我"],
	"RELATIONSHIP":["关系","相处","对方","沟通"]
}
const TENSIONS := [["行动","停顿"],["连接","束缚"],["清晰","不确定"],["平衡","过度"],["结构","变化"],["独立","合作"],["希望","失落"]]
const SPECIAL := [
	["16","17","结构受到冲击之后，星星把目光转向仍可修复的部分；这不承诺风波已经过去，而是在寻找重建的余地。"],
	["18","2","月亮与女祭司都提醒我不要急着填补未知：直觉可以指出值得留意的地方，却不能代替真实的信息。"],
	["6","37","恋人与圣杯二让选择和彼此回应同时出现：想靠近与能否配合，是需要分别确认的两件事。"],
	["15","14","恶魔与节制放在一起，让限制与调节形成对照：可以先检查交换条件，再谈怎样找到合适的比例。"],
	["66","1","星币三与魔术师把个人能力和共同完成联系起来：能做好一件事，也需要让别人知道如何参与。"]
]
var source: Dictionary={}
var cards: Dictionary={}
var data: Dictionary={}

func _init() -> void:
	data=JSON.parse_string(FileAccess.get_file_as_string("res://data/tarot_table/cards_solmere.json"))
	for card in data.cards: cards[card.id]=card
	for card in JSON.parse_string(FileAccess.get_file_as_string("res://data/tarot_table/cards_source.json")).cards: source[card.id]=card

func classify(question: String,override: String="AUTO") -> Dictionary:
	var scores: Dictionary={}
	for category in CATEGORY_WORDS:
		var score:=0
		for word in CATEGORY_WORDS[category]:
			if question.contains(word): score+=mini(str(word).length(),5)
		scores[category]=score
	var selected: String="GENERAL"
	var high:=0
	for key in scores:
		if scores[key]>high: high=scores[key]; selected=key
	var candidates: Array=[]
	for key in scores:
		if scores[key]>0 and scores[key]>=high-1: candidates.append(key)
	if override in data.contexts: selected=override
	return {"category":selected,"label":data.contexts[selected][0],"scores":scores,"candidates":candidates,"ambiguous":candidates.size()>1 or high==0,"overridden":override in data.contexts}

## Each physical slot and its orientation are fixed before the fan opens.
func shuffle_pack(reversals: bool) -> Dictionary:
	var deck := cards.keys()
	var crypto := Crypto.new()
	var bytes := PackedByteArray()
	var cursor := 0
	var remaining := deck.size()
	while remaining > 1:
		if cursor == bytes.size():
			bytes = crypto.generate_random_bytes(128)
			cursor = 0
			if bytes.is_empty():return {}
		var sample := int(bytes[cursor])
		cursor += 1
		# Discard the incomplete tail so all remaining slots have equal probability.
		if sample >= 256 - 256 % remaining:continue
		var pick := sample % remaining
		remaining -= 1
		var last: String = deck[remaining]
		deck[remaining] = deck[pick]
		deck[pick] = last
	var bits := crypto.generate_random_bytes(16)
	if bits.size() != 16:return {}
	var orient := {}
	for i in deck.size():
		var flipped := (int(bits[i >> 3]) & (1 << (i % 8))) != 0
		orient[deck[i]] = "reversed" if reversals and flipped else "upright"
	return {"deck":deck,"orient":orient,"language_seed":int(bits.decode_u32(12))}

func generate(question: String,spread: Array,category: String="AUTO",language_seed: int=0) -> Dictionary:
	if spread.size()!=3 or question.strip_edges().is_empty(): return {"valid":false,"error":"需要一个问题和三张牌。"}
	var ids: Array=[]
	for item in spread:
		if not item is Dictionary or not cards.has(str(item.get("id",""))) or item.get("orientation","") not in ["upright","reversed"]: return {"valid":false,"error":"牌或方向无效。"}
		if ids.has(str(item.id)): return {"valid":false,"error":"同一牌阵不能出现重复的牌。"}
		ids.append(str(item.id))
	var classification:=classify(question,category)
	var context: Array=data.contexts[classification.category]
	var counts: Dictionary={}
	for item in spread:
		for tag in cards[str(item.id)][item.orientation].semantic_tags: counts[tag]=counts.get(tag,0)+1
	var graph: Array=[]
	for i in range(2): graph.append(relationship(spread[i],spread[i+1],i,i+1))
	var patterns:=detect_patterns(spread)
	var used: Dictionary={}
	var selected: Array=[]
	for i in range(3):
		var item: Dictionary=spread[i]
		var state: Dictionary=cards[str(item.id)][item.orientation]
		var candidates: Array=[]
		for tag in state.semantic_tags:
			var terms: Array=data.concepts[tag]
			var factors: Dictionary={"semantic":5,"context":5 if terms[2].contains(classification.category) else 0,"position":4 if (i==0 and tag in ["回顾","内省","回忆","结构"]) or (i==1 and tag in ["观察","分歧","错位","平衡"]) or (i==2 and tag in ["行动","希望","选择","变化"]) else 1,"orientation":4 if item.orientation=="reversed" else 2,"repeat":3 if counts[tag]>1 else 0,"major":2 if source[str(item.id)].arcana=="Major" else 0,"continuity":0,"contradiction":0,"special":0,"suit":0,"element":0,"rank":0,"anti_repeat":-7*int(used.get(tag,0))}
			for edge in graph:
				if i in [edge.from,edge.to] and edge.tags.has(tag):
					factors.continuity=4
					if edge.kind=="CONTRADICTION": factors.contradiction=3
			for pattern in patterns:
				if pattern.focus.has(i):
					if pattern.kind=="SPECIAL": factors.special=5
					elif pattern.kind=="SUIT": factors.suit=2
					elif pattern.kind=="ELEMENT": factors.element=1
					elif pattern.kind=="RANK": factors.rank=1
			var score:=0
			for value in factors.values(): score+=int(value)
			candidates.append({"tag":tag,"score":score,"factors":factors})
		candidates.sort_custom(func(a,b): return a.score>b.score if a.score!=b.score else str(a.tag)<str(b.tag))
		var primary: Array=candidates.slice(0,2)
		for concept in primary: used[concept.tag]=used.get(concept.tag,0)+1
		selected.append({"id":str(item.id),"orientation":item.orientation,"position":POSITIONS[i],"primary":primary,"supporting":candidates.slice(2,3),"rejected":candidates.slice(3),"candidates":candidates,"mechanisms":state.mechanisms})
	var themes: Array=[]
	for tag in counts:
		var score: int=counts[tag]*3
		for entry in selected:
			for concept in entry.primary:
				if concept.tag==tag: score+=concept.score
		themes.append({"tag":tag,"score":score})
	themes.sort_custom(func(a,b): return a.score>b.score if a.score!=b.score else str(a.tag)<str(b.tag))
	var result: Dictionary={"valid":true,"version":VERSION,"question":question,"classification":classification,"spread":spread.duplicate(true),"selected":selected,"graph":graph,"patterns":patterns,"dominant_theme":themes[0].tag,"secondary_theme":themes[1].tag,"language_seed":language_seed}
	result.segments=compose(result,context,language_seed)
	result.text="\n\n".join(result.segments.map(func(s): return s.text))
	return result

func relationship(a: Dictionary,b: Dictionary,from: int,to: int) -> Dictionary:
	var at: Array=cards[str(a.id)][a.orientation].semantic_tags
	var bt: Array=cards[str(b.id)][b.orientation].semantic_tags
	var shared: Array=[]
	for tag in at:
		if bt.has(tag): shared.append(tag)
	var result: Dictionary={"from":from,"to":to,"focus":[from,to],"kind":"SHIFT","tags":[at[0],bt[0]],"text":"从「%s」走到「%s」，关注点由%s转向%s。先看前一张留下了什么，再看后一张改变了哪一种观察方式。" % [cards[str(a.id)].name_cn,cards[str(b.id)].name_cn,at[0],bt[0]]}
	if not shared.is_empty():
		result.kind="REINFORCEMENT"; result.tags=shared
		result.text="「%s」和「%s」都碰到了%s。不过前一张先铺背景，后一张把它带到新的位置；同一个主题出现两次，不代表事情已经被证明。" % [cards[str(a.id)].name_cn,cards[str(b.id)].name_cn,shared[0]]
	for pair in TENSIONS:
		if (at.has(pair[0]) and bt.has(pair[1])) or (at.has(pair[1]) and bt.has(pair[0])):
			result.kind="CONTRADICTION"; result.tags=pair
			result.text="但「%s」并不完全顺着「%s」往下说：%s与%s需要同时照顾。这里更像两种需要的拉扯，不是谁把谁判错了。" % [cards[str(b.id)].name_cn,cards[str(a.id)].name_cn,pair[0],pair[1]]
			break
	if b.orientation=="reversed" and cards[str(b.id)].reversed.mechanisms.has("INTERNALIZED"):
		result.kind="INTERNALIZATION"
		result.text="走到逆位的「%s」，我会把目光从外在表现往内心挪一点。前一张提到的%s，未必已经被表达；没有看见变化，也不能断定变化不存在。" % [cards[str(b.id)].name_cn,at[0]]
	elif to==2 and bt.has("释放"):
		result.kind="RESOLUTION"
		result.text="最后的「%s」给前面的%s留了一个松动的出口。它没有抹掉困难，但我们可以试着少维持一条限制，而不只是继续用力。" % [cards[str(b.id)].name_cn,at[0]]
	elif to==2 and bt.has("过度"):
		result.kind="ESCALATION"
		result.text="最后的「%s」让我多停一会儿：前面的%s如果继续加码，可能反而形成负担。这是一种值得检查的倾向，不是对结果的预言。" % [cards[str(b.id)].name_cn,at[0]]
	return result

func detect_patterns(spread: Array) -> Array:
	var result: Array=[]
	for kind in ["suit","element","rank"]:
		var groups: Dictionary={}
		for i in range(3):
			var c: Dictionary=source[str(spread[i].id)]
			if kind in ["suit","rank"] and c.arcana=="Major": continue
			var key: String=str(c.get(kind,""))
			if not groups.has(key): groups[key]=[]
			groups[key].append(i)
		for value in groups:
			if groups[value].size()<2: continue
			var text: String=""
			if kind=="suit":
				var themes: Dictionary={"Cups":"感受与回应","Wands":"意愿与行动","Swords":"表达与判断","Pentacles":"资源与落实"}
				text="这里有不止一张同花色的牌，%s反复出现。它让这个主题更值得留意，而不是把其他需要全部排除。" % themes[value]
			elif kind=="element":
				var elements: Dictionary={"Fire":"火的行动感","Water":"水的感受性","Air":"风的思考与表达","Earth":"土的具体与稳定"}
				text="这组牌里，%s被再次强调。可以把它当作共同的阅读气质，不必据此给任何人贴性格标签。" % elements.get(value,value)
			else: text="相同位阶反复出现，让我想比较这些牌面对同一阶段时的不同方式。牌序会决定先看到哪一面，不是把数字当成必然规律。"
			result.append({"kind":kind.to_upper(),"value":value,"score":2 if kind=="suit" else 1,"focus":groups[value],"text":text})
	var courts: Array=[]
	for i in range(3):
		if source[str(spread[i].id)].court: courts.append(i)
	if courts.size()>1: result.append({"kind":"COURT","score":2,"focus":courts,"text":"宫廷牌不止一张，我更愿意把它们看作不同的处事角色：探索、推进、照料或统筹。它们不必对应具体某个人，也不能据此判断性别或年龄。"})
	for i in range(2):
		var a: String=source[str(spread[i].id)].element
		var b: String=source[str(spread[i+1].id)].element
		if (a=="Fire" and b=="Water") or (a=="Water" and b=="Fire") or (a=="Air" and b=="Earth") or (a=="Earth" and b=="Air"):
			result.append({"kind":"ELEMENT","score":2,"focus":[i,i+1],"text":"相邻两张的元素给出了不同节奏：行动与感受、或想法与落实之间，需要留出翻译的空间。差异可以成为补充，也可能需要磨合。"})
	var ids: Array=spread.map(func(c): return str(c.id))
	for combo in SPECIAL:
		if ids.has(combo[0]) and ids.has(combo[1]):
			result.append({"kind":"SPECIAL","score":5,"focus":[ids.find(combo[0]),ids.find(combo[1])],"text":combo[2]+("其中有逆位，这层联系要连同刚才的受阻、调整或释放一起读，不能照搬正位的结论。" if spread[ids.find(combo[0])].orientation=="reversed" or spread[ids.find(combo[1])].orientation=="reversed" else "")})
	result.sort_custom(func(a,b): return a.score>b.score)
	return result

func compose(reading: Dictionary,context: Array,seed_value: int) -> Array:
	var segments: Array=[]
	var openings: Array=["先把你的问题放在这里", "我先记住你问的这句话", "我们就从这个问题慢慢看"]
	segments.append({"focus":[],"kind":"opening","text":"%s：「%s」。\n我会从%s来看：先是你带来的背景，再看眼下的处境，最后找一个可探索的方向。牌给我们角度，不替你决定，也无法替另一个人说出真实想法。" % [openings[posmod(seed_value,3)],reading.question,context[1]]})
	for i in range(3):
		var chosen: Dictionary=reading.selected[i]
		var cn: String=cards[chosen.id].name_cn
		var p: String=chosen.primary[0].tag
		var q: String=chosen.primary[1].tag
		var orientation: String="正位" if chosen.orientation=="upright" else "逆位"
		var framing: Array=["作为背景，它更像一个值得回看的出发点，不是对你过去的定论。", "放在眼下的位置，它让我想核对目前的感受、行动和现实条件是否一致。", "落在最后的位置，我会把它当作可以探索的方向，而不是某件事必然发生的保证。"]
		var text: String="第%s张是%s的「%s」，在‘%s’的位置。我先注意%s，再看%s：%s，也%s。%s" % [["一","二","三"][i],orientation,cn,POSITIONS[i],p,q,data.concepts[p][0],data.concepts[q][0],framing[i]]
		if chosen.orientation=="reversed":
			text+="这里的逆位不是一个‘坏’字：%s。" % data.mechanisms[chosen.mechanisms[0]]
		else: text+="正位强调这种主题如何展开，但仍需与你实际的经历对照。"
		segments.append({"focus":[i],"kind":"card","text":text})
		if i>0: segments.append({"focus":[i-1,i],"kind":"transition","text":reading.graph[i-1].text})
	if not reading.patterns.is_empty():
		var pattern: Dictionary=reading.patterns[0]
		segments.append({"focus":pattern.focus,"kind":"pattern","text":pattern.text})
	var movement: Array=[]
	for item in reading.selected: movement.append(item.primary[0].tag)
	segments.append({"focus":[0,1,2],"kind":"synthesis","text":"放在一起，这三张更像一段从%s，经过%s，再走向%s的阅读路线。%s是这组牌最突出的主题，%s则在旁边提醒我们保留另一面。牌序给出了观看的次序，不代表现实一定按这个顺序发展，更不能据此认定心理上的因果。" % [movement[0],movement[1],movement[2],reading.dominant_theme,reading.secondary_theme]})
	var last: Dictionary=reading.selected[2]
	var advice: String=data.concepts[last.primary[0].tag][1]
	segments.append({"focus":[2],"kind":"return_to_question","text":"再回到你问的「%s」。我不会把它回答成一个武断的会或不会。沿着最后这张牌，可以先%s；同时，%s。下一次我们就能用真实发生的反馈，看看哪部分解读贴合你，哪部分需要放下。" % [reading.question,advice,context[3]]})
	return segments

func reroll_language(snapshot: Dictionary,seed_value: int) -> Dictionary:
	if not snapshot.get("valid",false): return snapshot
	var result: Dictionary=snapshot.duplicate(true)
	result.language_seed=seed_value
	result.segments=compose(result,data.contexts[result.classification.category],seed_value)
	result.text="\n\n".join(result.segments.map(func(s): return s.text))
	return result
