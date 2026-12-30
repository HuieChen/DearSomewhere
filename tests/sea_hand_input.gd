extends "res://tests/five_day_playthrough.gd"
## Isolated, rendered sea-mail pulls. Feed the viewport and observe the actual read log.
const Shore=preload("res://modules/letter_office/atelier/shore_mail.gd")
const Tide=preload("res://modules/letter_office/atelier/tide.gd")
const CONTACT=[Vector2(975,338),Vector2(640,338),Vector2(1032,338)]
const PULL=[Vector2(106,0),Vector2(402,0),Vector2(0,340)]
var beach:Shore
var reads:=0

func pointer(at:Vector2,mode:String)->void:
    var e:InputEventMouse
    if mode in ["press","up","cancel"]:
        e=InputEventMouseButton.new()
        e.button_index=MOUSE_BUTTON_LEFT
        e.pressed=mode=="press"
        e.canceled=mode=="cancel"
    else:
        e=InputEventMouseMotion.new()
    e.button_mask=MOUSE_BUTTON_MASK_LEFT if mode in ["press","move"] else 0
    e.position=root.get_final_transform()*beach.canvas.get_global_transform()*at
    e.global_position=e.position
    Input.parse_input_event(e)
    await process_frame

func pull(i:int,fraction:float,back:bool,photo:="",cancel:=false)->void:
    var start:Vector2=CONTACT[i]
    var end:Vector2=start+PULL[i]*fraction
    await pointer(start,"hover")
    await pointer(start,"press")
    await pointer(start.lerp(end,.5),"move")
    await pointer(end,"move")
    await process_frame
    if not photo.is_empty():
        await shot(photo+"-held")
        var b=beach.opener
        if i==0:
            var cork:Vector2=b.stopper_at(b.progress-2.0,Vector2(693,338))
            verify(cork.distance_to(Vector2(215+PULL[i].x*fraction,0))<2.0,"cork still at hand height")
        if i==1:
            var slide:float=b.progress-1.0
            var left:float=b.bottle_center(slide).x+b.scroll_left(slide)
            verify(absf(left-468-PULL[i].x*fraction)<2.0,"scroll tracks pull while glass moves away")
    if back:
        await pointer(start,"move")
        end=start
    await pointer(end,"cancel" if cancel else "up")
    await settle(.14)
    for frame in 140:
        if beach.opener==null or not beach.opener.tween or not beach.opener.tween.is_running():break
        await process_frame
    await settle(.07)
    if not photo.is_empty():await shot(photo+"-released")

func part(i:int)->bool:
    return is_instance_valid(beach.opener) and beach.opener.phase==3-i

