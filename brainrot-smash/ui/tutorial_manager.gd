# res://ui/tutorial_manager.gd
class_name TutorialManager
extends CanvasLayer

signal tutorial_step_changed(step_index: int)

var current_step: int = 0
var tutorial_active: bool = false

# Lista de instrucciones del tutorial paso a paso con BBCode de colores
var tutorial_steps: Array[Dictionary] = [
	{
		"title": "BIENVENIDO A SMASH BRAINROT",
		"desc": "¡Aquí aprenderás las bases de la locura y el meme dominador!"
	},{
		"title": "MENÚ DE PAUSA",
		"desc": "Antes que nada, si surge cualquier inconveniente mientras juegas, puedes solicitar o aceptar una pausa con la tecla [font_size=18][color=#ffd91a][b]P[/b][/color][/font_size]"
	},
	{
		"title": "¿CÓMO FUNCIONA EL DAÑO?",
		"desc": "A diferencia de otros juegos, aquí el porcentaje de daño [color=#ff4d4d][b]acumulado (%)[/b][/color] hace que salgas volando [color=#ff4d4d][b]más lejos[/b][/color] con cada golpe."
	},
	{
		"title": "MOVIMIENTO BÁSICO",
		"desc": "Usa las teclas [color=#ffd91a][b]A y D[/b][/color] para moverte a la izquierda y derecha.\nPresiona [color=#ffd91a][b]W[/b][/color] para saltar."
	},
	{
		"title": "MOVIMIENTO BÁSICO",
		"desc": "Prueba también presionar [color=#ffd91a][b]S[/b][/color] sobre una plataforma para [color=#ffd91a][b]bajar[/b][/color] de ella."
	},
	{
		"title": "ATAQUE BÁSICO",
		"desc": "Presiona la tecla [color=#ffd91a][b]J[/b][/color] para golpear.\nPuedes presionar el botón repetidamente para hacer un combo de hasta [color=#ffd91a][b]3 golpes[/b][/color]."
	},
	{
		"title": "ATAQUES ESPECIALES",
		"desc": "Presiona la tecla [color=#ffd91a][b]K[/b][/color].\nLos ataques especiales definen tu personaje y, mientras [color=#ffd91a][b]más tiempo[/b][/color] los cargues, más daño hacen."
	},
	{
		"title": "¿CÓMO SE GANA?",
		"desc": "¡Saca a tu oponente del escenario para quitarle vidas!\nGanas cuando el rival se quede con [color=#ff4d4d][b]0 Stocks[/b][/color]."
	},
	{
		"title": "¡FIN DEL ENTRENAMIENTO!",
		"desc": "Estás listo para el Brainrot definitivo. Volviendo al menú principal..."
	}
]

@onready var panel_container: PanelContainer = $PanelContainer
@onready var title_label: Label = %TitleLabel
@onready var desc_label: RichTextLabel = %DescLabel

# Label dinámico para indicar el botón de continuar
var helper_label: Label

func _ready() -> void:
	AudioManager.play_music(AudioManager.music_character_select)
	# 1. Forzar la activación del BBCode en el RichTextLabel
	desc_label.bbcode_enabled = true
	
	# 2. Configurar comportamiento y jerarquía de la UI para que se auto-ajuste verticalmente
	_setup_ui_properties()
	
	# 3. Crear el helper "Espacio: Siguiente" dinámicamente en el VBoxContainer
	_create_helper_label()
	
	# 4. Aplicar el Estilo Visual Unificado
	_apply_visual_style()
	
	# 5. Mostrar el primer paso
	show_step(0)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"): 
		next_step()

