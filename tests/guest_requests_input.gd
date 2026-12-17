extends SceneTree
const Session=preload("res://modules/restaurant/domain/kitchen_session.gd")
const Guests=preload("res://modules/restaurant/domain/truck_guests.gd")
var checks:=0
var errors:Array[String]=[]
func verify(ok:bool,what:String)->void:
	checks+=1
	if not ok:errors.append(what);push_error(what)
func _initialize()->void:
	var model=Session.new()
	model.setup()
	var source:Array=model.customers.duplicate(true)
	for english in [false,true]:
		check_thermal_guest_review(model, english)
		check_spoken_replies(model, english)
		check_order_callbacks(model, english)
		for day in range(1,6):
			var guests=Guests.profiles(source,day,english)
			check_first_orders(model, guests, english)
			verify(guests.size()==11,"all eleven neighbours on day %d"%day)
			for guest:Dictionary in guests:
				model.setup()
				model.set_customers([guest])
				model.set_menu_recipes([{"title":"Player recipe","dish":{"ingredients":[{"id":"bread","heat":8}]}}])
				model.start_shift()
				verify(not model.current_customer.is_empty(),"guest actually arrives "+str(guest.id))
				if model.current_customer.is_empty():continue
				verify(model.current_customer.has("ordered_recipe")== (guest.brief_kind=="recipe"),"recipe chosen only when requested "+str(guest.id))
				verify(model.talk().contains(guest.quote),"the spoken request matches the note")
				var scores:Array=[]
				for ids in [["carrot","potato"],["tomato","bread"]]:
					model.dish=[]
					for id:String in ids:model.dish.append({"id":id,"heat":8.0,"cut":true})
					var review:Dictionary=model._evaluate(model.plate(),model.current_customer)
					scores.append(review.score)
					verify(not review.feedback.is_empty() and not review.has("payment"),"feedback without money")
					if english:verify(not RegEx.create_from_string("[一-龥]").search(review.feedback),"English request feedback")
				if guest.brief_kind!="recipe":verify(scores[0]>=65 and scores[1]>=65,"two different cooked dishes satisfy an open request")
				model.dish=[{"id":"shrimp","heat":0.0,"cut":false}]
				verify(model._evaluate(model.plate(),model.current_customer).reason=="raw","creative request retains uncooked consequence")
				model.dish=[{"id":"tomato","heat":18.0,"cut":false}]
				verify(model._evaluate(model.plate(),model.current_customer).reason=="burnt","creative request retains burning consequence")
				model.dish=[{"id":"carrot","heat":8.0,"cut":true}]
				var receipt:Dictionary=model.serve()
				verify(not receipt.has("payment") and model.served==1,"one served meal, no payment")
				verify(model.serve().is_empty() and model.served==1,"repeat serving is not another meal")
				var result:Dictionary=model.end_shift()
				verify(not result.has("revenue") and not result.has("share") and result.meals.size()==1,"close retains actual food, not money")
				result.meals.clear()
				verify(model.end_shift().meals.size()==1,"closing record cannot be mutated by caller")
	verify(Guests.profiles(source,1)[0].brief_kind=="surprise","BEETMAN asks for an odd combination")
	for guest:Dictionary in Guests.profiles(source,3):
		if guest.id!="mossner":continue
		model.setup()
		model.set_menu_recipes([])
		model.set_customers([guest])
		model.start_shift()
		verify(model.current_customer.brief_kind=="free" and not model.current_customer.has("ordered_recipe"),"no remembered recipe before the player has written one")
	for english: bool in [false, true]:
		check_plated_contrast(model, english)
		check_temperature_and_seasoning(model, english)
	print("GUEST_REQUESTS checks=",checks," failures=",errors.size()," ",errors)
	quit(0 if errors.is_empty() else 1)

func check_first_orders(model, guests: Array, english: bool) -> void:
	var requests = preload("res://modules/restaurant/domain/guest_requests.gd")
	var options: Array = requests.first_orders(guests, english)
	verify(options.size()==2 and options[0].id!=options[1].id,"there are two distinct first customers")
	for guest: Dictionary in options:
		model.setup()
		model.set_customers(guests)
		model.start_shift(guest)
		verify(model.current_customer.id==guest.id and model.current_customer.preferences_known,"the selected guest appears with a readable order")
		var heat := 0.0
		model.dish = [{"id":"carrot","heat":heat,"cut":true}]
		model.set_heating(true)
		model.tick(140.0)
		verify(model.elapsed==0.0 and model.missed==0 and model.dish[0].heat>heat,"cooking advances without either countdown")
		model.dish = [{"id":"carrot","heat":8.0,"cut":true}]
		verify(model.serve().first_dish,"the first serving records the guided order")
		verify(model.serve().is_empty(),"the same plate cannot be served twice")
		model.tick(1.0)
		verify(model.elapsed>0.0 and not model.first_dish_pending,"the normal shift clock starts after the first dish")

