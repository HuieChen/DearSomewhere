extends RefCounted
## Optional marginal notes on the existing task slip. Never record revealed
## hints as evidence, overheard conversations or a resident's signature.
const LEAVES:={
    "mayor:4":[
        ["签收栏要的是谁的记号？","Whose mark belongs on the receipt?"],
        ["看值班台的照片和存根。","Compare the duty desk photo with its stub."],
        ["存根上的记号不像是用笔写的。","The previous mark wasn’t made with a pen."],
        ["存根是右前爪印。让南星自己签收。","The stub has a right paw print. Let Star South sign."]],
    "offer:1":[
        ["看红纸右下角，先别管颜色。","Look at the lower right corner, past the red ink."],
        ["小图案是一件画画用的工具。","The little drawing is an artist’s tool."],
        ["带着铅笔图案问问认识画画人的街坊。","Show the pencil to someone who knows the artist."],
        ["海阶楼下常有人画画。拿给周晓六认认。","Saturday draws by the Sea Steps flats. Let her check."]],
    "portfolio:1":[
        ["盒底有哪些地方已经被占住了？","Where is the lining already taking up space?"],
        ["先试最大的一件。名字别折进去。","Try the biggest piece first. Keep the name flat."],
        ["可换方向。留条长边给附件。","Try turning things. Leave a long edge for the inserts."],
        ["让作品集占一整角，简历平放，纸样沿剩下的边试。","Try the portfolio in a corner, the résumé flat and the pattern along an edge."]],
    "food_application:1":[
        ["看看清单旁的碎纸。","Look at the scrap beside the list."],
        ["哪儿既有吃的，又堆着菜筐？","Where are there both food and produce crates?"],
        ["留意集市上菜筐外露出的尾巴。","Look for a tail by the market crates."],
        ["先在集市找 Siri。清单是它和海鸥一起递来的。","Find Siri in the market. The gull and Siri brought the list together."]],
    "theo:2":[
        ["Theo 说哪件事记不准？","Which detail was Theo unsure of?"],
        ["别只比颜色。取件条上有地点和星期。","Use place and week on the slip. Colour alone won’t do."],
        ["北岸、上周、本人。划去已签收和待退件。","North Shore, last week, Theo himself. Exclude signed and returned mail."],
        ["6165 上周四从北岸寄出，写给 Theo，仍在待领。","6165 is still here for Theo. North Shore, last Thursday."]],
    "tarot_damage:1":[
        ["看过盒外，里面的东西还得分开算。","Check the contents separately from the outer carton."],
        ["对照说明书，按组清点。","Use the leaflet to count one group at a time."],
        ["折角能看见。少没少牌，得看空位。","Look for a gap in the cards as well as the bent corner."],
        ["外箱压凹，牌盒折角，少一张牌。只登记这三件。","Record a dented carton, a bent case and one missing card."]],
    "blank:1":[
        ["这几个字未必是个住址。","The words may not be a street address."],
        ["环镇线在哪里停？","Where does the Town Loop stop?"],
        ["带着布面信封去车站，问等车的人。","Take the cloth envelope to the bus stop."],
        ["到车站让尘缘自己辨认。信仍然封着。","Let Chenyuan check the sealed letter at the bus stop."]],
    "future_self:1":[
        ["三张纸，折痕也不一样。","Compare the folds on the three sheets."],
        ["先找最里面那一张。","Start with the innermost sheet."],
        ["按她写信时的年纪，从小到大。","Follow her age, starting with the youngest."],
        ["先叠年轻时的纸，包进中年那张，再放回晚年的信封。","Fold the youngest sheet inside the middle one, then use the last envelope."]],
    "visible:1":[
        ["第一段写给谁？","Who is the first paragraph addressed to?"],
        ["想参加的事，和想问的问题分开看。","Separate the application from the questions."],
        ["没约录音日期，也没附歌词。","There is no studio date and no sheet of lyrics."],
        ["抬头是音乐交流的工作人员。交给社区音乐交流。","It’s addressed to the exchange staff. Choose the community music exchange."]],
    "rae:1":[
        ["周四那一栏，还写了什么？","What else is listed for Thursday?"],
        ["看看晚场节目单里夹的那张纸。","Check the slip inside the evening programme."],
        ["周四也有人下棋。借听单是谁签的？","Thursday is chess day too. Who signed the slip?"],
        ["借听单上签的是 Rae。到观景台让她认认。","Rae signed for the recording. Let her check at the lookout."]],
    "radio:2":[
        ["取件条上有架号，也有寄件人。","Check both shelf and sender on the slip."],
        ["留意修电器的那家店。","Look for the electrical repair shop."],
        ["西区 B 架，17 号。别弄反末两位。","West B, crate 17. Check the last two digits carefully."],
        ["3941 是维修店的收音机，取件人 Arthur。","3941 is Arthur’s radio from the repair shop."]],
    "dog_gift:2":[
        ["轻轻试一下，相框往哪边滑？","Test the fit. Which way does the frame slide?"],
        ["硬骨头会刮相框，找个软的抵住它。","Keep the bone away. Brace the frame with something soft."],
        ["用盒壁挡一个方向，胶球挡另一个。","Use a wall on one side and the ball on another."],
        ["试试沿盒边并排放相框和球，下一排紧挨着放绳结和软垫。","Try the frame and ball along the box edge. Fit the knot and pad snugly in the next row."]],
    "music_home:1":[
        ["折缝旁边是什么？","Look beside the fold."],
        ["试着听完整一遍。","Listen all the way through."],
        ["怪兽的声音中间停了多久？","Listen for the pause halfway through the roar."],
        ["吼一声，停一停，再吼一声。和宇星晴描述的相同。","A roar, a pause, then another roar. That matches Yu Xingqing’s description."]]
}

static func page(campaign)->Array:
    if not campaign.active() or not campaign._morning_seen() or campaign._awaiting_pickup():return []
    var j=campaign.journey
    var token:String=j.token()
    # Do not uncover an answer to a different task during a shop visit,
    # attic interlude or a paused delivery on another route.
    if j.current_id().is_empty() or j.state.get("finished",false):return []
    if campaign.host.view=="postal_loft" and token!="future_self:1":return []
    if token=="future_self:1" and not j.work("future_self").get("answer",{}).get("actions",[]).is_empty():return []
    # Once the borrower is known only the address can still be a question.
    if token=="rae:1" and campaign._recognised_signature():return []
    if token in ["offer:1","food_application:1"] and campaign.route_suggestion().is_empty():return []
    return LEAVES.get(token,[])

static func line(leaf:Array,level:int,en:bool)->String:
    if level==0:return "What can I check?" if en else "还可以核对什么？"
    if level==5:return "Show the solution?" if en else "要直接看答案吗？"
    return str(leaf[clampi(level-1,0,3)][int(en)])
