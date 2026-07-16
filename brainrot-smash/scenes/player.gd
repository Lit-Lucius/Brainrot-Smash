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
# Agrega esta variable justo arriba de las de nodos para guardar el nombre de red temporalmente
var player_name_string: String = ""

@onready var label: Label = $Label:
	set(value):
		label = value
		if label and player_name_string != "":
			label.text = player_name_string
@onready var stocks_label: Label = $StocksLabel
@onready var healthbar: ProgressBar = $HealthBar
@onready var multiplayer_synchronizer: MultiplayerSynchronizer = $MultiplayerSynchronizer

# =============================================================================
# --- VARIABLES DE MOVIMIENTO, FÍSICAS Y ESTADO ---
# =============================================================================
@export var SPEED: int = 300
@export var JUMP_VELOCITY: float = -550.0

# --- CONFIGURACIÓN DE SALTOS (Ajustable por personaje) ---
## Potencia del salto normal desde el suelo
## Potencia del doble salto en el aire (puedes variarla en cada personaje)
@export var DOUBLE_JUMP_VELOCITY: float = -350.0 
## Cantidad máxima de saltos en el aire (1 para doble salto, 2 para triple salto estilo Kirby, etc.)
@export var max_jumps: int = 1 

# Contador interno de saltos restantes en el aire
var jumps_left: int = 0
@export var facing: int = 1         # Dirección actual: 1 = Derecha, -1 = Izquierda
var spawn_position: Vector2        # Almacena el punto de inicio para los respawns
var _last_position: Vector2 = Vector2.ZERO # Utilizado por los clientes para deducir velocidad horizontal

# Máquina de estados/banderas simples
var is_attacking: bool = false
var is_stunned: bool = false
var _dropping_through: bool = false
var _damage_lock: bool = false # Evita que UN mismo golpe cuente el daño más de una vez

# --- VARIABLES GLOBALES PARA ATAQUES COMPARTIDOS ---
var charge_time: float = 0.0
var is_charging: bool = false
var damage_for_current_attack: int = 10 

# Nuevas variables en el padre para que los hijos puedan cambiarlas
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

# --- MOTOR DE COMBO GENÉRICO (extraído de tung_tung_sahur.gd) ---
# Estado compartido de un combo de N golpes encadenables. Los datos concretos
# (animaciones/daños/duraciones) los define cada personaje y se los pasa a
# run_combo(); el motor solo administra el timing de encadenado y el buffer.
var _combo_step: int = 0
var _combo_active: bool = false   # true desde que arranca un golpe hasta que se cierra la ventana de encadenado
var _combo_buffered: bool = false

# =============================================================================
# --- CICLO DE VIDA Y PROCESO FÍSICO ---
# =============================================================================

## [EJECUCIÓN: Todos / Local] Se ejecuta al instanciar el nodo. 
## Configura máscaras de colisión iniciales y oculta elementos de UI por defecto.
func _ready() -> void:
	set_collision_mask_value(2, true)
	if healthbar: healthbar.visible = false
	if stocks_label: stocks_label.visible = false