func check_thermal_guest_review(model, english: bool) -> void:
	var cases := [
		{"heat": 5.9, "cooked": 1.0, "char": [0.0, 0.0], "reason": "guest_request"},
		{"heat": 14.1, "cooked": 1.0, "char": [0.0, 0.0], "reason": "guest_request"},
		{"heat": 14.1, "cooked": 1.0, "char": [0.05, 0.0], "reason": "overdone"},
		{"heat": 6.5, "cooked": .97, "char": [0.0, 0.0], "reason": "raw"},
		{"heat": 8.0, "cooked": 1.0, "char": [0.2, 0.0], "reason": "burnt"},
	]
	for test: Dictionary in cases:
		model.setup()
		model.start_shift({"id": "first", "brief_kind": "comfort", "brief_en": english})
		model.dish = [{"id": "mushroom", "heat": test.heat, "thermal": {
			"core_c": 62.0, "cooked": test.cooked, "char": test.char,
		}}]
		var result: Dictionary = model.serve()
		verify(result.get("reason") == test.reason, "a guest uses the same simulated doneness as the plate: " + test.reason)
		if test.reason == "overdone":
			verify(result.feedback == ("It's a bit tough around the edges." if english else "边上有点硬。"), "a dry edge is not a burnt dish")

func check_plated_contrast(model, english: bool) -> void:
	model.setup()
	var guest := {"brief_kind": "contrast", "brief_en": english}
	var near := [-0.56, -0.09]
	var far := [0.56, -0.09]
	model.dish = [
		{"id": "carrot", "heat": 8.0, "cut": true, "plate_position": near},
		{"id": "potato", "heat": 8.0, "cut": true, "plate_position": [-0.42, 0.17]},
	]
	var mixed: Dictionary = model._evaluate(model.plate(), guest)
	model.dish[1].plate_position = far
	var separated: Dictionary = model._evaluate(model.plate(), guest)
	verify(separated.score == mixed.score + 8 and separated.feedback != mixed.feedback, "separating real ingredients changes the guest's response and score")
	# Two kinds with positions missing in an earlier recipe still serve normally.
	model.dish[1].erase("plate_position")
	verify(model._evaluate(model.plate(), guest).score == mixed.score, "a legacy recipe still serves without fabricated placement credit")
	model.dish[1].plate_position = far
	model.dish[1].id = "carrot"
	var plain: Dictionary = model._evaluate(model.plate(), guest)
	model.presentation.strokes = [{"amount_ml": 3.0, "points": [near]}]
	var dressed: Dictionary = model._evaluate(model.plate(), guest)
	verify(dressed.score == plain.score + 8 and dressed.feedback != plain.feedback, "one-sided sauce creates two tastes even with one ingredient")
	model.presentation.strokes[0].points = [near, far]
	verify(model._evaluate(model.plate(), guest).feedback == plain.feedback, "sauce on both bites does not create plain versus dressed")
	model.presentation.strokes[0].points = [[0.0, -0.7]]
	verify(model._evaluate(model.plate(), guest).feedback == plain.feedback, "sauce away from the food does not create a dressed bite")
	model.presentation.strokes[0].points = [near]
	model.presentation.broth_ml = 100.0
	verify(model._evaluate(model.plate(), guest).feedback == plain.feedback, "shared broth does not create a dry sauce side")
	model.presentation.erase("broth_ml")
	model.dish[1].id = "shrimp"
	model.dish[1].heat = 9.0
	model.dish[1].thermal = {"cooked": 0.5, "char": [0.0, 0.0]}
	verify(model._evaluate(model.plate(), guest).reason == "raw", "a clever arrangement never hides an undercooked bite")

