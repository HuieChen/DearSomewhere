extends RefCounted
## Hours follow the resident schedule and the story's existing appointment times.
const ALL_DAYS := [1,2,3,4,5]
const HOURS := {
    "bookstore":[[1,3,4,5],540,1080],
    "record_store":[ALL_DAYS,600,1110],
    "tarot_shop":[[2,4,5],660,1200],
    "food_truck":[ALL_DAYS,600,1110],
}

static func regular_open(shop: String, day: int, minute: int) -> bool:
    var hours: Array = HOURS[shop]
    return day in hours[0] and minute >= int(hours[1]) and minute < int(hours[2])

static func posted_hours(shop: String) -> String:
    var hours: Array = HOURS[shop]
    return "%02d:%02d–%02d:%02d" % [int(hours[1])/60,int(hours[1])%60,int(hours[2])/60,int(hours[2])%60]

static func opens_today(shop: String, day: int) -> bool:
    return day in HOURS[shop][0]
