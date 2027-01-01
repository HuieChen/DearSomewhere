extends "res://tests/five_day_playthrough.gd"
## Same opening, route, postal work and ending as the production runner.
## Only use actions already available to a player. Never edit a slot.
const Closing=preload("res://scripts/campaign/closing_memories.gd")
var answer:=""
var heard_from:={}
var direct_reply:=false
var photographed:={}
var posted:=false
var included:=false
var journal:Array[String]=[]
var camera_files:Array[String]=[]

func explore(day:int)->bool:
    var journey=host.campaign.journey
    var token:String=journey.token()
    if is_instance_valid(host.modal) or host.busy or host.view in ["postal_loft","title"]:return true
    var away:bool=host.view in ["world","bookstore","record_store","food_truck","tarot_shop"]
    if not photographed.has(day) and away:
        await key(KEY_C)
        if not is_instance_valid(node("CameraShutter")):return true
        await settle(.6)
        if day==2:await key(KEY_R)
        if not await click("CameraShutter"):return false
        var deadline:=Time.get_ticks_msec()+6500
        while host.modal.capture_busy and Time.get_ticks_msec()<deadline:await process_frame
        await settle(.35)
        var latest:String=host.modal.last_photo_path
        if not verify(not latest.is_empty() and FileAccess.file_exists(latest),"saved photograph D%d"%day):return false
        photographed[day]=latest.get_file()
        camera_files.append(latest.get_file())
        await click("CloseCamera")
        await settle(.7)
        verify(token==journey.token(),"camera returns to same task")
        print("EXCURSION ",day," ",token," ",host.view)
    if token=="dog_gift:0" and journey.state.has("sharing_week") and journey.state.events.solmere.done and not posted and host.view=="post_office_room" and host.post_office_room_index==1:
        if not await click("ToCounter"):return false
        await settle(.65)
    if journey.state.events.solmere.done and not posted and host.view=="post_office_room" and is_instance_valid(node("TownLetter")) and node("TownLetter").is_visible_in_tree():
        if not await click("TownLetter"):return false
        var draft:Dictionary=journey.event("solmere").steps[0]
        var pages:Array=draft.letter_pages_en if host.preferences.values.language=="en" else draft.letter_pages
        var doc:=node("KeptLetterDocument")
        if not verify(doc!=null,"the posted letter opens to a readable sheet"):return false
        var stack=doc.get_parent().get_parent()
        if not verify(stack.leaves.size()==pages.size(),"the posted letter retains all the original sheets"):return false
        for index in range(stack.current,pages.size()):
            if index!=stack.current and not await click("KeptLetterNext"):return false
            await wait_for_sheet(stack)
            if not verify(stack.current==index and stack.documents[index].get_parsed_text()==pages[index],"posted sheet agrees with the original "+str(index)):return false
        await settle(.3)
        if not verify(is_instance_valid(node("PinTownPrint")) and node("PinTownPrint").is_visible_in_tree(),"available photographs"):return false
        var reply:=node("TownReply")
        if day>1 and reply.choices.size()>1:await click("NextTownPrint")
        answer=reply.choices[reply.index]
        await click("PinTownPrint")
        await settle(.45)
        await shot("selected-answer")
        verify(journey.state.flags.get("town_reply_photo","")==answer and answer in camera_files,"user pinned a real print")
        verify(Closing.print_files(host).back().get_file()==answer,"addressed print closes the credits")
        await key(KEY_ESCAPE)
        await settle(.5)
        verify(token==journey.token(),"putting up the photo cannot advance the route")
        posted=true
        await shot("reply-in-room")
        print("PRINT_CHOSEN ",day," ",answer)
    return true

