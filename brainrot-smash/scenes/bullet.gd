extends Area2D
class_name Bullet

@export var speed: int = 400

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if multiplayer.is_server(): # Solo el server cuenta el tiempo
		await get_tree().create_timer(5).timeout
		queue_free()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _physics_process(delta: float) -> void:
	var direction: Vector2 = global_transform.x
	global_position += direction * speed * delta
	
# En bullet.gd
func _on_body_entered(body: Node2D) -> void:
	# REGLA DE ORO: Solo el servidor decide si hay impacto
	if not multiplayer.is_server():
		return

	if body is Player:
		# Evitar que el jugador se dispare a sí mismo
		# Comparamos si el nombre del marker/player coincide (opcional pero recomendado)
		body.receive_damage(10, global_position)
		queue_free() # Al ser el servidor, esto la borrará en TODOS lados
