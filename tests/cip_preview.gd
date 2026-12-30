extends "res://tests/choice_branches.gd"
## Direct play for reviewers. Each launch starts a fresh checkpoint in a private profile.
const Cards=preload("res://scripts/chess_corner/square_table.gd")

func run()->void:
    var args:=OS.get_cmdline_user_args()
    var check:="--check-preview" in args
    DirAccess.make_dir_recursive_absolute(evidence)
    if not FileAccess.file_exists(OS.get_environment("APPDATA").path_join("cip-preview.flag")) and not (check and OS.get_user_data_dir().replace("\\","/").contains("/isolated/APPDATA/")):
        push_error("Use the isolated scene launcher.")
        quit(2)
        return
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.unfocusable=check
    english="--english" in args
    en_locale="en" if english else "zh"
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://preview-world.json"
    host.preferences.path="user://preview-prefs.json"
    host.preferences.values.language=en_locale
    journey=host.campaign.journey
    journey.path="user://preview.json"
    for mode in ["team","ink","cards","wood","photo","loft","pen","forward","postmark","scraps"]:
        if (not check or args.has("--focus")) and not args.has("--"+mode):continue
        match mode:
            "forward","postmark","scraps":
                var task:String={"forward":"cici_forward","postmark":"old_quarrel","scraps":"rae"}[mode]
                await start_route(task,0,3 if mode=="forward" else 4)
                host.campaign.open_current()
                await settle(.48)
                if mode=="forward" and node("EvidenceFolio")!=null:
                    if check:await shot("routes-"+en_locale)
                    if not await click("CloseFolio"):return
                    await settle(.28)
                var target:=node("EvidenceDesk" if mode=="postmark" else "SealedAddressWork")
                if not verify(is_instance_valid(target),"open "+task+" from the inspection table"):
                    quit(1)
                    return
                if check:
                    await shot("scene-"+mode+"-"+en_locale)
                    if mode=="forward":
                        var motion:=target.get_global_transform()
                        var grip:=Vector2(37,28)
                        await slide_on_desk(motion*(target.mask_at+grip),motion*(target.ORIGIN+grip))
                        if not verify(target.docked and not target.finished,"rest the label before reading"):
                            quit(1)
                            return
                        await shot("label-open-"+en_locale)
                        # A wrong shift breaks the line without completing it.
                        await click_at(motion*target.strip_centre(1))
                        verify(not target.finished and not target.continuous(),"a wrong band is reversible")
                        var saved:Array=target.rails.duplicate()
                        await key(KEY_ESCAPE)
                        await settle(.45)
                        verify(journey.load_journey(),"shifted label saved")
                        host.campaign.open_current()
                        await settle(.48)
                        target=node("SealedAddressWork")
                        if not verify(target!=null and target.docked and target.rails==saved,"all four openings survive reopening"):
                            quit(1)
                            return
                        target.grab_focus()
                        for i in 4:
                            if i>0:await key(KEY_RIGHT)
                            if target.joint(i)!=0:await key(KEY_UP if target.joint(i)>0 else KEY_DOWN)
                            if target.finished:break
                        verify(target.finished and target.continuous(),"matched the two wave ends with keys")
                        await shot("label-solved-"+en_locale)
                        await settle(1.0)
                        verify(node("EvidenceDesk")!=null,"read the restored forwarding label with the loupe")
            "team":
                await start_route("food_application",2,2)
                journey.state.events.food_application.step=journey.event("food_application").steps.size()
                journey.state.events.food_application.done=true
                journey.state.selected="theo"
                journey.save()
                await visit("community_center")
                await click("TeamVisit")
                if check:await answer_option("open")
                if check:verify(node("TeamAccept")!=null,"invitation")
            "ink":
                await start_route("old_quarrel",2,4)
                await decide("edit","quarrel_route")
                await approach_step()
                await settle(.5)
                verify(node("Sentence_0")!=null,"quarrel")
            "cards":
                await start_route("radio",3,4)
                journey.state.events.radio.done=true
                journey.state.events.radio.step=journey.event("radio").steps.size()
                journey.save()
                await visit("chess_stall")
                Cards.open(host)
                await settle(.6)
                verify(node("Hand0")!=null,"cards")
            "loft":
                await start_route("performance",0,5)
                for id in preload("res://scripts/campaign/grandma_photos.gd").all():
                    if id!="last_photo":journey.state.evidence[id]="preview"
                journey.state.events.maya_truth.step=3
                journey.state.events.maya_truth.done=true
                journey.state.flags.maya_letter_read=true
                journey.state.attic={"1":[0,1],"2":[0,1],"3":[0,1],"4":[0,1]}
                journey.save()
                host.campaign._render_loft()
                await settle(.55)
                await click("SortPrints")
                verify(node("LoftSorting")!=null,"table")
            "pen":
                await start_route("mayor",0,1)
                var intro:=preload("res://scripts/ui/opening_cinematic.gd").new()
                intro.locale=en_locale
                intro.z_index=220
                host.add_child(intro)
                intro.size=Vector2(1600,900)
                intro.modulate.a=1
                intro._closing_title=true
                intro._skip_button.show()
                if check:
                    var pages:Array=intro.EN_LINES if english else intro.ZH_LINES
                    for group:Array in pages:
                        for paragraph:String in group:
                            intro._set_caption(paragraph)
                            verify(intro._copy.get_line_count()<=2 and intro._copy.get_line_count()==intro._copy.get_visible_line_count(),"room on scroll for "+paragraph.left(10))
                    intro._copy.text=""
                var started:=Time.get_ticks_usec()
                intro._write_anne()
                if check:
                    print("ink setup us ",Time.get_ticks_usec()-started)
                    var paper:TextureRect=node("SalutationPaper")
                    var face:=paper.texture as AtlasTexture
                    verify(face.atlas==preload("res://scripts/campaign/ending_flight.gd").BACK and face.region==Rect2(246,158,572,410),"original salutation stock and crop")
                    verify(paper.scale==Vector2.ONE*1.105 and paper.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_COVERED,"salutation framing")
                    await settle(2.2)
                    var ink:Label=intro._anne_ink
                    verify(ink.visible_characters>0 and node("AnneQuill").visible,"animated ink")
                    var groups:=node("AnneLetter").find_children("PenRun*","Control",false,false)
                    verify(groups.size()>1 and node("PenRun0")!=null and int(str(groups.back().name).trim_prefix("PenRun"))>=ink.text.length()-50,"first and final ink runs")
                    if english:
                        for run:Control in groups:
                            var start:=int(str(run.name).trim_prefix("PenRun"))
                            verify(start==0 or ink.text[start] in [" ","\n"],"no cut inside a cursive word")
                    await shot("writing-"+en_locale)
                    await key(KEY_SPACE)
                    var frozen:int=ink.visible_characters
                    await settle(.28)
                    verify(ink.visible_characters==frozen and intro._pen_paused,"space rests")
                    var press:=InputEventMouseButton.new()
                    press.position=root.get_final_transform()*Vector2(390,550)
                    press.global_position=press.position
                    press.button_index=MOUSE_BUTTON_LEFT
                    press.pressed=true
                    Input.parse_input_event(press)
                    await settle(.32)
                    for k in 18:
                        var move:=InputEventMouseMotion.new()
                        move.button_mask=MOUSE_BUTTON_MASK_LEFT
                        move.relative=Vector2(31,1)
                        move.position=press.position+move.relative*(k+1)
                        move.global_position=move.position
                        Input.parse_input_event(move)
                        await process_frame
                    await shot("stroke-"+en_locale)
                    var release:=press.duplicate() as InputEventMouseButton
                    release.pressed=false
                    Input.parse_input_event(release)
                    await settle(.22)
                    verify(ink.visible_characters>frozen and ink.visible_characters<ink.text.length() and intro._pen_paused,"lift the nib to rest")
                    frozen=ink.visible_characters
                    await key(KEY_SPACE)
                    verify(ink.visible_characters>frozen and not intro._pen_paused,"hands-free resumes")
                    await click_at(Vector2(611,520))
                    await settle(.55)
                    verify(ink.visible_characters==ink.text.length() and not intro._skip_requested,"quick read keeps last lines")
                    verify(ink.get_line_count()*(ink.get_line_height()+6)<=ink.size.y,"letter fits on the sheet")
                    var last:=ink.get_character_bounds(ink.text.length()-1)
                    verify(last.has_area() and last.end.y<=ink.size.y+2,"last character visible")
                    var missed:=""
                    var family:=ink.get_theme_font("font")
                    for k in ink.text.length():
                        var letter:=ink.text[k]
                        if letter.strip_edges().is_empty():continue
                        if not family.has_char(ink.text.unicode_at(k)) or not ink.get_character_bounds(k).has_area():missed+=letter
                    verify(missed=="","full script coverage, missing "+missed)
                    print("ink face ",family.get_font_name()," pt ",ink.get_theme_font_size("font_size")," lines ",ink.get_line_count()," last ",last)
                    await shot("paper-"+en_locale)
                    intro._request_skip()
                    await settle(.2)
                    intro.queue_free()
                    continue
                while not intro._skip_requested and is_instance_valid(intro._anne_ink):await process_frame
                intro.queue_free()
            "wood","photo":
                var photo:bool=mode=="photo"
                await start_route("dog_gift" if photo else "solmere",0 if photo else 2,5 if photo else 4)
                host._post_office_room(1)
                await settle(.6)
                await click("ParcelJob")
                verify(node("PackingPuzzle")!=null,mode)
        if not check:return
        if mode in ["loft","photo","cards"]:
            await settle(.42)
            await shot("scene-"+mode+"-"+en_locale)
        await key(KEY_ESCAPE)
        await settle(.35)
    print("PREVIEWS ",checks," ",errors)
    await retire_fixture()
    quit(int(not errors.is_empty()))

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
