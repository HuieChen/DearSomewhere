extends "res://tests/five_day_playthrough.gd"
## Real campaign adapter/UI/save; food is staged here. Physical cooking has its own input suite.
func visible_words(parent:Node)->String:
    var text:=""
    for child in parent.get_children():
        if child is Control and not child.is_visible_in_tree():continue
        if child is Label or child is Button:text+=child.text+"\n"
        elif child is RichTextLabel:text+=child.get_parsed_text()+"\n"
        text+=visible_words(child)
    return text

func run()->void:
    var en:bool="--english" in OS.get_cmdline_user_args()
    root.size=Vector2i(1280,720) if en else Vector2i(1600,900)
    root.content_scale_size=Vector2i(1600,900)
    root.unfocusable=true
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if en else "zh"
    host.core.save_path="user://qa/creative-kitchen/player.json"
    host.campaign.journey.path="user://qa/creative-kitchen/journey.json"
    host.campaign.journey.new_journey()
    host.core.state.location="food_truck"
    host.core.state.minute=780
    host.campaign.journey.state.minute=780
    host._world("food_truck")
    await wait_ready()
    for day in range(1,6):
        host.campaign.journey.state.day=day
        await host._open_food_truck_kitchen(true)
        await settle(.4)
        var view=host.modal
        if not verify(is_instance_valid(view),"production kitchen mounts"):quit(1);return
        var game=view.kitchen
        verify(game.context.campaign_day==day,"production kitchen receives day "+str(day))
        var candidate:Dictionary=game.session.customers[(day-1)%game.session.customers.size()]
        game.session.set_customers([candidate])
        game._start_shift()
        game._ask_guest()
        await settle(.35)
        verify(game.modal.has_node("GuestConversation"),"request appears in the supplied conversation frame")
        var request:String=game.session.current_customer.quote
        verify(visible_words(game.modal).contains(request),"spoken request matches this day's guest")
        if day==1:await shot("creative-request-"+("en" if en else "zh"))
        game._close_modal()
        game.session.dish=[{"id":"carrot","heat":8.0,"cut":true},{"id":"potato","heat":8.0,"cut":true}]
        var meal:Dictionary=game.session.serve()
        if not verify(not meal.is_empty(),"a cooked meal is served"):quit(1);return
        game._pending_serve_result=meal.duplicate(true)
        game._pending_serve_letter=game._record_feedback(meal)
        game._show_serve_feedback()
        await settle(.25)
        var feedback:String=visible_words(game.modal)
        verify(feedback.contains(meal.feedback),"the actual meal response is visible")
        verify(not RegEx.create_from_string("¥|%|收入|分成|餐费|小费|[0-9]+ 分|Revenue|Cook's share|Payment").search(feedback),"no price, score or recipe percentage on feedback")
        if day==1:await shot("creative-feedback-"+("en" if en else "zh"))
        game._settle()
        await settle(.2)
        verify(not RegEx.create_from_string("¥|收入|分成|餐费|小费|Revenue|Cook's share|Payment").search(visible_words(game.modal)),"closing has no financial tally")
        verify(not view.result.has("revenue") and view.result.served==1,"the adapter receives one meal without money")
        game._request_exit()
        await settle(.35)
        verify(not is_instance_valid(host.modal),"the same street returns on day "+str(day))
    print("CREATIVE_KITCHEN ","en" if en else "zh"," checks=",checks," failures=",errors.size()," ",errors)
    if errors.is_empty():host._close_window_after_save()
    else:quit(1)
