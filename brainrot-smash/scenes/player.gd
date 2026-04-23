extends CharacterBody2D
class_name Player # <--- ESTO lo convierte en una clase global

@export var SPEED: int = 300
@export var JUMP_VELOCITY: float = -400.0
@onready var label: Label = $Label
@onready var multiplayer_synchronizer: MultiplayerSynchronizer = $MultiplayerSynchronizer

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

	# 3. Movimiento Horizontal: Usamos las flechas del teclado por defecto
	var direction := Input.get_axis("move_left", "move_right")
	if direction:
		velocity.x = direction * SPEED
	else:
		# Frenado suave para que no se detenga en seco
		velocity.x = move_toward(velocity.x, 0, SPEED)

	# 4. LA MAGIA: Mueve el cuerpo y maneja las colisiones
	move_and_slide()
	
	# send_position.rpc(global_position)
	
func setup(data: Statics.PlayerData) -> void:
	name = str(data.id)
	label.text = data.name
	set_multiplayer_authority(data.id,false)
	multiplayer_synchronizer.set_multiplayer_authority(data.id,false)

@rpc("any_peer")
func test() -> void:
	Debug.log("test")

@rpc("authority", "call_remote", "unreliable_ordered")
func send_position(pos: Vector2) -> void:
	global_position = pos
	
	
	