## [EJECUCIÓN: Todos / Local] Bucle físico principal (60 FPS).
## Separa de forma estricta el procesamiento del personaje local (Input/Físicas)
## de los personajes rivales (Interpolación visual mediante réplica de posición).
func _physics_process(delta: float) -> void:
	# --- LÓGICA DEL RIVAL (Clon Remoto / Puppet) ---
	# Si no es la autoridad Y tampoco es un Dummy de entrenamiento, se comporta como puppet de red.
	if not is_multiplayer_authority() and not is_dummy:
		var current_pos := global_position
		var raw_velocity = (current_pos - _last_position) / delta
		velocity.x = raw_velocity.x
		velocity.y = lerp(velocity.y, raw_velocity.y, 0.5) 
		_last_position = current_pos
		update_animations()
		return

	# --- LÓGICA DE FÍSICAS (COMPARTIDA: Jugador Local y Dummy) ---
	# Registramos la posición actual antes de movernos para la siguiente iteración.
	_last_position = global_position 
	
	# Aplicación constante de la gravedad del motor si no tocamos el suelo.
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		# Si estamos en el suelo, restablecemos los saltos en el aire inmediatamente
		jumps_left = max_jumps

	# ── CORTE DE ENTRADAS PARA EL DUMMY ──────────────────────────────────────
	# Si es un muñeco de pruebas, saltamos toda la lectura de teclado e inputs de combate.
	# Solo dejamos que corra su gravedad, su fricción y su move_and_slide().
	if not is_dummy:
		# Entrada: Sistema de Salto de Smash (Normal y Doble Salto)
		if Input.is_action_just_pressed("jump"):
			if is_on_floor():
				# Salto normal desde el suelo
				velocity.y = JUMP_VELOCITY
			elif jumps_left > 0:
				# Doble salto en el aire (Consume un salto disponible)
				velocity.y = DOUBLE_JUMP_VELOCITY
				jumps_left -= 1

		# Entrada: Atravesar plataformas semisólidas (Bajar con "Abajo" + "Salto").
		if Input.is_action_just_pressed("bend") and is_on_floor() and not _dropping_through and not is_attacking:
			_do_drop_through()

		# Disparadores de Ataque Universales.
		if Input.is_action_just_pressed("attack_normal"):
			ejecutar_ataque_normal() 
			
		if Input.is_action_just_pressed("attack_special"):
			ejecutar_ataque_especial() 

		# Sistema de Seguridad de carga
		if is_charging and not is_attacking:
			is_charging = false
			charge_time = 0.0
			return

		# Acumulación de tiempo de carga controlado únicamente por el dueño.
		if is_charging and is_multiplayer_authority():
			charge_time += delta
			if charge_time >= 4.0:
				disparar_ataque_especial_cargado()

		# Control de Movimiento Horizontal e Inercia cuando el jugador NO está aturdido.
		if not is_stunned:
			var direction := Input.get_axis("move_left", "move_right")
			if direction:
				velocity.x = direction * SPEED
				facing = 1 if direction > 0 else -1
			else:
				velocity.x = move_toward(velocity.x, 0, SPEED)
		else:
			# Si está aturdido (Stun por golpe), pierde control total y la fricción lo frena.
			if is_on_floor():
				velocity.x = move_toward(velocity.x, 0, SPEED * delta * 10)
	
	else:
		# ── COMPORTAMIENTO EXCLUSIVO DEL DUMMY CUANDO RECIBE UN GOLPE ──────────
		# Al no tener dirección de palanca, si es empujado por un golpe de TTS,
		# la fricción del suelo lo irá frenando gradualmente hasta detenerse.
		if is_on_floor():
			# Usamos una desaceleración fluida
			velocity.x = move_toward(velocity.x, 0, SPEED * delta * 10)

	# ── PROCESAMIENTO COMÚN FINAL ──────────────────────────────────────────
	# Función nativa de Godot que procesa colisiones y desliza al cuerpo sobre el mapa.
	move_and_slide()
	
	# Actualiza el estado visual según las velocidades finales calculadas.
	update_animations()

# =============================================================================
# --- CONTROL VISUAL Y ANIMACIONES ---
# =============================================================================

## [EJECUCIÓN: Todos] Sincroniza la orientación y las animaciones básicas de movimiento.
## Se ejecuta tanto en el cliente local, como en el servidor y en las pantallas de los rivales.
func update_animations() -> void:
	if not sprite or not anim_player: return
	
	sprite.flip_h = (facing == -1)
	if has_node("AttackPivot"):
		get_node("AttackPivot").scale.x = facing

	if is_attacking: return

	var en_el_suelo: bool = is_on_floor() if is_multiplayer_authority() else abs(velocity.y) < 50.0

	# REEMPLAZO: Cambiamos los textos fijos por nuestras variables configurables
	if not en_el_suelo:
		if velocity.y < -10.0: play_if_exists(anim_jump)
		else: play_if_exists(anim_fall)
	else:
		if abs(velocity.x) > 10.0: play_if_exists(anim_run)
		else: play_if_exists(anim_idle)


## [EJECUCIÓN: Todos] Envuelve la llamada del AnimationPlayer de forma segura.
## Evita crashes en servidores headless (sin pantalla/gráficos) y previene reiniciar animaciones ya activas.
func play_if_exists(anim_name: String) -> void:
	if anim_player == null: return
	if anim_player.has_animation(anim_name):
		if anim_player.current_animation != anim_name:
			anim_player.play(anim_name)

# =============================================================================
# --- COMPORTAMIENTOS DE COMBATE CENTRALIZADOS ---
# =============================================================================

