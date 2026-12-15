extends RefCounted
## The same five public signatures used for the scraps at the writing desk.
## Source rectangles are on the original 640px-high street paintings.
const PRINTS := {
    "mayor:4": ["community", Rect2i(1610, 0, 1152, 552), "钟楼下", "Under the clock", [0, 2, 1, 3], [0, 4, 7, 2]],
    "theo:3": ["coastal", Rect2i(1776, 0, 1152, 552), "唱片店", "The record shop", [3, 1, 4, 0, 2], [0, 4, 7, 9, 7]],
    "blank:2": ["residential", Rect2i(5900, 0, 1152, 552), "环镇线", "The Town Loop", [2, 0, 4, 5, 1, 3], [7, 4, 2, -3, 0, 2]],
    "radio:3": ["postal", Rect2i(0, 0, 1152, 552), "棋摊", "The chess stall", [5, 2, 4, 0, 6, 1, 3], [0, 2, 4, 7, 9, 12, 7]],
    "music_home:2": ["postal", Rect2i(1728, 0, 1152, 552), "回程", "The way home", [4, 7, 1, 5, 2, 6, 3, 0], [0, 4, 7, 2, 4, -3, 2, 0]]
}

var token: String
var order: Array = []
var light := 0.0
var edition := 0

func _init(key: String, saved: Variant = null) -> void:
    token = key
    order = PRINTS[token][4].duplicate()
    if not saved is Dictionary or not saved.get("strips") is Array: return
    var prior: Array = saved.strips
    if prior.size() != order.size(): return
    var seen := {}
    for value: Variant in prior:
        if typeof(value) not in [TYPE_FLOAT, TYPE_INT] or value != int(value): return
        var strip := int(value)
        if strip < 0 or strip >= order.size() or seen.has(strip): return
        seen[strip] = true
    order = seen.keys()
    if typeof(saved.get("light")) in [TYPE_INT, TYPE_FLOAT]:
        light = clampf(saved.light, 0.0, 3.0)
    if typeof(saved.get("edition")) in [TYPE_INT, TYPE_FLOAT]:
        edition = clampi(saved.edition, 0, 999999)

func snapshot() -> Dictionary:
    return {"strips": order.duplicate(), "light": light, "edition": edition}

func groups() -> Array:
    var runs: Array = []
    for strip: int in order:
        if runs.is_empty() or runs.back().back() + 1 != strip:
            runs.append([])
        runs.back().append(strip)
    return runs

func whole() -> bool:
    for slot in order.size():
        if order[slot] != slot: return false
    return true

func group_at(slot: int) -> int:
    if slot < 0 or slot >= order.size(): return -1
    var index := 0
    for i in slot:
        if order[i + 1] != order[i] + 1: index += 1
    return index

# Exchange entire runs, even when one is wider. A seam once closed stays
# closed. The run containing the next missing piece can always be placed
# beside the prefix, so an unlucky move cannot leave an impossible puzzle.
func exchange(a: int, b: int) -> bool:
    var runs := groups()
    if a < 0 or b < 0 or a == b or a >= runs.size() or b >= runs.size(): return false
    var temp: Array = runs[a]
    runs[a] = runs[b]
    runs[b] = temp
    order = []
    for run: Array in runs: order.append_array(run)
    return true

func recut() -> void:
    # Local seed only. Do not perturb the town, dialogue or kitchen RNG.
    edition = (edition + 1) % 1000000
    var dice := RandomNumberGenerator.new()
    dice.seed = token.hash() + edition
    var next := order.duplicate()
    for attempt in 32:
        for i in range(next.size() - 1, 0, -1):
            var j := dice.randi_range(0, i)
            var piece: int = next[i]
            next[i] = next[j]
            next[j] = piece
        var seams := 0
        for i in range(1, next.size()):
            if next[i] == next[i-1] + 1: seams += 1
        if seams == 0 and next != PRINTS[token][4] and next != order: break
    if next == order: next.reverse()
    order = next
    light = [0.0, 2.0, 1.0][edition % 3]
