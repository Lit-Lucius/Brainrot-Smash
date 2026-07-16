class_name MainMenu
extends Control

@onready var host: Button = %Host
@onready var join: Button = %Join
@onready var credits: Button = %Credits
@onready var quit: Button = %Quit
@onready var tutorial_button: Button = %Tutorial # Asegúrate de crear este botón en tu main_menu.tscn
@onready var title_label: Label = $MarginContainer3/Label
@onready var logo_rect: TextureRect = $MarginContainer2/TextureRect

func _ready() -> void:
	AudioManager.play_music(AudioManager.music_lobby)
	# 1. Configurar eventos de botones
	quit.pressed.connect(func() -> void: get_tree().quit())
	host.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://lobby/host_screen.tscn"))
	join.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://lobby/join_screen.tscn"))
	credits.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://ui/credits.tscn"))

	# 2. Aplicar el Estilo Visual Unificado
	_apply_visual_style()
	
	if tutorial_button:
		tutorial_button.pressed.connect(_on_tutorial_pressed)
		_apply_tutorial_button_style()
		
	# 3. Hacer foco en el primer botón
	host.grab_focus()
	
func _on_tutorial_pressed() -> void:
	AudioManager.play_menu_select()
	Lobby.reset()
	Game.is_tutorial = true # ¡Marcamos que inicia el tutorial!
	
	Game.players.clear()
	
	# ID 1: Jugador Principal (TTS)
	var p1 = Statics.PlayerData.new(1, "TT Sahur")
	p1.character = 0 # <── CAMBIADO AQUÍ (Índice de TTS en player_scenes de main.gd)
	Game.add_player(p1)
	
	# ID 2: Bot Estático (Tralalero)
	var p2 = Statics.PlayerData.new(2, "Tralalero")
	p2.character = 2 # <── CAMBIADO AQUÍ (Índice de Tralalero en player_scenes de main.gd)
	Game.add_player(p2)
	
	# 2. Cargar directamente tu escena principal "main.tscn"
	var err = get_tree().change_scene_to_file("res://scenes/main.tscn")
	if err != OK:
		push_error("No se pudo cargar res://scenes/main.tscn")


func _apply_tutorial_button_style() -> void:
	# Estilo del botón del tutorial para que combine con el resto del menú
	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.12, 0.12, 0.24, 0.7)
	btn_normal.set_border_width_all(2)
	btn_normal.border_color = Color(0.3, 0.3, 0.5, 0.5)
	btn_normal.set_corner_radius_all(8)

	var btn_hover := StyleBoxFlat.new()
	btn_hover.bg_color = Color(0.18, 0.18, 0.35, 0.9)
	btn_hover.set_border_width_all(2)
	btn_hover.border_color = Color(1.0, 0.85, 0.1, 0.9) # Oro brillante
	btn_hover.set_corner_radius_all(8)
	btn_hover.shadow_color = Color(1.0, 0.85, 0.1, 0.12)
	btn_hover.shadow_size = 5

	tutorial_button.add_theme_stylebox_override("normal", btn_normal)
	tutorial_button.add_theme_stylebox_override("hover", btn_hover)
	tutorial_button.add_theme_stylebox_override("focus", btn_hover)
	tutorial_button.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
	tutorial_button.add_theme_color_override("font_hover_color", Color.WHITE)
	tutorial_button.add_theme_font_size_override("font_size", 16)

func _apply_visual_style() -> void:
	# ── Fondo unificado de la pantalla ──────────────────────────────────────
	# Creamos un ColorRect de fondo para asegurar el mismo tono azul oscuro
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.06, 0.12) # El mismo tono oscuro del selector
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	move_child(bg, 0) # Lo mandamos al fondo de todo

	# ── Personalizar el Título ──────────────────────────────────────────────
	title_label.text = "SMASH BRAINROT"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 54)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1)) # Amarillo/Dorado
	title_label.add_theme_constant_override("outline_size", 8)
	title_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))

	# ── Estilos de Botones (Normal, Focus y Hover) ──────────────────────────
	var style_normal := StyleBoxFlat.new()
	style_normal.bg_color = Color(0.12, 0.12, 0.24, 0.6)
	style_normal.set_border_width_all(2)
	style_normal.border_color = Color(0.3, 0.3, 0.5, 0.5)
	style_normal.set_corner_radius_all(8)
	style_normal.content_margin_top = 10
	style_normal.content_margin_bottom = 10

	var style_hover := StyleBoxFlat.new()
	style_hover.bg_color = Color(0.18, 0.18, 0.35, 0.8)
	style_hover.set_border_width_all(2)
	style_hover.border_color = Color(1.0, 0.85, 0.1, 0.9) # Borde dorado brillante
	style_hover.set_corner_radius_all(8)
	style_hover.content_margin_top = 10
	style_hover.content_margin_bottom = 10
	
	# Efecto sutil de sombra dorada al pasar el mouse o enfocar
	style_hover.shadow_color = Color(1.0, 0.85, 0.1, 0.15)
	style_hover.shadow_size = 6

	# Aplicar estilos a cada uno de los botones
	var buttons = [host, join, credits, quit]
	for btn in buttons:
		btn.add_theme_stylebox_override("normal", style_normal)
		btn.add_theme_stylebox_override("hover", style_hover)
		btn.add_theme_stylebox_override("focus", style_hover) # Para navegación con teclado/mando
		btn.add_theme_stylebox_override("pressed", style_hover)
		btn.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_color_override("font_focus_color", Color.WHITE)
		btn.add_theme_font_size_override("font_size", 18)

	# ── Decoración del Logo ─────────────────────────────────────────────────
	# Le añadimos un pequeño marco estético al logo/textura del juego
	var logo_panel := PanelContainer.new()
	var logo_style := StyleBoxFlat.new()
	logo_style.bg_color = Color(0.04, 0.04, 0.08, 0.5)
	logo_style.set_border_width_all(3)
	logo_style.border_color = Color(1.0, 0.85, 0.1, 0.4) # Borde dorado suave
	logo_style.set_corner_radius_all(15)
	logo_style.content_margin_left = 10
	logo_style.content_margin_right = 10
	logo_style.content_margin_top = 10
	logo_style.content_margin_bottom = 10
	
	# Reparentamos la textura del logo dentro del nuevo contenedor estilizado
	var parent_container = logo_rect.get_parent()
	parent_container.remove_child(logo_rect)
	logo_panel.add_theme_stylebox_override("panel", logo_style)
	logo_panel.add_child(logo_rect)
	parent_container.add_child(logo_panel)


func _on_host_pressed() -> void:
	AudioManager.play_menu_select()


func _on_join_pressed() -> void:
	AudioManager.play_menu_select()


func _on_credits_pressed() -> void:
	AudioManager.play_menu_select()


func _on_quit_pressed() -> void:
	AudioManager.play_menu_select()
