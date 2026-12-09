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
            return host._tr("和 Mossner 交接了今天的邮件", "Checked in with Mossner")
        "bone":
            return host._tr("南星收下了骨头", "Star South took the bone")
        "memory":
            return host._tr("听完了 Rae 的一段回忆", "Heard one of Rae’s memories")
        "step":
            var id := bits[1]
            var index := bits[2]
            if id=="grandmother" and index=="0":return host._tr("和 Mossner 交接了今天的邮件", "Checked in with Mossner")
            if id=="grandmother" and index=="1":return host._tr("收好了写给 Anne 的信", "Collected Anne’s envelope")
            if index=="permission":return host._tr("Maya 同意让 Anne 看信", "Maya gave Anne permission")
            if index=="letter":return host._tr("读完了 Jo 的信", "Read Jo’s letter")
            var event: Dictionary = journey.event(id)
            var record: Dictionary = journey.delivery_record(id+":"+index)
            if not record.is_empty():
                return host._tr(str(record.recipient)+" 已收下", "Received by "+str(record.recipient_en))
            entry = event.steps[int(index)]
            if int(index)==event.steps.size()-1:entry=event
    return host._tr(str(entry.get("title","")),str(entry.get("title_en","")))
