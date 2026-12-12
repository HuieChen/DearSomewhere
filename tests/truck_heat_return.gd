extends "res://tests/truck_supper_rounds.gd"

# Same service route, but wait at the counter after turning off the burner.
# --round=1 returns the cold plate to low heat. --round=2 accepts it cold.
const Requests = preload("res://modules/restaurant/domain/guest_requests.gd")

# This route includes both passive cooling and a second cook. Leave the
# first-order driver's shorter watchdog unchanged for ordinary meals.
func _initialize():
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): out = arg.trim_prefix("--qa-out=")
	if out.is_empty() or not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
		quit(2)
		return
	create_timer(345.0).timeout.connect(func(): printerr("Reheat route timed out"); quit(2))
	run.call_deferred()

func capture_pan(filename: String) -> void:
	if filename == "03-board":
		var cue: String = game.hint_label.text
		report.knife = cue
		check(game.hint_label.visible and ("press down" in cue if english else "向下压" in cue), "show the direction on the actual board")
	await super.capture_pan(filename)

func check_boundaries() -> void:
	var guest := {"brief_kind":"comfort","brief_en":english}
	var foods := [{"id":"tomato","mass_kg":0.25,"thermal":{"core_c":45.0}}]
	var snapshot := {"ingredients":foods,"presentation":{"broth_c":44.99},"water_ml":69.99}
	var catalog: Dictionary = game.session._catalog
	check(Requests.review(snapshot,guest,catalog,{}), "a sip short of 70 ml leaves the warm food in charge")
	foods[0].thermal.core_c = 44.99
	check(not Requests.review(snapshot,guest,catalog,{}), "food just below the threshold")
	snapshot.water_ml = 70.0
	foods[0].thermal.core_c = 75.0
	check(not Requests.review(snapshot,guest,catalog,{}), "70 ml of cold soup beats warm food")
	snapshot.presentation.broth_c = 45.0
	foods[0].thermal.core_c = 24.0
	check(Requests.review(snapshot,guest,catalog,{}), "70 ml of warm soup beats cold food")
	foods.append({"id":"carrot","mass_kg":0.01,"thermal":{"core_c":90.0}})
	foods.append({"id":"salt","mass_kg":1.0,"thermal":{"core_c":95.0}})
	check(not Requests.warm_serving(foods,catalog,0.0,95.0), "the small hot slice, seasoning and water in the pan do not satisfy a warm order")
	snapshot.raw_count = 1
	var review := {}
	check(not Requests.review(snapshot,guest,catalog,review) and review.reason == "raw", "undercooked food still takes priority")
	var edge := {"id":"tomato","heat":7.0,"thermal":{"char":[.08,0.0],"faces_c":[178.0,50.0],"contact_face":0,"cooked":1.0}}
	var advice = preload("res://modules/restaurant/domain/heat_feedback.gd")
	check(advice.evaluate([edge],game.session.ingredients,{}).charring,"warn on the active browning face")
	edge.thermal.contact_face = 1
	var turned: Dictionary = advice.evaluate([edge],game.session.ingredients,{})
	check(not turned.charring and turned.cooked,"flipping the cooked slice clears the old face warning")

func serving_c() -> float:
	var weighted := 0.0
	var total := 0.0
	for item in game.session.dish:
		var kg := float(item.get("mass_kg",0.15))
		weighted += kg * float(item.thermal.core_c)
		total += kg
	return weighted/maxf(.000001,total)

func has_choice(label: String) -> bool:
	for button: Button in game.modal_body.find_children("*","Button",true,false):
		if button.is_visible_in_tree() and button.text == game._word(label):
			return true
	return false

