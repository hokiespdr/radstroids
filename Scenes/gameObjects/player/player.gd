extends CharacterBody2D

@export var bulletManager: Node 
@export var moveSpeed = 15
@export var drag = 10

var repairState = false
var targetScale = 1


@onready var camera = get_tree().get_first_node_in_group("camera")

@onready var nose = $Vertices/Nose
@onready var right = $Vertices/Right
@onready var left = $Vertices/Left

@onready var damageManager = $damageManager

# movement 1
var targetVelocity: Vector2 = Vector2.ZERO
var velocityAddition: Vector2 = Vector2.ZERO

var mousePosition: Vector2 = Vector2.ZERO
var shootTimer: int = 15
var lookAtPosition: Vector2 = Vector2.ZERO


func _physics_process(delta: float) -> void:
	
	if repairState:
		
		velocity = lerp(velocity, Vector2.ZERO, 5 * delta)
		
		camera.targetPosition = global_position	- Vector2(45, 0)
		camera.targetZoom = Vector2(3, 3)	
		camera.repairing = true
		camera.targetScale = .015

		
		if Input.is_action_just_pressed("repairMode"):
			
			repairState = !repairState
		
		return
	

	camera.repairing = false

	if Input.is_action_just_pressed("repairMode"):
		
		repairState = !repairState
		
	shootTimer -= 1
	shootTimer = clamp(shootTimer, 0, 1000)
	
	if shootTimer == 0 and Input.is_action_pressed("shoot"):
		shootTimer = 15
		bulletManager.spawnBullet($BulletSpawn.global_position, rotation)
	
	targetVelocity = getInputVector().normalized() * moveSpeed 
	velocity = lerp(velocity, targetVelocity, drag * delta)
	
	
	mousePosition = get_global_mouse_position()
	lookAtPosition = lerp(lookAtPosition, mousePosition, delta * 15)
	
	look_at(lookAtPosition)
	
	move_and_slide()


func getInputVector():
	var horizontal = (Input.get_action_strength("moveRight") - Input.get_action_strength("moveLeft"))
	var vertical = (Input.get_action_strength("moveDown") - Input.get_action_strength("moveUp"))
	return Vector2(horizontal, vertical)
	
func getBarycentric(p: Vector2) -> Vector3:
	var a = to_local(nose.global_position)
	var b = to_local(left.global_position)
	var c = to_local(right.global_position)

	var v0 = b - a
	var v1 = c - a
	var v2 = p - a

	var d00 = v0.dot(v0)
	var d01 = v0.dot(v1)
	var d11 = v1.dot(v1)
	var d20 = v2.dot(v0)
	var d21 = v2.dot(v1)

	var denom = d00 * d11 - d01 * d01

	if is_zero_approx(denom):
		return Vector3.ZERO

	var v = (d11 * d20 - d01 * d21) / denom
	var w = (d00 * d21 - d01 * d20) / denom
	var u = 1.0 - v - w

	return Vector3(u, v, w)


func registerHit(hitPosition: Vector2, damage: float):
	var sprite = $Sprite2D
	var local_hit = sprite.to_local(hitPosition)

	var uv = (local_hit / sprite.texture.get_size()) + Vector2(0.5, 0.5)

	if uv.x < 0.0 or uv.x > 1.0 or uv.y < 0.0 or uv.y > 1.0:
		return

	var current_damage = damageManager.get_damage(uv)

	if current_damage >= 0.85:
		return

	damageManager.take_damage(uv, damage)


func is_hole_at(hit_position: Vector2) -> bool:
	var local_hit = $Sprite2D.to_local(hit_position)

	var uv = (local_hit / $Sprite2D.texture.get_size()) + Vector2(0.5, 0.5)

	return damageManager.get_damage(uv) >= 0.85


func is_point_inside_ship(point: Vector2) -> bool:
	var local_point = to_local(point)
	var bary = getBarycentric(local_point)

	return bary.x >= 0.0 and bary.y >= 0.0 and bary.z >= 0.0


func find_next_intact_point(start_position: Vector2, travel_direction: Vector2) -> Variant:
	var step_size = 1.0
	var max_distance = 200.0
	var last_inside_point = start_position

	for distance in range(1, int(max_distance / step_size)):
		var point = start_position + travel_direction.normalized() * distance * step_size

		var local_point = to_local(point)
		var bary = getBarycentric(local_point)

		var inside = bary.x >= 0.0 and bary.y >= 0.0 and bary.z >= 0.0

		if not inside:
			break

		last_inside_point = point

	# Search backward from the opposite side
	for distance in range(0, int(max_distance / step_size)):
		var point = last_inside_point - travel_direction.normalized() * distance * step_size

		var sprite_local = $Sprite2D.to_local(point)
		var uv = (sprite_local / $Sprite2D.texture.get_size()) + Vector2(0.5, 0.5)

		if uv.x < 0.0 or uv.x > 1.0 or uv.y < 0.0 or uv.y > 1.0:
			continue

		var current_damage = damageManager.get_damage(uv)

		if current_damage < 0.85:
			return point

	return null

func get_ship_exit_point(start_position: Vector2, travel_direction: Vector2) -> Variant:
	var dir = travel_direction.normalized()
	var last_inside = start_position

	for i in range(1, 301):
		var point = start_position + dir * i

		var bary = getBarycentric(to_local(point))

		if bary.x < 0.0 or bary.y < 0.0 or bary.z < 0.0:
			return last_inside

		last_inside = point

	return null



	
