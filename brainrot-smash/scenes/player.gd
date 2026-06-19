extends CharacterBody2D
class_name Player

signal damage_updated(new_damage: int)
signal stocks_updated(new_stocks: int)

# --- VARIABLES DE NODOS VISUALES ---
@onready var sprite: Sprite2D = $Sprite2D 
@onready var anim_player: AnimationPlayer = $AnimationPlayer
var _last_position: Vector2 = Vector2.ZERO

# --- VARIABLES DE ESTADO Y ANIMACIÓN ---
var is_attacking: bool = false
var is_stunned: bool = false
var _dropping_through: bool = false

@export var facing: int = 1 # Por defecto mira a la derecha
var spawn_position: Vector2 # Variable nueva
@export var SPEED: int = 300
@export var JUMP_VELOCITY: float = -550.0
@export var bullet_escene: PackedScene 

@export var stocks: int = 3
var damage_percent: int = 0
@onready var stocks_label: Label = $StocksLabel
@export var health: int = 100:
	set(value):
		health = value
		if healthbar:
			healthbar.value = health

@onready var label: Label = $Label
@onready var multiplayer_synchronizer: MultiplayerSynchronizer = $MultiplayerSynchronizer
@onready var bullet_right_marker: Marker2D = $BulletRightMarker
@onready var bullet_left_marker: Marker2D = $BulletLeftMarker
@onready var healthbar: ProgressBar = $HealthBar


func _ready() -> void:
	set_collision_mask_value(2, true)
	if healthbar:
		healthbar.visible = false
	if stocks_label:
		stocks_label.visible = false

func _physics_process(delta: float) -> void:
	# --- SECCIÓN A: LÓGICA PARA EL RIVAL (CLON REMOTO) ---
	if not is_multiplayer_authority():
		# 1. Calculamos el movimiento real basado en los cambios de posición de red
		var current_pos := global_position
		
		# Usamos un lerp (suavizado) para que la velocidad vertical no dé saltos caóticos
		var raw_velocity = (current_pos - _last_position) / delta
		velocity.x = raw_velocity.x
		velocity.y = lerp(velocity.y, raw_velocity.y, 0.5) # Evita el parpadeo en saltos
		
		_last_position = current_pos
		
		# 2. Ejecutamos las animaciones del rival de inmediato
		update_animations()
		return # Cortamos aquí. El rival NO debe aplicar gravedad manual ni leer inputs locales.

	# --- SECCIÓN B: LÓGICA PARA TU PERSONAJE REAL (CONTROLABLE) ---
	_last_position = global_position # Guardamos la posición actual para el frame siguiente
	
	# 1. Gravedad: Solo la aplica el dueño local (el move_and_slide se encarga de frenarla)
	if not is_on_floor():
		velocity += get_gravity() * delta

	# 2. Control e Inputs Locales
	if Input.is_action_just_pressed("test"):
		test()
		
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Drop-through: S mientras está parado en una plataforma atravesable
	if Input.is_action_just_pressed("bend") and is_on_floor() and not _dropping_through and not is_attacking:
		_do_drop_through()

	# Detección de Ataques (Modificado)
	if Input.is_action_just_pressed("attack_normal"):
		ejecutar_ataque_normal() # <--- Centralizamos aquí
		
	# --- CAMBIAR POR ESTO EN PLAYER.GD ---
	if Input.is_action_just_pressed("attack_special"):
		ejecutar_ataque_especial() # <--- Ahora es una función que el hijo puede heredar/modificar

	# Movimiento Horizontal
	# Movimiento Horizontal (Solo si NO está aturdido por un golpe)
	if not is_stunned:
		var direction := Input.get_axis("move_left", "move_right")
		if direction:
			velocity.x = direction * SPEED
			facing = 1 if direction > 0 else -1
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)
	else:
		# Si está aturdido, el roce del suelo va frenando el retroceso poco a poco
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0, SPEED * delta * 10)

	# Aplicamos el movimiento físico en el mundo
	move_and_slide()
		
	# 3. Actualizamos tus propias animaciones locales
	update_animations()

# NOTA: Recomiendo quitarle el @rpc si lo estabas llamando en cada frame, 
# ya que el MultiplayerSynchronizer se encarga de enviar los datos de física de fondo.
func update_animations() -> void:
	# Si los nodos visuales no están listos o no existen, salimos para evitar crashes
	if not sprite or not anim_player:
		return

	# Volteado horizontal basado en la dirección donde mira
	sprite.flip_h = (facing == -1)

	# PRIORIDAD 1: Si está atacando, el ataque manda. No interrumpimos.
	if is_attacking:
		return

	# Para el jugador local usamos is_on_floor() (exacto post-move_and_slide).
	# Para el clon remoto usamos la velocidad sincronizada como aproximación.
	var en_el_suelo: bool
	if is_multiplayer_authority():
		en_el_suelo = is_on_floor()
	else:
		en_el_suelo = abs(velocity.y) < 50.0

	# Lógica de Aire (Jump / Fall)
	if not en_el_suelo:
		if velocity.y < -10.0:
			play_if_exists("Jump")
		else:
			play_if_exists("Fall")
	# Lógica de Suelo (Run / Idle)
	else:
		if abs(velocity.x) > 10.0:
			play_if_exists("Run")
		else:
			play_if_exists("Idle")

# Función segura para reproducir animaciones que valida si existen en el hijo
func play_if_exists(anim_name: String) -> void:
	# Si el nodo aún no carga o no existe (común en el servidor headless), salimos pacíficamente
	if anim_player == null:
		return
		
	if anim_player.has_animation(anim_name):
		if anim_player.current_animation != anim_name:
			anim_player.play(anim_name)

