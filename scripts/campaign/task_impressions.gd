extends RefCounted
## Wording for the saved entries on Anne’s task slip.
static func describe(campaign: Node, key: String) -> String:
    var host: Control = campaign.host
    var journey = campaign.journey
    var bits := key.split(":")
    var entry: Dictionary = {}
    match bits[0]:
        "pickup":
            return host._tr("已收进邮袋 · ", "In the mailbag · ") + host._bag_mail_label(bits[1], journey.event(bits[1]))
        "attic":
            entry = journey.catalog.nights[int(bits[1])-1].objects[int(bits[2])]
        "briefing":
            return host._tr("跟 Mossner 交过班了", "Checked in with Mossner")
        "bone":
            return host._tr("南星收下了骨头", "Star South took the bone")
        "memory":
            return host._tr("听 Rae 讲了件旧事", "Heard a story from Rae")
        "step":
            var id := bits[1]
            var index := bits[2]
            if id=="grandmother" and index=="0":return host._tr("跟 Mossner 交过班了", "Checked in with Mossner")
            if id=="grandmother" and index=="1":return host._tr("拿到了写着 Anne 的信", "Picked up the letter marked Anne")
            if index=="permission":return host._tr("Maya 说我可以拆信", "Maya said I could open it")
            if index=="letter":return host._tr("读完了 Jo 的信", "Read Jo’s letter")
            var event: Dictionary = journey.event(id)
            var record: Dictionary = journey.delivery_record(id+":"+index)
            if not record.is_empty():
                return host._tr(str(record.recipient)+" 已收下", "Received by "+str(record.recipient_en))
            entry = event.steps[int(index)]
            if int(index)==event.steps.size()-1:entry=event
    return host._tr(str(entry.get("title","")),str(entry.get("title_en","")))
