extends CharacterBody2D


@export var bulletSpeed: int = 30
@export var direction: Vector2 = Vector2.RIGHT

@export var baseResource: HitData

func _ready() -> void:
	pass
	

func _physics_process(delta: float) -> void:
	
	var collision = move_and_collide(direction * bulletSpeed * delta)

	if collision:
		queue_free()


func _on_hitbox_area_entered(area: Area2D) -> void:
	
	if area is Hurtbox2D:
		area.take_hit(baseResource)
	
	queue_free()
