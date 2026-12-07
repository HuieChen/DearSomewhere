extends SceneTree
## Compare the window with its authored layers in the same render pipeline.
const TruckBackdrop = preload("res://modules/restaurant/world/food_truck_backdrop.gd")
const Art = preload("res://modules/restaurant/assets/truck_art.gd")
const Atmosphere = preload("res://scripts/rebuild/street_atmosphere.gd")
const Light = preload("res://scripts/rebuild/room_light.gd")
const Note = preload("res://modules/restaurant/ui/customer_order_paper.gd")
const WINDOW_REGION := Rect2i(993, 132, 72, 85)
var out := ""
var checks := 0
var failures: Array[String] = []
var mismatches := {}

func _initialize() -> void:
    for value in OS.get_cmdline_user_args():
        if value.begins_with("--qa-out="): out = value.trim_prefix("--qa-out=")
    if out.is_empty() or DisplayServer.get_name() == "headless":
        quit(2)
        return
    run.call_deferred()

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures.append(label)
        printerr(label)

func surface() -> SubViewport:
    var view := SubViewport.new()
    view.size = Vector2i(1600, 900)
    view.world_2d = World2D.new()
    view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(view)
    return view

func run() -> void:
    var actual := surface()
    var expected := surface()
    var truck := TruckBackdrop.new()
    actual.add_child(truck)
    var reference := Node2D.new()
    expected.add_child(reference)
    reference.draw.connect(func():
        reference.draw_rect(Rect2(0, 0, 1600, 900), Color("514438"))
        var blend := Atmosphere.time_pair(truck.minute)
        var sky_rect := Rect2(0, 0, 1600, 520)
        var first := Art.texture("window_" + Atmosphere.PERIODS[int(blend.x)])
        var second := Art.texture("window_" + Atmosphere.PERIODS[int(blend.y)])
        reference.draw_texture_rect(first, sky_rect, false)
        reference.draw_texture_rect(second, sky_rect, false, Color(1, 1, 1, blend.z))
        var tint := Light.color_at(truck.minute, Light.ROOM_COLORS)
        reference.draw_texture_rect(Art.texture("prep"), Rect2(0, -35, 1600, 690), false, tint))
    for minute in [540, 780, 1080, 1200]:
        truck.minute = minute
        truck.queue_redraw()
        reference.queue_redraw()
        await RenderingServer.frame_post_draw
        await RenderingServer.frame_post_draw
        var scene := actual.get_texture().get_image()
        var part := scene.get_region(WINDOW_REGION)
        var original := expected.get_texture().get_image().get_region(WINDOW_REGION)
        var count := 0
        for y in part.get_height():
            for x in part.get_width():
                if part.get_pixel(x, y) != original.get_pixel(x, y): count += 1
        mismatches[str(minute)] = count
        check(count == 0, "Window matches supplied painting at minute %d (%d different pixels)" % [minute, count])
        if minute == 780: scene.save_png(out.path_join("prep-window.png"))
    actual.queue_free()
    expected.queue_free()
    for en in [false, true]:
        var note := Note.new()
        note.on_window = true
        note.english = en
        note.size = Vector2(211, 237)
        root.add_child(note)
        note.update_window_note({}, "")
        await process_frame
        check(note.focus_mode == Control.FOCUS_NONE, "Empty one-page note has no guest action")
        note.update_window_note({"name":"Anne", "quote":"Carrots."}, "")
        await process_frame
        check(note.footer.text == ("Ask about tastes" if en else "问问客人的口味"), "Guest can be asked in the displayed language")
        check(note.focus_mode == Control.FOCUS_ALL, "Guest order is keyboard accessible")
        if note.has_signal("ask_guest"):
            var replies := [0]
            note.connect("ask_guest", func(): replies[0] += 1)
            var enter := InputEventKey.new()
            enter.keycode = KEY_ENTER
            enter.pressed = true
            note.grab_focus()
            root.push_input(enter, true)
            await process_frame
            check(replies[0] == 1, "Enter asks once")
        else: check(false, "Guest action connected to the order")
        note.queue_free()
        await process_frame
    var file := FileAccess.open(out.path_join("window-checks.json"), FileAccess.WRITE)
    file.store_string(JSON.stringify({"checks":checks, "failures":failures, "different_pixels":mismatches}, "  "))
    file.close()
    print("WINDOW_PROPS ", checks, " checks / ", failures.size(), " failures")
    quit(0 if failures.is_empty() else 1)
