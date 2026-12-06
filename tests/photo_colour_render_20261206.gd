extends SceneTree
## GPU regression: importing a photo must not multiply its RGB by itself.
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
func sample(view:SubViewport)->Color:
    await process_frame
    await process_frame
    await RenderingServer.frame_post_draw
    return view.get_texture().get_image().get_pixel(64,64)
func run():
    if output.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
    root.unfocusable=true
    var view:=SubViewport.new();view.size=Vector2i(128,128)
    view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    root.add_child(view)
    var art:=TextureRect.new();art.size=Vector2(128,128)
    view.add_child(art)
    var treatment:=ShaderMaterial.new();treatment.shader=load("res://scripts/ui/photo_paper.gdshader")
    var results:Array=[]
    for colour:Color in [Color(.72,.31,.19),Color(.19,.53,.62),Color(.09,.08,.07),Color(.93,.90,.83)]:
        var source:=Image.create(128,128,false,Image.FORMAT_RGBA8);source.fill(colour)
        art.texture=ImageTexture.create_from_image(source);art.material=null
        var original:Color=await sample(view)
        art.material=treatment;treatment.set_shader_parameter("age",0.0)
        var clean:Color=await sample(view)
        check(Vector3(clean.r,clean.g,clean.b).distance_to(Vector3(original.r,original.g,original.b))<.018,"unaged photo preserves original RGB")
        treatment.set_shader_parameter("age",.15)
        var recent:Color=await sample(view)
        treatment.set_shader_parameter("age",.72)
        var aged:Color=await sample(view)
        check(Vector3(aged.r,aged.g,aged.b).distance_to(Vector3(original.r,original.g,original.b))>.025,"age changes the picture centre, not only margins")
        check(absf(aged.r-original.r)+absf(aged.g-original.g)+absf(aged.b-original.b)>absf(recent.r-original.r)+absf(recent.g-original.g)+absf(recent.b-original.b),"older print has more treatment than recent print")
        if original.s>.25:check(aged.s<original.s,"aged colours are softer, not more saturated")
        if original.v<.2:check(aged.v>original.v,"faded black retains shadow detail")
        results.append({"source":original.to_html(),"clean":clean.to_html(),"recent":recent.to_html(),"aged":aged.to_html()})
    DirAccess.make_dir_recursive_absolute(output)
    var report:={"checks":checks,"failures":failures,"samples":results,"renderer":RenderingServer.get_video_adapter_name()}
    FileAccess.open(output.path_join("colour.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("PHOTO_COLOUR "+JSON.stringify(report));quit(0 if failures.is_empty() else 1)
