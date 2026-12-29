extends "res://tests/choice_branches.gd"
const Team=preload("res://scripts/campaign/sandwich_team.gd")

func run()->void:
    var sample:=Team.new()
    for ed in 8:
        sample.set_edition(ed)
        var digits:=[]
        for i in 36:digits.append(sample.solution(i))
        verify(sample.reason(digits)=="" and sample.fixed.size()==4,"valid reflected edition "+str(ed))
        for cage in sample.cages:verify(not sample.combinations(cage).is_empty(),"nonempty sum hint")
    sample.free()
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    english="--english" in OS.get_cmdline_user_args()
    en_locale="en" if english else "zh"
    root.size=Vector2i(1280,720) if english else Vector2i(1920,1080)
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/cip/team-world.json"
    host.preferences.path="user://qa/cip/team-prefs.json"
    host.preferences.values.language=en_locale
    host.preferences.values.text_speed="instant"
    journey=host.campaign.journey
    journey.path="user://qa/cip/team.json"
    await start_route("food_application",2,2)
    verify(not Team.eligible(host),"does not interrupt the food request")
    journey.state.events.food_application.step=journey.event("food_application").steps.size()
    journey.state.events.food_application.done=true
    journey.state.selected="theo"
    journey.state.chess_corner={"resident/gomoku":{"moves":[4,23]}}
    verify(journey.save(),"save before visit")
    host._post_office_room(1)
    await settle(.65)
    verify(node("TeamVisit")==null,"no post-office popup")
    await visit("community_center")
    var token:String=journey.token()
    for id in ["NanxingWorld","Resident_community","Resident_Siri"]:
        var resident:=node(id)
        verify(not is_instance_valid(resident) or not resident.is_visible_in_tree(),"No duplicate "+id)
    await shot("visit-"+en_locale)
    if await click("TeamVisit"):
        await settle(.7)
        await shot("greeting-"+en_locale)
        verify(node("TeamConversation")!=null and node("InvitationLetter")==null,"dialogue first")
        for _line in 3:
            await key(KEY_SPACE)
            await settle(.18)
        await shot("siri-"+en_locale)
        await answer_option("open")
        await settle(.4)
        verify(node("InvitationLetter")!=null and node("SpokenLine")==null,"paper invitation, no dialogue")
        await shot("invite-"+en_locale)
        if await click("TeamAccept"):
            await settle(.3)
            var team=node("SandwichTeam")
            if verify(team!=null and node("Square6")!=null,"printed challenge"):
                await click("TeamInvitation")
                verify(node("InvitationLetter")!=null,"can read again")
                await click("TeamAccept")
                await click("Square6")
                await key(KEY_6)
                verify(team.sheet.values[6]==1,"given protected")
                await click("Square0")
                await click("Pencil")
                await click("Digit2")
                await key(KEY_3)
                verify(int(team.sheet.marks[0])==6 and team.sheet.values[0]==0,"candidate marks")
                await click("Pencil")
                await click("Digit1")
                await click("CheckGrid")
                verify(team.reason(team.sheet.values)=="column","reject conflicting column")
                await click("StepBack")
                await click("Hint")
                await shot("sudoku-"+en_locale)
                await key(KEY_ESCAPE)
                await settle(.5)
                verify(journey.load_journey() and journey.token()==token,"return to primary mail")
                host._bag("team_invitation",false,true)
                await settle(.42)
                await click("BagTeamInvitation")
                verify(node("PutInvitationBack")!=null and node("TeamAccept")==null,"bag is for reading only")
                await click("PutInvitationBack")
                await settle(.6)
                await key(KEY_ESCAPE)
                await settle(.4)
                await click("TeamVisit")
                await answer_option("open")
                await settle(.3)
                team=node("SandwichTeam")
                if verify(team!=null,"resume team"):
                    verify(int(team.sheet.marks[0])==6,"restored marks")
                    await click("ResetGrid")
                    verify(int(team.sheet.marks[0])==6,"reset needs confirmation")
                    await click("ResetGrid")
                    verify(int(team.sheet.marks[0])==0,"reset")
                    await key(KEY_3)
                    await click("Erase")
                    verify(team.sheet.values[0]==0,"erase")
                    for i in 36:
                        if team.fixed.has(i):continue
                        await click("Square"+str(i))
                        await key(KEY_1+int(Team.Puzzle.data.solution[i/6][i%6])-1)
                    verify(team.reason(team.sheet.values)=="","all 32 answers via clicks and keys")
                    await shot("solved-"+en_locale)
                    await click("CheckGrid")
                    for phase:String in ["sign","fold","seal","send"]:
                        if not verify(team.sheet.stage==phase,"entry stage "+phase):break
                        await click("TeamAccept")
                    verify(journey.load_journey() and journey.state.sandwich_team.stage=="posted" and journey.token()==token,"single posted entry, no main progress")
                    if errors.is_empty():
                        await click("TeamDone")
                        await settle(.45)
                        await visit("chess_stall")
                        await click("YolkAtStall")
                        await answer_option("stones")
                        await settle(.3)
                        var board=node("PlayingBoard")
                        if verify(board!=null,"independent opponent"):
                            board.picked.emit(112)
                            await settle(1.8)
                            await shot("gomoku-"+en_locale)
                            verify(journey.load_journey(),"read saved matches")
                            var games:Dictionary=journey.state.chess_corner
                            verify(games.get("yolk/gomoku",{}).get("moves",[]).size()==2 and games["resident/gomoku"].moves.size()==2 and games["resident/gomoku"].moves[0]==4,"independent legal AI turn")
    print("CIP TEAM ",checks," checks ",errors)
    await retire_fixture()
    quit(0 if errors.is_empty() else 1)

func answer_option(id:String)->bool:
    for wait in 135:
        if is_instance_valid(host.modal):break
        await process_frame
    await settle(.47)
    for pass_index in 20:
        if is_instance_valid(node("Choice_"+id)):return await click("Choice_"+id)
        if is_instance_valid(node("ChoicePageNext")):
            await click("ChoicePageNext")
            continue
        if not is_instance_valid(node("AdvanceDialogue")):break
        await key(KEY_SPACE)
        await settle(.11)
    return verify(false,"Reach choice "+id)
