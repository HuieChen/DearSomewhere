extends RefCounted

const STORIES := {
 "Mara": [
  "6 月 17 日，我和姐姐坐在柠檬咖啡馆的六号桌。第二天，我坐车去了马赛。\n\n她总问我什么时候回来。我还没有答案。可那一天，我一直记得。\n\n我自己一动笔，就忍不住解释。能不能用这些纸，替我留下那一天？",
  "On June 17 my sister and I sat at table six in the Lemon Café. The next morning I took the train to Marseille.\n\nShe keeps asking when I’ll be back. I don't know yet. I do remember that day.\n\nWhenever I write, I end up explaining myself. Could you use these scraps to tell her what I remember?"
 ],
 "Theo": [
  "以前尼科总说，我写的歌只敢在房间里唱。那次我们吵得很难看。\n\n上周，我真的在唱片店唱了《夏日杂音》。他没有来。\n\n我想让他知道，又不想郑重其事地写一封道歉信。你们贴出来的信，或许刚好。",
  "Nico used to say I'd only ever sing my songs in my room. We had a pretty ugly fight about it.\n\nLast week I sang Summer Static at the record shop. He wasn't there.\n\nI want him to know. A formal apology wouldn't sound like me. Could you put a letter together?"
 ],
 "June": [
  "十五岁时，贝尔老师在我的课本旁边写：别因为房间太小，就让自己也变得渺小。\n\n我把那一页留到了现在。想谢谢她，却总写得像一次很郑重的告别。\n\n其实我还想约她喝茶。帮我拼一封轻一点的信，好吗？",
  "When I was fifteen, Ms. Bell wrote in my margin: Don’t make yourself smaller just because the room is.\n\nI've kept that page. Whenever I try to thank her, it comes out sounding like goodbye.\n\nI'd still like to take her out for tea. Could you help me say it?"
 ]
}
const REPLIES := {
	"Mara": "She wrote back. She didn’t ask when I’d come home. She said they changed the lamp at table six. She cut this word out for me.",
	"Theo": "Nico came in and bought a record. He didn’t bring up the fight. He just asked if I’d be singing next week.",
	"June": "Ms. Bell kept my essay too, tucked inside a book with a missing cover. We’re having tea on Thursday."
}
# First line after delivery, second only after Anne heard the local follow-up.
const ROUTE_NOTES := {
	"mayor:4": [
		["南星签的名，右前爪。", "Signed by Star South, right front paw."],
		["还有一份爪印，签在了袖口上。", "Star South signed Cici’s sleeve, too."]],
	"theo:3": [
		["送生日卡那天，唱片店。", "The record shop on the day of the birthday card."],
		["星期六，唱机也要过二十岁生日了。", "The record player turns twenty on Saturday."]],
	"blank:2": [
		["餐车边的柠檬水，一壶分两杯。", "One jug of lemonade, two glasses at the truck."],
		["我问另一杯给谁。结果就递给了我。", "I asked who the second glass was for. Me."]],
	"radio:3": [
		["树下的棋摊又听得见报时了。", "The radio chimes at the chess table again."],
		["他哼了个开头，对面的人接完了那首歌。", "Across the board, someone finished his tune."]],
	"music_home:2": [
		["树底下，Siri 收到音乐贺卡了。", "Under the tree, Siri got a musical card."],
		["Siri 的贺卡一合上，南星就用鼻子拱开。", "Star South kept nosing Siri’s card open."]]
}
const REPLY_NOTES := {
	"STILL": ["六号桌换了一盏灯。", "A new lamp at table six."],
	"AGAIN": ["下周还唱不唱？", "Will you sing again next week?"],
	"ROOM": ["星期四，和老师喝茶。", "Tea with Ms. Bell on Thursday."]
}
const BOUNDARIES := {
	"Mara": ["我还没定回去的日子。", "I still haven't set a date to go back."],
	"Theo": ["我不想把它写成一封道歉信。", "I don't want to make it a formal apology."],
	"June": ["我还会去看她。别写成告别。", "I'll see her again. Please don't make it a goodbye."]
}
const MISSING := {
	"Mara": ["六号桌那一天，她看得出来吗？", "Will she recognize that day at table six?"],
	"Theo": ["想让尼科知道，我真的上台唱过了。", "I'd like Nico to know I really did sing on stage."],
	"June": ["我想谢谢她留在书页边上的那句话。", "I'd like to thank her for the words she left in the margin."]
}
# Keep the original letter compositions, clipping vocabulary and IDs together.
static var sea_letters:Array=JSON.parse_string(FileAccess.get_file_as_string("res://modules/letter_office/sea_letters.json")).letters