func show_step(index: int) -> void:
	if index >= tutorial_steps.size():
		finish_tutorial()
		return
		
	current_step = index
	var step_data = tutorial_steps[index]
	title_label.text = step_data["title"]
	desc_label.text = "[center]" + step_data["desc"] + "[/center]"
	
	# Actualizar el texto del ayudante según el paso
	if helper_label:
		if index == tutorial_steps.size() - 1:
			helper_label.text = "Cerrando..."
		else:
			helper_label.text = "ESPACIO / ENTER: Siguiente ➔"
	
	# ── TRUCO DE REAJUSTE ESTRICTO ──────────────────────────────────────────
	# 1. Reseteamos el tamaño del panel a su valor mínimo absoluto (0,0)
	panel_container.size = Vector2.ZERO
	# 2. Obligamos a Godot a recalcular inmediatamente el tamaño de los hijos en este frame
	panel_container.reset_size()
	# ────────────────────────────────────────────────────────────────────────
	
	# Si es el último paso, volver automáticamente al menú en unos segundos
	if index == tutorial_steps.size() - 1:
		await get_tree().create_timer(4.0).timeout
		finish_tutorial()

func next_step() -> void:
	if current_step < tutorial_steps.size() - 1:
		show_step(current_step + 1)

func finish_tutorial() -> void:
	Game.is_tutorial = false
	if Lobby.has_method("reset"):
		Lobby.reset()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/main_menu.tscn")

func _setup_ui_properties() -> void:
	# Ajustar el ancho fijo, pero dejar que la altura sea 100% automática (0)
	panel_container.custom_minimum_size = Vector2(480, 0)
	
	# Configurar el anclaje arriba al centro
	panel_container.set_anchors_preset(Control.PRESET_CENTER_TOP)
	
	# Offsets horizontales estrictos para centrarlo (eje X), pero dejando el eje Y libre
	panel_container.offset_left = -240
	panel_container.offset_right = 240
	panel_container.offset_top = 20
	# Limpiamos el offset_bottom para que NO se estire hacia abajo de forma forzada
	panel_container.offset_bottom = 0
	
	# Crecimiento simétrico horizontal, y crecimiento natural hacia abajo
	panel_container.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel_container.grow_vertical = Control.GROW_DIRECTION_END
	
	# Bloquear cualquier expansión automática no deseada
	panel_container.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel_container.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	
	# Configurar descripción para expandirse horizontalmente y ajustarse verticalmente
	desc_label.fit_content = true
	desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

func _create_helper_label() -> void:
	# Buscamos el VBoxContainer dentro del PanelContainer
	var vbox = panel_container.get_child(0)
	if vbox is VBoxContainer:
		helper_label = Label.new()
		helper_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		
		# Le damos un pequeño margen superior para separarlo del texto explicativo
		helper_label.size_flags_vertical = Control.SIZE_SHRINK_END
		
		# Lo agregamos al final del contenedor vertical
		vbox.add_child(helper_label)

func _apply_visual_style() -> void:
	# Fondo del cartel de instrucciones (Azul oscuro translúcido con borde dorado)
	var box_style := StyleBoxFlat.new()
	box_style.bg_color = Color(0.06, 0.06, 0.14, 0.9)
	box_style.set_border_width_all(3)
	box_style.border_color = Color(1.0, 0.85, 0.1, 0.9) # Oro Smash
	box_style.set_corner_radius_all(12)
	box_style.content_margin_top = 12
	box_style.content_margin_bottom = 12
	box_style.content_margin_left = 25
	box_style.content_margin_right = 25
	panel_container.add_theme_stylebox_override("panel", box_style)
	
	# Estilo del Título
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 18)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	title_label.add_theme_constant_override("outline_size", 5)
	title_label.add_theme_color_override("font_outline_color", Color.BLACK)
	
	# Estilo de la descripción
	desc_label.add_theme_font_size_override("normal_font_size", 14)
	desc_label.add_theme_color_override("default_color", Color(0.9, 0.9, 0.95))
	
	# Estilo del helper dinámico "Espacio: Siguiente"
	if helper_label:
		helper_label.add_theme_font_size_override("font_size", 11)
		helper_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7)) # Gris azulado suave
