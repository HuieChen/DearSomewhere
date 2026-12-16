extends SceneTree
const Requests = preload("res://modules/restaurant/domain/guest_requests.gd")
var checks := 0
var misses := []

func verify(ok:bool, label:String) -> void:
	checks += 1
	if not ok: misses.append(label)

func _initialize() -> void:
	var catalog := {"egg":{"tags":[]}, "carrot":{"tags":["sweet"]}}
	for en in [false,true]:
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
