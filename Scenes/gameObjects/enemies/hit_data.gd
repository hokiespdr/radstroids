# hit_data.gd
class_name HitData
extends Resource

@export var damage: int = 10
@export var knockback_force: float = 0.0
@export var source_position: Vector2 = Vector2.ZERO
@export var effects: Array[StringName] = []
