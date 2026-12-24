extends RefCounted

# Stable card IDs are also print atlas indices. Both languages share every
# decision, including the direction of the edge and the chosen reversal.
const ROOT := "res://data/tarot_table/"
const VERSION := "rws-24.1"
const DAILY := "daily"
const DAILY_QUESTION := {"spread":"G","horizon":"today","domain":"general","group":"general","focus":"daily",
	"title":["今日运势","Today’s Fortune"],"lens":["今天这三张，一起看更清楚。","Let’s read today’s three cards together."]}
var source: Dictionary = {}
var cards: Dictionary = {}
var catalog: Dictionary
var delivery: Dictionary
var observations: Dictionary
var meanings: Dictionary = {}
var combinations: Dictionary = {}
var lang := 0

func _init() -> void:
	catalog = _data("questions")
	delivery = _data("delivery")
	observations = _data("observations")
	for card in _data("cards_solmere").cards: cards[card.id] = card
	for card in _data("cards_source").cards: source[card.id] = card
	for file in ["major","wands_cups","swords_coins"]: meanings.merge(_data(file))
	for rule in _data("combinations"):
		_index(rule.a,rule.b,rule)
		if not rule.ordered: _index(rule.b,rule.a,rule)

func _data(file:String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(ROOT+file+".json"))

func _index(a:String,b:String,rule:Dictionary) -> void:
	var key := a+"/"+b
	if not combinations.has(key): combinations[key]=[]
	combinations[key].append(rule)

func question(id:String) -> Dictionary:
	return DAILY_QUESTION if id==DAILY else catalog.questions[id]

func spread(id:String) -> Dictionary:
	return catalog.spreads[question(id).spread]

func label(role:String) -> String:
	return catalog.roles[role][lang]

func _words(zh:String,en:String) -> String:
	return zh if lang==0 else en

func _join(parts:Array) -> String:
	return _words(""," ").join(parts)

# Keep the picture, the inference and what a person can actually do separate.
# Cross / large spreads already print the picture beside the selected card.
func _reading(info:Dictionary) -> String:
	var scene:String=info.scene
	if info.meeting:return _join([info.picture,scene])
	var example:String=info.domain+"/"+info.id
	if info.role not in ["challenge","obstacle","advice","outcome"] and info.layout in ["D","G","E","T","R","A","M"] and info.horizon!="tomorrow" and observations.examples.has(example):
		return observations.examples[example][int(info.orientation=="reversed")][lang]
	if info.role=="above":
		return _join([scene,_words("要是这事由你来定，你最希望哪一点能变？","If this were up to you, what would you most like to change?")])
	var body:=[scene]
	match str(delivery.get(info.role,"scene")):
		"risk":body.append(info.stake)
		"action":body.append(info.action)
		_:
			match info.role:
				"challenge","other","end_a","end_b","trend","future":body.append(info.stake)
				"theme","prep","chance","path_a","path_b","pivot":body.append(info.action)
	if info.role=="theme":
		body[0]=(_words("说到明天，","For tomorrow, here’s what I see. ") if info.horizon=="tomorrow" else _words("放在今天看，","For today, here’s what I see. "))+scene
	if info.layout in ["D","G","E","T","R","A","M"]:
		body.insert(0,info.picture)
	return _join(body)

func _named(card:Dictionary)->String:
	var printed:String=card.name
	if lang==1 and int(card.id)>=22:printed="the "+printed
	elif lang==1 and printed.begins_with("The "):printed="the "+printed.substr(4)
	return printed+(_words("逆位"," reversed") if card.orientation=="reversed" else "")

