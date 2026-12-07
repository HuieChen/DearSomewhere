extends SceneTree
const Host=preload("res://scripts/rebuild/final_playable.gd")
const Metadata=preload("res://scripts/ui/media_metadata.gd")
var checks:=0
var failures:Array[String]=[]
var folder:=""
var game:Control
var viewport_size:=Vector2i(1280,720)
func _initialize():
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):folder=arg.trim_prefix("--qa-out=")
        if arg.begins_with("--qa-width="):
            viewport_size.x=int(arg.trim_prefix("--qa-width="));viewport_size.y=viewport_size.x*9/16
    if folder.is_empty():quit(2);return
    run.call_deferred()
func check(ok:bool,label:String):
    checks+=1
    if not ok:failures.append(label);printerr(label)
func settle():await create_timer(.35).timeout
func run():
    root.unfocusable=true;root.size=viewport_size;root.content_scale_size=Vector2i(1600,900)
    game=Host.new();game.allow_display_changes=false;root.add_child(game);game.size=Vector2(1600,900)
    game.core.save_path=folder.path_join("qa/core.json")
    game.campaign.journey.path=folder.path_join("qa/campaign.json")
    game.preferences.path=folder.path_join("qa/preferences.json")
    game.core.new_game();check(game.campaign.journey.new_journey(),"isolated journey")
    game.campaign.journey.state.intro_seen=true
    game.campaign.journey.state.events.grandmother.step=2
    game.campaign.journey.state.events.grandmother.collected=true
    game.campaign.journey.state.evidence["own_note"]="A note already observed."
    game._world("food_truck");await settle()
    var photos:String=game._photo_directory();DirAccess.make_dir_recursive_absolute(photos)
    var originals:Dictionary={}
    for index:int in 4:
        var path:=photos.path_join("DearSomewhere_round_%d.png"%index)
        var image:=Image.create(64,36,false,Image.FORMAT_RGB8);image.fill(Color("789989"));image.save_png(path)
        var info:Dictionary=[{"location":"餐车","caption":""},{"location":"Food truck","caption":""},{"location_id":"food_truck","location":"old system title","caption":"My own words / 我的题字"},{"location":"My own corner / 我的角落","caption":""}][index]
        check(Metadata.write(path+".json",info),"write isolated photo fixture")
        originals[path+".json"]=FileAccess.get_file_as_string(path+".json")
    game._photo_place_filter="餐车"
    for locale:String in ["zh","en","zh"]:
        game.preferences.values.language=locale;game._bag_photos_visible=true;game._bag("",false);await settle()
        var picker:=game.modal.find_child("PhotoPlaceFilter",true,false) as OptionButton
        check(picker.item_count==3,"same authored place forms one group "+locale)
        check(picker.get_item_text(1)==("餐车" if locale=="zh" else "Food truck"),"group uses current language "+locale)
        check(picker.get_item_text(2)=="My own corner / 我的角落","custom place remains verbatim "+locale)
        check(picker.selected==1,"chosen group survives language change "+locale)
        check(game.modal.find_children("BagPhoto_*","Button",true,false).size()==3,"filter finds old and new bilingual photos "+locale)
        var grid=game.modal.find_child("PhotoGrid",true,false)
        var plain:=photos.path_join("DearSomewhere_round_0.png")
        var named:=photos.path_join("DearSomewhere_round_2.png")
        check(grid.caption_loader.call(plain)==("餐车" if locale=="zh" else "Food truck"),"untitled print uses current language "+locale)
        check(grid.caption_loader.call(named)=="My own words / 我的题字","player title remains verbatim "+locale)
        if DisplayServer.get_name()!="headless":
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png(folder.path_join("gallery-"+locale+".png"))
        game._close()
    for locale:String in ["zh","en"]:
        game.preferences.values.language=locale;game._bag_photos_visible=false
        var chosen:=photos.path_join("DearSomewhere_round_2.png")
        game._bag(chosen,false,true);await settle()
        game._bag_open_selected();await settle()
        check(is_instance_valid(game.modal) and game.modal.name=="FieldCamera","bag opens the actual print "+locale)
        game.modal.request_close();await settle()
        check(is_instance_valid(game.modal) and game.modal.name=="CampaignSatchel" and not game._bag_photos_visible,"putting print away returns to the item bag "+locale)
        check(str(game._bag_entries[game._bag_selected_index].id)==chosen,"same print remains selected "+locale)
        check(game.get_viewport().gui_get_focus_owner()==game._bag_slots[game._bag_selected_index],"same print regains keyboard focus "+locale)
        game._close()
    for index:int in 24:
        var path:=photos.path_join("DearSomewhere_scroll_%02d.png"%index)
        var image:=Image.create(64,36,false,Image.FORMAT_RGB8);image.fill(Color("789989"));image.save_png(path)
        check(Metadata.write(path+".json",{"location":"Food truck","favorite":true}),"write scrollable photo fixture")
    game._photo_place_filter="";game._bag_photos_visible=true;game._bag_photo_scroll=0;game._bag("",false,true);await settle()
    var pocket:=game.modal.find_child("PhotoPocket",true,false) as ScrollContainer
    pocket.scroll_vertical=9999;await settle()
    var position:=pocket.scroll_vertical
    check(position>0,"real gallery has scrollable rows")
    game._close();game._bag("",false,true);await settle()
    pocket=game.modal.find_child("PhotoPocket",true,false)
    check(pocket.scroll_vertical==position,"campaign gallery retains its scroll position")
    var picker:=game.modal.find_child("PhotoPlaceFilter",true,false) as OptionButton
    picker.item_selected.emit(1);await settle()
    pocket=game.modal.find_child("PhotoPocket",true,false)
    check(pocket.scroll_vertical==0,"changing place starts at the top of that collection")
    pocket.scroll_vertical=9999;await settle()
    var favorite:=game.modal.find_child("PhotoFavoriteFilter",true,false) as Button
    favorite.pressed.emit();await settle()
    pocket=game.modal.find_child("PhotoPocket",true,false)
    check(pocket.scroll_vertical==0,"changing favorites starts at the top of that collection")
    var photo_button:=game.modal.find_child("BagPhoto_0",true,false) as Button
    photo_button.pressed.emit();await settle()
    game.modal.request_close();await settle()
    check(game._bag_photos_visible and game.modal.find_child("PhotoPocket",true,false)!=null,"print opened from gallery returns to gallery")
    game._close()
    for path:String in originals:check(FileAccess.get_file_as_string(path)==originals[path],"viewing does not rewrite media metadata")
    game.sound.shutdown();game.queue_free();await process_frame;await process_frame
    var receipt:={"checks":checks,"failures":failures,"size":[viewport_size.x,viewport_size.y],"method":"engine input/render, isolated userdata"}
    FileAccess.open(folder.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify(receipt,"  "))
    print("PHOTO_ROUND_TRIP "+JSON.stringify(receipt));quit(0 if failures.is_empty() else 1)
