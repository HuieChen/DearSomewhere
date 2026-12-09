extends SceneTree
const Sheet=preload("res://scripts/campaign/first_letter_sheet.gd")
const Cord=preload("res://scripts/campaign/first_letter_cord.gd")
const Dust=preload("res://scripts/campaign/mail_dust.gd")
const Exterior=preload("res://scripts/campaign/sealed_address_work.gd")
const State=preload("res://scripts/campaign/five_day_state.gd")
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
    var held:=Cord.contact(progress)+Vector2(28,100)
    var tip:=held+Vector2(160,112)
    var line:=Cord.loose_path(tip,progress,0.0,held)
    check(line[36].is_equal_approx(held) and line[-1].is_equal_approx(tip),"held strand and tip remain at their exact positions")
    check((line[36]-line[35]).normalized().dot((line[38]-line[37]).normalized())>.98,"cord leaves the grip without a hard bend")
    var mesh:=Cord.ribbon_mesh(line,Vector2(700,100))
    check(mesh.vertices.size()/2<line.size(),"the duplicated grip does not create a strip")
    for index in range(0,mesh.vertices.size(),2):
        check(is_equal_approx(mesh.vertices[index].distance_to(mesh.vertices[index+1]),20.0),"cord never widens into a spike")
    var journey:=State.new()
    journey.path="user://qa/postal-objects.json"
    check(journey.new_journey(),"new isolated saved journey")
    journey.state.events.grandmother.done=true
    journey.state.events.grandmother.step=journey.event("grandmother").steps.size()
    var work:=Exterior.new()
    work.position=Vector2(247,116)
    work.size=Vector2(777,465)
    root.add_child(work)
    work.configure("mayor:0",{},false)
    var saved:Dictionary={}
    work.checkpoint.connect(func(snapshot:Dictionary):saved.merge(snapshot,true))
    check(Dust.saved_coverage(journey,"mayor")==work.dust_amount,"desk and inspection start equally dusty")
    await shot("dust-before")
    var start:Vector2=work.dust_at(0)-Vector2(35,0)
    var end:Vector2=work.dust_at(6)+Vector2(35,0)
    work.take(work.BRUSH_HOME+Vector2(10,-9))
    work.move_to(start+Vector2(10,-9))
    check(work.brush.is_equal_approx(start),"brush retains the player's grip offset")
    work.move_to(end+Vector2(10,-9))
    work.drop()
    check(work.dust_amount.min()<1.0 and work.dust_amount.max()>0.0,"first pass removes only part of the powder")
    check(journey.remember("mayor","answer",{"exterior":saved}),"the partial sweep is saved")
    check(journey.load_journey(),"load partial sweep from disk")
    var from_save:=Dust.saved_coverage(journey,"mayor")
    for index in Dust.PATCH_COUNT:
        check(is_equal_approx(from_save[index],work.dust_amount[index]),"saved powder patch %d matches the visible envelope"%index)
    await shot("dust-partial")
    for stroke in 4:
        if work.finished:break
        work.take(work.BRUSH_HOME)
        work.move_to(start)
        work.move_to(end)
        work.drop()
    check(work.finished and work.dust_amount.max()==0.0,"repeated strokes clean the complete address")
    check(journey.remember("mayor","answer",{"exterior":saved,"exterior_restored":true}),"clean condition saved")
    check(journey.load_journey() and Dust.saved_coverage(journey,"mayor").max()==0.0,"a cleaned envelope stays clean after reload")
    check(Dust.saved_coverage(journey,"returned_mayor").is_empty(),"returning the envelope the next day does not restore dust")
    await shot("dust-clean")
    work.queue_free()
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
