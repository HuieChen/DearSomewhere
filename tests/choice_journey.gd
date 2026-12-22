extends "res://tests/dialogue_journey_normal.gd"
## Alternate real-time route. No checkpoint writes or progress overrides.
const DECISIONS:={"returned_mayor:2":["mayor_reply","ask"],"cat_letter:2":["cat_open","outside"],
    "maya_truth:2":["maya_response","acknowledge"],"old_quarrel:2":["quarrel_route","contact"],
    "dog_gift:1":["dog_photo","desk"],"last_letter:2":["last_letter_place","attic"],
    "performance:0":["last_photo_choice","later"]}
const REPLIES:={"cat_letter:5":["玩具","toy"],"maya_private:0":["Anne","Anne"],
    "old_quarrel:3":["给她吧","give it to her"],"old_quarrel:7":["和好了","made up"],
    "dog_gift:0":["报名","sign up"],"dog_gift:4":["院子里这张","garden photo"]}

func run()->void:
    var args:=OS.get_cmdline_user_args()
    for flag:String in ["--qa-star-signup","--qa-quarrel=contact","--qa-revise-letter"]:
        if flag not in args:
            push_error("Missing alternate route option "+flag)
            quit(1)
            return
    ask_every_question=false
    stops.append_array(["old_quarrel:3","maya_private:0","dog_gift:4"])
    await super.run()

func before_extract()->bool:
    return host.campaign.journey.token()=="cat_letter:2"

func click(id:String)->bool:
    if id=="Choice_keep" and node("LastPhotoInvitation")!=null:
        return await super.click("Choice_later")
    return await super.click(id)

func operate(journey,current:Dictionary,token:String,language:String,quarrel_choice:String)->void:
    if REPLIES.has(token) and node("CampaignConversation")!=null:
        var pages:Dictionary=host.modal.get_node("DialogueSkim").pages
        for locale:String in ["zh","en"]:
            var lines:=PackedStringArray()
            for part:Dictionary in pages[locale]:lines.append(part.text)
            verify(REPLIES[token][int(locale=="en")] in " ".join(lines),"reply belongs to the actual decision "+token+" "+locale)
    match token:
        "cat_letter:2":await click("DeliverSealed")
        "maya_truth:2":await click("Choice_acknowledge")
        "cover_letter:1":
            await click("CampaignFinish")
            verify(journey.state.flags.get("cover_edits",null)==[],"leave the cover letter intact")
        "last_letter:2":await click("Choice_attic")
        _:await super.operate(journey,current,token,language,quarrel_choice)

func play_one_visit(language:String,quarrel_choice:String,check_map:bool,toured:Array[int])->bool:
    var j=host.campaign.journey
    var token:String=j.token()
    if not await super.play_one_visit(language,quarrel_choice,check_map,toured):return false
    if DECISIONS.has(token) and j.token()!=token:
        var choice:Array=DECISIONS[token]
        var readback=load("res://scripts/campaign/five_day_state.gd").new()
        readback.path=j.path
        if not verify(readback.load_journey() and readback.state.flags.get(choice[0])==choice[1],"choice read back "+token):return false
        checkpoint("decided",{"at":token,"decision":choice[1]})
    return true

func check_inserts()->void:
    super.check_inserts()
    for choice:Array in DECISIONS.values():
        verify(host.campaign.journey.state.flags.get(choice[0])==choice[1],"still remembered at ending "+str(choice[0]))