# The question is about a first introduction. Even the last card cannot
# assume the two have dated, moved in or already share responsibilities.
func _introduction(c:Array)->String:
	var first:Dictionary=c[0]
	var middle:Dictionary=c[1]
	var last:Dictionary=c[2]
	var lines:=[first.scene]
	if first.signature=="46" and last.signature=="47":
		return _join([_words("你看这两只杯子。侍从光顾着瞧杯里的鱼，骑士倒是端着杯子朝人走过来了。","Look at those cups. The page is curious about the fish. The knight actually brings his cup over."),middle.scene,_words("从聊得有趣到真约出门，我看有戏。","I’d say that first funny exchange could turn into an actual date.")])
	if first.signature=="47" and last.signature=="46":
		return _join([_words("骑士把杯子递出来，像是有人主动约你。","The knight holds out a cup. That looks like an invitation."),middle.scene,_words("可最后是侍从，正好奇地看着杯里的鱼。我看你们还在互相打听喜好，先见一面聊聊吧。","But the page is still curious about that fish in the cup. You’re getting to know each other. See how one date goes.")])
	var shared:bool=source[first.id].suit==source[middle.id].suit
	var starts_with_cup:bool=source[first.id].suit=="Cups"
	if starts_with_cup:lines.push_front(first.picture)
	if shared and source[first.id].suit=="Pentacles":
		var pair:=_words("前两张都是星币","Both of the first two cards are Pentacles")
		if first.orientation=="reversed" and middle.orientation=="reversed":
			pair=_words("两张星币都倒过来了","Both Pentacles came out reversed")
		lines.append(pair+_words("，我会先看你有没有空。"," — do you have time to meet?"))
	elif not starts_with_cup:
		lines.append(middle.picture)
	lines.append(middle.scene)
	if last.signature=="56r":
		lines.append(_words("最后这张宝剑七逆位，我会读成把话挑明。","I’d take the reversed Seven of Swords as a cue to be direct."))
	else:
		lines.append(_words("再看%s。","Then there’s %s.")%_named(last))
	lines.append(last.scene)
	return _join(lines)

