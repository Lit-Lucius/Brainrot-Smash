extends Node2D

@export var player_scenes: Array[PackedScene] = [
	preload("res://characters/tts.tscn"),
	preload("res://characters/CadCCesito.tscn"),
	preload("res://characters/Tralalero.tscn"),
	preload("res://characters/Popeye.tscn"),
	preload("res://characters/Capuccino.tscn"),
	preload("res://characters/Adán.tscn"),
]
@export var pause_menu_scene: PackedScene
@export var kill_zone_y: float = 1000.0
# Temporary blacklist to register players already in respawn process
var _players_respawning: Array[String] = []

@onready var players: Node2D = $Players
@onready var spawn_points: Node2D = $SpawnPoints
@onready var victory_ui: CanvasLayer = $VictoryUI
@onready var victory_label: Label = %VictoryLabel

# ── VARIABLE NUEVA PARA GUARDAR LA INSTANCIA DE LA PAUSA ─────────────────
var pause_menu_inst: PauseManager = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	
	AudioManager.play_music(AudioManager.music_battle)
	
	if victory_ui:
		victory_ui.hide()
	# ── INSTANCIAR EL MENÚ DE PAUSA PRIMERO QUE TODO ─────────────────────
	# Cargamos e instanciamos la escena de pausa creada en el paso anterior
	if pause_menu_scene:
		pause_menu_inst = pause_menu_scene.instantiate() as PauseManager
		add_child(pause_menu_inst)
	else:
		# ¡PLAN DE EMERGENCIA! Si te olvidaste de arrastrarlo, lo cargamos por código de forma directa
		print("[Main] Advertencia: pause_menu_scene no asignado en el Inspector. Intentando carga por ruta fija...")
		var ruta_fija = load("res://ui/pause_manager.tscn") as PackedScene
		if ruta_fija:
			pause_menu_inst = ruta_fija.instantiate() as PauseManager
			add_child(pause_menu_inst)
			print("[Main] ¡Éxito cargando menú de pausa desde la ruta fija!")
		else:
			push_error("[Main] CRÍTICO: No se encontró el archivo 'pause_manager.tscn' en res://ui/")
	if Game.players.is_empty():
		Game.players.append(Statics.PlayerData.new(1, "Player_1"))
		Game.players.append(Statics.PlayerData.new(2, "Dummy_2")) 
		
	for i in Game.players.size():
		var player_data = Game.players[i]
		var character_index = clampi(player_data.character, 0, player_scenes.size() - 1)
		var player_inst = player_scenes[character_index].instantiate()
		
		player_inst.name = str(player_data.id)
		players.add_child(player_inst, true)
		
		var spawn_point = spawn_points.get_child(i)
		player_inst.global_position = spawn_point.global_position
		player_inst.setup(player_data)
		
		# ── LÓGICA DE BOT ESTÁTICO EN TUTORIAL ──────────────────────────────
		if Game.is_tutorial and player_data.id == 2:
			player_inst.set_multiplayer_authority(1)
			
			var synchronizer = player_inst.get_node_or_null("MultiplayerSynchronizer")
			if synchronizer:
				synchronizer.set_process(false)
				synchronizer.set_physics_process(false)
			
			if "is_dummy" in player_inst:
				player_inst.is_dummy = true

	# HUD normal
	var hud: Node = (load("res://ui/hud.tscn") as PackedScene).instantiate()
	add_child(hud)
	
	# ── INSTANCIAR TUTORIAL EN PANTALLA ─────────────────────────────────────
	if Game.is_tutorial:
		var tutorial_ui = load("res://ui/tutorial_manager.tscn").instantiate()
		add_child(tutorial_ui)

# Deja _process limpio o vacío como estaba originalmente:
func _process(delta: float) -> void:
	pass

# Añadimos la función nativa de eventos que fuerza la captura de la tecla
# En main.gd:
func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("pause"):
		print("¡TECLA P DETECTADA EN HARDWARE!")
		print("[DIAGNÓSTICO] ¿pause_menu_inst existe?: ", "SÍ" if pause_menu_inst != null else "NO, ES NULL")
		if pause_menu_inst:
			print("[DIAGNÓSTICO] Clase del nodo: ", pause_menu_inst.get_class())
		_handle_pause_request()

func _handle_pause_request() -> void:
	# Ahora comprobamos si el CanvasLayer principal está visible
	if victory_ui and victory_ui.visible:
		print("[Main] ¡BLOQUEADO! No se puede pausar porque victory_ui está VISIBLE.")
		return

	print("[Main] ¡Filtros pasados con éxito! Llamando al menú de pausa...")

	if Game.is_tutorial:
		pause_menu_inst._show_tutorial_pause()
	else:
		if multiplayer.has_multiplayer_peer():
			var mi_id = multiplayer.get_unique_id()
			pause_menu_inst.rpc("request_pause", mi_id)
		else:
			print("[Main] Sin red multijugador detectada. Forzando pausa local del tutorial.")
			pause_menu_inst._show_tutorial_pause()

