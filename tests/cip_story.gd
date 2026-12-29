extends "res://tests/dialogue_return_matrix.gd"
## Branch fixtures do not count as continuous playthroughs.
const Detours=preload("res://scripts/campaign/round_conversations.gd")
func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    en_locale="en" if english else "zh"
    root.size=Vector2i(1280,720) if english else Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/round_stories/world.json"
    host.preferences.path="user://qa/round_stories/preferences.json"
    host.preferences.values.language=en_locale
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path="user://qa/round_stories/campaign.json"

    for token:String in Detours.CHATS:
        var id:=token.get_slice(":",0)
        var n:=int(token.get_slice(":",1))
        var event:Dictionary=journey.event(id)
        await start_route(id,n,int(event.day))
        var s:Dictionary=journey.state
        if id=="maya_private":
            s.flags.maya_letter_permission=true
            s.flags.maya_letter_read=true
            s.events.maya_truth.step=3
            s.events.maya_truth.done=true
        if id=="performance":
            verify(not journey.submit(token,{"heard":true},"lookout").is_empty() and journey.token()==token,"Rae must have promised the recording")
            s.events.rae.step=journey.event("rae").steps.size()
            s.events.rae.done=true
            s.evidence.merge(journey.event("rae").steps[2].gives)
            s.events.rae.choices["2"]={"stayed_to_talk":true}
        if id=="cover_letter":s.events.portfolio.choices["0"]={"stayed_to_talk":true}
        var place:String=event.steps[n].place
        if place=="lookout":
            s.minute=1050
            host.core.state.minute=1050
        if not verify(journey.save() and journey.token()==token,"available now "+token):break
        if place!="post_office":await visit(place)
        await wait_ready()
        await launch(false,-1)
        var panel=node("CampaignConversation")
        if not verify(panel!=null and node("AskResident")!=null,"first visit "+token):break
        var button:Button=node("AskResident")
        for k in 45:
            if button.visible:break
            await key(KEY_PAGEDOWN)
            await settle(.11)
        if not verify(button.visible,"question offered "+token):break
        var box:=button.get_global_rect()
        verify(box.position.x>=0 and not box.intersects(node("AdvanceDialogue").get_global_rect()),"question fits "+token)
        await shot("topic-"+id+"-"+en_locale)
        var requested:bool="--qa-ask-residents" in OS.get_cmdline_user_args()
        if requested:
            if not await click("AskResident"):break
            await settle(.32)
            var line:String=node("SpokenLine").get_parsed_text()
            var speaker:String=node("Speaker").text
            verify(not line.is_empty() and not button.visible,"reply "+token)
            await shot("reply-"+id+"-"+en_locale)
            await key(KEY_ESCAPE)
            await settle(.4)
            if not verify(journey.load_journey() and not Detours.asked(journey.state,token),"closing does not file "+token):break
            await launch(false,-1)
            if not verify(node("SpokenLine")!=null and node("SpokenLine").get_parsed_text()==line and node("Speaker").text==speaker,"restore optional reply "+token):break
        for k in 35:
            if token!=journey.token() or node("CampaignConversation")==null:break
            await click("AdvanceDialogue")
            await settle(.19)
        await wait_ready()
        verify(token!=journey.token() and Detours.asked(journey.state,token)==requested,"deliver exactly once "+token)
        print("ROUND ",token," ",requested," ",errors.size())
        if not errors.is_empty():break
    print("CIP STORIES ",checks," ",errors)
    await retire_fixture()
    quit(int(not errors.is_empty()))
