extends RefCounted

# Indexed by the same Smith card IDs as cards_source.json. Each pair is zh, en.
const DAILY := [
	[["他脚边那只小狗都等不及了。今天要是有人约你去个没去过的地方，去瞧瞧呀。","That little dog can’t wait. If someone asks you along somewhere new today, I’d go."],["你看他，都快踩空了。出门前再摸摸口袋吧。","He’s a step from the edge. Check your pockets before you go."]],
	[["瞧，这桌上什么都有。今天那件发愁的事，你自己兴许就能办成。","Look at that table. I bet what you need is already within reach."],["他这双手可真会变戏法。今天听见漂亮话，先别忙着信。","Clever hands, those. I’d take a fine promise with a pinch of salt today."]],
	[["她把卷轴藏了一半。今天有人话说到一半，就陪她坐会儿。","Half her scroll is hidden. If someone trails off today, sit with them a little."],["隔着帘子，哪儿看得清呢？有想问的就去问吧。","Hard to see through a curtain, isn’t it? You could always ask."]],
	[["麦子都这么高了。前阵子费心照看的事，今天去瞧瞧，兴许有收成了。","Look how tall the wheat is. That little project of yours may be coming along."],["麦子多得都弯了腰。今天有人来你家吃饭，给自己也留一碗呀。","See the wheat bending? If you have guests today, save a bowl for yourself."]],
	[["我看他这把椅子很稳。今天约人，把时间地点定准就行。","That’s a solid seat. Set a time and a place today, and stick to them."],["石头椅子坐久了也硌人。今天有件事，通融一下吧。","Even a throne gets uncomfortable. You can bend a rule today."]],
	[["钥匙在他脚边呢。这活儿谁做得久，去问谁。","See the keys at his feet? Ask the old hand how it’s done."],["他脚边有两把钥匙呢。今天谁再说只有这一个办法，你可得多问一句。","Two keys at his feet. If they say there’s only one way, ask again."]],
	[["看这两个人，总得两边都点头。今天要是想约谁，当面问吧，省得等回信。","Talk it over in person. You can’t see a nod in a letter."],["两个人都在牌上呢。今天这件事，先听听另一位想不想去。","Two people on this card. Has the other one said they want to go?"]],
	[["两头都在等你？先定好去哪头，车就好赶了。","Expected in two places? Pick your first stop and you’ll get moving."],["瞧这两个家伙，各想往一边走。你今天可别跟着乱跑。","Those two want to go different ways. You needn’t chase them both."]],
	[["她摸摸狮子的下巴，狮子就安静了。今天轻声说，兴许更管用。","She strokes the lion’s chin. A soft voice might do the trick today."],["今天要是撑不住，就直说累了。狮子也得打盹呀。","It’s all right to say you’re tired. Even a lion needs a nap."]],
	[["这盏灯只照得到脚边。够了，今晚走一段就好。","His lamp only lights the next few steps. That’s far enough for tonight."],["提着灯走了这么远，累了吧。今天那点烦心事，坐下说给我听听？","That’s a long walk with one lamp. Pull up a chair. What’s on your mind?"]],
	[["轮子转到哪儿可说不准。今天要是临时改道，我看有戏。","You never know where that wheel will stop. A detour might suit you today."],["这轮子怎么又绕回来了。今天再遇上老麻烦，换条路试试？","The wheel’s come round again. Same trouble today? Try another way."]],
	[["她把秤端得多平。今天要是有人来评理，记得听听另一边怎么说。","See how level those scales are? If anyone wants your verdict, hear both sides."],["天平差了那么一点儿。今天要是替人算账，我会再加一遍。","Those scales look a little off. I’d add up the figures twice today."]],
	[["从他那儿看，天在底下呢。那件想不通的事，换把椅子再想。","The sky’s below him. Try thinking it over from the other side of the table."],["他能在树上挂一天，你可等不起。那封回信，今天捎句话去问问吧。","He can hang there all day. You’ve waited long enough. Ask about that letter."]],
	[["这张常把人吓一跳。你看远处，太阳出来了。旧事可以翻篇了。","This one startles people. See the sunrise? You can let an old matter rest."],["白马都快走出画了。旧事要翻篇也得慢慢来，今天舍不得扔的就留着。","The white horse is moving on. You can keep the old letter a little longer."]],
	[["看她倒水，手多稳。两边各匀出一会儿，今天就能碰上面。","Steady hands. If you can both spare a little time, you might meet today."],["杯子要满了。今天有人再托你办事，先看看接不接得下。","That cup’s nearly full. Have you room for another favour today?"]],
	[["这链子松得很。那件非做不可的事，真有那么急吗？","Those chains look loose. Is that errand really so urgent?"],["你已经能把链子摘下来了。今天就少跑那一趟吧。","You could slip that chain right off. Spare yourself the extra trip."]],
	[["轰的一声，计划全乱了。真碰上这事，先找个地方落脚。","One clap of thunder and there go the plans. Find your footing first."],["哪块砖松了，你心里有数。趁天还好，补一补。","You know which brick is loose. Mend it while the weather holds."]],
	[["你看，星星底下，她又往地里浇水了。上回没等到的消息，今天兴许有个眉目。","She’s watering the ground under those stars. You might hear back after all today."],["星星还在呢。今天没等着回音，你晚上要不要来我这儿坐坐？","The stars are still there. No word today? Come sit with me tonight."]],
	[["月亮底下，狗跟狼都快分不清了。今天听来的话，明早再信也不迟。","Dog or wolf? Hard to tell in moonlight. I’d sleep on today’s rumour."],["看清了，那是只狗，狼在另一边。今天有个误会，兴许也能说开。","Ah, the wolf is on the other side. A mix-up might clear up today too."]],
	[["你看这孩子，笑得多得意。今天有好消息，就当面去说吧。","Look at that grin. Give someone the good news in person today."],["太阳在孩子身后。今天的好事兴许来得晚，给自己留块蛋糕吧。","The sun’s behind the child. Good news might come late. Save a slice of cake."]],
	[["号角一响，全起来了。那封搁了好久的回信，今天想好怎么写了？","That trumpet wakes everyone up. Ready to answer that old letter yet?"],["号吹得够响啦。今天又想起旧账，别一个人翻来覆去算了。","There’s that trumpet again. No need to go over old regrets alone today."]],
	[["绕了一圈，终于到家了。今晚这顿饭，慢慢吃吧。","All the way round and home again. Take your time over supper."],["花环还差个结。你今天收工前，想想有没有忘了跟谁道声谢。","One last knot on the wreath. Anyone you meant to thank before you go?"]],
	[["这根木头都发芽了。今天想出了什么，趁新鲜写下来。","Even that stick is sprouting. Jot down your idea while it’s fresh."],["树枝刚冒芽，你就急着要果子啦？今天能写个开头就挺好。","Barely a bud on that wand and you want fruit? A first line will do today."]],
	[["世界都攥在手里了。今天要是有人提起远方，你大概也想动身了。","He’s holding the whole world. Talk of a faraway place might give you itchy feet."],["地球仪都快给他捂热了。要是还没定好去哪儿，今天先走最近那一站。","He’s held that globe for ages. Can’t decide? Try the nearest stop today."]],
	[["船已经出港了。等回信的工夫，够你去吃碗热的。","The ships are out. You’ve time for a hot meal while you wait for news."],["船晚了，回音也得跟着晚。下午别约得太满。","A late boat means late news. Leave your afternoon a little open."]],
	[["花都挂上了。今天要是有人招手叫你过去坐坐，就去吧。","The garland’s up. If someone waves you over today, go join them."],["花挂好了，人还没到齐。今晚来几个，就摆几双筷子。","The garland’s up. Never mind the empty chairs. Set places for whoever comes."]],
	[["五根棍子搅在一块儿。今天要商量点事，怕是得多备一壶茶。","Five sticks all tangled up. Better put on a second pot of tea for that meeting."],["五根杖碰得叮当响。今天要是吵起来，问问最早是为了什么。","All that clatter. If there’s a row today, ask what started it."]],
	[["你看，花环是给你的。人家夸你，就大大方方说声谢谢。","That wreath is for you. A simple thank you will do."],["把花环摘下来，他也走了这么远呀。今天没人夸你，来跟我说。","Wreath or no wreath, that was a long ride. Did anyone thank you today?"]],
	[["你站得比他们高，看得也远。今天有不同的主意，就说出来。","You can see farther from up there. Speak up if you see another way."],["六根杖都冲着他来了。今天要是人人都来找你帮忙，挑一件就好。","Six wands against one. If everyone asks a favour today, pick just one."]],
	[["这么多根一起飞过来！今天的消息怕是要一封接一封了。","Look at them fly! Your news might all arrive at once today."],["八根杖，飞得真快。今天要赶着寄信，地址再看一眼。","Eight wands in such a hurry. Double-check the address before you post it."]],
	[["他还守着呢。再等一会儿吧，我给你搬把凳子。","He’s still on watch. Wait a little longer. I’ll fetch you a stool."],["他额头上还缠着布呢。今天让别人替你守一会儿吧。","Look at that bandage. Let someone else take your watch today."]],
	[["抱这么多，路都看不见了。今天要送的东西多，分我两件吧。","He can barely see over that load. Busy round today? Let me carry a couple."],["十根杖抱得下，也腾不出手开门呀。今天谁要帮忙，就让他拿几根。","Ten wands and no free hand for the door. Let someone help you today."]],
	[["他把一根树枝看得这么入迷。今天有新鲜事，凑近点看。","He’s fascinated by that branch. Take a closer look at what catches your eye."],["才冒了几片叶子就不想种啦？你要还想试，下午我给你留个位置。","Tired of that little sprout already? I’ll save you a seat this afternoon."]],
	[["这匹马都等不及了。今天真想去哪儿，就赶早出门。","That horse is itching to go. Make an early start if you’re heading out."],["马跑得太快，当心错过要找的门牌。","Slow down or you’ll ride straight past the number you need."]],
	[["她脚边那只猫可不怕生。今天你先打个招呼试试。","Her cat isn’t shy. Try saying hello first today."],["谁说你得招呼所有人？学学猫，找个暖和地方坐。","Who says you have to entertain everyone? Find a warm spot like the cat."]],
	[["大家在等你带路呢。先告诉他们在哪儿碰头吧。","They’re waiting for you to lead. Tell them where to meet."],["杖都握好了，国王还得等大伙儿。今天你要是带头走，别忘了回头等等人。","Even a king has to wait. If you lead the way, wait for the others."]],
	[["杯里的水都溢出来了。那句喜欢，今天藏得住吗？","The cup’s overflowing. Can you keep that fondness to yourself today?"],["你看水都往下流了。今天要是有话憋不住，跟熟人说说吧。","All that water spilling out. You can tell an old friend what’s on your mind."]],
	[["你一杯，我一杯。今天这件事，两个人一拍即合。","One cup each. I think you’ll find yourselves agreeing today."],["碰杯之前，先问问对方是不是也这么想。","Before the toast, ask if you’re both celebrating the same thing."]],
	[["三个人举杯，少了谁都不行。想见朋友了就去叫一声。","Three cups raised together. If you miss your friends, call them over."],["三只杯子都碰到一起了。今天的悄悄话，留到散席再讲吧。","Three cups, three pairs of ears. Save the secret for the walk home."]],
	[["杯子都递到跟前了，他还低着头。今天有人叫你，别光顾着赶路呀。","He hasn’t spotted that fourth cup. Don’t hurry past someone calling your name."],["那只递杯子的手还在。上次没去成的聚会，今天再问问？","The hand is still offering that cup. Ask if the invitation still stands."]],
	[["他只顾看洒掉的酒，身后还有两杯呢。今天哪怕有人爽约，也有人愿意陪你。","Two cups are still standing. If a friend cancels today, try calling another."],["等你想回去的时候，桥还在那儿。","The bridge will still be there when you’re ready to go back."]],
	[["杯子里装着花呢。今天路过老地方，兴许会想起个老朋友。","Flowers in a cup. A familiar street might bring an old friend to mind."],["他把花放进了旧杯子。今天再去老地方，兴许会看到点新鲜事。","New flowers in an old cup. You might spot a change on your usual walk."]],
	[["七只杯子，隔着云看，个个都好。挑一个走近了瞧瞧。","Seven cups, all lovely from a distance. See one up close."],["七只杯子，只能带走一只。今天要选的时候，先想好哪只最舍不得。","Seven cups and room for one. Which would you miss most?"]],
	[["杯子没带走，人倒走得挺干脆。今天有个地方，你可以告辞了。","He left the cups behind. You might be ready to say goodbye today."],["连杯子都没带，倒还在岸边绕。今天要走，先把那句话说完。","He left his cups but he’s still by the water. Say your piece before you go."]],
	[["瞧他那副满意劲儿。今天盼着的那件小事，我看能成。","Look how pleased he is. That little wish might come true today."],["凑齐了九只杯子，怎么还不高兴？你原来想要的是什么？","Nine cups and still not happy? What did you want in the first place?"]],
	[["彩虹底下一家子都齐了。今晚你家那张桌子，兴许也能坐满。","Everyone’s out under the rainbow. You might have a full table tonight, too."],["连彩虹底下也会拌嘴呀。今天吃饭的时候，给对方递双筷子试试。","Even under a rainbow people bicker. Pass the salt at supper and see."]],
	[["杯子里居然有条鱼！今天有人来搭话，开头可能有点怪。","A fish in his cup! Someone may have an odd way of saying hello today."],["杯子里探出个鱼脑袋。今天有句玩笑，兴许是人家不好意思直说。","A fish peeking out of a cup. A shy friend may hide a question in a joke."]],
	[["他端着杯子骑得这么慢。这份心意，我看是认真送来的。","He’s riding slowly to keep the cup steady. I think he means it."],["杯子端得挺像样，马可没走几步。今天有人说要来，你就问他几点。","Fine cup, very slow horse. If someone promises to visit, ask what time."]],
	[["她捧着杯子，听得真仔细。今天有个人想跟你说说心里话。","She listens so closely. Someone might confide in you today."],["她把杯子贴得这么近。今天又听了一天别人的心事吧，你的呢？","She holds that cup close. You’ve heard everyone’s troubles. How about yours?"]],
	[["浪这么大，他坐得倒稳。今天桌上有争执，你能劝得住。","Rough water, steady seat. You could settle a quarrel at the table today."],["海面上看着平静，底下可说不准。多问一句还好吗？","Still water can hide a lot. Ask how they’re really doing."]],
	[["今天有句话，直说反倒痛快。你想好头一句了吗？","Plain words will do today. How would you start?"],["剑尖穿过了王冠，信里的话倒绕来绕去的。今天那封信，头一句就写你想说的吧。","The sword goes straight through the crown. Start today’s letter with what you mean."]],
	[["蒙着眼选，哪边都差不多。今天真要拿主意，先问清你最没底的那件事。","Hard to choose blindfolded. Ask that one awkward question before you decide."],["蒙眼布总要摘下来的。今天拿不定主意，先把两封信都读完吧。","Time to lift the blindfold. Read both letters before deciding today."]],
	[["三把剑扎在心口，看着都疼。今天听了不舒服的话，回信明早再寄吧。","Three swords through a heart. Ouch. If a note stings, sleep on your reply."],["雨还没停，心上的剑倒松了些。今天要是想说，我听着呢。","Still raining, but the swords are coming loose. I’m here if you want to talk."]],
	[["你听，四把剑，一点动静也没有。午后兴许能偷个闲，去躺一会儿吧。","Four swords and all that quiet. You might get a moment for a nap this afternoon."],["墙上三把剑，旁边还有一把。手上事再多，今天也让自己睡个午觉。","Four swords can wait. So can your errands. Take a nap today."]],
	[["他赢了，可人都走了。最后那句，我看就省了吧。","He won, but everyone’s gone. I’d let that last remark go."],["地上的剑没人捡了。上回闹得不愉快，今天见了面，谁先打声招呼呢？","Swords on the ground. After that row, who’ll say hello first today?"]],
	[["船上那两个人都坐稳了。今天要走段生路，兴许有人愿意捎你一程。","Those two have a ride across. Someone might take you part of the way today."],["都到岸边了，心里还惦记着那头。要不要捎句话？","Nearly ashore and still thinking of the other bank. Send word back?"]],
	[["他一边走一边回头看。今天有人绕着说话，多听半句。","Look at him glancing back. Listen closely if someone talks around a subject."],["他走了，还留着两把剑。上次漏说的那句，今天补上还来得及。","He left two swords behind. You still have time to say what you left out."]],
	[["她脚边还有条路。今天要是有人说办不成，换一家问问，兴许就有了。","There’s a way out by her feet. If one door’s shut today, try the one next door."],["布条一松，才发现原来能走出去。","Once the blindfold slips, you can see the way out."]],
	[["半夜坐起来想的事，白天看兴许没那么吓人。","Things that sit you up at night often look smaller by daylight."],["他把脸都捂住了。今晚要是还为那件事睡不着，来敲我的门吧。","His face is buried in his hands. If it keeps you up tonight, knock on my door."]],
	[["你看，剑后头的天都亮了。今天再想昨晚那件事，大概没那么难熬了。","See the dawn beyond those swords? Today may be a little easier than last night."],["天边刚透亮呢。你才缓过来，今天可别把活儿全揽回去。","Just a sliver of daylight. You’re on the mend. Take it easy today."]],
	[["这风把话都吹到哪儿去了？听到新鲜事，记得问问出处。","News travels on this wind. Ask where it came from."],["风把树都吹歪了。今天听来的消息，传到你这儿怕是变了样。","That wind’s bent the trees. A story may have changed on its way to you."]],
	[["瞧他赶得这么急。今天有句话，得在人走之前说。","Look at him hurry. Say what you need to before they leave."],["马跑得快，嘴可别跟着跑。今天听完最后几个字再答。","Let the horse do the rushing. Hear the last few words before you answer."]],
	[["她伸了只手，请人过来讲。你今天也可以当面问个明白。","She’s inviting someone closer. Ask your question face to face today."],["她把剑举得笔直。今天那封信写完念一遍，听着是不是有点冲？","That sword has a sharp edge. Read your letter aloud. A little sharp too?"]],
	[["他坐在正中间，谁也不偏。今天的事，照你亲眼见的讲。","He sits squarely in the middle. Tell it just as you saw it."],["他面前这把剑有两面。今天要替人评理，可得听听另一头怎么说。","Two edges to that sword. Hear both sides before you settle a quarrel."]],
	[["从云里伸出一只手，真舍得。今天来的好差事，值得问问。","Quite an offer from that hand in the clouds. Ask what the job involves."],["眼睛光看那枚钱，别忘了门外还有好长的路。今天算账记得把路费加上。","See the long road beyond that coin? Count the fare in today’s bargain."]],
	[["他两只手都没闲着。今天这两件事，轮着做刚好。","Both hands busy. You can take turns with those two jobs today."],["再添一样可就要掉了。先放下一件吧。","One more and something will drop. Put one thing down."]],
	[["拿图纸的和干活的凑到一起了。今天碰上行家，记得把那张草稿拿给他看。","Plans and tools, all in one place. Show that sketch to someone who knows the job."],["三个人围着一张图纸。开工前最好说好，谁带工具，谁带午饭。","Three people, one plan. Who’s bringing tools and who’s bringing lunch?"]],
	[["抱得这么紧，连手都腾不出来。今天有样东西，借出去也无妨。","He’s holding on so tight he can’t move. You could lend something out today."],["这么多钱，可不能一直攥着。你抽屉里收了好久的东西，今天兴许派得上用场。","That’s a tight grip. Something in your drawer might come in handy today."]],
	[["雪里走着多冷啊。那扇窗还亮着呢。今天遇到难处，敲敲门试试。","Cold out there, isn’t it? That window’s lit. If you need a hand today, knock."],["有人给你开门，就进去暖暖手再走。","If someone opens the door, warm your hands before you head on."]],
	[["他手里还有杆秤。想帮忙，先问人家缺什么吧。","See the scales in his hand? Ask what’s needed before you offer."],["天平总该换一头重了。今天要是有人来还你人情，就收下吧。","Let the scales tip your way for once. Accept the favour today."]],
	[["他都快把果子盯熟了。今天要是还没回音，就再容人家一两天吧。","He’s trying to stare the fruit ripe. No word today? Give it another day or two."],["这块地费了你不少力气。换个地方种呢？","You’ve put a lot into that patch. How about trying another spot?"]],
	[["你瞧，他刻得一枚比一枚齐整。今天再试一次，手上就有准头了。","Each coin’s neater than the last. Give it one more go today. Your hand’s steadier."],["他盯得可够仔细的。今天再改一遍之前，离远些看看。","He’s intent on that coin. Step back before you redo your work today."]],
	[["这一园子都是她自己种的。头一串熟葡萄，你留着自己吃。","She grew the whole garden. Keep the first ripe grapes for yourself."],["园子修得漂亮，可你有空坐下来看看吗？","Lovely garden. When did you last sit down and enjoy it?"]],
	[["老人、小孩、两只狗，都在一块儿。今天回家听听老故事吧。","Three generations and two dogs. A good day for a family story."],["这拱门底下住了好几代人。今天碰上新难处，老规矩也能改一改。","Generations under one arch. An old family rule might need a change today."]],
	[["他把那枚钱翻来覆去地看。今天想学什么，就从看人家做起。","He’s studying that coin. Watch someone at work if you want to learn today."],["那枚钱看了快半天了。纸笔都买齐，今天就写头一行吧。","He’s studied that coin long enough. You’ve got the pen. Try the first line."]],
	[["这匹马走得慢，可从没落下过一站。你照平常的步子走就好。","A slow horse, but it never misses a stop. Your usual pace will do."],["又走同一条街？今天从另一头走看看。","The same street again? Try starting at the other end."]],
	[["她脚边还有只兔子呢。今天多备一把椅子，兴许有客人来。","There’s a rabbit at her feet. Put out a spare chair in case someone drops by."],["她膝上还搁着东西呢。光顾着给别人添茶，自己那杯都凉啦。","Her lap’s full already. You’ve been pouring tea for everyone. Yours is cold."]],
	[["瞧他身边的葡萄，长得多好。你攒下的经验，今天有人用得着。","Grapevines all round his chair. Someone could use what you’ve learned today."],["椅子上都刻着牛头，脾气可真够硬的。今天让别人做一回主？","Bulls on his throne. Let someone else have the last word today?"]],
]

