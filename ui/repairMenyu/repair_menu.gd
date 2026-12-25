extends Control

var targetPosition: Vector2 = Vector2(-265, 0)
@onready var player = get_tree().get_first_node_in_group("player")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	position = targetPosition


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	
	var real_delta = delta / Engine.time_scale

	
	if player.repairState:
		targetPosition = Vector2(0, 0)
	else:
		targetPosition = Vector2(-265, 0)
	
	position = lerp(position, targetPosition, 5 * real_delta)
