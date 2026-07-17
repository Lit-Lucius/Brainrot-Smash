extends CharacterBody2D
class_name Player

@onready var sfx_player: AudioStreamPlayer2D = $SFXPlayer

@export var sfx_damage: AudioStream
@export var sfx_charge: AudioStream
@export var sfx_attack_normal: AudioStream
@export var sfx_attack_special: AudioStream

# =============================================================================
# --- SEÑALES E INTERFAZ (UI) ---
# =============================================================================
signal damage_updated(new_damage: int)
signal stocks_updated(new_stocks: int)

@export var stocks: int = 3
var damage_percent: int = 0
@export var health: int = 100:
	set(value):
		health = value
		if healthbar:
			healthbar.value = health
@export var is_dummy: bool = false

# =============================================================================
# --- VARIABLES DE NODOS (Referencias) ---
# =============================================================================
@onready var sprite: Sprite2D = $Sprite2D 
@onready var anim_player: AnimationPlayer = $AnimationPlayer

# =============================================================================
# --- VARIABLES DE RED CON ACTUALIZACIÓN REACTIVA ---
# =============================================================================
@export var player_id_net: int = 1:
	set(value):
		player_id_net = value
		# Esperamos un cuadro para asegurar que el nodo Label ya exista en el árbol
		if is_inside_tree():
			actualizar_visual_jugador()

@export var player_name_string: String = "":
	set(value):
		player_name_string = value
		if is_inside_tree():
			actualizar_visual_jugador()

@onready var label: Label = $Label
@onready var stocks_label: Label = $StocksLabel
@onready var healthbar: ProgressBar = $HealthBar
@onready var multiplayer_synchronizer: MultiplayerSynchronizer = $MultiplayerSynchronizer

# =============================================================================
# --- VARIABLES DE MOVIMIENTO, FÍSICAS Y ESTADO ---
# =============================================================================
@export var SPEED: int = 300
@export var JUMP_VELOCITY: float = -550.0

# --- CONFIGURACIÓN DE SALTOS (Ajustable por personaje) ---
@export var DOUBLE_JUMP_VELOCITY: float = -350.0 
@export var max_jumps: int = 1 

var jumps_left: int = 0
@export var facing: int = 1         # Dirección actual: 1 = Derecha, -1 = Izquierda
var spawn_position: Vector2        # Almacena el punto de inicio para los respawns
var _last_position: Vector2 = Vector2.ZERO 

var is_attacking: bool = false
var is_stunned: bool = false
var _dropping_through: bool = false
var _damage_lock: bool = false 

var charge_time: float = 0.0
var is_charging: bool = false
var damage_for_current_attack: int = 10 

var anim_idle: String = "Idle"
var anim_run: String = "Run"
var anim_jump: String = "Jump"
var anim_fall: String = "Fall"
var anim_ataque_normal: String = "AtaqueBaseLateral"
var anim_carga_especial: String = "Carga"
var anim_disparo_especial: String = "Estocada"
@export var dano_base_normal: int = 15
@export var dano_min_especial: int = 10
@export var dano_max_bono_especial: int = 30

var _combo_step: int = 0
var _combo_active: bool = false   
var _combo_buffered: bool = false

# =============================================================================
# --- CICLO DE VIDA Y PROCESO FÍSICO ---
# =============================================================================

## [EJECUCIÓN: Todos / Local] Se ejecuta al instanciar el nodo. 
func _ready() -> void:
	set_collision_mask_value(2, true)
	if healthbar: healthbar.visible = false
	if stocks_label: stocks_label.visible = false
	
	# Forzamos la primera pasada visual
	actualizar_visual_jugador()
	
	# En tu func _ready():
	if label:
		# Activamos un contorno grueso de pixel art
		label.add_theme_constant_override("outline_size", 4) # Grosor del borde
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1.0)) # Negro sólido