## [EJECUCIÓN: Solo Dueño Local] Disparador del ataque básico.
## Envía la orden de ataque al RPC, incluyendo el nombre de la animación a reproducir.
func ejecutar_ataque_normal() -> void:
	if not is_multiplayer_authority() or is_charging: return
	if not is_attacking:
		send_attack_rpc.rpc(anim_ataque_normal, "normal", dano_base_normal)


## [EJECUCIÓN: Solo Dueño Local] Motor de combo genérico reutilizable por cualquier
## personaje con N golpes encadenables. Un personaje hijo llama a esto desde su
## propio `ejecutar_ataque_normal()` pasándole sus listas de animaciones, daños
## y duraciones (ver tung_tung_sahur.gd para el caso de uso original).
func run_combo(anims: Array[String], damages: Array[int], durations: Array[float], buffer_window: float = 0.3) -> void:
	if not is_multiplayer_authority() or is_charging:
		return
	# Mientras el combo esté "activo" (golpe en curso + ventana de gracia),
	# cualquier click nuevo se guarda para encadenar el siguiente golpe.
	if _combo_active:
		_combo_buffered = true
		return
	_combo_step = 0
	_play_combo_step(anims, damages, durations, buffer_window)


## [EJECUCIÓN: Solo Dueño Local] Reproduce un paso del combo genérico y decide,
## al terminar su ventana, si encadena el siguiente paso (click ya bufferizado)
## o cierra el combo.
func _play_combo_step(anims: Array[String], damages: Array[int], durations: Array[float], buffer_window: float) -> void:
	_combo_active = true
	_combo_buffered = false

	anim_ataque_normal = anims[_combo_step]
	send_attack_rpc.rpc(anims[_combo_step], "normal", damages[_combo_step])

	# Duración visual del golpe actual
	await get_tree().create_timer(durations[_combo_step]).timeout

	# Si el jugador YA encadenó durante el golpe, pasamos al siguiente de inmediato
	# (sin espera extra). Solo damos gracia si todavía no ha llegado un click.
	if not _combo_buffered:
		await get_tree().create_timer(buffer_window).timeout

	if _combo_buffered and _combo_step < anims.size() - 1:
		_combo_step += 1
		_play_combo_step(anims, damages, durations, buffer_window)
	else:
		_combo_step = 0
		_combo_active = false


## [EJECUCIÓN: Solo Dueño Local] Lógica de doble pulsación para la carga.
## Primer toque: Inicia la carga y frena al jugador. 
## Segundo toque: Si ya estaba cargando, interrumpe el bucle y ejecuta el disparo.
func ejecutar_ataque_especial() -> void:
	if not is_multiplayer_authority(): return

	if not is_attacking and not is_charging:
		is_charging = true
		is_attacking = true 
		charge_time = 0.0
		velocity.x = 0 
		
		play_if_exists(anim_carga_especial)
		play_charge_sound_rpc.rpc()
		return

	if is_charging:
		disparar_ataque_especial_cargado()


## [EJECUCIÓN: Solo Dueño Local] Calcula el daño final escalado matemáticamente.
## Convierte el tiempo presionado (0s a 4s) en un valor de daño dinámico y lo manda a red.
func disparar_ataque_especial_cargado() -> void:
	is_charging = false
	if charge_time > 4.0: charge_time = 4.0
		
	var damage_result = dano_min_especial + int((charge_time / 4.0) * dano_max_bono_especial)
	Debug.log("Cliente despacha ataque especial. Daño calculado: " + str(damage_result))
	
	send_attack_rpc.rpc(anim_disparo_especial, "special", damage_result)

# =============================================================================
# --- RED / REDESPACHO DE ATAQUES UNIFICADO ---
# =============================================================================

