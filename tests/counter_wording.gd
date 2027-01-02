extends SceneTree
## Exercise the two refusal paths without opening a kitchen or touching a save.
const Truck = preload("res://modules/restaurant/restaurant.gd")
var failures := 0
var checks := 0

class BusyCounter extends Node:
	var _foods := Node2D.new()
	func _init() -> void:
		add_child(_foods)
	func spawn_ingredient(_entry: Dictionary) -> bool:
		return false

func check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("WORDING_FAIL ",reason)

func _initialize() -> void:
	for locale: String in ["zh","en"]:
		var en := locale=="en"
		var truck := Truck.new()
		truck.context={"locale":locale,"food_truck":true}
		truck.world=BusyCounter.new()
		truck.add_child(truck.world)
		truck.modal=Control.new()
		truck.add_child(truck.modal)
		truck.modal_body=VBoxContainer.new()
		truck.modal.add_child(truck.modal_body)
		truck.toast_label=Label.new()
		truck.add_child(truck.toast_label)
		for full: bool in [false,true]:
			if full:
				for n in 64:truck.world._foods.add_child(Node.new())
			var expected := ("counter" if en else "台面") if full else ("holding" if en else "手里")
			for open: bool in [true,false]:
				truck.modal.visible=open
				truck._take_ingredient({"id":"carrot"})
				var text: String=truck.modal_body.get_child(-1).text if open else truck.toast_label.text
				check(expected in text and "64" not in text,locale+" refusal "+text)
		truck._stock.carrot=false
		truck._take_ingredient({"id":"carrot","name":"胡萝卜"})
		check(("already out" if en else "已经拿出来") in truck.toast_label.text,"stock label "+locale)
		var raw: String=truck._word(truck._serving_warning({"raw_count":1}))
		check(("raw" if en else "没熟") in raw,"serving "+locale)
		truck.free()
	print("COUNTER_WORDS ",checks," failed=",failures)
	quit(int(failures!=0))
