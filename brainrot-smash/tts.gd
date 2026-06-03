extends Player

@onready var bate_area: Area2D = $BateArea

func _ready() -> void:
	super._ready() 
	Debug.log("TungTungSahur listo y enlazado correctamente.")
	
	if multiplayer.is_server():
		bate_area.body_entered.connect(_on_bate_body_entered)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if bate_area:
		bate_area.scale.x = facing

# --- AQUÍ INTERCEPTAMOS EL ATAQUE NORMAL ---
func ejecutar_ataque_normal() -> void:
	# En vez de disparar como el padre, TungTung llama a su batazo
	# Le pasamos "normal" y "neutral" como parámetros de compatibilidad
	send_attack_rpc.rpc("normal", "neutral")

@rpc("any_peer", "call_local", "reliable")
func send_attack_rpc(type: String, dir: String):
	if type == "special":
		return
		
	Debug.log("Jugador TungTungSahur " + name + " ejecuta melee: " + type + " " + dir)
	
	is_attacking = true
	var anim_to_play = "AtaqueBaseLateral"
	play_if_exists(anim_to_play)
	
	# Simplemente esperamos a que la animación termine su ciclo visual completo
	if anim_player != null and anim_player.has_animation(anim_to_play):
		await anim_player.animation_finished
	else:
		# Respaldo por si no encuentra la animación
		await get_tree().create_timer(0.25).timeout 
	
	# Aseguramos que la hitbox quede apagada al terminar la acción por si acaso
	if multiplayer.is_server():
		bate_area.monitoring = false
		
	is_attacking = false

func _on_bate_body_entered(body: Node2D) -> void:
	if body == self:
		return
		
	if body.has_method("receive_damage"):
		print("¡BATAZO DE TUNG TUNG! Golpeado: ", body.name)
		body.receive_damage(15, global_position)
		

# Función que llamará la animación para ACTIVAR el golpe
func encender_hitbox_bate() -> void:
	if multiplayer.is_server() and bate_area:
		bate_area.monitoring = true
		print("Hitbox del bate: ACTIVADA")

# Función que llamará la animación para DESACTIVAR el golpe
func apagar_hitbox_bate() -> void:
	if multiplayer.is_server() and bate_area:
		bate_area.monitoring = false
		print("Hitbox del bate: DESACTIVADA")
