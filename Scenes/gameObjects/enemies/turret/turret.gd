extends CharacterBody2D

@onready var hurtbox: Area2D = $hurtbox
@onready var sprite: Sprite2D = $Sprite2D
@onready var animation: AnimationPlayer = $AnimationPlayer
@export var bulletManager: Node2D

@export var bullet: PackedScene

var spriteMaterial: ShaderMaterial

@export var health: float
@export var maxHealth: float = 100
@export var shootSpeed: float = 0.5

@export var bulletSpeed: int = 400
@export var bulletDamage: float = .4


var damageAmount: float = 0

var shootCount: float = 0
var shooting = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	health = maxHealth
	damageAmount = 0
	hurtbox.hit_received.connect(hurtboxHitRecieved)
	spriteMaterial = sprite.material as ShaderMaterial

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	damageAmount = lerp(damageAmount,  1 - (health/maxHealth), 10 * delta)
	spriteMaterial.set_shader_parameter("damage_amount", damageAmount)
	if shooting:
		shootAtPlayer()

func hurtboxHitRecieved(hit: HitData):
	
	health -= hit.damage
	
	animation.play("hit")
	
	if health <= 0:
		death()
	

func death():
	queue_free()


func _on_shoot_timer_timeout() -> void:
	shootCount = shootSpeed

	print()
	
	if shooting: 
		shooting = false
		
	else:
		shooting = true

		
		
func shootAtPlayer():
	
	
	var playerPosition = get_tree().get_first_node_in_group("player").global_position
	
	var delta = get_physics_process_delta_time()

	shootCount -= delta
	shootCount = clamp(shootCount, 0, 100)
	
	if shootCount <= 0: 
		

		var bulletInstance = bullet.instantiate()
		bulletInstance.speed = bulletSpeed
		bulletInstance.global_position = global_position
		bulletInstance.direction = global_position.direction_to(playerPosition)
		bulletInstance.damage = bulletDamage
		bulletManager.add_child(bulletInstance)
		
		
		shootCount = shootSpeed
	
