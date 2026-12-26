extends CharacterBody2D

@export var bulletManager: Node 

@export_group("movement")
@export var maxSpeed = 200
@export var thrustSpeed = 125
@export var rotationSpeed = 10
@export var reverseForce = 30
@export var rotateDiminish = 400.0
@export var turretTurnSpeed = 10

var angularVelocity: float = 0.0

@export_group("physics")
@export var drag = 10
@export var rotationDrag = 3
@export var brakingForce: float = 3.0

var repairState = false
var inspectState = false
var targetScale = 1
var speed = 0

@onready var camera = get_tree().get_first_node_in_group("camera")

@onready var nose = $Vertices/Nose
@onready var right = $Vertices/Right
@onready var left = $Vertices/Left

@onready var turretSprite = $turretSprite
@onready var bodySprite = $bodySprite

@onready var damageManager = $damageManager

var shader_clock := 0.0

# movement 1
var targetVelocity: Vector2 = Vector2.ZERO

var mousePosition: Vector2 = Vector2.ZERO
var shootTimer: int = 15

var accelerationVector: Vector2 = Vector2.ZERO

func _ready():
	$outlineSprite.visible = false

	var sprite_size = bodySprite.texture.get_size()

	var nose_local = bodySprite.to_local(nose.global_position)
	var left_local = bodySprite.to_local(left.global_position)
	var right_local = bodySprite.to_local(right.global_position)

	var mat = bodySprite.material as ShaderMaterial

	mat.set_shader_parameter("nose_uv", nose_local / sprite_size + Vector2(0.5, 0.5))
	mat.set_shader_parameter("left_uv", left_local / sprite_size + Vector2(0.5, 0.5))
	mat.set_shader_parameter("right_uv", right_local / sprite_size + Vector2(0.5, 0.5))
	
func _process(delta: float) -> void:
	var mat = turretSprite.material as ShaderMaterial
	mat.set_shader_parameter("ship_texture", bodySprite.texture)
	mat.set_shader_parameter("ship_size", bodySprite.texture.get_size())
	mat.set_shader_parameter(
		"turret_offset",
		turretSprite.position - bodySprite.position
	)


	shader_clock += delta / Engine.time_scale

	mat = $outlineSprite.material as ShaderMaterial
	mat.set_shader_parameter("shader_time", shader_clock)
	



func _physics_process(delta: float) -> void:
	
	
	if inspectState:


		turretSprite.rotation = lerp_angle(turretSprite.rotation, deg_to_rad(90), 5 * (delta / Engine.time_scale))
		
		
		$outlineSprite.visible = true

		
		if repairState:
			
	
			
			camera.repairing = true
			camera.targetPosition = global_position	- Vector2(45, 0)
			camera.targetZoom = Vector2(4.5, 4.5)	
			camera.targetScale = 0.001
			
			
			if Input.is_action_just_pressed("openInventory"):
				repairState = !repairState
			
			return

		else:
			
			camera.repairing = true
			camera.targetPosition = global_position	
			camera.targetZoom = Vector2(3, 3)	
			camera.targetScale = 0.001
		
		if Input.is_action_just_pressed("repairMode"):
			inspectState = !inspectState
		if Input.is_action_just_pressed("openInventory"):
			repairState = !repairState
		
		return
	
	camera.repairing = false
	
	$outlineSprite.visible = false


	if Input.is_action_just_pressed("repairMode"):
		
			inspectState = !inspectState

		
	shootTimer -= 1
	shootTimer = clamp(shootTimer, 0, 1000)

	if shootTimer == 0 and Input.is_action_pressed("shoot"):
		shootTimer = 15
		bulletManager.spawnBullet($turretSprite/BulletSpawn.global_position, global_position.direction_to(get_global_mouse_position()))

	# turret rotation stuff
	$turretSprite.look_at(get_global_mouse_position())
	$turretSprite.rotation_degrees += 90


	# player movement

	handleRotation(delta)
	handleMovement()


	velocity += accelerationVector * delta
	velocity *= exp(-drag * delta)

	if velocity.length() > maxSpeed:
		velocity = velocity.normalized() * maxSpeed	


	move_and_slide()

func handleRotation(delta: float) -> void:
	var rotationInput = Input.get_axis("moveLeft", "moveRight")

	var speedFactor = lerp(1.7, 0.3, clamp(velocity.length() / rotateDiminish, 0.0, 1.0))
	
	if rotationInput != 0:
		angularVelocity += rotationInput * rotationSpeed * speedFactor * delta

	angularVelocity *= exp(-rotationDrag * delta)

	rotation += angularVelocity * delta

