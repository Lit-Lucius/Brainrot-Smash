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

# --- CAPTURA DE INPUT ANTICIPADA CON TIEMPO DE GRACIA ---
func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return
		
	if event.is_action_pressed("attack_special") and not event.is_echo():
		
		# PRIMER TOQUE: Inicia la carga real si estás libre
		if not is_attacking and not is_charging:
			is_charging = true
			charge_time = 0.0
			Debug.log("Estocada: ¡Carga Iniciada! Mantén o espera para liberar...")
			get_viewport().set_input_as_handled() 
			return
			
		# SEGUNDO TOQUE MANUAL: Solo se permite si ya pasaron al menos 0.2 segundos de carga
		# Esto evita que el "rebote" físico del mismo botón cancele la carga al instante.
		if is_charging and charge_time > 0.2:
			disparar_estocada_cargada()
			get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	
	if bate_area:
		bate_area.scale.x = facing
	if estocada_area:
		estocada_area.scale.x = facing

	# Si la carga está activa, sumamos el tiempo de forma fluida
	if is_charging and is_multiplayer_authority():
		charge_time += delta
		
		# Si el jugador se pasa de los 4 segundos, se ejecuta automáticamente
		if charge_time >= 4.0:
			disparar_estocada_cargada()

func disparar_estocada_cargada() -> void:
	is_charging = false
	
	if charge_time > 4.0:
		charge_time = 4.0
		
	var damage_result = 10 + int((charge_time / 4.0) * 30)
	
	Debug.log("Cliente despacha estocada. Tiempo cargado: " + str(charge_time) + "s | Daño: " + str(damage_result))
	
	# Enviamos la orden de red
	send_attack_rpc.rpc("special", "neutral", damage_result)


func ejecutar_ataque_normal() -> void:
	send_attack_rpc.rpc("normal", "neutral", 15)


# --- RPC UNIFICADO CON PROTECCIÓN ---
@rpc("any_peer", "call_local", "reliable")
func send_attack_rpc(type: String, dir: String, damage_amount: int = 15):
	
	if type == "special":
		# PROTECCIÓN ANTI-PADRE: Si viene el paquete vacío del padre con el 15 por defecto, 
		# pero el personaje ya está atacando o procesando una estocada real, lo tiramos a la basura.
		if is_attacking and damage_amount == 15:
			return
			
		damage_for_current_attack = damage_amount
	else:
		damage_for_current_attack = 15
		
	is_attacking = true
	
	# ATAQUE NORMAL (Batazo)
	if type == "normal":
		var anim_to_play = "AtaqueBaseLateral"
		play_if_exists(anim_to_play)
		
		if anim_player != null and anim_player.has_animation(anim_to_play):
			await anim_player.animation_finished
		else:
			await get_tree().create_timer(0.25).timeout 
		
		if multiplayer.is_server():
			bate_area.monitoring = false
			
	# ATAQUE ESPECIAL (Estocada)
	elif type == "special":
		var sprite_visual = estocada_area.get_node_or_null("Sprite2D") if estocada_area else null
		if sprite_visual:
			sprite_visual.show() 
			
		if multiplayer.is_server() and estocada_area:
			estocada_area.monitoring = true
			print("Servidor activa estocada con el daño de red configurado en: ", damage_for_current_attack)
			
		await get_tree().create_timer(0.3).timeout
		
		if multiplayer.is_server() and estocada_area:
			estocada_area.monitoring = false
			
		if sprite_visual:
			sprite_visual.hide() 
			
	is_attacking = false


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
		
# --- DESACTIVACIÓN DE CONTROL DE PADRE ---
func ejecutar_ataque_especial() -> void:
	# Dejamos esta función completamente vacía (pass). 
	# Así, cuando el padre intente activar el ataque especial automático,
	# TungTungSahur ignorará al padre y usará su propio sistema de carga por tiempo.
	pass
