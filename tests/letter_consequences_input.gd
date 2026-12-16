extends "res://tests/five_day_playthrough.gd"
## Staged visits isolate the alternatives. five_day_playthrough runs from a new save.
const State=preload("res://scripts/campaign/five_day_state.gd")
var j
var pending_reply:=""
var locale:="zh"

func stage_before(id:String,step:int)->void:
    for row:Dictionary in j.catalog.events:
        var item:Dictionary=j.state.events[row.id]
        item.done=true
        item.step=row.steps.size()
        if row.id==id:
            item.step=step
            item.done=false
            j.state.selected=id
            j.state.day=row.day
            return

func check_story()->void:
    stage_before("dog_gift",0)
    verify("报名" not in j.current_step().turns[0].zh,"unknown reply stays neutral")
    j.state.flags.mayor_reply="decline"
    verify("野餐" in j.current_step().turns[0].zh and "picnic" in j.current_step().turns[0].en,"declining leads to an invitation")
    j.state.flags.mayor_reply="ask"
    verify("几个人" in j.current_step().turns[0].zh and "people" in j.current_step().turns[0].en,"registration gets a different answer")
    verify("书下" not in JSON.stringify(j.catalog.nights[1]),"no hidden book")
    j.state.flags.erase("mayor_reply")
    verify("报名" not in j.current_step().turns[0].zh and "picnic" not in j.current_step().turns[0].en,"no branch leaked into catalogue")

func prepare_choice(id:String,index:int)->void:
    host._close()
    verify(j.new_journey(),"clean choice")
    if id=="dog_gift" and index==1 and not pending_reply.is_empty():j.state.flags.mayor_reply=pending_reply
    j.state.intro_seen=true
    var place:String=j.event(id).steps[index].place
    var room:String=place if place in host.SHOP_INTERIORS else "world"
    j.state.location=place
    j.state.view=room
    if id=="cat_letter" and index>=3:j.state.flags.cat_open="open"
    # The second bookstore visit follows permission and the separate desk reading.
    if id=="maya_truth" and index==1:
        j.state.flags.maya_letter_permission=true
        j.state.flags.maya_letter_read=true
    stage_before(id,index)
    verify(j.save() and host.campaign.resume(),"restore location for "+id)
    await wait_ready()
    verify(host.view==room,"restored "+room+" for "+id)
    host._close()
    var scene_before:Image
    if DisplayServer.get_name()!="headless":
        await RenderingServer.frame_post_draw
        scene_before=root.get_texture().get_image()
    var location_before:String=j.state.location
    host.campaign._open_paper(j.current_step())
    await check_in_hand("entry "+id,scene_before)
    await settle(.4)
    await check_in_hand("settled "+id,scene_before)
    verify(host.view==room and j.state.location==location_before,"same visit throughout "+id)
    if id in ["returned_mayor","dog_gift"]:
        var dog:=node("NanxingWorld")
        verify(host.walker.visible and dog!=null and dog.is_visible_in_tree(),"Anne remains with Star South")
    elif room=="world":
        verify(not host.walker.visible,"no feet under the large page "+id)
        for figure in host._street_road.ambient_figures:
            if is_instance_valid(figure) and figure.has_meta("campaign_resident"):
                verify(not figure.is_visible_in_tree(),"no partial resident below "+id+" "+str(figure.name))

func check_in_hand(label:String,scene_before:Image)->void:
    var shade:=node("FieldInspectionShade") as ColorRect
    if not verify(shade!=null,label+" held up in the scene"):return
    verify(shade.mouse_filter==Control.MOUSE_FILTER_IGNORE and shade.color.a<.65,label+" transparent and non-blocking")
    verify(node("FieldWorkSurface")==null and node("PostalCounter")==null and node("CounterMagnifier")==null,label+" no desk furniture")
    if scene_before==null:return
    await RenderingServer.frame_post_draw
    var image:=root.get_texture().get_image()
    # Compare the actual street or room on either side of the paper, allowing
    # for a moving cloud, a character, or the HUD hiding behind a modal.
    for edge:float in [.025,.975]:
        var matched:=0
        var x:=int(edge*image.get_width())
        for row in range(3,11):
            var y:=int(row*image.get_height()/12.0)
            var expected:=scene_before.get_pixel(x,y).blend(shade.color)
            var observed:=image.get_pixel(x,y)
            if maxf(absf(observed.r-expected.r),maxf(absf(observed.g-expected.g),absf(observed.b-expected.b)))<.065:
                matched+=1
        verify(matched>=5,"%s same scenery at %.3f (%d/8)"%[label,edge,matched])