func check_temperature_and_seasoning(model, english: bool) -> void:
	model.setup()
	var guest := {"brief_kind": "comfort", "brief_en": english}
	model.dish = [{"id": "tomato", "heat": 8.0, "mass_kg": 0.2}]
	var cooled: Dictionary = model._evaluate(model.plate(), guest)
	verify(cooled.feedback == ("Oh, it's gone cold." if english else "怎么都凉了？"), "cold dry food is not described as soup")
	model.presentation = {"broth_ml": 100.0, "broth_c": 22.0}
	verify(model._evaluate(model.plate(), guest).score == cooled.score, "cold water in the bowl gives no warmth bonus")
	model.presentation.broth_c = 65.0
	var soup: Dictionary = model._evaluate(model.plate(), guest)
	verify(soup.score == cooled.score + 8 and soup.feedback != cooled.feedback, "enough warm broth changes the response")
	model.presentation.clear()
	model.dish[0].thermal = {"core_c": 61.0, "cooked": 1.0, "char": [0.0, 0.0]}
	var warm_plate: Dictionary = model._evaluate(model.plate(), guest)
	verify(warm_plate.score == soup.score and warm_plate.feedback != soup.feedback, "a hot dry plate also satisfies the request")
	model.dish.append({"id": "tomato", "heat": 8.0, "mass_kg": 1.0})
	verify(model._evaluate(model.plate(), guest).score == cooled.score, "one small warm piece does not warm a mostly cold plate")

	guest.brief_kind = "fresh"
	model.dish = [{"id": "cucumber", "heat": 0.0, "mass_kg": 0.2}]
	var light: Dictionary = model._evaluate(model.plate(), guest)
	model.garnishes = [{"id": "ketchup", "amount_ml": 18.0}]
	var dressed: Dictionary = model._evaluate(model.plate(), guest)
	verify(dressed.score == light.score - 8 and dressed.feedback != light.feedback, "a bigger drizzle changes the fresh-food review")
	model.garnishes[0].amount_ml = 4.0
	verify(model._evaluate(model.plate(), guest).score == light.score, "a small flourish keeps a fresh dish light")
	model.garnishes.clear()
	model.dish.append({"id": "cheese", "heat": 0.0, "mass_kg": 0.6})
	verify(model._evaluate(model.plate(), guest).score == light.score - 8, "a garnish amount of cucumber does not dominate a rich plate")
	# Day two, two cuts from one block and one measured squeeze near the edge.
	model.dish = [{"id":"tofu", "heat":8.0, "mass_kg":0.115}, {"id":"tofu", "heat":8.0, "mass_kg":0.115}]
	var plain: Dictionary = model._evaluate(model.plate(), guest)
	model.dish.append({"id":"ketchup", "amount_ml":4.0, "heat":0.0})
	var dab: Dictionary = model._evaluate(model.plate(), guest)
	verify(plain.feedback == ("The tofu's seasoned just right." if english else "这豆腐咸淡正好。") and dab.feedback == plain.feedback, "mild tofu with one dab satisfies a light order")
	model.dish[2].amount_ml = 18.0
	var heavy: Dictionary = model._evaluate(model.plate(), guest)
	verify(heavy.score == dab.score - 8 and heavy.feedback != dab.feedback, "a heavy pour still matters on tofu")
	model.dish = [{"id":"tofu", "mass_kg":0.23, "heat":18.0}]
	verify(model._evaluate(model.plate(), guest).reason == "burnt", "a scorched block loses its light seasoning compliment")
	model.dish = [{"id":"fish", "heat":0.0, "mass_kg":0.2}]
	verify(model._evaluate(model.plate(), guest).reason == "raw", "light orders never forgive raw fish")
	model.dish = [{"id":"bread", "heat":8.0, "mass_kg":0.2}]
	var bread: Dictionary = model._evaluate(model.plate(), guest)
	model.dish.append({"id":"tofu", "heat":8.0, "mass_kg":0.02})
	verify(model._evaluate(model.plate(), guest).feedback == bread.feedback and bread.feedback != plain.feedback, "a token piece of tofu does not turn bread into a light main")
	guest.brief_kind = "sweet"
	model.dish = [{"id": "carrot", "heat": 0.0, "mass_kg": 0.2}]
	var naturally_sweet: Dictionary = model._evaluate(model.plate(), guest)
	model.dish = [{"id": "tomato", "heat": 0.0, "mass_kg": 0.2}]
	model.garnishes = [{"id": "ketchup", "amount_ml": 4.0}]
	verify(naturally_sweet.score == model._evaluate(model.plate(), guest).score + 8, "a sweet sauce does not replace naturally sweet food")

func check_spoken_replies(model, english: bool) -> void:
	model.setup()
	var guest := {"id":"chenyuan", "brief_kind":"comfort", "brief_en":english}
	var dish := {"id":"mushroom", "heat":8.0, "thermal":{"cooked":1.0, "core_c":64.0, "char":[0.0, 0.0]}}
	model.dish = [dish]
	var hot: Dictionary = model._evaluate(model.plate(), guest)
	verify(hot.feedback == ("I love mushrooms straight from the pan." if english else "蘑菇趁热吃真香。"), "warm dry mushrooms")
	model.presentation = {"broth_ml":110.0, "broth_c":55.0}
	var soup: Dictionary = model._evaluate(model.plate(), guest)
	verify(soup.feedback != hot.feedback and soup.feedback.contains("broth" if english else "汤"), "only served broth prompts a soup remark")
	model.presentation.broth_c = 29.0
	var cooled: Dictionary = model._evaluate(model.plate(), guest)
	verify(cooled.feedback == ("The soup's gone cold." if english else "汤都凉了。"), "cold soup despite the warm mushroom")
	model.presentation.clear()
	var flavours := {}
	for id in ["vinegar", "salt", "oil"]:
		model.garnishes = [{"id":id,"amount_ml":90.0}]
		var strong: Dictionary = model._evaluate(model.plate(), guest)
		verify(strong.reason == "seasoning" and strong.detail.is_empty(), "the guest does not read out the recipe")
		flavours[strong.feedback] = true
	verify(flavours.size() == 3, "vinegar, salt and oil have different tastes")
	model.garnishes.clear()
	model.dish.append({"id":"potato", "heat":0.0})
	var raw: Dictionary = model._evaluate(model.plate(), guest)
	verify(raw.reason=="raw" and raw.feedback.contains("potato" if english else "土豆"), "the guest notices the piece that is actually raw")
	model.dish = [dish]
	var replies := {}
	for person in ["naonao", "maya", "chenyuan", "xanni"]:
		var free := {"id":person,"brief_kind":"free","brief_en":english}
		var first: Dictionary = model._evaluate(model.plate(),free)
		verify(first.feedback == model._evaluate(model.plate(),free).feedback, "preview and serving keep the same words")
		replies[first.feedback] = true
	verify(replies.size()==4,"four neighbours can enjoy the same meal in their own words")

