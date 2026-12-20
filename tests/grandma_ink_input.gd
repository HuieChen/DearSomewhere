extends "res://tests/authorised_envelope_input.gd"
## Day five. The first reading, the satchel and the loft use the same three leaves.
const Ink=preload("res://scripts/campaign/letter_ink.gd")
var stock_size:=Vector2.ZERO
var language:="zh"
var pages_to_check:Array=[]

func inspect_pages(place:String)->void:
    var initial:=place=="counter"
    var title:="CampaignDocument" if initial else "KeptLetterDocument"
    for index in range(3):
        await settle(.35)
        var doc:=node(title) as RichTextLabel
        var label:="%s-%s-%d"%[language,place,index]
        if not verify(is_instance_valid(doc),"has a sheet "+label):return
        var leaf:=doc.get_parent() as Control
        var size_px:=doc.get_theme_font_size("normal_font_size")
        if stock_size==Vector2.ZERO:stock_size=leaf.size
        print("GRANDMA_PAGE ",label," sheet=",leaf.get_global_rect()," type=",size_px," ink=",doc.get_content_height()," available=",doc.size.y)
        verify(doc.get_parsed_text()==pages_to_check[index],"every word is preserved "+label)
        verify(doc.get_theme_font("normal_font")==Ink.Hand.font_for("外婆",language=="en"),"her own handwriting "+label)
        verify(size_px==26 and doc.get_theme_constant("outline_size")==1,"consistent pen size "+label)
        verify(doc.get_content_height()<=doc.size.y+1,"no clipping at the signature "+label)
        verify(leaf.size.distance_to(stock_size)<1.0 and absf(leaf.size.y-812)<1.0,"same actual paper "+label)
        verify(Rect2(0,0,1600,900).encloses(leaf.get_global_rect()),"sheet fits "+label)
        await shot(label)
        if index==2:break
        if initial:
            if not await click("PageNext"):return
        else:await key(KEY_RIGHT)
    if initial:
        if not await click("PagePrevious"):return
    else:await key(KEY_LEFT)
    await settle(.4)
    var previous:=node(title) as RichTextLabel
    verify(previous!=null and previous.get_parsed_text()==pages_to_check[1],"turn back a page from "+place)
    # Use the same spot for two deliberate quarter-second clicks. Don't
    # wait on animation state or take a screenshot between the presses.
    var back:=node("PagePrevious" if initial else "KeptLetterPrevious")
    var forward:=node("PageNext" if initial else "KeptLetterNext")
    if verify(is_instance_valid(back) and is_instance_valid(forward),"both paper arrows "+place):
        await click_at(back.get_global_rect().get_center())
        await settle(.2)
        var target:=forward.get_global_rect().get_center()
        for i in [1,2]:
            await click_at(target)
            var active:=node(title) as RichTextLabel
            verify(active!=null and active.get_parsed_text()==pages_to_check[i],"one sheet per quick click "+place+" "+str(i))
        await settle(.2)
        await shot(language+"-"+place+"-quick")
    await key(KEY_ESCAPE)
    await wait_ready()

func kept(place:String)->void:
    var pull=node("DrawOutLetter")
    if not verify(pull!=null and not pull.opened,"stored letter begins closed in "+place):return
    for i in 2:
        await click_at(pull.get_global_transform()*pull.grip())
        await settle(.4)
    await inspect_pages(place)

func handle_letter()->void:
    var j=host.campaign.journey
    var event:Dictionary=j.event("last_letter")
    var step:Dictionary=event.steps[1]
    pages_to_check=step.pages_en if language=="en" else step.pages
    if not verify(pages_to_check.size()==3 and event.day==5,"the three original leaves on day five"):return
    j.state.day=5
    j.state.intro_seen=true
    j.state.briefings={"5":true}
    j.state.selected="last_letter"
    for id in event.get("after",[]):j.state.events[id].done=true
    j.state.events.last_letter.collected=true
    j.state.events.last_letter.step=1
    if not await travel(step.place):return
    host.campaign.open_current()
    await settle(.45)
    var pull=node("DrawOutLetter")
    if not verify(pull!=null,"the actual last envelope"):return
    pull.grab_focus()
    await key(KEY_ENTER)
    await settle(.35)
    if not verify(pull.opened,"lift the flap"):return
    await key(KEY_ENTER)
    await settle(.45)
    await inspect_pages("counter")
    if not verify(not is_instance_valid(host.modal),"close the first reading"):return
    j.state.events.grandmother.done=true
    j.state.events.last_letter.done=true
    j.state.evidence.notebook="kept"
    j.state.evidence.attic_key="kept"
    j.state.flags.last_letter_place="bag"
    j.state.selected="cat_letter"
    j.remember("cat_letter","answer",{"seen":[0],"page":0})
    host.campaign._build_loft()
    await settle(.35)
    var original:Dictionary=j.state.duplicate(true)
    await key(KEY_B)
    await settle(.4)
    if not await take_from_bag("BagKept_last_letter"):return
    await kept("bag")
    verify(j.state==original and node("CampaignSatchel")!=null,"return to the bag without a delivery")
    await key(KEY_ESCAPE)
    await wait_ready()
    j.state.flags.last_letter_place="attic"
    host.campaign._build_loft()
    await settle(.45)
    original=j.state.duplicate(true)
    if not await click("AtticKeptLetter"):return
    await kept("loft")
    verify(j.state==original and host.view=="postal_loft","put back on the same desk without a delivery")

func run()->void:
    root.unfocusable=true
    if "--qa-language=en" in OS.get_cmdline_user_args():language="en"
    root.size=Vector2i(960,540) if language=="en" else Vector2i(1280,720)
    if "--ink-other-size" in OS.get_cmdline_user_args():
        root.size=Vector2i(1280,720) if language=="en" else Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    var dir:="user://qa/grandma-ink/%s/"%Time.get_ticks_usec()
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.preferences.path=dir+"settings.json"
    host.preferences.set_value("language",language)
    host.core.save_path=dir+"legacy.json"
    host.core.new_game()
    host.campaign.journey.path=dir+"campaign.json"
    host.campaign.journey.new_journey()
    host._post_office_room(0)
    await handle_letter()
    print("GRANDMA_INK checks=",checks," failures=",errors.size())
    host.sound.shutdown()
    var deadline:=Time.get_ticks_msec()+2000
    while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline:await process_frame
    host.queue_free()
    for frame in 8:await process_frame
    quit(0 if errors.is_empty() else 1)