func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority() and not is_dummy:
		var current_pos := global_position
		var raw_velocity = (current_pos - _last_position) / delta
		velocity.x = raw_velocity.x
		velocity.y = lerp(velocity.y, raw_velocity.y, 0.5) 
		_last_position = current_pos
		update_animations()
		return

	_last_position = global_position 
	
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		jumps_left = max_jumps

	if not is_dummy:
		if Input.is_action_just_pressed("jump"):
			if is_on_floor():
				velocity.y = JUMP_VELOCITY
			elif jumps_left > 0:
				velocity.y = DOUBLE_JUMP_VELOCITY
				jumps_left -= 1

		if Input.is_action_just_pressed("bend") and is_on_floor() and not _dropping_through and not is_attacking:
			_do_drop_through()

		if Input.is_action_just_pressed("attack_normal"):
			ejecutar_ataque_normal() 
			
		if Input.is_action_just_pressed("attack_special"):
			ejecutar_ataque_especial() 

		if is_charging and not is_attacking:
			is_charging = false
			charge_time = 0.0
			return

		if is_charging and is_multiplayer_authority():
			charge_time += delta
			if charge_time >= 4.0:
				disparar_ataque_especial_cargado()

		if not is_stunned:
			var direction := Input.get_axis("move_left", "move_right")
			if direction:
				velocity.x = direction * SPEED
				facing = 1 if direction > 0 else -1
			else:
				velocity.x = move_toward(velocity.x, 0, SPEED)
		else:
			if is_on_floor():
				velocity.x = move_toward(velocity.x, 0, SPEED * delta * 10)
	else:
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0, SPEED * delta * 10)

	move_and_slide()
	update_animations()

# =============================================================================
# --- CONTROL VISUAL Y ANIMACIONES ---
# =============================================================================

func update_animations() -> void:
	if not sprite or not anim_player: return
	
	sprite.flip_h = (facing == -1)
	if has_node("AttackPivot"):
		get_node("AttackPivot").scale.x = facing

	if is_attacking: return

	var en_el_suelo: bool = is_on_floor() if is_multiplayer_authority() else abs(velocity.y) < 50.0

	if not en_el_suelo:
		if velocity.y < -10.0: play_if_exists(anim_jump)
		else: play_if_exists(anim_fall)
	else:
		if abs(velocity.x) > 10.0: play_if_exists(anim_run)
		else: play_if_exists(anim_idle)


func play_if_exists(anim_name: String) -> void:
	if anim_player == null: return
	if anim_player.has_animation(anim_name):
		if anim_player.current_animation != anim_name:
			anim_player.play(anim_name)

# =============================================================================
# --- COMPORTAMIENTOS DE COMBATE CENTRALIZADOS ---
# =============================================================================

func ejecutar_ataque_normal() -> void:
	if not is_multiplayer_authority() or is_charging: return
	if not is_attacking:
		send_attack_rpc.rpc(anim_ataque_normal, "normal", dano_base_normal)


func run_combo(anims: Array[String], damages: Array[int], durations: Array[float], buffer_window: float = 0.3) -> void:
	if not is_multiplayer_authority() or is_charging:
		return
	if _combo_active:
		_combo_buffered = true
		return
	_combo_step = 0
	_play_combo_step(anims, damages, durations, buffer_window)


func _play_combo_step(anims: Array[String], damages: Array[int], durations: Array[float], buffer_window: float) -> void:
	_combo_active = true
	_combo_buffered = false

	anim_ataque_normal = anims[_combo_step]
	send_attack_rpc.rpc(anims[_combo_step], "normal", damages[_combo_step])

	await get_tree().create_timer(durations[_combo_step]).timeout

	if not _combo_buffered:
		await get_tree().create_timer(buffer_window).timeout

	if _combo_buffered and _combo_step < anims.size() - 1:
		_combo_step += 1
		_play_combo_step(anims, damages, durations, buffer_window)
	else:
		_combo_step = 0
		_combo_active = false


func ejecutar_ataque_especial() -> void:
	if not is_multiplayer_authority(): return

	if not is_attacking and not is_charging:
		is_charging = true
		# Eliminamos 'is_attacking = true' de aquí de forma directa local
		# porque el RPC 'send_attack_rpc' ya se encargará de ponerlo en true para todos.
		charge_time = 0.0
		velocity.x = 0 
		
    # Sincroniza la animación en red (Arregla el bug visual)
		send_attack_rpc.rpc(anim_carga_especial, "special_charge", 0)
		
		# Sincroniza el sonido de carga de tu compañero
		if has_method("play_charge_sound_rpc"):
			play_charge_sound_rpc.rpc()
			
		return

	if is_charging:
		disparar_ataque_especial_cargado()


