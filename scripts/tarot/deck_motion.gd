extends RefCounted

# Packet cuts, fan pose and turnover from the original Tarot-Godot reader.
# Each sequence belongs to the table. Closing the table can kill a tween
# without emitting finished, so a static coroutine must never await it.
static func _packet(tween: Tween, packet: Control, destination: Vector2, duration: float, tilt: float, play: Callable) -> void:
	# The preceding cut changes this pile's pose before its return trip.
	var pose: Array[Transform2D] = [Transform2D.IDENTITY]
	tween.tween_callback(func():
		pose[0] = Transform2D(packet.rotation, packet.position)
		packet.get_parent().move_child(packet, -1))
	tween.tween_method(func(t: float):
		var initial: Transform2D = pose[0]
		packet.position = initial.origin.lerp(destination, t) + Vector2(0, -sin(t * PI) * 18.0)
		packet.rotation = lerpf(initial.get_rotation(), tilt, t) + sin(t * PI) * 0.025
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(play.bind("tarot_place"))

static func shuffle(owner: Node, piles: Array, origin: Vector2, play: Callable) -> Tween:
	var tween := owner.create_tween()
	for _pass in range(3):
		tween.tween_callback(play.bind("tarot_shuffle"))
		tween.tween_property(piles[2], "position", origin + Vector2(58, -7), 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(piles[2], "position", origin + Vector2(6, 6), 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_packet(tween, piles[2], origin + Vector2(-170, 11), 0.43, -0.035, play)
	_packet(tween, piles[1], origin + Vector2(180, 3), 0.43, 0.025, play)
	tween.tween_interval(0.16)
	_packet(tween, piles[1], origin + Vector2(0, 3), 0.39, 0.0, play)
	_packet(tween, piles[2], origin + Vector2(3, 0), 0.39, 0.0, play)
	return tween

static func flip(owner: Node, card: Control, show_face: Callable, play: Callable) -> Tween:
	var table_y := card.position.y
	var tween := owner.create_tween()
	tween.tween_property(card, "modulate:a", 0.0, 0.13).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(card, "position:y", table_y-8.0, 0.13).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(play.bind("tarot_slide"))
	tween.tween_callback(show_face)
	tween.tween_property(card, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card, "position:y", table_y, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(play.bind("tarot_settle"))
	return tween

static func fan_pose(index: int, count: int, dimensions: Vector2) -> Dictionary:
	var theta := lerpf(-0.22, 0.22, float(index) / float(maxi(1, count - 1)))
	var midpoint := Vector2(800, 2380) + Vector2(sin(theta), -cos(theta)) * 1650.0
	return {"position": midpoint - dimensions / 2.0, "angle": theta}
