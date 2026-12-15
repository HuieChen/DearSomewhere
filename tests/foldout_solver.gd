extends SceneTree
## Enumerate every possible strip order, including orders unreachable by
## normal deals. Use the production grouping, swap and recovery functions.
const Strips := preload("res://scripts/campaign/foldout_strips.gd")
var cases := 0
var failed := 0
var max_moves := 0

func _initialize() -> void:
    call_deferred("_test")

func _visit(start: int, values: Array, strips: Strips) -> void:
    if start < values.size():
        for i in range(start, values.size()):
            var v: int = values[i]
            values[i] = values[start]
            values[start] = v
            _visit(start + 1, values, strips)
            values[start] = values[i]
            values[i] = v
        return
    cases += 1
    strips.order = values.duplicate()
    var moves := 0
    while not strips.whole() and moves < values.size():
        var runs := strips.groups()
        var prefix: int = runs[0].size() if runs[0][0] == 0 else 0
        var desired := strips.group_at(strips.order.find(prefix))
        if not strips.exchange(0 if prefix == 0 else 1, desired): break
        if strips.groups().size() > runs.size(): failed += 1
        moves += 1
    max_moves = maxi(max_moves, moves)
    if not strips.whole() or moves >= values.size(): failed += 1

func _test() -> void:
    for key: String in Strips.PRINTS:
        var strips := Strips.new(key)
        var total := strips.order.size()
        _visit(0, range(total), strips)
        for i in 128:
            strips.order = range(total)
            strips.recut()
            if strips.whole() or strips.groups().size() < 3: failed += 1
            var loaded := Strips.new(key, JSON.parse_string(JSON.stringify(strips.snapshot())))
            if loaded.order != strips.order or loaded.light != strips.light: failed += 1
        var broken := range(total)
        broken[0] = total - 1
        if Strips.new(key, {"strips":broken}).order != Strips.PRINTS[key][4]: failed += 1
        print("FOLDOUT solver ", key, " ", cases, " cases max=", max_moves," failures=",failed)
        await process_frame
    quit(0 if cases == 46224 and failed == 0 else 1)
