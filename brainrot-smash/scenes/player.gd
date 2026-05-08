extends CharacterBody2D
class_name Player # <--- ESTO lo convierte en una clase global

var facing: int = 1 # Por defecto mira a la derecha
var spawn_position: Vector2 # Variable nueva
@export var SPEED: int = 300
@export var JUMP_VELOCITY: float = -800.0
@export var bullet_escene: PackedScene 
# En la parte superior con las otras variables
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
	
	if not is_multiplayer_authority():
		return
	#test
	if  Input.is_action_just_pressed("test"):
		test()
		
	# 1. Gravedad: Si no estás en el suelo, caes
	if not is_on_floor():
		velocity += get_gravity() * delta

	# 2. Salto: Solo si presionas la tecla y estás tocando el piso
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
		# ACTUALIZAMOS HACIA DÓNDE MIRA
		facing = 1 if direction > 0 else -1

		# Opcional: Voltear visualmente al personaje (Sprite o Icon)
		# $Icon.flip_h = direction < 0 
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	# 4. LA MAGIA: Mueve el cuerpo y maneja las colisiones
	move_and_slide()
	
	# En el _physics_process, cuando presionas disparar:
	if Input.is_action_just_pressed("fire"):
		fire.rpc_id(1, facing) # Enviamos nuestra dirección al servidor
	
	# send_position.rpc(global_position)
	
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
	
	# ELEGIMOS EL MARKER SEGÚN LA DIRECCIÓN
	if dir > 0:
		bullet_inst.global_position = bullet_right_marker.global_position
		bullet_inst.rotation = 0
	else:
		bullet_inst.global_position = bullet_left_marker.global_position
		bullet_inst.rotation = PI # 180 grados para que mire a la izquierda
	
	get_tree().root.find_child("BulletSpawn", true, false).add_child(bullet_inst, true)
	
func receive_damage(amount: int):
	if not multiplayer.is_server():
		return
		
	health -= amount
	# El servidor le avisa a TODO EL MUNDO (incluido él mismo) la nueva vida
	update_health_ui.rpc(health)
	
	if health <= 0:
		die()

# Cambiamos "authority" por "any_peer"
@rpc("any_peer", "call_local", "reliable")
func update_health_ui(new_health: int):
	# ¡SEGURIDAD IMPORTANTE! 
	# Solo aceptamos el cambio si el que envió el RPC es el Servidor (ID 1)
	if multiplayer.get_remote_sender_id() != 1 and not multiplayer.is_server():
		return
		
	health = new_health
	# Esto activará el 'set(value)' de tu variable health y actualizará la barra

func die():
	# Solo el servidor decide quién muere
	if not multiplayer.is_server():
		return
		
	print(name, " ha muerto")
	
	# Restauramos la vida internamente en el servidor
	health = 100
	
	# Mandamos un RPC para que todos vean al jugador volver a su sitio
	# y que la barrita de vida se resetee en todas las pantallas
	respawn.rpc(spawn_position)

@rpc("any_peer", "call_local", "reliable")
func respawn(pos: Vector2):
	global_position = pos
	# Resetear la velocidad para que no aparezca "volando" si murió cayendo
	velocity = Vector2.ZERO 
	# Actualizar la UI localmente
	if healthbar:
		healthbar.value = 100
	health = 100
	
func check_attack_direction(type: String):
	var eje_h := Input.get_axis("move_left", "move_right")
	var eje_v := Input.get_axis("jump", "bend")

	var dir_label := "neutral"

	# Prioridad: Arriba/Abajo suelen mandar en Smash
	if eje_v < -0.5:
		dir_label = "arriba"
	elif eje_v > 0.5:
		dir_label = "abajo"
	elif abs(eje_h) > 0.5:
		dir_label = "lateral"
	
	# Llamamos al RPC para que todos vean el print (o la animación mañana)
	send_attack_rpc.rpc(type, dir_label)

@rpc("any_peer", "call_local", "reliable")
func send_attack_rpc(type: String, dir: String):
	# Esto lo verán todos en la consola
	Debug.log("Jugador " + name + " ejecuta: " + type + " " + dir)

	# Mañana aquí harás: 
	# animation_player.play(type + "_" + dir)