# Alternate senses only gain priority from a relevant neighbour or role.
# Indices in this module are zero-based; the table prints them from one.
func _resolve(i:int,ctx:Dictionary) -> Dictionary:
	var id:String=ctx.order[i]
	var role:String=ctx.slots[i]
	var state:String=ctx.orient[id]
	var reverse:=state=="reversed"
	var entry:Dictionary=meanings[id][state]
	var tags:Array=cards[id][state].semantic_tags
	var domain:Array=entry.domains[ctx.domain][lang]
	var why := "print"
	var other := false
	var support:=[i]
	if reverse:
		why="primary"
		for j in ctx.neighbours[i]:
			var beside:String=ctx.order[j]
			var sign:String=beside+("r" if ctx.orient[beside]=="reversed" else "")
			if id=="18":
				if sign in ["19","50","51r","42"]:
					other=sign in ["51r","42"]
					why="moon/"+sign
				else:continue
			elif id=="70":
				if sign not in ["71r","29"]:continue
				other=sign=="29"
				why="harvest/"+sign
			elif id=="4":
				if sign not in ["0","0r","31","63","5","7r"]:continue
				other=sign in ["0r","7r","31"] or role=="advice"
				why="structure/"+sign
			elif id=="6" and sign=="11":
				why="agreement"
			elif id=="0" and sign=="4":
				other=role!="obstacle" and role!="challenge"
				why="freedom"
			else:continue
			support.append(j)
			break
		# Position alone never turns a reversal into its opposite.
	var core:String=entry.core[lang]
	var alternative:String=entry.alternative[lang] if reverse else entry.misread[lang]
	var card:={"id":id,"role":role,"orientation":state,"signature":id+("r" if reverse else ""),
		"picture":observations.detail.get(id,meanings[id].image)[lang],"meeting":ctx.q.focus=="meeting",
		"name":cards[id].name_cn if lang==0 else source[id].name,"tags":tags,"support":support,
		"rule":ctx.domain+"/"+id+"/"+state+"/"+role+"/"+why,
		"core":core,"alternative":alternative,"shadow":entry.shadow[lang],"misread":entry.misread[lang],
		"voice":entry.voice[lang],"thread":entry.thread[lang],"reply":entry.reply[lang],"horizon":ctx.q.horizon,"layout":ctx.q.spread,"domain":ctx.domain,
		"scene":domain[0],"stake":domain[1],"action":domain[2]}
	# The same branch must carry through from the close-up to the group reading.
	if id=="1" and not reverse and ctx.domain in ["love","friendship"]:
		card.thread=_words("一个能表明心意的小举动","a small gesture that shows you care")
	if other and id=="18":
		card.scene=_words("说法还对不上，暂时很难分清哪一种可信。","The accounts still disagree. It’s hard to tell which one to trust.")
		card.stake=_words("猜得越细，越容易把想象当成亲眼所见。","A vivid guess can start to feel like a memory.")
		card.action=_words("把亲眼见过的那部分单独挑出来。","Start with what you saw for yourself.")
	elif why in ["moon/19","moon/50"]:
		card.thread=_words("一条能查证的线索","a clue you can check")
	if other and id=="4":
		card.scene=_words("几件事搁在那儿，谁都在等别人拿主意。","Several matters are on hold while everyone waits for someone else to decide.")
		card.stake=_words("没人知道遇到例外该找谁。","Nobody knows who can make an exception.")
		card.action=_words("把能拿主意的人找出来。","Find out who can give the go-ahead.")
		card.shadow=_words("一直等着上头发话，连手边能做的也搁下了。","Waiting for approval can hold up even the work that needs none.")
		card.voice=_words("这把石椅子倒是结实。要是坐在上头的人迟迟不点头，底下的人该听谁的？","That stone throne looks solid. If the person on it never makes a decision, where does that leave everyone else?")
		card.thread=_words("一件没人拍板的事","a decision that no one will make")
	if other and id=="0":
		card.scene=_words("准备了好几回，第一步却还没迈出去。","Everything’s been checked several times, but the first step is still waiting.")
		card.stake=_words("也许是太怕走错了。","Perhaps a wrong turn feels too costly.")
		card.action=_words("先试一个走错了也能回头的办法。","Try a step you can take back.")
		card.shadow=_words("小心过了头，眼前的路也没机会试一试。","Too much caution can keep even an easy route untried.")
		card.thread=_words("出发前的犹豫","a moment of hesitation before setting off")
		card.voice=_words("他这只脚还没落地呢。怕踩空的时候，试试从身边的平路开始。","That foot hasn’t landed yet. If you’re worried about the drop, start on level ground.")
	if why=="harvest/29":
		card.thread=_words("想早些见到成效的心情","the urge to see results right away")
		card.scene=_words("进展和回音，未必来得一样快。","Progress and feedback can come at different speeds.")
		card.stake=_words("盯着第一点动静，很容易低估已经做好的部分。","Waiting for an early sign can hide how far you’ve come.")
		card.action=_words("先问清什么时候能看出成效。","Find out when a result could reasonably show.")
	if why=="agreement":
		card.action=_words("把答应过的事各说一遍，看看两边听到的是否一样。","Say what you each agreed to. Do the two accounts match?")
	if other:card.core=alternative
	if ctx.q.spread=="F" and id=="46" and role in ["self","other"]:
		if role=="self":
			card.scene=_words("你看，杯里居然探出一条鱼来。你也有过这种时候吧，聊着聊着，忽然发现自己动心了。", "A fish pops out of the cup. Have you ever realised halfway through a chat that you’re falling for someone?") if not reverse else _words("侍从盯着杯里的鱼。逆位放在你这边，我会问，玩笑开到一半，你是不是有点想说真话？","See the page watching the fish? Reversed on your side, I wonder if there’s something you meant to say when you joked.")
		else:
			card.scene=_words("侍从好奇地瞧着杯里的鱼。对方会主动来找你，接着聊上次没说完的事吗？","The page is curious about that fish. Do they come back to pick up a conversation you left unfinished?") if not reverse else _words("这张侍从是倒着的。那句玩笑到底算不算表白，我也拿不准。看对方后来怎么做。","The page is upside down. I can’t tell if that joke was a confession. What did they do afterwards?")
	if ctx.q.spread=="F" and id=="66" and role=="bond" and not reverse:
		card.scene=_words("星币三上这几个人在一起干活。下次一起做顿饭，看看你俩合不合拍。","The three people on this card are working together. How about cooking a meal together and seeing how you get along?")
	if card.meeting:
		card.scene=observations.meeting[id][int(reverse)][lang]
	card.text=_reading(card)
	if card.meeting:return card
	if reverse and why=="primary" and id in ["4","18","70"]:
		card.text=_join([card.text,alternative])
	elif reverse and why=="primary" and role in ["below","hopes","past"]:
		# Without supporting evidence an alternative is a possibility, not
		# a second conclusion. It stays on the card it belongs to.
		card.text=_join([card.text,alternative])
	return card

