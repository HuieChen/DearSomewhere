extends SceneTree
const Sheet=preload("res://scripts/campaign/first_letter_sheet.gd")
const Cord=preload("res://scripts/campaign/first_letter_cord.gd")
const Desk=preload("res://modules/letter_office/desk_view.gd")
var checks:=0
var failures:Array[String]=[]
var out:=""

func _initialize()->void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")+"/"
    run.call_deferred()

func check(ok:bool,what:String)->void:
    checks+=1
    if not ok:failures.append(what);push_error(what)

func shot(name:String)->void:
    if DisplayServer.get_name()=="headless":return
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out+name+".png")

func run()->void:
    root.size=Vector2i(1440,810)
    root.content_scale_size=root.size
    var table:=ColorRect.new()
    table.color=Color("714830")
    table.size=Vector2(root.size)
    root.add_child(table)
    var progress:=2.1
    var held:=Vector2(631,750)
    var seat:=Cord.fastened_path(progress)
    var line:=Cord.feed(seat,held,PackedVector2Array())
    check(line[0].is_equal_approx(seat[-1]) and line[Cord.SAMPLES].is_equal_approx(held),"cord is continuous from the remaining wrap to the grip")
    check((line[16]-line[15]).normalized().dot((line[17]-line[16]).normalized())>.98,"cord bends smoothly")
    var mesh:=Cord.ribbon_mesh(line,Vector2(700,100))
    check(mesh.vertices.size()/2==line.size(),"one strip follows each visible section of the cord")
    for index in range(0,mesh.vertices.size(),2):
        check(is_equal_approx(mesh.vertices[index].distance_to(mesh.vertices[index+1]),20.0),"cord never widens into a spike")
    var journey:=preload("res://scripts/campaign/five_day_state.gd").new()
    for english in [false,true]:
        var letter:Dictionary=journey.event("grandmother").steps[3]
        var written:String=letter.pages_en[0] if english else letter.pages[0]
        var sheet:=Sheet.new()
        sheet.size=Vector2(1036,685)
        sheet.position=Vector2(205,112)
        root.add_child(sheet)
        sheet.configure(Sheet.Phase.FOLDED,2)
        sheet.write_page(written,english)
        var words:=sheet.find_child("WrittenLetterInk",true,false) as RichTextLabel
        check(words.text==written and words.visible_characters==-1,"full authored ink in the selected language is ready to render")
        if DisplayServer.get_name()!="headless":
            await RenderingServer.frame_post_draw
            await process_frame
            check(sheet.ink_ready and sheet.ink_view.get_texture().get_image().get_used_rect().has_area(),"first rendered fold has visible ink")
        sheet._pose(.86)
        await shot("open-fold-"+("en" if english else "zh"))
        sheet.queue_free()
        await process_frame
    var stand:=Node2D.new()
    root.add_child(stand)
    stand.draw.connect(func():Desk.draw_surface(stand))
    await shot("rolltop-closeup")
    stand.queue_free()
    table.queue_free()
    await process_frame
    print("POSTAL_OBJECTS checks=",checks," failures=",failures)
    quit(0 if failures.is_empty() else 1)
