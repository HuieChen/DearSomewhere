extends RefCounted

const INITIAL := ["c4","m6","c6","c7","m4","m5","m7",""]
const FILED := ["c4","","c6","c7","m4","m5","m6","m7"]
# Effective day, forwarding number, house, entrance note. The envelope is dispatched on June 12.
const REGISTER := [[2,47,11,"lane"],[9,74,17,"lane"],[9,47,17,"river"],[16,47,11,"river"]]
static func discrepancy(job: String, data: Dictionary) -> String:
    if job == "forward":
        var row := int(data.get("entry",-1))
        if row < 0 or row >= REGISTER.size():return "entry"
        if REGISTER[row][1] != 47:return "stub"
        if REGISTER[row][0] > 12:return "early"
        for other: Array in REGISTER:
            if other[1] == 47 and other[0] <= 12 and other[0] > REGISTER[row][0]:return "expired"
        if int(data.get("door",-1)) != (2 if REGISTER[row][3] == "river" else 1):return "door"
    elif job == "inventory":
        if data.get("cards",INITIAL) != FILED:return "sort"
        if int(data.get("gap",-1)) != FILED.find(""):return "gap"
    return ""

static func initial(job: String, saved: Dictionary, step: Dictionary) -> Dictionary:
    var result := saved.duplicate(true)
    if job == "forward" and not result.has("peeled"):
        var labels: Array = saved.get("actions",[])
        result.peeled = not labels.is_empty()
        if labels == step.actions:
            result.merge({"entry":2,"door":2},true)
    if job == "inventory":
        var cards: Array = result.get("cards",[]).duplicate()
        cards.sort()
        var intact := INITIAL.duplicate()
        intact.sort()
        if cards != intact:
            result.cards = FILED.duplicate() if saved.get("choice","") == "box" else INITIAL.duplicate()
            result.gap = 1 if saved.get("choice","") == "box" else -1
            result.held = -1
    return result
