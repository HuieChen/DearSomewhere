extends RefCounted
## Day 1, after the first briefing, or any later daytime street scene.
## Start with the mail tools visible and close all dialogs. Use an isolated
## film profile with the photo filters cleared. Finish in the community street.
const Camera = preload("res://scripts/ui/field_camera.gd")

static func expect(ok:bool, where:String)->bool:
    if not ok:push_error("PLAYER_FILM: " + where)
    return ok

static func wait_until(d, ready:Callable, where:String, seconds:=12.0)->bool:
    var until:=Time.get_ticks_msec()+int(seconds*1000)
    while not ready.call() and Time.get_ticks_msec()<until:
        await d.root.get_tree().process_frame
    return expect(ready.call(),where)

static func visible(d, id:String)->bool:
    var object:Control=d.node(id)
    return is_instance_valid(object) and object.is_visible_in_tree()

static func record(d, id:String)->void:
    if d.has_method("shot"):await d.shot(id)

static func take(d, landscape:=false)->String:
    var directory:String=d.host._photo_directory()
    var old:=Camera.photo_paths(directory)
    await d.key(KEY_C)
    if not await wait_until(d,func():return visible(d,"CameraShutter"),"camera never opened"):return ""
    var camera:Control=d.node("FieldCamera")
    if landscape and camera.instant_format:
        if not await d.click("PhotoFormat"):return ""
    if not await d.click("CameraShutter"):return ""
    if not await wait_until(d,func():return not camera.capture_busy and not camera.last_photo_path.is_empty() and camera.last_photo_path not in old,"shutter did not commit a new photo",20):return ""
    if not expect(Camera.photo_paths(directory).size()==old.size()+1,"shutter committed more than one print"):return ""
    var path:String=camera.last_photo_path
    var metadata:=Camera.photo_metadata(path)
    if not expect(FileAccess.file_exists(path) and FileAccess.file_exists(str(metadata.get("original",""))),"photo or its original is missing"):return ""
    # Let the original print emerge and develop on camera.
    await d.settle(1.7)
    return path

static func show_latest(d, path:String)->bool:
    if not await d.click("LastPhoto"):return false
    return await wait_until(d,func():return showing(d,path),"camera opened the wrong print")

static func showing(d, path:String)->bool:
    var camera:Control=d.node("FieldCamera")
    if not is_instance_valid(camera) or not visible(d,"PhotoReview"):return false
    var index:int=camera._review_index
    return index>=0 and index<camera.gallery_paths.size() and camera.gallery_paths[index]==path

static func reopen_from_bag(d,path:String)->bool:
    await d.key(KEY_B)
    if not await wait_until(d,func():return visible(d,"BagPhotoGallery"),"postal bag did not show the newly saved photos"):return false
    var bag:Control=d.host.modal
    for item in bag.find_children("BagPhoto_*","Button",true,false):
        if item.get_meta("photo_path","")==path:
            if not await d.click(str(item.name)):return false
            return await wait_until(d,func():return showing(d,path),"postal bag did not reopen the same photograph")
    return expect(false,"saved print not found in the bag. Start the film without photo filters")

static func close_camera(d, in_review:bool)->bool:
    if in_review and not await d.click("BackToCamera"):return false
    if not await d.click("CloseCamera"):return false
    return await wait_until(d,func():return not is_instance_valid(d.host.modal),"camera did not return to the scene")

static func type_note(d,note:String)->void:
    for character:String in note:
        var input:=InputEventKey.new()
        input.pressed=true
        input.unicode=character.unicode_at(0)
        d.root.push_input(input)
        await d.root.get_tree().process_frame
        var release:=input.duplicate() as InputEventKey
        release.pressed=false
        d.root.push_input(release)
        await d.settle(.035)

static func play(d)->bool:
    if not await d.travel("community_center"):return false
    if not expect(d.host.view=="world","street photo needs the outdoor community scene"):return false
    # Briefly show the normal bag before using the camera shortcut.
    await d.key(KEY_B)
    if not expect(is_instance_valid(d.host.modal),"B did not open the bag"):return false
    await d.key(KEY_ESCAPE)
    if not await wait_until(d,func():return not is_instance_valid(d.host.modal),"bag did not fold away"):return false
    var path:=await take(d,true)
    if path.is_empty() or not await show_latest(d,path):return false
    var english:bool=d.host.preferences.values.language=="en"
    var label:="A quiet corner by the sea." if english else "海风吹过街角。"
    if not await d.click("PhotoCaption"):return false
    await type_note(d,label)
    if not expect(d.node("PhotoCaption").text==label,"the caption did not take typed input"):return false
    # Leaving the review commits the note even before its idle auto-save.
    if not await close_camera(d,true):return false
    if not expect(Camera.caption_for(path)==label,"caption did not survive closing the editor"):return false
    if not await reopen_from_bag(d,path):return false
    if not expect(d.node("PhotoCaption").text==label,"reopened print lost its caption"):return false
    await record(d,"film-street-photo-reopened")
    await d.settle(1.1)
    if not await d.click("BackToCamera"):return false
    if not await d.click("CloseBag"):return false
    return expect(not is_instance_valid(d.host.modal) and d.host.view=="world","street route did not leave the player ready to carry on")
