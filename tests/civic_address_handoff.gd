extends "res://tests/five_day_playthrough.gd"

func run()->void:
    var lang:="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    root.size=Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language=lang
    var j=host.campaign.journey
    j.path="user://qa/bag-round.json"
    j.new_journey()
    host.core.new_game()
    j.state.events.grandmother.step=1
    j.state.intro_seen=true
    j.state.briefings={"1":true}
    j.save()
    host._post_office_room(0)
    await settle(.55)
    var letter:=node("DeskLetter_mayor")
    if not verify(letter!=null,"physical mayor envelope on the counter"):quit(1);return
    var desk_address:=letter.find_child("CivicAddress",true,false) as Label
    verify(desk_address==null and letter.find_child("EnvelopeDust",true,false)!=null,"the counter holds a dusty envelope with its addressee hidden")
    host.campaign.pick_desk_letter("mayor")
    await settle(.55)
    if not verify(j.state.events.mayor.get("collected",false),"collecting at the counter places that letter in Anne's bag"):quit(1);return
    host._close()
    host._bag("mayor")
    await settle(.3)
    if not verify(is_instance_valid(host.modal) and host.modal.name in ["MailBag","CampaignSatchel"],"Anne opens her bag"):quit(1);return
    var bag_address:=host.modal.find_child("CivicAddress",true,false) as Label
    verify(bag_address==null and host.modal.find_child("EnvelopeDust",true,false)!=null,"uncleaned mail also conceals its addressee inside the bag")
    verify(j.work("mayor").get("answer",{}).get("seen",[]).is_empty(),"collecting the dusty envelope records no observation")
    await shot("bag-address")
    print("BAG_ADDRESS ",lang," checks=",checks," failures=",errors)
    if errors.is_empty():host._close_window_after_save()
    else:quit(1)
