
extends Node

@export_group("Grid")
@export var grid_size: int = 64

@export_group("Damage")
@export var damage_radius: float = 3.5
@export var destruction_threshold: float = 0.85
@export var penetration_step: float = 0.04

@export_group("References")
@export var player_sprite: Sprite2D

var damage_image: Image
var damage_texture: ImageTexture


func _ready() -> void:
	grid_size = maxi(grid_size, 2)

	damage_image = Image.create(
		grid_size,
		grid_size,
		false,
		Image.FORMAT_RF
	)

	damage_image.fill(Color.BLACK)

	damage_texture = ImageTexture.create_from_image(damage_image)

	var mat = player_sprite.material as ShaderMaterial

	if mat == null:
		push_error("Player Sprite has no ShaderMaterial!")
		return

	mat.set_shader_parameter("damage_texture", damage_texture)
	mat.set_shader_parameter("damage_grid_size", float(grid_size))

	print("Damage texture initialized: ", damage_image.get_size())


# Convert barycentric coordinates into grid coordinates.
# X = left to right.
# Y = nose to rear.

func barycentric_to_grid(bary: Vector3) -> Vector2:
	var depth = bary.y + bary.z
	var lateral = 0.5

	if depth > 0.0001:
		lateral = bary.z / depth

	return Vector2(
		clampf(lateral, 0.0, 1.0) * float(grid_size - 1),
		clampf(depth, 0.0, 1.0) * float(grid_size - 1)
	)


func grid_to_barycentric(grid: Vector2) -> Vector3:
	var depth = clampf(
		grid.y / float(grid_size - 1),
		0.0,
		1.0
	)

	var lateral = clampf(
		grid.x / float(grid_size - 1),
		0.0,
		1.0
	)

	return Vector3(
		1.0 - depth,
		depth * (1.0 - lateral),
		depth * lateral
	)


# Get damage at a barycentric position.

func get_damage(bary: Vector3) -> float:
	var grid = barycentric_to_grid(bary)

	var x = clampi(roundi(grid.x), 0, grid_size - 1)
	var y = clampi(roundi(grid.y), 0, grid_size - 1)

	return damage_image.get_pixel(x, y).r


# Apply radial damage around the impact position.

func take_damage(bary: Vector3, amount: float) -> void:
	var center = barycentric_to_grid(bary)

	var min_x = maxi(0, floori(center.x - damage_radius))
	var max_x = mini(grid_size - 1, ceili(center.x + damage_radius))

	var min_y = maxi(0, floori(center.y - damage_radius))
	var max_y = mini(grid_size - 1, ceili(center.y + damage_radius))

	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):

			var point = Vector2(x, y)
			var distance = point.distance_to(center)

			if distance > damage_radius:
				continue

			var falloff = 1.0 - distance / damage_radius

			var current = damage_image.get_pixel(x, y).r

			var new_damage = clampf(
				current + amount * falloff,
				0.0,
				1.0
			)

			damage_image.set_pixel(
				x,
				y,
				Color(new_damage, 0.0, 0.0, 1.0)
			)

	# Propagate destruction after applying the impact.
	propagate_damage()

	damage_texture.update(damage_image)


# Destroy a pixel if all eight neighboring pixels are destroyed.
# Uses a duplicate so propagation happens one layer at a time.

func propagate_damage() -> void:
	var updated_image = damage_image.duplicate()

	for y in range(1, grid_size - 1):
		for x in range(1, grid_size - 1):

			var current = damage_image.get_pixel(x, y).r

			if current >= destruction_threshold:
				continue

			var all_destroyed = true

			for oy in range(-1, 2):
				for ox in range(-1, 2):

					if ox == 0 and oy == 0:
						continue

					var neighbor_damage = damage_image.get_pixel(
						x + ox,
						y + oy
					).r

					if neighbor_damage < destruction_threshold:
						all_destroyed = false
						break

				if not all_destroyed:
					break

			if all_destroyed:
				updated_image.set_pixel(
					x,
					y,
					Color.WHITE
				)

	damage_image = updated_image


# Find the next intact point deeper into the ship.

func find_intact_interior(bary: Vector3) -> Variant:
	for i in range(1, 17):
		var depth = float(i) * penetration_step

		var next_point = Vector3(
			bary.x - depth,
			bary.y + depth * 0.5,
			bary.z + depth * 0.5
		)

		next_point = next_point.normalized()

		if get_damage(next_point) < destruction_threshold:
			return next_point

	return null


func get_point_count() -> int:
	return grid_size * grid_size
