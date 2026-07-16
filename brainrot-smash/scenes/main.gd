extends Node2D

@export var player_scenes: Array[PackedScene] = [
	preload("res://characters/tts.tscn"),
	preload("res://characters/CadCCesito.tscn"),
	preload("res://characters/Tralalero.tscn"),
	preload("res://characters/Popeye.tscn"),
	preload("res://characters/Capuccino.tscn"),
	preload("res://characters/Adán.tscn"),
]
@export var kill_zone_y: float = 1000.0
# Temporary blacklist to register players already in respawn process
var _players_respawning: Array[String] = []

@onready var players: Node2D = $Players
@onready var spawn_points: Node2D = $SpawnPoints
# Referencia opcional a un Label en tu UI de Main para mostrar el mensaje
# Si no tienes uno, puedes crear un Label dentro de un CanvasLayer en tu escena Main
@onready var victory_label: Label = $VictoryLabel

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	AudioManager.play_music(AudioManager.music_battle)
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
		# Si estamos en tutorial y es el segundo jugador (ID 2, Tralalero)
		if Game.is_tutorial and player_data.id == 2:
			# 1. ¡LA CLAVE! Le damos la autoridad de físicas al jugador local (ID 1)
			# Esto hace que tu juego empiece a calcular su gravedad, caiga y reciba golpes.
			player_inst.set_multiplayer_authority(1)
			
			# 2. Desactivamos el sincronizador de red para que no busque inputs del rival
			var synchronizer = player_inst.get_node_or_null("MultiplayerSynchronizer")
			if synchronizer:
				synchronizer.set_process(false)
				synchronizer.set_physics_process(false)
			
			# 3. Si tu script de personaje tiene la variable de Dummy, la activamos
			if "is_dummy" in player_inst:
				player_inst.is_dummy = true

	# HUD normal
	var hud: Node = (load("res://ui/hud.tscn") as PackedScene).instantiate()
	add_child(hud)
	
	# ── INSTANCIAR TUTORIAL EN PANTALLA ─────────────────────────────────────
	if Game.is_tutorial:
		var tutorial_ui = load("res://ui/tutorial_manager.tscn").instantiate()
		add_child(tutorial_ui)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _physics_process(_delta: float) -> void:
	# Solo el servidor calcula esto
	if not multiplayer.is_server():
		return

	var players_found = find_children("*", "Player", true, false)
	
	for child in players_found:
		# Si el nombre del jugador ya está en la lista negra, lo ignoramos por completo
		if _players_respawning.has(child.name):
			continue
			
		if child.global_position.y > kill_zone_y:
			print("¡ALERTA! El jugador ", child.name, " cruzó el límite. Procesando muerte...")
			
			# 1. Metemos de inmediato al jugador en la lista negra usando su nombre (ID)
			_players_respawning.append(child.name)
			
			# 2. Congelamos su movimiento para que no siga cayendo
			child.velocity = Vector2.ZERO
			
			# 3. Llamamos a su función de muerte original (aquí adentro se restan las vidas)
			child.die()
			
			# 4. COMPROBACIÓN CRUCIAL: Verificamos si al jugador aún le quedan vidas tras morir.
			# Si sus stocks son mayores a 0, significa que va a reaparecer, así que programamos su salida de la lista negra.
			# Si llegó a 0 (o menos), se queda en la lista negra para SIEMPRE, evitando que este bucle lo procese de nuevo.
			if child.stocks > 0:
				get_tree().create_timer(1.0).timeout.connect(
					func(): 
						# Seguridad por si acaso el nodo ya fue borrado al cambiar de escena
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
			
	# Enviamos el anuncio de victoria con el nombre real de tu estructura de datos
	show_victory_screen.rpc(winner_name + " GANA LA PARTIDA")
	Debug.log("aaa")

@rpc("any_peer", "call_local", "reliable")
func show_victory_screen(message: String) -> void:
	# 1. Activamos el modo victoria en la cámara
	var camera = get_tree().root.find_child("Camera2D", true, false)
	var cam_point = get_node_or_null("VictoryCamPoint") # Tu Marker2D en main
	
	if camera and cam_point:
		camera.is_victory_mode = true
		camera.victory_target = cam_point.global_position
		# Ajusta este valor: 1.0 es normal, 0.8 es más alejado (se ve más mapa)
		camera.victory_zoom = 0.8 

	# 2. Mostramos el mensaje (que ahora se verá limpio y centrado gracias al CanvasLayer)
	if victory_label:
		victory_label.text = message
		victory_label.show()
		
	set_physics_process(false)
	await get_tree().create_timer(4.0).timeout
	
	if multiplayer.is_server():
		_regresar_a_sala_espera.rpc()

@rpc("reliable", "call_local")
func _regresar_a_sala_espera() -> void:
	set_physics_process(true)
	
	# Si estábamos en el tutorial, regresamos directamente al menú principal
	if Game.is_tutorial:
		Game.is_tutorial = false # Apagamos la bandera del tutorial
		Lobby.reset()
		get_tree().change_scene_to_file("res://ui/main_menu.tscn")
		return
		
	# Comportamiento multijugador normal
	var current_player = Game.get_current_player()
	if current_player:
		current_player.vote = false
	
	get_tree().change_scene_to_file("res://lobby/character_select_screen.tscn")