func disparar_ataque_especial_cargado() -> void:
	is_charging = false
	if charge_time > 4.0: charge_time = 4.0
		
	var damage_result = dano_min_especial + int((charge_time / 4.0) * dano_max_bono_especial)
	send_attack_rpc.rpc(anim_disparo_especial, "special", damage_result)

# =============================================================================
# --- RED / REDESPACHO DE ATAQUES UNIFICADO ---
# =============================================================================

@rpc("any_peer", "call_local", "reliable")
func send_attack_rpc(anim_name: String, tipo: String, damage_amount: int):
	is_attacking = true
	damage_for_current_attack = damage_amount
	play_if_exists(anim_name)
	
	if sfx_player:
		var sonido := sfx_attack_normal if tipo == "normal" else sfx_attack_special
		if sonido:
			sfx_player.stream = sonido
			sfx_player.play()

	# Si es el inicio de la carga, salimos sin apagar 'is_attacking' para que
	# el personaje se quede congelado en la pose de carga en todas las pantallas.
	if tipo == "special_charge":
		return

	if anim_player != null and anim_player.has_animation(anim_name):
		await anim_player.animation_finished
	else:
		var tiempo_espera = 0.25 if tipo == "normal" else 0.3
		await get_tree().create_timer(tiempo_espera).timeout
	
	if has_node("AttackPivot"):
		for hitbox in get_node("AttackPivot").get_children():
			if hitbox is Area2D:
				set_hitbox_monitoring(hitbox.name, false)
			
	is_attacking = false

# =============================================================================
# --- SISTEMA DE DAÑO, RECOIL Y VIDAS (Server Authority) ---
# =============================================================================

func receive_damage(amount: int, attacker_pos: Vector2) -> void:
	if not multiplayer.is_server(): return
	if _damage_lock: return
	_damage_lock = true
	get_tree().create_timer(0.1).timeout.connect(func() -> void: _damage_lock = false)

	damage_percent += amount
	update_damage_ui.rpc(damage_percent)

	var push_dir := -1.0 if attacker_pos.x > global_position.x else 1.0
	var kb_x := 120.0 + damage_percent * 5.5
	var kb_y := -(80.0 + damage_percent * 2.5)
	kb_y = maxf(kb_y, -480.0) 
	
	apply_hit_effects.rpc(Vector2(push_dir * kb_x, kb_y))


@rpc("any_peer", "call_local", "reliable")
func apply_hit_effects(knockback: Vector2) -> void:
	velocity = knockback
	is_stunned = true
	is_attacking = false 
	is_charging = false
	
	if sfx_player and sfx_damage:
		sfx_player.stream = sfx_damage
		sfx_player.play()
	
	# Flash visual de daño en shader/modulate.
	if sprite: sprite.modulate = Color(2, 0.3, 0.3, 1)
	await get_tree().create_timer(0.2).timeout 
	if sprite: sprite.modulate = Color.WHITE 
	is_stunned = false


func die() -> void:
	if not multiplayer.is_server(): return
	stocks -= 1
	_broadcast_stocks.rpc(stocks)

	if stocks > 0: 
		respawn.rpc(spawn_position, stocks)
	else:
		if get_tree().root.has_node("Main"):
			var main_node = get_tree().root.get_node("Main")
			if main_node.has_method("player_eliminated"):
				main_node.player_eliminated(self.name)


@rpc("any_peer", "call_local", "reliable")
func respawn(pos: Vector2, current_stocks: int = 3) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	damage_percent = 0
	stocks = current_stocks
	damage_updated.emit(0)
	stocks_updated.emit(current_stocks)
	update_stocks_ui()

# =============================================================================
# --- REPLICACIÓN DE INTERFAZ Y REGLAS ---
# =============================================================================

func setup(data: Statics.PlayerData) -> void:
	name = str(data.id)
	
	set_multiplayer_authority(data.id)
	if multiplayer_synchronizer:
		multiplayer_synchronizer.set_multiplayer_authority(data.id)
	
	# Asignamos al final para asegurar que los setters disparen con el string correcto
	player_id_net = data.id
	player_name_string = data.name
	
	if is_inside_tree():
		actualizar_visual_jugador()
		
	spawn_position = global_position
	if "match_stocks" in Game: 
		stocks = Game.match_stocks
	else: 
		stocks = 3
		
	add_to_group("players")
	update_stocks_ui()


