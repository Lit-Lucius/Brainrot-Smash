class_name CharacterSelectScreen
extends Control

const COLS: int = 3
const SLOT_SIZE: int = 130

const CHARACTERS: Array = [
	{
		"name": "Tung Tung Sahur",
		"texture_path": "res://MiniFaces/TTS.jpeg",
		"locked": false,
	},
	{
		"name": "CadCCesito",
		"texture_path": "res://MiniFaces/cadCCesito.jpeg",
		"locked": false,
	},
	{
		"name": "Tralalero",
		"texture_path": "res://MiniFaces/Tralalero.jpeg",
		"locked": false,
	},
	{
		"name": "Popeye",
		"texture_path": "res://MiniFaces/Popeye.jpeg",
		"locked": false,
	},
	{
		"name": "Capuccino",
		"texture_path": "res://MiniFaces/Capuccino.jpeg",
		"locked": false,
	},
	{
		"name": "Adán",
		"texture_path": "res://MiniFaces/Adan.jpeg",
		"locked": false,
	},
]

var selected_index: int = 0
var slots: Array = []

# --- REFERENCIAS DE UI PROPIAS ---
var my_username_label: Label     # <--- Nueva (Folleto superior tuyo)
var preview_texture_rect: TextureRect
var preview_name_label: Label
var my_panel_style: StyleBoxFlat
var confirm_button: Button

# --- REFERENCIAS DE UI DEL RIVAL ---
var rival_username_label: Label  # <--- Nueva (Folleto superior del rival)
var rival_panel: PanelContainer
var rival_texture_rect: TextureRect
var rival_name_label: Label

# --- REFERENCIAS DE CONTROLES DE PARTIDA (ADMIN) ---
var stocks_value_label: Label
var less_stocks_button: Button
var more_stocks_button: Button
var start_game_button: Button


func _ready() -> void:
	AudioManager.play_music(AudioManager.music_character_select)
	# 1. Recuperar el personaje que este jugador ya tenía seleccionado previamente (si existe)
	var current_player: Statics.PlayerData = Game.get_current_player()
	if current_player and current_player.character >= 0:
		selected_index = current_player.character
	else:
		selected_index = 0 # Valor por defecto si es la primera vez que entra

	# 2. Construir la interfaz de manera dinámica
	_build_ui()
	_refresh_selection()
	confirm_button.grab_focus()

	# 3. Conectar señales de red de tu clase "Game"
	Game.players_updated.connect(_handle_players_updated)
	Game.player_updated.connect(_handle_player_updated)
	Game.vote_updated.connect(func(_id: int) -> void: _handle_vote_updated())

	# 4. Inicializar valores por red
	stocks_value_label.text = "Stocks: " + str(Game.match_stocks)
	_handle_players_updated() # Forzar primera actualización de rivales para ver al oponente real
	_update_controls_state()


func _input(event: InputEvent) -> void:
	# Si el jugador ya confirmó selección (está "Listo"), bloqueamos el control de la grilla
	var current_player: Statics.PlayerData = Game.get_current_player()
	if current_player and current_player.vote:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			_on_confirm_pressed() # Permite cancelar el Listo usando Escape
		return

	if not event is InputEventKey or not event.pressed:
		return
	match event.keycode:
		KEY_LEFT, KEY_A:
			_move_selection(-1)
		KEY_RIGHT, KEY_D:
			_move_selection(1)
		KEY_UP, KEY_W:
			_move_selection(-COLS)
		KEY_DOWN, KEY_S:
			_move_selection(COLS)
		KEY_ENTER, KEY_KP_ENTER:
			_on_confirm_pressed()
		KEY_ESCAPE:
			_on_back_pressed()


func _move_selection(delta: int) -> void:
	var new_index: int = clamp(selected_index + delta, 0, CHARACTERS.size() - 1)
	if not CHARACTERS[new_index].locked:
		_select(new_index)


# --- CONSTRUCCIÓN DINÁMICA DE LA INTERFAZ (UI) ---

