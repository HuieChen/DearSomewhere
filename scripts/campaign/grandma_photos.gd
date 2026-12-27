extends RefCounted
## One identity for rewards, room objects and carried prints. No future unlocks.
const PATH := "res://data/campaign/grandma_photos.json"
# Only places that can be recognised in a print. A handover at the
# lookout, for example, does not place the window portrait there.
const PLACES := {
    "xanni_photo":"record_store", "food_truck_photo":"food_truck",
    "maya_photo":"bookstore", "rae_photo":"lookout"
}

static func print_at(state:Dictionary,place:String)->String:
    for id:String in PLACES:
        if PLACES[id]==place and state.get("evidence",{}).has(id):return id
    return ""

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
            # A handoff can record where the print came from. Only rebuild
            # missing evidence. The album still reads translated captions.
            var original: Variant = state.evidence.get(id)
            if not original is String or original.is_empty():
                state.evidence[id] = item.note
    if 0 in state.attic.get("2", []):
        state.evidence.departure_photo = info("departure_photo").note

static func owned(state: Dictionary) -> Array[String]:
    var result: Array[String] = []
    for id: String in all():
        if state.get("evidence", {}).has(id): result.append(id)
    return result

# The print stays with Anne. A missing preference means her childhood photograph,
# whereas an explicit empty slot means the player chose to clear the desk.
static func beside_letter(state: Dictionary) -> String:
    var choice: Variant = state.get("flags", {}).get("writing_photo", "childhood_photo")
    if choice is String and choice.is_empty(): return ""
    var prints := owned(state)
    if choice is String and choice in prints: return choice
    return "childhood_photo" if "childhood_photo" in prints else ""

static func place_beside_letter(journey, id: String, acquire := Callable()) -> bool:
    if not id.is_empty() and (not has(id) or (not acquire.is_valid() and id not in owned(journey.state))):
        return false
    var was_set: bool = journey.state.flags.has("writing_photo")
    var before: Variant = journey.state.flags.get("writing_photo")
    journey.state.flags.writing_photo = id
    # A new print and the player's choice belong to the same save. An acquisition
    # callback can replace state on failure, so restore through journey.state.
    if (acquire.call() if acquire.is_valid() else journey.save()): return true
    if was_set: journey.state.flags.writing_photo = before
    else: journey.state.flags.erase("writing_photo")
    return false