func _physics_process(_delta: float) -> void:
	# Solo el servidor calcula esto
	if not multiplayer.is_server():
		return

	var players_found = find_children("*", "Player", true, false)
	
	for child in players_found:
		if _players_respawning.has(child.name):
			continue
			
		if child.global_position.y > kill_zone_y:
			print("¡ALERTA! El jugador ", child.name, " cruzó el límite. Procesando muerte...")
			_players_respawning.append(child.name)
			child.velocity = Vector2.ZERO
			child.die()
			
			# ── MODIFICACIÓN DE MUERTE EN TUTORIAL ──────────────────────────────
			# Si estamos en el tutorial, el bot o el jugador siempre reaparecen sin importar sus stocks
			if Game.is_tutorial:
				# Nos aseguramos de mantener un número alto de vidas
				child.stocks = 99
				get_tree().create_timer(1.0).timeout.connect(
					func(): 
						if _players_respawning.has(child.name):
							_players_respawning.erase(child.name)
				)
			else:
				# Comportamiento normal multijugador
				if child.stocks > 0:
					get_tree().create_timer(1.0).timeout.connect(
						func(): 
							if _players_respawning.has(child.name):
								_players_respawning.erase(child.name)
					)
				else:
					print("El jugador ", child.name, " ha sido eliminado definitivamente. No habrá respawn.")

# Función que llama el servidor cuando alguien se queda con 0 stocks
func player_eliminated(lost_player_id: String) -> void:
	if not multiplayer.is_server():
		return
		
	var winner_name: String = "Alguien"
	
	# Buscamos en la lista oficial de la red quién NO es el que perdió
	for player_data in Game.players:
		if str(player_data.id) != lost_player_id:
			winner_name = player_data.name
			break
			
	show_victory_screen.rpc(winner_name + " GANA LA PARTIDA")
	Debug.log("aaa")

@rpc("any_peer", "call_local", "reliable")
func show_victory_screen(message: String) -> void:
	if pause_menu_inst and pause_menu_inst.visible:
		pause_menu_inst.force_resume()

	var camera = get_tree().root.find_child("Camera2D", true, false)
	var cam_point = get_node_or_null("VictoryCamPoint")
	
	if camera and cam_point:
		camera.is_victory_mode = true
		camera.victory_target = cam_point.global_position
		camera.victory_zoom = 0.8 

	if victory_ui and victory_label:
		# ── Estilizar el Panel del Marco ────────────────────────────────────
		var panel_container: PanelContainer = victory_ui.get_node("CenterContainer/PanelContainer")
		var marco_style := StyleBoxFlat.new()
		marco_style.bg_color = Color(0.08, 0.08, 0.15, 0.95) # Azul insignia profundo
		marco_style.set_border_width_all(4)
		marco_style.border_color = Color(1.0, 0.85, 0.1) # Dorado brillante
		marco_style.set_corner_radius_all(12)
		marco_style.shadow_color = Color(1.0, 0.85, 0.1, 0.25) # Aura dorada
		marco_style.shadow_size = 15
		panel_container.add_theme_stylebox_override("panel", marco_style)

		# ── Estilizar el Texto de Victoria ─────────────────────────────────
		victory_label.text = message.to_upper()
		victory_label.add_theme_font_size_override("font_size", 24)
		victory_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8)) # Color crema premium
		victory_label.add_theme_constant_override("outline_size", 6)
		victory_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1, 1.0)) # Contorno ultra marcado

		victory_ui.show()
		
	set_physics_process(false)
	await get_tree().create_timer(4.0).timeout
	
	if multiplayer.is_server():
		_regresar_a_sala_espera.rpc()

@rpc("reliable", "call_local")
func _regresar_a_sala_espera() -> void:
	# ── ¡SOLUCIÓN CRÍTICA! ──
	# Despausamos el motor para todos los jugadores (Host y Clientes) 
	# antes de cargar la pantalla de selección de personajes.
	get_tree().paused = false
	set_physics_process(true)
	
	if Game.is_tutorial:
		Game.is_tutorial = false
		Lobby.reset()
		get_tree().change_scene_to_file("res://ui/main_menu.tscn")
		return
		
	var current_player = Game.get_current_player()
	if current_player:
		current_player.vote = false
	
	get_tree().change_scene_to_file("res://lobby/character_select_screen.tscn")