func _build_ui() -> void:
	# Fondo degradado oscuro
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.04, 0.12)
	add_child(bg)

	# Margen general
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_top", 25)
	margin.add_theme_constant_override("margin_bottom", 25)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 15)
	margin.add_child(vbox)

	# Título de pantalla
	var title := Label.new()
	title.text = "SELECCIONA TU PERSONAJE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	vbox.add_child(title)

	# Separador dorado decorativo
	var sep_bar := ColorRect.new()
	sep_bar.color = Color(1.0, 0.85, 0.1, 0.45)
	sep_bar.custom_minimum_size = Vector2(0, 2)
	vbox.add_child(sep_bar)

	# CONTENIDO PRINCIPAL: HBOX (Grilla a la izquierda | Previews a la derecha)
	var content_row := HBoxContainer.new()
	content_row.add_theme_constant_override("separation", 40)
	content_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(content_row)

	# --- SECCIÓN IZQUIERDA: Grilla ---
	var grid_wrap := VBoxContainer.new()
	grid_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	grid_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content_row.add_child(grid_wrap)

	var grid := GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid_wrap.add_child(grid)

	for i in CHARACTERS.size():
		var slot := _build_slot(i)
		grid.add_child(slot)
		slots.append(slot)

	# --- SECCIÓN DERECHA: Zona de Previsualización Doble ---
	var previews_row := HBoxContainer.new()
	previews_row.add_theme_constant_override("separation", 20)
	previews_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content_row.add_child(previews_row)

	# 1. Tu panel (Player 1)
	previews_row.add_child(_build_my_preview_panel())
	
	# 2. Panel del Rival (Player 2)
	previews_row.add_child(_build_rival_preview_panel())

	# --- SECCIÓN INFERIOR: Botonera y Opciones de Servidor ---
	var bottom_area := VBoxContainer.new()
	bottom_area.add_theme_constant_override("separation", 12)
	bottom_area.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(bottom_area)

	# Selector de Stocks (Vidas)
	var stocks_container := HBoxContainer.new()
	stocks_container.alignment = BoxContainer.ALIGNMENT_CENTER
	stocks_container.add_theme_constant_override("separation", 15)
	bottom_area.add_child(stocks_container)

	less_stocks_button = _make_round_button("-", func() -> void: _change_stocks(-1))
	stocks_container.add_child(less_stocks_button)

	stocks_value_label = Label.new()
	stocks_value_label.text = "Stocks: 3"
	stocks_value_label.add_theme_font_size_override("font_size", 20)
	stocks_value_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	stocks_container.add_child(stocks_value_label)

	more_stocks_button = _make_round_button("+", func() -> void: _change_stocks(1))
	stocks_container.add_child(more_stocks_button)

	# Botones de Acción
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 20)
	bottom_area.add_child(btn_row)

	btn_row.add_child(_make_button("← Volver", _on_back_pressed))
	
	confirm_button = _make_button("Confirmar →", _on_confirm_pressed)
	btn_row.add_child(confirm_button)

	start_game_button = _make_button("Iniciar Partida", _on_start_game_pressed)
	start_game_button.modulate = Color.GREEN_YELLOW
	btn_row.add_child(start_game_button)


# --- CONSTRUCCIÓN DE LAS TARJETAS DE PREVISUALIZACIÓN ---

func _build_my_preview_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	my_panel_style = StyleBoxFlat.new()
	my_panel_style.bg_color = Color(0.08, 0.08, 0.2)
	my_panel_style.set_border_width_all(3)
	my_panel_style.border_color = Color(1.0, 0.85, 0.1, 0.7)
	my_panel_style.set_corner_radius_all(10)
	my_panel_style.content_margin_left = 15
	my_panel_style.content_margin_right = 15
	my_panel_style.content_margin_top = 15
	my_panel_style.content_margin_bottom = 15
	panel.add_theme_stylebox_override("panel", my_panel_style)
	panel.custom_minimum_size = Vector2(190, 260)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 10)
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(inner)

	# Modificado: Usamos una variable de clase y le asignamos tu nombre real
	my_username_label = Label.new()
	var current_player = Game.get_current_player()
	my_username_label.text = current_player.name if current_player else "TÚ"
	my_username_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	my_username_label.add_theme_font_size_override("font_size", 14)
	my_username_label.add_theme_color_override("font_color", Color(0.8, 0.8, 1.0, 0.7))
	inner.add_child(my_username_label)

	preview_texture_rect = TextureRect.new()
	preview_texture_rect.custom_minimum_size = Vector2(150, 160)
	preview_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_texture_rect.expand_mode = TextureRect.EXPAND_FIT_HEIGHT
	inner.add_child(preview_texture_rect)

	var line := ColorRect.new()
	line.color = Color(1.0, 0.85, 0.1, 0.4)
	line.custom_minimum_size = Vector2(0, 1)
	inner.add_child(line)

	preview_name_label = Label.new()
	preview_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_name_label.add_theme_font_size_override("font_size", 16)
	preview_name_label.add_theme_color_override("font_color", Color.WHITE)
	inner.add_child(preview_name_label)

	return panel


