extends CharacterBody2D
class_name Player # <--- ESTO lo convierte en una clase global

const SPEED = 300.0
const JUMP_VELOCITY = -400.0

func _physics_process(delta: float) -> void:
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
	
func _setup(data: Statics.PlayerData) -> void:
	name = str(data.id)
