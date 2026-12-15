extends RefCounted

const INITIAL := ["c4","m6","m5","c7","m4","c6","m7",""]
const FILED := ["c4","","c6","c7","m4","m5","m6","m7"]
# Effective day, forwarding number, house, entrance note. The envelope is dispatched on June 12.
const DISPATCH_DAY := 12
const FORWARDING_REFERENCE := 47
# Keep the original row indices stable in suspended cases. A parcel-only order
# never cancels a letter order. A voided application never takes effect.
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


static func next_change(row: int) -> int:
    var change := -1
    for i in REGISTER.size():
        if REGISTER[i][4]!="mail":continue
        if REGISTER[i][1] != REGISTER[row][1] or REGISTER[i][0] <= REGISTER[row][0]:
            continue
        if change < 0 or REGISTER[i][0] < REGISTER[change][0]:
            change = i
    return change
static func discrepancy(job: String, data: Dictionary) -> String:
    if job == "forward":
        if not bool(data.get("stub_seen", false)):return "unread_stub"
        var row := int(data.get("entry",-1))
        if row < 0 or row >= REGISTER.size():return "entry"
        if REGISTER[row][4]!="mail":return REGISTER[row][4]
        if REGISTER[row][1] != FORWARDING_REFERENCE:return "stub"
        if REGISTER[row][0] > DISPATCH_DAY:return "early"
        var change := next_change(row)
        if change >= 0 and REGISTER[change][0] <= DISPATCH_DAY:return "expired"
        var boundary := int(data.get("boundary",-1))
        if boundary < 0 or boundary >= REGISTER.size():return "date_pair"
        if REGISTER[boundary][4]!="mail":return REGISTER[boundary][4]
        if REGISTER[boundary][1] != REGISTER[row][1]:return "other_route"
        if boundary != change:return "date_pair"
        if int(data.get("door",-1)) != ENTRANCES[REGISTER[row][3]]:return "door"
    elif job == "inventory":
        if data.get("cards",INITIAL) != FILED:return "sort"
        if int(data.get("gap",-1)) != FILED.find(""):return "gap"
    return ""

static func initial(job: String, saved: Dictionary, step: Dictionary) -> Dictionary:
    var result := saved.duplicate(true)
    if job == "forward":
        var labels: Array = saved.get("actions",[])
        if not result.has("peeled"):
            result.peeled = not labels.is_empty()
        if not result.has("stub_seen"):
            result.stub_seen = bool(result.peeled) or not labels.is_empty()
        # Only a filed legacy decision already proved successful. Pending work needs the second date.
        if labels == step.actions and not labels.is_empty() and not result.has("boundary"):
            var entry := int(result.get("entry",2))
            if entry >= 0 and entry < REGISTER.size():
                result.merge({"entry":entry,"boundary":next_change(entry),"door":int(result.get("door",2))},true)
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