func _build_rival_preview_panel() -> PanelContainer:
	rival_panel = PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.06, 0.06, 0.15)
	s.set_border_width_all(3)
	s.border_color = Color(0.3, 0.3, 0.5, 0.6)
	s.set_corner_radius_all(10)
	s.content_margin_left = 15
	s.content_margin_right = 15
	s.content_margin_top = 15
	s.content_margin_bottom = 15
	rival_panel.add_theme_stylebox_override("panel", s)
	rival_panel.custom_minimum_size = Vector2(190, 260)
	rival_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 10)
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	panel_layout_fix(inner) # Soporte interno de layout

	# Modificado: Usamos una variable de clase para actualizar su nombre dinámicamente
	rival_username_label = Label.new()
	rival_username_label.text = "RIVAL"
	rival_username_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rival_username_label.add_theme_font_size_override("font_size", 14)
	rival_username_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4, 0.7))
	inner.add_child(rival_username_label)

	rival_texture_rect = TextureRect.new()
	rival_texture_rect.custom_minimum_size = Vector2(150, 160)
	rival_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rival_texture_rect.expand_mode = TextureRect.EXPAND_FIT_HEIGHT
	inner.add_child(rival_texture_rect)

	var line := ColorRect.new()
	line.color = Color(0.3, 0.3, 0.5, 0.4)
	line.custom_minimum_size = Vector2(0, 1)
	inner.add_child(line)

	rival_name_label = Label.new()
	rival_name_label.text = "Esperando..."
	rival_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rival_name_label.add_theme_font_size_override("font_size", 16)
	rival_name_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	inner.add_child(rival_name_label)

	return rival_panel

# Helper para añadir el inner container de forma segura
func panel_layout_fix(inner: VBoxContainer) -> void:
	rival_panel.add_child(inner)


# --- SISTEMA DE LOGICA MULTIJUGADOR Y SINCRONIZACIÓN ---

func _select(index: int) -> void:
	# Si ya estamos listos, bloquear selección
	var current_player: Statics.PlayerData = Game.get_current_player()
	if current_player and current_player.vote:
		return

	selected_index = index
	if current_player:
		Game.set_current_player_character(index) # Sincroniza con los demás por red
	_refresh_selection()


func _refresh_selection() -> void:
	# Refrescar los slots de la grilla localmente
	for i in slots.size():
		var is_selected := i == selected_index
		var locked: bool = CHARACTERS[i].locked
		if is_selected:
			slots[i].add_theme_stylebox_override("normal", _slot_style_selected())
			slots[i].add_theme_stylebox_override("hover", _slot_style_selected())
			slots[i].add_theme_stylebox_override("focus", _slot_style_selected())
		else:
			slots[i].add_theme_stylebox_override("normal", _slot_style(false, locked))
			slots[i].add_theme_stylebox_override("hover", _slot_style(true, locked))
			slots[i].add_theme_stylebox_override("focus", _slot_style(false, locked))

	# Actualizar la previsualización local (TÚ)
	var char_data: Dictionary = CHARACTERS[selected_index]
	preview_name_label.text = char_data.name
	if not char_data.locked and char_data.texture_path != "":
		preview_texture_rect.texture = load(char_data.texture_path) as Texture2D
	else:
		preview_texture_rect.texture = null