func check_pair(photo:Control,garden:bool,framed:bool)->void:
    if DisplayServer.get_name()=="headless":return
    if not verify(is_instance_valid(photo) and photo.is_visible_in_tree(),"chosen photograph is visible"):return
    var view:=root.get_texture().get_image()
    var scale_to_pixels:=Vector2(view.get_size())/root.get_visible_rect().size
    var mat:=photo.size.y*.073*(1.52 if framed else .52)
    var inner:=Rect2(Vector2.ZERO,photo.size).grow(-mat)
    var transform:=photo.get_global_transform_with_canvas()
    var pink:=0
    var gold:=0
    # Check the actual ink on each side of the rotated print. The same pair
    # changes sides between the courtyard and desk, even under glass.
    for row in range(20,74,2):
        for column in range(15,46,2):
            var x:=column if garden else 100-column
            var position:=inner.position+inner.size*Vector2(x,row)*.01
            var dog:=view.get_pixelv(Vector2i((transform*position)*scale_to_pixels))
            if dog.r>.65 and dog.g>.40 and dog.r-dog.b>.36:gold+=1
            position.x=inner.end.x-(position.x-inner.position.x)
            var cici:=view.get_pixelv(Vector2i((transform*position)*scale_to_pixels))
            if cici.r>.68 and cici.r-cici.g>.18 and cici.b-cici.g>.075:pink+=1
    var which:=("garden" if garden else "desk")+(" in parcel" if framed else " loose")
    verify(pink>27 and gold>27,"Cici and Star South, "+which+" (%d pink, %d gold)"%[pink,gold])
    # Cici's original orange bodice distinguishes her from the street sprite.
    # Sample the tongue on the same aligned muzzle in both supplied dog poses.
    var bodice:=0
    var tongue:=0
    for row in 7:
        for col in 7:
            var chest:=inner.position+Vector2(inner.size.x*(.56 if garden else .09),0)
            chest+=inner.size.y*Vector2(.20+col*.019,.675+row*.011)
            var dress:=view.get_pixelv(Vector2i((transform*chest)*scale_to_pixels))
            if dress.r>.8 and dress.g<.74 and dress.b<.33:bodice+=1
            var muzzle:=inner.position+Vector2(inner.size.x*(.055 if garden else .445),inner.size.y*.11)
            muzzle+=inner.size.y*.89*Vector2(650+col*8,545+row*7)/1710.0
            var mouth:=view.get_pixelv(Vector2i((transform*muzzle)*scale_to_pixels))
            if mouth.r>.55 and mouth.r-mouth.g>.26 and mouth.g-mouth.b<.2:tongue+=1
    verify(bodice>20,"original Cici crop "+which+" (%d)"%bodice)
    verify((tongue>8 if garden else tongue==0),"Star South's expression "+which+" (%d)"%tongue)

func loaded_flag(flag:String,expected:String)->void:
    var loaded:=State.new()
    loaded.path=j.path
    verify(loaded.load_journey() and loaded.state.flags.get(flag,"")==expected,"reload "+flag+" "+expected)

