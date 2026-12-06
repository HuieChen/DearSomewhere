extends RefCounted
## One identity for rewards, room objects and carried prints. No future unlocks.
const PATH := "res://data/campaign/grandma_photos.json"
static var _catalog: Dictionary = {}

static func all() -> Dictionary:
    if _catalog.is_empty():
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
        if parsed is Dictionary: _catalog = parsed
    return _catalog

static func has(id: String) -> bool:
    return all().has(id)

static func info(id: String) -> Dictionary:
    return all().get(id, {})

static func text(id: String, field: String, english: bool) -> String:
    return str(info(id).get(field + ("_en" if english else ""), ""))

static func restore_earned(state: Dictionary) -> void:
    # Reconstruct only committed acquisitions. A partially heard conversation
    # does not earn its print. Keep evidence keys stable for existing saves.
    if state.is_empty(): return
    state.evidence.childhood_photo = info("childhood_photo").note
    for id: String in all():
        var item := info(id)
        if item.event in ["start", "attic", "performance"]: continue
        var progress: Dictionary = state.events.get(item.event, {})
        if int(progress.get("step", 0)) > int(item.step):
            state.evidence[id] = item.note
    if 0 in state.attic.get("2", []):
        state.evidence.departure_photo = info("departure_photo").note

static func owned(state: Dictionary) -> Array[String]:
    var result: Array[String] = []
    for id: String in all():
        if state.get("evidence", {}).has(id): result.append(id)
    return result
