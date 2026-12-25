extends CharacterBody2D

var speed: int
var direction: Vector2
var damage: float

var ignored_player: CharacterBody2D = null


func _physics_process(delta: float) -> void:

	# Re-enable player collision after exiting the ship
	if ignored_player != null:
		if not ignored_player.is_point_inside_ship(global_position):
			remove_collision_exception_with(ignored_player)
			ignored_player = null

	var remaining_motion = direction * speed * delta

	for i in range(5):

		if remaining_motion.length_squared() < 0.001:
			break

		var collision = move_and_collide(remaining_motion)

		if collision == null:
			break

		var collider = collision.get_collider()

		if collider.is_in_group("player"):
			var hit_position = collision.get_position()

			if collider.is_hole_at(hit_position):

				var inner_hit = collider.find_next_intact_point(
					hit_position,
					direction
				)

				if inner_hit != null:
					collider.registerHit(inner_hit, damage)

				queue_free()
				return

			collider.registerHit(hit_position, damage)

		queue_free()
		return