func run()->void:
    root.unfocusable=true
    locale="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    root.size=Vector2i(1280,720) if locale=="en" else Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var prefix:="user://qa/choices/"+str(Time.get_ticks_usec())+"/"
    host.core.save_path=prefix+"legacy.json"
    host.preferences.path=prefix+"preferences.json"
    host.preferences.values.language=locale
    host.preferences.values.text_speed="instant"
    j=host.campaign.journey
    j.path=prefix+"campaign.json"
    verify(j.new_journey(),"isolated game")
    check_story()
    for reply:String in ["decline","ask"]:
        await prepare_choice("returned_mayor",2)
        if not verify(node("Choice_"+reply)!=null,"two draft sheets"):break
        if reply=="decline":
            await shot("reply")
            await key(KEY_ESCAPE)
            await settle()
            verify(host.view=="world" and node("FieldInspectionShade")==null,"street returns after putting down drafts")
            await shot("street")
            verify(not j.state.flags.has("mayor_reply"),"cancel never chooses a reply")
            host.campaign._open_paper(j.current_step())
            await settle(.35)
        for draft:String in ["ask","decline"]:
            var text:Label=node("Choice_"+draft).get_node("ReplyText")
            verify(text.get_visible_line_count()>=text.get_line_count(),"all reply text visible "+draft)
            var card:Button=text.get_parent()
            var stamp:Control=card.get_node("Paw")
            verify(Rect2(Vector2.ZERO,card.size).encloses(text.get_rect()),"reply stays on real stock "+draft)
            var bottom:Vector2=card.get_global_transform_with_canvas()*Vector2(0 if card.rotation<0 else card.size.x,card.size.y)
            verify(bottom.y<524,"draft clears the crown "+draft)
            verify(not text.get_rect().intersects(stamp.get_rect()),"ink and paw separate "+draft)
        await click("Choice_"+reply)
        await settle(.4)
        verify(j.token()=="returned_mayor:3","advance to actual envelope")
        loaded_flag("mayor_reply",reply)
        stage_before("cici_forward",2)
        verify("南星" in j.current_step().turns[0].zh,"D3 expects the reply")
        stage_before("solmere",1)
        var waiting:Dictionary=j.current_step().turns.back()
        verify(("报名" if reply=="ask" else "活动") in waiting.zh,"D4 remembers which question")
        verify(("signing up" if reply=="ask" else "other events") in waiting.en,"D4 English question")
        stage_before("dog_gift",0)
        verify(("几个人" if reply=="ask" else "野餐") in j.current_step().turns[0].zh,"D5 answers the actual question")
    for photo:String in ["garden","desk","keys"]:
        pending_reply={"garden":"decline","desk":"ask","keys":""}[photo]
        await prepare_choice("dog_gift",1)
        var garden:=node("Choice_garden")
        var desk:=node("Choice_desk")
        var frame:=node("GiftFrame")
        if not verify(garden!=null and desk!=null and frame!=null,"two photos and a frame"):break
        var expectation:Dictionary={"garden":["野餐","picnic"],"desk":["cici","Cici"],"keys":["邻镇","next town"]}
        verify(expectation[photo][int(locale=="en")] in node("GiftDedication").text,"frame reflects reply or old save")
        var home:Vector2=garden.get_global_rect().get_center()
        if photo=="garden":
            await shot("photos")
            check_pair(garden,true,false)
            check_pair(desk,false,false)
            await slide_on_desk(home,home+Vector2(8,145))
            await settle()
            verify(j.token()=="dog_gift:1" and not j.state.flags.has("dog_photo"),"miss does not post")
            if not is_instance_valid(garden):break
            verify(garden.get_global_rect().get_center().distance_to(home)<2.0,"miss restores print")
            await slide_on_desk(home,frame.get_global_rect().get_center())
        elif photo=="keys":
            desk.grab_focus()
            await key(KEY_ENTER)
        else:
            await shot("plus-one")
            await click("Choice_desk")
        await settle(.65)
        var picked:String="desk" if photo=="keys" else photo
        verify(j.token()=="dog_gift:2","go to packing "+photo)
        loaded_flag("dog_photo",picked)
        stage_before("dog_gift",4)
        var reply:Dictionary=j.current_step().turns[0]
        verify(("办公桌" if picked=="garden" else "院子") in reply.zh.split("？")[-1],"Cici keeps the other print "+photo)
        verify(("desk" if picked=="garden" else "garden") in reply.en.split("?")[-1],"Cici keeps the other print (EN) "+photo)
        verify(("桌边" if picked=="desk" else "院子") in j.journal_note("dog_gift",false).split("。")[0],"mailbook matches gift")
        if photo!="keys":
            host._close()
            stage_before("dog_gift",2)
            j.state.location="post_office"
            j.state.view="post_office_room"
            verify(j.save() and host.campaign.resume(),"return to the post office to pack "+photo)
            await wait_ready()
            verify(host.view=="post_office_room","post office behind parcel")
            host._close()
            host.campaign._open_paper(j.current_step())
            await settle(.45)
            verify(node("FieldInspectionShade")==null and node("PostalCounter")!=null,"packing uses the post office")
            await shot("packing-"+photo)
            check_pair(node("GlazedPhotograph"),photo=="garden",true)
    var visits:=[
        ["mayor",2],["xanni",1],["cat_letter",2],["cat_letter",3],["cat_letter",4],["tarot_damage",0],
        ["tarot_damage",1],["maya_fracture",0],["visible",1],["maya_truth",1],["cover_letter",1],
    ]
    for visit:Array in visits:
        await prepare_choice(visit[0],visit[1])
        var token:String=j.token()
        var original_view:String=host.view
        verify(token==visit[0]+":"+str(visit[1]),"correct location and task "+token)
        await shot(token.replace(":","-"))
        await click("CampaignClose")
        await settle()
        if original_view=="world":verify(host.walker.visible,"courier returns after closing "+token)
        if visit[0] in ["mayor","visible"]:
            var dog:=node("NanxingWorld")
            verify(dog!=null and dog.is_visible_in_tree(),"Star South visible after closing "+token)
            if visit[0]=="visible":await shot("after-distribution")
        verify(host.view==original_view and node("FieldWorkSurface")==null and node("FieldInspectionShade")==null and j.token()==token,"put back without advancing "+token)
    host._close()
    print("LETTER_CHOICES ",locale," checks=",checks," failures=",errors.size())
    FileAccess.open(evidence+"receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":errors}))
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    await process_frame
    quit(0 if errors.is_empty() else 1)