# Short cues on the paper let the reader relate Xia’s remark to the actual
# card. Each row is [upright zh/en, reversed zh/en] in deck order.
const THEMES := [
	["新的旅程","a fresh start","冒失","a careless step"],
	["善用手边的本事","resourcefulness","花言巧语","a clever bluff"],
	["直觉","intuition","没说出口的事","a hidden doubt"],
	["滋养与丰收","care and growth","耗尽心力","giving too much"],
	["秩序与担当","steady leadership","管得太严","a rigid rule"],
	["前人的经验","tradition","自己的判断","questioning custom"],
	["彼此的选择","a shared choice","心意不合","a disagreement"],
	["认定方向","determination","乱了方向","losing direction"],
	["温柔的力量","quiet courage","信心不足","self-doubt"],
	["独处与思索","solitude","与人疏远","isolation"],
	["转机","a turn of luck","旧事重演","an old pattern"],
	["公平与责任","fairness","失了公允","an unfair deal"],
	["换个角度","a new perspective","徒劳的等待","a long delay"],
	["旧事告一段落","an ending","舍不得放手","resisting change"],
	["调和","balance","顾此失彼","imbalance"],
	["难解的牵绊","attachment","松开的束缚","breaking free"],
	["突如其来的变化","a sudden upheaval","回避改变","avoiding change"],
	["重拾希望","renewed hope","灰心","discouragement"],
	["朦胧与疑虑","uncertainty","疑团渐解","growing clarity"],
	["坦率的快乐","simple joy","迟来的喜悦","joy delayed"],
	["回应召唤","a call to act","自我怀疑","second thoughts"],
	["圆满","completion","还差最后一步","unfinished business"],
	["灵感萌芽","a spark of interest","迟迟未动","a slow start"],
	["筹划远行","making plans","害怕迈出门","fear of change"],
	["等待回音","looking ahead","耽搁","a delay"],
	["安顿与庆祝","a homecoming","归属感不足","feeling out of place"],
	["各有主张","competition","避开争执","avoiding a fight"],
	["得到认可","recognition","被人忽略","overlooked efforts"],
	["守住立场","standing firm","应接不暇","feeling overwhelmed"],
	["消息来得快","swift news","消息受阻","a crossed message"],
	["最后的坚持","resilience","精疲力竭","exhaustion"],
	["背得太多","a heavy load","卸下重担","sharing the load"],
	["好奇心","curiosity","三分钟热度","a passing fancy"],
	["一股冲劲","bold action","性子太急","impatience"],
	["自在与热情","confidence","心里没底","insecurity"],
	["带头做事","leadership","急着做主","impatience"],
	["感情流露","new affection","藏着心事","bottled-up feelings"],
	["两情相悦","mutual trust","误会","mixed signals"],
	["朋友相聚","friendship","被落在一旁","feeling left out"],
	["心不在焉","disinterest","重拾兴趣","a fresh interest"],
	["失落","regret","慢慢释怀","acceptance"],
	["旧日的情分","fond memories","留恋过去","living in the past"],
	["眼花缭乱","many choices","想清楚了","a clear choice"],
	["转身离开","moving on","去留两难","a difficult goodbye"],
	["心愿得偿","contentment","心里仍有空缺","a hollow victory"],
	["一家团聚","togetherness","家里的分歧","tension at home"],
	["意外的心意","a sweet surprise","羞于开口","shyness"],
	["真诚的邀请","an invitation","空头承诺","an empty promise"],
	["体谅","empathy","太在意别人","emotional strain"],
	["沉得住气","composure","心绪起伏","a shifting mood"],
	["想通了","a clear thought","思绪打结","confusion"],
	["难以抉择","a stalemate","必须面对的事","a decision due"],
	["伤心事","heartache","伤口渐愈","healing"],
	["歇息","rest","闲不下来","restlessness"],
	["赢了也不痛快","a costly win","握手言和","making peace"],
	["渡过难关","a passage to calm","难舍旧岸","resisting a move"],
	["另寻办法","a quiet plan","说出实情","a confession"],
	["束手束脚","feeling trapped","看见出路","a way out"],
	["忧心难眠","worry","说开了的担忧","relief from worry"],
	["一段辛苦的终点","a painful ending","恢复元气","recovery"],
	["刨根问底","curiosity","流言","gossip"],
	["快刀斩乱麻","decisive action","言语太快","rash words"],
	["明辨是非","discernment","冷言冷语","harsh words"],
	["理智的判断","sound judgement","固执己见","inflexibility"],
	["实在的机会","a practical offer","错过时机","a missed chance"],
	["两头兼顾","juggling demands","忙中出错","overload"],
	["一起动手","teamwork","配合不顺","poor teamwork"],
	["紧紧攥住","holding on","松手","letting go"],
	["一时的窘迫","hard times","有人搭把手","help at hand"],
	["有来有往","generosity","人情不对等","an uneven exchange"],
	["耐心等待","patience","等得心焦","impatience"],
	["熟能生巧","practice","过分挑剔","perfectionism"],
	["自得其乐","independence","过度劳累","overwork"],
	["家里的积累","family heritage","家人的分歧","a family dispute"],
	["用心学一件事","learning a skill","一再拖延","procrastination"],
	["踏实可靠","steady work","日复一日","a rut"],
	["悉心照料","practical care","忘了照顾自己","self-neglect"],
	["积累与安稳","security","控制欲","a need for control"],
]

