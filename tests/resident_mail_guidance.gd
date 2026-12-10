extends "res://tests/five_day_playthrough.gd"

const Paper=preload("res://scripts/campaign/campaign_paper.gd")
var en:=false

func stage_event(id:String,step:int)->void:
    host._close()
    var j=host.campaign.journey
    j.state.selected=id
    j.state.day=j.event(id).day
    for predecessor:String in j.event(id).get("after",[]):j.state.events[predecessor].done=true
    j.state.events[id].collected=true
    j.state.events[id].done=false
    j.state.events[id].step=step
    if not j.state.has("briefings"):j.state.briefings={}
    j.state.briefings[str(j.state.day)]=true
    host.core.state.minute=738
    j.state.minute=738

func paper_at(id:String,step:int)->Control:
    stage_event(id,step)
    var paper:=Paper.new()
    host.modal=paper
    host.add_child(paper)
    paper.size=Vector2(1600,900)
    paper.configure(host.campaign,host.campaign.journey.current_step())
    return paper

func run()->void:
    en="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if en else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.values.language="en" if en else "zh"
    var j=host.campaign.journey
    var folder:="user://qa/resident-guidance-%d/"%Time.get_ticks_usec()
    host.core.save_path=folder+"world.json"
    j.path=folder+"campaign.json"
    j.new_journey()
    j.state.intro_seen=true
    host._post_office_room(1)
    await settle()
    for station:Array in [["offer",0],["cat_letter",0],["war_letter",0],["old_quarrel",0],["music_home",1]]:
        var form=paper_at(station[0],station[1])
        await settle()
        var action:Button=form.finish_button
        verify(action.get_theme_stylebox("normal") is StyleBoxTexture and action.get_theme_stylebox("disabled") is StyleBoxTexture,"day %s inspect action has paper in both states"%j.state.day)
        print("INSPECTION ",j.state.day," ",j.token()," paper states verified")
    var stub=paper_at("mayor",2)
    stub.answer.seen=[0]
    stub.answer.page=1
    stub._build()
    await settle()
    var print_art:=node("ForepawSignature")
    var hit:=node("InspectMark")
    if verify(print_art!=null and hit!=null,"the paw is printed on the duty stub"):
        verify(hit.get_global_rect().has_point(print_art.get_global_rect().get_center()),"the loupe reads the printed paw")
        await shot("nanxing-stub")
    var pack=paper_at("portfolio",1)
    await settle()
    verify(node("PackingHint")!=null and pack.finish_button.disabled,"packing begins with a visible direction")
    await shot("xiaoliu-packing")
    var slim:bool=pack.step.columns==5
    var cells:Dictionary={"cv":Vector2(0,0),"portfolio":Vector2(2,0),"attachments":Vector2(0,3) if slim else Vector2(5,0),"process_template":Vector2(2,3) if slim else Vector2(0,3),"contact_slip":Vector2(4,3) if slim else Vector2(2,3)}
    for id:String in cells:
        await click("Pack_"+id)
        if id=="attachments" and slim:await click("PackRotate")
        var board:=node("PackingBox")
        var cell_center:Vector2=(cells[id]+Vector2(.5,.5))*pack.cell_size
        await click_at(board.get_global_transform()*cell_center)
    verify(not pack.finish_button.disabled,"placing all five materials enables the finish action")
    host._close()
    host.core.state.location="community_center"
    host._world("market")
    await settle(.4)
    for day in range(1,6):
        j.state.day=day
        j.state.minute=738
        host.campaign.refresh_street_residents()
        var actor:Control=host.resident_portrait("BEETMAN","BEETMAN")
        if not verify(is_instance_valid(actor),"day %d market portrait exists"%day):continue
        var x:float=actor.position.x+actor.size.x*.5
        host.walker.foot.x=x+90
        await settle(.35)
        host._supplied_conversation("BEETMAN")
        await settle()
        var point:Vector2=actor.get_global_transform_with_canvas()*(actor.size*Vector2(.72,.14))
        var cue:=node("TalkPrompt")
        if not verify(is_instance_valid(cue),"day %d opens the market resident's talk prompt"%day):
            host._close()
            continue
        var tip:=cue.get_global_transform_with_canvas()*Vector2(0,cue.size.y)
        verify(tip.distance_to(point)<20,"day %d market speech follows the portrait"%day)
        if day==1:await shot("market-speech")
        host._close()
    stage_event("offer",1)
    host.core.state.location="residential"
    host._world("residential")
    await settle(.55)
    verify(node("ResidentActionCaption")==null and node("XiaoliuConversation")!=null,"only a speech bubble appears above Xiaoliu")
    verify(node("CampaignInteract").accessibility_name==("Show the flyer" if en else "出示广告单"),"the delivery action remains available to assistive input")
    await shot("xiaoliu-at-home")
    host.campaign.open_current()
    await settle(.3)
    if await click("PresentEnvelope"):
        var destination:=node("OfferToResident")
        var zhou:Control=host.resident_portrait("周晓六")
        verify(is_instance_valid(destination) and is_instance_valid(zhou) and zhou.get_global_rect().has_point(destination.get_global_rect().get_center()),"the flyer goes to Xiaoliu's hands")
        await shot("xiaoliu-handoff")
        await click("OfferToResident")
        verify(node("ReadDialogue")!=null,"Xiaoliu answers the physical handoff")
    var draft=paper_at("cover_letter",1)
    await settle()
    verify(draft.area.find_child("Sentence_0",true,false)!=null,"day five opens Xiaoliu's manuscript")
    node("Sentence_0").grab_focus()
    await key(KEY_ENTER)
    verify(0 in draft.answer.get("strikes",[]),"Xiaoliu's draft accepts a revision")
    await key(KEY_ENTER)
    verify(0 not in draft.answer.get("strikes",[]),"the player can restore the line")
    await shot("xiaoliu-revision")
    print("RESIDENT_GUIDANCE ",checks," checks / ",errors.size()," failures")
    quit(0 if errors.is_empty() else 1)
