extends Camera2D

@onready var roomCenter: Vector2 = get_viewport().get_visible_rect().size / 2
var targetZoom: Vector2 = Vector2(1, 1)
var targetPosition: Vector2 
var repairing: bool = false
var targetScale: float = 1


func _ready() -> void:
	
	targetPosition = roomCenter
	zoom = targetZoom
	position = roomCenter

func _physics_process(delta: float) -> void:
	
	var real_delta = delta / Engine.time_scale

	if !repairing:
		targetPosition = roomCenter
		targetZoom = Vector2.ONE
		targetScale = 1

		
	Engine.time_scale = lerp(Engine.time_scale, targetScale, 7 * real_delta)

	zoom = lerp(zoom, targetZoom, 7 * real_delta)

	position = lerp(position, targetPosition, 7 * real_delta)
	