func serve() -> void:
	check_boundaries()
	stage("cool")
	var ids := dish_body_ids(game)
	report.start_c = serving_c()
	if not require(float(report.start_c)>45.0 and game._serving_warning(game.session.plate()).is_empty(),"cooked and warm starts without extra action"):return
	var elapsed := 0.0
	while serving_c() > 40.0 and elapsed < 160.0:
		await pause(.5)
		elapsed += .5
	report.counter_seconds = elapsed
	report.cool_c = serving_c()
	report.cool_hint = game.hint_label.text
	if not require(serving_c()<45.0 and game.session.plate().raw_count==0 and dish_body_ids(game)==ids,"same three cooked pieces cool with the stove off"):return
	check(game.hint_label.visible and ("Warm it on low" in report.cool_hint if english else "开小火" in report.cool_hint),"a cool pan no longer says to plate")
	await capture_pan("14a-cool")
	busy_dish = true
	if not await plate_dish(kitchen_view):return
	var note: Label = game.modal_body.find_child("PlateRequest",true,false)
	var at_open := serving_c()
	await pause(2.0)
	check(is_equal_approx(at_open,serving_c()),"plating freezes the actual temperature")
	if not require(is_instance_valid(note) and note.visible and ("cooled" in note.text if english else "凉" in note.text) and has_choice("回锅再煮"),"early notice and a direct return before serving"):return
	await capture_pan("14b-before-serving")
	if not await hit_action(kitchen_view,"完成摆盘，回厨房"):return
	check(("Back in the pan" in game.hint_label.text if english else "回锅再煮" in game.hint_label.text),"closed page still gives a recovery path")
	await press_control(kitchen_view,game._serve_action)
	if not await hit_action(kitchen_view,"拍照并交给顾客"):return
	if not require(game._modal_kind=="plating" and game.session.served==0,"no accidental delivery of a cold dish"):return
	check_raw_choices(game)
	await capture_pan("14c-both-actions")
	if variant_id==2:
		if not await hit_action(kitchen_view,"照样端上去"):return
	else:
		var exits := []
		var arrivals := []
		w.food_removed_from_pan.connect(func(body): exits.append(body.get_instance_id()), CONNECT_DEFERRED)
		w.food_entered_pan.connect(func(_id,_cut,body): arrivals.append(body.get_instance_id()), CONNECT_DEFERRED)
		if not await hit_action(kitchen_view,"回锅再煮"):return
		await pause(1.4)
		if not require(dish_body_ids(game)==ids and not w.plated and not game.session.heating,"put back the same pieces without turning on the burner"):return
		await dial(1)
		check(game.session.heating and game.session.heat_level=="low","actual low dial for reheating")
		report.warming_hint = game.hint_label.text
		check("Warming up" in report.warming_hint if english else "回温" in report.warming_hint,"stay on heat while still cold")
		elapsed = 0.0
		while serving_c()<54.0 and elapsed<65:
			await pause(.5)
			elapsed += .5
		await dial(0)
		exits.sort()
		arrivals.sort()
		report.return_exits = exits.duplicate()
		report.return_entries = arrivals.duplicate()
		check(exits==ids and arrivals==ids, "each piece moves from plate to pan exactly once")
		for body_id in ids:
			var body = instance_from_id(body_id)
			check(is_instance_valid(body) and pan.contains(body.position) and body.get_meta("enrolled",false), "reheated piece is inside the rim")
		report.reheated_c = serving_c()
		report.warm_hint = game.hint_label.text
		if not require(serving_c()>=45.0 and dish_body_ids(game)==ids and game._serving_warning(game.session.plate()).is_empty(),"same food warm enough to serve"):return
		await capture_pan("14d-reheated")
		if not await plate_dish(kitchen_view):return
		check(not has_choice("照样端上去") and not has_choice("回锅再煮"),"old choices are cleared for a hot plate")
		if not await hit_action(kitchen_view,"拍照并交给顾客"):return
	await pause(.8)
	if not require(game.session.served==1 and game._modal_kind=="dish_showcase","one delivery"):return
	report.review = str(game._pending_serve_result.feedback)
	var reply := ("I was hoping for something warm. Bring it over hot next time." if english else "我还是想吃口热的。下次锅里热了再端。") if variant_id==2 else ("Still warm when it got here. Let me have a bite." if english else "端来的时候还热乎。先给我来一口。")
	check(report.review==reply, "the guest responds to the actual temperature and player choice")
	if not await hit_action(kitchen_view,"看看客人的反馈  ▶"):return
	await pause(.5)
	await capture_pan("16-response")