func handleMovement():
	accelerationVector = Vector2.ZERO
	
	if Input.is_action_pressed("moveUp"):
		accelerationVector += Vector2.RIGHT.rotated(rotation) * thrustSpeed
	
	if Input.is_action_pressed("moveDown"):
		accelerationVector -= Vector2.RIGHT.rotated(rotation) * reverseForce


func getInputVector():
	var turning = (Input.get_action_strength("moveRight") - Input.get_action_strength("moveLeft"))
	var thrusting = (Input.get_action_strength("moveDown") - Input.get_action_strength("moveUp"))
	return Vector2(turning, thrusting)
	
func getBarycentric(world_point: Vector2) -> Vector3:
	# Convert the world-space collision point into Vertices-local space.
	var p = $Vertices.to_local(world_point)

	# Marker positions are already in Vertices-local space.
	var a = nose.position
	var b = left.position
	var c = right.position

	var v0 = b - a
	var v1 = c - a
	var v2 = p - a

	var d00 = v0.dot(v0)
	var d01 = v0.dot(v1)
	var d11 = v1.dot(v1)
	var d20 = v2.dot(v0)
	var d21 = v2.dot(v1)

	var denom = d00 * d11 - d01 * d01

	if abs(denom) < 0.000001:
		return Vector3(-1.0, -1.0, -1.0)

	var v = (d11 * d20 - d01 * d21) / denom
	var w = (d00 * d21 - d01 * d20) / denom
	var u = 1.0 - v - w

	var bary = Vector3(u, v, w)

	# Allow tiny errors along the triangle boundary.
	const EPSILON = 0.02

	if bary.x < -EPSILON or bary.y < -EPSILON or bary.z < -EPSILON:
		return Vector3(-1.0, -1.0, -1.0)

	# Clamp small negative values to zero.
	bary.x = maxf(bary.x, 0.0)
	bary.y = maxf(bary.y, 0.0)
	bary.z = maxf(bary.z, 0.0)

	return bary / (bary.x + bary.y + bary.z)

func registerHit(hitPosition: Vector2, damage: float):
	print("Collision world position: ", hitPosition)
	print("Player local position: ", to_local(hitPosition))
	print("Player global position: ", global_position)

	var bary = getBarycentric(hitPosition)
	print("Barycentric: ", bary)
	
	if bary.x < 0.0 or bary.y < 0.0 or bary.z < 0.0:
		print("Hit outside triangle: ", bary)
		return

	print("Hit registered: ", bary)

	var current_damage = damageManager.get_damage(bary)

	if current_damage >= 0.85:
		var interior = damageManager.find_intact_interior(bary)

		if interior == null:
			return

		bary = interior
	var side = "CENTER"

	if bary.y > bary.z + 0.05:
		side = "LEFT"
	elif bary.z > bary.y + 0.05:
		side = "RIGHT"

	print("Damage side: ", side)
	print("Damage grid position: ", damageManager.barycentric_to_grid(bary))

	damageManager.take_damage(bary, damage)

	damageManager.take_damage(bary, damage)

func is_hole_at(hit_position: Vector2) -> bool:
	var bary = getBarycentric(hit_position)

	if bary.x < 0.0 or bary.y < 0.0 or bary.z < 0.0:
		return false

	return damageManager.get_damage(bary) >= 0.85

func is_point_inside_ship(point: Vector2) -> bool:
	var bary = getBarycentric(point)

	return (
		bary.x >= 0.0
		and bary.y >= 0.0
		and bary.z >= 0.0
	)

func find_next_intact_point(start_position: Vector2, travel_direction: Vector2) -> Variant:
	var dir = travel_direction.normalized()
	var step_size = 1.0
	var max_distance = 200.0

	for i in range(1, int(max_distance / step_size) + 1):
		var point = start_position + dir * float(i) * step_size

		var bary = getBarycentric(point)

		if bary.x < 0.0 or bary.y < 0.0 or bary.z < 0.0:
			return null

		if damageManager.get_damage(bary) < 0.85:
			return point

	return null
	
	

func get_ship_exit_point(start_position: Vector2, travel_direction: Vector2) -> Variant:
	var dir = travel_direction.normalized()
	var last_inside = start_position

	for i in range(1, 301):
		var point = start_position + dir * i

		var bary = getBarycentric(point)

		if bary.x < 0.0 or bary.y < 0.0 or bary.z < 0.0:
			return last_inside

		last_inside = point

	return null