## [EJECUCIÓN: RPC - Todos los Peers + Servidor] Núcleo de sincronización de combate.
## Reproduce las animaciones de ataque simultáneamente en todo el mundo y espera su fin.
## Incluye un bucle de limpieza automática que apaga las áreas de daño al concluir.
@rpc("any_peer", "call_local", "reliable")
func send_attack_rpc(anim_name: String, tipo: String, damage_amount: int):
	is_attacking = true
	damage_for_current_attack = damage_amount

	# El nombre de la animación viaja directo por el RPC (en vez de leerse de una
	# variable local) para que TODAS las pantallas reproduzcan exactamente el
	# mismo golpe, incluso durante un combo donde cada paso usa una animación
	# distinta — una variable local solo se actualiza en la máquina del dueño.
	play_if_exists(anim_name)
	
	if sfx_player:
		var sonido := sfx_attack_normal if tipo == "normal" else sfx_attack_special
		if sonido:
			sfx_player.stream = sonido
			sfx_player.play()

	# Hilo de espera (Awaits) para bloquear el estado "is_attacking" mientras dure la acción.
	if anim_player != null and anim_player.has_animation(anim_name):
		await anim_player.animation_finished
	else:
		var tiempo_espera = 0.25 if tipo == "normal" else 0.3
		await get_tree().create_timer(tiempo_espera).timeout
	
	# SEGURIDAD: Apaga automáticamente TODO Area2D que viva en el AttackPivot, en
	# CADA copia local (ya no solo el servidor, ahora que cada dueño detecta sus
	# propios golpes). Así tu equipo no tiene que preocuparse por apagar hitboxes
	# de forma manual en el código.
	if has_node("AttackPivot"):
		for hitbox in get_node("AttackPivot").get_children():
			if hitbox is Area2D:
				set_hitbox_monitoring(hitbox.name, false)
			
	is_attacking = false

# =============================================================================
# --- SISTEMA DE DAÑO, RECOIL Y VIDAS (Server Authority) ---
# =============================================================================

## [EJECUCIÓN: Solo Servidor] Punto de entrada cuando una hitbox enemiga nos golpea.
## Incrementa el porcentaje acumulado, calcula el vector de empuje estilo Smash
## e instruye a los clientes a aplicar los efectos de impacto.
func receive_damage(amount: int, attacker_pos: Vector2) -> void:
	if not multiplayer.is_server(): return
	# Anti-stacking: bloquea solo un instante muy corto (evita que UN mismo golpe
	# cuente varias veces por re-triggers de física), pero NO bloquea golpes
	# legítimos posteriores de un combo aunque el personaje siga en hitstun.
	if _damage_lock: return
	_damage_lock = true
	get_tree().create_timer(0.1).timeout.connect(func() -> void: _damage_lock = false)

	# Acumula daño en el servidor y sincroniza la UI de todos.
	damage_percent += amount
	update_damage_ui.rpc(damage_percent)

	# Fórmulas de Knockback (Retroceso): Escalan linealmente con el damage_percent.
	var push_dir := -1.0 if attacker_pos.x > global_position.x else 1.0
	var kb_x := 120.0 + damage_percent * 5.5
	var kb_y := -(80.0 + damage_percent * 2.5)
	kb_y = maxf(kb_y, -480.0) # Límite vertical para que los cuerpos no salgan disparados al infinito
	
	apply_hit_effects.rpc(Vector2(push_dir * kb_x, kb_y))


## [EJECUCIÓN: RPC - Todos] Aplica las consecuencias físicas y estéticas del daño.
## Detona el estado de aturdimiento (Stun), cancela ataques activos y tiñe al sprite de rojo.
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
	await get_tree().create_timer(0.2).timeout # Duración del hitstun
	if sprite: sprite.modulate = Color.WHITE 
	is_stunned = false


## [EJECUCIÓN: Solo Servidor] Procesa la pérdida de una vida.
## Resta un stock y evalúa si el jugador queda eliminado o si aún puede reaparecer.
func die() -> void:
	if not multiplayer.is_server(): return
	stocks -= 1
	_broadcast_stocks.rpc(stocks)

	if stocks > 0: 
		respawn.rpc(spawn_position, stocks)
	else:
		# Si se acaban las vidas, avisa al Main del juego para calcular victoria/derrota.
		if get_tree().root.has_node("Main"):
			var main_node = get_tree().root.get_node("Main")
			if main_node.has_method("player_eliminated"):
				main_node.player_eliminated(self.name)


## [EJECUCIÓN: RPC - Todos] Resetea las estadísticas del jugador para una nueva vida.
## Restaura la posición al punto de spawn original, limpia la velocidad, borra el daño y refresca la UI.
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

## [EJECUCIÓN: Servidor / Configuración inicial] Inicializa los datos de red del jugador.
## Asigna IDs únicos, nombres de visualización, autoridades de multiplayer y acopla las vidas de la sala.
func setup(data: Statics.PlayerData) -> void:
	name = str(data.id)
	
	if label: 
		label.text = data.name
		
	set_multiplayer_authority(data.id)
	
	if multiplayer_synchronizer:
		multiplayer_synchronizer.set_multiplayer_authority(data.id)
		
	spawn_position = global_position
	
	if "match_stocks" in Game: stocks = Game.match_stocks
	else: stocks = 3
		
	add_to_group("players")
	update_stocks_ui()


