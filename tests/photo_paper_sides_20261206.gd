extends SceneTree
## Render both faces of one sheet: edge damage and creases must turn with it.
var checks:=0
var failures:Array[String]=[]
var output:=""
func _initialize():
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):output=arg.trim_prefix("--qa-out=")
    run.call_deferred()
func check(ok:bool,label:String):
    checks+=1
    if not ok:failures.append(label);printerr(label)
func capture(view:SubViewport)->Image:
    await process_frame;await process_frame
    await RenderingServer.frame_post_draw
    return view.get_texture().get_image()
func distance(a:Color,b:Color)->float:return Vector3(a.r,a.g,a.b).distance_to(Vector3(b.r,b.g,b.b))
func run():
    if output.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
    root.unfocusable=true
    var view:=SubViewport.new();view.size=Vector2i(512,384);view.transparent_bg=true
    view.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(view)
    var source:=Image.create(512,384,false,Image.FORMAT_RGBA8);source.fill(Color.WHITE)
    var art:=TextureRect.new();art.size=Vector2(512,384);art.texture=ImageTexture.create_from_image(source);view.add_child(art)
    var treatment:=ShaderMaterial.new();treatment.shader=load("res://scripts/ui/photo_paper.gdshader")
    treatment.set_shader_parameter("age",.98);treatment.set_shader_parameter("paper_seed",3.27);art.material=treatment
    var front:Image=await capture(view)
    treatment.set_shader_parameter("reverse",true)
    var back:Image=await capture(view)
    var stable:Image=await capture(view)
    check(back.get_data()==stable.get_data(),"paper marks remain still between frames")
    var max_difference:=0.0
    for x:int in [0,1,2,5,16,28,483,495,506,510,511]:
        for y in range(0,384,3):
            var a:=front.get_pixel(x,y);var b:=back.get_pixel(511-x,y)
            max_difference=maxf(max_difference,distance(a,b))
            check(absf(a.a-b.a)<.005,"same worn edge silhouette after turning %d:%d"%[x,y])
    check(max_difference<.02,"front frame and reverse retain the same mirrored patina")
    var old_paper:=back.get_pixel(256,192)
    treatment.set_shader_parameter("age",.07)
    var recent:Image=await capture(view)
    check(old_paper.r<recent.get_pixel(256,192).r-.10 and old_paper.b<recent.get_pixel(256,192).b-.20,"childhood paper is substantially older than the recent portrait")
    var crease_y:=int((.64+.026*.05)*384)
    var crease_difference:=distance(front.get_pixel(25,crease_y),front.get_pixel(25,crease_y-5))
    check(crease_difference>.035,"old print has a visible crease beyond a yellow tint")
    DirAccess.make_dir_recursive_absolute(output)
    front.save_png(output.path_join("paper-front.png"));back.save_png(output.path_join("paper-back.png"))
    var report:={"checks":checks,"failures":failures,"max_mirrored_paper_difference":max_difference,"crease_contrast":crease_difference,"renderer":RenderingServer.get_video_adapter_name()}
    FileAccess.open(output.path_join("paper.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("PAPER_SIDES "+JSON.stringify(report));quit(0 if failures.is_empty() else 1)