## NUEVA FUNCIÓN: Se encarga de aplicar los textos y colores sin interferencia de red
func actualizar_visual_jugador() -> void:
	# ── LINEA DE DEBUG COMPLETA ──────────────────────────────────────────────
	var peer_id = multiplayer.get_unique_id()
	var side = "HOST" if multiplayer.is_server() else "CLIENTE"
	print("[%s (Peer %d)] Cambiando UI del nodo '%s' -> ID_NET: %s | NOMBRE: '%s'" % [
		side, peer_id, name, str(player_id_net), player_name_string
	])
	# ─────────────────────────────────────────────────────────────────────────

	if not label: 
		return
		
	# EVITAR GLITCH: Si el nodo se llama como el ID real del cliente (gracias al setup), 
	# pero player_id_net sigue valiendo 1 por defecto, forzamos su sincronización manual.
	if name != "Player" and name != "1" and player_id_net == 1:
		player_id_net = name.to_int()

	if player_name_string != "":
		label.text = player_name_string
	else:
		label.text = "Player " + str(player_id_net)
		
	# BLINDAJE CONTRA ANIMACIONES: Forzamos que se vuelva a mostrar por si la animación la ocultó
	label.visible = true
	label.modulate.a = 1.0  # Forzamos opacidad al 100%
	
	# ── ASIGNACIÓN FIJA POR ID DE JUGADOR (Idéntica al HUD) ──────────
	if player_id_net == 1:
		label.modulate = Color(0.27, 0.53, 1.0) # P1 - Azul definitivo
	else:
		label.modulate = Color(1.0, 0.27, 0.20) # P2 - Rojo definitivo
	# ─────────────────────────────────────────────────────────────────


@rpc("any_peer") func test() -> void: Debug.log("test")

@rpc("authority", "call_remote", "unreliable_ordered") func send_position(pos: Vector2) -> void: global_position = pos

@rpc("any_peer", "call_local", "reliable") func update_health_ui(new_health: int) -> void: health = new_health


@rpc("any_peer", "call_local", "reliable")
func update_damage_ui(new_damage: int) -> void:
	if multiplayer.get_remote_sender_id() != 1 and not multiplayer.is_server(): return
	damage_percent = new_damage
	damage_updated.emit(new_damage)


@rpc("any_peer", "call_local", "reliable")
func _broadcast_stocks(new_stocks: int) -> void:
	stocks = new_stocks
	stocks_updated.emit(new_stocks)
	update_stocks_ui()


func update_stocks_ui() -> void:
	if stocks_label: stocks_label.text = "❤️ x " + str(stocks)


func _do_drop_through() -> void:
	_dropping_through = true
	set_collision_mask_value(2, false) 
	velocity.y = 80.0                      
	await get_tree().create_timer(0.4).timeout
	set_collision_mask_value(2, true)  
	_dropping_through = false


func set_hitbox_monitoring(hitbox_name: String, is_active: bool) -> void:
	var hitbox = find_child(hitbox_name, true, false) as Area2D
	if hitbox:
		hitbox.monitoring = is_active
		var visual = hitbox.get_node_or_null("Sprite2D")
		if visual: visual.visible = is_active


func report_hit(target: Node, amount: int) -> void:
	if not target or not target.has_method("receive_damage"):
		return
	if multiplayer.is_server():
		target.receive_damage(amount, global_position)
	else:
		if target.has_method("preview_hit"):
			target.preview_hit()
		_request_apply_damage.rpc_id(1, target.get_path(), amount, global_position)


@rpc("any_peer", "reliable")
func _request_apply_damage(target_path: NodePath, amount: int, attacker_pos: Vector2) -> void:
	if not multiplayer.is_server(): return
	var target := get_node_or_null(target_path)
	if target and target.has_method("receive_damage"):
		target.receive_damage(amount, attacker_pos)
		
#Sonidos de golpe
@rpc("any_peer", "call_local", "reliable")
func play_charge_sound_rpc() -> void:
	if sfx_player and sfx_charge:
		sfx_player.stream = sfx_charge
		sfx_player.play()


func preview_hit() -> void:
	if not sprite: return
	sprite.modulate = Color(2, 0.3, 0.3, 1)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.15)