## [EJECUCIÓN: RPC] Función de testeo rápido de conexiones por red.
@rpc("any_peer") func test() -> void: Debug.log("test")

## [EJECUCIÓN: RPC] Fuerza la posición del jugador por red (Sincronización estricta de coordenadas).
@rpc("authority", "call_remote", "unreliable_ordered") func send_position(pos: Vector2) -> void: global_position = pos

## [EJECUCIÓN: RPC] Actualiza la barra de salud de los jugadores en las interfaces.
@rpc("any_peer", "call_local", "reliable") func update_health_ui(new_health: int) -> void: health = new_health


## [EJECUCIÓN: RPC - Todos] Sincroniza el porcentaje de daño recibido en las interfaces.
## Emite una señal local para que los nodos HUD/UI reaccionen al cambio.
@rpc("any_peer", "call_local", "reliable")
func update_damage_ui(new_damage: int) -> void:
	if multiplayer.get_remote_sender_id() != 1 and not multiplayer.is_server(): return
	damage_percent = new_damage
	damage_updated.emit(new_damage)


## [EJECUCIÓN: RPC - Todos] Sincroniza el número de vidas actuales en las pantallas de todos.
@rpc("any_peer", "call_local", "reliable")
func _broadcast_stocks(new_stocks: int) -> void:
	stocks = new_stocks
	stocks_updated.emit(new_stocks)
	update_stocks_ui()


## [EJECUCIÓN: Todos / Local] Refresca el texto visual del contador de vidas (ej. ❤️ x 3).
func update_stocks_ui() -> void:
	if stocks_label: stocks_label.text = "❤️ x " + str(stocks)


## [EJECUCIÓN: Solo Dueño Local] Modifica temporalmente las capas de colisión del motor.
## Permite atravesar plataformas semisólidas (unidireccionales) y las restaura tras 0.4 segundos.
func _do_drop_through() -> void:
	_dropping_through = true
	set_collision_mask_value(2, false) 
	velocity.y = 80.0                  
	await get_tree().create_timer(0.4).timeout
	set_collision_mask_value(2, true)  
	_dropping_through = false


## [EJECUCIÓN: Todos] Enciende o apaga el monitoreo de físicas e impactos de un área.
## Es la API centralizada diseñada para ser llamada desde las claves (keyframes) del AnimationPlayer.
## Corre en CADA copia local (dueño, servidor, espectadores) para que el propio
## atacante detecte el golpe en su pantalla sin depender de la red.
func set_hitbox_monitoring(hitbox_name: String, is_active: bool) -> void:
	# Buscador recursivo: Localiza el Area2D en los hijos sin importar qué tan profundo esté.
	var hitbox = find_child(hitbox_name, true, false) as Area2D
	if hitbox:
		hitbox.monitoring = is_active

		# Si la hitbox tiene un indicador visual (Sprite2D de debug), lo oculta o muestra en sincronía.
		var visual = hitbox.get_node_or_null("Sprite2D")
		if visual: visual.visible = is_active


## [EJECUCIÓN: Solo Dueño Local] El propio atacante reporta un golpe conectado.
## Si somos el servidor, aplica el daño de inmediato (como siempre). Si somos
## un cliente, muestra una vista previa cosmética instantánea en nuestra pantalla
## (sin esperar red) y le pide al servidor que confirme y transmita el golpe real
## al resto de los jugadores. Evita el desfase de ping para quien no es host.
func report_hit(target: Node, amount: int) -> void:
	if not target or not target.has_method("receive_damage"):
		return
	if multiplayer.is_server():
		target.receive_damage(amount, global_position)
	else:
		if target.has_method("preview_hit"):
			target.preview_hit()
		_request_apply_damage.rpc_id(1, target.get_path(), amount, global_position)


## [EJECUCIÓN: RPC - Solo Servidor] Recibe el reporte de golpe de un cliente y,
## confiando en su cálculo (ver report_hit), aplica el daño real de forma autoritativa.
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


## [EJECUCIÓN: Local] Vista previa cosmética e instantánea de haber sido golpeado,
## solo visible en la pantalla del atacante mientras espera la confirmación real
## del servidor. No toca física ni estados de red (eso lo hace apply_hit_effects).
func preview_hit() -> void:
	if not sprite: return
	sprite.modulate = Color(2, 0.3, 0.3, 1)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.15)
