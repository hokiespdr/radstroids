extends Node

@export var map_size: int = 128
@export var damage_radius: float = 25.0
@export var player_sprite: Sprite2D

var damage_image: Image
var damage_texture: ImageTexture


func _ready():
	damage_image = Image.create(
		map_size,
		map_size,
		false,
		Image.FORMAT_RF
	)

	damage_image.fill(Color.BLACK)

	damage_texture = ImageTexture.create_from_image(damage_image)

	player_sprite.material.set_shader_parameter(
	"damage_texture",
	damage_texture
)

func take_damage(uv: Vector2, amount: float):
	var center = Vector2(
		uv.x * map_size,
		uv.y * map_size
	)

	for x in range(
		int(center.x - damage_radius),
		int(center.x + damage_radius) + 1
	):
		for y in range(
			int(center.y - damage_radius),
			int(center.y + damage_radius) + 1
		):
			if x < 0 or x >= map_size or y < 0 or y >= map_size:
				continue

			var distance = Vector2(x, y).distance_to(center)

			if distance > damage_radius:
				continue

			var falloff = 1.0 - (distance / damage_radius)

			var current = damage_image.get_pixel(x, y).r
			var new_damage = clampf(current + amount * falloff, 0.0, 1.0)

			damage_image.set_pixel(x, y, Color(new_damage, 0.0, 0.0))

	damage_texture.update(damage_image)

func get_damage(uv: Vector2) -> float:
	var pixel = Vector2i(
		int(uv.x * map_size),
		int(uv.y * map_size)
	)

	pixel.x = clampi(pixel.x, 0, map_size - 1)
	pixel.y = clampi(pixel.y, 0, map_size - 1)

	return damage_image.get_pixelv(pixel).r
