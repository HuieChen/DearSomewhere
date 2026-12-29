extends SceneTree
const Requests = preload("res://modules/restaurant/domain/guest_requests.gd")
var checks := 0
var misses := []

func verify(ok:bool, label:String) -> void:
	checks += 1
	if not ok: misses.append(label)

func _initialize() -> void:
	var catalog := {"egg":{"tags":[]}, "carrot":{"tags":["sweet"]}}
	var real:Dictionary={}
	for item in preload("res://modules/restaurant/data/ingredients.json").data:real[item.id]=item
	for en in [false,true]:
		check_fifth_day_service(en)
		var naonao:={"id":"naonao"}
		for i in 5:
			Requests.apply(naonao,i+1,en)
			verify(naonao.brief_kind==["contrast","surprise","free","contrast","pungent"][i],"daily order "+str(i))
		var plate:={"ingredients":[{"id":"cheese"},{"id":"onion"}]}
		var reply:={}
		verify(Requests.review(plate,naonao,real,reply),"onion and cheese")
		plate.ingredients.append({"id":"sock"})
		verify(not Requests.review(plate,naonao,real,reply),"no real socks")
		plate.ingredients=[{"id":"blue_cheese"}]
		plate.weirdness=.8
		verify(Requests.review(plate,naonao,real,reply),"blue cheese")
		plate.burnt=true
		verify(not Requests.review(plate,naonao,real,reply),"burnt still rejected")
		for day in range(1,6):
			var merchant := {"id":"beetman"}
			Requests.apply(merchant,day,en)
			verify(merchant.quote.contains("tin" if en else "罐头") or merchant.quote.contains("labels"),"daily tin experiment")
			var guest := {"brief_kind":"free","brief_en":en}
			var total := {"weirdness":.7,"ingredients":[{"id":"egg"},{"id":"carrot"}],"quality":.95}
			var receipt := {}
			verify(Requests.review(total,merchant,catalog,receipt),"merchant likes strange pair")
			var accept:String = receipt.feedback
			verify(not Requests.review(total,guest,catalog,receipt) and receipt.reason=="unexpected" and receipt.feedback!=accept,"same plate different palate")
			total.ingredients[0].thermal={"char":[.06,0.0]}
			verify(not Requests.review(total,merchant,catalog,receipt) and receipt.reason=="overdone","dry edge first")
			total.burnt=true
			verify(not Requests.review(total,merchant,catalog,receipt) and receipt.reason=="burnt","actual burning wins")
			total.burnt=false
			total.raw_count=1
			verify(not Requests.review(total,guest,catalog,receipt) and receipt.reason=="raw","raw plate")
	print("GUEST_RESULT ",checks," ",misses)
	quit(int(not misses.is_empty()))

# Exercise the real daily menu, customer counter, plate and shift accounting.
func check_fifth_day_service(en:bool)->void:
	var model:=preload("res://modules/restaurant/domain/kitchen_session.gd").new()
	model.setup()
	var people:=preload("res://modules/restaurant/domain/truck_guests.gd").profiles(model.customers,5,en)
	var guest:Dictionary=people.filter(func(g):return g.id=="naonao")[0]
	verify(guest.brief_kind=="pungent","fifth day at window")
	var supply:=model.active_ingredients().map(func(food):return food.id)
	for id in ["cheese","onion","blue_cheese"]:verify(id in supply,id+" is in stock")
	for ingredients in [["cheese","onion"],["blue_cheese"],["cheese"],["onion","cheese","sock"]]:
		model.setup()
		model.set_customers(people)
		model.start_shift(guest)
		verify(model.current_customer.id=="naonao" and model.talk().contains("socks" if en else "袜子"),"spoken order")
		for id in ingredients:
			verify(model.add_ingredient(id,{"cut":true,"heat":8.0}),"add "+id)
		var meal:=model.serve()
		var expected:bool="sock" not in ingredients and ("onion" in ingredients or "blue_cheese" in ingredients)
		verify(meal.customer_id==guest.id and meal.feedback.contains("open the window" if en else "别开窗")==expected,"right reaction "+str(ingredients))
		verify(model.serve().is_empty(),"no duplicate servings")
		var closing:=model.end_shift()
		verify(closing.meals.size()==1 and closing.meals[0].feedback==meal.feedback,"one order on shift record")
