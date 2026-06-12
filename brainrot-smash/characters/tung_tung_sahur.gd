extends Player

@onready var bate_area: Area2D = $BateArea
@onready var estocada_area: Area2D = $EstocadaArea

# --- VARIABLES PARA EL ATAQUE CARGADO ---
var charge_time: float = 0.0
var is_charging: bool = false
var damage_for_current_attack: int = 10 

func _ready() -> void:
	super._ready() 
	Debug.log("TungTungSahur listo y enlazado correctamente.")
	
	if multiplayer.is_server():
		bate_area.body_entered.connect(_on_bate_body_entered)
		if estocada_area:
			estocada_area.body_entered.connect(_on_estocada_body_entered)

func ejecutar_ataque_especial() -> void:
	if not is_multiplayer_authority():
		return

	# PRIMER TOQUE: Inicia la carga real
	if not is_attacking and not is_charging:
		is_charging = true
		is_attacking = true # <-- ACTIVAMOS EL ESCUDO AQUÍ
		charge_time = 0.0
		
		# Forzamos a que el personaje se detenga en seco al cargar
		velocity.x = 0 
		
		Debug.log("Estocada: ¡Carga e is_attacking iniciados!")
		play_if_exists("Carga")
		return

	# SEGUNDO TOQUE: Si ya estaba cargando, suelta el golpe
	if is_charging:
		disparar_estocada_cargada()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	
	if bate_area:
		bate_area.scale.x = facing
	if estocada_area:
		estocada_area.scale.x = facing

	# La física solo acumula el tiempo de fondo y maneja el límite automático
	if is_charging and is_multiplayer_authority():
		charge_time += delta
		
		# Quitando 'play_if_exists("Carga")' de aquí evitamos el spam en la física.
		# La animación ya fue encendida al presionar el botón y se quedará en loop 
		# SIEMPRE Y CUANDO en player.gd protejas que el 'Idle/Run' no la pisen.
		
		if charge_time >= 4.0:
			disparar_estocada_cargada()

func disparar_estocada_cargada() -> void:
	is_charging = false
	
	if charge_time > 4.0:
		charge_time = 4.0
		
	var damage_result = 10 + int((charge_time / 4.0) * 30)
	Debug.log("Cliente despacha estocada. Tiempo cargado: " + str(charge_time) + "s | Daño: " + str(damage_result))
	
	send_attack_rpc.rpc("special", "neutral", damage_result)


func ejecutar_ataque_normal() -> void:
	send_attack_rpc.rpc("normal", "neutral", 15)


@rpc("any_peer", "call_local", "reliable")
func send_attack_rpc(type: String, dir: String, damage_amount: int = 15):
	is_attacking = true
	
	# --- UN SOLO BLOQUE PARA EL ATAQUE NORMAL ---
	if type == "normal":
		damage_for_current_attack = 15 
		
		var anim_to_play = "AtaqueBaseLateral"
		play_if_exists(anim_to_play)
		
		if anim_player != null and anim_player.has_animation(anim_to_play):
			await anim_player.animation_finished
		else:
			await get_tree().create_timer(0.25).timeout 
		
		if multiplayer.is_server():
			bate_area.monitoring = false
			
	# --- UN SOLO BLOQUE PARA EL ATAQUE ESPECIAL ---
	elif type == "special":
		# Seteamos el daño dinámico que calculó el cliente directamente aquí
		damage_for_current_attack = damage_amount
		
		# --- NUEVO: Ejecutar la animación de impacto de la Estocada por red ---
		var anim_to_play = "Estocada"
		play_if_exists(anim_to_play)
		
		var sprite_visual = estocada_area.get_node_or_null("Sprite2D") if estocada_area else null
		if sprite_visual:
			sprite_visual.show() 
			
		if multiplayer.is_server() and estocada_area:
			estocada_area.monitoring = true
			print("Servidor activa estocada con daño: ", damage_for_current_attack)
			
		# Ventana de tiempo activa del golpe / Duración de la animación
		if anim_player != null and anim_player.has_animation(anim_to_play):
			await anim_player.animation_finished
		else:
			await get_tree().create_timer(0.3).timeout
		
		if multiplayer.is_server() and estocada_area:
			box_desactivada_segura()
			
		if sprite_visual:
			sprite_visual.hide() 
			
	is_attacking = false

# Función auxiliar para apagar colisiones de manera limpia en el server
func box_desactivada_segura() -> void:
	if estocada_area:
		estocada_area.monitoring = false

# --- RPC AUXILIAR DE RESPALDO (Opcional) ---
@rpc("any_peer", "call_remote", "unreliable")
func avisar_animacion_carga() -> void:
	play_if_exists("Carga")


# --- SEÑALES DE IMPACTO ---

func _on_bate_body_entered(body: Node2D) -> void:
	if body == self:
		return
	if body.has_method("receive_damage"):
		body.receive_damage(15, global_position)

func _on_estocada_body_entered(body: Node2D) -> void:
	if body == self:
		return
	if body.has_method("receive_damage"):
		print("¡ESTOCADA DETECTADA POR EL SERVIDOR! Daño dinámico aplicado: ", damage_for_current_attack)
		body.receive_damage(damage_for_current_attack, global_position)


# --- SEÑALES DEL ANIMATION PLAYER ---

func encender_hitbox_bate() -> void:
	if multiplayer.is_server() and bate_area:
		bate_area.monitoring = true

func apagar_hitbox_bate() -> void:
	if multiplayer.is_server() and bate_area:
		bate_area.monitoring = false
