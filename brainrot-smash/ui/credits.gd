class_name Credits
extends Control

@onready var back_button: Button = %BackButton

# Referencias dinámicas usando la estructura heredada exacta de tu .tscn
@onready var title_label: Label = $MarginContainer2/VBoxContainer/Panel/Label
@onready var rich_text: RichTextLabel = $"MarginContainer2/VBoxContainer/MarginContainer/Control/MarginContainer2_VBoxContainer_MarginContainer_Panel#PanelContainer/MarginContainer2_VBoxContainer_MarginContainer_Panel#PanelContainer"

func _ready() -> void:
	AudioManager.play_music(AudioManager.music_character_select)
	# 1. Conectar botón de regreso
	back_button.pressed.connect(func() -> void: 
		get_tree().change_scene_to_file("res://ui/main_menu.tscn")
	)
	back_button.grab_focus()
	
	# 2. Aplicar el Estilo Visual Unificado de Smash Brainrot
	_apply_visual_style()


func _apply_visual_style() -> void:
	# ── Fondo principal ───────────────────────────────────────────────────
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.06, 0.12) # El azul oscuro insignia del juego
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	move_child(bg, 0) # Mandar al fondo

	# ── Estilo del Título superior ("CRÉDITOS") ─────────────────────────────
	title_label.text = "CRÉDITOS"
	title_label.add_theme_font_size_override("font_size", 38)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1)) # Dorado
	title_label.add_theme_constant_override("outline_size", 6)
	title_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))

	# Quitar fondo por defecto del panel del título
	var title_panel: Panel = $MarginContainer2/VBoxContainer/Panel
	var transparent_style := StyleBoxEmpty.new()
	title_panel.add_theme_stylebox_override("panel", transparent_style)

	# ── Estilizar el Botón de Volver ────────────────────────────────────────
	back_button.text = "← VOLVER"
	
	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.12, 0.12, 0.24, 0.7)
	btn_normal.set_border_width_all(2)
	btn_normal.border_color = Color(0.3, 0.3, 0.5, 0.5)
	btn_normal.set_corner_radius_all(8)
	btn_normal.content_margin_top = 8
	btn_normal.content_margin_bottom = 8
	btn_normal.content_margin_left = 15
	btn_normal.content_margin_right = 15

	var btn_hover := StyleBoxFlat.new()
	btn_hover.bg_color = Color(0.18, 0.18, 0.35, 0.9)
	btn_hover.set_border_width_all(2)
	btn_hover.border_color = Color(1.0, 0.85, 0.1, 0.9) # Oro brillante al enfocar
	btn_hover.set_corner_radius_all(8)
	btn_hover.content_margin_top = 8
	btn_hover.content_margin_bottom = 8
	btn_hover.content_margin_left = 15
	btn_hover.content_margin_right = 15
	btn_hover.shadow_color = Color(1.0, 0.85, 0.1, 0.12)
	btn_hover.shadow_size = 5

	back_button.add_theme_stylebox_override("normal", btn_normal)
	back_button.add_theme_stylebox_override("hover", btn_hover)
	back_button.add_theme_stylebox_override("focus", btn_hover)
	back_button.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
	back_button.add_theme_color_override("font_hover_color", Color.WHITE)
	back_button.add_theme_font_size_override("font_size", 14)

	# ── Formato de los Créditos (RichTextLabel) ──────────────────────────────
	# Texto con roles del equipo y licencias de recursos externos
	rich_text.text = (
		"[center]\n" +
		"[font_size=26][color=#ffd91a][b]SMASH BRAINROT[/b][/color][/font_size]\n" +
		"[color=#a0a0c8]El juego de pelea más cursed y barato[/color]\n\n" +
		
		"[font_size=18][color=#b0b0e6][b]LOBBY & ARQUITECTURA DE RED[/b][/color][/font_size]\n" +
		"[font_size=16]Elías Zelada[/font_size]\n\n" +
		
		"[font_size=18][color=#b0b0e6][b]DESARROLLO DE INTERFAZ & MENÚS[/b][/color][/font_size]\n" +
		"[font_size=16]Benjamín Silva[/font_size]\n\n" +
		
		"[font_size=18][color=#b0b0e6][b]ARTE, ANIMACIÓN & IMPLEMENTACIÓN DE AUDIO[/b][/color][/font_size]\n" +
		"[font_size=16]Luciano Tapia[/font_size]\n\n" +
		
		"[font_size=18][color=#b0b0e6][b]SISTEMA DE COMBATE & SINCRONIZACIÓN NETWORK[/b][/color][/font_size]\n" +
		"[font_size=16]Renato Núñez[/font_size]\n\n" +
		
		"[font_size=18][color=#b0b0e6][b]RECURSOS EXTERNOS & AGRADECIMIENTOS[/b][/color][/font_size]\n" +
		"[font_size=14][color=#a0a0c8]Gráficos del HUD:[/color] SunGraphica[/font_size]\n" +
		"[font_size=14][color=#a0a0c8]Efectos de Sonido:[/color] freesound_community, DRAGON-STUDIO y Kuzu420[/font_size]\n\n" +
		
		"[font_size=14][color=#66668a]Desarrollado con Godot Engine 4[/color][/font_size]\n" +
		"[/center]"
	)


func _on_back_button_pressed() -> void:
	AudioManager.play_menu_select()
