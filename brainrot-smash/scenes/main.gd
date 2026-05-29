extends Node2D

@export var player_escene: PackedScene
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
		var player_inst = player_escene.instantiate()    
		# IMPORTANTE: El nombre debe ser el ID para que ambas ventanas
		# reconozcan que están hablando del mismo objeto.
		player_inst.name = str(player_data.id)
		players.add_child(player_inst, true)
		
		# ¡ESTA LÍNEA ES VITAL!  
		# Sin esto, el Synchronizer no sabe quién manda.
		player_inst.set_multiplayer_authority(player_data.id)

		var spawn_point = spawn_points.get_child(i)
		player_inst.global_position = spawn_point.global_position
		player_inst.setup(player_data)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
# Función que llama el servidor cuando alguien se queda con 0 stocks
func player_eliminated(lost_player_id: String) -> void:
	if not multiplayer.is_server():
		return
		
	# Buscamos quién es el jugador que queda en pie.
	# Asumiendo que es un juego de 1v1, si pierde uno, gana el otro.
	var winner_name: String = "Rival"
	
	for child in get_children():
		if child is Player and child.name != lost_player_id:
			# Encontró al jugador que no murió; este es el ganador
			# Si guardaste el nombre real en el label.text del setup, lo usamos:
			winner_name = child.label.text 
			break
			
	# Enviamos el anuncio de victoria a todos los clientes por RPC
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
