extends Node2D

@export var player_escene: PackedScene
@onready var players: Node2D = $Players
@onready var spawn_points: Node2D = $SpawnPoints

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
