extends SceneTree
## Isolated storage check. In-window turning, drawing and native file selection
## are separate from these persistence and privacy assertions.
const Book = preload("res://modules/restaurant/ui/recipe_book.gd")
const Repository = preload("res://modules/restaurant/storage/recipe_repository.gd")

class Kitchen extends Node:
	var repository
	var context := {"campaign_day":1, "display_name":"Anne"}
	var _photo := ""
	var _recipe_selected := {}
	var _plating_revision := 0

	func _prepared_name(_dish: Dictionary) -> String:
		return "Tomato soup"

	func _dish_names(_dish: Dictionary) -> String:
		return "Tomato"

var failed := 0
var checks := 0

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failed += 1
		printerr(message)

func _initialize() -> void:
	var folder := "user://recipe_book_tests/" + Crypto.new().generate_random_bytes(10).hex_encode()
	var game := Kitchen.new()
	game.repository = Repository.new(folder + "/first/cookbook.json")
	var image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color("a13621"))
	game._photo = Marshalls.raw_to_base64(image.save_png_to_buffer())
	var dish := {"ingredients":[{"id":"tomato","physics_id":123456,"cut":true,"mass_kg":.16}],
		"presentation":{"vessel":"bowl","broth_ml":100}, "water_ml":100, "customer":"private"}
	check(not Book.remember(game, {}), "empty plate refused")
	for day in range(1, 6):
		game.context.campaign_day = day
		check(Book.remember(game, dish), "saved day %d" % day)
	check(dish.ingredients[0].physics_id == 123456, "snapshot unchanged")
	var reopened := Repository.new(game.repository.storage_path)
	var records: Array = reopened.load_recipes()
	check(records.size() == 5, "five separate dishes survive a new repository")
	if records.size() == 5:
		for index in records.size():
			var recipe: Dictionary = records[index]
			check(recipe.thumbnail == game._photo and recipe.dish.truck_day == index + 1, "photo and day")
			check(recipe.dish.water_ml == 100 and recipe.dish.ingredients[0].cut, "portion and cut")
			check(not recipe.dish.ingredients[0].has("physics_id") and not recipe.dish.has("customer"), "no private state")
		var selected: Dictionary = records[2]
		selected.poster = {"version":1, "strokes":[{"color":"772e27ff","brush":"ink","width":.01,"points":[[.1,.1],[.4,.5]]}]}
		selected.notes = "Keep the peel."
		check(reopened.save_recipe(selected), "drawing saved to existing plate")
		var exchange := folder + "/selected.json"
		check(reopened.export_recipe_to(selected.id, exchange) == OK, "single-page export")
		var another := Repository.new(folder + "/second/cookbook.json")
		var incoming = Book.shared_shelf(another)
		check(incoming.import_from(exchange).added == 1, "one page received")
		check(incoming.import_from(exchange).added == 0, "duplicate skipped")
		var received: Array = Book.shared_shelf(another).load_recipes()
		check(received.size() == 1 and received[0].poster.strokes.size() == 1 and received[0].notes == selected.notes and received[0].thumbnail == game._photo, "only chosen page, photo and original ink")
		check(another.load_recipes().is_empty(), "same display name does not mix player archives")
		check(Repository.new(reopened.storage_path).load_recipes().size() == 5, "original book preserved")
	game.free()
	print("RECIPE BOOK STORAGE ", checks, " checks, ", failed, " failed")
	quit(0 if failed == 0 else 1)