func _update_controls_state() -> void:
	var current_player: Statics.PlayerData = Game.get_current_player()
	var is_admin: bool = multiplayer.is_server()

	# 1. Configuración de Stocks
	if is_admin:
		less_stocks_button.visible = true
		more_stocks_button.visible = true
	else:
		less_stocks_button.visible = false
		more_stocks_button.visible = false

	# 2. Comportamiento del botón de Confirmar (Listo / Cancelar)
	if current_player:
		if current_player.vote:
			confirm_button.text = "¡LISTO! (Cancelar)"
			my_panel_style.border_color = Color.GREEN
			my_panel_style.bg_color = Color(0.05, 0.15, 0.08)
		else:
			confirm_button.text = "Confirmar →"
			my_panel_style.border_color = Color(1.0, 0.85, 0.1, 0.7)
			my_panel_style.bg_color = Color(0.08, 0.08, 0.2)

	# 3. Mostrar botón "Iniciar Partida" solo para el Admin
	if is_admin:
		start_game_button.visible = true
		start_game_button.disabled = not (_all_players_ready() and Game.players.size() >= Game.min_players)
	else:
		start_game_button.visible = false


func _all_players_ready() -> bool:
	for player: Statics.PlayerData in Game.players:
		if not player.vote or player.character < 0:
			return false
	return true


# --- ENLACE CON SEÑALES DE RED (REDISTRIBUCIÓN DE RIVALES) ---

func _handle_players_updated() -> void:
	# Cláusula de seguridad: si la escena se está cerrando, no hagas nada
	if not is_inside_tree() or not multiplayer:
		return
		
	_update_rival_visuals()
	_update_controls_state()


func _handle_player_updated(id: int) -> void:
	# Cláusula de seguridad: si la escena se está cerrando, no hagas nada
	if not is_inside_tree() or not multiplayer:
		return

	if id != multiplayer.get_unique_id():
		_update_rival_visuals()
	_update_controls_state()


func _handle_vote_updated() -> void:
	# Cláusula de seguridad: si la escena se está cerrando, no hagas nada
	if not is_inside_tree() or not multiplayer:
		return

	_update_rival_visuals()
	_update_controls_state()


func _update_rival_visuals() -> void:
	# Cláusula de seguridad: si la escena se está cerrando, no hagas nada
	if not is_inside_tree() or not multiplayer:
		return

	var my_id: int = multiplayer.get_unique_id()
	var rival_found: Statics.PlayerData = null

	# Encontrar al primer jugador que no seamos nosotros
	for player: Statics.PlayerData in Game.players:
		if player.id != my_id:
			rival_found = player
			break

	var rival_style: StyleBoxFlat = rival_panel.get_theme_stylebox("panel")

	if rival_found:
		# 1. Actualizar el Username del oponente arriba
		rival_username_label.text = rival_found.name

		# 2. Actualizar la foto y el nombre del personaje abajo
		var index: int = rival_found.character
		if index >= 0 and index < CHARACTERS.size():
			var char_data = CHARACTERS[index]
			rival_name_label.text = char_data.name # <--- ¡Solo el nombre del personaje!
			rival_texture_rect.texture = load(char_data.texture_path) as Texture2D
		else:
			rival_name_label.text = "Elegiendo..."
			rival_texture_rect.texture = null

		# Pintar de verde si el rival ya confirmó (está Listo)
		if rival_found.vote:
			rival_style.border_color = Color.GREEN
			rival_style.bg_color = Color(0.05, 0.15, 0.08)
		else:
			rival_style.border_color = Color(1.0, 0.4, 0.4, 0.6)
			rival_style.bg_color = Color(0.06, 0.06, 0.15)
	else:
		# No hay oponente conectado aún
		rival_username_label.text = "RIVAL"
		rival_name_label.text = "Esperando rival..."
		rival_texture_rect.texture = null
		rival_style.border_color = Color(0.3, 0.3, 0.5, 0.6)
		rival_style.bg_color = Color(0.06, 0.06, 0.15)


# --- ACCIONES DE BOTONES ---

