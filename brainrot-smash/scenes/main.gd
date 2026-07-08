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
	if Game.players.is_empty():
		Game.players.append(Statics.PlayerData.new(1, "Player_1"))
		Game.players.append(Statics.PlayerData.new(2, "Dummy_2")) # Un segundo "muñeco"
	for i in Game.players.size():
		var player_data = Game.players[i]
		var character_index = clampi(player_data.character, 0, player_scenes.size() - 1)
		var player_inst = player_scenes[character_index].instantiate()
		
		# 1. Asignamos el nombre del nodo primero para evitar colisiones de rutas
		player_inst.name = str(player_data.id)
		
		# 2. LO METEMOS AL ÁRBOL INMEDIATAMENTE (Esto despierta el Label, Synchronizer, etc.)
		players.add_child(player_inst, true)
		
		# 3. AHORA QUE EXISTE EN EL MUNDO, le pasamos la posición y corremos el setup de red
		var spawn_point = spawn_points.get_child(i)
		player_inst.global_position = spawn_point.global_position
		player_inst.setup(player_data)

	# HUD: cargado después de que todos los jugadores están en la escena
	var hud: Node = (load("res://ui/hud.tscn") as PackedScene).instantiate()
	add_child(hud)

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
			
			# 3. Llamamos a su función de muerte original
			child.die()
			
			# 4. Esperamos un segundo (tiempo de sobra para que el respawn ocurra y se mueva arriba)
			# Luego lo removemos de la lista negra para que pueda volver a morir en el futuro
			get_tree().create_timer(1.0).timeout.connect(
				func(): _players_respawning.erase(child.name)
			)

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

@rpc("any_peer", "call_local", "reliable")
func show_victory_screen(message: String) -> void:
	# 1. Mostramos el mensaje en la pantalla de todos
	if victory_label:
		victory_label.text = message
		victory_label.show()
	else:
		print("--- " + message + " ---")
		
	# 2. Pausamos acciones físicas del juego para evitar el spam de errores de red
	set_physics_process(false)
	
	# 3. Esperamos 4 segundos para que se vea el cartel del ganador
	await get_tree().create_timer(4.0).timeout
	
	# 4. VOLVER AL WAITING SCREEN JUNTOS (Solo lo ordena el Servidor)
	if multiplayer.is_server():
		_regresar_a_sala_espera.rpc()

@rpc("reliable", "call_local")
func _regresar_a_sala_espera() -> void:
	# Reactivamos la física antes del cambio para evitar congelamientos futuros
	set_physics_process(true)
	
	# Cambiamos a la pantalla de espera manteniendo la conexión de red intacta
	get_tree().change_scene_to_file("res://lobby/waiting_screen.tscn")