# Tags carry lexical evidence, never a positive or negative score.
# Only compare slots joined in the chosen spread. “t” has a direction.
const LINKS := [
	["不确定","清晰","t lift aid span effect","想不通的地方，后来有一件事可以核实。先看那一件。","There’s a chance to check one of the unknowns. Start with that."],
	["清晰","不确定","t span test","原先有把握的地方又多了疑问，留点时间重看一遍。","A new doubt may unsettle an earlier answer. Allow time for a second look."],
	["负担","合作","aid lift t effect","一个人扛着费劲，这份担子也许能分给别人一点。","Some of that load could be shared."],
	["疲惫","停顿","aid t span","歇一歇也算进安排里，才知道手里的活究竟接不接得下。","Allow for rest before deciding how much really fits."],
	["独立","连接","t bond span","从自己作主到和人商量，别忘了留一份自己的时间。","As a solo decision becomes a shared one, keep some time to yourself."],
	["结构","开始","test aid root aim","定好的办法和新念头撞在一起了。有没有一小处能让出来试试？","A settled method meets a fresh idea. Is there room for a small trial?"],
	["束缚","释放","t aid span","原来不好推开的事，开始有了商量的余地。","There may be a little give in a restriction that used to feel fixed."],
	["希望","资源","root test context goal_check","心里想做的，得和手里真能拿出来的东西对一对。","Measure the hope against the resources actually available."],
	["资源","行动","lift t aid effect","手边已经有些条件，下一步就看哪一样能先用上。","Some of the means are there. Which could you put to use first?"],
	["行动","停顿","t test span","前面走得快，到这里放慢了。先看看是在等谁的回音。","The pace drops. Is there a reply you’re waiting for?"],
	["停顿","行动","t aid span","等了一阵，接下来可以用一件小事试试时机。","After a wait, a small attempt could test the timing."],
	["选择","分歧","test bond context","要选的事情里，有个分歧值得先说开。","Before choosing, bring one difference of opinion into the open."],
	["练习","认可","t span lift","这阵子反复做的功夫，有机会让旁人也看见。","There’s a chance for someone else to notice the work you’ve been putting in."],
	["过度","平衡","aid t effect","与其再添一件，不如把原先占得太满的那一项挪开一点。","Make room by easing the biggest demand before adding anything else."],
	["失落","希望","t span","遗憾还在，也开始有了值得等一等的事。","Alongside the disappointment, something worth looking forward to may emerge."]]

func _connect(a:Dictionary,b:Dictionary,edge:Array,domain:String) -> Dictionary:
	var key:String=a.signature+"/"+b.signature
	var kind:String=edge[2]
	var best:={}
	var temporal:=kind in ["t","span"]
	for rule in combinations.get(key,[]):
		if rule.domain!="*" and rule.domain!=domain:continue
		if rule.edge=="t" and not temporal:continue
		if rule.edge not in ["*","t",kind]:continue
		if rule.edge=="aid" and a.role not in ["challenge","obstacle"]:continue
		if rule.edge=="*" and kind not in ["t","lift","test","context","bond","root","aid","span","effect","choice","want"]:continue
		if rule.edge=="*" and kind=="aid" and a.id in ["0","4"] and b.id in ["0","4"]:continue
		var score:=5+int(rule.edge!="*")*3+int(rule.domain!="*")*4
		if score>best.get("score",0):
			best={"rule":"pair/"+key+"/"+rule.edge+"/"+rule.domain,"score":score,"text":rule.text[lang]}
	if best.is_empty():
		for link in LINKS:
			if link[0] in a.tags and link[1] in b.tags and kind in link[2].split(" "):
				if link[0]=="独立" and domain not in ["friendship","love","career","general"]:continue
				best={"rule":"tag/"+str(LINKS.find(link)),"score":2,"text":link[3+lang]}
				break
	if not best.is_empty():
		best.focus=[int(edge[0]),int(edge[1])]
		best.kind=kind
	return best

func _part(rule:String,focus:Array,text:String,ctx:Dictionary) -> Dictionary:
	var ids:=[]
	var roles:=[]
	for index in focus:
		ids.append(ctx.order[index])
		roles.append(ctx.slots[index])
	return {"rule":rule,"focus":focus,"ids":ids,"roles":roles,"text":text}

