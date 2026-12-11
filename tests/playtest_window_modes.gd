extends "res://tests/five_day_playthrough.gd"

func run()->void:
    if not "--final-save=user://qa/display.json" in OS.get_cmdline_user_args():quit(2);return
    host=Host.new()
    root.add_child(host)
    host.preferences.path="user://qa/display-settings.json"
    host.preferences.values.display_mode="windowed"
    host.preferences.values.resolution="auto"
    host._apply_display_preferences()
    await settle(.6)
    verify(root.mode==Window.MODE_MAXIMIZED,"native window opens maximized at automatic resolution")
    var focus_button=node("NewShift") as Button
    if focus_button:focus_button.grab_focus()
    await key(KEY_F11)
    verify(root.mode==Window.MODE_FULLSCREEN,"F11 from a focused title control enters fullscreen")
    for down:bool in [true,false]:
        var event:=InputEventKey.new()
        event.keycode=KEY_ENTER;event.alt_pressed=true;event.pressed=down
        Input.parse_input_event(event);await process_frame
    await settle(.35)
    verify(root.mode==Window.MODE_MAXIMIZED,"Alt+Enter returns to the maximized desktop window")
    host.preferences.set_value("resolution","1280x720")
    await settle(.35)
    verify(root.mode==Window.MODE_WINDOWED and root.size.x<=1280,"fixed-size preference remains usable")
    print("DISPLAY ",checks," ",errors)
    quit(0 if errors.is_empty() else 1)
