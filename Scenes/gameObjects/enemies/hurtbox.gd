class_name Hurtbox2D
extends Area2D

signal hit_received(hit: HitData)

@export var team: StringName = &"enemy"
@export var invincible: bool = false

func _ready() -> void:
	monitoring = false
	monitorable = true

func take_hit(hit: HitData) -> bool:
	
	if invincible or hit == null:
		return false
	
	
	hit_received.emit(hit)
	return true
