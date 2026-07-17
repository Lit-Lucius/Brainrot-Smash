class_name GameHUD
extends CanvasLayer

const PLAYER_COLORS: Array = [
	Color(0.27, 0.53, 1.0),   # P1 - azul
	Color(1.0, 0.27, 0.20),   # P2 - rojo
	Color(0.25, 0.88, 0.35),  # P3 - verde
	Color(1.0, 0.88, 0.10),   # P4 - amarillo
]
const STOCK_EMPTY   := Color(0.18, 0.18, 0.24)
const MAX_STOCKS    := 3
const PANEL_W       := 268
const PANEL_H       := 118
const BAR_H         := PANEL_H + 22

var _panels: Dictionary = {}


func _ready() -> void:
	layer = 20
	_build_ui()
	call_deferred("_connect_players")


# ─────────────────────────────────────────────
#  CONSTRUCCIÓN DE LA UI
# ─────────────────────────────────────────────
func _build_ui() -> void:
	# Fondo oscuro de toda la barra (el que va de lado a lado en la pantalla)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bg.offset_top = -BAR_H
	bg.color = Color(0.04, 0.04, 0.08, 0.97)
	add_child(bg)

	# Línea superior decorativa
	var line := ColorRect.new()
	line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	line.offset_top    = -BAR_H
	line.offset_bottom = -(BAR_H - 2)
	line.color = Color(0.4, 0.4, 0.55, 0.85)
	add_child(line)

	# Contenedor raíz centrado
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	root.offset_top = -BAR_H
	add_child(root)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 90)
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(hbox)

	for i in Game.players.size():
		var pdata: Statics.PlayerData = Game.players[i]
		var col: Color = PLAYER_COLORS[i % PLAYER_COLORS.size()]
		_build_player_panel(hbox, pdata, col, i)


func _build_player_panel(parent: Control, data: Statics.PlayerData,
		color: Color, idx: int) -> void:

	# ── Fondo con la imagen Vida.png ────────────────────────────────────────
	var bg_style := StyleBoxTexture.new()
	bg_style.texture = load("res://Fondo/Vida.png") as Texture2D
	
	# Opcional: Si tu imagen "Vida.png" se estira feo en los bordes, descomenta 
	# estas líneas y ajusta los valores para que funcione como un NinePatchRect:
	# bg_style.texture_margin_left   = 10
	# bg_style.texture_margin_right  = 10
	# bg_style.texture_margin_top    = 10
	# bg_style.texture_margin_bottom = 10

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(PANEL_W, PANEL_H)
	panel.add_theme_stylebox_override("panel", bg_style)
	parent.add_child(panel)

	# Margen para que los elementos internos no choquen con los bordes de tu imagen
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left",   14)
	margin.add_theme_constant_override("margin_right",  14)
	margin.add_theme_constant_override("margin_top",    11)
	margin.add_theme_constant_override("margin_bottom", 11)
	panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	margin.add_child(row)

	# ──────────────────────────────────────────────
	#  COLUMNA IZQUIERDA: retrato circular + nombre
	# ──────────────────────────────────────────────
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 5)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_child(left)

	# Retrato: anillo de color → círculo oscuro → foto del personaje
	var PSIZE := 56
	var ring_s := StyleBoxFlat.new()
	ring_s.bg_color = color
	ring_s.set_corner_radius_all(PSIZE)
	var ring := Panel.new()
	ring.custom_minimum_size = Vector2(PSIZE, PSIZE)
	ring.add_theme_stylebox_override("panel", ring_s)
	left.add_child(ring)

	var circle_s := StyleBoxFlat.new()
	circle_s.bg_color = color.darkened(0.60)
	circle_s.set_corner_radius_all(PSIZE)
	var circle := PanelContainer.new()
	circle.add_theme_stylebox_override("panel", circle_s)
	circle.set_anchors_preset(Control.PRESET_FULL_RECT)
	circle.offset_left = 4;  circle.offset_top    = 4
	circle.offset_right = -4; circle.offset_bottom = -4
	ring.add_child(circle)

	var char_data: Dictionary = CharacterSelectScreen.CHARACTERS[
		clampi(data.character, 0, CharacterSelectScreen.CHARACTERS.size() - 1)
	]
	var face := TextureRect.new()
	face.texture = load(char_data.texture_path) as Texture2D
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.expand_mode = TextureRect.EXPAND_FIT_HEIGHT
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	circle.add_child(face)

	# Nombre del jugador
	var nlabel := Label.new()
	nlabel.text = data.name
	nlabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nlabel.add_theme_font_size_override("font_size", 10)
	nlabel.add_theme_color_override("font_color", color.lightened(0.3))
	left.add_child(nlabel)

	# ──────────────────────────────────────────────
	#  COLUMNA DERECHA: porcentaje de daño + stocks
	# ──────────────────────────────────────────────
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(right)

	# Número de daño
	var pct := Label.new()
	pct.text = "0%"
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pct.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pct.add_theme_font_size_override("font_size", 54)
	pct.add_theme_color_override("font_color", Color.WHITE)
	pct.add_theme_constant_override("outline_size", 5)
	pct.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.88))
	right.add_child(pct)

	# Fila de stocks (vidas)
	var stock_row := HBoxContainer.new()
	stock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stock_row.add_theme_constant_override("separation", 7)
	right.add_child(stock_row)

	var icons: Array = []
	for _i in Game.match_stocks:
		var dot := _make_stock_dot(color)
		stock_row.add_child(dot)
		icons.append(dot)

	_panels[data.id] = {"pct": pct, "icons": icons, "color": color}


func _make_stock_dot(color: Color) -> TextureRect:
	var SIZE := 20
	var icon := TextureRect.new()
	
	icon.texture = load("res://Fondo/Corazon.png") as Texture2D
	icon.custom_minimum_size = Vector2(SIZE, SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.self_modulate = color
	
	return icon


# ─────────────────────────────────────────────
#  CONEXIÓN CON LOS JUGADORES
# ─────────────────────────────────────────────
func _connect_players() -> void:
	for player in get_tree().get_nodes_in_group("players"):
		var pid := player.name.to_int()
		if player.has_signal("damage_updated"):
			if not player.damage_updated.is_connected(_on_damage_updated.bind(pid)):
				player.damage_updated.connect(_on_damage_updated.bind(pid))
		if player.has_signal("stocks_updated"):
			if not player.stocks_updated.is_connected(_on_stocks_updated.bind(pid)):
				player.stocks_updated.connect(_on_stocks_updated.bind(pid))


# ─────────────────────────────────────────────
#  CALLBACKS DE ACTUALIZACIÓN
# ─────────────────────────────────────────────
func _on_damage_updated(new_damage: int, player_id: int) -> void:
	if not _panels.has(player_id):
		return
	var lbl: Label = _panels[player_id]["pct"]
	lbl.text = str(new_damage) + "%"

	var col: Color
	if new_damage < 50:
		col = Color.WHITE
	elif new_damage < 100:
		col = Color(1.0, 0.92, 0.18)   # amarillo dorado
	elif new_damage < 150:
		col = Color(1.0, 0.55, 0.08)   # naranja
	else:
		col = Color(1.0, 0.18, 0.12)   # rojo
	lbl.add_theme_color_override("font_color", col)


func _on_stocks_updated(new_stocks: int, player_id: int) -> void:
	if not _panels.has(player_id):
		return
		
	var icons: Array = _panels[player_id]["icons"]
	var player_color: Color = _panels[player_id]["color"]
	
	for i in icons.size():
		if i < new_stocks:
			icons[i].self_modulate = player_color
		else:
			icons[i].self_modulate = STOCK_EMPTY