const POSITIONS := [
	["当下","Present"], ["阻碍","Challenge"], ["心愿","Aim"], ["根由","Roots"],
	["过去","Past"], ["眼前的变化","Near future"], ["自己","Self"],
	["周围的人","Surroundings"], ["盼望与担心","Hopes and fears"], ["可能的结果","Possible outcome"]
]

static func theme(id:int, reversed:bool, locale:String) -> String:
	return THEMES[id][2*int(reversed)+int(locale=="en")]

# Read the crossing pair together. The lower and upper arms are roots and
# aspirations, the lateral arms are time. In the staff, distinguish what the
# querent hopes for from what might happen if the present pattern continues.
static func cross_context(slot:int, order:Array, orient:Dictionary, locale:String) -> String:
	var subjects := PackedStringArray()
	for key in order:
		subjects.append(theme(int(key),orient[key]=="reversed",locale))
	var en := locale=="en"
	match slot:
		0: return ("You asked about one thing. Does “%s” get close?" if en else "你刚才想的那件事，跟「%s」沾边吗？") % subjects[0]
		1: return ("See how it lies across the first card? Where does “%s” get in the way?" if en else "这张正好横在头一张上。你说，卡住你的会不会是「%s」？") % subjects[1]
		2: return ("Up here is what you’re reaching for. What would “%s” look like for you?" if en else "最上面这张，说的是你想要的。说起「%s」，你想到谁了？") % subjects[2]
		3: return ("Look beneath that wish. Could “%s” be where it all began?" if en else "你看，心愿底下还压着「%s」。事情是从这儿开始的吗？") % subjects[3]
		4: return ("You’ve already passed this part. What do you remember about “%s”?" if en else "左手边这张已经过去了。「%s」那阵子，你还记得吗？") % subjects[4]
		5: return ("From “%s” to “%s”. I’d watch for the first sign of that change." if en else "从「%s」到「%s」……这几天，兴许就能看出点苗头。") % [subjects[4],subjects[5]]
		6: return ("This one’s yours. Does “%s” sound like you lately?" if en else "这张才轮到你自己。「%s」像不像你这阵子的样子？") % subjects[6]
		7: return ("Now think of the people around you. Who comes to mind when I say “%s”?" if en else "先把自己搁在一边。提到「%s」，你身边有谁让你想起这件事？") % subjects[7]
		8: return ("“%s”. Would you be relieved if it happened, or a little scared?" if en else "「%s」。真叫你碰上了，你会松一口气，还是心里一紧？") % subjects[8]
		_: return ("You started with “%s”. One way this could turn out is “%s”. How does that sit with you?" if en else "咱们从「%s」说起。照眼下的走法，可能会走到「%s」。跟你盼的一样吗？") % [subjects[0],subjects[9]]

static func daily_page(_slot: int, id: int, card_name: String, reversed: bool, locale: String) -> String:
	var language := int(locale == "en")
	var direction := ["逆位", "reversed"] if reversed else ["正位", "upright"]
	return "%s · %s · %s\n%s" % [card_name, direction[language], theme(id,reversed,locale), DAILY[id][int(reversed)][language]]