func _on_confirm_pressed() -> void:
	AudioManager.play_menu_confirm()
	
	var current_player: Statics.PlayerData = Game.get_current_player()
	if not current_player:
		return

	# Si no se ha elegido un personaje válido, obligar a seleccionar
	if current_player.character < 0:
		current_player.character = selected_index
		Game.set_current_player_character(selected_index)

	# Toggleamos el estado "Listo" (vote)
	Game.set_current_player_vote(not current_player.vote)
	_update_controls_state()


func _on_start_game_pressed() -> void:
	if multiplayer.is_server() and _all_players_ready():
		_start_game.rpc()


@rpc("reliable", "call_local")
func _start_game() -> void:
	# Reinicia los votos de listo para la partida de juego limpia
	Game.set_current_player_vote(false)
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_back_pressed() -> void:
	if multiplayer.is_server():
		Lobby.go_to_host()
	else:
		Lobby.go_to_join()


# --- CAMBIAR VIDAS (STOCKS) CON RPC ---

func _change_stocks(amount: int) -> void:
	if not multiplayer.is_server():
		return
	var new_stocks: int = clamp(Game.match_stocks + amount, 1, 5)
	_sync_match_stocks.rpc(new_stocks)


@rpc("any_peer", "call_local", "reliable")
func _sync_match_stocks(amount: int) -> void:
	Game.match_stocks = amount
	if stocks_value_label:
		stocks_value_label.text = "Stocks: " + str(amount)


# --- MÉTODOS DE CREACIÓN DE ESTILOS Y BOTONES COMUNES ---

func _build_slot(index: int) -> Button:
	var char_data: Dictionary = CHARACTERS[index]
	var locked: bool = char_data.locked

	var slot := Button.new()
	slot.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	slot.disabled = locked
	slot.focus_mode = Control.FOCUS_NONE
	slot.clip_contents = true

	slot.add_theme_stylebox_override("normal", _slot_style(false, locked))
	slot.add_theme_stylebox_override("hover", _slot_style(true, locked))
	slot.add_theme_stylebox_override("pressed", _slot_style(true, locked))
	slot.add_theme_stylebox_override("disabled", _slot_style(false, locked))
	slot.add_theme_stylebox_override("focus", _slot_style(false, locked))

	if not locked:
		slot.pressed.connect(func() -> void: 
			AudioManager.play_menu_select()
			_select(index))

	if not locked and char_data.texture_path != "":
		var tex := TextureRect.new()
		tex.texture = load(char_data.texture_path)
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.expand_mode = TextureRect.EXPAND_FIT_HEIGHT
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(tex)

	return slot


func _slot_style(hovered: bool, locked: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(6)
	s.set_border_width_all(3)
	if locked:
		s.bg_color = Color(0.06, 0.06, 0.13)
		s.border_color = Color(0.14, 0.14, 0.24)
	elif hovered:
		s.bg_color = Color(0.16, 0.16, 0.34)
		s.border_color = Color(0.8, 0.65, 0.1)
	else:
		s.bg_color = Color(0.1, 0.1, 0.22)
		s.border_color = Color(0.28, 0.28, 0.52)
	return s


func _slot_style_selected() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(6)
	s.set_border_width_all(4)
	s.bg_color = Color(0.16, 0.16, 0.38)
	s.border_color = Color(1.0, 0.85, 0.1)
	s.shadow_color = Color(1.0, 0.85, 0.1, 0.35)
	s.shadow_size = 6
	return s


func _make_button(label: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(160, 48)
	btn.pressed.connect(callback)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.12, 0.12, 0.28)
	normal.set_border_width_all(2)
	normal.border_color = Color(1.0, 0.85, 0.1, 0.75)
	normal.set_corner_radius_all(6)

	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.22, 0.22, 0.48)
	hover.set_border_width_all(2)
	hover.border_color = Color(1.0, 0.85, 0.1)
	hover.set_corner_radius_all(6)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_font_size_override("font_size", 16)
	return btn


func _make_round_button(label: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(36, 36)
	btn.pressed.connect(callback)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.15, 0.15, 0.35)
	style.border_color = Color(1.0, 0.85, 0.1, 0.6)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18) # Botón completamente redondo

	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)
	btn.add_theme_stylebox_override("focus", style)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_font_size_override("font_size", 18)
	return btn
