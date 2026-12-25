extends Node

@export var bulletScene: PackedScene

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	
	pass



func spawnBullet(position, direction):
	
	var bulletInstance = bulletScene.instantiate()
	
	var unitDirection = Vector2.RIGHT.rotated(direction).normalized()
	bulletInstance.global_position = position
	bulletInstance.direction = unitDirection
	bulletInstance.rotation = direction
	
	self.add_child(bulletInstance)
	
