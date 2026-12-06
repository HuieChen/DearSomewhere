extends Control
const UI=preload("res://scripts/ui/paper_ui.gd")
const Photos=preload("res://scripts/campaign/grandma_photos.gd")
const View=preload("res://scripts/ui/kept_photo_view.gd")

var game:Control
var returning := false

func request_close()->void:
    if returning:return
    returning=true
    _return_to_records.call_deferred()

func _return_to_records()->void:
    if is_instance_valid(game) and game.modal==self:
        if has_meta("on_dismiss"):game._dismiss_modal(true)
        else:game.campaign.show_mail_records()

static func show_collection(host:Control,on_dismiss:Callable=Callable())->void:
    if not host.campaign.active():return
    var owned:=Photos.owned(host.campaign.journey.state)
    var root:Control=host._overlay(true,.67,true)
    root.set_script(load("res://scripts/ui/kept_photo_collection.gd"))
    root.game=host
    if on_dismiss.is_valid():root.set_meta("on_dismiss",on_dismiss)
    root.name="KeptPhotoCollection"
    UI.label(root,host._tr("留在身边的照片","Photographs I keep"),Rect2(244,53,1030,55),32,Color("fff5e4"))
    UI.paper_close(root,Rect2(1394,48,60,54),root.request_close).name="ClosePhotoCollection"
    for index in owned.size():
        var id:String=owned[index]
        var column:int=index%3
        var row:int=index/3
        var box:=Rect2(240+column*380,133+row*214,350,168)
        var print_art:=View.place(root,id,box)
        var button:=Button.new()
        preload("res://scripts/campaign/daily_mail_desk.gd").bare(button)
        UI.place(button,root,print_art.get_rect().grow(6))
        button.name="CollectedPhoto_"+id
        button.accessibility_name=Photos.text(id,"title",host.preferences.values.language=="en")
        button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
        button.pressed.connect(func():
            var back:Callable=root.get_meta("on_dismiss",Callable())
            View.show_photo(host,id,func():show_collection(host,back)))
        var caption:=UI.label(root,button.accessibility_name,Rect2(box.position+Vector2(0,174),Vector2(350,32)),20,Color("fff5e4"))
        caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    var back:=UI.paper_action(root,host._tr("回到投递记录","Back to mail records"),Rect2(650,814,300,50),root.request_close)
    back.name="PhotoCollectionBack"
    back.grab_focus()
