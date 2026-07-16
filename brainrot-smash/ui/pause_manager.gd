class_name PauseManager
extends CanvasLayer

signal game_exited()

# ── REFERENCIAS ACTUALIZADAS CON VBOX CONTAINER ────────────────────────
@onready var timer_lbl: Label = $ControlPanel/VBox/TimerLabel
@onready var resume_btn: Button = $ControlPanel/VBox/ResumeButton
@onready var quit_btn: Button = $ControlPanel/VBox/QuitButton
@onready var controls_panel: Control = $ControlPanel
@onready var tutorial_panel: Control = $TutorialPanel

# Nuevos botones del tutorial
@onready var tut_resume_btn: Button = $TutorialPanel/VBox/TutorialResumeButton
@onready var tut_quit_btn: Button = $TutorialPanel/VBox/TutorialQuitButton

# ── NUEVOS NODOS ESTILIZADOS ──────────────────────────────────────────
@onready var bg_overlay: ColorRect = $BackgroundOverlay
@onready var notice_panel: PanelContainer = $NoticePanel
@onready var notice_label: Label = $NoticePanel/NoticeLabel

var player_states: Dictionary = {}
var time_left: int = 60
var is_paused: bool = false

func _ready() -> void:
	layer = 100 # Por encima de HUDs y tutoriales
	hide()
	
	# Aseguramos que la superposición y la notificación inicien ocultos
	if bg_overlay:
		bg_overlay.hide()
	if notice_panel:
		notice_panel.hide()
	
	for player in Game.players:
		player_states[player.id] = {
			"pause_requested": false,
			"resume_requested": false
		}
	
	resume_btn.pressed.connect(_on_resume_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)
	tut_resume_btn.pressed.connect(_on_resume_pressed)
	tut_quit_btn.pressed.connect(_on_quit_pressed)

# ────────────────────────────────────────────────────────────────────────
# LÓGICA DEL MULTIJUGADOR SINCRONIZADA
# ────────────────────────────────────────────────────────────────────────

@rpc("any_peer", "call_local", "reliable")
func request_pause(sender_id: int) -> void:
	print("[PauseManager] ¡RPC request_pause recibido desde ID: ", sender_id, "!")
	if is_paused:
		return 
		
	if player_states.has(sender_id):
		player_states[sender_id]["pause_requested"] = true
		
	var mi_id_local = multiplayer.get_unique_id()
	var nombre_solicitante = "Alguien"
	
	for pdata in Game.players:
		if pdata.id == sender_id:
			nombre_solicitante = pdata.name
			break
	
	if sender_id == mi_id_local:
		_mostrar_aviso_temporal("Pausa Solicitada")
	else:
		_mostrar_aviso_temporal(nombre_solicitante + " solicitó una pausa")
		
	var all_agreed = true
	for pid in player_states:
		if not player_states[pid]["pause_requested"]:
			all_agreed = false
			break
			
	if all_agreed:
		if notice_panel:
			notice_panel.hide()
		_enter_pause_state()

func _mostrar_aviso_temporal(mensaje: String) -> void:
	if notice_panel and notice_label:
		show()
		# Ocultamos la interfaz de pausa real, solo mostramos el banner flotante
		bg_overlay.hide()
		controls_panel.hide()
		tutorial_panel.hide()
		
		notice_label.text = mensaje
		notice_panel.show()
		
		get_tree().create_timer(3.0).timeout.connect(
			func():
				if not is_paused:
					notice_panel.hide()
					hide()
		)

func _enter_pause_state() -> void:
	is_paused = true
	show()
	
	if bg_overlay:
		bg_overlay.show()
	controls_panel.show()
	tutorial_panel.hide()
	if notice_panel:
		notice_panel.hide()
	
	get_tree().paused = true
	
	for pid in player_states:
		player_states[pid]["resume_requested"] = false
		player_states[pid]["pause_requested"] = false 
		
	time_left = 60
	_update_timer_ui()
	_start_countdown()

func _start_countdown() -> void:
	while time_left > 0 and is_paused:
		await get_tree().create_timer(1.0).timeout
		if not is_paused:
			return
		time_left -= 1
		_update_timer_ui()
		
	if time_left <= 0 and is_paused:
		rpc("force_resume")

func _update_timer_ui() -> void:
	timer_lbl.text = "Tiempo restante: " + str(time_left) + "s"

@rpc("any_peer", "call_local", "reliable")
func request_resume(sender_id: int) -> void:
	if not is_paused:
		return
		
	if player_states.has(sender_id):
		player_states[sender_id]["resume_requested"] = true
		
	var all_agreed = true
	for pid in player_states:
		if not player_states[pid]["resume_requested"]:
			all_agreed = false
			break
			
	if all_agreed:
		rpc("force_resume")

@rpc("any_peer", "call_local", "reliable")
func force_resume() -> void:
	is_paused = false
	get_tree().paused = false
	if notice_panel:
		notice_panel.hide()
	if bg_overlay:
		bg_overlay.hide()
	hide()

# ────────────────────────────────────────────────────────────────────────
# LÓGICA DEL TUTORIAL
# ────────────────────────────────────────────────────────────────────────

func _show_tutorial_pause() -> void:
	get_tree().paused = true
	show()
	if bg_overlay:
		bg_overlay.show()
	controls_panel.hide()
	tutorial_panel.show()
	if notice_panel:
		notice_panel.hide()

func _on_resume_pressed() -> void:
	if Game.is_tutorial:
		get_tree().paused = false
		hide()
	else:
		rpc("request_resume", multiplayer.get_unique_id())

func _on_quit_pressed() -> void:
	get_tree().paused = false
	hide()
	
	if Game.is_tutorial:
		Game.is_tutorial = false
		Lobby.reset()
		get_tree().change_scene_to_file("res://ui/main_menu.tscn")
	else:
		rpc("request_return_to_lobby")

@rpc("any_peer", "call_local", "reliable")
func request_return_to_lobby() -> void:
	if multiplayer.is_server():
		var main_node = get_tree().root.find_child("Main", true, false)
		if main_node and main_node.has_method("player_eliminated"):
			main_node._regresar_a_sala_espera.rpc()
