extends RefCounted

const INITIAL := ["c4","m6","m5","c7","m4","c6","m7",""]
const FILED := ["c4","","c6","c7","m4","m5","m6","m7"]
const FORWARDING_REFERENCE := 47
# Completed saves can still show the address that was already on their envelope.
const REGISTER := [
    [2,47,11,"lane","mail"], [9,74,17,"lane","mail"], [9,47,17,"river","mail"],
    [16,47,11,"river","mail"], [13,74,17,"river","mail"],
    [11,47,11,"lane","parcel"], [14,47,17,"lane","void"]
]
const ENTRANCES := {"lane":1,"river":2}
const RETURN_DISPOSITIONS := {
    "unclaimed":["无人签收","Unclaimed"],
    "mailroom":["收发室代签","Mailroom signed"],
    "signed_return":["本人签收后退回","Signed, then returned"],
}

static func return_discrepancy(answer:Dictionary) -> String:
    var seen:Array = answer.get("seen",[])
    if not 0 in seen or not 1 in seen:return "compare"
    var tag := str(answer.get("return_disposition",""))
    if tag=="signed_return":return ""
    if tag=="unclaimed" or tag=="mailroom":return tag
    return "choose"


static func discrepancy(job: String, data: Dictionary) -> String:
    if job == "inventory":
        if data.get("cards",INITIAL) != FILED:return "sort"
        if int(data.get("gap",-1)) != FILED.find(""):return "gap"
    return ""

static func initial(job: String, saved: Dictionary, _step: Dictionary) -> Dictionary:
    var result := saved.duplicate(true)
    if job == "inventory":
        var cards: Array = result.get("cards",[]).duplicate()
        cards.sort()
        var intact := INITIAL.duplicate()
        intact.sort()
        if cards != intact:
            result.cards = FILED.duplicate() if saved.get("choice","") == "box" else INITIAL.duplicate()
            result.gap = 1 if saved.get("choice","") == "box" else -1
            result.held = -1
        else:
            # Older checkpoints could have both a lifted card and a marked
            # vacancy. Preserve every card and resume the unfinished move.
            var held:=int(result.get("held",-1))
            if held>=0 and held<result.cards.size() and not str(result.cards[held]).is_empty():
                result.gap = -1
    return result