func one_tide(today:int,english:bool)->void:
    beach=Shore.new()
    beach.size=Vector2(1600,900)
    root.add_child(beach)
    beach.letter_read.connect(func():reads+=1)
    beach.open("en" if english else "zh",today,beach.queue_free)
    await process_frame
    var target:int=Tide.ARRIVALS[today-1]-1
    var old_count:int=beach.unread_count
    var before:=reads
    var taken:Array=Tide.load_log().opened.duplicate()
    var chosen:=node("Drift"+str(target))
    if not verify(chosen!=null,"select arrival on day %d"%today):return
    await click_at(chosen.get_global_rect().get_center())
    await settle(.44)
    if not verify(part(0),"lift corked bottle"):return
    if today==1:await shot("01-start")
    for i in 3:
        if today==1:
            var blank:Vector2=[Vector2(1080,265),Vector2(928,255),Vector2(1228,258)][i]
            await pointer(blank,"hover")
            await pointer(blank,"press")
            verify(not beach.opener.dragging,"empty water does not grab step %d"%i)
            await pointer(blank,"cancel")
            await pull(i,.75,true,"0%d-back"%(i+2))
            var stage:=beach.opener.phase if is_instance_valid(beach.opener) else 0
            print("return gesture ",i," -> phase ",stage," reads ",reads)
            verify(part(i) and reads==before and Tide.load_log().opened==taken,"return to start cancels step %d"%i)
            if not part(i):continue
            verify(beach.opener.mouse_default_cursor_shape==Control.CURSOR_POINTING_HAND,"returning to the grip clears the drag cursor")
            if i==0:verify(beach.opener.cork_seated and beach.audio.last_clip!="cork_pop","no early cork sound")
            await pull(i,-.42,false)
            verify(part(i),"wrong direction leaves step %d available"%i)
            await pull(i,.34,false)
            verify(part(i) and is_equal_approx(beach.opener.progress,float(3-i)),"short pull rests at step %d"%i)
            await pull(i,.7,false,"",true)
            verify(part(i) and not beach.opener.dragging,"cancel restores step %d"%i)
            await pointer(CONTACT[i],"press")
            verify(beach.opener.mouse_default_cursor_shape==Control.CURSOR_DRAG,"grip cursor on press")
            await pointer(CONTACT[i]+PULL[i]*.8,"move")
            beach.opener.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
            verify(beach.opener.mouse_default_cursor_shape==Control.CURSOR_ARROW,"lost focus clears the grip")
            await pointer(CONTACT[i]+PULL[i]*.8,"up")
            verify(part(i) and not beach.opener.dragging and is_equal_approx(beach.opener.progress,float(3-i)) and reads==before,"lost focus drops the held part without finishing step %d"%i)
        if not part(i):return
        if today==2:
            await click_at(node("BottleNext").get_global_rect().get_center())
            await settle(.85)
        elif today==3:
            # Include ordinary hand jitter on a click.
            await pull(i,2.0/PULL[i].length(),false)
        elif today==4:
            node("BottleNext").grab_focus()
            await key(KEY_ENTER)
            await settle(.85)
        else:
            await pull(i,1.0,false,"0%d-pull"%(i+5) if today==1 else "")
        if i<2:
            verify(part(i+1) and reads==before and Tide.load_log().opened==taken,"only one step, still unread")
            if i==0:verify(beach.audio.last_clip=="cork_pop","sound on actual removal")
    verify(reads==before+1 and beach.unread_count==old_count-1 and Tide.load_log().opened.size()==taken.size()+1,"one durable read on day %d"%today)
    verify(is_instance_valid(node("ReturnToTide")) and node("SeaLetter").visible,"whole letter on day %d"%today)
    if today==5:await shot("08-day5")
    print("day=",today," opened=",reads," unread=",beach.unread_count)

func revisit(english:bool)->void:
    # A profile with one real letter kept on each of the five days. The newest
    # has an unfinished reply. A default address alone doesn't start a draft.
    var kept:=Tide.load_log()
    var first: String=Tide.Letters.sea_letters[0].letter_id
    var last: String=Tide.Letters.sea_letters[11].letter_id
    var reply:={"sea_source":last,"pages":[{"text":"See you at the pier."}]}
    var saved:={"active_letter":last,"draft":reply,"shelved":{first:{"recipient":"Across the sea"}}}
    var choices:Array=[]
    if not verify(kept.day==5 and kept.opened.size()==5,"a later personal album exists"):return
    var tools:=Control.new()
    root.add_child(tools)
    var marker:=Tide.badge(tools,Rect2(0,0,120,100),1,english,func():pass)
    tools.hide()
    var served:=reads
    beach=Shore.new()
    beach.size=Vector2(1600,900)
    root.add_child(beach)
    beach.compose_requested.connect(func(id):choices.append(id))
    beach.letter_read.connect(func():reads+=1)
    beach.open("en" if english else "zh",1,beach.queue_free,false,null,saved)
    await settle(.2)
    await shot("09-earlier-day")
    print("revisit day 1 unread=",beach.unread_count," kept=",kept.opened.size()," badge=",marker.get_meta("unread"))
    verify(int(marker.get_meta("unread"))==0 and beach.unread_count==0 and beach.afloat.is_empty(),"no late unopened bottles on an earlier day")
    verify(beach.replies==[11] and node("ResumeSeaReply")!=null,"keep the written reply without inventing another")
    await click_at(node("ToggleSeaArchive").get_global_rect().get_center())
    if verify(node("KeptLetter11")!=null,"the later personal letter is still in the album"):
        await click_at(node("KeptLetter11").get_global_rect().get_center())
        await settle(.32)
        await shot("10-reread")
        verify(reads==served and Tide.load_log()==kept,"rereading never awards a new opening")
        if verify(node("ReplySeaBottle")!=null,"can resume from a kept letter"):
            await click_at(node("ReplySeaBottle").get_global_rect().get_center())
            verify(choices==[last],"reply only to this previously read letter")
    beach.queue_free()
    await process_frame
    marker.set_meta("mail_day",2)
    Tide.refresh_badges(self)
    verify(int(marker.get_meta("unread"))==1,"day two badge counts the remaining day two letter")
    beach=Shore.new()
    beach.size=Vector2(1600,900)
    root.add_child(beach)
    beach.letter_read.connect(func():reads+=1)
    beach.open("en" if english else "zh",2,beach.queue_free)
    await settle(.2)
    if verify(beach.unread_count==1 and node("Drift1")!=null,"one bottle from day two, no future mail"):
        await click_at(node("Drift1").get_global_rect().get_center())
        await settle(.43)
        for i in 3:
            await click_at(node("BottleNext").get_global_rect().get_center())
            await settle(.85)
        var now:=Tide.load_log()
        verify(now.day==5 and now.opened.size()==6 and now.opened.has(last),"mark an earlier letter without losing the later archive")
        verify(beach.unread_count==0 and int(marker.get_meta("unread"))==0 and reads==served+1,"read event updates only the current day's badge")
        marker.set_meta("mail_day",5)
        Tide.refresh_badges(self)
        verify(int(marker.get_meta("unread"))==6,"later bottles reappear on returning to day five")
    tools.queue_free()
    beach.queue_free()
    await process_frame
    await process_frame

