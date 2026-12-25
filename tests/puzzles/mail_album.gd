extends "res://tests/puzzles/folio_route.gd"
## Capture the live paper, the player's action and the in-world response separately.
const BEFORE_INPUT:=[
    "DrawOutLetter","SequenceAction","MusicCardFold","DayFiveMusicCardFold",
    "PackRotate","SheetAction_0","CampaignFinish","PickupBag","MapEnvelope2","DeliveryContinue",
    "BoneHandoffContinue","BuyBones","ReturnDisposition_signed_return","ConfirmRadioStation",
    "AtticFinishSheet","ReadEnclosedLetter","LastPhotoOfferContinue","GiveBone","StashAtTree",
    "TicketBack","PresentEnvelope","OfferToResident",
]
const AFTER_INPUT:=[
    "PageNext","MusicCardFold","DayFiveMusicCardFold","SequenceAction",
    "ListenToggle","PackRotate","SheetAction_0","PeelStub","Register_2","Boundary_3","Door_2",
    "EchoHole0","EchoHole3","ChooseEnclosure","LedgerMatch2","ReturnDisposition_signed_return",
    "SequenceTarget","Choice_a","Choice_wb17","TurnAddressTicket","Cutout_leaf",
]
const DIALOGUES:=[
    "blank:1","old_quarrel:1","maya_truth:1","solmere:1","solmere:2","solmere:3","solmere:4",
    "theo:3","radio:3","blank:2","music_home:2","maya_fracture:1","maya_truth:0","offer:1",
    "food_application:1","war_letter:2","visible:2","cici_forward:2","rae:2","xanni:0",
    "dog_gift:4","solmere:5","old_quarrel:7","tarot_damage:2","cat_letter:1","mayor:1",
    "recipe:0","recipe:3",
]

var active_id := ""
var counters := {}
var stash_steps := -1

func run()->void:
    # The base campaign's insert hook is empty. Route --qa-v5 through the
    # actual folio inputs and require all three findings in this same save.
    await run_campaign()

func record(tag:String,once:=false)->void:
    var slug:=active_id.replace(":","-")+"_"+tag
    var n:=int(counters.get(slug,0))
    if once and n>0:return
    counters[slug]=n+1
    await shot("p_"+slug+("_"+str(n) if n>0 else ""))

func open_current()->bool:
    active_id=host.campaign.journey.token()
    print("ALBUM_VISIT ",active_id)
    var ok:=await super.open_current()
    if ok and host.campaign.journey.token()==active_id:
        await record("start",true)
    return ok

func click(id:String)->bool:
    if id.begins_with("AtticObject_"):
        active_id="night:"+str(host.campaign.journey.state.day)
        await record("room-"+id.get_slice("_",1))
    if active_id!="" and (id in BEFORE_INPUT or id.begins_with("Choice_")):
        await record(id)
    var ok:=await super.click(id)
    if ok and id=="DayFiveMusicCardFold":
        await settle(.5)
        await record("first-beat")
    if ok and id=="ListenToggle":
        await settle(.8)
        await record("playing")
    if ok and id.begins_with("AtticObject_"):
        await settle(.32)
        await record("object-"+id.get_slice("_",1))
    if ok and (id in AFTER_INPUT or id.begins_with("CardSlot_")):
        await record("after-"+id)
    return ok

func solve_address()->void:
    if node("SealedAddressWork")!=null:
        await record("unread")
        await super.solve_address()
        await record("revealed")
    else:await super.solve_address()

func inspect_detail()->void:
    await record("source")
    await super.inspect_detail()
    await record("seen")

func key(code:Key)->void:
    if code==KEY_SPACE and node("AdvanceDialogue")!=null and active_id!="":
        if active_id.begins_with("anonymous:") or active_id in DIALOGUES:
            await record("dialogue")
        elif not counters.has(active_id.replace(":","-")+"_line"):
            await record("line",true)
    await super.key(code)

func solve_food_stash(drag_all:=false,from_move:=0)->bool:
    stash_steps=from_move
    await record("stash")
    var ok:=await super.solve_food_stash(drag_all,from_move)
    stash_steps=-1
    await record("recovered")
    return ok

func slide_on_desk(from:Vector2,to:Vector2)->void:
    await super.slide_on_desk(from,to)
    if stash_steps>=0:
        stash_steps+=1
        await record("slide-%02d"%stash_steps)
    elif active_id in ["returned_mayor:0","rae:0","grandmother:2","old_quarrel:5","cover_letter:1","blank:0","cat_letter:3","war_letter:1"]:
        await record("touch")

func operate(journey,current:Dictionary,token:String,language:String,quarrel_choice:String)->void:
    active_id=token
    if token in ["old_quarrel:2","maya_truth:2","dog_gift:1","last_letter:2","returned_mayor:2","somewhere:0"]:
        var backup:=evidence+"before-"+token.replace(":","-")+".json"
        verify(DirAccess.copy_absolute(journey.path,backup)==OK,"save before an alternate choice "+token)
    await super.operate(journey,current,token,language,quarrel_choice)
    if current.kind=="write" and "--qa-watch-opening" not in OS.get_cmdline_user_args():observe_end()
    if current.kind!="talk" or is_instance_valid(node("DeliveryContinue")):
        await record("done")

func extract_sheet()->void:
    await record("pocket")
    await super.extract_sheet()
    await record("extracted")

func unwind_cord(seal:Control)->void:
    await super.unwind_cord(seal)
    await settle(.65)
    await record("unbound")
