extends SceneTree
## Compare the original and screen-filtered rooms at their largest zoom.
## Images are read back only in this visual test, never in a timed playthrough.
const Reel=preload("res://scripts/campaign/ending_reel.gd")
const Raster=preload("res://scripts/rebuild/authored_bitmap.gd")
const Rooms=[Reel.STORES+"tarot_shop.webp",Reel.STORES+"record_store.webp",Reel.DAWN]

func _initialize()->void:
    run.call_deferred()

func run()->void:
    root.unfocusable=true
    var folder:="user://room-sampling"
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):folder=arg.trim_prefix("--qa-out=")
    DirAccess.make_dir_recursive_absolute(folder)
    var view:=SubViewport.new()
    view.disable_3d=true
    view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    root.add_child(view)
    var art:=TextureRect.new()
    art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    view.add_child(art)
    var checked:=0
    for path:String in Rooms:
        var source:Image=preload("res://scripts/rebuild/raw_art.gd").read(path)
        if source==null or source.is_empty():quit(1);return
        var small:=PackedByteArray()
        for width:int in [960,1280,1920,3840,1280]:
            view.size=Vector2i(width,roundi(width*9.0/16.0))
            var cap:=Reel._room_width(path,view.size)
            var needed:=ceili(width*1.18)
            var original:Image
            for mode in ["raw","fit"]:
                var image:=source.duplicate() as Image
                Reel._still_pixels(image,cap if mode=="fit" else 0)
                Raster.prepare_mipmaps(image)
                if image.get_width()<mini(source.get_width(),needed):quit(2);return
                art.texture=ImageTexture.create_from_image(image)
                art.size=Vector2(image.get_size())*(float(needed)/image.get_width())
                art.position=(Vector2(view.size)-art.size)*.5
                await process_frame
                await RenderingServer.frame_post_draw
                var screen:=view.get_texture().get_image()
                if not screen or screen.get_size()!=view.size:quit(3);return
                if mode=="raw":original=screen
                elif cap>=source.get_width() and original.get_data()!=screen.get_data():quit(4);return
                if mode=="fit" and width==1280:
                    if not small.is_empty() and small!=screen.get_data():quit(6);return
                    small=screen.get_data()
                if width<=1920:
                    var name:="%s-%d-%s.png"%[path.get_file().get_basename(),width,mode]
                    if screen.save_png(folder.path_join(name))!=OK:quit(5);return
                checked+=1
    print("ROOM_SAMPLES ",checked," failures=0")
    quit(0)