func _pattern(ctx:Dictionary) -> Dictionary:
	if ctx.order.size()<5:return {}
	var suits:={}
	var ranks:={}
	var courts:=[]
	for i in ctx.order.size():
		var card:Dictionary=source[ctx.order[i]]
		if not suits.has(card.suit):suits[card.suit]=[]
		suits[card.suit].append(i)
		if card.arcana=="Major":continue
		if card.court:courts.append(i)
		if not ranks.has(card.rank):ranks[card.rank]=[]
		ranks[card.rank].append(i)
	var theme:={
		"Major":["几张大牌落在一处。先把长久要做的决定和眼前的琐事分开。","Several major cards stand out. Separate lasting decisions from immediate errands."],
		"Wands":["权杖占得多，留意最初的兴头能撑到哪一步。","With so many Wands, watch how far the first burst of effort carries."],
		"Cups":["圣杯不少。几处转折，和相处时的感受有关。","Cups run through this spread. Notice how the mood shifts between people."],
		"Swords":["好几处都有宝剑，听清楚和说清楚一样要紧。","Swords keep returning. Listening closely matters as much as speaking clearly."],
		"Pentacles":["星币反复出现。算算手里的时间和用得上的东西吧。","Pentacles recur. Take stock of time and the things you can put to use."]}
	for key in suits:
		if suits[key].size()<3 or not theme.has(key):continue
		var lead:=true
		for other in suits:
			if key!=other and suits[other].size()+2>suits[key].size():lead=false
		if lead:return _part("suit/"+key,suits[key],theme[key][lang],ctx)
	if courts.size()>=3:
		return _part("court",courts,_words("几张人物牌，我会当成几种做事的方式。哪一种现在最合用？","I’d read these court cards as ways of acting. Which fits just now?"),ctx)
	for rank in ranks:
		if ranks[rank].size()>=3:
			return _part("rank/"+str(rank),ranks[rank],_words("同一个数字在好几个花色里出现。把这几张放在一块，看看哪件事换了个样子又来了。","The same number turns up in different suits. Where does the same issue come back in another guise?"),ctx)
	return {}

func _period(card:Dictionary)->String:
	return _words("%s抽到%s。","%s brings %s.")%[label(card.role),_named(card)]+_words(""," ")+card.scene

func _chapters(ctx:Dictionary,c:Array,links:Array) -> Array:
	var q:Dictionary=ctx.q
	var lead:String=q.lens[lang]
	var n:=c.size()
	var result:=[]
	var lines:=[]
	# Never scatter unrelated keywords across a paragraph. Use each print's
	# observation or its scene, and keep advice beside the scene it refers to.
	match q.spread:
		"D":return []
		"C":
			lines=[c[0].picture,c[0].scene,_words("横在上面的是%s。","Crossing it is %s.")%_named(c[1]),c[1].scene,c[1].stake]
			result.append(_part("centre/"+q.focus,[0,1],_join(lines),ctx))
			lines=[_words("往前找原因，我会看%s。","I’d look back at %s.")%_named(c[2]),c[2].scene,_words("眼下，","Right now? ")+c[0].scene,_words("接下来，","Next, I’d watch for this. ")+c[3].scene]
			result.append(_part("from_then_to_now",[2,0,3],_join(lines),ctx))
			lines=[c[4].picture,c[4].scene,_words("你心里也有这层顾虑吗？","Is this part of what’s on your mind?"),c[5].scene,c[8].scene]
			result.append(_part("roots_and_aims",[4,5,8],_join(lines),ctx))
			lines=[c[6].scene,c[6].action,_words("还有件事要看周围的人。","Other people have a part in this, too."),c[7].scene,_words("近期，","In the short term, I’d watch for this. ")+c[3].scene,_words("时间再长一点，","Further ahead? ")+c[9].scene]
			result.append(_part("conditions",[6,7,3,9],_join(lines),ctx))
		"B":
			lines=[c[0].picture,c[0].scene,_words("选甲，","With A, here’s what stands out. ")+c[1].scene,_words("选乙呢？","And with B? ")+c[3].scene]
			result.append(_part("fork",[0,1,3],_join(lines),ctx))
			for i in [1,3]:
				var path:=_words("要是选甲，","For A, look at the first card. ") if i==1 else _words("要是选乙，","For B, look at the first card. ")
				lines=[path+c[i].picture,c[i].scene,c[i].action,_words("往后呢？","And later? "),c[i+1].scene,c[i+1].stake]
				result.append(_part("first_path" if i==1 else "second_path",[i,i+1],_join(lines),ctx))
		"F":
			lines=[c[0].scene]
			if c[1].id!="46":
				lines.append(_words("%s落在对方这边。","On their side I see %s.")%_named(c[1]))
			lines.append(c[1].scene)
			lines.append(c[2].scene)
			if q.focus in ["reciprocity","impression","expectation"]:lines.append(lead)
			result.append(_part("two_views/"+q.focus,[0,1,2],_join(lines),ctx))
			lines=[c[3].picture,c[3].shadow,_words("下一张是%s。","Next is %s.")%_named(c[4]),c[4].scene,c[4].stake]
			result.append(_part("where_it_leads",[3,4],_join(lines),ctx))
		"W","H","Y","M","T":
			if n==3:
				lines=[_period(c[0]),_period(c[1]),_period(c[2])]
				result.append(_part("time/"+q.horizon,[0,1,2],_join(lines),ctx))
			else:
				lines=[lead,_period(c[0]),_period(c[-1])]
				result.append(_part("time/"+q.horizon,[0,n-1],_join(lines),ctx))
				for i in range(0,n-1,3):
					var end:=mini(n-1,i+2)
					lines=[]
					for j in range(i,end+1):lines.append(_period(c[j]))
					result.append(_part("period/"+str(i),range(i,end+1),_join(lines),ctx))
				if n==7:result.append(_part("weekend",[5,6],_join([_period(c[5]),_period(c[6]),c[6].action]),ctx))
		"A":
			lines=[c[0].scene,_words("我会多看一眼这张%s。","I’d take another look at %s.")%_named(c[1]),c[1].picture,c[1].shadow,_words("要是我，先试试%s的办法。","I’d take my cue from %s.")%_named(c[2]),c[2].action]
			result.append(_part("difficulty/"+q.focus,[0,1,2],_join(lines),ctx))
		"E":
			lines=[c[0].picture,c[0].scene,_words("能不能成，我会看中间的%s。","What might make the difference? Look at %s in the middle.")%_named(c[1]),c[1].scene,c[2].scene,c[2].action]
			if q.focus=="exam":lines.insert(2,lead)
			result.append(_part("potential/"+q.focus,[0,1,2],_introduction(c) if q.focus=="meeting" else _join(lines),ctx))
		"R":
			lines=[c[0].scene,c[1].picture,c[1].scene,_words("往后看，","Looking ahead, I’d watch for this. ")+c[2].scene,c[2].action]
			result.append(_part("relationship/"+q.focus,[0,1,2],_join(lines),ctx))
		"G":
			# Read the difficulty against the opportunity and finish on one move.
			# The individual card readings still give all three interpretations.
			var opening:=_words("那机会在哪儿呢？","Where’s the opportunity, then?")
			match q.domain:
				"love":opening=_words("那要怎么走近一点呢？","What might bring you closer?")
				"study":opening=_words("接下来学什么，我会看这张%s。","For your next study session, look at %s.")%_named(c[1])
				"career":opening=_words("工作上倒有个地方值得试试。","Here’s what I’d try at work.")
				"friendship":opening=_words("你倒可以先做一件事。","You could make the first move.")
				"money":opening=_words("钱的事，中间这张提醒得挺具体。","That middle card suggests something practical.")
			lines=[c[0].picture,c[0].scene,_words("有点麻烦的是%s。","The catch is %s.")%_named(c[2]),c[2].scene,opening,c[1].scene,c[1].action]
			result.append(_part("opening/"+q.focus,[0,1,2],_join(lines),ctx))
	# Any extra relationship link must make sense before a first date.
	if q.focus=="meeting":return result
	var pattern:=_pattern(ctx)
	if not pattern.is_empty():result.append(pattern)
	var used:={}
	var added:=0
	for link in links:
		if used.has(link.rule):continue
		used[link.rule]=true
		result.insert(1+added,_part(link.rule,link.focus,link.text,ctx))
		added+=1
		if added>=(3 if n>=5 else 1):break
	return result