func check_relay(language:String)->bool:
    var journey=host.campaign.journey
    var index:=int(journey.state.events.solmere.step)
    var task:String=journey.token()
    if index<2 or index>6 or task in heard_from:return true
    if journey.state.has("sharing_week"):
        var notes:Array=host.campaign.map_letter_notes()
        direct_reply=verify(index==6 and journey.state.events.solmere.choices.keys()==["0"] and journey.state.sharing_week.seen.get("reply_read",false) and notes.size()==1 and ("noticeboard" if language=="en" else "公开栏") in notes[0],"the new reply goes to the noticeboard without inventing a witness")
        return direct_reply
    if is_instance_valid(host.modal) or host.busy:return true
    var steps:Array=journey.event("solmere").steps
    var witness:Dictionary=steps[index-1]
    var line:Dictionary=host.campaign._relay_line(witness.turns)
    var expected:String=line[language]
    await key(KEY_M)
    await settle(.5)
    var label:=node("MapLetterLead") as Label
    if not verify(is_instance_valid(label),"map shows prior conversation "+task):return false
    var turn:=node("TurnMapTestimony") as Button
    var pages:Array[String]=[]
    for i in 16:
        if label.text in pages:break
        pages.append(label.text)
        verify(label.get_line_count()*label.get_line_height()<=label.size.y+3,"notes fit on map "+task+" "+str(i))
        if i==0 or index==6:await shot("relay-"+str(index)+"-"+str(i))
        if turn==null:break
        if i==0:await click("TurnMapTestimony")
        else:await key(KEY_PAGEDOWN)
    var all_words:="".join(pages).replace(" ","").replace("\n","")
    verify(all_words.contains(expected.replace(" ","").replace("\n","")),"last witness is recoverable "+task)
    for later in range(index,6):
        var unvisited:Dictionary=host.campaign._relay_line(steps[later].turns)
        verify(not all_words.contains(unvisited[language].replace(" ","").replace("\n","")),"no quotation from upcoming witness "+str(later))
    print("RELAY ",task," ",witness.place," ",pages.size()," ",pages)
    heard_from[task]=true
    if turn!=null:
        await key(KEY_PAGEUP)
        verify(label.text==pages.back(),"backward browsing wraps across the source pages")
    await key(KEY_ESCAPE)
    await settle(.5)
    verify(journey.token()==task,"review does not sign off for a resident")
    return true

func play_one_visit(language:String,quarrel_choice:String,check_map:bool,toured:Array[int])->bool:
    var journey=host.campaign.journey
    var token:String=journey.token()
    var ok:=await super.play_one_visit(language,quarrel_choice,check_map,toured)
    if not ok or journey.state.finished:return ok
    await wait_ready()
    if token.begins_with("solmere:") and journey.current_id()=="solmere":
        if not await check_relay(language):return false
    if not await explore(int(journey.state.day)):return false
    return true

func _process(_elapsed:float)->bool:
    if posted and not included and is_instance_valid(host) and host.view=="ending_still":
        var roll:=node("ClosingCredits")
        if is_instance_valid(roll) and roll.is_visible_in_tree() and roll.modulate.a>.96 and roll.position.y<800:
            var list:=Closing.print_files(host)
            var shot_node:=roll.get_node_or_null("Memory"+str(list.size()-1)) as TextureRect
            if is_instance_valid(shot_node) and shot_node.texture!=null and shot_node.modulate.a>.96 and shot_node.get_global_rect().get_center().y<493:
                included=true
                var original:=Image.new()
                var status:=original.load_png_from_buffer(FileAccess.get_file_as_bytes(host._photo_directory().path_join(answer)))
                if original.get_width()>900:original.resize(900,maxi(1,roundi(original.get_height()*900.0/original.get_width())),Image.INTERPOLATE_BILINEAR)
                var pixels:=shot_node.texture.get_image()
                verify(status==OK and original.get_data()==pixels.get_data(),"last credited print matches the chosen photograph pixel for pixel")
                shot("credited-answer")
    return false

func check_inserts()->void:
    print("COLLECTOR ",photographed.size()," shots; ",heard_from.size()," conversations; posted=",posted," included=",included)
    verify(photographed.size()==5,"the camera remains usable on all five days")
    if host.campaign.journey.state.has("sharing_week"):
        verify(direct_reply and heard_from.is_empty(),"the posted reply names no witnesses from the old route")
    else:
        verify(heard_from.size()==5,"all five residents can be reviewed")
    verify(posted and included,"a picture from play returns during the credits")
