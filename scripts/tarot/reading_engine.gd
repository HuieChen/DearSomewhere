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
var meanings: Dictionary = {}
var combinations: Dictionary = {}
var lang := 0

func _init() -> void:
	catalog = _data("questions")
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

func _reading(info:Dictionary) -> String:
	var scene:String=info.scene
	var stake:String=info.stake
	var action:String=info.action
	var role:String=info.role
	# Keep the antecedent beside the observation. Some of the actions refer
	# to things on that very card, e.g. an unsent message, a bill or a date.
	match role:
		"challenge","obstacle":
			if info.layout=="G":return _join([scene,stake if info.domain=="money" and info.signature=="31r" else info.shadow])
			return _join([scene,stake,_words("这里面，哪一步最容易出岔子？","Where might that go wrong?")])
		"advice":
			# Keep the scene and its concrete action in the overview. Here
			# the player can ask what the card would change in this question.
			var follow:=_words("这让你想起了最近的哪件事？","Does that remind you of anything that happened lately?")
			match info.domain:
				"career":follow=_words("照这个想法，明天开工时你会先做什么？","With that in mind, what would you do first at work tomorrow?")
				"study":follow=_words("哪一门功课让你想起了这件事？","Does that remind you of a particular class?")
				"love":follow=_words("下次两个人坐下来，你想怎么开口？","How would you begin the next time the two of you sit down together?")
				"friendship":follow=_words("下回碰面，有没有一句话想当面说？","Is there something you’d like to tell them in person next time?")
				"money":follow=_words("要试算一遍，你想先翻出哪一笔账？","Which entry in your books would you check first?")
			return _join([info.core,follow])
		"past":
			return _join([_words("这张往回看，哪一点还影响着你？","Looking back, what part of this still affects you?"),scene,stake])
		"above":
			return _join([scene,_words("这里面，你最想改变的是哪一件事？","What would you most like to change about that?"),action])
		"below":
			return _join([_words("有件事可能比表面上看起来更要紧。","One detail may matter more than it seems."),scene,stake])
		"external","factor":
			return _join([_words("也看看周围的情形吧。","Look at the circumstances, too."),scene,stake])
		"hopes":
			return _join([scene,stake,_words("想到这里，你是松了口气，还是有点放不下？","Does the thought bring relief, or does it make you uneasy?")])
		"other":
			return _join([_words("只看你们来往时能看见的事。","I’d go by what you can see in your exchanges."),scene,action])
		"self","view":
			return _join([scene,stake,action])
		"bond","relation":
			return _join([scene,stake])
		"near":
			return _join([_words("接下来，先看有没有这个变化。","Here’s one change to watch for next."),scene,stake])
		"end_a","end_b":
			return _join([scene,stake])
		"outcome","trend","future":
			return _join([_words("照眼下的走法，有这样一种可能。","If things continue as they are, here’s one possibility."),scene,stake])
		"prep":
			return _join([scene,action])
		"chance":
			return _join([scene,stake,action])
		"path_a","path_b","pivot":
			return _join([scene,stake,action])
		"theme":
			var when:=_words("明天要是碰上这样的情形，","If that comes up tomorrow, here’s what I’d try. ") if info.horizon=="tomorrow" else _words("今天可以这么试试，","Here’s what I’d try today. ")
			return _join([info.voice,scene,when+action])
		"present":
			return _join([scene,stake])
		_:
			return _join([scene,stake,action])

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
	card.text=_reading(card)
	if ctx.slots.size()==3 and not ((i==0 and ctx.q.spread in ["E","G"]) or (i==1 and ctx.q.spread=="A")):
		card.text=_join([card.voice,card.text])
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

