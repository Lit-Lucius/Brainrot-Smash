class_name LobbyJoinScreen
extends Control

@onready var player_name: LineEdit = %PlayerName
@onready var ip: LineEdit = %IP
@onready var join_button: Button = %JoinButton
@onready var back_button: Button = %BackButton
@onready var error_label: Label = %ErrorLabel
@onready var error_timer: Timer = $ErrorTimer
@onready var message_container: Panel = %MessageContainer
@onready var joining_server: MarginContainer = %JoiningServer
@onready var connection_failed: MarginContainer = %ConnectionFailed
@onready var cancel_button: Button = %CancelButton

# Referencias adicionales para dar estilo dinámicamente
@onready var title_label: Label = $MarginContainer2/VBoxContainer/Panel/Label
@onready var form_panel: PanelContainer = $"MarginContainer2/VBoxContainer/MarginContainer/Control/MarginContainer2_VBoxContainer_MarginContainer_Panel#PanelContainer"
@onready var player_label: Label = $"MarginContainer2/VBoxContainer/MarginContainer/Control/MarginContainer2_VBoxContainer_MarginContainer_Panel#PanelContainer/Panel_MarginContainer2_VBoxContainer_MarginContainer_Panel_MarginContainer2_VBoxContainer_MarginContainer_Panel#PanelContainer#MarginContainer/VBoxContainer/HBoxContainer/Label"
@onready var ip_label: Label = $"MarginContainer2/VBoxContainer/MarginContainer/Control/MarginContainer2_VBoxContainer_MarginContainer_Panel#PanelContainer/Panel_MarginContainer2_VBoxContainer_MarginContainer_Panel_MarginContainer2_VBoxContainer_MarginContainer_Panel#PanelContainer#MarginContainer/VBoxContainer/HBoxContainer2/Label"

# Referencias de la pantalla flotante de carga (CanvasLayer)
@onready var loading_label: Label = $CanvasLayer/MessageContainer/JoiningServer/VBoxContainer/Label
@onready var failed_label: Label = $CanvasLayer/MessageContainer/ConnectionFailed/VBoxContainer/Label

func _ready() -> void:
	AudioManager.play_music(AudioManager.music_lobby)
	# 1. Configuración de datos iniciales
	player_name.text = OS.get_environment("USERNAME") + (str(randi() % 1000) if OS.has_feature("editor") else "")
	join_button.pressed.connect(_join)
	error_timer.timeout.connect(func() -> void: error_label.hide())
	error_label.hide()
	back_button.pressed.connect(func() -> void: Lobby.go_to_menu())
	multiplayer.connected_to_server.connect(_handle_connected_to_server)
	multiplayer.connection_failed.connect(_handle_connection_failed)
	
	message_container.hide()
	joining_server.hide()
	connection_failed.hide()
	
	cancel_button.pressed.connect(_handle_cancel_pressed)
	
	# 2. Aplicar el Estilo Visual Unificado
	_apply_visual_style()


func _join() -> void:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(ip.text if ip.text else "localhost", Statics.PORT)
	if err != OK:
		error_label.show()
		error_timer.stop()
		error_timer.start()
		return
	
	multiplayer.multiplayer_peer = peer
	
	get_tree().paused = true
	message_container.show()
	joining_server.show()
	cancel_button.grab_focus()


func _handle_connected_to_server() -> void:
	get_tree().paused = false
	Game.add_player(Statics.PlayerData.new(multiplayer.get_unique_id(), player_name.text))
	get_tree().change_scene_to_file("res://lobby/character_select_screen.tscn")


func _handle_connection_failed() -> void:
	get_tree().paused = false
	joining_server.hide()
	connection_failed.show()
	await get_tree().create_timer(2.5).timeout
	message_container.hide()
	connection_failed.hide()


func _handle_cancel_pressed() -> void:
	get_tree().paused = false
	joining_server.hide()
	message_container.hide()
	connection_failed.hide()
	Lobby.reset()


