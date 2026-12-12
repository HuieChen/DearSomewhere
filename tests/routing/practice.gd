extends SceneTree
## --script res://tests/routing/practice.gd -- [--english] [--fresh]
const Lab=preload("res://tests/routing/desk.gd")
func _initialize()->void:
    start.call_deferred()

func start()->void:
    var desk:=Lab.new()
    root.title="Dear Somewhere   /   Solmere · Trial dispatch"
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
    desk.english="--english" in OS.get_cmdline_user_args()
    if "--fresh" in OS.get_cmdline_user_args():
        desk.ledger.path="user://solmere-practice/dispatch-%s.json"%str(Time.get_unix_time_from_system()).replace(".","-")
    root.add_child(desk)
    print("TRIAL READY ",desk.ledger.path," ",root.size)
