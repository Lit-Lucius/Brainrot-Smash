extends CharacterBody2D
class_name Player # <--- ESTO lo convierte en una clase global

# --- VARIABLES DE NODOS VISUALES ---
@onready var sprite: Sprite2D = $Sprite2D 
@onready var anim_player: AnimationPlayer = $AnimationPlayer

# --- VARIABLES DE ESTADO Y ANIMACIÓN ---
var is_attacking: bool = false
var was_in_air: bool = false # Para detectar el momento exacto del aterrizaje (Land)

var facing: int = 1 # Por defecto mira a la derecha
var spawn_position: Vector2 # Variable nueva
@export var SPEED: int = 300
@export var JUMP_VELOCITY: float = -800.0
@export var bullet_escene: PackedScene 

@export var health: int = 100:
	set(value):
		health = value
		if healthbar: # Actualizamos la barra cada vez que cambie la vida
			healthbar.value = health

@onready var label: Label = $Label
@onready var multiplayer_synchronizer: MultiplayerSynchronizer = $MultiplayerSynchronizer
@onready var bullet_right_marker: Marker2D = $BulletRightMarker
@onready var bullet_left_marker: Marker2D = $BulletLeftMarker
@onready var healthbar: ProgressBar = $HealthBar


func _ready() -> void:
	pass

func _physics_process(delta: float) -> void:
	# 1. Gravedad: Se procesa para TODOS los clientes para evitar desincronías físicas
	if not is_on_floor():
		velocity += get_gravity() * delta

	# --- CONTROL LOCAL (INPUTS) ---
	if is_multiplayer_authority():
		if Input.is_action_just_pressed("test"):
			test()
			
		# Salto: Solo si presionas la tecla y estás tocando el piso
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = JUMP_VELOCITY
			
		# DETECCIÓN DE ATAQUES
		if Input.is_action_just_pressed("attack_normal"):
			check_attack_direction("normal")
			
		if Input.is_action_just_pressed("attack_special"):
			check_attack_direction("special")

		var direction := Input.get_axis("move_left", "move_right")
		if direction:
			velocity.x = direction * SPEED
			facing = 1 if direction > 0 else -1
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)

		move_and_slide()
	
		if Input.is_action_just_pressed("fire"):
			fire.rpc_id(1, facing)
	
	# --- ACTUALIZACIÓN VISUAL (Para todos los clientes) ---
	update_animations()

func update_animations() -> void:
	# Si los nodos visuales no están listos o no existen, salimos para evitar crashes
	if not sprite or not anim_player:
		return

	# Volteado horizontal basado en la dirección donde mira
	sprite.flip_h = (facing == -1)

	# PRIORIDAD 1: Si está atacando, el ataque manda. No interrumpimos.
	if is_attacking:
		return

	# PRIORIDAD 2: El Aterrizaje (Land)
	# Si tocamos el suelo en este frame pero en el frame anterior estábamos en el aire
	if is_on_floor() and was_in_air:
		was_in_air = false
		is_attacking = true # Usamos temporalmente el bloqueo para que se muestre la animación
		play_if_exists("Land")
		await anim_player.animation_finished
		is_attacking = false
		return # Cortamos aquí para que no salte inmediatamente a Idle/Run

	# PRIORIDAD 3: Lógica de Aire (Jump / Fall)
	if not is_on_floor():
		was_in_air = true # Registramos que está volando/cayendo
		if velocity.y < 0:
			play_if_exists("Jump")
		else:
			play_if_exists("Fall")
	
	# PRIORIDAD 4: Lógica de Suelo (Run / Idle)
	else:
		was_in_air = false
		if abs(velocity.x) > 0.1:
			play_if_exists("Run")
		else:
			play_if_exists("Idle")

# Función segura para reproducir animaciones que valida si existen en el hijo
func play_if_exists(anim_name: String) -> void:
	if anim_player.has_animation(anim_name):
		if anim_player.current_animation != anim_name:
			anim_player.play(anim_name)

func setup(data: Statics.PlayerData) -> void:
	name = str(data.id)
	label.text = data.name
	set_multiplayer_authority(data.id)
	multiplayer_synchronizer.set_multiplayer_authority(data.id)
	spawn_position = global_position
	
@rpc("any_peer")
func test() -> void:
	Debug.log("test")

@rpc("authority", "call_remote", "unreliable_ordered")
func send_position(pos: Vector2) -> void:
	global_position = pos

@rpc("any_peer", "call_local")
func fire(dir: int) -> void:
	if not multiplayer.is_server():
		return
		
	if not bullet_escene:
		return

	var bullet_inst = bullet_escene.instantiate()
	
	if dir > 0:
		bullet_inst.global_position = bullet_right_marker.global_position
		bullet_inst.rotation = 0
	else:
		bullet_inst.global_position = bullet_left_marker.global_position
		bullet_inst.rotation = PI
	
	get_tree().root.find_child("BulletSpawn", true, false).add_child(bullet_inst, true)
	
func receive_damage(amount: int):
	if not multiplayer.is_server():
		return
		
	health -= amount
	update_health_ui.rpc(health)
	
	if health <= 0:
		die()

@rpc("any_peer", "call_local", "reliable")
func update_health_ui(new_health: int):
	if multiplayer.get_remote_sender_id() != 1 and not multiplayer.is_server():
		return
	health = new_health

func die():
	if not multiplayer.is_server():
		return
	print(name, " ha muerto")
	health = 100
	respawn.rpc(spawn_position)

@rpc("any_peer", "call_local", "reliable")
func respawn(pos: Vector2):
	global_position = pos
	velocity = Vector2.ZERO 
	if healthbar:
		healthbar.value = 100
	health = 100
	
func check_attack_direction(type: String):
	var eje_h := Input.get_axis("move_left", "move_right")
	var eje_v := Input.get_axis("jump", "bend")

	var dir_label := "neutral"

	if eje_v < -0.5:
		dir_label = "arriba"
	elif eje_v > 0.5:
		dir_label = "abajo"
	elif abs(eje_h) > 0.5:
		dir_label = "lateral"
	
	send_attack_rpc.rpc(type, dir_label)

@rpc("any_peer", "call_local", "reliable")
func send_attack_rpc(type: String, dir: String):
	Debug.log("Jugador " + name + " ejecuta: " + type + " " + dir)
	
	is_attacking = true
	var anim_to_play = type + "_" + dir
	play_if_exists(anim_to_play)
	
	if anim_player.has_animation(anim_to_play):
		await anim_player.animation_finished
	
	is_attacking = false