func plan(qid:String,order:Array,orient:Dictionary,locale:String) -> Dictionary:
	if qid!=DAILY and not catalog.questions.has(qid):return {}
	var q:=question(qid)
	var spec:=spread(qid)
	if order.size()!=spec.slots.size():return {}
	var neighbours:=[]
	var seen:={}
	for id in order:
		if not meanings.has(id) or seen.has(id) or orient.get(id,"") not in ["upright","reversed"]:return {}
		seen[id]=true
		neighbours.append([])
	for edge in spec.edges:
		neighbours[int(edge[0])].append(int(edge[1]))
		neighbours[int(edge[1])].append(int(edge[0]))
	lang=int(locale=="en")
	var ctx:={"q":q,"slots":spec.slots,"domain":q.domain,"order":order,"orient":orient,"neighbours":neighbours}
	var resolved:=[]
	var links:=[]
	for i in order.size():resolved.append(_resolve(i,ctx))
	for edge in spec.edges:
		var found:=_connect(resolved[int(edge[0])],resolved[int(edge[1])],edge,q.domain)
		if found.is_empty():continue
		var at:=0
		while at<links.size() and links[at].score>=found.score:at+=1
		links.insert(at,found)
	return {"version":VERSION,"question":qid,"spread":q.spread,"domain":q.domain,"horizon":q.horizon,
		"cards":resolved,"links":links,"chapters":_chapters(ctx,resolved,links)}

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
