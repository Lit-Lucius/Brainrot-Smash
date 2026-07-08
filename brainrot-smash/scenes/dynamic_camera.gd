extends Camera2D

# --- CONFIGURACIÓN DE LÍMITES Y SUAVIDAD ---
@export var smooth_speed: float = 8.0       # Qué tan rápido/suave sigue a los jugadores
@export var zoom_speed: float = 4.0         # Qué tan suave cambia el tamaño de la pantalla
@export var padding: Vector2 = Vector2(150, 100) # Margen extra para que no queden al borde de la pantalla

# --- LÍMITES DE ACERCAMIENTO Y ALEJAMIENTO (ZOOM) ---
@export var max_zoom: float = 1.8           # Zoom máximo (Muy cerca cuando están pegados)
@export var min_zoom: float = 0.6           # Zoom mínimo (Muy lejos cuando se separan)

func _physics_process(delta: float) -> void:
	# 1. Obtener la lista de todos los jugadores vivos en la partida
	var targets = get_tree().get_nodes_in_group("players")
	if targets.is_empty():
		return

	# 2. Calcular el centro del grupo y la caja que los contiene a todos
	var center = Vector2.ZERO
	var min_pos = targets[0].global_position
	var max_pos = targets[0].global_position

	for target in targets:
		center += target.global_position
		min_pos.x = minf(min_pos.x, target.global_position.x)
		min_pos.y = minf(min_pos.y, target.global_position.y)
		max_pos.x = maxf(max_pos.x, target.global_position.x)
		max_pos.y = maxf(max_pos.y, target.global_position.y)

	center /= targets.size()

	# 3. Mover suavemente la cámara hacia el punto central calculado
	global_position = global_position.lerp(center, smooth_speed * delta)

	# 4. Calcular el Zoom dinámico basado en la distancia máxima entre jugadores
	var screen_size = get_viewport_rect().size
	
	# Cuánto miden el ancho y alto del grupo sumando el margen (padding)
	var group_size_x = (max_pos.x - min_pos.x) + padding.x * 2
	var group_size_y = (max_pos.y - min_pos.y) + padding.y * 2

	# Descubrir qué factor de zoom es necesario para que quepan tanto a lo ancho como a lo alto
	var zoom_factor_x = screen_size.x / group_size_x
	var zoom_factor_y = screen_size.y / group_size_y
	
	# Elegimos el zoom más pequeño (más alejado) para asegurar que nadie se salga
	var target_zoom_value = minf(zoom_factor_x, zoom_factor_y)
	
	# Limitar el zoom para que no se acerque demasiado ni se aleje al infinito
	target_zoom_value = clampf(target_zoom_value, min_zoom, max_zoom)

	# 5. Aplicar el zoom suavizado de forma uniforme en X e Y
	var target_zoom = Vector2(target_zoom_value, target_zoom_value)
	zoom = zoom.lerp(target_zoom, zoom_speed * delta)
