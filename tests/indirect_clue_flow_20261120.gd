extends SceneTree

var checks:=0
var failures:Array[String]=[]
var output:=""

func _initialize()->void:
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):output=arg.trim_prefix("--qa-out=")
    run.call_deferred()

func check(value:bool,label:String)->void:
    checks+=1
    if not value:failures.append(label);push_error(label)

func run()->void:
    root.unfocusable=true;root.size=Vector2i(1600,900)
    var host=load("res://scripts/rebuild/final_playable.gd").new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
    # Keep this acceptance probe locale deterministic even when a prior playtest
    # left an English preference in the shared user profile.
    host.preferences.values.language="zh"
    host.preferences.values.text_speed="instant"
    host.campaign.journey.path="user://qa/indirect-clue-flow/five-days.json"
    check(host.campaign.journey.new_journey(),"journey created")
    host.campaign.journey.state.intro_seen=true
    host._post_office_room()
    await create_timer(.1).timeout
    check(host.find_child("TutorialCard",true,false)==null,"no tutorial prose overlays the scene")
    host.campaign.journey.state.events.grandmother.step=1
    host.campaign.journey.state.events.grandmother.collected=true
    host.campaign.satchel()
    await process_frame
    var satchel:Control=host.get_node_or_null("CampaignSatchel")
    check(satchel!=null,"satchel opens")
    var joined:=""
    if satchel!=null:
        for label:Label in satchel.find_children("*","Label",true,false):joined+=label.text+"\n"
        for body:RichTextLabel in satchel.find_children("*","RichTextLabel",true,false):joined+=body.text+"\n"
    var bag_note:=satchel.find_child("BagItemDescription",true,false) as Label
    check(bag_note!=null and bag_note.text.is_empty(),"the envelope preview does not name the next resident")
    var first_title:=satchel.find_child("BagItemTitle",true,false) as Label
    check(first_title!=null and first_title.text=="Anne","the player sees the name visible on the first envelope")
    for locale:String in ["zh","en"]:
        host.preferences.values.language=locale
        var forward_title:String=host._bag_mail_label("war_letter",host.campaign.journey.event("war_letter"))
        check(forward_title==("Please forward" if locale=="en" else "旧址转交") and not forward_title.contains("Arthur"),"the forwarding label preserves the mystery in "+locale)
        check(not host._bag_mail_label("cat_letter",host.campaign.journey.event("cat_letter")).is_empty(),"the unnamed envelope has a physical item name in "+locale)
    host.preferences.values.language="zh"
    check(not joined.contains("这不是答案"),"satchel avoids meta instruction")
    check(not joined.contains("外婆留给 Anne 的信"),"satchel hides event title")
    check(not joined.contains("信封正反面"),"satchel hides step title")
    check(not joined.contains("邮局工作桌"),"satchel hides target location")
    host.campaign.journey.state.events.grandmother.step=1
    host.campaign.satchel()
    var inspection_bag: Control = host.modal
    var inspection_copy := inspection_bag.find_child("BagItemDescription",true,false) as Label
    check(is_instance_valid(inspection_copy) and inspection_copy.text.is_empty(),"the envelope preview leaves discovery to the object")
    var preview:=host._bag_slots[host._bag_selected_index] as Button
    check(is_instance_valid(preview) and not preview.disabled,"the selected envelope can be picked up")
    if is_instance_valid(preview):
        preview.pressed.emit()
        await process_frame
        check(host.modal!=inspection_bag and host.modal!=null,"picking up the envelope opens the current mail task")
    host._dismiss_modal(true)
    host.campaign.show_mail_records()
    await process_frame
    var journal:Control=host.get_node_or_null("MailRecords")
    check(journal!=null,"journal opens")
    if journal!=null:
        var journal_text:=""
        for label:Label in journal.find_children("*","Label",true,false):journal_text+=label.text+"\n"
        for body:RichTextLabel in journal.find_children("*","RichTextLabel",true,false):journal_text+=body.text+"\n"
        check(not journal_text.contains("邮局工作桌"),"journal does not leak destination")
    host._close()
    var desk_class=load("res://scripts/campaign/inspection_desk.gd")
    var records:Dictionary=load("res://data/campaign/inspection_pages.json").data
    for locale:String in ["zh","en"]:
        host.preferences.set_value("language",locale)
        var desk=desk_class.new()
        root.add_child(desk)
        desk.configure(records["food_application:0"].pages[0],false,locale=="en")
        check(not desk.found and desk.find_child("ObservationNote",true,false)==null,"no initial inspection instructions "+locale)
        desk._observe_at(Vector2(6,6))
        check(not desk.found,"one miss stays quiet "+locale)
        desk._observe_at(Vector2(6,6))
        check(not desk.found and desk.dock.accessibility_description==desk.tool_directions,"repeated misses leave the paper and directions alone "+locale)
        if desk.trace==null or desk.trace.ready_to_read:
            desk._observe_at(desk.mark.get_center())
            check(desk.found and desk.dock.accessibility_description.ends_with(desk.finding),"successful look records the observation "+locale)
        desk.queue_free()
    host.sound.shutdown()
    host.queue_free();await process_frame
    DirAccess.make_dir_recursive_absolute(output)
    var file:=FileAccess.open(output+"/receipt.json",FileAccess.WRITE)
    file.store_string(JSON.stringify({"checks":checks,"failures":failures},"\t"));file.close()
    quit(0 if failures.is_empty() else 1)

