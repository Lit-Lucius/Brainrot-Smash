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

	if not is_attacking and not is_charging:
		is_charging = true
		is_attacking = true 
		charge_time = 0.0
		
		velocity.x = 0 
		
		Debug.log("Estocada: ¡Carga e is_attacking iniciados!")
		play_if_exists("Carga")
		return

	if is_charging:
		disparar_estocada_cargada()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	
	if is_charging and not is_attacking:
		is_charging = false
		charge_time = 0.0
		return
	
	if bate_area:
		bate_area.position.x = abs(bate_area.position.x) * facing
	if estocada_area:
		estocada_area.position.x = abs(estocada_area.position.x) * facing

	# La física de la carga sigue igual...
	if is_charging and is_multiplayer_authority():
		charge_time += delta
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
	var direccion_red = "left" if facing == -1 else "neutral"
	send_attack_rpc.rpc("normal", direccion_red, 15)


@rpc("any_peer", "call_local", "reliable")
func send_attack_rpc(type: String, dir: String, damage_amount: int = 15):
	is_attacking = true
	
	if type == "normal":
		damage_for_current_attack = 15 
		

		if dir == "left" or facing == -1:
			facing = -1
		else:
			facing = 1
			
		if bate_area:
			bate_area.position.x = abs(bate_area.position.x) * facing
		
		var anim_to_play = "AtaqueBaseLateral"
		play_if_exists(anim_to_play)
		
		if anim_player != null and anim_player.has_animation(anim_to_play):
			await anim_player.animation_finished
		else:
			await get_tree().create_timer(0.25).timeout 
			
	elif type == "special":
		damage_for_current_attack = damage_amount
		
		var anim_to_play = "Estocada"
		play_if_exists(anim_to_play)
		
		if anim_player != null and anim_player.has_animation(anim_to_play):
			await anim_player.animation_finished
		else:
			await get_tree().create_timer(0.3).timeout
			if multiplayer.is_server():
				set_hitbox_monitoring("EstocadaArea", false)
			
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
