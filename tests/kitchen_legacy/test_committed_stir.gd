extends SceneTree
# Focused state/contact regression; these calls are not native player input.
var failures: Array[String] = []
var checks: int = 0
func _initialize() -> void:
    var update: String = OS.get_environment("STIR_TEST_UPDATE")
    if not update.is_empty(): ProjectSettings.load_resource_pack(update, true)
    run.call_deferred()
func check(value: bool, label: String) -> void:
    checks += 1
    if not value: failures.append(label)
    print("CHECK ", value, " ", label)
func work(food: RigidBody2D) -> float:
    return float(food.get_meta("thermal", {}).get("stir_work", 0.0))
func run() -> void:
    var game = load("res://modules/restaurant/restaurant.tscn").instantiate()
    game.configure({"repository_path":"user://committed-stir/cookbook.json"})
    root.add_child(game)
    await process_frame
    game._start_shift()
    var world = game.world
    world.spawn_ingredient(game._definition("carrot"))
    var food: RigidBody2D = world._held
    world.drop_into_pan()
    await create_timer(0.8).timeout
    var tool = world.utensils[2]
    tool.set_physics_process(false)
    var center: Vector2 = food.position
    var a: Vector2 = center + Vector2(-35, 0)
    var b: Vector2 = center + Vector2(55, 0)
    tool.position = center + Vector2(24,0)
    tool.rigid.position = tool.position
    tool.take(tool.position)
    check(tool.stir_sweep(a,b) > 0 and work(food) > 0, "held actual face contact stirs real food")
    tool.release_tool()
    var before: float = work(food)
    check(tool.stir_sweep(a,b) == 0 and work(food) == before, "idle drift never stirs")
    tool.take(tool.position)
    tool.grip.target = tool.rigid.global_position + Vector2(200,0)
    tool.release_tool(true)
    check(tool.releasing and not tool.active, "fast release retains committed physical motion")
    check(tool.stir_sweep(a,b) > 0 and work(food) > before, "committed release contact registers")
    tool.release_tool()
    before = work(food)
    check(not tool.releasing and tool.stir_sweep(a,b) == 0 and work(food) == before, "cancellation clears committed contact")
    tool.take(tool.position)
    tool.grip.target = tool.rigid.global_position + Vector2(200,0)
    tool.release_tool(true)
    tool.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    check(not tool.releasing and tool.stir_sweep(a,b) == 0, "focus loss cancels released motion")
    tool.take(tool.position)
    tool.grip.target = tool.rigid.global_position + Vector2(200,0)
    tool.release_tool(true)
    world.controls_enabled = false
    check(tool.stir_sweep(a,b) == 0, "disabled input prevents contact work")
    world.controls_enabled = true
    tool.storing = true
    check(tool.stir_sweep(a,b) == 0, "storage return cannot stir")
    tool.storing = false
    world.lid.covered = true
    check(tool.stir_sweep(a,b) == 0, "covered pan blocks committed contact")
    world.lid.covered = false
    tool._contacts.clear()
    check(tool.stir_sweep(a+Vector2(0,-100),b+Vector2(0,-100)) == 0, "passing above the food cannot stir")
    tool.release_tool()
    tool.take(tool.position)
    tool.grip.target = tool.rigid.global_position + Vector2(200,0)
    tool.release_tool(true)
    tool.rigid.position = center + Vector2(24,0)
    tool.rigid.rotation = 0.0
    tool.rigid.linear_velocity = Vector2.ZERO
    tool.grip.target = tool.rigid.to_global(tool.grip.local_anchor)
    tool._last_head = center + Vector2(-40,0)
    before = work(food)
    tool._physics_process(1.0/60.0)
    check(work(food) > before and not tool.releasing, "terminal physical segment registers before release completes")
    before = work(food)
    tool._physics_process(1.0/60.0)
    check(work(food) == before, "settled utensil does not repeat terminal contact")
    # Exercise the same per-shape signals separately from the two real
    # loaded-pan throws. Only an active face contact may bridge the gap.
    tool.release_tool()
    var metal = world._spatula
    metal.set_physics_process(false)
    metal.position = center + Vector2(14, -42)
    metal.rigid.position = metal.position
    metal.take(metal.position)
    metal.rotation = 0.0
    var start: Vector2 = metal.position - Vector2(6, 0)
    var rid := food.get_rid()
    before = work(food)
    metal.rigid.body_shape_entered.emit(rid, food, 0, 1)
    check(metal.stir_sweep(start,metal.position)==0 and work(food)==before, "shaft alone cannot extend reach")
    metal.rigid.body_shape_entered.emit(rid, food, 0, 0)
    metal.rigid.body_shape_entered.emit(rid, food, 1, 0)
    metal.rigid.body_shape_exited.emit(rid, food, 0, 1)
    metal.rigid.body_shape_exited.emit(rid, food, 0, 0)
    check(metal.stir_sweep(start,metal.position)==1 and work(food)>before, "the remaining face contact is effective")
    metal.rigid.body_shape_exited.emit(rid, food, 1, 0)
    metal._contacts.clear()
    before = work(food)
    check(metal.stir_sweep(start,metal.position)==0 and work(food)==before, "lifting the face removes its contact")
    metal.release_tool()
    print("COMMITTED_STIR ",checks,"/",failures.size()," ",JSON.stringify(failures))
    game.queue_free()
    await process_frame
    quit(0 if failures.is_empty() else 1)