func _chapters(ctx:Dictionary,c:Array,links:Array) -> Array:
	var q:Dictionary=ctx.q
	var lead:String=q.lens[lang]
	var n:=c.size()
	var result:=[]
	var lines:=[]
	# Use a separate vocabulary for the conversation between cards. A stake
	# or action in a domain triple can refer back to its scene. Never lift
	# such a sentence out of context and put it next to a different card.
	match q.spread:
		"D":return []
		"C":
			var across:=_words("横过来的%s，让我留意到%s。","The crossing card, %s, points to %s.")
			match q.domain:
				"career":across=_words("问工作的事，横过来的%s让我想到%s。","At work, the crossing card, %s, draws my eye to %s.")
				"study":across=_words("再看%s。读书时，留心%s。","Now look at %s. In your studies, watch for %s.")
				"love":across=_words("再看%s。两个人相处时，留心%s。","And %s? Have you noticed %s when you’re together?")
			lines=[lead,c[0].voice,across%[c[1].name,c[1].thread],c[1].shadow]
			result.append(_part("centre/"+q.focus,[0,1],_join(lines),ctx))
			lines=[_words("左边让我想起%s。眼下，我看到的是%s。再往前一步，留意%s。","On the left I see %s. In the centre I see %s. For the next step, watch for %s.")%[c[2].thread,c[0].thread,c[3].thread]]
			result.append(_part("from_then_to_now",[2,0,3],_join(lines),ctx))
			lines=[_words("上面这张让我想到%s。底下这张讲的是%s。","The card above brings %s to mind. Underneath I see %s.")%[c[4].thread,c[5].thread],_words("说到%s，最让你挂心的是什么？","When you think of %s, what stays with you?")%[c[8].thread]]
			result.append(_part("roots_and_aims",[4,5,8],_join(lines),ctx))
			lines=[_words("第七张，%s。","The seventh card is %s.")%c[6].name,c[6].scene,c[6].action,_words("身边还有件事值得留意，那就是%s。要是第四张说的变化真的出现了，往后可能会碰到%s。","Take %s into account, too. If the change in the fourth card comes about, you may eventually see %s.")%[c[7].thread,c[9].thread]]
			result.append(_part("conditions",[6,7,3,9],_join(lines),ctx))
		"B":
			lines=[lead,_words("你在掂量的，可能是%s。走甲，留意%s。走乙，就得看看%s。","At the fork I see %s. On A, consider %s. On B, consider %s.")%[c[0].thread,c[1].thread,c[3].thread]]
			result.append(_part("fork",[0,1,3],_join(lines),ctx))
			for i in [1,3]:
				var path:=_words("走甲这边，头一件要考虑的是这个。","Here’s what stands out about A.") if i==1 else _words("要是选乙呢？","And if you went with B?")
				lines=[path,c[i].voice,_words("再往后，%s让我想到%s。","Further on, %s suggests %s.")%[c[i+1].name,c[i+1].thread]]
				result.append(_part("first_path" if i==1 else "second_path",[i,i+1],_join(lines),ctx))
		"F":
			lines=[lead,_words("你这边，我会留意%s。轮到对方，这张让我想到%s。","On your side I see %s. In the way they respond, look for %s.")%[c[0].thread,c[1].thread],c[2].voice]
			result.append(_part("two_views/"+q.focus,[0,1,2],_join(lines),ctx))
			lines=[_words("第四张是%s。你们相处时，我会留心这一点。","The fourth card is %s. Here’s what I’d watch for between you.")%c[3].name,c[3].shadow,_words("下一张让我想到%s。","The next card suggests %s.")%[c[4].thread]]
			result.append(_part("where_it_leads",[3,4],_join(lines),ctx))
		"W","H","Y","M","T":
			if n==3:
				var turn:=_words("往回看，我想到%s。眼下要留意%s。再往前一步，我想到%s。","Looking back, I see %s. Today I see %s. Later, you might notice %s.") if q.spread=="T" else _words("头一个月是%s。到了第二个月，留心%s。第三个月，我会回头看看%s。","In the first month, I see %s. In the second month, watch for %s. By the third you may begin to see %s.")
				lines=[lead,turn%[c[0].thread,c[1].thread,c[2].thread]]
				result.append(_part("time/"+q.horizon,[0,1,2],_join(lines),ctx))
			else:
				lines=[lead,_words("一开始是%s。到了%s，留意%s。","We start with %s. By %s, see if you notice %s.")%[c[0].thread,label(c[-1].role).to_lower(),c[-1].thread]]
				result.append(_part("time/"+q.horizon,[0,n-1],_join(lines),ctx))
				# The seventh day gets its own bridge to the end of the week.
				for i in range(0,n-1,3):
					var end:=mini(n-1,i+2)
					var line:=_words("到了%s，留心%s。","Around %s, keep an eye out for %s.")
					if i==3:line=_words("再看看%s。那张牌讲的是%s。","Look again at %s. That card speaks of %s.")
					if i==6:line=_words("这三张里，%s的%s最值得回头看。","Of these three, look again at %s. It suggests %s.")
					if i==9:line=_words("快到年尾，%s还要看一看%s。","As the year winds down, check back in %s for %s.")
					lines=[_words("%s是%s。","For %s I drew %s.")%[label(c[i].role),c[i].name],c[i].voice,line%[label(c[i+1].role).to_lower(),c[i+1].thread],_words("再翻到%s，我想到的是%s。","Looking ahead to %s, I see %s.")%[label(c[end].role).to_lower(),c[end].thread]]
					result.append(_part("period/"+str(i),range(i,end+1),_join(lines),ctx))
				if n==7:result.append(_part("weekend",[5,6],_join([_words("第六天说过的%s，到最后一天还有影响吗？","Does %s on day six still matter on day seven?")%[c[5].thread],c[6].voice]),ctx))
		"A":
			lines=[lead,c[1].voice,c[1].shadow,_words("眼下说到%s，%s倒让我想到一个办法。","As for %s, %s gives me an idea.")%[c[0].thread,c[2].name],c[2].scene,c[2].action]
			result.append(_part("difficulty/"+q.focus,[0,1,2],_join(lines),ctx))
		"E":
			lines=[lead,c[0].voice,_words("还要把%s算进去。往后，留意%s。","Allow for %s as well. Further along, watch for %s.")%[c[1].thread,c[2].thread]]
			result.append(_part("potential/"+q.focus,[0,1,2],_join(lines),ctx))
		"R":
			lines=[lead,_words("你注意到的也许是%s。两个人相处时，留意%s。","You may be noticing %s. When you’re together, look for %s.")%[c[0].thread,c[1].thread],_words("至于往后，%s让我想到%s。","A little further ahead, %s suggests %s.")%[c[2].name,c[2].thread]]
			result.append(_part("relationship/"+q.focus,[0,1,2],_join(lines),ctx))
		"G":
			lines=[lead,c[0].voice,_words("第二张让我想到%s。只是，别忽略了%s。","The second card brings %s to mind. Keep an eye out for %s, too.")%[c[1].thread,c[2].thread]]
			result.append(_part("opening/"+q.focus,[0,1,2],_join(lines),ctx))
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
