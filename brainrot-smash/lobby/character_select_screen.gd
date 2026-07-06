class_name CharacterSelectScreen
extends Control

const COLS: int = 3
const SLOT_SIZE: int = 130

const CHARACTERS: Array = [
	{
		"name": "Tung Tung Sahur",
		"texture_path": "res://assets/TungTungSahur/TTS Idle.png",
		"locked": false,
	},
	{
		"name": "CadCCesito",
		"texture_path": "res://spritephoto/images.png",
		"locked": false,
	},
	{
		"name": "Tralalero",
		"texture_path": "res://spritephoto/images.png",
		"locked": false,
	},
	{
		"name": "Popeye",
		"texture_path": "res://spritephoto/images.png",
		"locked": false,
	},
	{
		"name": "Capuccino",
		"texture_path": "res://spritephoto/images.png",
		"locked": false,
	},
	{
		"name": "Adán",
		"texture_path": "res://spritephoto/images.png",
		"locked": false,
	},
]

var selected_index: int = 0
var slots: Array = []
var preview_texture_rect: TextureRect
var preview_name_label: Label
var confirm_button: Button


func _ready() -> void:
	_build_ui()
	_refresh_selection()
	confirm_button.grab_focus()


func _input(event: InputEvent) -> void:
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


func _build_ui() -> void:
	# Dark background gradient
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.04, 0.12)
	add_child(bg)

	# Margin wrapper
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 36)
	margin.add_theme_constant_override("margin_left", 60)
	margin.add_theme_constant_override("margin_right", 60)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	margin.add_child(vbox)

	# Title
	var title := Label.new()
	title.text = "SELECCIONA TU PERSONAJE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	vbox.add_child(title)

	# Gold separator line
	var sep_bar := ColorRect.new()
	sep_bar.color = Color(1.0, 0.85, 0.1, 0.45)
	sep_bar.custom_minimum_size = Vector2(0, 2)
	vbox.add_child(sep_bar)

	# Main content row
	var content_row := HBoxContainer.new()
	content_row.add_theme_constant_override("separation", 48)
	content_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(content_row)

	# Left: character grid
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

	# Right: preview panel
	content_row.add_child(_build_preview_panel())

	# Bottom button row
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 20)
	vbox.add_child(btn_row)

	btn_row.add_child(_make_button("← Volver", _on_back_pressed))
	confirm_button = _make_button("Confirmar →", _on_confirm_pressed)
	btn_row.add_child(confirm_button)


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
		slot.pressed.connect(func() -> void: _select(index))

	if not locked and char_data.texture_path != "":
		var tex := TextureRect.new()
		tex.texture = load(char_data.texture_path)
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.expand_mode = TextureRect.EXPAND_FIT_HEIGHT
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(tex)

	if locked:
		var q_label := Label.new()
		q_label.text = "?"
		q_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		q_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		q_label.add_theme_font_size_override("font_size", 44)
		q_label.add_theme_color_override("font_color", Color(0.22, 0.22, 0.35))
		q_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(q_label)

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


func _build_preview_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.08, 0.08, 0.2)
	s.set_border_width_all(3)
	s.border_color = Color(1.0, 0.85, 0.1, 0.7)
	s.set_corner_radius_all(10)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 20
	s.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", s)
	panel.custom_minimum_size = Vector2(220, 300)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 14)
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(inner)

	preview_texture_rect = TextureRect.new()
	preview_texture_rect.custom_minimum_size = Vector2(180, 210)
	preview_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_texture_rect.expand_mode = TextureRect.EXPAND_FIT_HEIGHT
	inner.add_child(preview_texture_rect)

	var line := ColorRect.new()
	line.color = Color(1.0, 0.85, 0.1, 0.4)
	line.custom_minimum_size = Vector2(0, 1)
	inner.add_child(line)

	preview_name_label = Label.new()
	preview_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_name_label.add_theme_font_size_override("font_size", 17)
	preview_name_label.add_theme_color_override("font_color", Color.WHITE)
	inner.add_child(preview_name_label)

	return panel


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


func _select(index: int) -> void:
	selected_index = index
	_refresh_selection()


func _refresh_selection() -> void:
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

	var char_data: Dictionary = CHARACTERS[selected_index]
	preview_name_label.text = char_data.name
	if not char_data.locked and char_data.texture_path != "":
		preview_texture_rect.texture = load(char_data.texture_path) as Texture2D
	else:
		preview_texture_rect.texture = null


func _on_back_pressed() -> void:
	if multiplayer.is_server():
		Lobby.go_to_host()
	else:
		Lobby.go_to_join()


func _on_confirm_pressed() -> void:
	if Game.get_current_player():
		Game.set_current_player_character(selected_index)
	get_tree().change_scene_to_file("res://lobby/waiting_screen.tscn")