func failed_write(english:bool)->void:
    # Use the log's actual read-only branch without altering filesystem permissions.
    var kept:=Tide.load_log()
    var events:=reads
    beach=Shore.new()
    beach.size=Vector2(1600,900)
    root.add_child(beach)
    beach.compose_requested.connect(func(_id):verify(false,"unexpected reply"))
    beach.letter_read.connect(func():reads+=1)
    beach.open("en" if english else "zh",3,beach.queue_free,false,null,{"active_letter":"own"})
    await process_frame
    var before:=beach.unread_count
    beach.log.blocked=true
    if verify(node("Drift4")!=null,"unopened day-three bottle remains"):
        await click_at(node("Drift4").get_global_rect().get_center())
        await settle(.43)
        for i in 3:await pull(i,1.0,false)
        verify(reads==events and beach.unread_count==before and Tide.load_log()==kept,"failed save leaves the album and unread count unchanged")
        verify(node("ReplySeaBottle")==null and node("ReturnToTide")!=null,"no reply to an unrecorded letter")
        await click_at(node("ReturnToTide").get_global_rect().get_center())
        verify(node("Drift4")!=null,"the bottle can be opened again")
    beach.queue_free()
    await process_frame
    await process_frame

func run()->void:
    if not OS.get_user_data_dir().contains("workshop-qa") or FileAccess.file_exists(Tide.SAVE):quit(2);return
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    var english:bool="--english" in OS.get_cmdline_user_args()
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--proof-width="):
            var width:=int(arg.get_slice("=",1))
            root.mode=Window.MODE_WINDOWED
            root.size=Vector2i(width,roundi(width*9.0/16))
            await process_frame
            await process_frame
            verify(root.size.x==width,"actual trial width")
    if "--previous-tide" in OS.get_cmdline_user_args():
        var old:={"day":5,"opened":[]}
        for n in Tide.ARRIVALS:old.opened.append(Tide.Letters.sea_letters[n-1].letter_id)
        verify(Tide.write_log(old),"seed isolated replay")
        await revisit(english)
        print("PREVIOUS TIDE ",checks," errors=",errors)
        quit(0 if errors.is_empty() else 1)
        return
    for today in range(1,6):
        await one_tide(today,english)
        beach.queue_free()
        await process_frame
        await process_frame
        if not errors.is_empty():break
    if errors.is_empty():await revisit(english)
    if errors.is_empty():await failed_write(english)
    print("SEA HAND ",root.size," read=",reads," checks=",checks," errors=",errors)
    quit(0 if errors.is_empty() else 1)