func setup(data: Statics.PlayerData) -> void:
	name = str(data.id)
	label.text = data.name
	set_multiplayer_authority(data.id)
	multiplayer_synchronizer.set_multiplayer_authority(data.id)
	spawn_position = global_position
	
	# ---> MODIFICA ESTA PARTE:
	# En vez de empezar con el export por defecto, leemos lo que configuró el Host
	if "match_stocks" in Game:
		stocks = Game.match_stocks
	else:
		stocks = 3
	add_to_group("players")
	update_stocks_ui()
	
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
	
func receive_damage(amount: int, attacker_pos: Vector2):
	if not multiplayer.is_server():
		return
	if is_stunned:
		return  # Evita acumular hits durante el stun (bug de hitbox)

	damage_percent += amount
	update_damage_ui.rpc(damage_percent)

	var push_dir := -1.0 if attacker_pos.x > global_position.x else 1.0
	# Fuerza base pequeña; crece linealmente con el % acumulado (estilo Smash)
	var kb_x := 120.0 + damage_percent * 5.5
	var kb_y := -(80.0 + damage_percent * 2.5)
	kb_y = maxf(kb_y, -480.0)  # Techo vertical: no vuelan a la luna
	apply_hit_effects.rpc(Vector2(push_dir * kb_x, kb_y))

@rpc("any_peer", "call_local", "reliable")
func apply_hit_effects(knockback: Vector2):
	# 1. Aplicamos la fuerza física (tanto localmente como al clon remoto)
	velocity = knockback
	is_stunned = true
	is_attacking = false # Cancela cualquier ataque que estuviera haciendo
	
	# 2. Activamos el Brillo Rojo usando la propiedad modulate de Godot
	if sprite:
		sprite.modulate = Color(2, 0.3, 0.3, 1) # Un rojo intenso (valores > 1 dan efecto glow)

	# 3. Esperamos un breve instante (tiempo de stun / parpadeo)
	await get_tree().create_timer(0.2).timeout
	
	# 4. Restauramos el estado normal del personaje
	if sprite:
		sprite.modulate = Color.WHITE # Vuelve a sus colores originales
	is_stunned = false
	
@rpc("any_peer", "call_local", "reliable")
func update_health_ui(new_health: int):
	if multiplayer.get_remote_sender_id() != 1 and not multiplayer.is_server():
		return
	health = new_health

@rpc("any_peer", "call_local", "reliable")
func update_damage_ui(new_damage: int) -> void:
	if multiplayer.get_remote_sender_id() != 1 and not multiplayer.is_server():
		return
	damage_percent = new_damage
	damage_updated.emit(new_damage)

func die():
	if not multiplayer.is_server():
		return

	stocks -= 1
	print(name, " ha muerto. Vidas restantes: ", stocks)
	_broadcast_stocks.rpc(stocks)

	if stocks > 0:
		respawn.rpc(spawn_position, stocks)
	else:
		if get_tree().root.has_node("Main"):
			var main_node = get_tree().root.get_node("Main")
			if main_node.has_method("player_eliminated"):
				main_node.player_eliminated(self.name)

@rpc("any_peer", "call_local", "reliable")
func _broadcast_stocks(new_stocks: int) -> void:
	stocks = new_stocks
	stocks_updated.emit(new_stocks)
	update_stocks_ui()

@rpc("any_peer", "call_local", "reliable")
func respawn(pos: Vector2, current_stocks: int = 3) -> void:
	global_position = pos
	velocity     = Vector2.ZERO
	damage_percent = 0
	stocks       = current_stocks
	damage_updated.emit(0)
	stocks_updated.emit(current_stocks)
	update_stocks_ui()
	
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
func send_attack_rpc(type: String, dir: String, damage_amount: int = 15):
	Debug.log("Jugador " + name + " ejecuta base: " + type + " " + dir)
	
	is_attacking = true
	var anim_to_play = "AtaqueBaseLateral"
	play_if_exists("AtaqueBaseLateral")
	
	if anim_player != null and anim_player.has_animation(anim_to_play):
		await anim_player.animation_finished
	else:
		await get_tree().create_timer(0.4).timeout
	
	is_attacking = false

# Comportamiento por defecto del padre: Disparar proyectil
func ejecutar_ataque_normal() -> void:
	# Llamamos al RPC de fuego que ya tenías programado
	fire.rpc_id(1, facing)
	
# Comportamiento por defecto del ataque especial para los demás personajes
func ejecutar_ataque_especial() -> void:
	if not is_attacking:
		check_attack_direction("special")

func _do_drop_through() -> void:
	_dropping_through = true
	set_collision_mask_value(2, false)  # Ignorar plataformas atravesables
	velocity.y = 80.0  # Pequeño empujón hacia abajo para salir del contacto
	await get_tree().create_timer(0.4).timeout
	set_collision_mask_value(2, true)   # Restaurar colisión
	_dropping_through = false


func update_stocks_ui() -> void:
	if stocks_label:
		stocks_label.text = "❤️ x " + str(stocks)

# --- FUNCIONES CENTRALIZADAS DE HITBOX PARA ANIMATION PLAYER ---

func set_hitbox_monitoring(hitbox_name: String, is_active: bool) -> void:
	# Solo el servidor debe controlar la activación física de las hitboxes
	if not multiplayer.is_server():
		return
		
	# Buscamos el nodo de forma segura dentro de la jerarquía de cualquier hijo
	var hitbox = find_child(hitbox_name, true, false) as Area2D
	
	if hitbox:
		hitbox.monitoring = is_active
		# Opcional: Si quieres automatizar también que se muestre/oculte un sprite visual dentro de la hitbox
		var visual = hitbox.get_node_or_null("Sprite2D")
		if visual:
			visual.visible = is_active
	else:
		push_warning("Advertencia: No se encontró la hitbox '" + hitbox_name + "' en " + name)
