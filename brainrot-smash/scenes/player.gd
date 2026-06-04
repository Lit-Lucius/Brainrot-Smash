extends CharacterBody2D
class_name Player

var facing: int = 1
var spawn_position: Vector2
@export var SPEED: int = 300
@export var JUMP_VELOCITY: float = -800.0
@export var stocks: int = 3
@export var health: int = 100:
	set(value):
		health = value
		if healthbar:
			healthbar.value = health

@onready var label: Label = $Label
@onready var multiplayer_synchronizer: MultiplayerSynchronizer = $MultiplayerSynchronizer
@onready var bullet_right_marker: Marker2D = $BulletRightMarker
@onready var bullet_left_marker: Marker2D = $BulletLeftMarker
@onready var healthbar: ProgressBar = $HealthBar
@onready var stocks_label: Label = $StocksLabel
@onready var sprite: Sprite2D = $Sprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var melee_hitbox: Area2D = $MeleeHitbox

var _melee_cooldown: bool = false
var _attack_dir: int = 1
var _melee_hit_bodies: Array = []
const DEATH_ZONE_Y: float = 500.0
const KNOCKBACK_X: float = 520.0
const KNOCKBACK_Y: float = -130.0


func _ready() -> void:
	melee_hitbox.body_entered.connect(_on_melee_body_entered)


func _physics_process(delta: float) -> void:
	# Animaciones corren para TODOS los jugadores (usa velocity sincronizado)
	_update_animation()

	if not is_multiplayer_authority():
		return

	if Input.is_action_just_pressed("test"):
		test()

	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	if Input.is_action_just_pressed("attack_normal") or Input.is_action_just_pressed("fire") \
			or Input.is_action_just_pressed("attack_special"):
		if not _is_attack_playing():
			animation_player.play("Attack")
		if multiplayer.is_server():
			_trigger_melee(facing)
		else:
			_trigger_melee.rpc_id(1, facing)

	var direction := Input.get_axis("move_left", "move_right")
	if direction:
		velocity.x = direction * SPEED
		facing = 1 if direction > 0 else -1
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()

	if global_position.y > DEATH_ZONE_Y:
		if multiplayer.is_server():
			_fell_off_stage()
		else:
			_fell_off_stage.rpc_id(1)


func _is_attack_playing() -> bool:
	return animation_player.current_animation == "Attack" and animation_player.is_playing()


func _update_animation() -> void:
	# Flip basado en velocity.x (está sincronizado vía MultiplayerSynchronizer)
	if abs(velocity.x) > 10:
		sprite.flip_h = velocity.x < 0

	if _is_attack_playing():
		return

	# Para el authority usamos is_on_floor(); para observadores usamos velocity.y
	var grounded: bool
	if is_multiplayer_authority():
		grounded = is_on_floor()
	else:
		grounded = abs(velocity.y) < 50.0

	if not grounded:
		if velocity.y < 0:
			animation_player.play("Jump")
		else:
			animation_player.play("Fall")
	elif abs(velocity.x) > 10:
		animation_player.play("Run")
	else:
		animation_player.play("Idle")


func setup(data: Statics.PlayerData) -> void:
	name = str(data.id)
	label.text = data.name
	set_multiplayer_authority(data.id)
	multiplayer_synchronizer.set_multiplayer_authority(data.id)
	spawn_position = global_position
	if "match_stocks" in Game:
		stocks = Game.match_stocks
	else:
		stocks = 3
	update_stocks_ui()
	add_to_group("players")


@rpc("any_peer")
func test() -> void:
	Debug.log("test")


@rpc("any_peer")
func _fell_off_stage() -> void:
	if not multiplayer.is_server():
		return
	die()


@rpc("any_peer")
func _trigger_melee(dir: int) -> void:
	if not multiplayer.is_server():
		return
	if _melee_cooldown:
		return
	_execute_melee(dir)


func _execute_melee(dir: int) -> void:
	_melee_cooldown = true
	_attack_dir = dir
	_melee_hit_bodies.clear()

	# Comprobación por posición: confiable independiente del timing de físicas
	for body in get_tree().get_nodes_in_group("players"):
		if body == self:
			continue
		var diff: Vector2 = body.global_position - global_position
		# El body debe estar en la dirección del golpe y dentro del rango
		if diff.x * dir > 0 and abs(diff.x) < 160.0 and abs(diff.y) < 100.0:
			_try_hit(body)

	# Area2D activa durante el swing para capturar jugadores que entren al rango
	melee_hitbox.position.x = 70.0 * dir
	melee_hitbox.monitoring = true
	await get_tree().create_timer(0.45).timeout
	melee_hitbox.monitoring = false
	_melee_hit_bodies.clear()
	await get_tree().create_timer(0.65).timeout
	_melee_cooldown = false


func _on_melee_body_entered(body: Node2D) -> void:
	if not multiplayer.is_server():
		return
	_try_hit(body)


func _try_hit(body: Node2D) -> void:
	if body is Player and body != self and body not in _melee_hit_bodies:
		_melee_hit_bodies.append(body)
		body.receive_damage(20, _attack_dir)


@rpc("authority", "call_remote", "unreliable_ordered")
func send_position(pos: Vector2) -> void:
	global_position = pos


func receive_damage(amount: int, knockback_dir: int = 0) -> void:
	if not multiplayer.is_server():
		return
	health -= amount
	update_health_ui.rpc(health)
	if knockback_dir != 0:
		apply_knockback.rpc(knockback_dir)
	if health <= 0:
		die()


@rpc("any_peer", "call_local", "reliable")
func apply_knockback(dir: int) -> void:
	velocity.x = dir * KNOCKBACK_X
	velocity.y = KNOCKBACK_Y
	animation_player.play("Fall")


@rpc("any_peer", "call_local", "reliable")
func update_health_ui(new_health: int) -> void:
	if multiplayer.get_remote_sender_id() != 1 and not multiplayer.is_server():
		return
	health = new_health


func die() -> void:
	if not multiplayer.is_server():
		return
	stocks -= 1
	print(name, " ha muerto. Vidas restantes: ", stocks)
	if stocks > 0:
		health = 100
		update_health_ui.rpc(health)
		respawn.rpc(spawn_position, stocks)
		return
	if get_tree().root.has_node("Main"):
		var main_node = get_tree().root.get_node("Main")
		if main_node.has_method("player_eliminated"):
			main_node.player_eliminated(self.name)


@rpc("any_peer", "call_local", "reliable")
func respawn(pos: Vector2, current_stocks: int = 3) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	if healthbar:
		healthbar.value = 100
	health = 100
	stocks = current_stocks
	update_stocks_ui()


func update_stocks_ui() -> void:
	if stocks_label:
		stocks_label.text = "❤️ x " + str(stocks)
