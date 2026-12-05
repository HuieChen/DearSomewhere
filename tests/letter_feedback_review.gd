extends SceneTree
## Isolated visual/native fixture using the production scene and document controls.
const Host=preload("res://scripts/rebuild/final_playable.gd")
var host:Control
func _initialize()->void:run.call_deferred()
func run()->void:
    var args:=OS.get_cmdline_user_args()
    var native:bool="--native" in args
    root.unfocusable=not native
    root.size=Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.title="Dear Somewhere letter feedback QA"
    host=Host.new();host.allow_display_changes=false;root.add_child(host)
    host.size=Vector2(1600,900)
    var prefix:="user://qa/letter-feedback/"+str(Time.get_ticks_usec())+"/"
    host.core.save_path=prefix+"legacy.json"
    host.preferences.path=prefix+"preferences.json"
    host.campaign.journey.path=prefix+"campaign.json"
    host.preferences.values.text_speed="instant"
    host.preferences.set_value("language","en" if "--english" in args else "zh")
    await create_timer(.3).timeout
    if "--title" not in args:
        host.core.new_game()
        var journey=host.campaign.journey
        journey.new_journey()
        journey.state.selected="grandmother"
        journey.state.intro_seen=true
        journey.state.events.grandmother.step=3 if "--read" in args else 2
        journey.state.events.grandmother.collected=true
        journey.save()
        host._post_office_room(0)
        host.campaign.open_current()
    await create_timer(.6).timeout
    if not native:
        await RenderingServer.frame_post_draw
        for arg:String in args:
            if arg.begins_with("--shot="):root.get_texture().get_image().save_png(arg.trim_prefix("--shot="))
        var document=root.find_child("CampaignDocument",true,false)
        if document:
            print("LETTER_RENDER height=",document.get_content_height()," available=",document.size.y," font=",document.get_theme_font("normal_font").resource_path)
        host.sound.shutdown()
        quit()