func _apply_visual_style() -> void:
	# ── Fondo principal ───────────────────────────────────────────────────
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.06, 0.12) # Tono azul oscuro de Smash Brainrot
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	move_child(bg, 0) # Mandar al fondo

	# ── Título Superior ("Join") ──────────────────────────────────────────
	title_label.text = "UNIRSE A PARTIDA"
	title_label.add_theme_font_size_override("font_size", 38)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1)) # Dorado
	title_label.add_theme_constant_override("outline_size", 6)
	title_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))

	var title_panel: Panel = $MarginContainer2/VBoxContainer/Panel
	var transparent_style := StyleBoxEmpty.new()
	title_panel.add_theme_stylebox_override("panel", transparent_style)

	# ── Contenedor del Formulario (Panel de ingreso) ────────────────────────
	var form_style := StyleBoxFlat.new()
	form_style.bg_color = Color(0.08, 0.08, 0.18, 0.8)
	form_style.set_border_width_all(3)
	form_style.border_color = Color(0.3, 0.3, 0.5, 0.6)
	form_style.set_corner_radius_all(12)
	form_style.content_margin_left = 25
	form_style.content_margin_right = 25
	form_style.content_margin_top = 25
	form_style.content_margin_bottom = 25
	form_panel.add_theme_stylebox_override("panel", form_style)

	# Estilos de textos internos (Player e IP)
	player_label.text = "Nombre:"
	player_label.add_theme_font_size_override("font_size", 16)
	player_label.add_theme_color_override("font_color", Color(0.8, 0.8, 1.0, 0.8))

	ip_label.text = "Dirección IP:"
	ip_label.add_theme_font_size_override("font_size", 16)
	ip_label.add_theme_color_override("font_color", Color(0.8, 0.8, 1.0, 0.8))

	# ── Campos de Entrada de Texto (LineEdit) ─────────────────────────────
	var edit_style := StyleBoxFlat.new()
	edit_style.bg_color = Color(0.04, 0.04, 0.08, 0.9)
	edit_style.set_border_width_all(2)
	edit_style.border_color = Color(0.4, 0.4, 0.6, 0.5)
	edit_style.set_corner_radius_all(6)
	
	var edit_style_focus := edit_style.duplicate() as StyleBoxFlat
	edit_style_focus.border_color = Color(1.0, 0.85, 0.1, 0.8) # Borde iluminado dorado

	for input: LineEdit in [player_name, ip]:
		input.add_theme_stylebox_override("normal", edit_style)
		input.add_theme_stylebox_override("focus", edit_style_focus)
		input.add_theme_font_size_override("font_size", 15)
		input.add_theme_color_override("font_color", Color.WHITE)

	# ── Estilos de Botones (Join, Back, Cancel) ───────────────────────────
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
	btn_hover.border_color = Color(1.0, 0.85, 0.1, 0.9) # Oro vibrante
	btn_hover.set_corner_radius_all(8)
	btn_hover.content_margin_top = 10
	btn_hover.content_margin_bottom = 10
	btn_hover.shadow_color = Color(1.0, 0.85, 0.1, 0.12)
	btn_hover.shadow_size = 5

	# Aplicar a Botón UNIRSE
	join_button.text = "CONECTARSE"
	join_button.add_theme_stylebox_override("normal", btn_normal)
	join_button.add_theme_stylebox_override("hover", btn_hover)
	join_button.add_theme_stylebox_override("focus", btn_hover)
	join_button.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
	join_button.add_theme_color_override("font_hover_color", Color.WHITE)
	join_button.add_theme_font_size_override("font_size", 16)

	# Aplicar a Botón VOLVER
	back_button.text = "← VOLVER"
	back_button.add_theme_stylebox_override("normal", btn_normal)
	back_button.add_theme_stylebox_override("hover", btn_hover)
	back_button.add_theme_stylebox_override("focus", btn_hover)
	back_button.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
	back_button.add_theme_color_override("font_hover_color", Color.WHITE)
	back_button.add_theme_font_size_override("font_size", 14)

	# ── Estilización de la Capa de Carga / Pop-ups (CanvasLayer) ─────────
	var overlay_style := StyleBoxFlat.new()
	overlay_style.bg_color = Color(0.03, 0.03, 0.07, 0.85) # Fondo oscurecido semitransparente
	message_container.add_theme_stylebox_override("panel", overlay_style)

	# Textos del overlay
	loading_label.text = "Conectando al servidor..."
	loading_label.add_theme_font_size_override("font_size", 22)
	loading_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))

	failed_label.text = "¡Error de conexión!"
	failed_label.add_theme_font_size_override("font_size", 22)
	failed_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3)) # Rojo

	# Aplicar el estilo al botón CANCELAR dentro de la pantalla de carga
	cancel_button.text = "CANCELAR"
	cancel_button.add_theme_stylebox_override("normal", btn_normal)
	cancel_button.add_theme_stylebox_override("hover", btn_hover)
	cancel_button.add_theme_stylebox_override("focus", btn_hover)
	cancel_button.add_theme_color_override("font_color", Color(0.9, 0.7, 0.7)) # Tono rojizo suave por ser botón crítico
	cancel_button.add_theme_color_override("font_hover_color", Color.WHITE)
	cancel_button.add_theme_font_size_override("font_size", 14)

	error_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	error_label.add_theme_font_size_override("font_size", 13)


func _on_back_button_pressed() -> void:
	AudioManager.play_menu_select()


func _on_join_button_pressed() -> void:
	AudioManager.play_menu_select()


func _on_cancel_button_pressed() -> void:
	AudioManager.play_menu_select()
