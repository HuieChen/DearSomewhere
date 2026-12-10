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
		for day in range(1,6):
			var guests=Guests.profiles(source,day,english)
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
	print("GUEST_REQUESTS checks=",checks," failures=",errors.size()," ",errors)
	quit(0 if errors.is_empty() else 1)
