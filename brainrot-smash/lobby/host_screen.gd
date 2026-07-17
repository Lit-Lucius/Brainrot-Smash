class_name LobbyHostScreen
extends Control

@onready var player_name: LineEdit = %PlayerName
@onready var host_button: Button = %HostButton
@onready var back_button: Button = %BackButton
@onready var error_label: Label = %ErrorLabel
@onready var error_timer: Timer = $ErrorTimer

# Nuevas referencias para poder darles estilo dinámicamente
@onready var title_label: Label = $MarginContainer2/VBoxContainer/Panel/Label
@onready var form_panel: PanelContainer = $"MarginContainer2/VBoxContainer/MarginContainer/Control/MarginContainer2_VBoxContainer_MarginContainer_Panel#PanelContainer"
@onready var player_label: Label = $"MarginContainer2/VBoxContainer/MarginContainer/Control/MarginContainer2_VBoxContainer_MarginContainer_Panel#PanelContainer/Panel_MarginContainer2_VBoxContainer_MarginContainer_Panel_MarginContainer2_VBoxContainer_MarginContainer_Panel#PanelContainer#MarginContainer/VBoxContainer/HBoxContainer/Label"

func _ready() -> void:
	AudioManager.play_music(AudioManager.music_lobby)
	# 1. Configuración de datos iniciales
	player_name.text = OS.get_environment("USERNAME") + (str(randi() % 1000) if OS.has_feature("editor") else "")
	player_name.caret_column = player_name.text.length()
	player_name.grab_focus()
	
	# 2. Conectar señales
	host_button.pressed.connect(_host)
	error_timer.timeout.connect(func() -> void: error_label.hide())
	error_label.hide()
	back_button.pressed.connect(func() -> void: Lobby.go_to_menu())
	
	# 3. Aplicar el Estilo Visual Unificado de Smash Brainrot
	_apply_visual_style()


func _host() -> void:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(Statics.PORT, Statics.MAX_CLIENTS)
	if err != OK:
		error_label.show()
		error_timer.stop()
		error_timer.start()
		return
	multiplayer.multiplayer_peer = peer
	Game.add_player(Statics.PlayerData.new(multiplayer.get_unique_id(), player_name.text, 0))
	Debug.add_to_window_title("Server")
	Game.update_player_id()
	get_tree().change_scene_to_file("res://lobby/character_select_screen.tscn")


func _apply_visual_style() -> void:
	# ── Fondo unificado de la pantalla ──────────────────────────────────────
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.06, 0.12) # Tono azul oscuro uniforme
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	move_child(bg, 0) # Lo enviamos detrás de todo

	# ── Estilo del Título superior ("Host") ──────────────────────────────────
	title_label.text = "CREAR PARTIDA"
	title_label.add_theme_font_size_override("font_size", 38)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1)) # Dorado
	title_label.add_theme_constant_override("outline_size", 6)
	title_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))

	# Quitar el fondo por defecto feo del panel del título para que flote elegantemente
	var title_panel: Panel = $MarginContainer2/VBoxContainer/Panel
	var transparent_style := StyleBoxEmpty.new()
	title_panel.add_theme_stylebox_override("panel", transparent_style)

	# ── Contenedor del Formulario (Panel de ingreso) ────────────────────────
	var form_style := StyleBoxFlat.new()
	form_style.bg_color = Color(0.08, 0.08, 0.18, 0.8)
	form_style.set_border_width_all(3)
	form_style.border_color = Color(0.3, 0.3, 0.5, 0.6) # Borde sutil
	form_style.set_corner_radius_all(12)
	form_style.content_margin_left = 25
	form_style.content_margin_right = 25
	form_style.content_margin_top = 25
	form_style.content_margin_bottom = 25
	form_panel.add_theme_stylebox_override("panel", form_style)

	# Estilo del texto "Player:" de la izquierda
	player_label.text = "Nombre:"
	player_label.add_theme_font_size_override("font_size", 18)
	player_label.add_theme_color_override("font_color", Color(0.8, 0.8, 1.0, 0.8))

	# ── Estilo del Campo de Texto (LineEdit) ──────────────────────────────
	var edit_style := StyleBoxFlat.new()
	edit_style.bg_color = Color(0.04, 0.04, 0.08, 0.9)
	edit_style.set_border_width_all(2)
	edit_style.border_color = Color(0.4, 0.4, 0.6, 0.5)
	edit_style.set_corner_radius_all(6)
	
	var edit_style_focus := edit_style.duplicate() as StyleBoxFlat
	edit_style_focus.border_color = Color(1.0, 0.85, 0.1, 0.8) # Borde dorado al escribir

	player_name.add_theme_stylebox_override("normal", edit_style)
	player_name.add_theme_stylebox_override("focus", edit_style_focus)
	player_name.add_theme_font_size_override("font_size", 16)
	player_name.add_theme_color_override("font_color", Color.WHITE)

	# ── Estilos de Botones (Host & Volver) ──────────────────────────────────
	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.12, 0.12, 0.24, 0.7)
	btn_normal.set_border_width_all(2)
	btn_normal.border_color = Color(0.3, 0.3, 0.5, 0.5)
	btn_normal.set_corner_radius_all(8)
	btn_normal.content_margin_top = 10
	btn_normal.content_margin_bottom = 10

	var btn_hover := StyleBoxFlat.new()
	btn_hover.bg_color = Color(0.18, 0.18, 0.35, 0.9)
	btn_hover.set_border_width_all(2)
	btn_hover.border_color = Color(1.0, 0.85, 0.1, 0.9) # Borde dorado brillante
	btn_hover.set_corner_radius_all(8)
	btn_hover.content_margin_top = 10
	btn_hover.content_margin_bottom = 10
	btn_hover.shadow_color = Color(1.0, 0.85, 0.1, 0.12)
	btn_hover.shadow_size = 5

	# Aplicar a Host Button
	host_button.text = "CREAR SERVIDOR"
	host_button.add_theme_stylebox_override("normal", btn_normal)
	host_button.add_theme_stylebox_override("hover", btn_hover)
	host_button.add_theme_stylebox_override("focus", btn_hover)
	host_button.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
	host_button.add_theme_color_override("font_hover_color", Color.WHITE)
	host_button.add_theme_font_size_override("font_size", 16)

	# Aplicar a Back Button
	back_button.text = "← VOLVER"
	back_button.add_theme_stylebox_override("normal", btn_normal)
	back_button.add_theme_stylebox_override("hover", btn_hover)
	back_button.add_theme_stylebox_override("focus", btn_hover)
	back_button.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
	back_button.add_theme_color_override("font_hover_color", Color.WHITE)
	back_button.add_theme_font_size_override("font_size", 14)

	# Ajustar el mensaje de error para que combine con el estilo
	error_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3)) # Rojo brillante de advertencia
	error_label.add_theme_font_size_override("font_size", 13)


func _on_back_button_pressed() -> void:
	AudioManager.play_menu_select()


func _on_host_button_pressed() -> void:
	AudioManager.play_menu_select()