func check_order_callbacks(model, english: bool) -> void:
	var requests = preload("res://modules/restaurant/domain/guest_requests.gd")
	model.setup()
	var tomato := {"id":"tomato", "heat":8.0}
	var bread := {"id":"bread", "heat":8.0}
	model.dish = [tomato, bread]
	var guest := {"id":"beetman"}
	requests.apply(guest, 3, english)
	var guessing: Dictionary = model._evaluate(model.plate(), guest)
	verify(guessing.feedback.contains("tomato" if english else "番茄"), "the guess identifies one of the two ingredients")
	requests.apply(guest, 4, english)
	var regular: Dictionary = model._evaluate(model.plate(), guest)
	verify(regular.feedback != guessing.feedback and regular.score == guessing.score, "the next order ends the guessing game without changing taste credit")
	requests.apply(guest, 3, english)
	model.dish = [tomato, {"id":"potato","heat":0.0}]
	verify(model._evaluate(model.plate(),guest).reason == "raw", "the guessing game does not mask raw food")
	model.dish = [tomato, bread]
	for sample: Array in [["xanni",2,"song","歌"],["maya",1,"line","一行字"],["naonao",3,"rematch","赢回来"],["wu_wu",2,"dog","它"]]:
		guest = {"id":sample[0]}
		requests.apply(guest, sample[1], english)
		var reply: Dictionary = model._evaluate(model.plate(),guest)
		verify(reply.feedback.contains(sample[2] if english else sample[3]), "the meal follows the opening remark of " + str(guest.id))
	guest = {"id":"mingming"}
	requests.apply(guest, 1, english)
	model.dish = [tomato]
	var outfit: Dictionary = model._evaluate(model.plate(),guest)
	requests.apply(guest, 2, english)
	var sketch: Dictionary = model._evaluate(model.plate(),guest)
	verify(outfit.feedback.contains("outfit" if english else "穿") and sketch.feedback.contains("draw" if english else "画"), "the same dish answers the current request")
	guest = {"id":"chenyuan", "brief_kind":"comfort", "brief_en":english}
	var egg := {"id":"egg", "heat":8.0, "thermal":{"core_c":65.0, "cooked":1.0, "char":[0.0,0.0], "egg_white_set":1.0, "egg_yolk_set":0.5}}
	model.dish = [egg]
	var alone: Dictionary = model._evaluate(model.plate(),guest)
	model.dish.append({"id":"bread", "heat":8.0, "thermal":{"core_c":60.0, "cooked":1.0, "char":[0.0,0.0]}})
	var together: Dictionary = model._evaluate(model.plate(),guest)
	var bread_word := "bread" if english else "面包"
	verify(alone.feedback.contains("yolk" if english else "蛋黄") and not alone.feedback.contains(bread_word) and together.feedback.contains(bread_word), "dipping bread in the egg requires bread on the plate")

	# The same guest can get the same request again on day five.
	for visitor in ["maya", "xia_touming"]:
		guest = {"id":visitor}
		requests.apply(guest, 2, english)
		model.dish = [tomato]
		var single: Dictionary = model._evaluate(model.plate(), guest)
		requests.apply(guest, 5, english)
		verify(single.feedback == model._evaluate(model.plate(), guest).feedback, "a repeat order alone does not invent a different meal")
		model.dish.append({"id":"mushroom", "heat":8.0})
		var paired: Dictionary = model._evaluate(model.plate(), guest)
		var mushroom_word := "mushroom" if english else "蘑菇"
		verify(not single.feedback.contains(mushroom_word) and paired.feedback.contains(mushroom_word), visitor + " notices mushrooms with the tomatoes only when served together")
		print("TASTE_PAIR ", visitor, " ", single.feedback, " / ", paired.feedback)
